import { describe, it, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtemp, readFile, rm, unlink, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { clasificar, diffLineas, informe, validarPantallas } from '../lib/golden.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const base = pathToFileURL(join(root, 'fixtures', 'arbol')).href;

let dir;
let archivo;
let golden;
const g = (id) => join(golden, `${id}.aria.yml`);

function correr(...extra) {
  const r = spawnSync(process.execPath, [
    join(root, 'arbol.mjs'), '--base', base, '--archivo', archivo, '--golden', golden, ...extra,
  ], { encoding: 'utf8', timeout: 120_000 });
  const lineas = r.stdout.trimEnd().split('\n');
  return { code: r.status, out: r.stdout, err: r.stderr, ultima: lineas[lineas.length - 1] };
}

before(async () => {
  dir = await mkdtemp(join(tmpdir(), 'alma-arbol-'));
  archivo = join(dir, 'capturas.pantallas.json');
  golden = join(dir, 'golden');
  await writeFile(archivo, JSON.stringify({
    pantallas: {
      limpia: { ruta: '/limpia.html' },
      volatil: { ruta: '/volatil.html', ancho: 390, tema: 'oscuro' },
    },
  }));
});
after(async () => { await rm(dir, { recursive: true, force: true }); });

describe('golden por pantallas declaradas (C2, C4)', () => {
  it('sin golden y sin declarar: falla con salida 1', () => {
    const r = correr();
    assert.equal(r.code, 1, r.out + r.err);
    assert.match(r.out, /FALLA limpia: sin-golden/);
    assert.match(r.ultima, /^veredicto: falla · .*sin golden 2/);
    assert.match(r.out, /^no comprobado:$/m);
  });

  it('declaradas + --actualizar crea los golden y pasa', async () => {
    const r = correr('--pantallas', 'limpia,volatil', '--actualizar');
    assert.equal(r.code, 0, r.out + r.err);
    assert.match(r.out, /ok {4}limpia: nueva-declarada \(golden actualizado\)/);
    assert.match(r.ultima, /^veredicto: pasa · pantallas 2 · reglas 0 · diferencias declaradas 2 · no declaradas 0/);
    assert.match(await readFile(g('limpia'), 'utf8'), /heading "Proyectos" \[level=1\]/);
  });

  it('segunda corrida sin declarar: datos volátiles no generan diferencia', () => {
    const r = correr();
    assert.equal(r.code, 0, r.out + r.err);
    assert.match(r.out, /ok {4}volatil: igual/);
    assert.match(r.ultima, /^veredicto: pasa · .*diferencias declaradas 0 · no declaradas 0 · sin golden 0/);
  });

  it('diferencia declarada se muestra y no falla; no declarada falla', async () => {
    await writeFile(g('limpia'), (await readFile(g('limpia'), 'utf8')).replace('"Activos"', '"Viejo"'));
    await writeFile(g('volatil'), (await readFile(g('volatil'), 'utf8')).replace('"Misiones"', '"Antes"'));
    const r = correr('--pantallas', 'limpia');
    assert.equal(r.code, 1, r.out + r.err);
    assert.match(r.out, /ok {4}limpia: diferencia-declarada\n {4}- .*"Viejo"/);
    assert.match(r.out, /\+ {3}- heading "Activos" \[level=2\]/);
    assert.match(r.out, /FALLA volatil: diferencia-no-declarada/);
    assert.match(r.ultima, /^veredicto: falla · .*diferencias declaradas 1 · no declaradas 1/);
  });

  it('--actualizar reescribe solo el golden declarado', async () => {
    const antesVolatil = await readFile(g('volatil'), 'utf8');
    const r = correr('--pantallas', 'limpia', '--actualizar');
    assert.equal(r.code, 1, 'volatil sigue sin declarar y distinto');
    assert.match(r.out, /limpia: diferencia-declarada \(golden actualizado\)/);
    assert.doesNotMatch(await readFile(g('limpia'), 'utf8'), /"Viejo"/);
    assert.equal(await readFile(g('volatil'), 'utf8'), antesVolatil);
  });

  it('golden ausente de una pantalla no declarada falla', async () => {
    await writeFile(g('volatil'), '');
    await unlink(g('volatil'));
    const r = correr();
    assert.equal(r.code, 1);
    assert.match(r.out, /FALLA volatil: sin-golden/);
    assert.match(r.ultima, /sin golden 1/);
  });

  it('pantalla declarada que no existe en el archivo falla', () => {
    const r = correr('--pantallas', 'volatil,fantasma', '--actualizar');
    assert.equal(r.code, 1);
    assert.match(r.out, /FALLA fantasma: declarada-inexistente/);
  });

  it('--actualizar sin --pantallas no corre (salida 2)', () => {
    const r = correr('--actualizar');
    assert.equal(r.code, 2);
    assert.match(r.err, /--actualizar exige --pantallas/);
  });

  it('una regla que falla tumba el veredicto aunque el golden coincida', async () => {
    await writeFile(archivo, JSON.stringify({ pantallas: { main2: '/regla-main-multiple.html' } }));
    assert.equal(correr('--pantallas', 'main2', '--actualizar').code, 1);
    const r = correr();
    assert.equal(r.code, 1);
    assert.match(r.out, /ok {4}main2: igual\n {2}FALLA regla main-multiple/);
    assert.match(r.ultima, /^veredicto: falla · pantallas 1 · reglas 1 · /);
  });
});

describe('golden (puro)', () => {
  it('clasificar cubre los cinco estados', () => {
    assert.equal(clasificar('a', 'a', false), 'igual');
    assert.equal(clasificar('a', 'b', true), 'diferencia-declarada');
    assert.equal(clasificar('a', 'b', false), 'diferencia-no-declarada');
    assert.equal(clasificar('a', null, true), 'nueva-declarada');
    assert.equal(clasificar('a', null, false), 'sin-golden');
  });

  it('diffLineas marca quitadas y agregadas', () => {
    assert.deepEqual(diffLineas('x\ny\nz', 'x\nw\nz'), ['- y', '+ w']);
  });

  it('validarPantallas rechaza ruta, ancho y tema inválidos', () => {
    assert.throws(() => validarPantallas({}), /pantallas/);
    assert.throws(() => validarPantallas({ pantallas: { a: { ruta: 'x' } } }), /ruta/);
    assert.throws(() => validarPantallas({ pantallas: { a: { ruta: '/', ancho: 10 } } }), /ancho/);
    assert.throws(() => validarPantallas({ pantallas: { a: { ruta: '/', tema: 'gris' } } }), /tema/);
    const p = validarPantallas({ pantallas: { a: '/', b: { ruta: '/b', ancho: 390, tema: 'oscuro' } } });
    assert.deepEqual([p.get('a').ancho, p.get('a').tema, p.get('b').colorScheme], [1440, 'claro', 'dark']);
  });

  it('informe termina en la línea de veredicto', () => {
    const { texto, resumen } = informe([{ id: 'a', estado: 'error', error: 'x', reglas: [], diff: [] }]);
    assert.equal(resumen.veredicto, 'falla');
    assert.match(texto.trimEnd().split('\n').pop(), /^veredicto: falla · .*errores 1$/);
  });
});
