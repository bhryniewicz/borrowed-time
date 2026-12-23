// Kryształy – geometria, materiały, światło. Działa w przeglądarce (bundle robi render_crystals.mjs).
// Obraz liczy path tracer (promienie naprawdę załamują się i odbijają w kamieniu), a osobny szybki przebieg
// oddaje maskę i normalne ścianek, z których finish_crystals.py robi kontur i kreski tuszu.
import * as THREE from 'three';
import { mergeVertices } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { ImprovedNoise } from 'three/examples/jsm/math/ImprovedNoise.js';
import { WebGLPathTracer } from 'three-gpu-pathtracer';

const V = (x, y, z) => new THREE.Vector3(x, y, z);
const TAU = Math.PI * 2;
const perlin = new ImprovedNoise();
const noise = (x, y, z) => perlin.noise(x, y, z);

function rng(seed) {
	let a = seed >>> 0;
	return () => {
		a = (a + 0x6D2B79F5) | 0;
		let t = Math.imul(a ^ (a >>> 15), 1 | a);
		t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
		return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
	};
}

// ---------- geometria ----------

/** Wypukła bryła z listy płaszczyzn {n, d} (n·p <= d); każda ścianka ma własną normalną (ostry szlif). */
function solid(planes) {
	const pl = planes.map(p => ({ n: p.n.clone().normalize(), d: p.d }));
	const faces = pl.map(() => []);
	const m = new THREE.Matrix3(), e = 1e-5;
	for (let i = 0; i < pl.length; i++) for (let j = i + 1; j < pl.length; j++) for (let k = j + 1; k < pl.length; k++) {
		const [a, b, c] = [pl[i].n, pl[j].n, pl[k].n];
		m.set(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z);
		if (Math.abs(m.determinant()) < 1e-6) continue;
		const p = V(pl[i].d, pl[j].d, pl[k].d).applyMatrix3(m.invert());
		if (pl.some(q => q.n.dot(p) > q.d + e)) continue;
		for (const f of [i, j, k]) if (!faces[f].some(q => q.distanceTo(p) < 1e-4)) faces[f].push(p);
	}
	const pos = [], nor = [];
	faces.forEach((pts, i) => {
		if (pts.length < 3) return;
		const n = pl[i].n, c = pts.reduce((s, p) => s.add(p), V(0, 0, 0)).divideScalar(pts.length);
		const u = pts[0].clone().sub(c).normalize(), w = n.clone().cross(u);
		pts.sort((a, b) => Math.atan2(a.clone().sub(c).dot(w), a.clone().sub(c).dot(u))
			- Math.atan2(b.clone().sub(c).dot(w), b.clone().sub(c).dot(u)));
		for (let k = 1; k < pts.length - 1; k++) for (const p of [pts[0], pts[k], pts[k + 1]]) {
			pos.push(p.x, p.y, p.z);
			nor.push(n.x, n.y, n.z);
		}
	});
	return buffer(pos, nor);
}

function buffer(pos, nor) {
	const g = new THREE.BufferGeometry();
	g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
	if (nor) g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
	g.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array(pos.length / 3 * 2), 2));
	return g;
}

/** Naturalny słup sześciokątny ze skośnym czubem; stoi na y = 0, rośnie w górę. */
function shard(r, len, tip, rand, flat = 1) {
	const p = [{ n: V(0, -1, 0), d: 0 }], turn = rand() * TAU;
	for (let i = 0; i < 6; i++) {
		const a = turn + (i + (rand() - .5) * .28) * TAU / 6, ca = Math.cos(a), sa = Math.sin(a);
		const d = r * (.82 + rand() * .3) * (Math.abs(ca) < .5 ? flat : 1);
		p.push({ n: V(ca, -.012 - rand() * .03, sa), d });
		// czub: ścianki o różnym nachyleniu – jedna, dwie dominują jak w prawdziwym kwarcu
		const s = tip * (.78 + rand() * .6), n = V(ca, r / s, sa).normalize();
		p.push({ n, d: n.y * (len - rand() * tip * .16) });
	}
	return solid(p);
}

