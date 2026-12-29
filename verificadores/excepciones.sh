#!/usr/bin/env bash
# Excepciones declaradas con fecha de revision (REQ-V52). Piso de `certificacion`.
#
# «Una excepcion que nadie revisa deja de ser excepcion y pasa a ser costumbre.»
# Hasta v0.1.15 la unica fecha que una maquina leia era `dod-revision:`. El cuarto
# campo de toda excepcion —cuando se revisa— era prosa: «2027-06-30, o antes si…»
# no vence nunca, porque nadie lo compara con el dia de hoy.
#
# Que exige: en la seccion «Excepciones declaradas» de `proyecto-<nombre>.md`,
#   - o la seccion dice `ninguna`,
#   - o cada excepcion lleva una linea propia
#         excepcion-revision: AAAA-MM-DD
#     Una excepcion empieza en la vineta `- **Qué…` del formato de cuatro campos, diga
#     lo que diga despues, salvo «Qué lo compensa», que es su tercer campo. El texto
#     antes de la primera excepcion no se ignora: FALLA.
#   - un solo `proyecto-*.md` en la raiz: con dos, uno podria tapar al verdadero.
#
# Que hace con la fecha (el dia se cuenta en UTC, igual que `dod-revision:`):
#   - faltan mas de 30 dias ... pasa callada
#   - faltan 30 o menos ...... AVISA y pasa (el mismo dia del vencimiento, tambien)
#   - ya paso ................ FALLA, desde el dia siguiente al vencimiento
#   - falta, o no es fecha ... FALLA
#
# No cambia `dod-revision:`, que sigue leyendo el paso de la DoD.
# Sin `date -d`: la resta de fechas es aritmetica entera, para Git Bash de Windows.
set -u
AVISO_DIAS=30
fallos=0
avisos=0

echo "== excepciones declaradas con fecha de revision =="

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "  FALLA · fuera de un repositorio git: no se dice ok sin mirar"
  echo "excepciones: 1 FALLA(S)"; exit 1
fi
raiz="$(git rev-parse --show-toplevel)"
cd "$raiz" || exit 1

