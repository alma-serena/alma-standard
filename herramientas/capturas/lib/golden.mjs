/**
 * Lista de pantallas, golden por pantalla y veredicto.
 *
 * La lista sale de un archivo fijo del consumidor (`capturas.pantallas.json`).
 * Cuando el consumidor tenga `mapa:` aceptado, la lista se leerá del mapa; eso
 * NO está implementado aquí (ver README).
 */
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { evaluarReglas } from './reglas.mjs';

export const ANCHO_POR_DEFECTO = 1440;
export const TEMA_POR_DEFECTO = 'claro';
const TEMAS = { claro: 'light', oscuro: 'dark' };
const ID_VALIDO = /^[a-z0-9][a-z0-9._-]*$/i;

/** Lo que esta herramienta no comprueba; se imprime siempre antes del veredicto. */
export const NO_COMPROBADO = [
  'interacción: no hace clic ni envía formularios (estados abiertos, errores de validación)',
  'orden de foco y uso con teclado',
  'contraste, desborde y tamaño de clic (los mide capturar.mjs, no este veredicto)',
  'anchos y temas distintos del declarado por pantalla',
  'pantallas fuera del archivo de pantallas (la lista no se lee de mapa:)',
];

/**
 * Valida y normaliza el archivo de pantallas.
 * @param {unknown} json contenido ya parseado
 * @returns {Map<string, {id:string, ruta:string, ancho:number, alto:number, tema:string, colorScheme:string}>}
 */
export function validarPantallas(json) {
  const p = json && typeof json === 'object' ? json.pantallas : null;
  if (!p || typeof p !== 'object' || Array.isArray(p)) {
    throw new Error('archivo de pantallas: falta el objeto "pantallas" (id → { ruta })');
  }
  const out = new Map();
  for (const [id, def] of Object.entries(p)) {
    if (!ID_VALIDO.test(id)) throw new Error(`pantalla "${id}": id inválido (letras, dígitos, . _ -)`);
    const d = typeof def === 'string' ? { ruta: def } : def;
    if (!d || typeof d.ruta !== 'string' || !d.ruta.startsWith('/')) {
      throw new Error(`pantalla "${id}": "ruta" debe empezar con /`);
    }
    const ancho = d.ancho ?? ANCHO_POR_DEFECTO;
    if (!Number.isInteger(ancho) || ancho < 200 || ancho > 4000) {
      throw new Error(`pantalla "${id}": "ancho" debe ser un entero entre 200 y 4000`);
    }
    const tema = d.tema ?? TEMA_POR_DEFECTO;
    if (!(tema in TEMAS)) throw new Error(`pantalla "${id}": "tema" debe ser claro u oscuro`);
    out.set(id, {
      id, ruta: d.ruta, ancho, alto: ancho >= 1024 ? 900 : 844, tema, colorScheme: TEMAS[tema],
    });
  }
  if (out.size === 0) throw new Error('archivo de pantallas: "pantallas" está vacío');
  return out;
}

export async function leerPantallas(archivo) {
  return validarPantallas(JSON.parse(await readFile(archivo, 'utf8')));
}

export const rutaGolden = (dir, id) => join(dir, `${id}.aria.yml`);

async function leerGolden(dir, id) {
  try {
    return (await readFile(rutaGolden(dir, id), 'utf8')).replace(/\r\n?/g, '\n');
  } catch (e) {
    if (e.code === 'ENOENT') return null;
    throw e;
  }
}

/**
 * Estado de una pantalla frente a su golden.
 * Falla: `diferencia-no-declarada` y `sin-golden`.
 */
export function clasificar(arbol, golden, declarada) {
  if (golden === null) return declarada ? 'nueva-declarada' : 'sin-golden';
  if (golden === arbol) return 'igual';
  return declarada ? 'diferencia-declarada' : 'diferencia-no-declarada';
}

/** Diff de líneas (LCS) con prefijos `- ` (golden) y `+ ` (actual). */
export function diffLineas(antes, despues, max = 60) {
  const a = antes.split('\n');
  const b = despues.split('\n');
  const L = Array.from({ length: a.length + 1 }, () => new Array(b.length + 1).fill(0));
  for (let i = a.length - 1; i >= 0; i--) {
    for (let j = b.length - 1; j >= 0; j--) {
      L[i][j] = a[i] === b[j] ? L[i + 1][j + 1] + 1 : Math.max(L[i + 1][j], L[i][j + 1]);
    }
  }
  const out = [];
  let i = 0;
  let j = 0;
  while (i < a.length || j < b.length) {
    if (i < a.length && j < b.length && a[i] === b[j]) { i++; j++; }
    else if (i < a.length && (j === b.length || L[i + 1][j] >= L[i][j + 1])) out.push(`- ${a[i++]}`);
    else out.push(`+ ${b[j++]}`);
  }
  if (out.length > max) return [...out.slice(0, max), `… (${out.length - max} líneas más)`];
  return out;
}

