# Capturas de interfaz (agentes)

Herramienta versionada para revisar pantallas con Playwright: captura a dos anchos
(1440 y 390), en claro y oscuro, página completa, y escribe un archivo de medidas
(`medidas.ejemplo.json` es la muestra versionada) con hallazgos de desborde,
contraste WCAG y tamaño de clic. **No hace clic ni envía formularios** — solo
navega (GET) y mide.

## Instalación

```bash
cd herramientas/capturas
npm install
npx playwright install chromium
```

No versionar `node_modules` ni los binarios del navegador.

## Uso

```bash
node capturar.mjs --base http://localhost:8787 --out ./salida \
  --routes /, /proyectos, /proyectos/alma, /misiones
```

Sesión (rutas con login) — **nunca credenciales en el repo**:

```bash
# Opción A: storageState exportado a mano / fuera del repo
node capturar.mjs --base URL --out DIR --routes /privada --storage /ruta/fuera/sesion.json

# Opción B: cookie de sesión (valor solo en la línea de comando / entorno local)
node capturar.mjs --base URL --out DIR --routes /privada --cookie nombre=valor
```

Código de salida distinto de cero **solo** si falla la corrida (browser, red, args).
Los hallazgos de medida no cambian el exit code.

## Salida

Por cada ruta × ancho × tema:

| Archivo | Contenido |
|---|---|
| `{ruta}-{ancho}-{tema}.png` | Captura `fullPage` |
| medidas.json (en la carpeta `--out`) | Una sola corrida con todas las rutas |

`ancho` es `1440` o `390`. `tema` es `claro` u `oscuro` (`prefers-color-scheme` emulado).

### Formato del archivo de medidas

La muestra versionada es `medidas.ejemplo.json`. Cada entrada de ruta × ancho × tema
incluye `archivo`, `viewport`, `tema`, `status`, `desborde` (hay / elementos con
selector y valor), `contraste.bajo` (selector, ratio, umbral, valor) y
`clic.pequenos` (selector, ancho, alto, valor).

Umbrales:

- **Desborde:** `documentElement.scrollWidth` > ancho del viewport, más elementos que se salen o hacen scroll horizontal.
- **Contraste:** textos y botones bajo 4,5:1 (3:1 si texto grande WCAG).
- **Clic:** enlaces/botones/inputs con ancho o alto &lt; 24 px.

Cada hallazgo lleva `selector` y `valor` medido.

## Pruebas

```bash
npm test
```

Carga `fixtures/pasa.html` (cero hallazgos) y `fixtures/falla.html` (desborde, contraste y clic bajo el umbral). También ejercita el cálculo de contraste en puro Node.

`test/arbol.test.mjs`: normalización, cada regla falla en su página y la limpia pasa,
y dos corridas sobre `fixtures/arbol/volatil.html` dan el mismo árbol.
`test/golden.test.mjs`: corre `arbol.mjs` de punta a punta — diferencia declarada se
muestra y `--actualizar` reescribe solo esa, no declarada falla, golden ausente falla,
y el código de salida sigue al veredicto.

## Árbol de accesibilidad, reglas y golden (experimento)

`arbol.mjs` lee el árbol de accesibilidad de cada pantalla (`ariaSnapshot` de
Playwright), lo normaliza a texto estable, le aplica reglas **que fallan** y lo compara
con el árbol aprobado (golden) que vive en el repo del consumidor. Es un
**experimento**: no cambia ninguna regla de `rules/` ni ESP-006; la enmienda normativa
llega solo tras unas cinco misiones de interfaz sin falsos positivos. Igual que
`capturar.mjs`, solo navega (GET) contra datos fijos del consumidor — nunca datos
reales — y no hace clic ni envía formularios.

### Uso

```bash
# Revisar todas las pantallas del archivo contra su golden
node arbol.mjs --base http://localhost:8787   --archivo capturas.pantallas.json --golden capturas.golden

# La misión declara pantallas: inicio,proyectos → sus diferencias se muestran y no fallan
node arbol.mjs ... --pantallas inicio,proyectos

# El PR actualiza el golden de esas pantallas (y solo de esas)
node arbol.mjs ... --pantallas inicio,proyectos --actualizar
```

`--storage <archivo.json>` acepta una sesión de Playwright, como en `capturar.mjs`
(fuera del repo). Salida: `0` si el veredicto es `pasa`, `1` si es `falla` (también si la
corrida se rompe), `2` si los argumentos no sirven (p. ej. `--actualizar` sin
`--pantallas`).

### Archivo de pantallas

Archivo fijo del consumidor (muestra versionada: `pantallas.ejemplo.json`). Cada id
apunta a una ruta; `ancho` (por defecto 1440; alto 900 desde 1024, si no 844) y `tema`
(`claro` por defecto, u `oscuro`) son opcionales. Una ruta sola en texto también vale.

