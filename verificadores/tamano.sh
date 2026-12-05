#!/usr/bin/env bash
# Techos de tamano de archivo. Un verificador, dos llamadores (D-C32):
#   --diff  · lo invoca el hook. AVISA, no bloquea (D-C44).
#   sin arg · lo invoca el job `certificacion`. BLOQUEA.
#   --init  · escribe .alma/techos-tamano con los >800 actuales (a mano; se niega si existe).
#
# Trinquete: el techo solo baja. Entrada nueva en el archivo de techos respecto de la
# base del rango → FALLA, salvo renombre emparejado por git diff -M con techo ≤ al anterior.
# Sin dependencias: bash + coreutils + git.
set -u

fallos=0
avisos=0
CON_DIFF=0
MODO_INIT=0
CEROS='0000000000000000000000000000000000000000'
TECHOS_REL='.alma/techos-tamano'
LIMITE_SIN_TECHO=800
LIMITE_DURO=1500

err() {
  if [ "$CON_DIFF" -eq 1 ]; then
    echo "  aviso · $*"; avisos=$((avisos+1))
  else
    echo "  FALLA · $*"; fallos=$((fallos+1))
  fi
}
ok() { echo "  ok    · $*"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --diff) CON_DIFF=1; shift ;;
    --init) MODO_INIT=1; shift ;;
    -h|--help)
      cat <<'EOF'
Uso:
  bash verificadores/tamano.sh [--diff]
  bash verificadores/tamano.sh --init

  --diff  mismo analisis; FALLA se degrada a aviso y el exit es 0 (D-C44).
  --init  escribe .alma/techos-tamano con los tamaños actuales > 800. Se niega si existe.
EOF
      exit 0 ;;
    *) echo "  FALLA · flag desconocido: $1 (usa --help)"; exit 1 ;;
  esac
done

echo "== techos de tamano =="

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "  FALLA · fuera de un repositorio git: no se puede mirar el indice, y no se"
  echo "           dice ok sin mirar"
  echo "tamano: 1 FALLA(S)"; exit 1
fi
cd "$(git rev-parse --show-toplevel)" || exit 1

exento_ext() {
  case "$1" in
    *.md|*.json|*.lock|*.svg|*.png|*.jpg|*.jpeg|*.gif|*.webp|*.ico|*.pdf|*.jsonl|*.csv|*.map|*.txt) return 0 ;;
    *) return 1 ;;
  esac
}

lineas_de() {
  local f="$1"
  if [ -f "$f" ]; then
    wc -l < "$f" | tr -d ' '
  else
    echo 0
  fi
}

# --- --init ---------------------------------------------------------------
if [ "$MODO_INIT" -eq 1 ]; then
  if [ -e "$TECHOS_REL" ]; then
    echo "  FALLA · $TECHOS_REL ya existe; --init no lo sobrescribe"
    echo "tamano: 1 FALLA(S)"; exit 1
  fi
  mkdir -p .alma
  {
    echo "# Techos de tamano (lineas). Generado por verificadores/tamano.sh --init."
    echo "# Formato: <techo> <ruta>   |   registro: <ruta>   |   # comentario"
    git ls-files | while IFS= read -r f; do
      exento_ext "$f" && continue
      [ -f "$f" ] || continue
      n="$(lineas_de "$f")"
      if [ "$n" -gt "$LIMITE_SIN_TECHO" ]; then
        printf '%s %s\n' "$n" "$f"
      fi
    done
  } >"$TECHOS_REL"
  echo "  ok    · escrito $TECHOS_REL"
  echo "tamano: sin fallas (init)"
  exit 0
fi

# parsear_techos ARCHIVO OUT_FILE
# Escribe lineas T|n|ruta o R|ruta. Exit: 0 ok, 1 ausente, 2 no parsea (mensaje en stderr).
parsear_techos() {
  local archivo="$1" out="$2"
  : >"$out"
  if [ ! -f "$archivo" ]; then
    return 1
  fi
  local linea n rest ruta
  while IFS= read -r linea || [ -n "$linea" ]; do
    linea="${linea%$'\r'}"
    case "$linea" in
      ''|\#*) continue ;;
    esac
    if printf '%s\n' "$linea" | grep -qE '^registro:[[:space:]]+'; then
      ruta="$(printf '%s\n' "$linea" | sed -E 's/^registro:[[:space:]]+//')"
      if [ -z "$ruta" ]; then
        echo "linea invalida: $linea" >&2
        return 2
      fi
      printf 'R|%s\n' "$ruta" >>"$out"
      continue
    fi
    n="${linea%% *}"
    rest="${linea#* }"
    if ! printf '%s\n' "$n" | grep -qE '^[0-9]+$' || [ -z "$rest" ] || [ "$rest" = "$linea" ]; then
      echo "linea invalida: $linea" >&2
      return 2
    fi
    printf 'T|%s|%s\n' "$n" "$rest" >>"$out"
  done <"$archivo"
  return 0
}

