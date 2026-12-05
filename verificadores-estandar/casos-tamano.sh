#!/usr/bin/env bash
# Casos verde/rojo de verificadores/tamano.sh (V-50). No viaja.
set -u
cd "$(dirname "$0")/.."
EST="$PWD"
BASH_BIN="${BASH_BIN:-bash}"
fallos=0
ok=0

echo "== casos tamano.sh (V-50) =="

TMP="$(mktemp -d "${TMPDIR:-/tmp}/alma-casos-tam.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

ok_uno() { echo "  ok    · $1"; ok=$((ok+1)); }
falla_uno() { echo "  FALLA · $1"; fallos=$((fallos+1)); }

repo() {
  local d="$1"
  mkdir -p "$d"
  git -C "$d" init -q
  git -C "$d" config user.name 'Caso'
  git -C "$d" config user.email 'caso@example.test'
  git -C "$d" checkout -q -b main
}

# Archivo de N lineas (contenido medible)
llenar() {
  local f="$1" n="$2" i=0
  : >"$f"
  while [ "$i" -lt "$n" ]; do
    echo "linea-$i" >>"$f"
    i=$((i+1))
  done
}

correr() {
  local d="$1"; shift
  (cd "$d" && EVENT=pull_request BASE_SHA="${BASE_SHA:-}" HEAD_SHA="$(git rev-parse HEAD)" \
    "$BASH_BIN" "$EST/verificadores/tamano.sh" "$@")
}

# --- fuera de git ----------------------------------------------------------
mkdir -p "$TMP/nogit"
if ! (cd "$TMP/nogit" && "$BASH_BIN" "$EST/verificadores/tamano.sh") >/dev/null 2>&1; then
  ok_uno 'fuera-de-git'
else
  falla_uno 'fuera-de-git: debia fallar'
fi

# --- --init sobre existente ------------------------------------------------
repo "$TMP/init-existe"
mkdir -p "$TMP/init-existe/.alma"
echo '900 big.sh' >"$TMP/init-existe/.alma/techos-tamano"
llenar "$TMP/init-existe/big.sh" 900
git -C "$TMP/init-existe" add .
git -C "$TMP/init-existe" commit -qm 'base'
if ! (cd "$TMP/init-existe" && "$BASH_BIN" "$EST/verificadores/tamano.sh" --init) >/dev/null 2>&1; then
  ok_uno 'init-sobre-existente'
else
  falla_uno 'init-sobre-existente: debia fallar'
fi

# --- archivo nuevo > 800 sin techos ----------------------------------------
repo "$TMP/nuevo-grande"
llenar "$TMP/nuevo-grande/x.sh" 850
git -C "$TMP/nuevo-grande" add .
git -C "$TMP/nuevo-grande" commit -qm 'grande'
# sin base de techos: falla por sin techo
if ! (cd "$TMP/nuevo-grande" && "$BASH_BIN" "$EST/verificadores/tamano.sh") >/dev/null 2>&1; then
  ok_uno 'archivo-nuevo-gt800'
else
  falla_uno 'archivo-nuevo-gt800: debia fallar'
fi

# --- crecer sobre el techo -------------------------------------------------
repo "$TMP/crece"
mkdir -p "$TMP/crece/.alma"
llenar "$TMP/crece/a.sh" 850
printf '%s\n' '850 a.sh' >"$TMP/crece/.alma/techos-tamano"
git -C "$TMP/crece" add .
git -C "$TMP/crece" commit -qm 'base techo'
BASE="$(git -C "$TMP/crece" rev-parse HEAD)"
git -C "$TMP/crece" update-ref refs/remotes/origin/main "$BASE"
llenar "$TMP/crece/a.sh" 900
git -C "$TMP/crece" add a.sh
git -C "$TMP/crece" commit -qm 'crece'
if ! BASE_SHA="$BASE" correr "$TMP/crece" >/dev/null 2>&1; then
  ok_uno 'crece-sobre-techo'
else
  falla_uno 'crece-sobre-techo: debia fallar'
fi

# --- techo por encima del tamano -------------------------------------------
repo "$TMP/techo-alto"
mkdir -p "$TMP/techo-alto/.alma"
llenar "$TMP/techo-alto/a.sh" 850
printf '%s\n' '900 a.sh' >"$TMP/techo-alto/.alma/techos-tamano"
git -C "$TMP/techo-alto" add .
git -C "$TMP/techo-alto" commit -qm 'base'
BASE="$(git -C "$TMP/techo-alto" rev-parse HEAD)"
# bajar el archivo sin bajar el techo
llenar "$TMP/techo-alto/a.sh" 850
# techo sigue en 900 > 850 — en el mismo arbol base ya falla
if ! BASE_SHA="$BASE" correr "$TMP/techo-alto" >/dev/null 2>&1; then
  ok_uno 'techo-sobre-tamano'
else
  falla_uno 'techo-sobre-tamano: debia fallar'
fi

# Ajuste: en el commit base el techo 900 > size 850 ya falla al certificar ese arbol.
# El caso pide el trinquete: techo > tamano. Ok.