```json
{
  "pantallas": {
    "inicio": { "ruta": "/" },
    "proyectos": { "ruta": "/proyectos" },
    "proyecto-alma": { "ruta": "/proyectos/alma", "ancho": 390, "tema": "oscuro" }
  }
}
```

El mapa de pantallas del consumidor sigue `pendiente`, por eso la lista sale de este
archivo. **Cuando el consumidor tenga `mapa:` aceptado, la lista se leerá del mapa**;
eso no está implementado todavía.

### Golden

Un archivo por pantalla, `<golden>/<id>.aria.yml`, con el árbol normalizado (LF,
salto final). Ejemplo:

```yaml
- main:
  - heading "Misiones" [level=1]
  - paragraph: Creada ‹fecha› · ‹hora›
  - paragraph: "Visitas: ‹volátil›"
  - paragraph:
    - link "Ver misión":
      - /url: /misiones/‹n›
```

| Situación | Estado | ¿Falla? |
|---|---|---|
| Árbol igual al golden | `igual` | no |
| Distinto, pantalla declarada en `--pantallas` | `diferencia-declarada` (se muestra el diff; `--actualizar` reescribe) | no |
| Distinto, pantalla **no** declarada | `diferencia-no-declarada` | **sí** |
| Sin golden, declarada | `nueva-declarada` (`--actualizar` lo crea) | no |
| Sin golden, no declarada | `sin-golden` | **sí** |
| Declarada pero no está en el archivo | `declarada-inexistente` | **sí** |
| La página no carga o responde ≥ 400 | `error` | **sí** |

`--actualizar` nunca escribe el golden de una pantalla no declarada.

### Qué se normaliza

Para que dos corridas sobre los mismos datos fijos den el mismo texto
(`NORMALIZACIONES` en `lib/arbol.mjs`):

| Qué | Se reemplaza por |
|---|---|
| Texto y `aria-label` de elementos con `data-volatil` (contadores, relojes) | `‹volátil›` |
| UUID | `‹uuid›` |
| Fecha ISO (con hora opcional) y fecha `dd/mm/aaaa` o `dd-mm-aaaa` | `‹fecha›` |
| Hora `hh:mm` o `hh:mm:ss` | `‹hora›` |
| Tiempo relativo («hace 5 minutos», «3 hours ago») | `‹hace›` |
| Hexadecimal de 7+ caracteres con letra y dígito (sha, nonce) | `‹hex›` |
| Número de 5+ dígitos (ids generados, marcas de tiempo) | `‹n›` |
| Estado de foco y refs (`[active]`, `[cursor=…]`, `[ref=…]`) | se quitan |

Los números cortos y el texto corriente no se tocan: un contador visible que cambie
entre corridas se marca `data-volatil` en la plantilla.

### Reglas (fallan, no avisan)

| Id | Falla cuando |
|---|---|
| `control-sin-nombre` | `button` o `link` sin nombre accesible |
| `imagen-sin-alt` | `img` sin nombre (sin `alt`; decorativa: `alt=""` o `aria-hidden`) — incluye un `svg` visible sin título |
| `campo-sin-etiqueta` | textbox, searchbox, combobox, listbox, checkbox, radio, spinbutton, slider o switch sin nombre |
| `encabezado-salta-nivel` | un encabezado sube más de un nivel respecto del anterior; el primero debe ser `h1` |
| `main-multiple` | más de un landmark `main` |

Cada regla tiene su página de prueba en `fixtures/arbol/` (`regla-<id>.html`), y
`fixtures/arbol/limpia.html` no tiene hallazgos.

### Veredicto

Al estilo del perfil de la consola (su script de perfil, que no vive en este repo):
una línea por pantalla, las reglas que fallan, el diff de cada diferencia, la lista
fija de lo **no comprobado** y, al final, siempre:

```text
ok    limpia: diferencia-declarada
    -   - heading "Viejo" [level=2]
    +   - heading "Activos" [level=2]
ok    volatil: igual
FALLA botones: sin-golden
  FALLA regla control-sin-nombre (línea 3): botón o enlace sin nombre accesible · - button
no comprobado:
  - interacción: no hace clic ni envía formularios (estados abiertos, errores de validación)
  - orden de foco y uso con teclado
  - contraste, desborde y tamaño de clic (los mide capturar.mjs, no este veredicto)
  - anchos y temas distintos del declarado por pantalla
  - pantallas fuera del archivo de pantallas (la lista no se lee de mapa:)
veredicto: falla · pantallas 3 · reglas 1 · diferencias declaradas 1 · no declaradas 0 · sin golden 1 · errores 0
```

## Relación con otras misiones

La skill de autorrevisión y el usuario de prueba de WorldWeaver son misiones aparte.
Esta carpeta solo aporta la herramienta versionada. Que la consola adopte `arbol.mjs`
es la misión siguiente.
