#!/usr/bin/env bash
# Casos de verificadores/excepciones.sh (REQ-V52). No viaja.
#
# LA FECHA DE HOY SE FIJA AQUI, y de una sola forma: un `date` de mentira puesto
# delante en el PATH de cada caso. excepciones.sh no tiene interruptor de prueba: no
# lee variables, y rechaza un `date` que resuelva dentro del repositorio que comprueba.
set -u
cd "$(dirname "$0")/.."
EST="$PWD"
BASH_BIN="${BASH_BIN:-bash}"
fallos=0
ok=0

echo "== casos excepciones.sh (REQ-V52) =="

TMP="$(mktemp -d "${TMPDIR:-/tmp}/alma-casos-exc.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/bin"
cat >"$TMP/bin/date" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$CASO_HOY"
EOF
chmod +x "$TMP/bin/date"

# proyecto <nombre> → crea $TMP/<nombre> con proyecto-caso.md; la seccion de
# excepciones se lee de la entrada estandar tal cual (con su encabezado, o sin el).
proyecto() {
  local d="$TMP/$1"
  mkdir -p "$d"
  git -C "$d" init -q
  {
    echo '# proyecto-caso.md'
    echo
    echo '## Comandos ejecutables'
    echo
    echo '```'
    echo 'tests:  true'
    echo '```'
    echo
    cat
    echo
    echo '## Notas de dominio'
    echo
    echo 'Texto que no es excepcion, con una fecha suelta: 2001-01-01.'
  } >"$d/proyecto-caso.md"
}

# caso <nombre> <hoy> <pasa|falla> <patron que debe salir> [patron que NO debe salir]
# La seccion llega por la entrada estandar con `< <(...)`, NO por una tuberia: en una
# tuberia `caso` correria en un subshell y sus cuentas de ok/FALLA se perderian.
caso() {
  local nombre="$1" hoy="$2" esperado="$3" patron="$4" prohibido="${5:-}"
  local salida codigo bien=si
  proyecto "$nombre"
  salida="$(cd "$TMP/$nombre" && PATH="$TMP/bin:$PATH" CASO_HOY="$hoy" \
            "$BASH_BIN" "$EST/verificadores/excepciones.sh" 2>&1)"
  codigo=$?
  if [ "$esperado" = "pasa" ]; then [ "$codigo" -eq 0 ] || bien=no
  else [ "$codigo" -ne 0 ] || bien=no; fi
  printf '%s\n' "$salida" | grep -qE -- "$patron" || bien=no
  if [ -n "$prohibido" ] && printf '%s\n' "$salida" | grep -qE -- "$prohibido"; then bien=no; fi
  if [ "$bien" = "si" ]; then
    echo "  ok    · $nombre ($esperado: $patron)"
    ok=$((ok+1))
  else
    echo "  FALLA · $nombre: esperaba $esperado con /$patron/${prohibido:+ y sin /$prohibido/} (codigo=$codigo)"
    printf '%s\n' "$salida" | sed 's/^/           /'
    fallos=$((fallos+1))
  fi
}

# Una excepcion en el formato de cuatro campos, con la linea de fecha que se le pase.
una() { # una <linea de fecha, o vacio>
  echo '## Excepciones declaradas'
  echo
  echo 'Una por bloque. Sin este formato no es excepción: es incumplimiento.'
  echo
  echo '- **Qué:** el proyecto no tiene raíz de confianza.'
  echo '- **Por qué:** la plataforma no la ofrece en esta combinación.'
  echo '- **Qué lo compensa:** todo cambio entra por PR.'
  echo '- **Cuándo se revisa:** `2027-06-30`, o antes si cambia el plan.'
  [ -n "${1:-}" ] && echo "$1"
  return 0
}

HOY='2026-06-15'
CALLADO='aviso|FALLA'

# --- «ninguna» sigue pasando ----------------------------------------------------
caso ninguna-vineta "$HOY" pasa "declara 'ninguna'" "$CALLADO" \
  < <(printf '%s\n' '## Excepciones declaradas' '' '- ninguna')
