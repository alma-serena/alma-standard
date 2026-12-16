import { describe, it, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { chromium } from 'playwright';
import { extraerArbol, normalizarArbol, parsearArbol, MARCA_VOLATIL } from '../lib/arbol.mjs';
import { REGLAS, evaluarReglas } from '../lib/reglas.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const fixture = (name) => pathToFileURL(join(root, 'fixtures', 'arbol', name)).href;

let browser;
before(async () => { browser = await chromium.launch({ headless: true }); });
after(async () => { await browser?.close(); });

async function arbolDe(name) {
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 }, colorScheme: 'light' });
  try {
    const page = await context.newPage();
    await page.goto(fixture(name), { waitUntil: 'load' });
    return await extraerArbol(page);
  } finally {
    await context.close();
  }
}

describe('normalización (pura)', () => {
  it('quita uuid, fechas, horas, tiempos relativos, hex y números largos', () => {
    const t = normalizarArbol([
      '- paragraph: id 3f2a9c1e-1111-4222-8333-444455556666',
      '- paragraph: Creada 2026-12-09T10:22:01.123Z · 09-12-2026',
      '- paragraph: A las 12:30 · hace 5 minutos · 3 hours ago',
      '- paragraph: commit 1a2b3c4d marca 1733750000',
      '- button "Guardar" [active] [ref=e12]\r',
    ].join('\n'));
    assert.equal(t, [
      '- paragraph: id ‹uuid›',
      '- paragraph: Creada ‹fecha› · ‹fecha›',
      '- paragraph: A las ‹hora› · ‹hace› · ‹hace›',
      '- paragraph: commit ‹hex› marca ‹n›',
      '- button "Guardar"',
      '',
    ].join('\n'));
  });

  it('no toca texto corriente ni números cortos', () => {
    const t = '- heading "Proyectos 2" [level=1]\n- paragraph: decade café 1234\n';
    assert.equal(normalizarArbol(t), t);
  });

  it('parsea rol, nombre, atributos y nivel', () => {
    const [h, l] = parsearArbol('- heading "Hola \\"x\\"" [level=2]\n  - link:\n    - /url: /a\n');
    assert.deepEqual([h.rol, h.nombre, h.atributos.level, h.nivel], ['heading', 'Hola "x"', '2', 0]);
    assert.deepEqual([l.rol, l.nombre, l.nivel], ['link', null, 1]);
  });
});

describe('líneas citadas por YAML (MIS-2298)', () => {
  const h2 = '- heading "Siguiente" [level=2]\n';
  const sinComillas = '- heading "Proyecto Zeta: ajuste previo" [level=1]\n';
  const simples = `- 'heading "Proyecto Zeta: ajuste previo" [level=1]'\n`;
  const dobles = String.raw`- "heading \"Proyecto Zeta: ajuste previo\" [level=1]"` + '\n';

  it('control sin comillas: h1 → h2 no da hallazgo', () => {
    assert.deepEqual(evaluarReglas(sinComillas + h2), []);
  });

  it('comillas simples: h1 → h2 no da «encabezado que salta nivel»', () => {
    assert.deepEqual(evaluarReglas(simples + h2), []);
  });

  it('comillas dobles: h1 → h2 no da «encabezado que salta nivel»', () => {
    assert.deepEqual(evaluarReglas(dobles + h2), []);
  });

  it('un salto real sigue detectándose con la línea citada', () => {
    const h = evaluarReglas(simples + '- heading "Tres" [level=3]\n');
    assert.deepEqual(h.map((x) => x.regla), ['encabezado-salta-nivel']);
  });

  it('citada se interpreta igual que sin citar (nombre, atributos, texto, nivel)', () => {
    const base = parsearArbol('  - heading "Zeta: x" [level=1]:\n');
    for (const t of [`  - 'heading "Zeta: x" [level=1]':\n`, String.raw`  - "heading \"Zeta: x\" [level=1]":` + '\n']) {
      assert.deepEqual(parsearArbol(t), base);
    }
    const [n] = parsearArbol(`- 'link "Ana''s: lista" [level=2]': detalle\n`);
    assert.deepEqual([n.rol, n.nombre, n.atributos.level, n.texto], ['link', "Ana's: lista", '2', 'detalle']);
  });

  it('comillas dobles con \\" y \\\\ escapados en el nombre', () => {
    const [n] = parsearArbol(String.raw`- "heading \"Zeta: \\\"x\\\" a\\\\b\" [level=1]"` + '\n');
    assert.equal(n.nombre, 'Zeta: "x" a\\b');
  });
});

describe('reglas sobre páginas de prueba', () => {
  it('la página limpia no tiene hallazgos', async () => {
    const arbol = await arbolDe('limpia.html');
    assert.deepEqual(evaluarReglas(arbol), []);
  });

  for (const regla of REGLAS) {
    it(`${regla.id}: falla en su página y solo por esa regla`, async () => {
      const hallazgos = evaluarReglas(await arbolDe(`regla-${regla.id}.html`));
      assert.ok(hallazgos.length >= 1, `${regla.id} no falló`);
      for (const h of hallazgos) {
        assert.equal(h.regla, regla.id);
        assert.ok(h.mensaje && h.nodo && h.linea > 0);
      }
    });
  }

  it('cada regla tiene id único y mensaje', () => {
    const ids = REGLAS.map((r) => r.id);
    assert.equal(new Set(ids).size, ids.length);
    assert.ok(ids.length >= 5);
    for (const r of REGLAS) assert.ok(r.mensaje);
  });
});

describe('estabilidad (C3)', () => {
  it('dos corridas sobre la página con datos volátiles dan el mismo árbol', async () => {
    const a = await arbolDe('volatil.html');
    const b = await arbolDe('volatil.html');
    assert.equal(a, b);
    assert.ok(a.includes(MARCA_VOLATIL));
    for (const m of ['‹uuid›', '‹fecha›', '‹hora›', '‹hace›', '‹hex›', '‹n›']) {
      assert.ok(a.includes(m), `falta ${m} en:\n${a}`);
    }
    assert.deepEqual(evaluarReglas(a), []);
  });
});
