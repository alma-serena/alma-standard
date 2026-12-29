# `alma:upgrade` — migrar de versión del estándar

Especificación del comando. La implementación es capa de proyecto: un comando del
framework, un script, o un ejecutable — lo que el stack ofrezca. **El contrato es el
estándar; el lenguaje no.**

## Por qué existe

Sin él, propagar el estándar a mano produce exactamente la divergencia que SAD-05
prohíbe. Y sin él el manifest de checksums no llega al proyecto, que es lo que hace
verificable el nivel 1 de OPS-07.

## Contrato

```
alma:upgrade --a <version> [--dry-run]
```

### Orden

**Los siete pasos están en `.agents/workflows/migracion-estandar.md` y no se repiten
aquí.** Enunciarlos dos veces es la divergencia que SAD-05 prohíbe, aplicada al propio
estándar: dos textos normativos que dicen lo mismo terminan diciendo cosas distintas.
El comando ejecuta ese orden. Lo que sigue son las **precisiones que el comando añade**,
numeradas contra los pasos del workflow.

**Paso 1 — resolver el tag remoto.** Nunca una copia local: un checksum calculado
contra sí mismo no verifica nada. **Sin red, el comando falla**; no cae a una copia en
caché.

**Paso 4 — cómo se detecta la contradicción.** «Detectar contradicción» no es
implementable si no se dice cómo, así que se define aquí: el comando extrae de
`proyecto-<nombre>.md` los bloques de **excepción declarada** —los únicos que pueden
contradecir— y comprueba, para cada uno, si la regla que excepciona **sigue existiendo**
en la versión nueva y **con el mismo identificador**. Tres salidas:

| Situación | Qué hace |
|---|---|
| la regla excepcionada ya no existe | la excepción es huérfana → **detiene** |
| la regla existe y cambió de contenido | **detiene** y muestra el diff de esa regla |
| la regla existe igual | sigue, y la excepción pasa al paso 5 |

Fuera de eso no hay detección automática de contradicción semántica, y el comando **no
finge** tenerla: lo que no cae en la tabla es criterio humano.

**Paso 5 — forma concreta de la revisión.** Cada excepción del paso 4 se presenta con
sus cuatro campos —qué, por qué, qué lo compensa, cuándo se revisa— y **exige una
respuesta explícita**: `mantener`, `retirar` o `modificar`. Sin respuesta para todas, el
comando no llega al paso 6.

### Qué hace fallar el comando

| Condición | Por qué |
|---|---|
| Un archivo verbatim modificado localmente | hay que resolverlo antes, no arrastrarlo |
| El tag remoto no resuelve | sin ancla externa no hay migración |
| Una regla nueva contradice la capa de proyecto | decisión humana, no automática |
| Una excepción sin revisar | el paso 5 no es opcional |

### `--dry-run`

Hace 1, 2, 4 y 5 e informa. No escribe nada. Es el modo por defecto recomendado antes
de una migración real.

## El manifest

Formato `sha256sum` estándar, para que cualquier máquina lo verifique sin herramientas
propias.

- Cubre **todos** los archivos verbatim del estándar, y solo esos. El conjunto se
  declara una sola vez, en el bloque `verbatim` del paso 1 de `INSTALACION.md`, que es
  lo que lee `verificadores-estandar/manifest.sh`.
- **No cubre** `proyecto-<nombre>.md`: es el único editable, y por eso no puede estar.

### Quién lo genera, y por qué no el proyecto `[D-C48]`

> **El manifest lo produce el CI del estándar al publicarse un tag, y se adjunta al
> release como activo. `alma:upgrade` lo DESCARGA y compara contra él. No lo calcula.**

La versión anterior de esta sección decía «se genera solo desde el tag remoto», y esa
frase admitía la lectura equivocada: bajar los archivos del tag y calcularles el
checksum uno mismo. Eso no verifica nada. Comprueba que la copia coincide con lo que el
proyecto se descargó — no con lo que el estándar publicó—, y un `alma:upgrade` alterado
produce un manifest perfectamente consistente de archivos alterados.

Es la misma frase que este documento ya traía escrita tres párrafos más arriba, sobre
el paso 1: *«un checksum calculado contra sí mismo no verifica nada»*. Aquí se aplica a
quien calcula.

De ahí se siguen dos cosas que parecen detalles y no lo son:

| | Por qué |
|---|---|
| El repositorio del estándar **no lleva** `manifest.sha256` en su árbol | Estaría firmado por quien puede editar los archivos. `verificadores-estandar/coherencia.sh` **falla** si aparece |
| Sin red, el comando falla y no cae a caché | Ya estaba escrito para el paso 1, y por la misma razón: el ancla es externa o no es ancla |

### Dónde vive en el proyecto

Descargado, en `.alma/manifest.sha256`. Ahí lo leen dos cosas: el hook, para comprobar
integridad de los archivos verbatim; y `verificadores/catalogo.sh`, que **deriva de él**
qué rutas son andamiaje del estándar en vez de recordarlas en una lista `[D-C46]`.