caso ninguna-frase "$HOY" pasa "declara 'ninguna'" "$CALLADO" \
  < <(printf '%s\n' '## Excepciones declaradas' '' 'Ninguna.')
caso ninguna-con-frase-de-plantilla "$HOY" pasa "declara 'ninguna'" "$CALLADO" \
  < <(printf '%s\n' '## Excepciones declaradas' '' 'Una por bloque. Sin este formato no es excepción: es incumplimiento.' '' '- ninguna')

# --- el silencio no se interpreta ----------------------------------------------
caso sin-seccion "$HOY" falla 'no tiene la seccion' 'sin fallas' \
  < <(printf '%s\n' '## Otra seccion' '' 'texto')
caso seccion-vacia "$HOY" falla 'esta vacia' 'sin fallas' \
  < <(printf '%s\n' '## Excepciones declaradas' '')
caso ninguna-y-ademas-texto "$HOY" falla "dice 'ninguna' y ademas trae texto" 'sin fallas' \
  < <(printf '%s\n' '## Excepciones declaradas' '' '- ninguna' '' 'Salvo que el CI no corre en este repositorio.')

# --- C4 · los cinco bordes, con la fecha de hoy fija ----------------------------
caso a-31-dias-pasa-callada "$HOY" pasa 'excepciones: sin fallas$' "$CALLADO" \
  < <(una 'excepcion-revision: 2026-07-16')
caso a-30-dias-avisa "$HOY" pasa 'aviso · proyecto-caso\.md:[0-9]+ · la excepcion vence el 2026-07-15 \(faltan 30 dias\)' 'FALLA' \
  < <(una 'excepcion-revision: 2026-07-15')
caso a-1-dia-avisa "$HOY" pasa 'faltan 1 dias' 'FALLA' \
  < <(una 'excepcion-revision: 2026-06-16')
caso el-mismo-dia-pasa "$HOY" pasa 'aviso · .* vence HOY \(2026-06-15\)' 'FALLA' \
  < <(una 'excepcion-revision: 2026-06-15')
caso vencida-ayer-falla "$HOY" falla 'la excepcion vencio el 2026-06-14 \(hoy 2026-06-15\)' 'sin fallas' \
  < <(una 'excepcion-revision: 2026-06-14')
caso vencida-hace-un-ano-falla "$HOY" falla 'la excepcion vencio el 2025-06-15' 'sin fallas' \
  < <(una 'excepcion-revision: 2025-06-15')
caso sin-fecha-falla "$HOY" falla "proyecto-caso\.md:[0-9]+ · excepcion sin 'excepcion-revision: AAAA-MM-DD'" 'sin fallas' \
  < <(una '')

# --- la fecha tiene que ser una fecha -------------------------------------------
caso fecha-que-no-existe "$HOY" falla 'no trae una fecha valida' 'sin fallas' \
  < <(una 'excepcion-revision: 2026-02-30')
caso mes-13 "$HOY" falla 'no trae una fecha valida' 'sin fallas' \
  < <(una 'excepcion-revision: 2026-13-01')
caso fecha-al-reves "$HOY" falla 'no trae una fecha valida' 'sin fallas' \
  < <(una 'excepcion-revision: 30-06-2027')
caso fecha-en-prosa "$HOY" falla 'no trae una fecha valida' 'sin fallas' \
  < <(una 'excepcion-revision: pronto')
caso fecha-con-cola "$HOY" falla 'no trae una fecha valida' 'sin fallas' \
  < <(una 'excepcion-revision: 2027-06-30, o antes si cambia el plan')
caso fecha-vacia "$HOY" falla 'no trae una fecha valida' 'sin fallas' \
  < <(una 'excepcion-revision:')
# `dod-revision:` es otro campo: no hace de fecha de una excepcion declarada.
caso dod-revision-no-cuenta "$HOY" falla "excepcion sin 'excepcion-revision" 'sin fallas' \
  < <(una 'dod-revision: 2027-06-30')