/** Bryłka skały: kula z szumem, płaskie ścianki. */
function rock(r, rand, detail = 2, amp = .3) {
	let g = mergeVertices(new THREE.IcosahedronGeometry(1, detail).deleteAttribute('normal').deleteAttribute('uv'));
	const p = g.attributes.position, o = rand() * 90;
	for (let i = 0; i < p.count; i++) {
		const v = V(p.getX(i), p.getY(i), p.getZ(i));
		const k = r * (1 + amp * noise(v.x * 1.7 + o, v.y * 1.7, v.z * 1.7) + amp * .5 * noise(v.x * 4 + o, v.y * 4, v.z * 4));
		p.setXYZ(i, v.x * k, v.y * k, v.z * k);
	}
	g = g.toNonIndexed();
	g.computeVertexNormals();
	g.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array(g.attributes.position.count * 2), 2));
	return g;
}

function planarUV(g, half) {
	const p = g.attributes.position, uv = new Float32Array(p.count * 2);
	for (let i = 0; i < p.count; i++) {
		uv[i * 2] = .5 + p.getX(i) / half / 2;
		uv[i * 2 + 1] = .5 + p.getY(i) / half / 2;
	}
	g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
	return g;
}

// ---------- światło ----------

/** Własne „studio” zamiast HDRI: ciemny pokój i kilka miękkich paneli {dir, w, h, col, i}. */
function studio({ top, mid, bottom, panels }) {
	const W = 1024, H = 512, a = new Float32Array(W * H * 4);
	const c = [bottom, mid, top].map(x => new THREE.Color(x[0]).multiplyScalar(x[1]));
	const ps = panels.map(p => {
		const d = V(...p.dir).normalize(), r = V(0, 1, 0).cross(d).normalize(), u = d.clone().cross(r);
		return { d, r, u, w: p.w, h: p.h, soft: p.soft ?? .12, col: new THREE.Color(p.col).multiplyScalar(p.i) };
	});
	const v = V(0, 0, 0), ss = THREE.MathUtils.smoothstep;
	for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
		const th = ((x + .5) / W - .5) * TAU, el = ((y + .5) / H - .5) * Math.PI;
		v.set(Math.cos(el) * Math.cos(th), Math.sin(el), Math.cos(el) * Math.sin(th));
		const col = v.y > 0 ? c[1].clone().lerp(c[2], v.y) : c[1].clone().lerp(c[0], -v.y);
		for (const p of ps) {
			const f = v.dot(p.d);
			if (f <= .05) continue;
			const dx = Math.abs(v.dot(p.r) / f), dy = Math.abs(v.dot(p.u) / f);
			const k = (1 - ss(dx, p.w * (1 - p.soft), p.w * (1 + p.soft))) * (1 - ss(dy, p.h * (1 - p.soft), p.h * (1 + p.soft)));
			if (k > 0) col.add(p.col.clone().multiplyScalar(k));
		}
		a.set([col.r, col.g, col.b, 1], (y * W + x) * 4);
	}
	const t = new THREE.DataTexture(a, W, H, THREE.RGBAFormat, THREE.FloatType);
	t.mapping = THREE.EquirectangularReflectionMapping;
	t.wrapS = THREE.RepeatWrapping;
	t.minFilter = t.magFilter = THREE.LinearFilter;
	t.needsUpdate = true;
	return t;
}

/** Tekstura liczona funkcją (u, v) -> [r, g, b] w sRGB 0..1. */
function paint(size, fn) {
	const d = new Uint8Array(size * size * 4);
	for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) {
		const c = fn((x + .5) / size, (y + .5) / size);
		d.set([...c.map(k => Math.round(THREE.MathUtils.clamp(k, 0, 1) * 255)), 255], (y * size + x) * 4);
	}
	const t = new THREE.DataTexture(d, size, size);
	t.colorSpace = THREE.SRGBColorSpace;
	t.minFilter = t.magFilter = THREE.LinearFilter;
	t.needsUpdate = true;
	return t;
}

