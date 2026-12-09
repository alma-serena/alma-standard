/**
 * Reglas que FALLAN sobre el árbol de accesibilidad normalizado.
 * No son avisos: un hallazgo hace que el veredicto sea `falla`.
 *
 * Cada regla tiene `id`, `mensaje` y una página de prueba en
 * `fixtures/arbol/regla-<id>.html` (ver test/arbol.test.mjs).
 */
import { parsearArbol } from './arbol.mjs';

const sinNombre = (n) => n.nombre === null || n.nombre.trim() === '';

const CAMPOS = new Set([
  'textbox', 'searchbox', 'combobox', 'listbox', 'checkbox', 'radio',
  'spinbutton', 'slider', 'switch',
]);

export const REGLAS = [
  {
    id: 'control-sin-nombre',
    mensaje: 'botón o enlace sin nombre accesible',
    evaluar: (nodos) => nodos.filter((n) => (n.rol === 'button' || n.rol === 'link') && sinNombre(n)),
  },
  {
    id: 'imagen-sin-alt',
    mensaje: 'imagen sin texto alternativo (decorativa: alt="" o aria-hidden)',
    evaluar: (nodos) => nodos.filter((n) => n.rol === 'img' && sinNombre(n)),
  },
  {
    id: 'campo-sin-etiqueta',
    mensaje: 'campo de formulario sin etiqueta',
    evaluar: (nodos) => nodos.filter((n) => CAMPOS.has(n.rol) && sinNombre(n)),
  },
  {
    id: 'encabezado-salta-nivel',
    mensaje: 'encabezado que salta nivel (el primero debe ser h1; luego a lo sumo +1)',
    evaluar: (nodos) => {
      const malos = [];
      let previo = 0;
      for (const n of nodos) {
        if (n.rol !== 'heading') continue;
        const nivel = Number(n.atributos.level);
        if (!Number.isInteger(nivel)) continue;
        if (nivel > previo + 1) malos.push({ ...n, detalle: `h${previo || '-'} → h${nivel}` });
        previo = nivel;
      }
      return malos;
    },
  },
  {
    id: 'main-multiple',
    mensaje: 'más de un landmark main',
    evaluar: (nodos) => {
      const mains = nodos.filter((n) => n.rol === 'main');
      return mains.length > 1 ? mains.slice(1) : [];
    },
  },
];

/**
 * Aplica todas las reglas a un árbol normalizado.
 * @param {string} texto árbol normalizado
 * @returns {{regla:string, mensaje:string, linea:number, nodo:string}[]}
 */
export function evaluarReglas(texto) {
  const nodos = parsearArbol(texto);
  const lineas = String(texto).split('\n');
  const hallazgos = [];
  for (const r of REGLAS) {
    for (const n of r.evaluar(nodos)) {
      hallazgos.push({
        regla: r.id,
        mensaje: n.detalle ? `${r.mensaje} (${n.detalle})` : r.mensaje,
        linea: n.linea,
        nodo: lineas[n.linea - 1].trim(),
      });
    }
  }
  return hallazgos;
}