# --- formas en que hoy se escriben las excepciones ------------------------------
caso fecha-como-vineta "$HOY" pasa '1 excepcion\(es\) con fecha de revision vigente' "$CALLADO" \
  < <(una '- excepcion-revision: 2027-06-30')
caso fecha-con-sangria "$HOY" pasa '1 excepcion\(es\) con fecha de revision vigente' "$CALLADO" \
  < <(una '  excepcion-revision: 2027-06-30')
caso formato-de-una-linea "$HOY" pasa '1 excepcion\(es\)' "$CALLADO" \
  < <(printf '%s\n' '## Excepciones declaradas' ''   '- **Qué** se excepciona · **por qué** · **qué lo compensa** · **cuándo se revisa**'   '  excepcion-revision: 2027-01-31')
caso dos-con-fecha "$HOY" pasa '2 excepcion\(es\) con fecha de revision vigente' "$CALLADO" \
  < <(printf '%s\n' '## Excepciones declaradas' ''   '- **Qué:** primera.' '- **Cuándo se revisa:** en junio.' '- excepcion-revision: 2027-06-30' ''   '- **Qué:** segunda.' '- **Cuándo se revisa:** en enero.' '- excepcion-revision: 2027-01-31')
caso dos-y-una-sin-fecha "$HOY" falla "proyecto-caso\.md:14 · excepcion sin 'excepcion-revision" 'sin fallas' \
  < <(printf '%s\n' '## Excepciones declaradas' ''   '- **Qué:** primera.' '- excepcion-revision: 2027-06-30' ''   '- **Qué:** segunda, sin fecha.' '- **Cuándo se revisa:** cuando se pueda.')
caso una-con-dos-fechas "$HOY" falla 'trae 2 fechas de revision' 'sin fallas' \
  < <(printf '%s\n' '## Excepciones declaradas' ''   '- **Qué:** una sola.' '- excepcion-revision: 2027-06-30' '- excepcion-revision: 2028-06-30')
caso prosa-sin-fecha "$HOY" falla "excepcion sin 'excepcion-revision" 'sin fallas' \
  < <(printf '%s\n' '## Excepciones declaradas' '' 'El CI remoto no corre en este repositorio; se revisa a mano.')
caso prosa-con-fecha "$HOY" pasa '1 excepcion\(es\)' "$CALLADO" \
  < <(printf '%s\n' '## Excepciones declaradas' '' 'El CI remoto no corre en este repositorio; se revisa a mano.' 'excepcion-revision: 2027-06-30')
caso prosa-con-dos-fechas "$HOY" falla 'no se puede saber de cual es cada fecha' 'sin fallas' \
  < <(printf '%s\n' '## Excepciones declaradas' '' 'Primera cosa que no se cumple.' 'excepcion-revision: 2027-06-30' 'Segunda cosa.' 'excepcion-revision: 2027-07-31')
# Revision 1 · B-1: una segunda excepcion escrita con otras palabras no se cuela, y el
# texto antes de la primera no se ignora callado.
caso segunda-con-otras-palabras-sin-fecha "$HOY" falla "proyecto-caso\\.md:13 · excepcion sin 'excepcion-revision" 'sin fallas' \
  < <(printf '%s\n' '## Excepciones declaradas' '' '- **Qué:** una' '- excepcion-revision: 2027-06-30' '- **Qué se exime también:** otra sin fecha')
caso segunda-con-otras-palabras-con-fecha "$HOY" pasa '2 excepcion\(es\) con fecha de revision vigente' "$CALLADO" \
  < <(printf '%s\n' '## Excepciones declaradas' '' '- **Qué:** una' '- excepcion-revision: 2027-06-30' '- **Qué se exime también:** otra' '- excepcion-revision: 2027-07-31')
caso segunda-con-asterisco-y-sangria "$HOY" falla "proyecto-caso\\.md:13 · excepcion sin 'excepcion-revision" 'sin fallas' \
  < <(printf '%s\n' '## Excepciones declaradas' '' '- **Qué:** una' '- excepcion-revision: 2027-06-30' '  * **que mas:** otra sin fecha')
