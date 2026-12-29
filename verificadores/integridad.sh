#!/usr/bin/env bash
# Integridad de los archivos verbatim contra el manifest PUBLICADO (REQ-V52).
# Un solo llamador: el piso de `certificacion`. NO va en el hook: el nivel 1 tiene
# que seguir funcionando sin red, y este control sin red no puede decir nada.
#
# El hueco que cierra: un PR que solo reemplazaba un verificador por uno que siempre
# dice «sin fallas» quedaba en verde. Nada comparaba los verificadores del arbol con
# lo que el estandar publico: el hook compara contra `.alma/manifest.sha256`, que vive
# en el mismo repositorio y se cambia en el mismo commit.
#
# Lo que hace: lee la version que el proyecto declara en `proyecto-<nombre>.md`,
# DESCARGA el manifest del release de esa version y compara con el cada archivo
# verbatim, tal como esta en el indice de git.
#
# En que NO confia:
#   - `.alma/manifest.sha256` del repositorio. Si existe y difiere del publicado, FALLA.
#   - variables de entorno. No lee ninguna: ni el origen del manifest ni el nombre del
#     estandar se pueden cambiar desde fuera.
#   - un `curl` o un `sha256sum` que resuelva DENTRO del repositorio.
#
# Si no puede descargar o leer el manifest, FALLA y dice que no pudo comprobar. Un
# verificador que no puede mirar no dice ok. El mensaje distingue «sin red» de
# «archivo cambiado».
#
# EL PROPIO ESTANDAR no ancla a un release: es la fuente de todos, y sus archivos
# verbatim cambian entre versiones por definicion. Ese caso se reconoce por el remoto
# `origin` del clon, que es configuracion de quien corre el CI y ningun commit
# cambia. No se reconoce por nada que este en el arbol: un proyecto que escriba «soy
# el estandar» en sus archivos sigue siendo un proyecto.
set -u
ESTANDAR='alma-serena/alma-standard'
DESCARGA="https://github.com/$ESTANDAR/releases/download"
fallos=0

echo "== integridad contra el manifest publicado =="

no_comprobado() { # no_comprobado <motivo> [detalle...]
  echo "  FALLA · NO SE PUDO COMPROBAR · $1"
  shift
  for l in "$@"; do echo "           $l"; done
  echo "           No se dice ok sin mirar."
  echo "integridad: 1 FALLA(S) (no se pudo comprobar)"
  exit 1
}

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  no_comprobado "fuera de un repositorio git: no hay indice que comparar"
fi
raiz="$(git rev-parse --show-toplevel)"
cd "$raiz" || exit 1