TMP_ACT="$(mktemp "${TMPDIR:-/tmp}/alma-tamano-act.XXXXXX")"
TMP_BASE_PARSED="$(mktemp "${TMPDIR:-/tmp}/alma-tamano-bp.XXXXXX")"
TMP_BASE_FILE=""
TMP_ERR="$(mktemp "${TMPDIR:-/tmp}/alma-tamano-err.XXXXXX")"
cleanup() {
  rm -f "$TMP_ACT" "$TMP_BASE_PARSED" "$TMP_ERR"
  [ -n "${TMP_BASE_FILE:-}" ] && rm -f "$TMP_BASE_FILE"
}
trap cleanup EXIT

PARSE_EC=0
if [ -f "$TECHOS_REL" ]; then
  parsear_techos "$TECHOS_REL" "$TMP_ACT" 2>"$TMP_ERR" || PARSE_EC=$?
  if [ "$PARSE_EC" -eq 2 ]; then
    err "archivo de techos no parsea: $(tr '\n' ' ' <"$TMP_ERR")"
    if [ "$fallos" -gt 0 ]; then
      echo "tamano: $fallos FALLA(S)"; exit 1
    fi
    echo "tamano: sin fallas ($avisos aviso/s)"; exit 0
  fi
fi

techo_de() {
  # busca T|n|ruta exacta en archivo parseado
  local archivo="$1" ruta="$2"
  awk -F'|' -v r="$ruta" '$1=="T" && $3==r { print $2; exit }' "$archivo"
}

es_registro() {
  local ruta="$1"
  awk -F'|' -v r="$ruta" '$1=="R" && $2==r { found=1; exit } END { exit !found }' "$TMP_ACT" 2>/dev/null
}

listar_techos() {
  awk -F'|' '$1=="T" { print $3 }' "$1"
}

# --- resolver base del rango (misma logica que sesion.sh) -----------------
BASE_R=""
HEAD_R="HEAD"
resolver_rango() {
  local EVENT="${EVENT:-${GITHUB_EVENT_NAME:-}}"
  local a="" b=""
  if [ "$CON_DIFF" -eq 1 ]; then
    if git rev-parse --verify HEAD^{commit} >/dev/null 2>&1; then
      BASE_R="$(git rev-parse HEAD)"
      HEAD_R="HEAD"
    fi
    return 0
  fi
  if [ "$EVENT" = "pull_request" ]; then
    a="${BASE_SHA:-}"
    b="${HEAD_SHA:-${GITHUB_SHA:-HEAD}}"
  else
    a="${BEFORE:-${GITHUB_EVENT_BEFORE:-}}"
    b="${AFTER:-${GITHUB_SHA:-HEAD}}"
  fi
  if [ -n "$b" ] && git rev-parse --verify "$b^{commit}" >/dev/null 2>&1; then
    HEAD_R="$(git rev-parse "$b^{commit}")"
  else
    HEAD_R="$(git rev-parse HEAD)"
  fi
  if [ -z "$a" ] || [ "$a" = "$CEROS" ]; then
    local base=""
    if git rev-parse --verify origin/HEAD >/dev/null 2>&1; then
      base="$(git rev-parse origin/HEAD)"
    elif git rev-parse --verify origin/main >/dev/null 2>&1; then
      base="$(git rev-parse origin/main)"
    fi
    BASE_R="$base"
  else
    if ! git rev-parse --verify "$a^{commit}" >/dev/null 2>&1; then
      git fetch --no-tags origin "$a" >/dev/null 2>&1 || true
    fi
    if git rev-parse --verify "$a^{commit}" >/dev/null 2>&1; then
      BASE_R="$(git rev-parse "$a^{commit}")"
    else
      BASE_R=""
    fi
  fi
}
resolver_rango

# Techos en la base
if [ -n "$BASE_R" ] && git cat-file -e "$BASE_R:$TECHOS_REL" 2>/dev/null; then
  TMP_BASE_FILE="$(mktemp "${TMPDIR:-/tmp}/alma-tamano-bf.XXXXXX")"
  git show "$BASE_R:$TECHOS_REL" >"$TMP_BASE_FILE"
  BASE_PARSE_EC=0
  parsear_techos "$TMP_BASE_FILE" "$TMP_BASE_PARSED" 2>"$TMP_ERR" || BASE_PARSE_EC=$?
  if [ "$BASE_PARSE_EC" -eq 2 ]; then
    err "techos en la base del rango no parsean"
  fi
else
  : >"$TMP_BASE_PARSED"
fi

# Renombres: nueva -> vieja
REN_FILE="$(mktemp "${TMPDIR:-/tmp}/alma-tamano-ren.XXXXXX")"
trap 'cleanup; rm -f "$REN_FILE"' EXIT
: >"$REN_FILE"
if [ -n "$BASE_R" ]; then
  git diff -M --name-status "$BASE_R" "$HEAD_R" 2>/dev/null | while IFS=$'\t' read -r st old new; do
    case "$st" in
      R*)
        [ -n "${new:-}" ] && printf '%s\t%s\n' "$new" "$old" >>"$REN_FILE"
        ;;
    esac
  done
fi

vieja_de_renombre() {
  awk -F'\t' -v n="$1" '$1==n { print $2; exit }' "$REN_FILE"
}