caso que-lo-compensa-no-abre "$HOY" pasa '1 excepcion\(es\)' "$CALLADO" \
  < <(printf '%s\n' '## Excepciones declaradas' '' '- **Qué:** una' '- **Qué lo compensa:** algo.' '- **Queda pendiente:** nada.' '- excepcion-revision: 2027-06-30')
caso texto-antes-de-la-primera "$HOY" falla 'proyecto-caso\.md:11 · hay texto antes de la primera excepcion' 'sin fallas' \
  < <(printf '%s\n' '## Excepciones declaradas' '' 'El CI remoto tampoco corre aqui.' '' '- **Qué:** una' '- excepcion-revision: 2027-06-30')
caso fecha-antes-del-bloque "$HOY" falla 'antes de la primera excepcion' 'sin fallas' \
  < <(printf '%s\n' '## Excepciones declaradas' '' 'excepcion-revision: 2027-06-30' '- **Qué:** la fecha quedo antes del bloque.')

# --- calendario: cambio de ano y bisiesto, sin `date -d` -------------------------
caso cruce-de-ano-30-dias "2027-12-31" pasa 'faltan 30 dias' 'FALLA' \
  < <(una 'excepcion-revision: 2028-01-30')
caso cruce-de-ano-31-dias "2027-12-31" pasa 'excepciones: sin fallas$' "$CALLADO" \
  < <(una 'excepcion-revision: 2028-01-31')
caso bisiesto-existe "2028-02-28" pasa 'faltan 1 dias' 'FALLA' \
  < <(una 'excepcion-revision: 2028-02-29')
caso no-bisiesto-no-existe "2027-02-01" falla 'no trae una fecha valida' 'sin fallas' \
  < <(una 'excepcion-revision: 2027-02-29')
caso febrero-bisiesto-cuenta-29 "2028-01-31" pasa 'faltan 30 dias' 'FALLA' \
  < <(una 'excepcion-revision: 2028-03-01')
caso febrero-comun-cuenta-28 "2027-01-31" pasa 'excepciones: sin fallas$' "$CALLADO" \
  < <(una 'excepcion-revision: 2027-03-03')

# --- lo que no se puede mirar, falla --------------------------------------------
caso hoy-ilegible "manana" falla 'NO SE PUDO COMPROBAR · no se pudo leer la fecha de hoy' 'sin fallas' \
  < <(una 'excepcion-revision: 2027-06-30')

# Un `date` aportado por el arbol que se comprueba no fija el dia, aunque este en el PATH.
proyecto date-propio \
  < <(una 'excepcion-revision: 2026-06-14')
mkdir -p "$TMP/date-propio/herramientas"
cp "$TMP/bin/date" "$TMP/date-propio/herramientas/date"
salida="$(cd "$TMP/date-propio" && PATH="$TMP/date-propio/herramientas:$PATH" CASO_HOY='2020-01-01' \
          "$BASH_BIN" "$EST/verificadores/excepciones.sh" 2>&1)"; codigo=$?
if [ "$codigo" -ne 0 ] && printf '%s\n' "$salida" | grep -q "'date' resuelve dentro del repositorio"; then
  echo "  ok    · date-dentro-del-repo (falla: resuelve dentro del repositorio)"; ok=$((ok+1))
else
  echo "  FALLA · date-dentro-del-repo (codigo=$codigo)"; printf '%s\n' "$salida" | sed 's/^/           /'
  fallos=$((fallos+1))
fi

# Ninguna variable del entorno adelanta ni atrasa el dia.
proyecto entorno \
  < <(una 'excepcion-revision: 2026-06-14')
salida="$(cd "$TMP/entorno" && PATH="$TMP/bin:$PATH" CASO_HOY="$HOY" hoy='2020-01-01' HOY='2020-01-01' \
          AVISO_DIAS=0 "$BASH_BIN" "$EST/verificadores/excepciones.sh" 2>&1)"; codigo=$?
if [ "$codigo" -ne 0 ] && printf '%s\n' "$salida" | grep -q 'la excepcion vencio el 2026-06-14'; then
  echo "  ok    · entorno-no-cambia-el-dia (falla: vencio)"; ok=$((ok+1))
