#!/usr/bin/env bash
# Casos de verificadores/integridad.sh (REQ-V52). No viaja.
#
# SIN RED. El origen del manifest se sustituye solo aqui, y de una sola forma: un
# `curl` de mentira puesto delante en el PATH de cada caso. integridad.sh no tiene
# ningun interruptor de prueba: no lee variables, y rechaza un `curl` que resuelva
# dentro del repositorio que comprueba. Lo que un PR puede aportar son archivos de su
# arbol; el PATH con que corre el piso lo pone quien certifica.
set -u
cd "$(dirname "$0")/.."
EST="$PWD"
BASH_BIN="${BASH_BIN:-bash}"
fallos=0
ok=0

echo "== casos integridad.sh (REQ-V52) =="

TMP="$(mktemp -d "${TMPDIR:-/tmp}/alma-casos-int.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

TAG='v9.9.9'
VERBATIM='AGENTS.md verificadores/lineas.sh verificadores/secretos.sh'

# --- curl de mentira -----------------------------------------------------------
# Anota lo que le pidieron y entrega el archivo de CASO_MANIFEST, o sale con el
# codigo de CASO_CURL_SALIDA (6 = no resuelve el host; 22 = respuesta HTTP de error).
mkdir -p "$TMP/bin"
cat >"$TMP/bin/curl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$CASO_CURL_LOG"
if [ "${CASO_CURL_SALIDA:-0}" -ne 0 ]; then exit "$CASO_CURL_SALIDA"; fi
cat "$CASO_MANIFEST"
EOF
chmod +x "$TMP/bin/curl"

rep() { # rep <caracter> <veces>
  local c="$1" n="$2" s=''
  while [ "$n" -gt 0 ]; do s="$s$c"; n=$((n-1)); done
  printf '%s' "$s"
}

# --- proyecto consumidor minimo --------------------------------------------------
# consumidor <nombre> [linea de ancla]   → deja $TMP/<nombre> y $TMP/<nombre>.publicado
consumidor() {
  local d="$TMP/$1" f
  local ancla="Estándar: \`alma-standard $TAG\` · tag remoto: \`$TAG\`"
  [ "$#" -ge 2 ] && ancla="$2"
  mkdir -p "$d"
  git -C "$d" init -q
  git -C "$d" config user.name 'Caso'
  git -C "$d" config user.email 'caso@example.test'
  git -C "$d" remote add origin 'https://github.com/ejemplo/proyecto-caso.git'
  for f in $VERBATIM; do
    mkdir -p "$d/$(dirname "$f")"
    cp "$EST/$f" "$d/$f"
  done
  {
    echo '# proyecto-caso.md'
    echo
    echo '## Ancla de versión'
    echo
    [ -n "$ancla" ] && echo "$ancla"
    echo
    echo '## Excepciones declaradas'
    echo
    echo '- ninguna'
  } >"$d/proyecto-caso.md"
  git -C "$d" add .
  git -C "$d" commit -qm 'init'
  # El manifest «publicado»: el de estos archivos tal como salieron del estandar.
  # shellcheck disable=SC2086
  (cd "$d" && sha256sum $VERBATIM </dev/null) >"$TMP/$1.publicado"
}

# Reemplaza un verificador por uno que siempre dice «sin fallas», y lo commitea.
vaciar_secretos() {
  local d="$TMP/$1"
  cat >"$d/verificadores/secretos.sh" <<'EOF'
#!/usr/bin/env bash
echo "== barrido de secretos =="
echo "secretos: sin fallas"; exit 0
EOF
  git -C "$d" add verificadores/secretos.sh
  git -C "$d" commit -qm 'vaciar'
}

# integridad <nombre> → corre la copia del estandar (la «de main») sobre el proyecto.
# Deja la salida en $SALIDA y el codigo en $CODIGO. El curl de mentira va delante.
integridad() {
  local d="$TMP/$1"
  : >"$TMP/curl.log"
  SALIDA="$(cd "$d" && PATH="$TMP/bin:$PATH" CASO_CURL_LOG="$TMP/curl.log" \
            CASO_MANIFEST="${MANIFEST:-$TMP/$1.publicado}" CASO_CURL_SALIDA="${CURL_SALIDA:-0}" \
            "$BASH_BIN" "$EST/verificadores/integridad.sh" 2>&1)"
  CODIGO=$?
}

