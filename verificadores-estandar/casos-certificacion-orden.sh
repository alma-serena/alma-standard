#!/usr/bin/env bash
# Casos del orden del catálogo en certificacion.yml (V-51 / REQ-V51).
# Comprueba el YAML: con anexo PHP el catálogo no puede ir incondicional
# antes de composer install. No viaja al consumidor.
set -u
cd "$(dirname "$0")/.."
EST="$PWD"
fallos=0
ok=0

echo "== casos certificacion.yml orden catalogo (V-51) =="

TMP="$(mktemp -d "${TMPDIR:-/tmp}/alma-casos-ord.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

# Lee un workflow YAML y verifica el invariante V-51:
# - Si existe «composer install» del anexo, no puede haber una invocación a
#   catalogo.sh ANTES de ese paso sin condición que excluya activar=si.
# - Debe existir una invocación a catalogo.sh DESPUÉS de composer install
#   condicionada a activar == 'si' (o el workflow no tiene anexo composer).
#
# Salida: 0 = orden correcto; 1 = orden incorrecto / incompleto.
comprobar_orden() {
  local yml="$1"
  awk '
    BEGIN {
      paso = 0
      en_paso = 0
      name = ""
      cond = ""
      run = ""
      composer_paso = 0
      cat_antes_sin_excluir = 0
      cat_despues_con_si = 0
      cat_temprano_ok = 0
    }
    /^[[:space:]]*-[[:space:]]*name:[[:space:]]*/ {
      if (en_paso) flush()
      en_paso = 1
      paso++
      name = $0
      sub(/^[[:space:]]*-[[:space:]]*name:[[:space:]]*/, "", name)
      cond = ""
      run = ""
      next
    }
    en_paso && /^[[:space:]]*if:[[:space:]]*/ {
      cond = $0
      sub(/^[[:space:]]*if:[[:space:]]*/, "", cond)
      next
    }
    en_paso && /^[[:space:]]*run:[[:space:]]*/ {
      run = $0
      sub(/^[[:space:]]*run:[[:space:]]*/, "", run)
      # run: | multilinea: la primera linea ya basta si es un solo comando
      next
    }
    en_paso && /^[[:space:]]*-[[:space:]]/ {
      flush()
      en_paso = 1
      paso++
      name = $0
      sub(/^[[:space:]]*-[[:space:]]*name:[[:space:]]*/, "", name)
      if (name == $0) name = "(sin-name)"
      cond = ""
      run = ""
      next
    }
    function flush() {
      if (!en_paso) return
      es_composer = (run ~ /composer[[:space:]]+install/ || name ~ /composer install/)
      es_catalogo = (run ~ /verificadores\/catalogo\.sh/)
      if (es_composer) composer_paso = paso
      if (es_catalogo) {
        excluye_si = (cond ~ /activar[[:space:]]*!=[[:space:]]*['\''"]si['\''"]/)
        exige_si   = (cond ~ /activar[[:space:]]*==[[:space:]]*['\''"]si['\''"]/)
        if (composer_paso == 0) {
          # catalogo antes de composer (o sin composer en el archivo)
          if (excluye_si) cat_temprano_ok = 1
          else if (cond == "") cat_antes_sin_excluir = 1
          else if (!exige_si && !excluye_si) cat_antes_sin_excluir = 1
        } else {
          if (exige_si) cat_despues_con_si = 1
        }
      }
      en_paso = 0
    }
    END {
      flush()
      # Sin composer install en el workflow: no aplica el invariante PHP.
      if (composer_paso == 0) {
        if (cat_antes_sin_excluir) { print "FALLA: catalogo incondicional y sin composer"; exit 1 }
        print "ok: sin composer install"
        exit 0
      }
      if (cat_antes_sin_excluir) {
        print "FALLA: catalogo antes de composer install sin excluir activar=si"
        exit 1
      }
      if (!cat_despues_con_si) {
        print "FALLA: falta catalogo tras composer install con activar==si"
        exit 1
      }
      if (!cat_temprano_ok) {
        print "FALLA: falta catalogo temprano con activar!=si (lugar del piso sin anexo)"
        exit 1
      }
      print "ok: orden V-51"
      exit 0
    }
  ' "$yml"
}

# --- verde: workflow actual del estandar ------------------------------------
if out="$(comprobar_orden "$EST/.github/workflows/certificacion.yml")"; then
  echo "  ok    · workflow-actual ($out)"
  ok=$((ok+1))
else
  echo "  FALLA · workflow-actual: $out"
  fallos=$((fallos+1))
fi

# --- rojo: orden viejo (catalogo incondicional antes de composer) -----------
cat >"$TMP/orden-viejo.yml" <<'EOF'
name: certificacion
jobs:
  certificacion:
    steps:
      - name: Piso · barrido de secretos
        run: bash ./verificadores/secretos.sh
      - name: Piso · catalogo de interfaz
        run: bash ./verificadores/catalogo.sh
      - name: Anexo · runtime PHP
        id: anexo_php
        run: bash ./verificadores/anexo-php.sh
      - name: Anexo · composer install
        if: steps.anexo_php.outputs.activar == 'si'
        run: composer install --no-interaction --prefer-dist --no-progress
EOF

if ! out="$(comprobar_orden "$TMP/orden-viejo.yml" 2>&1)"; then
  echo "  ok    · orden-viejo-rojo ($out)"
  ok=$((ok+1))
else
  echo "  FALLA · orden-viejo-rojo: debia fallar y paso ($out)"
  fallos=$((fallos+1))
fi

# --- rojo: solo catalogo tras composer, sin el temprano ---------------------
cat >"$TMP/sin-temprano.yml" <<'EOF'
name: certificacion
jobs:
  certificacion:
    steps:
      - name: Anexo · runtime PHP
        id: anexo_php
        run: bash ./verificadores/anexo-php.sh
      - name: Anexo · composer install
        if: steps.anexo_php.outputs.activar == 'si'
        run: composer install --no-interaction
      - name: Piso · catalogo de interfaz
        if: steps.anexo_php.outputs.activar == 'si'
        run: bash ./verificadores/catalogo.sh
EOF

if ! out="$(comprobar_orden "$TMP/sin-temprano.yml" 2>&1)"; then
  echo "  ok    · sin-temprano-rojo ($out)"
  ok=$((ok+1))
else
  echo "  FALLA · sin-temprano-rojo: debia fallar y paso ($out)"
  fallos=$((fallos+1))
fi

# --- verde: fixture minimo con el orden correcto ----------------------------
cat >"$TMP/orden-nuevo.yml" <<'EOF'
name: certificacion
jobs:
  certificacion:
    steps:
      - name: Anexo · runtime PHP
        id: anexo_php
        run: bash ./verificadores/anexo-php.sh
      - name: Piso · catalogo de interfaz
        if: steps.anexo_php.outputs.activar != 'si'
        run: bash ./verificadores/catalogo.sh
      - name: Anexo · composer install
        if: steps.anexo_php.outputs.activar == 'si'
        run: composer install --no-interaction
      - name: Piso · catalogo de interfaz
        if: steps.anexo_php.outputs.activar == 'si'
        run: bash ./verificadores/catalogo.sh
EOF

if out="$(comprobar_orden "$TMP/orden-nuevo.yml")"; then
  echo "  ok    · orden-nuevo-verde ($out)"
  ok=$((ok+1))
else
  echo "  FALLA · orden-nuevo-verde: $out"
  fallos=$((fallos+1))
fi

echo "casos-certificacion-orden: $ok ok, $fallos FALLA(S)"
[ "$fallos" -eq 0 ]