else
  echo "  FALLA · entorno-no-cambia-el-dia (codigo=$codigo)"; printf '%s\n' "$salida" | sed 's/^/           /'
  fallos=$((fallos+1))
fi

# Fuera de git, y sin proyecto-<nombre>.md
mkdir -p "$TMP/nongit"
salida="$(cd "$TMP/nongit" && PATH="$TMP/bin:$PATH" CASO_HOY="$HOY" "$BASH_BIN" "$EST/verificadores/excepciones.sh" 2>&1)"; codigo=$?
if [ "$codigo" -ne 0 ] && printf '%s\n' "$salida" | grep -q 'fuera de un repositorio git'; then
  echo "  ok    · nongit (falla: fuera de un repositorio git)"; ok=$((ok+1))
else
  echo "  FALLA · nongit (codigo=$codigo)"; fallos=$((fallos+1))
fi
# Revision 1 · B-2: un segundo proyecto-*.md no tapa una excepcion vencida en el verdadero.
una 'excepcion-revision: 2026-06-14' | proyecto dos-proyectos
printf '%s\n' '# proyecto-aaa.md' '' '## Excepciones declaradas' '' '- ninguna' >"$TMP/dos-proyectos/proyecto-aaa.md"
salida="$(cd "$TMP/dos-proyectos" && PATH="$TMP/bin:$PATH" CASO_HOY="$HOY" "$BASH_BIN" "$EST/verificadores/excepciones.sh" 2>&1)"; codigo=$?
if [ "$codigo" -ne 0 ] && printf '%s\n' "$salida" | grep -q 'hay 2 archivos proyecto-\*\.md en la raiz: proyecto-aaa\.md proyecto-caso\.md' \
   && ! printf '%s\n' "$salida" | grep -q 'sin fallas'; then
  echo "  ok    · dos-proyectos (falla y nombra los dos)"; ok=$((ok+1))
else
  echo "  FALLA · dos-proyectos (codigo=$codigo)"; printf '%s\n' "$salida" | sed 's/^/           /'
  fallos=$((fallos+1))
fi
mkdir -p "$TMP/sin-proyecto"; git -C "$TMP/sin-proyecto" init -q
salida="$(cd "$TMP/sin-proyecto" && PATH="$TMP/bin:$PATH" CASO_HOY="$HOY" "$BASH_BIN" "$EST/verificadores/excepciones.sh" 2>&1)"; codigo=$?
if [ "$codigo" -ne 0 ] && printf '%s\n' "$salida" | grep -q 'no hay proyecto-<nombre>.md'; then
  echo "  ok    · sin-proyecto (falla: no hay proyecto-<nombre>.md)"; ok=$((ok+1))
else
  echo "  FALLA · sin-proyecto (codigo=$codigo)"; fallos=$((fallos+1))
fi

# --- donde corre: paso del piso, antes de la DoD ---------------------------------
if grep -qE '^[[:space:]]+run: bash \./verificadores/excepciones\.sh$' "$EST/.github/workflows/certificacion.yml" \
   && awk '/verificadores\/excepciones\.sh/{a=NR} /DoD declarada en proyecto/{b=NR} END{exit !(a>0 && b>a)}' "$EST/.github/workflows/certificacion.yml"; then
  echo "  ok    · piso-en-certificacion"; ok=$((ok+1))
else
  echo "  FALLA · piso-en-certificacion"; fallos=$((fallos+1))
fi
# La DoD sigue leyendo dod-revision: con su propia regla, sin cambios.
if grep -q 'REV="$(campo dod-revision "$PROY")"' "$EST/.github/workflows/certificacion.yml"; then
  echo "  ok    · dod-revision-intacto"; ok=$((ok+1))
else
  echo "  FALLA · dod-revision-intacto"; fallos=$((fallos+1))
fi

echo
if [ "$fallos" -gt 0 ]; then
  echo "casos-excepciones: $fallos FALLA(S) / $ok ok"
  exit 1
fi
echo "casos-excepciones: sin fallas ($ok ok)"
exit 0