const glass = o => new THREE.MeshPhysicalMaterial({ transmission: 1, roughness: 0, metalness: 0, ...o });
const mix = (a, b, t) => a.map((k, i) => k + (b[i] - k) * t);
const hex = s => new THREE.Color(s).convertLinearToSRGB().toArray();
const step = THREE.MathUtils.smoothstep;

// ---------- kamienie ----------
// build(phase 0..1) -> { group, env, sway } ; ink: 'facet' = kreski na krawędziach ścianek, 'shape' = tylko kontur bryły

function quartz() {
	const g = new THREE.Group(), r = rng(11);
	const clear = glass({ color: '#fbf4f2', ior: 1.5, roughness: .05, transmission: .72, attenuationColor: new THREE.Color('#dfe2f2'), attenuationDistance: 2.2 });
	const milk = glass({ color: '#f6e9e6', ior: 1.5, roughness: .3, transmission: .35, attenuationColor: new THREE.Color('#d8d2e0'), attenuationDistance: 1.5 });
	const base = new THREE.MeshPhysicalMaterial({ color: '#a08f98', roughness: .8 });
	const add = (geo, mat, x, y, z, tilt, lean, ink = 'facet') => {
		const m = new THREE.Mesh(geo, mat);
		m.position.set(x, y, z);
		m.rotation.set(lean, 0, tilt);
		m.userData.ink = ink;
		g.add(m);
	};
	add(shard(.34, 2.15, .55, r), clear, .02, -1.02, 0, .03, 0);
	add(shard(.25, 1.5, .42, r), clear, -.32, -.98, .06, .42, .08);
	add(shard(.23, 1.62, .4, r), clear, .36, -1.0, -.12, -.33, -.05);
	add(shard(.17, 1.02, .3, r), clear, .5, -.98, .16, -.72, .2);
	add(shard(.16, .92, .28, r), clear, -.52, -.98, .16, .86, .2);
	add(shard(.18, .95, .3, r), clear, -.12, -.98, .4, .16, .42);
	add(shard(.15, .75, .26, r), clear, .24, -.98, .44, -.28, .55);
	for (let i = 0; i < 26; i++) {
		const a = i / 26 * TAU + r() * .3, k = .35 + r() * .42;
		add(shard(.06 + r() * .06, .28 + r() * .34, .15, r), i % 3 ? milk : clear, Math.cos(a) * k * 1.05, -1.0, Math.sin(a) * k * .7,
			-Math.cos(a) * (.5 + r() * .5), Math.sin(a) * (.5 + r() * .4));
	}
	for (let i = 0; i < 9; i++) {
		const a = i / 9 * TAU;
		add(rock(.2 + r() * .08, r), base, Math.cos(a) * .48, -1.05, Math.sin(a) * .3, 0, 0, 'shape');
	}
	add(rock(.42, r, 3), base, 0, -1.08, 0, 0, 0, 'shape');
	return {
		group: g, tilt: [.16, 0, 0], size: 1.4, center: [0, -.18, 0],
		env: {
			top: ['#c9cde4', .9], mid: ['#a39cb4', .5], bottom: ['#8a5a62', .22],
			panels: [
				{ dir: [-1, .9, .8], w: .8, h: .9, col: '#fff1ea', i: 9 },
				{ dir: [1, .25, -.5], w: .35, h: 1.2, col: '#a9bdff', i: 6 },
				{ dir: [-.8, .1, -1], w: .3, h: 1.2, col: '#ffe4dc', i: 4 },
				{ dir: [.3, -.6, 1], w: .6, h: .3, col: '#d08a8a', i: .8 },
			],
		},
	};
}