# esperar <nombre> <pasa|falla> <patron que debe salir> [patron que NO debe salir]
esperar() {
  local nombre="$1" esperado="$2" patron="$3" prohibido="${4:-}" bien=si
  if [ "$esperado" = "pasa" ]; then [ "$CODIGO" -eq 0 ] || bien=no
  else [ "$CODIGO" -ne 0 ] || bien=no; fi
  printf '%s\n' "$SALIDA" | grep -qE -- "$patron" || bien=no
  if [ -n "$prohibido" ] && printf '%s\n' "$SALIDA" | grep -qE -- "$prohibido"; then bien=no; fi
  if [ "$bien" = "si" ]; then
    echo "  ok    · $nombre ($esperado: $patron)"
    ok=$((ok+1))
  else
    echo "  FALLA · $nombre: esperaba $esperado con /$patron/${prohibido:+ y sin /$prohibido/} (codigo=$CODIGO)"
    printf '%s\n' "$SALIDA" | sed 's/^/           /'
    fallos=$((fallos+1))
  fi
}
comprobar() { # comprobar <nombre> <comando...>  → ok si el comando sale 0
  local nombre="$1"; shift
  if "$@"; then echo "  ok    · $nombre"; ok=$((ok+1))
  else echo "  FALLA · $nombre"; fallos=$((fallos+1)); fi
}
el_del_proyecto_calla() { (cd "$1" && "$BASH_BIN" verificadores/secretos.sh >/dev/null 2>&1); }
nivel1_no_lo_ve() { (cd "$1" && sha256sum -c --quiet .alma/manifest.sha256 >/dev/null 2>&1 </dev/null); }
piso_antes_de_la_dod() {
  awk '/verificadores\/integridad\.sh/{a=NR} /DoD declarada en proyecto/{b=NR} END{exit !(a>0 && b>a)}' "$1"
}
no_aparece() { ! grep -q -- "$1" "$2"; }

VERDE='ok    ·|sin fallas'

# 1 · proyecto intacto: verde, y pidio el manifest del tag declarado al estandar
consumidor intacto
integridad intacto
esperar intacto pasa "3 archivos verbatim coinciden con el manifest publicado de $TAG"
comprobar intacto-pide-el-tag-declarado \
  grep -qF "https://github.com/alma-serena/alma-standard/releases/download/$TAG/manifest.sha256" "$TMP/curl.log"

# 2 · EL HUECO (C2): un PR que solo vacia un verificador
consumidor vaciado
vaciar_secretos vaciado
integridad vaciado
esperar vaciado falla "archivo cambiado: 'verificadores/secretos.sh'" "$VERDE"

# 3 · C2 completo: verificador vaciado + clave falsa, y el piso corre desde la copia
#     del estandar. El verificador del proyecto dice «sin fallas»; el piso, no.
consumidor vaciado-con-clave
vaciar_secretos vaciado-con-clave
printf 'clave = %s\n' "ghp_$(rep a 36)" >"$TMP/vaciado-con-clave/notas.txt"
git -C "$TMP/vaciado-con-clave" add notas.txt
git -C "$TMP/vaciado-con-clave" commit -qm 'clave'
comprobar vaciado-con-clave-el-del-proyecto-calla el_del_proyecto_calla "$TMP/vaciado-con-clave"
SALIDA="$(cd "$TMP/vaciado-con-clave" && "$BASH_BIN" "$EST/verificadores/secretos.sh" 2>&1)"; CODIGO=$?
esperar vaciado-con-clave-piso-secretos falla 'notas\.txt:1' 'sin fallas'
integridad vaciado-con-clave
esperar vaciado-con-clave-piso-integridad falla "archivo cambiado: 'verificadores/secretos.sh'" "$VERDE"

# 4 · mismo ataque, tapado en el nivel 1: el PR tambien recalcula el manifest local
consumidor manifest-recalculado
vaciar_secretos manifest-recalculado
mkdir -p "$TMP/manifest-recalculado/.alma"
# shellcheck disable=SC2086
(cd "$TMP/manifest-recalculado" && sha256sum $VERBATIM </dev/null >.alma/manifest.sha256)
git -C "$TMP/manifest-recalculado" add .alma/manifest.sha256
git -C "$TMP/manifest-recalculado" commit -qm 'manifest'
comprobar manifest-recalculado-el-nivel-1-no-lo-ve nivel1_no_lo_ve "$TMP/manifest-recalculado"
integridad manifest-recalculado
esperar manifest-recalculado falla 'archivo cambiado: \.alma/manifest\.sha256 no es el publicado' "$VERDE"
esperar manifest-recalculado-y-el-archivo falla "archivo cambiado: 'verificadores/secretos.sh'"

