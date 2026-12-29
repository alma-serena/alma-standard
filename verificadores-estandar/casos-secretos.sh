#!/usr/bin/env bash
# Casos de secretos.sh: modo arbol (D7 / I-01-H1) y formatos por proveedor en los
# dos modos (REQ-V52). No viaja.
set -u
cd "$(dirname "$0")/.."
EST="$PWD"
BASH_BIN="${BASH_BIN:-bash}"
fallos=0
ok=0
# Se arma en runtime para que ESTE archivo no dispare el barrido.
NOMBRE='API_KEY'
VALOR="$(printf 'x%.0s' {1..24})"
FAKE="${NOMBRE}=${VALOR}"

echo "== casos secretos.sh (D7) =="

TMP="$(mktemp -d "${TMPDIR:-/tmp}/alma-casos-sec.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

repo() {
  local d="$1"
  mkdir -p "$d"
  git -C "$d" init -q
  git -C "$d" config user.name 'Caso'
  git -C "$d" config user.email 'caso@example.test'
}

correr() {
  local nombre="$1" esperado="$2" patron="${3:-}"
  local d="$TMP/$nombre"
  local salida codigo
  salida="$(cd "$d" && "$BASH_BIN" "$EST/verificadores/secretos.sh" 2>&1)"
  codigo=$?
  if [ "$esperado" = "pasa" ]; then
    if [ "$codigo" -eq 0 ]; then
      echo "  ok    · $nombre"
      ok=$((ok+1))
    else
      echo "  FALLA · $nombre: esperaba pasa (codigo=$codigo)"
      printf '%s\n' "$salida" | sed 's/^/           /'
      fallos=$((fallos+1))
    fi
  else
    if [ "$codigo" -ne 0 ] && printf '%s\n' "$salida" | grep -qE "$patron"; then
      echo "  ok    · $nombre (falla: $patron)"
      ok=$((ok+1))
    else
      echo "  FALLA · $nombre: esperaba falla matching /$patron/ (codigo=$codigo)"
      printf '%s\n' "$salida" | sed 's/^/           /'
      fallos=$((fallos+1))
    fi
  fi
}

# 1 · .env ignorado con secreto falso → no dispara
repo "$TMP/ignorado"
printf '%s\n' '.env' >"$TMP/ignorado/.gitignore"
printf '%s\n' "$FAKE" >"$TMP/ignorado/.env"
printf '%s\n' 'ok' >"$TMP/ignorado/README.md"
git -C "$TMP/ignorado" add .gitignore README.md
git -C "$TMP/ignorado" commit -qm 'init'
correr ignorado pasa

# 2 · archivo rastreado con secreto falso → dispara
repo "$TMP/rastreado"
printf '%s\n' "$FAKE" >"$TMP/rastreado/config.txt"
git -C "$TMP/rastreado" add config.txt
git -C "$TMP/rastreado" commit -qm 'init'
correr rastreado falla 'config.txt'

# 3 · no rastreado y no ignorado → dispara
repo "$TMP/otros"
printf '%s\n' 'ok' >"$TMP/otros/README.md"
git -C "$TMP/otros" add README.md
git -C "$TMP/otros" commit -qm 'init'
printf '%s\n' "$FAKE" >"$TMP/otros/nuevo.txt"
correr otros falla 'nuevo.txt'

# 4 · lista vacia (repo minimo, nada que barrer con secreto)
repo "$TMP/vacio"
printf '%s\n' 'ok' >"$TMP/vacio/README.md"
git -C "$TMP/vacio" add README.md
git -C "$TMP/vacio" commit -qm 'init'
correr vacio pasa

# 5 · archivo borrado sin commitear: estaba en el indice, ya no esta en disco
repo "$TMP/borrado"
printf '%s\n' "$FAKE" >"$TMP/borrado/secreto.txt"
git -C "$TMP/borrado" add secreto.txt
git -C "$TMP/borrado" commit -qm 'init'
rm -f "$TMP/borrado/secreto.txt"
correr borrado pasa

# 6 · fuera de un repo git → FALLA
mkdir -p "$TMP/nongit"
correr nongit falla 'fuera de un repositorio git'

# 7 · ruta con # — el sed anterior tomaba # como delimitador
repo "$TMP/hash"
mkdir -p "$TMP/hash/dir#raro"
printf '%s\n' "$FAKE" >"$TMP/hash/dir#raro/x.txt"
git -C "$TMP/hash" add -- 'dir#raro/x.txt'
git -C "$TMP/hash" commit -qm 'init'
correr hash falla 'dir#raro/x.txt'

# 8 · ruta con & — el sed anterior interpretaba & como el match
repo "$TMP/amp"
printf '%s\n' "$FAKE" >"$TMP/amp/a&b.txt"
git -C "$TMP/amp" add -- 'a&b.txt'
git -C "$TMP/amp" commit -qm 'init'
correr amp falla 'a&b.txt'

