// Błysk kryształu: gotowa ikona autora (siatka 64×64) dostaje w three.js płaskorzeźbę – każda plama barwy to osobna,
// lekko pochylona ścianka z lustrzanego metalu. Nad nią przesuwa się podłużna lampa (RectAreaLight), więc pas światła
// łamie się na ściankach jak w prawdziwym szlifie; na końcu iskra na krawędzi. Wynik: samo światło (bez rysunku ikony).
import * as THREE from 'three';
import { RectAreaLightUniformsLib } from 'three/addons/lights/RectAreaLightUniformsLib.js';

export const N = 64, FRAMES = 16;
const SS = 4, LAMP_H = 34, LAMP_W = 7, INK = [0x1b, 0x1a, 0x1d];
// spark: komórka ikony; tilt: rozrzut ścianek; dome: [cx, cy, promień x, promień y] – gładka kopuła zamiast ścianek
export const STONES = {
	quartz: { spark: [36, 14], tilt: .13, seed: 11 },
	garnet: { spark: [50, 15], tilt: .15, seed: 5 },
	onyx: { spark: [44, 26], tilt: .13, seed: 23 },
	opal: { spark: [32, 17], tilt: .10, seed: 7, dome: [32, 32, 20, 22] },
	amethyst: { spark: [47, 16], tilt: .15, seed: 31 },
};

RectAreaLightUniformsLib.init();
const renderer = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
renderer.setSize(N * SS, N * SS);
renderer.toneMapping = THREE.NoToneMapping;
renderer.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(0, N, 0, -N, 1, 400);
cam.position.z = 200;

function rng(seed) {
	let a = seed >>> 0;
	return () => {
		a = (a + 0x6D2B79F5) | 0;
		let t = Math.imul(a ^ (a >>> 15), 1 | a);
		t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
		return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
	};
}

async function cells(url) {
	const im = new Image();
	im.src = url;
	await im.decode();
	const c = document.createElement('canvas');
	c.width = c.height = N;
	const x = c.getContext('2d');
	x.imageSmoothingEnabled = false;
	x.drawImage(im, 0, 0, N, N);
	return x.getImageData(0, 0, N, N).data;
}

const near = (i) => [i % N > 0 ? i - 1 : -1, i % N < N - 1 ? i + 1 : -1, i - N, i + N].filter(j => j >= 0 && j < N * N);

/** Numer ścianki każdej komórki; -1 – tło albo tusz (obrys, cienkie kreski), tam światło nie pada. */
function facets(px) {
	const ink = i => INK.every((v, k) => px[i * 4 + k] === v), solid = i => px[i * 4 + 3] > 127;
	const id = new Int32Array(N * N).fill(-2), out = new Uint8Array(N * N);
	let edge = [...id.keys()].filter(i => !solid(i) || i % N === 0 || i % N === N - 1 || i < N || i >= N * (N - 1));
	for (let d = 0; d < 4; d++) {
		edge.forEach(i => { out[i] = 1; });
		edge = [...new Set(edge.flatMap(near))].filter(j => !out[j] && ink(j));
	}
	const wide = i => {  // tusz jest ścianką tylko tam, gdzie mieści się w nim kwadrat 3×3
		for (let dy = -2; dy <= 0; dy++) for (let dx = -2; dx <= 0; dx++) {
			let ok = true;
			for (let k = 0; k < 9 && ok; k++) ok = ink(i + (dy + (k / 3 | 0)) * N + dx + k % 3);
			if (ok) return true;
		}
		return false;
	};
	for (let i = 0; i < N * N; i++) if (!solid(i) || (ink(i) && (out[i] || !wide(i)))) id[i] = -1;
	const regs = [];
	for (let i = 0; i < N * N; i++) if (id[i] === -2) {
		const r = regs.length, list = [i];
		id[i] = r;
		for (let q = 0; q < list.length; q++) for (const j of near(list[q]))
			if (id[j] === -2 && [0, 1, 2].every(k => px[j * 4 + k] === px[i * 4 + k])) { id[j] = r; list.push(j); }
		regs.push(list);
	}
	const order = [...regs.keys()].sort((a, b) => regs[a].length - regs[b].length);
	for (const r of order) if (regs[r].length < 9) {  // okruchy dołączają do sąsiada z najdłuższą wspólną krawędzią
		const n = {};
		for (const i of regs[r]) for (const j of near(i)) if (id[j] >= 0 && id[j] !== r) n[id[j]] = (n[id[j]] || 0) + 1;
		const to = Object.keys(n).sort((a, b) => n[b] - n[a])[0];
		if (to === undefined) continue;
		for (const i of regs[r]) { id[i] = Number(to); regs[to].push(i); }
		regs[r] = [];
	}
	return { id, regs };
}

