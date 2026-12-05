#!/usr/bin/env bash
# Casos del indice de reglas en coherencia.sh (V-50 §6). No viaja.
# Invoca el mismo script con SOLO_INDICE=1 y REGLAS_DIR / README_REGLAS.
set -u
cd "$(dirname "$0")/.."
EST="$PWD"
BASH_BIN="${BASH_BIN:-bash}"
fallos=0
ok=0

echo "== casos coherencia indice de reglas (V-50) =="

TMP="$(mktemp -d "${TMPDIR:-/tmp}/alma-casos-idx.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

ok_uno() { echo "  ok    · $1"; ok=$((ok+1)); }
falla_uno() { echo "  FALLA · $1"; fallos=$((fallos+1)); }

correr_indice() {
  local dir="$1"
  (cd "$EST" && SOLO_INDICE=1 REGLAS_DIR="$dir" README_REGLAS="$dir/README.md" \
    "$BASH_BIN" verificadores-estandar/coherencia.sh)
}

# Verde: README menciona todas
mkdir -p "$TMP/verde/anexos"
printf '%s\n' '# Reglas' 'Lee `backend.md` y `anexos/laravel.md`.' >"$TMP/verde/README.md"
printf '%s\n' '# b' >"$TMP/verde/backend.md"
printf '%s\n' '# l' >"$TMP/verde/anexos/laravel.md"
if correr_indice "$TMP/verde" >/dev/null 2>&1; then
  ok_uno 'verde-indice-completo'
else
  falla_uno 'verde-indice-completo: debia pasar'
fi

# Rojo: regla no indexada
mkdir -p "$TMP/no-idx"
printf '%s\n' '# Reglas' 'Lee `backend.md`.' >"$TMP/no-idx/README.md"
printf '%s\n' '# b' >"$TMP/no-idx/backend.md"
printf '%s\n' '# huerfana' >"$TMP/no-idx/huerfana.md"
if ! correr_indice "$TMP/no-idx" >/dev/null 2>&1; then
  ok_uno 'rojo-regla-no-indexada'
else
  falla_uno 'rojo-regla-no-indexada: debia fallar'
fi

# Rojo: referencia rota
mkdir -p "$TMP/rota"
printf '%s\n' '# Reglas' 'Lee `backend.md` y `fantasma.md`.' >"$TMP/rota/README.md"
printf '%s\n' '# b' >"$TMP/rota/backend.md"
if ! correr_indice "$TMP/rota" >/dev/null 2>&1; then
  ok_uno 'rojo-referencia-rota'
else
  falla_uno 'rojo-referencia-rota: debia fallar'
fi

echo
if [ "$fallos" -gt 0 ]; then
  echo "casos-coherencia-indice: $fallos FALLA(S) / $ok ok"
  exit 1
fi
echo "casos-coherencia-indice: sin fallas ($ok ok)"
exit 0
