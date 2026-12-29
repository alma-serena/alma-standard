# REQ-V52 — tres controles que hoy no controlan: claves que pasan de largo, verificadores vaciados y excepciones vencidas

| Campo | Valor |
|---|---|
| **ID** | REQ-V52 |
| **Descripción** | (1) `verificadores/secretos.sh` reconoce ocho formatos de clave que hoy pasan en un texto suelto, en sus dos modos. (2) Un verificador de integridad compara los archivos verbatim con el manifest **publicado** en el release de la versión que el proyecto declara, y es paso del piso. (3) Toda excepción declarada lleva una fecha de revisión que un verificador del piso lee, y vence. |
| **Módulo** | alma-standard / `verificadores/secretos.sh` · `verificadores/integridad.sh` · `verificadores/excepciones.sh` · `.github/workflows/certificacion.yml` · `.githooks/pre-commit` · `verificadores-estandar/` · `plantillas/proyecto-EJEMPLO.md` · `CHANGELOG.md` · `INSTALACION.md` · `ALMA-UPGRADE.md` · `RAIZ-DE-CONFIANZA.md` · `proyecto-estandar.md` |
| **Estado** | abierto |
| **Origen** | Autorización Nico 2026-12-29 · misión V-52. Tres hallazgos de una auditoría del andamiaje: cada uno es un control que existía de nombre y no detenía lo que decía detener. |

## Fricción

Los tres son el mismo defecto que el estándar ya se corrigió otras veces: **un control
que dice «ok» sin haber mirado**.

1. **Claves que pasan de largo.** El barrido conocía nueve firmas. Una clave de otro
   proveedor escrita en un texto suelto —un reporte, una prueba, un README—, sin
   `token=` delante, pasaba en verde en el hook y en el piso.
2. **Verificador vaciado.** Un PR que solo reemplaza `verificadores/secretos.sh` por un
   script que imprime «sin fallas» quedaba en verde. El hook compara contra
   `.alma/manifest.sha256`, que vive en el mismo repositorio y se cambia en el mismo
   commit; y en el piso nada comparaba los verificadores del árbol con lo que el
   estándar publicó.
3. **Excepciones vencidas.** El cuarto campo de toda excepción —cuándo se revisa— era
   prosa. La única fecha que una máquina leía era `dod-revision:`. Una excepción con
   «2027-06-30, o antes si…» no vencía nunca.

## Causa (archivo:línea, sobre `main` en v0.1.15)

| Pieza | Dónde |
|---|---|
| Firmas conocidas: nueve, ninguna de estos proveedores | `verificadores/secretos.sh:18` |
| El nivel 1 compara contra el manifest del propio repositorio | `.githooks/pre-commit:21-22` |
| El verificador del andamiaje lee el mismo manifest local, y sin él solo avisa | `verificadores/andamiaje.sh:23-27` |
| El piso no tiene ningún paso de integridad | `.github/workflows/certificacion.yml:32-78` |
| La única fecha leída es `dod-revision:`, y solo sin `tests:` ejecutable | `.github/workflows/certificacion.yml:158-171` |
| «Cuándo se revisa» es texto libre | `plantillas/proyecto-EJEMPLO.md:118` |

## Cambio

### 1 · Ocho formatos en el barrido de secretos

Se suman a `PAT_FIRMAS` (las dos ramas del script leen la misma variable, así que el
modo `--diff` y el modo árbol no pueden divergir) y a un patrón nuevo para URL.

