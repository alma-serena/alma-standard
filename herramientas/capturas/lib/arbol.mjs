/**
 * Árbol de accesibilidad por pantalla: extracción con `ariaSnapshot` de Playwright
 * y normalización a texto estable (golden).
 *
 * Lo que se normaliza está documentado en el README («Qué se normaliza») y en
 * NORMALIZACIONES; si cambias una, cambia las dos cosas.
 */

/** Marcador que reemplaza el texto de los elementos con `data-volatil`. */
export const MARCA_VOLATIL = '‹volátil›';

/**
 * Reemplazos sobre el texto del árbol, en orden. Cada uno quita algo que cambia
 * entre dos corridas sobre los mismos datos fijos (ids generados, fechas,
 * horas, tiempos relativos) o que no es contenido (estado de foco, refs).
 */
export const NORMALIZACIONES = [
  { id: 'ref', patron: / \[ref=[^\]]*\]/g, por: '' },
  { id: 'foco', patron: / \[(?:active|cursor=[^\]]*)\]/g, por: '' },
  {
    id: 'uuid',
    patron: /\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b/gi,
    por: '‹uuid›',
  },
  {
    id: 'fecha-iso',
    patron: /\b\d{4}-\d{2}-\d{2}(?:[T ]\d{2}:\d{2}(?::\d{2}(?:\.\d+)?)?(?:Z|[+-]\d{2}:?\d{2})?)?\b/g,
    por: '‹fecha›',
  },
  { id: 'fecha-dmy', patron: /\b\d{1,2}[/-]\d{1,2}[/-]\d{2,4}\b/g, por: '‹fecha›' },
  { id: 'hora', patron: /\b\d{1,2}:\d{2}(?::\d{2})?(?:\s?[ap]\.?m\.?)?\b/gi, por: '‹hora›' },
  {
    id: 'relativo',
    patron: /\bhace (?:un|una|unos|unas|\d+) (?:segundos?|minutos?|min|horas?|h|días?|semanas?|meses|mes|años?)\b|\b\d+ (?:seconds?|minutes?|mins?|hours?|days?|weeks?|months?|years?) ago\b/gi,
    por: '‹hace›',
  },
  // Hash o id hexadecimal generado (sha corto, nonce): ≥7 caracteres con letra y dígito.
  { id: 'hex', patron: /\b(?=[0-9a-f]*[a-f])(?=[0-9a-f]*\d)[0-9a-f]{7,}\b/gi, por: '‹hex›' },
  // Id numérico largo o timestamp: ≥5 dígitos seguidos.
  { id: 'numero-largo', patron: /\b\d{5,}\b/g, por: '‹n›' },
];

/**
 * Normaliza el texto de un `ariaSnapshot` para que sea estable entre corridas.
 * Pura: no toca el navegador.
 * @param {string} texto
 * @returns {string} texto con LF, sin espacios finales y con salto final
 */
export function normalizarArbol(texto) {
  const lineas = String(texto).replace(/\r\n?/g, '\n').split('\n');
  const out = [];
  for (let linea of lineas) {
    for (const n of NORMALIZACIONES) linea = linea.replace(n.patron, n.por);
    linea = linea.replace(/\s+$/, '');
    if (linea) out.push(linea);
  }
  return `${out.join('\n')}\n`;
}

/**
 * Lee el árbol de la página ya cargada. Antes de leer, vacía el texto de los
 * elementos marcados `data-volatil` (contadores, relojes) y su aria-label.
 * No hace clic ni envía nada: solo lee el DOM y reescribe texto marcado.
 * @param {import('playwright').Page} page
 * @returns {Promise<string>} árbol normalizado
 */
export async function extraerArbol(page) {
  await page.evaluate((marca) => {
    for (const el of document.querySelectorAll('[data-volatil]')) {
      el.textContent = marca;
      if (el.hasAttribute('aria-label')) el.setAttribute('aria-label', marca);
    }
  }, MARCA_VOLATIL);
  const crudo = await page.locator('body').ariaSnapshot();
  return normalizarArbol(crudo);
}

const LINEA = /^(\s*)- ([a-z]+)(?: "((?:[^"\\]|\\.)*)")?((?: \[[^\]]*\])*)(?::(?: (.*))?)?$/;

// Línea que YAML citó entera: `- 'heading "a: b" [level=1]'` o `- "heading …"`,
// con el `:` o `: texto` final (hijos) fuera de las comillas.
const CITADA = /^(\s*- )(?:'((?:[^']|'')*)'|"((?:[^"\\]|\\.)*)")(:(?: .*)?)?$/;
const ESCAPES_YAML = { n: '\n', t: '\t', r: '\r', 0: '\0', '"': '"', '\\': '\\', '/': '/', ' ': ' ' };

/**
 * Si la línea viene citada por YAML devuelve la línea equivalente sin citar;
 * si no, la devuelve igual. Comillas simples: `''` es una comilla. Comillas
 * dobles: `\"`, `\\` y los escapes habituales.
 * @param {string} raw
 * @returns {string}
 */
function descitar(raw) {
  const m = raw.match(CITADA);
  if (!m) return raw;
  const interior = m[2] !== undefined
    ? m[2].replace(/''/g, "'")
    : m[3].replace(/\\(.)/g, (_, c) => ESCAPES_YAML[c] ?? `\\${c}`);
  return `${m[1]}${interior}${m[4] ?? ''}`;
}

/**
 * Convierte el texto del árbol en nodos planos (en orden de documento).
 * Las propiedades (`- /url: …`) y las líneas que no son nodo se ignoran.
 * @param {string} texto
 * @returns {{linea:number, nivel:number, rol:string, nombre:string|null, atributos:Record<string,string|true>, texto:string|null}[]}
 */
export function parsearArbol(texto) {
  const nodos = [];
  String(texto).split('\n').forEach((raw, i) => {
    const m = descitar(raw).match(LINEA);
    if (!m) return;
    const atributos = {};
    for (const a of m[4].matchAll(/\[([^\]=]+)(?:=([^\]]*))?\]/g)) {
      atributos[a[1]] = a[2] === undefined ? true : a[2];
    }
    nodos.push({
      linea: i + 1,
      nivel: m[1].length / 2,
      rol: m[2],
      nombre: m[3] === undefined ? null : m[3].replace(/\\(.)/g, '$1'),
      atributos,
      texto: m[5] ?? null,
    });
  });
  return nodos;
}