# La fecha de hoy la da el entorno de quien certifica, no el arbol que se certifica.
bin="$(command -v date 2>/dev/null || true)"
case "$bin" in
  /*) : ;;
  *)  echo "  FALLA · NO SE PUDO COMPROBAR · 'date' no resuelve a un ejecutable"
      echo "excepciones: 1 FALLA(S)"; exit 1 ;;
esac
if [ "$(git -C "$(dirname "$bin")" rev-parse --show-toplevel 2>/dev/null || true)" = "$raiz" ]; then
  echo "  FALLA · NO SE PUDO COMPROBAR · 'date' resuelve dentro del repositorio"
  echo "excepciones: 1 FALLA(S)"; exit 1
fi

# es_fecha AAAA-MM-DD → 0 si es una fecha que existe en el calendario
es_fecha() {
  local f="$1" y m d tope
  [[ "$f" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || return 1
  y=$((10#${f:0:4})); m=$((10#${f:5:2})); d=$((10#${f:8:2}))
  [ "$m" -ge 1 ] && [ "$m" -le 12 ] || return 1
  case "$m" in
    4|6|9|11) tope=30 ;;
    2) if [ $((y % 4)) -eq 0 ] && { [ $((y % 100)) -ne 0 ] || [ $((y % 400)) -eq 0 ]; }
       then tope=29; else tope=28; fi ;;
    *) tope=31 ;;
  esac
  [ "$d" -ge 1 ] && [ "$d" -le "$tope" ]
}

# dia_juliano AAAA-MM-DD → numero de dia (calendario gregoriano)
dia_juliano() {
  local f="$1" y m d a yy mm
  y=$((10#${f:0:4})); m=$((10#${f:5:2})); d=$((10#${f:8:2}))
  a=$(( (14 - m) / 12 )); yy=$(( y + 4800 - a )); mm=$(( m + 12 * a - 3 ))
  echo $(( d + (153 * mm + 2) / 5 + 365 * yy + yy / 4 - yy / 100 + yy / 400 - 32045 ))
}

hoy="$(date -u +%F 2>/dev/null || true)"
if ! es_fecha "$hoy"; then
  echo "  FALLA · NO SE PUDO COMPROBAR · no se pudo leer la fecha de hoy"
  echo "excepciones: 1 FALLA(S)"; exit 1
fi
hoy_n="$(dia_juliano "$hoy")"

proyectos=(proyecto-*.md)
[ -e "${proyectos[0]}" ] || proyectos=()
if [ "${#proyectos[@]}" -gt 1 ]; then
  echo "  FALLA · hay ${#proyectos[@]} archivos proyecto-*.md en la raiz: ${proyectos[*]}"
  echo "           La capa de proyecto es UN archivo. Con mas de uno no se sabe cual vale,"
  echo "           y uno que diga 'ninguna' taparia una excepcion vencida en el otro."
  echo "excepciones: 1 FALLA(S)"; exit 1
fi
PROY="${proyectos[0]:-}"
if [ -z "$PROY" ]; then
  echo "  FALLA · no hay proyecto-<nombre>.md: no hay donde leer las excepciones"
  echo "excepciones: 1 FALLA(S)"; exit 1
fi

if ! tr -d '\r' < "$PROY" | grep -qE '^## Excepciones declaradas[[:space:]]*$'; then
  echo "  FALLA · $PROY no tiene la seccion «## Excepciones declaradas»."
  echo "           No se interpreta el silencio: o dice 'ninguna', o cada excepcion"
  echo "           lleva su 'excepcion-revision: AAAA-MM-DD'."
  echo "excepciones: 1 FALLA(S)"; exit 1
fi

# Lineas de la seccion, con su numero de linea en el archivo: «N<TAB>texto».
TAB="$(printf '\t')"
seccion="$(tr -d '\r' < "$PROY" | awk '
  /^## Excepciones declaradas[[:space:]]*$/ { f = 1; next }
  /^## / { f = 0 }
  f && $0 !~ /^[[:space:]]*$/ { print NR "\t" $0 }')"
# La frase de la plantilla no es contenido.
seccion="$(printf '%s\n' "$seccion" | grep -vE "^[0-9]+${TAB}Una por bloque\\. Sin este formato" || true)"

RE_NINGUNA="^[0-9]+${TAB}[-*]?[[:space:]]*[Nn]inguna\\.?[[:space:]]*\$"
# Abre excepcion toda vineta (o parrafo) que empieza con «**Qué»: `**Qué:**`,
# `**Qué** se excepciona`, `**Qué se exime tambien:**`. El corte tras la palabra evita
# que «**Queda…» cuente. «Qué lo compensa» es el tercer campo y no abre nada.
RE_INICIO="^[0-9]+${TAB}[[:space:]]*([-*+][[:space:]]+)?\\*\\*[[:space:]]*[Qq][Uu](é|É|e|E)([[:space:]:*]|\$)"
RE_COMPENSA="^[0-9]+${TAB}[[:space:]]*([-*+][[:space:]]+)?\\*\\*[[:space:]]*[Qq][Uu](é|É|e|E)[[:space:]]+lo[[:space:]]+compensa"
es_inicio() { [[ "$1" =~ $RE_INICIO ]] && ! [[ "$1" =~ $RE_COMPENSA ]]; }
RE_FECHA="^[0-9]+${TAB}[[:space:]]*(-[[:space:]]+)?excepcion-revision:"

if [ -z "$seccion" ]; then
  echo "  FALLA · la seccion «Excepciones declaradas» de $PROY esta vacia."
  echo "           No se interpreta el silencio: declara 'ninguna'."
  echo "excepciones: 1 FALLA(S)"; exit 1
fi

n_ninguna="$(printf '%s\n' "$seccion" | grep -cE "$RE_NINGUNA" || true)"
n_lineas="$(printf '%s\n' "$seccion" | grep -c . || true)"
if [ "$n_ninguna" -gt 0 ] && [ "$n_ninguna" -eq "$n_lineas" ]; then
  echo "  ok    · $PROY declara 'ninguna'"
  echo "excepciones: sin fallas"; exit 0
fi
if [ "$n_ninguna" -gt 0 ]; then
  echo "  FALLA · la seccion dice 'ninguna' y ademas trae texto. O es ninguna, o cada"
  echo "           excepcion lleva su 'excepcion-revision: AAAA-MM-DD'."
  fallos=$((fallos+1))
fi

# revisar_fecha <numero de linea> <valor>
revisar_fecha() {
  local nl="$1" valor="$2" resta
  if ! es_fecha "$valor"; then
    echo "  FALLA · $PROY:$nl · 'excepcion-revision:' no trae una fecha valida (AAAA-MM-DD)"
    fallos=$((fallos+1)); return
  fi
  resta=$(( $(dia_juliano "$valor") - hoy_n ))
  if [ "$resta" -lt 0 ]; then
    echo "  FALLA · $PROY:$nl · la excepcion vencio el $valor (hoy $hoy)."
    echo "           Se revisa: o se retira, o se vuelve a justificar y se mueve la fecha."
    fallos=$((fallos+1))
  elif [ "$resta" -eq 0 ]; then
    echo "  aviso · $PROY:$nl · la excepcion vence HOY ($valor). Manana falla."
    avisos=$((avisos+1))
  elif [ "$resta" -le "$AVISO_DIAS" ]; then
    echo "  aviso · $PROY:$nl · la excepcion vence el $valor (faltan $resta dias)"
    avisos=$((avisos+1))
  fi
}

# Se recorre la seccion por bloques. Sin ninguna vineta `- **Qué**`, todo el texto
# cuenta como una sola excepcion: prosa sin formato tambien necesita su fecha.
bloques=0; fechas_bloque=0; inicio_bloque=0; total_fechas=0
cerrar_bloque() {
  [ "$bloques" -gt 0 ] || return 0
  if [ "$fechas_bloque" -eq 0 ]; then
    echo "  FALLA · $PROY:$inicio_bloque · excepcion sin 'excepcion-revision: AAAA-MM-DD'"
    fallos=$((fallos+1))
  elif [ "$fechas_bloque" -gt 1 ] && [ "$hay_inicios" -eq 0 ]; then
    echo "  FALLA · $PROY:$inicio_bloque · hay $fechas_bloque fechas de revision y ninguna excepcion empieza"
    echo "           con la vineta '- **Qué**': no se puede saber de cual es cada fecha"
    fallos=$((fallos+1))
  elif [ "$fechas_bloque" -gt 1 ]; then
    echo "  FALLA · $PROY:$inicio_bloque · la excepcion trae $fechas_bloque fechas de revision; lleva una"
    fallos=$((fallos+1))
  fi
}
hay_inicios=0
while IFS= read -r l; do
  if es_inicio "$l"; then hay_inicios=$((hay_inicios+1)); fi
done <<< "$seccion"
texto_previo=no
if [ "$hay_inicios" -eq 0 ]; then
  bloques=1; inicio_bloque="$(printf '%s\n' "$seccion" | head -1 | cut -f1)"
fi
while IFS= read -r l; do
  [ -n "$l" ] || continue
  nl="${l%%${TAB}*}"
  # Comparaciones con el propio bash: sin un proceso por linea de la seccion.
  if [[ "$l" =~ $RE_NINGUNA ]]; then continue; fi
  if es_inicio "$l"; then
    cerrar_bloque
    bloques=$((bloques+1)); fechas_bloque=0; inicio_bloque="$nl"
    continue
  fi
  if [[ "$l" =~ $RE_FECHA ]]; then
    valor="${l#*excepcion-revision:}"
    valor="${valor#"${valor%%[![:space:]]*}"}"; valor="${valor%"${valor##*[![:space:]]}"}"
    total_fechas=$((total_fechas+1))
    if [ "$bloques" -eq 0 ]; then
      echo "  FALLA · $PROY:$nl · 'excepcion-revision:' antes de la primera excepcion (- **Qué**)"
      fallos=$((fallos+1))
    else
      fechas_bloque=$((fechas_bloque+1))
    fi
    revisar_fecha "$nl" "$valor"
    continue
  fi
  if [ "$bloques" -eq 0 ] && [ "$texto_previo" = "no" ]; then
    texto_previo=si
    echo "  FALLA · $PROY:$nl · hay texto antes de la primera excepcion (- **Qué**)"
    echo "           Si es una excepcion, le falta su forma y su fecha. Si no lo es, va fuera"
    echo "           de la seccion."
    fallos=$((fallos+1))
  fi
done <<< "$seccion"
cerrar_bloque

if [ "$fallos" -gt 0 ]; then
  echo
  echo "  Cada excepcion declarada lleva una linea propia, dentro de su bloque:"
  echo "      excepcion-revision: AAAA-MM-DD"
  echo "  Es la fecha en que se vuelve a justificar o se retira. La prosa de «cuando se"
  echo "  revisa» puede seguir diciendo de que depende; la fecha es lo que se compara."
  echo "excepciones: $fallos FALLA(S)"; exit 1
fi
if [ "$avisos" -gt 0 ]; then
  echo "  ok    · $bloques excepcion(es) con fecha de revision vigente"
  echo "excepciones: sin fallas ($avisos aviso(s))"; exit 0
fi
echo "  ok    · $bloques excepcion(es) con fecha de revision vigente"
echo "excepciones: sin fallas"; exit 0
