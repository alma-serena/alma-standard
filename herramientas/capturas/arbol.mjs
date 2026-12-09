#!/usr/bin/env node
/**
 * Árbol de accesibilidad por pantalla: reglas que fallan + golden + veredicto.
 *
 * Uso:
 *   node arbol.mjs --base URL --archivo capturas.pantallas.json --golden DIR
 *   node arbol.mjs ... --pantallas inicio,proyectos            (declaradas en la misión)
 *   node arbol.mjs ... --pantallas inicio --actualizar          (reescribe solo esas)
 *
 * Solo GET/navegación contra datos fijos (fixtures). No hace clic ni envía formularios.
 * Salida 0 si `veredicto: pasa`; 1 si `veredicto: falla`; 2 si los argumentos no sirven.
 */
import { resolve } from 'node:path';
import { chromium } from 'playwright';
import { extraerArbol } from './lib/arbol.mjs';
import { informe, leerPantallas, revisar } from './lib/golden.mjs';

function uso() {
  console.error(`Uso:
  node arbol.mjs --base <url> --archivo <pantallas.json> --golden <dir>
Opciones:
  --pantallas <id>[,id...]   pantallas declaradas en la misión (pueden cambiar su golden)
  --actualizar               reescribe el golden de las declaradas (exige --pantallas)
  --storage <archivo.json>   storageState de Playwright (sesión, fuera del repo)
  --help`);
}

function parseArgs(argv) {
  const out = { base: null, archivo: null, golden: null, pantallas: [], actualizar: false, storage: null };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--help' || a === '-h') return { help: true };
    if (a === '--base') out.base = argv[++i];
    else if (a === '--archivo') out.archivo = argv[++i];
    else if (a === '--golden') out.golden = argv[++i];
    else if (a === '--pantallas') {
      out.pantallas.push(...(argv[++i] ?? '').split(',').map((s) => s.trim()).filter(Boolean));
    } else if (a === '--actualizar') out.actualizar = true;
    else if (a === '--storage') out.storage = argv[++i];
    else throw new Error(`Argumento desconocido: ${a}`);
  }
  if (!out.base || !out.archivo || !out.golden) throw new Error('Faltan --base, --archivo o --golden');
  if (out.actualizar && out.pantallas.length === 0) {
    throw new Error('--actualizar exige --pantallas: solo se reescriben las pantallas declaradas');
  }
  return out;
}

async function main() {
  let args;
  let pantallas;
  try {
    args = parseArgs(process.argv.slice(2));
    if (args.help) { uso(); return 0; }
    pantallas = await leerPantallas(resolve(args.archivo));
  } catch (e) {
    console.error(e.message);
    uso();
    return 2;
  }

  const base = args.base.replace(/\/$/, '');
  const browser = await chromium.launch({ headless: true });
  try {
    const obtenerArbol = async (p) => {
      const context = await browser.newContext({
        viewport: { width: p.ancho, height: p.alto },
        deviceScaleFactor: 1,
        colorScheme: p.colorScheme,
        ...(args.storage ? { storageState: resolve(args.storage) } : {}),
      });
      try {
        const page = await context.newPage();
        // Solo navegación GET. Sin clic ni submit.
        const resp = await page.goto(`${base}${p.ruta}`, { waitUntil: 'networkidle', timeout: 60_000 });
        if (resp && resp.status() >= 400) throw new Error(`HTTP ${resp.status()} en ${p.ruta}`);
        return await extraerArbol(page);
      } finally {
        await context.close();
      }
    };
    const resultados = await revisar({
      pantallas,
      declaradas: args.pantallas,
      goldenDir: resolve(args.golden),
      actualizar: args.actualizar,
      obtenerArbol,
    });
    const { texto, resumen } = informe(resultados);
    process.stdout.write(texto);
    return resumen.veredicto === 'pasa' ? 0 : 1;
  } finally {
    await browser.close();
  }
}

main().then((code) => { process.exitCode = code; }).catch((err) => {
  console.error(err?.stack || err);
  // Una corrida rota nunca termina sin veredicto: no se comprobó nada.
  process.stdout.write('veredicto: falla · error de corrida: no se comprobó ninguna pantalla\n');
  process.exitCode = 1;
});