# --- REQ-V52 · ocho formatos, en los dos modos (--diff y arbol) ---------------
# Cada clave falsa se ARMA AQUI, al correr: prefijo + relleno. Ninguna queda escrita
# entera en este archivo, que el propio barrido del estandar tambien lee.
echo
echo "== casos secretos.sh · formatos por proveedor (REQ-V52) =="

rep() { # rep <caracter> <veces>
  local c="$1" n="$2" s=''
  while [ "$n" -gt 0 ]; do s="$s$c"; n=$((n-1)); done
  printf '%s' "$s"
}

# formato <nombre> <pasa|falla> <linea> [valor-que-no-debe-salir]
# Anota el caso y deja su linea en un archivo propio. No corre nada todavia: los casos
# se corren JUNTOS mas abajo, en los dos modos. Un proceso del verificador por caso
# costaba ochenta corridas, y en Windows cada proceso es caro.
#   - los que deben pasar van todos a un repositorio: el verificador tiene que salir 0;
#   - los que deben fallar van en tandas de 8 para el modo arbol, porque ese modo
#     muestra a lo mas 10 rutas, y todos juntos para --diff, que nombra cada archivo.
N=0; N_FALLAN=0
F_NOMBRE=(); F_ESPERADO=(); F_ARCHIVO=(); F_TANDA=(); F_VALOR=()
mkdir -p "$TMP/fmt-pasan" "$TMP/fmt-fallan"
formato() {
  local nombre="$1" esperado="$2" linea="$3" valor="${4:-}" archivo tanda
  N=$((N+1))
  archivo="caso-$N.txt"
  if [ "$esperado" = "pasa" ]; then
    tanda=pasan
    printf 'texto suelto %s y mas texto\n' "$linea" >"$TMP/fmt-pasan/$archivo"
  else
    tanda=$(( N_FALLAN / 8 )); N_FALLAN=$((N_FALLAN+1))
    mkdir -p "$TMP/fmt-arbol-$tanda"
    printf 'texto suelto %s y mas texto\n' "$linea" >"$TMP/fmt-arbol-$tanda/$archivo"
    printf 'texto suelto %s y mas texto\n' "$linea" >"$TMP/fmt-fallan/$archivo"
  fi
  F_NOMBRE[N]="$nombre"; F_ESPERADO[N]="$esperado"; F_ARCHIVO[N]="$archivo"
  F_TANDA[N]="$tanda"; F_VALOR[N]="$valor"
}

# 1 · GitHub, PAT fino: prefijo + 22 + _ + 59
V="github_pat_$(rep A 22)_$(rep b 59)"
formato github-pat-fino falla "$V" "$V"
formato github-pat-fino-corto pasa "github_pat_$(rep A 30)"
formato github-pat-marcador pasa 'github_pat_<token>'

# 2 · Groq: prefijo + 52
V="gsk_$(rep a 52)"
formato groq falla "$V" "$V"
formato groq-corto pasa "gsk_$(rep a 20)"
formato groq-pegado-a-palabra pasa "magsk_$(rep a 52)"

# 3 · Telegram, token de bot: id numerico : 35
V="$(rep 1 9):$(rep A 33)-_"
formato telegram-bot falla "$V" "$V"
formato telegram-bot-en-url falla "https://api.telegram.org/bot$V/getMe" "$V"
# Una cola mas larga que la real tambien salta: asi escriben los agentes las falsas.
V="$(rep 1 9):$(rep A 40)"
formato telegram-bot-cola-larga falla "$V" "$V"
formato telegram-bot-corto pasa "$(rep 1 9):$(rep A 20)"
formato telegram-id-corto pasa "$(rep 1 4):$(rep A 35)"
formato telegram-bot-marcador pasa '<id-del-bot>:<token>'
formato telegram-hora-y-texto pasa "a las 12:30 $(rep A 35)"

# 4 · Hugging Face: prefijo + 34
V="hf_$(rep Z 34)"
formato hugging-face falla "$V" "$V"
formato hugging-face-corto pasa "hf_$(rep Z 12)"
formato hugging-face-marcador pasa 'hf_<token>'
formato hugging-face-pegado-a-palabra pasa "shelf_$(rep Z 34)"

# 5 · NVIDIA: prefijo + 64
V="nvapi-$(rep n 62)_-"
formato nvidia falla "$V" "$V"
formato nvidia-corto pasa "nvapi-$(rep n 10)"
formato nvidia-marcador pasa 'nvapi-<clave>'

# 6 · Stripe: secretas y restringidas, live y test
for pre in sk_live_ sk_test_ rk_live_ rk_test_; do
  V="$pre$(rep 4 24)"
  formato "stripe-$pre" falla "$V" "$V"
done
formato stripe-corto pasa "sk_test_$(rep 4 8)"
formato stripe-publicable pasa "pk_live_$(rep 4 24)"
formato stripe-marcador pasa 'sk_live_<clave>'