# 5 · manifest local igual al publicado, con el separador binario de Git Bash (V-47)
consumidor manifest-igual
mkdir -p "$TMP/manifest-igual/.alma"
sed -E 's/^([0-9a-f]{64}) [ *]/\1 */' "$TMP/manifest-igual.publicado" >"$TMP/manifest-igual/.alma/manifest.sha256"
git -C "$TMP/manifest-igual" add .alma/manifest.sha256
git -C "$TMP/manifest-igual" commit -qm 'manifest'
integridad manifest-igual
esperar manifest-igual pasa "coinciden con el manifest publicado de $TAG"

# 6 · falta un archivo que la version publica
consumidor falta-archivo
git -C "$TMP/falta-archivo" rm -q verificadores/lineas.sh
git -C "$TMP/falta-archivo" commit -qm 'quitar'
integridad falta-archivo
esperar falta-archivo falla "archivo cambiado: falta 'verificadores/lineas.sh'" "$VERDE"

# 7 · C3 · sin red: falla con su propio mensaje, y no dice ok
CURL_SALIDA=6 integridad intacto
esperar sin-red falla 'NO SE PUDO COMPROBAR · SIN RED' "$VERDE|archivo cambiado: '"
CURL_SALIDA=28 integridad intacto
esperar sin-red-tiempo-agotado falla 'NO SE PUDO COMPROBAR · SIN RED' "$VERDE"

# 8 · el release no entrega manifest (version que no existe)
CURL_SALIDA=22 integridad intacto
esperar sin-release falla 'NO SE PUDO COMPROBAR · el release v9\.9\.9 no entrega manifest' "$VERDE|SIN RED"

# 9 · lo descargado no es un manifest
printf '%s\n' '<html><body>Not Found</body></html>' >"$TMP/basura.txt"
MANIFEST="$TMP/basura.txt" integridad intacto
esperar manifest-ilegible falla 'NO SE PUDO COMPROBAR · el manifest descargado de v9\.9\.9 no se puede leer' "$VERDE"
: >"$TMP/vacio.txt"
MANIFEST="$TMP/vacio.txt" integridad intacto
esperar manifest-vacio falla 'NO SE PUDO COMPROBAR · el manifest descargado' "$VERDE"

# 10 · sin version declarada: no exime, falla
consumidor sin-ancla ''
integridad sin-ancla
esperar sin-ancla falla 'NO SE PUDO COMPROBAR · proyecto-caso\.md no declara el tag' "$VERDE"
consumidor ancla-de-plantilla 'Estándar: `alma-standard v0.0.0` · tag remoto: `<tag>`'
integridad ancla-de-plantilla
esperar ancla-de-plantilla falla 'no declara el tag' "$VERDE"
consumidor dos-versiones 'Estándar: `alma-standard v1.0.0` · tag remoto: `v9.9.9`'
integridad dos-versiones
esperar dos-versiones falla 'declara dos versiones distintas' "$VERDE"

# Revision 1 · B-2: con dos proyecto-*.md en la raiz no se elige uno, aunque digan lo
# mismo: se falla y se nombran.
consumidor dos-proyectos
cp "$TMP/dos-proyectos/proyecto-caso.md" "$TMP/dos-proyectos/proyecto-aaa.md"
git -C "$TMP/dos-proyectos" add proyecto-aaa.md
git -C "$TMP/dos-proyectos" commit -qm 'segundo'
integridad dos-proyectos
esperar dos-proyectos falla 'hay 2 archivos proyecto-\*\.md en la raiz: proyecto-aaa\.md proyecto-caso\.md' "$VERDE"