## Migración a v0.1.11 (mapa)

Todo proyecto con `interfaz: si` **falla** al subir hasta que `proyecto-<nombre>.md`
declare `mapa: pendiente` (una línea). Eso desbloquea el verificador en convergencia;
`conforme` sigue exigiendo un mapa `ACEPTADO` con copia y `mapa-origen:`. Detalle en
`.agents/rules/diseno.md` («El mapa») y `verificadores/mapa.sh`.

Si en Windows copias `verificadores/mapa.sh` a un temporal para correrlo fuera del
repo, hazlo con `git show <ref>:verificadores/mapa.sh > archivo` desde Git Bash
(finales LF). `Set-Content` de PowerShell o una copia CRLF rompen el script; el
propio verificador falla con mensaje claro si detecta CRLF en sí mismo.

## Migración a v0.1.12 (ancla de la base)

Todo proyecto con `interfaz: si` que adopte una base **falla de inmediato** al subir si
no está anclado (sin valor de migración tipo `pendiente`): falla la comprobación **7**
(`origen:` sin etiqueta `vX.Y.Z` y SHA de 40 hex, o `tokens-base:` bajo `vendor/` con
`origen: desde cero`), la **13** (`composer.lock` sin fuente `git` o con `dist.type=path`,
versión o `reference` distintos de `origen:`), la **14** (instalado en `vendor/` distinto
del lockfile) y la **15** (repositorio de tipo `path` en `composer.json` para la base;
otras dependencias internas en `path` dan **aviso**).

Qué cambiar en el proyecto:
- En `composer.json`: cambiar el repositorio de `"type": "path"` a `"type": "vcs"`
  (`"url": "../../<repo-de-la-base>"`) y fijar la versión exacta (`"<paquete>": "X.Y.Z"`,
  sin `^` ni `~`), luego correr `composer require <paquete>:X.Y.Z`.
- En `proyecto-<nombre>.md`: actualizar `origen:` al formato `<paquete> vX.Y.Z · <sha40>`.

Nota Windows: `git` debe estar en el `PATH` del proceso que corre `composer`, para que
Composer resuelva los repositorios `vcs` y fije `source.type = git`.

## Migración a v0.1.13 (techos de tamaño)

Aparece `verificadores/tamano.sh` en el piso: sin `.alma/techos-tamano`, todo archivo
medido (lista blanca de exentos por extensión; ver el script) con más de 800 líneas
**falla** en certificación.

El dueño del proyecto corre a mano, revisa y commitea:

```
bash verificadores/tamano.sh --init
```

Eso escribe `.alma/techos-tamano` con los tamaños actuales de los archivos > 800. El
estándar **no** lo hace por el consumidor. Si el archivo ya existe, `--init` se niega.
A partir de ahí el techo solo baja: crecer sobre el techo, subir el techo, o borrar el
archivo dejando archivos grandes, falla.

## Migración a v0.1.13 · V-51 (catálogo tras vendor)

El workflow verbatim `.github/workflows/certificacion.yml` cambia de orden: si el
anexo PHP está activo (`php:` o `composer.json` con `require.php`), el paso del
catálogo corre **después** de `setup-php` y `composer install`. Sin anexo, el
catálogo sigue en el piso tras el barrido de secretos.

Los consumidores Laravel con `tokens-base:` bajo `vendor/` **fallaban el piso en
CI** con el orden anterior (aunque en el PC, con `vendor/` ya instalado, diera
verde). Al copiar el workflow nuevo con el upgrade, ese falso rojo desaparece.
No hay campo nuevo que declarar en `proyecto-<nombre>.md`.

## Migración a v0.1.14 (clave SSH opcional en certificación)

El workflow verbatim `.github/workflows/certificacion.yml` cambia: con el anexo PHP
activo y el secret `ALMA_DEPLOY_KEY_SSH` no vacío, dos pasos nuevos antes de
`composer install` cargan la clave en el agente SSH y dejan `github.com` en
`known_hosts` con la clave de host publicada (huella verificada, sin `ssh-keyscan`).
Es archivo verbatim: `alma:upgrade` lo trae, no se edita a mano.

El secret `ALMA_DEPLOY_KEY_SSH` es **opcional**. Solo lo necesitan los proyectos con
paquetes privados instalados por git sobre SSH: la clave privada de una **deploy key
de solo lectura** del repositorio del paquete (sin «Allow write access»). Sin el
secret los pasos no corren y el workflow se comporta igual que en v0.1.13. No hay
campo nuevo que declarar en `proyecto-<nombre>.md`. Guía completa en
[`.agents/rules/anexos/laravel.md`](.agents/rules/anexos/laravel.md), sección
«Secret opcional `ALMA_DEPLOY_KEY_SSH`».