/**
 * Revisa todas las pantallas del archivo.
 * @param {object} o
 * @param {Map} o.pantallas resultado de validarPantallas
 * @param {string[]} o.declaradas ids de `pantallas:` de la misión
 * @param {string} o.goldenDir carpeta de golden del consumidor
 * @param {boolean} o.actualizar reescribir golden de las declaradas
 * @param {(p:object) => Promise<string>} o.obtenerArbol árbol normalizado de una pantalla
 */
export async function revisar({ pantallas, declaradas = [], goldenDir, actualizar = false, obtenerArbol }) {
  const decl = new Set(declaradas);
  const resultados = [];
  for (const id of decl) {
    if (!pantallas.has(id)) {
      resultados.push({ id, estado: 'declarada-inexistente', reglas: [], diff: [] });
    }
  }
  for (const p of pantallas.values()) {
    let arbol;
    try {
      arbol = await obtenerArbol(p);
    } catch (e) {
      resultados.push({ id: p.id, estado: 'error', error: e.message, reglas: [], diff: [] });
      continue;
    }
    const golden = await leerGolden(goldenDir, p.id);
    const declarada = decl.has(p.id);
    const estado = clasificar(arbol, golden, declarada);
    const diff = golden !== null && golden !== arbol ? diffLineas(golden, arbol) : [];
    let escrito = false;
    if (actualizar && declarada && estado !== 'igual') {
      await mkdir(goldenDir, { recursive: true });
      await writeFile(rutaGolden(goldenDir, p.id), arbol, 'utf8');
      escrito = true;
    }
    resultados.push({ id: p.id, estado, reglas: evaluarReglas(arbol), diff, escrito });
  }
  return resultados;
}

const FALLAN = new Set(['diferencia-no-declarada', 'sin-golden', 'declarada-inexistente', 'error']);

/** Conteos y veredicto a partir de los resultados. */
export function resumir(resultados) {
  const c = {
    pantallas: resultados.filter((r) => r.estado !== 'declarada-inexistente').length,
    reglas: resultados.reduce((s, r) => s + r.reglas.length, 0),
    declaradas: resultados.filter((r) => r.estado === 'diferencia-declarada' || r.estado === 'nueva-declarada').length,
    noDeclaradas: resultados.filter((r) => r.estado === 'diferencia-no-declarada').length,
    sinGolden: resultados.filter((r) => r.estado === 'sin-golden').length,
    errores: resultados.filter((r) => r.estado === 'error' || r.estado === 'declarada-inexistente').length,
  };
  const pasa = c.reglas === 0 && resultados.every((r) => !FALLAN.has(r.estado));
  return { ...c, veredicto: pasa ? 'pasa' : 'falla' };
}

/** Texto del informe; la última línea es siempre `veredicto: pasa|falla …`. */
export function informe(resultados) {
  const out = [];
  for (const r of resultados) {
    const extra = r.escrito ? ' (golden actualizado)' : '';
    out.push(`${FALLAN.has(r.estado) ? 'FALLA' : 'ok   '} ${r.id}: ${r.estado}${extra}${r.error ? ` — ${r.error}` : ''}`);
    for (const h of r.reglas) out.push(`  FALLA regla ${h.regla} (línea ${h.linea}): ${h.mensaje} · ${h.nodo}`);
    for (const d of r.diff) out.push(`    ${d}`);
  }
  const s = resumir(resultados);
  out.push('no comprobado:');
  for (const n of NO_COMPROBADO) out.push(`  - ${n}`);
  out.push(
    `veredicto: ${s.veredicto} · pantallas ${s.pantallas} · reglas ${s.reglas} · `
    + `diferencias declaradas ${s.declaradas} · no declaradas ${s.noDeclaradas} · `
    + `sin golden ${s.sinGolden} · errores ${s.errores}`,
  );
  return { texto: `${out.join('\n')}\n`, resumen: s };
}