# 11 · un proyecto no se exime diciendo que es el estandar
consumidor dice-ser-estandar 'Este repositorio **es** el estándar. No ancla a un tag externo.'
mkdir -p "$TMP/dice-ser-estandar/verificadores-estandar"
cp "$EST/verificadores-estandar/manifest.sh" "$TMP/dice-ser-estandar/verificadores-estandar/manifest.sh"
cp "$EST/proyecto-estandar.md" "$TMP/dice-ser-estandar/proyecto-estandar.md"
git -C "$TMP/dice-ser-estandar" rm -q proyecto-caso.md
git -C "$TMP/dice-ser-estandar" add .
git -C "$TMP/dice-ser-estandar" commit -qm 'disfraz'
integridad dice-ser-estandar
esperar dice-ser-estandar falla 'no declara el tag' "$VERDE|es el estandar"
git -C "$TMP/dice-ser-estandar" remote remove origin
integridad dice-ser-estandar
esperar dice-ser-estandar-sin-origin falla 'no declara el tag' "$VERDE|es el estandar"

# 12 · el estandar: lo dice el remoto del clon. No ancla, no descarga, y lo declara
consumidor el-estandar ''
git -C "$TMP/el-estandar" remote set-url origin 'https://github.com/alma-serena/alma-standard.git'
CURL_SALIDA=6 integridad el-estandar
esperar el-estandar pasa 'este clon es el estandar' 'archivos verbatim coinciden'
esperar el-estandar-lo-declara pasa 'NO COMPROBADO AQUI'
comprobar el-estandar-no-descarga test ! -s "$TMP/curl.log"
git -C "$TMP/el-estandar" remote set-url origin 'git@github.com-otra-cuenta:alma-serena/alma-standard.git'
CURL_SALIDA=6 integridad el-estandar
esperar el-estandar-por-ssh pasa 'este clon es el estandar'
mkdir -p "$TMP/el-estandar/.alma"
cp "$TMP/el-estandar.publicado" "$TMP/el-estandar/.alma/manifest.sha256"
CURL_SALIDA=6 integridad el-estandar
esperar el-estandar-con-manifest-en-el-arbol falla 'No debe estar' "$VERDE"

# 13 · ninguna variable del entorno cambia el origen ni el nombre del estandar
SALIDA="$(cd "$TMP/vaciado" && PATH="$TMP/bin:$PATH" CASO_CURL_LOG="$TMP/curl.log" \
          CASO_MANIFEST="$TMP/vaciado.publicado" CASO_CURL_SALIDA=0 \
          ESTANDAR='ejemplo/proyecto-caso' DESCARGA="file://$TMP" \
          "$BASH_BIN" "$EST/verificadores/integridad.sh" 2>&1)"; CODIGO=$?
esperar entorno-no-cambia-nada falla "archivo cambiado: 'verificadores/secretos.sh'" "$VERDE|es el estandar"

# 14 · la via de los casos no sirve desde dentro del arbol: un curl aportado por el
#      proyecto se rechaza, aunque alguien lo ponga en el PATH
consumidor curl-propio
mkdir -p "$TMP/curl-propio/herramientas"
cp "$TMP/bin/curl" "$TMP/curl-propio/herramientas/curl"
SALIDA="$(cd "$TMP/curl-propio" && PATH="$TMP/curl-propio/herramientas:$PATH" CASO_CURL_LOG="$TMP/curl.log" \
          CASO_MANIFEST="$TMP/curl-propio.publicado" \
          "$BASH_BIN" "$EST/verificadores/integridad.sh" 2>&1)"; CODIGO=$?
esperar curl-dentro-del-repo falla "NO SE PUDO COMPROBAR · 'curl' resuelve dentro del repositorio" "$VERDE"

# 15 · fuera de un repositorio git
mkdir -p "$TMP/nongit"
integridad nongit
esperar nongit falla 'NO SE PUDO COMPROBAR · fuera de un repositorio git' "$VERDE"

# 16 · donde corre: es paso del piso en certificacion.yml, con la forma que el CI
#      local reconoce (una ruta .sh suelta en un `run:`), y NO lo llama el hook
comprobar piso-en-certificacion \
  grep -qE '^[[:space:]]+run: bash \./verificadores/integridad\.sh$' "$EST/.github/workflows/certificacion.yml"
comprobar piso-antes-de-la-dod piso_antes_de_la_dod "$EST/.github/workflows/certificacion.yml"
comprobar hook-no-lo-llama no_aparece 'integridad\.sh' "$EST/.githooks/pre-commit"

echo
if [ "$fallos" -gt 0 ]; then
  echo "casos-integridad: $fallos FALLA(S) / $ok ok"
  exit 1
fi
echo "casos-integridad: sin fallas ($ok ok)"
exit 0