## Migración a v0.1.16 (claves, integridad y excepciones con fecha)

Tres cambios, y los tres pueden dejar en rojo un proyecto que ayer estaba en verde.
Ninguno se arregla editando un archivo verbatim.

### 1 · El barrido de secretos reconoce ocho formatos más

Token fino de GitHub, Groq, token de bot de Telegram, Hugging Face, NVIDIA, Stripe
(secretas y restringidas, live y test), secreto de cliente de Google OAuth y URL con
usuario y clave adentro. Antes de subir, corre el barrido nuevo sobre el árbol:

```
bash verificadores/secretos.sh
```

Lo que salte se resuelve en el proyecto, y hay dos casos:

- **Era una clave real.** Se rota en el proveedor. Borrar la línea no alcanza: sigue
  en el historial.
- **Era una clave falsa de una prueba.** Una clave falsa con forma de clave se trata
  como clave: el barrido no puede saber que es falsa, y no hay forma de decírselo —es
  una regla sin excepción, sin lista de líneas ni de archivos eximidos—. **Una clave
  falsa de prueba se arma al correr la prueba**, nunca queda escrita entera en un
  archivo: el prefijo por un lado y el relleno generado por otro (una repetición, una
  concatenación), de modo que el archivo no contenga la forma completa.

En una URL, la clave va en una variable. `esquema://usuario:${CLAVE}@host`,
`…:$CLAVE@…` y un marcador `…:<clave>@…` pasan; una clave escrita, no.

### 2 · El piso compara los archivos verbatim con el manifest publicado

`verificadores/integridad.sh` descarga el manifest del release de la versión que el
proyecto declara, y compara. Qué tiene que estar en orden:

- **La versión declarada.** En la sección «Ancla de versión» de `proyecto-<nombre>.md`,
  una línea con esta forma, con el tag real:

  ```
  Estándar: `alma-standard vX.Y.Z` · tag remoto: `vX.Y.Z`
  ```

  Sin esa línea, o con el `<tag>` de la plantilla, el paso **falla**: no declarar la
  versión no exime de la comparación.
- **Los archivos verbatim, sin tocar.** Si alguno fue editado en el proyecto, el paso
  lo nombra. Se restaura desde el tag; el cambio, si hacía falta, se propone en el
  estándar.
- **`.alma/manifest.sha256`, si existe, es el descargado.** Uno recalculado en el
  proyecto hace fallar el paso.
- **Salida a internet donde corre el piso**, y `curl`. Sin red el paso falla y dice
  «SIN RED»: no es un archivo cambiado, y se vuelve a correr. No hay modo sin red.

Al subir de versión se actualizan juntos los archivos verbatim, el manifest y la línea
`Estándar:`. Si uno de los tres queda atrás, el paso falla.

### 3 · Toda excepción declarada lleva fecha de revisión

En la sección «Excepciones declaradas» de `proyecto-<nombre>.md`, cada excepción suma
una línea propia dentro de su bloque:

```
- **Qué:** …
- **Por qué:** …
- **Qué lo compensa:** …
- **Cuándo se revisa:** antes de la fecha, si cambia el plan de la plataforma.
- excepcion-revision: 2027-06-30
```

`verificadores/excepciones.sh` avisa desde 30 días antes, y **falla desde el día
siguiente al vencimiento** (el día se cuenta en UTC). También falla si la fecha falta o
no existe en el calendario, y si la sección falta o está vacía: un proyecto sin
excepciones escribe `ninguna`, como hasta ahora. Cada viñeta que empieza con `**Qué`
abre una excepción y lleva su fecha —«Qué lo compensa» no—, y el texto antes de la
primera hace fallar el paso. La raíz tiene un solo `proyecto-*.md`: con dos, fallan
este paso y el de integridad.

Cuando una excepción vence hay dos salidas, y las dos son una decisión: se retira, o
se vuelve a justificar y se mueve la fecha. Mover la fecha sin releer la excepción es
exactamente lo que el campo existe para impedir; queda en el diff, a la vista de quien
revisa el PR.

`dod-revision:` no cambia: sigue siendo la fecha de la excepción de DoD y la sigue
leyendo el paso de la DoD.

## Quién sube y quién integra (V-53)

El agente puede subir la rama de su misión y abrir el PR. Para integrarlo necesita
permiso humano para ese PR y ese SHA. El detalle está en
[`.agents/workflows/cierre.md`](.agents/workflows/cierre.md), sección «Ancla». Un
proyecto que quiera seguir con el push solo en manos humanas lo escribe en su
`proyecto-<nombre>.md`: es más estricto y el estándar lo admite.

## Lo que `alma:upgrade` NO hace

- **No integra.** Puede dejar la rama y el PR; entrar a `main` exige permiso humano
  para ese PR y ese SHA.
- **No resuelve contradicciones.** Las detecta y se detiene.
- **No migra la capa de proyecto.** Esa la escribe el dueño.