fue_renombrada_desde() {
  # $1 = ruta vieja: ¿alguna nueva apunta a ella?
  awk -F'\t' -v v="$1" '$2==v { found=1; exit } END { exit !found }' "$REN_FILE"
}

# --- 1 · archivos medidos vs techos ---------------------------------------
hay_medido_grande=0
medidos=0
n_techos=0
[ -s "$TMP_ACT" ] && n_techos="$(awk -F'|' '$1=="T" { c++ } END { print c+0 }' "$TMP_ACT")"

while IFS= read -r f; do
  exento_ext "$f" && continue
  if [ -s "$TMP_ACT" ] && es_registro "$f"; then
    continue
  fi
  [ -f "$f" ] || continue
  medidos=$((medidos+1))
  n="$(lineas_de "$f")"
  techo=""
  if [ -s "$TMP_ACT" ]; then
    techo="$(techo_de "$TMP_ACT" "$f")"
  fi
  if [ -z "$techo" ]; then
    if [ "$n" -gt "$LIMITE_DURO" ]; then
      err "$f tiene $n lineas (> $LIMITE_DURO) sin techo en $TECHOS_REL"
      hay_medido_grande=1
    elif [ "$n" -gt "$LIMITE_SIN_TECHO" ]; then
      err "$f tiene $n lineas (> $LIMITE_SIN_TECHO) sin techo en $TECHOS_REL"
      hay_medido_grande=1
    fi
  else
    if [ "$n" -gt "$techo" ]; then
      err "$f tiene $n lineas, supera el techo $techo"
    fi
    if [ "$techo" -gt "$n" ]; then
      err "$f: techo $techo > tamano actual $n (el techo solo baja; bajalo en este mismo cambio)"
    fi
  fi
done < <(git ls-files)

if [ ! -f "$TECHOS_REL" ]; then
  if [ "$hay_medido_grande" -eq 0 ]; then
    ok "sin $TECHOS_REL y ningun archivo medido supera $LIMITE_SIN_TECHO"
  fi
else
  ok "techos leidos ($medidos archivos medidos, $n_techos techos)"
fi

# --- 2 · entradas nuevas / eliminadas respecto de la base -----------------
# Si la base no tenia archivo de techos, es adopcion inicial: solo tamanos.
base_tenia_techos=0
[ -s "$TMP_BASE_PARSED" ] && base_tenia_techos=1

if [ -n "$BASE_R" ] && [ -f "$TECHOS_REL" ] && [ "$base_tenia_techos" -eq 1 ]; then
  while IFS= read -r ruta; do
    [ -z "$ruta" ] && continue
    t_act="$(techo_de "$TMP_ACT" "$ruta")"
    t_base="$(techo_de "$TMP_BASE_PARSED" "$ruta")"
    if [ -z "$t_base" ]; then
      vieja="$(vieja_de_renombre "$ruta")"
      if [ -n "$vieja" ]; then
        t_vieja="$(techo_de "$TMP_BASE_PARSED" "$vieja")"
        if [ -n "$t_vieja" ]; then
          if [ "$t_act" -le "$t_vieja" ]; then
            ok "renombre $vieja → $ruta con techo $t_act ≤ $t_vieja"
          else
            err "renombre $vieja → $ruta: techo nuevo $t_act > anterior $t_vieja"
          fi
        else
          err "entrada nueva en techos sin renombre emparejado: $ruta ($t_act)"
        fi
      else
        err "entrada nueva en techos sin renombre emparejado: $ruta ($t_act)"
      fi
    else
      if [ "$t_act" -gt "$t_base" ]; then
        err "$ruta: techo subio de $t_base a $t_act (solo baja)"
      fi
    fi
  done < <(listar_techos "$TMP_ACT")

  while IFS= read -r ruta; do
    [ -z "$ruta" ] && continue
    t_act="$(techo_de "$TMP_ACT" "$ruta")"
    if [ -z "$t_act" ]; then
      if fue_renombrada_desde "$ruta"; then
        continue
      fi
      if [ ! -f "$ruta" ]; then
        ok "techo eliminado: $ruta ya no existe"
      else
        n="$(lineas_de "$ruta")"
        if [ "$n" -le "$LIMITE_SIN_TECHO" ]; then
          ok "techo eliminado: $ruta quedo en $n (≤ $LIMITE_SIN_TECHO)"
        else
          err "techo eliminado de $ruta pero el archivo sigue con $n lineas (> $LIMITE_SIN_TECHO)"
        fi
      fi
    fi
  done < <(listar_techos "$TMP_BASE_PARSED")
elif [ -f "$TECHOS_REL" ] && [ "$base_tenia_techos" -eq 0 ]; then
  ok "adopcion inicial de techos (la base no los tenia): solo tamanos"
elif [ -z "$BASE_R" ] && [ -f "$TECHOS_REL" ]; then
  ok "sin base de rango: solo se comprueban techos contra tamanos"
fi

if [ "$fallos" -eq 0 ]; then
  echo "tamano: sin fallas${avisos:+ ($avisos aviso/s)}"
  exit 0
fi
echo "tamano: $fallos FALLA(S)"
exit 1