function garnet() {
	// Szlif „kropla krwi”: obrys = koło + czub, funkcja podparcia daje wszystkie fasety
	const R = .86, T = 1.38, planes = [], tip = Math.PI / 2;
	const h = a => Math.max(R, T * Math.cos(a - tip));
	const facet = (a, al, rad, z) => {
		const n = V(Math.cos(a) * Math.sin(al), Math.sin(a) * Math.sin(al), Math.cos(al));
		planes.push({ n, d: rad * Math.sin(al) + z * Math.cos(al) });
	};
	const deg = Math.PI / 180, N = 9, zg = .05;
	planes.push({ n: V(0, 0, 1), d: .40 });
	for (let i = 0; i < N; i++) {
		const a = tip + (i + .5) / N * TAU, b = tip + (i + 1) / N * TAU;
		facet(a, 90 * deg, h(a), 0);
		facet(b, 90 * deg, h(b) * 1.012, 0);
		facet(a, 40 * deg, h(a), zg);
		facet(b, 47 * deg, h(b) * 1.0, zg);
		facet(b, 25 * deg, h(b) * .74, .285);
		facet(a, 138 * deg, h(a), -zg);
		facet(b, 134 * deg, h(b), -zg);
		facet(b, 146 * deg, h(b) * .56, -.44);
	}
	const g = new THREE.Group();
	const m = new THREE.Mesh(solid(planes), glass({ color: '#ffffff', ior: 1.78, attenuationColor: new THREE.Color('#c80d14'), attenuationDistance: .5 }));
	m.userData.ink = 'facet';
	g.add(m);
	return {
		group: g, tilt: [-.2, .24, -.2], size: 1.3, center: [0, .2, 0],
		env: {
			top: ['#ffb0a0', .5], mid: ['#a04048', .3], bottom: ['#7a1a22', .35],
			panels: [
				{ dir: [-.9, 1, 1.1], w: .26, h: .4, col: '#fff0ea', i: 16 },
				{ dir: [.2, .15, 1], w: .12, h: .4, col: '#ffd0c4', i: 6 },
				{ dir: [1, .15, .6], w: .17, h: .6, col: '#ff8076', i: 9 },
				{ dir: [-1, -.5, .6], w: .12, h: .3, col: '#ff8a80', i: 12 },
				{ dir: [-.2, .9, .5], w: .1, h: .1, col: '#fff0ea', i: 18 },
				{ dir: [.6, -.3, 1], w: .07, h: .16, col: '#ffe0d8', i: 14 },
				{ dir: [.5, .7, .8], w: .12, h: .1, col: '#ffc0b0', i: 14 },
				{ dir: [.4, -1, .5], w: .1, h: .2, col: '#ffb7a8', i: 12 },
				{ dir: [.8, .8, -.8], w: .25, h: .5, col: '#ff7a9a', i: 3 },
			],
		},
	};
}