function relief(px, o) {
	const { id, regs } = facets(px), rand = rng(o.seed);
	const nor = regs.map(list => {
		if (!list.length) return null;
		const cx = list.reduce((s, i) => s + i % N, 0) / list.length, cy = list.reduce((s, i) => s + (i / N | 0), 0) / list.length;
		return [(cx - 32) / 32 * o.tilt * .5 + (rand() - .5) * o.tilt, -(cy - 32) / 32 * o.tilt * .5 + (rand() - .5) * o.tilt];
	});
	const pos = [], nn = [];
	for (let i = 0; i < N * N; i++) if (id[i] >= 0) {
		const x = i % N, y = i / N | 0;
		for (const [a, b] of [[0, 0], [0, 1], [1, 0], [1, 0], [0, 1], [1, 1]]) {
			let [nx, ny] = nor[id[i]];
			if (o.dome) {
				const u = (x + a - o.dome[0]) / o.dome[2], v = (y + b - o.dome[1]) / o.dome[3], q = u * u + v * v;
				if (((x + .5 - o.dome[0]) / o.dome[2]) ** 2 + ((y + .5 - o.dome[1]) / o.dome[3]) ** 2 < 1) { nx = u * q * .22; ny = -v * q * .22; }
			}
			pos.push(x + a, -(y + b), 0);
			nn.push(...new THREE.Vector3(nx, ny, 1).normalize().toArray());
		}
	}
	const g = new THREE.BufferGeometry();
	g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
	g.setAttribute('normal', new THREE.Float32BufferAttribute(nn, 3));
	return g;
}

/** Iskra: czteroramienna gwiazdka z dwóch klinów, przycięta rysunkiem (te same komórki co płaskorzeźba). */
function star(r, w) {
	const s = new THREE.Shape();
	for (let k = 0; k < 8; k++) {
		const a = k * Math.PI / 4, q = k % 2 ? w : r;
		s[k ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q);
	}
	return new THREE.Mesh(new THREE.ShapeGeometry(s), new THREE.MeshBasicMaterial({ color: 0xffffff, stencilWrite: false }));
}

const ease = (a, b, t) => THREE.MathUtils.smoothstep(t, a, b);

/** Klatki jednego kamienia: PNG (dataURL) szarego światła 256×256; pack.py sprowadza je do komórek ikony. */
export async function strip(id) {
	const o = STONES[id], px = await cells(`/icons/${id}.png`), scene = new THREE.Scene();
	const body = new THREE.Mesh(relief(px, o), new THREE.MeshStandardMaterial({ color: 0xffffff, metalness: 1, roughness: .2 }));
	scene.add(body);
	const lamp = new THREE.RectAreaLight(0xffffff, 1, 200, LAMP_W);
	scene.add(lamp);
	const spark = star(1, .16);
	spark.position.set(o.spark[0] + .5, -o.spark[1] - .5, 5);
	scene.add(spark);
	const res = [];
	for (let f = 0; f < FRAMES; f++) {
		const t = f / (FRAMES - 1);
		// lampa idzie po przekątnej z lewej-góry na dół-prawą; jest ustawiona w poprzek ruchu i świeci w dół
		const s = THREE.MathUtils.lerp(-34, 40, ease(-.12, .86, t)) , c = Math.SQRT1_2;
		lamp.position.set(32 + s * c, -32 - s * c, LAMP_H);
		lamp.up.set(c, -c, 0);
		lamp.lookAt(lamp.position.x, lamp.position.y, 0);
		lamp.intensity = f === 0 || f === FRAMES - 1 ? 0 : 1.2;
		const k = ease(.55, .74, t) * (1 - ease(.78, .98, t));
		spark.visible = k > .02;
		spark.scale.setScalar(Math.max(.01, 13 * k));
		renderer.render(scene, cam);
		res.push(renderer.domElement.toDataURL('image/png'));
	}
	return res;
}