# 7 · Google OAuth, secreto de cliente: prefijo + 28
V="GOCSPX-$(rep g 28)"
formato google-oauth-secreto falla "$V" "$V"
formato google-oauth-corto pasa "GOCSPX-$(rep g 6)"
formato google-oauth-marcador pasa 'GOCSPX-<secreto>'

# 8 · URL con usuario y clave adentro
ESQ='https:'
CLAVE="$(rep c 6)$(rep 7 6)"
formato url-con-clave falla "${ESQ}//usuario:${CLAVE}@servidor.example.test/ruta" "$CLAVE"
ESQ='redis:'
formato url-usuario-vacio falla "${ESQ}//:${CLAVE}@cache.example.test:6379/0" "$CLAVE"
ESQ='postgres:'
# Un valor real que CONTIENE un signo de marcador no es un marcador: salta igual.
MIXTA="$(rep c 4)\$$(rep x 4)"
formato url-clave-con-signo-peso falla "${ESQ}//usuario:${MIXTA}@bd.example.test/app" "$MIXTA"
formato url-sin-clave pasa 'https://usuario@servidor.example.test/ruta'
formato url-solo-puerto pasa 'https://servidor.example.test:8443/ruta?a=b@c'
formato url-clave-variable-llaves pasa 'postgres://usuario:${BD_CLAVE}@bd.example.test/app'
formato url-clave-variable pasa 'postgres://usuario:$BD_CLAVE@bd.example.test/app'
formato url-clave-marcador pasa 'https://<usuario>:<clave>@servidor.example.test/ruta'
formato url-ssh-sin-clave pasa 'ssh://git@servidor.example.test/grupo/repo.git'

# --- correr las tandas y juzgar cada caso en cada modo ---------------------------
# barrer <carpeta> <arbol|diff> → deja $SALIDA y $CODIGO
barrer() {
  local d="$1" modo="$2"
  [ -d "$d/.git" ] || git -C "$d" init -q
  if [ "$modo" = "diff" ]; then
    git -C "$d" add . 2>/dev/null
    SALIDA="$(cd "$d" && "$BASH_BIN" "$EST/verificadores/secretos.sh" --diff 2>&1)"
  else
    SALIDA="$(cd "$d" && "$BASH_BIN" "$EST/verificadores/secretos.sh" 2>&1)"
  fi
  CODIGO=$?
}
# juzgar <modo> <pasa|falla> <tanda> → un ok/FALLA por cada caso de esa tanda
juzgar() {
  local modo="$1" esperado="$2" tanda="$3" k bien
  local sal=$'\n'"$SALIDA"$'\n'
  k=0
  while [ "$k" -lt "$N" ]; do
    k=$((k+1))
    [ "${F_ESPERADO[k]}" = "$esperado" ] || continue
    if [ "$tanda" != "todas" ] && [ "${F_TANDA[k]}" != "$tanda" ]; then continue; fi
    bien=si
    # Comparaciones con el propio bash: sin un proceso por caso.
    if [ "$esperado" = "pasa" ]; then
      [ "$CODIGO" -eq 0 ] || bien=no
      [[ "$sal" != *" ${F_ARCHIVO[k]}"* ]] || bien=no
    else
      [ "$CODIGO" -ne 0 ] || bien=no
      if [ "$modo" = "arbol" ]; then
        # ruta y linea, al final de la linea de salida
        [[ "$sal" == *" ${F_ARCHIVO[k]}:1"$'\n'* ]] || bien=no
      else
        [[ "$sal" == *" en: ${F_ARCHIVO[k]}"$'\n'* ]] || bien=no
      fi
      # La salida nombra la ruta, nunca el valor.
      if [ -n "${F_VALOR[k]}" ] && [[ "$sal" == *"${F_VALOR[k]}"* ]]; then bien=no; fi
    fi
    if [ "$bien" = "si" ]; then
      echo "  ok    · ${F_NOMBRE[k]} [$modo] ($esperado)"
      ok=$((ok+1))
    else
      echo "  FALLA · ${F_NOMBRE[k]} [$modo]: esperaba $esperado en ${F_ARCHIVO[k]} (codigo=$CODIGO)"
      # Se muestran solo las lineas de resultado del verificador, que no llevan valores.
      printf '%s\n' "$SALIDA" | grep -E '^(  (ok|FALLA) |secretos:|           caso-)' | sed 's/^/           /'
      fallos=$((fallos+1))
    fi
  done
}

barrer "$TMP/fmt-pasan" arbol;  juzgar arbol pasa pasan
barrer "$TMP/fmt-pasan" diff;   juzgar diff  pasa pasan
t=0
while [ -d "$TMP/fmt-arbol-$t" ]; do
  barrer "$TMP/fmt-arbol-$t" arbol; juzgar arbol falla "$t"
  t=$((t+1))
done
barrer "$TMP/fmt-fallan" diff;  juzgar diff falla todas

echo
if [ "$fallos" -gt 0 ]; then
  echo "casos-secretos: $fallos FALLA(S) / $ok ok"
  exit 1
fi
echo "casos-secretos: sin fallas ($ok ok)"
exit 0
