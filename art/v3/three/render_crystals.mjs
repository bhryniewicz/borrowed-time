// Render kryształów poza grą. Użycie: node render_crystals.mjs <katalog_na_surowe> [--stones=a,b] [--size=1024]
//   [--spp=40] [--batches=6] [--frames=16] [--fsize=320] [--fspp=30] [--still=0|1] [--entry=parts.mjs]
// Zapisuje surowe .f32 (światło liniowe) i .ink (maska + ścianki); obraz końcowy robi finish_crystals.py.
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import fs from 'node:fs';
import path from 'node:path';
import esbuild from 'esbuild';

const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const here = path.dirname(fileURLToPath(import.meta.url));
const out = process.argv[2];
const o = { stones: 'quartz,garnet,onyx,opal,amethyst', size: 1024, spp: 40, batches: 6, frames: 0, fsize: 320, fspp: 30, still: 1, entry: 'crystals.mjs' };
for (const a of process.argv.slice(3)) { const [k, v] = a.slice(2).split('='); o[k] = isNaN(v) ? v : Number(v); }
fs.mkdirSync(out, { recursive: true });

const js = await esbuild.build({ entryPoints: [path.join(here, o.entry)], bundle: true, write: false, format: 'iife' });
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await browser.newPage();
page.setDefaultTimeout(0);
page.on('console', m => { if (m.type() === 'error') console.log('[strona]', m.text().slice(0, 600)); });
page.on('pageerror', e => console.log('[błąd]', e.message));
await page.setContent('<html><body></body></html>');
await page.addScriptTag({ content: js.outputFiles[0].text });
await page.waitForFunction('window.btReady');

async function shot(id, phase, size, spp, batches, name) {
	await page.evaluate(([a, b, c]) => btStart(a, b, c), [id, phase, size]);
	const parts = [];
	let ms = 0, n = 0;
	for (let i = 0; i < batches; i++) {
		const r = await page.evaluate(([a, b]) => btBatch(a, b), [spp, size]);
		parts.push(Buffer.from(r.data, 'base64'));
		ms += r.ms; n += r.samples;
	}
	fs.writeFileSync(path.join(out, name + '.f32'), Buffer.concat(parts));
	fs.writeFileSync(path.join(out, name + '.ink'), Buffer.from(await page.evaluate(([a, b, c]) => btInk(a, b, c), [id, phase, size * 2]), 'base64'));
	console.log(`${name}: ${size}px, ${n.toFixed(0)} próbek, ${(ms / 1000).toFixed(0)} s`);
}

for (const id of String(o.stones).split(',')) {
	if (o.still) await shot(id, 0, o.size, o.spp, o.batches, id);
	for (let f = 0; f < o.frames; f++) await shot(id, f / o.frames, o.fsize, o.fspp, 3, `${id}_f${String(f).padStart(2, '0')}`);
}
await browser.close();