function onyx() {
	// Wysoki, ścięty na rogach prostokąt (szlif schodkowy) z falującymi warstwami jak w agacie
	const planes = [{ n: V(0, 0, 1), d: .36 }, { n: V(0, 0, -1), d: .3 }], s = Math.SQRT1_2;
	const side = (x, y, w) => {
		planes.push({ n: V(x, y, 0), d: w });
		for (const [z, inset, at] of [[.55, 0, .1], [1.25, .10, .235]]) {
			const n = V(x, y, z).normalize();
			planes.push({ n, d: ((w - inset) + at * z) / Math.hypot(1, z) });
		}
		const n = V(x, y, -.8).normalize();
		planes.push({ n, d: (w + .08) / Math.hypot(1, .8) });
	};
	side(1, 0, .72); side(-1, 0, .72); side(0, 1, 1.06); side(0, -1, 1.06);
	for (const [x, y] of [[s, s], [-s, s], [s, -s], [-s, -s]]) side(x, y, 1.0);
	const geo = planarUV(solid(planes), 1.2);
	const black = hex('#08070a'), smoke = hex('#2c2a36'), bone = hex('#f3d8d8'), shade = hex('#b18b8b'), rust = hex('#6e1719');
	const map = paint(1024, (u, v) => {
		const x = (u - .5) * 2.4, y = (v - .5) * 2.4;
		const t = y - x * .5 + .16 * noise(x * 1.1 + 3, y * 1.1, 7) + .035 * noise(x * 4, y * 4, 2);
		const band = (c, w, e = .012) => step(t, c - w - e, c - w + e) * (1 - step(t, c + w - e, c + w + e));
		let c = mix(black, smoke, .55 * step(noise(t * 9, 1.5, 4), -.1, .5));
		c = mix(c, smoke, band(.62, .03) * .9);
		c = mix(c, shade, band(.44, .018));
		c = mix(c, rust, band(.27, .035));
		c = mix(c, mix(bone, shade, step(noise(t * 30, x * .6, 9), .05, .5) * .6), band(.1, .135));
		c = mix(c, rust, band(-.075, .02));
		c = mix(c, shade, band(-.27, .022));
		c = mix(c, smoke, band(-.5, .05));
		return mix(c, shade, band(-.72, .01) * .6);
	});
	const m = new THREE.Mesh(geo, new THREE.MeshPhysicalMaterial({ map, roughness: .16, ior: 1.6, clearcoat: 1, clearcoatRoughness: .02 }));
	m.userData.ink = 'facet';
	const g = new THREE.Group();
	g.add(m);
	return {
		group: g, tilt: [-.16, -.3, -.22], size: 1.24, center: [0, 0, 0],
		env: {
			top: ['#5a5c78', .3], mid: ['#30303e', .18], bottom: ['#2a1517', .15],
			panels: [
				{ dir: [-.55, 1.1, .38], w: .3, h: .5, col: '#fff0ec', i: 9, soft: .05 },
				{ dir: [-.68, .41, 1], w: .006, h: .7, col: '#fff0ec', i: 5, soft: .3 },
				{ dir: [1, .15, .12], w: .5, h: 1.6, col: '#9fb0ff', i: 7 },
				{ dir: [-1, -.1, .1], w: .35, h: 1.4, col: '#e8c8c8', i: 5 },
				{ dir: [.1, -1, .2], w: 1, h: .4, col: '#e05050', i: 4 },
				{ dir: [.1, 1, .1], w: 1, h: .3, col: '#c8d0ff', i: 6 },
			],
		},
	};
}

function opal(phase) {
	// Kaboszon: przejrzysta skorupka + mleczny rdzeń z płatkami, których barwa zależy od kąta (faza pętli)
	const r = rng(5), sites = [];
	for (let i = 0; i < 620; i++) {
		sites.push({ x: r() * 2.4 - 1.2, y: r() * 2.4 - 1.2, h: r() ** 1.6, k: r(), s: .55 + r() ** 3 * 1.5, a: r() * TAU });
	}
	const fire = ['#ff2416', '#ff5a1a', '#f0a83a', '#52cf62', '#19b9a4', '#2a72f0', '#7a48e0'].map(hex);
	const spec = t => {
		const k = THREE.MathUtils.euclideanModulo(t, 1) * fire.length, i = Math.floor(k);
		return mix(fire[i % 7], fire[(i + 1) % 7], step(k - i, .25, .75));
	};
	const look = (u, v) => {
		const x0 = (u - .5) * 2.4, y0 = (v - .5) * 2.4;
		const x = x0 + .07 * noise(x0 * 3, y0 * 3, 1), y = y0 + .07 * noise(x0 * 3, y0 * 3, 8);
		let b = null, d1 = 9, d2 = 9;
		for (const q of sites) {
			const d = Math.hypot(x - q.x, (y - q.y) * 1.25) / q.s;
			if (d < d1) { d2 = d1; d1 = d; b = q; } else if (d < d2) d2 = d;
		}
		const glow = Math.max(0, .5 + .5 * Math.cos(b.a + phase * TAU)) ** 1.8;
		const zone = step(noise(x * 1.3 + 5, y * 1.3, 3), -.55, .1);
		const streak = .75 + .25 * Math.sin((x * Math.cos(b.a) + y * Math.sin(b.a)) * 70);
		return { col: spec(.5 + .55 * noise(x * 1.1, y * 1.1, 12) + b.h * .35 + .12 * Math.sin(b.a + phase * TAU)), k: glow * zone * streak * step(d2 - d1, .0, .02) * (.6 + .4 * b.k) };
	};
	const milk = hex('#c3b0b8'), cool = hex('#6b7aa6');
	const map = paint(768, (u, v) => {
		const f = look(u, v), base = mix(milk, cool, step(noise(u * 3, v * 3, 6), -.3, .5) * .7);
		return mix(base, f.col, Math.min(1, f.k * 1.5));
	});
	const emissiveMap = paint(768, (u, v) => {
		const f = look(u, v);
		return f.col.map(c => c * f.k);
	});
	const dome = (sx, sy, sz, back) => {
		const geo = new THREE.SphereGeometry(1, 128, 96), p = geo.attributes.position;
		for (let i = 0; i < p.count; i++) p.setXYZ(i, p.getX(i) * sx, p.getY(i) * sy, p.getZ(i) * (p.getZ(i) > 0 ? sz : back));
		geo.computeVertexNormals();
		return planarUV(geo, 1.2);
	};
	const g = new THREE.Group();
	const core = new THREE.Mesh(dome(.99, .79, .5, .18), new THREE.MeshPhysicalMaterial({
		map, emissiveMap, emissive: '#ffffff', emissiveIntensity: 1.25, roughness: .45, sheen: .4, sheenColor: new THREE.Color('#cfd8ff'), sheenRoughness: .4,
	}));
	const skin = new THREE.Mesh(dome(1.06, .86, .62, .24), glass({
		ior: 1.45, color: '#ffffff', attenuationColor: new THREE.Color('#d9dcf2'), attenuationDistance: .5,
		iridescence: .25, iridescenceIOR: 1.7, iridescenceThicknessRange: [260, 260],
	}));
	core.userData.ink = 'none';
	skin.userData.ink = 'shape';
	g.add(core, skin);
	return {
		group: g, tilt: [-.24, .22, .42], size: 1.12, center: [0, 0, 0],
		env: {
			top: ['#8c94b8', .55], mid: ['#6a6478', .42], bottom: ['#5a3a44', .3],
			panels: [
				{ dir: [-.75, .95, 1], w: .32, h: .42, col: '#fff6f0', i: 13, soft: .06 },
				{ dir: [1, .1, .1], w: .4, h: 1.3, col: '#86b8ff', i: 5 },
				{ dir: [-.2, -1, .3], w: .8, h: .35, col: '#ff9a9a', i: 3 },
			],
		},
	};
}