| Formato | Forma que se busca | Fuente de la forma |
|---|---|---|
| GitHub, token de acceso personal fino | `github_pat_` + 60 o más de `[A-Za-z0-9_]` | GitHub Docs, «GitHub credential types»: la tabla da el prefijo `github_pat_`. <https://docs.github.com/en/organizations/managing-programmatic-access-to-your-organization/github-credential-types> |
| Groq | `gsk_` + 40 o más alfanuméricos | El proveedor no documenta la forma (su guía de inicio solo muestra un marcador: <https://console.groq.com/docs/quickstart>). Prefijo y largo salen de claves observadas (52 tras el prefijo). |
| Telegram, token de bot | 6 a 12 dígitos, `:`, 35 o más de `[A-Za-z0-9_-]` | Telegram Bot API, «Authorizing your bot»: el token de ejemplo tiene esa forma —id numérico, dos puntos y 35 caracteres—. <https://core.telegram.org/bots/api.md> |
| Hugging Face | `hf_` + 30 o más alfanuméricos | Hub documentation, «User access tokens»: los ejemplos usan `hf_...`; no declara largo (34 observado). <https://huggingface.co/docs/hub/security-tokens> |
| NVIDIA | `nvapi-` + 40 o más de `[A-Za-z0-9_-]` | Documentación de NVIDIA, «API keys»: «Keys typically start with `nvapi-`»; no declara largo (64 observado). <https://docs.nvidia.com/nemo/retriever/latest/extraction/api-keys/> |
| Stripe, secretas y restringidas, live y test | `sk_` o `rk_`, `live_` o `test_`, 20 o más alfanuméricos (también con `org_` entre medio) | Stripe Docs, «API keys»: `sk_test_`, `sk_live_`, `rk_live_`, y `sk_org_live_` / `sk_org_test_` para organizaciones. <https://docs.stripe.com/keys> |
| Google OAuth, secreto de cliente | `GOCSPX-` + 20 o más de `[A-Za-z0-9_-]` | Google no documenta la forma. Prefijo y largo salen de secretos observados (28 tras el prefijo). |
| URL con usuario y clave | `esquema://usuario:<clave>@host`, con una clave escrita donde va el marcador; el usuario es opcional | Sintaxis de `userinfo` de RFC 3986 §3.2.1, que ya la marca como desaconsejada. |

Decisiones de forma, y por qué:

- **El largo mínimo queda por debajo del real.** Si el proveedor alarga la clave, se
  sigue viendo. Un prefijo suelto (`hf_`), uno corto o un marcador (`hf_<token>`) no
  alcanzan a calzar.
- **Telegram acepta 35 o más, no exactamente 35.** Las claves falsas que escriben los
  agentes en las pruebas traen colas de 39 y 40. Una regla exacta las dejaba pasar, y
  una clave falsa con forma de clave se trata como clave.
- **Donde el prefijo es corto se exige que no venga pegado a otra palabra** (`gsk_`,
  `hf_`, `sk_`/`rk_`), para que `shelf_…` no sea `hf_…`.
- **URL: una clave que es solo un marcador no es una clave.** `${VAR}`, `$VAR` y
  `<algo>` en el lugar de la clave pasan. No es un mecanismo de exención —no se declara
  desde el proyecto y no exime líneas ni archivos—: define qué cuenta como clave. Una
  clave real que *contiene* `$` o `<` sigue saltando. El límite, dicho: una clave real
  que sea exactamente `$palabra` o `<palabra>` se lee como marcador y pasa.
- **La salida no cambia de contrato:** ruta en `--diff`, ruta y línea en árbol, nunca
  el valor.

### 2 · Integridad contra el manifest publicado

`verificadores/integridad.sh`, paso del piso en `.github/workflows/certificacion.yml`.

1. Lee de `proyecto-<nombre>.md` la línea `Estándar: … · tag remoto: vX.Y.Z`.
2. Descarga `manifest.sha256` del release de ese tag en el repositorio del estándar.
3. Compara con él cada archivo verbatim **tal como está en el índice de git**.
4. Si existe `.alma/manifest.sha256` y difiere del publicado, falla.

Reglas que lo hacen un control y no un trámite:

- **No lee variables de entorno.** El repositorio del estándar y la dirección de
  descarga están escritos en el script.
- **Si no puede descargar o leer el manifest, falla** y dice que no pudo comprobar.
  El mensaje distingue «SIN RED» de «archivo cambiado».
- **Sin versión declarada, falla.** El silencio no exime.
- **No va en el hook.** El nivel 1 tiene que seguir funcionando sin red.
- **El propio estándar no ancla a un release.** Ese caso se reconoce por el remoto
  `origin` del clon —configuración de quien corre el CI, que ningún commit cambia— y
  no por nada que esté en el árbol. Se resuelve de forma explícita: pasa, y dice qué
  **no** comprobó. Un proyecto que escriba «soy el estándar» en sus archivos sigue
  siendo un proyecto.
- **Las pruebas no usan red.** El origen se sustituye solo desde el archivo de casos,
  con un `curl` de mentira puesto delante en el `PATH`. El verificador rechaza un
  `curl` que resuelva dentro del repositorio que comprueba, así que esa vía no está al
  alcance de un PR.

### 3 · Excepciones con fecha de revisión

`verificadores/excepciones.sh`, paso del piso. En la sección «Excepciones declaradas»:

- o la sección dice `ninguna`,
- o cada excepción lleva una línea propia `excepcion-revision: AAAA-MM-DD`.

| Situación | Resultado |
|---|---|
| faltan más de 30 días | pasa callada |
| faltan 30 días o menos, incluido el mismo día | avisa y pasa |
| la fecha ya pasó | falla, desde el día siguiente al vencimiento |
| la fecha falta o no es una fecha del calendario | falla |
| la sección falta o está vacía | falla: no se interpreta el silencio |
| hay texto antes de la primera excepción | falla: o es una excepción sin su forma, o va fuera de la sección |
| hay más de un `proyecto-*.md` en la raíz | falla y los nombra |

Abre una excepción toda viñeta que empieza con `**Qué`, diga lo que diga después
(`**Qué:**`, `**Qué** se excepciona`, `**Qué se exime también:**`), salvo «Qué lo
compensa», que es el tercer campo. Así una segunda excepción escrita con otras palabras
no queda escondida en el bloque de la primera.

**Un solo `proyecto-*.md`.** `verificadores/excepciones.sh` y
`verificadores/integridad.sh` fallan con más de uno: tomar el primero dejaba que un
archivo nuevo tapara al verdadero. **Donde ya se tomaba el primero, sigue igual:** el
paso de la DoD en `.github/workflows/certificacion.yml`, `.githooks/pre-commit`,
`verificadores/secretos.sh`, `verificadores/catalogo.sh`, `verificadores/mapa.sh` y
`verificadores/anexo-php.sh`. Esta misión no los toca. En el piso, los dos pasos nuevos
dejan en rojo un árbol con dos archivos, así que el hueco no llega a verde por ahí.

El día se cuenta en UTC, igual que `dod-revision:`, que **no cambia**. La resta de
fechas es aritmética entera: no usa `date -d`, que Git Bash de Windows no trae igual.

## Criterio verificable

1. Los ocho formatos fallan en `--diff` y en árbol, y sus parecidos pasan (largo menor,
   marcador, URL sin clave, URL con `${VAR}`): `verificadores-estandar/casos-secretos.sh`.
2. Un verificador vaciado, con una clave falsa en el árbol, deja en rojo el piso
   corrido desde la copia del estándar: `verificadores-estandar/casos-integridad.sh`.
3. Sin manifest descargable el control falla con su propio mensaje y no dice «ok».
4. Excepción a 31 días pasa callada, a 30 avisa, el mismo día pasa, vencida falla, sin
   fecha falla: `verificadores-estandar/casos-excepciones.sh`, con la fecha de hoy fija.
5. Ninguno de los tres usa utilidades que falten en Git Bash de Windows.
6. Ninguna clave de prueba queda escrita entera en un archivo: se arman al correr.
7. `CHANGELOG.md` con la fila V-52 y **migración: sí**; paso en `ALMA-UPGRADE.md`;
   `RAIZ-DE-CONFIANZA.md` dice qué cubre el control de integridad y qué no.