# --- 0 · las herramientas no salen del arbol que se esta comprobando -----------
# Se pregunta a git si la carpeta del ejecutable cae dentro de ESTE repositorio: asi
# la respuesta no depende de como escriba las rutas cada sistema.
for h in curl sha256sum; do
  bin="$(command -v "$h" 2>/dev/null || true)"
  case "$bin" in
    "") [ "$h" = "curl" ] && continue   # su ausencia se dice mas abajo, si hace falta
        no_comprobado "falta '$h' en el entorno" ;;
    /*) : ;;
    *) no_comprobado "'$h' no resuelve a un ejecutable (alias o funcion)" ;;
  esac
  if [ "$(git -C "$(dirname "$bin")" rev-parse --show-toplevel 2>/dev/null || true)" = "$raiz" ]; then
    no_comprobado "'$h' resuelve dentro del repositorio" \
      "El control no usa herramientas que aporta el mismo arbol que comprueba."
  fi
done

# --- 1 · ¿este clon es el estandar? Lo dice el remoto, no el arbol -------------
# Misma lectura que hace el CI local para saber de que repositorio es un clon: los
# dos ultimos tramos de la URL. La URL no se imprime nunca (puede llevar credencial).
origen="$(git remote get-url origin 2>/dev/null || true)"
origen="${origen%/}"; origen="${origen%.git}"
dueno_repo="$(printf '%s\n' "$origen" \
  | sed -nE 's#^.*[:/]([A-Za-z0-9._-]+/[A-Za-z0-9._-]+)$#\1#p' | tr 'A-Z' 'a-z')"

if [ "$dueno_repo" = "$ESTANDAR" ]; then
  if [ -f .alma/manifest.sha256 ]; then
    echo "  FALLA · .alma/manifest.sha256 esta en el arbol del estandar. No debe estar"
    echo "           (D-C48): el manifest se genera en el release, no se commitea."
    echo "integridad: 1 FALLA(S)"; exit 1
  fi
  echo "  ok    · este clon es el estandar (origin: $ESTANDAR). Es la fuente de los"
  echo "           releases y no ancla a ninguno: no hay manifest publicado contra el"
  echo "           que comparar un arbol que todavia no es una version."
  echo "  NO COMPROBADO AQUI: la integridad de los verificadores del propio estandar."
  echo "           La cuidan la revision humana del PR y su DoD, no este control."
  echo "integridad: sin fallas (no aplica al estandar)"; exit 0
fi

# --- 2 · la version que el proyecto declara ------------------------------------
proyectos=(proyecto-*.md)
[ -e "${proyectos[0]}" ] || proyectos=()
if [ "${#proyectos[@]}" -gt 1 ]; then
  no_comprobado "hay ${#proyectos[@]} archivos proyecto-*.md en la raiz: ${proyectos[*]}" \
    "La capa de proyecto es UN archivo. Con mas de uno no se sabe que version vale."
fi
PROY="${proyectos[0]:-}"
if [ -z "$PROY" ]; then
  no_comprobado "no hay proyecto-<nombre>.md: no hay version declarada del estandar"
fi
linea="$(grep -E '^Est(á|a)ndar:' "$PROY" | head -1 || true)"
version="$(printf '%s\n' "$linea" | sed -nE 's/^[^·]*alma-standard[[:space:]]+(v[0-9]+\.[0-9]+\.[0-9]+).*$/\1/p')"
tag="$(printf '%s\n' "$linea" | sed -nE 's/^.*tag remoto:[[:space:]]*`?(v[0-9]+\.[0-9]+\.[0-9]+)`?.*$/\1/p')"
if [ -z "$tag" ]; then
  no_comprobado "$PROY no declara el tag del estandar" \
    "Se lee de la seccion «Ancla de version», en una linea con esta forma:" \
    "    Estandar: \`alma-standard vX.Y.Z\` · tag remoto: \`vX.Y.Z\`" \
    "Sin version declarada no hay contra que comparar, y eso no exime: falla."
fi
if [ -n "$version" ] && [ "$version" != "$tag" ]; then
  no_comprobado "$PROY declara dos versiones distintas ($version y tag $tag)"
fi

# --- 3 · descargar el manifest publicado ---------------------------------------
if ! command -v curl >/dev/null 2>&1; then
  no_comprobado "falta 'curl' en el entorno: no se puede descargar el manifest de $tag"
fi
url="$DESCARGA/$tag/manifest.sha256"
publicado="$(curl -fsSL --proto '=https' --proto-redir '=https' --retry 1 \
              --connect-timeout 10 --max-time 30 "$url" 2>/dev/null)"
rc=$?
if [ "$rc" -eq 22 ]; then
  no_comprobado "el release $tag no entrega manifest.sha256 (el servidor respondio con error)" \
    "O la version declarada no existe, o su release no publico el manifest." \
    "Si existe y lo publica, fue una falla del servidor: se vuelve a correr."
elif [ "$rc" -ne 0 ]; then
  no_comprobado "SIN RED: no se pudo descargar el manifest publicado de $tag (curl: $rc)" \
    "No es un archivo cambiado: es que no se pudo mirar. Se reintenta con red."
fi
publicado="$(printf '%s\n' "$publicado" | tr -d '\r' | sed '/^$/d')"
if [ -z "$publicado" ] || printf '%s\n' "$publicado" | grep -qvE '^[0-9a-f]{64} [ *][^[:space:]].*$'; then
  no_comprobado "el manifest descargado de $tag no se puede leer" \
    "Vino vacio o con lineas que no son «sha256  ruta»."
fi
# V-47 · separador de texto («  ») o binario (« *»): se normaliza para comparar.
normal() { sed -E 's/^([0-9a-f]{64}) [ *]/\1  /' | LC_ALL=C sort; }
publicado="$(printf '%s\n' "$publicado" | normal)"

# --- 4 · el manifest del repositorio no puede decir otra cosa -------------------
if [ -f .alma/manifest.sha256 ]; then
  local_m="$(tr -d '\r' < .alma/manifest.sha256 | sed '/^$/d' | normal)"
  if [ "$local_m" != "$publicado" ]; then
    echo "  FALLA · archivo cambiado: .alma/manifest.sha256 no es el publicado en $tag"
    echo "           El manifest no se edita ni se calcula aqui: se descarga (D-C48)."
    fallos=$((fallos+1))
  fi
fi

# --- 5 · cada archivo verbatim, como esta en el indice -------------------------
total=0
while IFS= read -r l; do
  [ -n "$l" ] || continue
  esperado="${l%% *}"
  ruta="${l#* }"; ruta="${ruta# }"
  total=$((total+1))
  if ! git cat-file -e ":$ruta" 2>/dev/null; then
    echo "  FALLA · archivo cambiado: falta '$ruta', que $tag publica"
    fallos=$((fallos+1)); continue
  fi
  real="$(git cat-file blob ":$ruta" | sha256sum | cut -c1-64)"
  if [ "$real" != "$esperado" ]; then
    echo "  FALLA · archivo cambiado: '$ruta' no coincide con el publicado en $tag"
    fallos=$((fallos+1))
  fi
done <<< "$publicado"

if [ "$fallos" -gt 0 ]; then
  echo
  echo "  Los archivos verbatim no se editan en el proyecto: los cambios al estandar se"
  echo "  hacen en $ESTANDAR y llegan por 'alma:upgrade'. Si el proyecto subio de version,"
  echo "  falta actualizar la linea «Estandar:» de $PROY."
  echo "integridad: $fallos FALLA(S) contra $tag"; exit 1
fi
echo "  ok    · $total archivos verbatim coinciden con el manifest publicado de $tag"
echo "integridad: sin fallas"; exit 0