function amethyst() {
	const g = new THREE.Group(), r = rng(29);
	const sx = 1.08, sy = .96, sz = .8;
	const lump = (p, s) => 1 + s * (.2 * noise(p.x * 1.5 + 4, p.y * 1.5, p.z * 1.5) + .12 * noise(p.x * 3.3, p.y * 3.3 + 9, p.z * 3.3));
	const rimZ = a => .16 + .16 * noise(Math.cos(a) * 1.6, Math.sin(a) * 1.6, 5);
	// skorupa: profil zewnętrzny → pas agatu na przełomie → wnętrze
	const M = 72, rows = [];
	const at = (a, el, k, s) => {
		const p = V(Math.cos(a) * Math.cos(el), Math.sin(a) * Math.cos(el), Math.sin(el));
		const q = lump(p, s) * k;
		return V(p.x * q * sx, p.y * q * sy, p.z * q * sz);
	};
	const ring = fn => rows.push(Array.from({ length: M + 1 }, (_, i) => fn((i % M) / M * TAU)));
	const E = 14, IN = 8;
	for (let j = 0; j <= E; j++) ring(a => at(a, THREE.MathUtils.lerp(-Math.PI / 2, rimZ(a), j / E), 1, 1));
	ring(a => at(a, rimZ(a) + .03, .965, 1));
	ring(a => at(a, rimZ(a) + .035, .93, 1));
	ring(a => at(a, rimZ(a) + .02, .875, 1));
	ring(a => at(a, rimZ(a), .845, 1));
	for (let j = 1; j <= IN; j++) ring(a => at(a, THREE.MathUtils.lerp(rimZ(a), -Math.PI / 2, j / IN), .82, 1));
	const part = (from, to, o) => {
		const pos = [];
		for (let j = from; j < to; j++) for (let i = 0; i < M; i++)
			for (const [y, x] of [[j, i], [j, i + 1], [j + 1, i + 1], [j, i], [j + 1, i + 1], [j + 1, i]]) pos.push(...rows[y][x].toArray());
		const geo = buffer(pos);
		geo.computeVertexNormals(); // bez wspólnych wierzchołków = ostre odłupania skały
		const m = new THREE.Mesh(geo, new THREE.MeshPhysicalMaterial({ side: THREE.DoubleSide, ...o }));
		m.userData.ink = 'shape';
		g.add(m);
	};
	part(0, E, { color: '#211f26', roughness: .6 }); // skała
	part(E, E + 1, { color: '#6d4d60', roughness: .5 });
	part(E + 1, E + 3, { color: '#a98791', roughness: .4, clearcoat: .4 }); // pas agatu na przełomie
	part(E + 3, E + 4, { color: '#a878bc', roughness: .4 });
	part(E + 4, E + 4 + IN, { color: '#4a2062', roughness: .5 });

	const mats = [['#b04fd2', .75], ['#c46fe0', .95], ['#9238bc', .6], ['#d79af0', 1.2]].map(([c, d]) =>
		glass({ color: '#ecd2f8', transmission: .84, ior: 1.55, roughness: .03, attenuationColor: new THREE.Color(c), attenuationDistance: d * 1.35 }));
	const spike = (x, y, z, cone, a, w, l, tip, mat) => {
		const m = new THREE.Mesh(shard(w, l, tip, r), mat);
		m.position.set(x, y, z);
		m.quaternion.setFromUnitVectors(V(0, 1, 0), V(Math.cos(a) * Math.sin(cone), Math.sin(a) * Math.sin(cone), Math.cos(cone)));
		m.userData.ink = 'facet';
		g.add(m);
	};
	// środek: jeden wielki szpic i korona mniejszych, rozchylona jak kolce
	spike(.02, .06, -.62, .06, 1.2, .27, 1.95, .55, mats[0]);
	for (let i = 0; i < 6; i++) {
		const a = i / 6 * TAU + .4 + r() * .3;
		spike(Math.cos(a) * .24, Math.sin(a) * .22, -.56, .36 + r() * .14, a, .17 + r() * .05, 1.25 + r() * .32, .4, mats[i % 3]);
	}
	for (let i = 0; i < 11; i++) {
		const a = i / 11 * TAU + r() * .3;
		spike(Math.cos(a) * .5, Math.sin(a) * .44, -.42, .5 + r() * .3, a, .12 + r() * .04, .66 + r() * .3, .26, mats[(i + 1) % 4]);
	}
	for (let i = 0; i < 20; i++) {
		const a = (i + r() * .5) / 20 * TAU;
		spike(Math.cos(a) * .77, Math.sin(a) * .68, -.2, -.15 + r() * .3, a, .08 + r() * .04, .3 + r() * .2, .16, mats[i % 4]);
	}
	return {
		group: g, tilt: [-.62, .55, -.08], size: 1.5, center: [0, 0, .22], bounces: [7, 9],
		env: {
			top: ['#c9b4ec', .8], mid: ['#8a62a8', .45], bottom: ['#6a2f5c', .3],
			panels: [
				{ dir: [-.8, 1, 1], w: .5, h: .6, col: '#fff2f4', i: 11 },
				{ dir: [1, .3, .3], w: .3, h: 1.2, col: '#c4a6ff', i: 7 },
				{ dir: [.2, -.8, 1], w: .4, h: .3, col: '#ff8fb8', i: 4 },
				{ dir: [-1, 0, -.4], w: .3, h: .9, col: '#e8a0ff', i: 5 },
				{ dir: [.9, .9, .5], w: .16, h: .3, col: '#fff0ff', i: 12 },
				{ dir: [.1, .2, 1], w: .1, h: .22, col: '#ffe6f4', i: 7 },
			],
		},
	};
}