# --- entrada nueva sin renombre --------------------------------------------
repo "$TMP/entrada-nueva"
mkdir -p "$TMP/entrada-nueva/.alma"
llenar "$TMP/entrada-nueva/a.sh" 850
printf '%s\n' '850 a.sh' >"$TMP/entrada-nueva/.alma/techos-tamano"
git -C "$TMP/entrada-nueva" add .
git -C "$TMP/entrada-nueva" commit -qm 'base'
BASE="$(git -C "$TMP/entrada-nueva" rev-parse HEAD)"
llenar "$TMP/entrada-nueva/b.sh" 850
printf '%s\n' '850 a.sh' '850 b.sh' >"$TMP/entrada-nueva/.alma/techos-tamano"
git -C "$TMP/entrada-nueva" add .
git -C "$TMP/entrada-nueva" commit -qm 'nueva entrada'
if ! BASE_SHA="$BASE" correr "$TMP/entrada-nueva" >/dev/null 2>&1; then
  ok_uno 'entrada-nueva-sin-renombre'
else
  falla_uno 'entrada-nueva-sin-renombre: debia fallar'
fi

# --- renombre emparejado ---------------------------------------------------
repo "$TMP/renombre"
mkdir -p "$TMP/renombre/.alma"
llenar "$TMP/renombre/viejo.sh" 850
printf '%s\n' '850 viejo.sh' >"$TMP/renombre/.alma/techos-tamano"
git -C "$TMP/renombre" add .
git -C "$TMP/renombre" commit -qm 'base'
BASE="$(git -C "$TMP/renombre" rev-parse HEAD)"
git -C "$TMP/renombre" mv viejo.sh nuevo.sh
printf '%s\n' '850 nuevo.sh' >"$TMP/renombre/.alma/techos-tamano"
git -C "$TMP/renombre" add .alma/techos-tamano
git -C "$TMP/renombre" commit -qm 'renombra'
if BASE_SHA="$BASE" correr "$TMP/renombre" >/dev/null 2>&1; then
  ok_uno 'renombre-emparejado'
else
  falla_uno 'renombre-emparejado: debia pasar'
fi

# --- borrar el archivo de techos (con archivo > 800) ------------------------
repo "$TMP/borra-techos"
mkdir -p "$TMP/borra-techos/.alma"
llenar "$TMP/borra-techos/a.sh" 850
printf '%s\n' '850 a.sh' >"$TMP/borra-techos/.alma/techos-tamano"
git -C "$TMP/borra-techos" add .
git -C "$TMP/borra-techos" commit -qm 'base'
BASE="$(git -C "$TMP/borra-techos" rev-parse HEAD)"
git -C "$TMP/borra-techos" rm -q .alma/techos-tamano
git -C "$TMP/borra-techos" commit -qm 'borra techos'
if ! BASE_SHA="$BASE" correr "$TMP/borra-techos" >/dev/null 2>&1; then
  ok_uno 'borra-techos'
else
  falla_uno 'borra-techos: debia fallar'
fi

# --- verde: techo exacto ---------------------------------------------------
repo "$TMP/verde"
mkdir -p "$TMP/verde/.alma"
llenar "$TMP/verde/a.sh" 850
printf '%s\n' '850 a.sh' >"$TMP/verde/.alma/techos-tamano"
git -C "$TMP/verde" add .
git -C "$TMP/verde" commit -qm 'base'
BASE="$(git -C "$TMP/verde" rev-parse HEAD)"
# segundo commit sin tocar techos ni tamano
echo '# c' >>"$TMP/verde/a.sh"
# ahora 851 lineas — hay que subir... no, techo exacto se rompe. Mejor commit vacio de docs
git -C "$TMP/verde" checkout -q -- a.sh
printf '%s\n' 'nota' >"$TMP/verde/nota.md"
git -C "$TMP/verde" add nota.md
git -C "$TMP/verde" commit -qm 'doc'
if BASE_SHA="$BASE" correr "$TMP/verde" >/dev/null 2>&1; then
  ok_uno 'verde-techo-exacto'
else
  falla_uno 'verde-techo-exacto: debia pasar'
fi

# --- --diff avisa y sale 0 -------------------------------------------------
repo "$TMP/diff-aviso"
llenar "$TMP/diff-aviso/x.sh" 850
git -C "$TMP/diff-aviso" add .
git -C "$TMP/diff-aviso" commit -qm 'grande'
if (cd "$TMP/diff-aviso" && "$BASH_BIN" "$EST/verificadores/tamano.sh" --diff) >/dev/null 2>&1; then
  ok_uno 'diff-avisa-exit0'
else
  falla_uno 'diff-avisa-exit0: debia salir 0 con aviso'
fi

# --- registro: ya no se admite (archivo > techo + evasión) -----------------
repo "$TMP/registro-prohibido"
mkdir -p "$TMP/registro-prohibido/.alma"
llenar "$TMP/registro-prohibido/a.sh" 900
printf '%s\n' '850 a.sh' 'registro: a.sh' >"$TMP/registro-prohibido/.alma/techos-tamano"
git -C "$TMP/registro-prohibido" add .
git -C "$TMP/registro-prohibido" commit -qm 'base con registro'
BASE="$(git -C "$TMP/registro-prohibido" rev-parse HEAD)"
if ! BASE_SHA="$BASE" correr "$TMP/registro-prohibido" >/dev/null 2>&1; then
  ok_uno 'registro-ya-no-se-admite'
else
  falla_uno 'registro-ya-no-se-admite: debia fallar'
fi

echo
if [ "$fallos" -gt 0 ]; then
  echo "casos-tamano: $fallos FALLA(S) / $ok ok"
  exit 1
fi
echo "casos-tamano: sin fallas ($ok ok)"
exit 0