export const STONES = { quartz, garnet, onyx, opal, amethyst };

// ---------- render ----------

let renderer, tracer;

function stage(id, phase, size) {
	const def = STONES[id](phase), scene = new THREE.Scene(), pivot = new THREE.Group();
	const w = Math.sin(phase * TAU);
	def.group.position.set(...def.center).multiplyScalar(-1);
	pivot.add(def.group);
	pivot.rotation.set(def.tilt[0] + .07 * (Math.cos(phase * TAU) - 1) * .5, def.tilt[1] + .26 * w, def.tilt[2]);
	scene.add(pivot);
	const cam = new THREE.PerspectiveCamera(2 * Math.atan(def.size / 7) * 180 / Math.PI, 1, .1, 50);
	cam.position.set(0, 0, 7);
	cam.updateMatrixWorld();
	scene.updateMatrixWorld(true);
	if (!renderer) {
		renderer = new THREE.WebGLRenderer({ preserveDrawingBuffer: true });
		renderer.setPixelRatio(1);
	}
	renderer.setSize(size, size, false);
	return { def, scene, cam };
}

function b64(buf) {
	const u = new Uint8Array(buf.buffer, buf.byteOffset, buf.byteLength);
	let s = '';
	for (let i = 0; i < u.length; i += 32768) s += String.fromCharCode.apply(null, u.subarray(i, i + 32768));
	return btoa(s);
}

/** Path tracing: `batches` niezależnych obrazów po `spp` próbek (średnia bez skrajnych = brak świetlików). */
let S;
window.btStart = (id, phase, size) => {
	S = stage(id, phase, size);
	const { scene, cam, def } = S;
	scene.environment = scene.background = studio(def.env);
	if (!tracer) {
		tracer = new WebGLPathTracer(renderer);
		tracer.renderToCanvas = tracer.rasterizeScene = false;
		tracer.renderDelay = tracer.minSamples = 0;
		tracer.synchronizeRenderSize = true;
		tracer.tiles.set(2, 2);
		// domyślny szum niebieski powtarza się między partiami (kropki nie znikają) – Sobol zbiega do gładkiego
		tracer._pathTracer.material.setDefine('RANDOM_TYPE', 1);
	}
	[tracer.bounces, tracer.transmissiveBounces] = def.bounces ?? [9, 14];
	tracer.filterGlossyFactor = .3;
	tracer.setScene(scene, cam);
	return renderer.getContext().getParameter(renderer.getContext().VERSION);
};
window.btBatch = async (spp, size) => {
	tracer.reset();
	const t = Date.now();
	do {
		tracer.renderSample();
		await new Promise(r => setTimeout(r, 0));
	} while (tracer.samples < spp && Date.now() - t < 560000);
	const out = new Float32Array(size * size * 4);
	renderer.readRenderTargetPixels(tracer.target, 0, 0, size, size, out);
	return { data: b64(out), samples: tracer.samples, ms: Date.now() - t };
};

/** Maska + numery ścianek: RGB = normalna ścianki pomieszana z numerem bryły, A = pokrycie. */
window.btInk = (id, phase, size) => {
	const { scene, cam } = stage(id, phase, size);
	const make = mode => (m, i) => new THREE.ShaderMaterial({
		side: THREE.DoubleSide,
		uniforms: { id: { value: (i * .6180339) % 1 }, facet: { value: m.userData.ink === mode ? 1 : 0 } },
		vertexShader: 'varying vec3 n; void main(){ n = normalize(normalMatrix*normal); gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); }',
		fragmentShader: 'varying vec3 n; uniform float id, facet; void main(){ vec3 a = normalize(n)*.5+.5; gl_FragColor = vec4(mix(vec3(.5), a, facet).xy, .05+.9*id, 1.); }',
	});
	const rt = new THREE.WebGLRenderTarget(size, size), f = make('facet');
	let i = 0;
	scene.traverse(m => { if (m.isMesh) { if (m.userData.ink === 'none') m.visible = false; m.material = f(m, i++); } });
	renderer.setClearColor(0, 0);
	renderer.setRenderTarget(rt);
	renderer.clear();
	renderer.render(scene, cam);
	const out = new Uint8Array(size * size * 4);
	renderer.readRenderTargetPixels(rt, 0, 0, size, size, out);
	renderer.setRenderTarget(null);
	rt.dispose();
	return b64(out);
};
window.btReady = true;
