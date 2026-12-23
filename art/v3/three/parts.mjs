// Części do Maszyn – trzy warianty ikony (kowadło, sterta, skrzyżowane). Światło, path tracing i kreski: crystals.mjs.
// Bryły są rzeźbione funkcją odległości (SDF): wyszczerbienia, wgniecenia i krew leżąca na powierzchni to geometria.
// Rdza i starte krawędzie idą w UV (u = rdza, v = starcie), a tekstury są tylko tabelą „rdza × starcie → materiał”.
import * as THREE from 'three';
import { ImprovedNoise } from 'three/examples/jsm/math/ImprovedNoise.js';
import { STONES } from './crystals.mjs';

const TAU = Math.PI * 2;
const { min, max, abs, hypot, sin, cos, atan2, sqrt, floor } = Math;
const perlin = new ImprovedNoise();
const noise = (x, y, z) => perlin.noise(x, y, z);
const clamp = (x, a = 0, b = 1) => min(b, max(a, x));
const step = THREE.MathUtils.smoothstep;
const smin = (a, b, k) => { const h = max(k - abs(a - b), 0) / k; return min(a, b) - h * h * k * .25; };
const smax = (a, b, k) => -smin(-a, -b, k);

// ---------- cegiełki SDF ----------

/** Prostopadłościan (połówki boków) ze ściętą krawędzią c. */
function box(x, y, z, a, b, c, ch = .03) {
	const X = abs(x) - a, Y = abs(y) - b, Z = abs(z) - c;
	const d = hypot(max(X, 0), max(Y, 0), max(Z, 0)) + min(max(X, Y, Z), 0);
	return max(d, (max(X + Y, Y + Z, X + Z) + ch) * Math.SQRT1_2);
}
const capsule = (x, y, z, a, b, r0, r1 = r0) => {
	const bx = b[0] - a[0], by = b[1] - a[1], bz = b[2] - a[2], px = x - a[0], py = y - a[1], pz = z - a[2];
	const t = clamp((px * bx + py * by + pz * bz) / (bx * bx + by * by + bz * bz));
	return hypot(px - bx * t, py - by * t, pz - bz * t) - (r0 + (r1 - r0) * t);
};
const ball = (x, y, z, c, r) => hypot(x - c[0], y - c[1], z - c[2]) - r;
/** Graniastosłup n-kątny o osi Y. */
function prism(x, y, z, n, r, h, ch = .03) {
	const s = TAU / n, a = atan2(z, x), k = a - s * Math.round(a / s), l = hypot(x, z);
	const R = l * cos(k) - r, Y = abs(y) - h;
	return max(R, Y, (R + Y + ch) * Math.SQRT1_2);
}
/** Gwint o osi Y: grzbiety po skosie, zanikające przy końcach. */
function thread(x, y, z, r, y0, y1, pitch, amp) {
	const t = y / pitch + atan2(z, x) / TAU, k = abs(t - floor(t) - .5) * 2;
	return max(hypot(x, z) - r - amp * (step(k, .15, .85) - .5), y0 - y, y - y1) * .8;
}

// ---------- SDF -> siatka (surface nets) ----------

const hammered = (amp, f, seed) => (x, y, z) =>
	amp * noise(x * f + seed, y * f, z * f) + amp * .45 * noise(x * f * 2.7, y * f * 2.7 + seed, z * f * 2.7);

/** `fn(x,y,z)` w pudle [lo, hi], `detail` dodawany tylko przy powierzchni, `n` komórek na najdłuższy bok. */
function sculpt(fn, lo, hi, { n = 150, detail = null, rust = 0, wear = 1, seed = 1 } = {}) {
	const h = max(hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]) / n;
	const f = (x, y, z) => { const d = fn(x, y, z); return detail && abs(d) < .12 ? d + detail(x, y, z) : d; };
	const N = [0, 1, 2].map(i => Math.ceil((hi[i] - lo[i]) / h) + 1), [A, B, C] = N, AB = A * B;
	const v = new Float32Array(AB * C);
	for (let k = 0, i = 0; k < C; k++) for (let j = 0; j < B; j++) for (let a = 0; a < A; a++, i++)
		v[i] = f(lo[0] + a * h, lo[1] + j * h, lo[2] + k * h);
	const id = new Int32Array(AB * C).fill(-1), pos = [], nor = [], uv = [], idx = [], e = h * .8;
	for (let k = 0; k < C - 1; k++) for (let j = 0; j < B - 1; j++) for (let a = 0; a < A - 1; a++) {
		const o = a + j * A + k * AB;
		let s = 0, X = 0, Y = 0, Z = 0;
		const edge = (p, q, x, y, z, ax) => {
			if ((v[p] < 0) === (v[q] < 0)) return;
			const t = v[p] / (v[p] - v[q]);
			X += x + (ax === 0) * t; Y += y + (ax === 1) * t; Z += z + (ax === 2) * t; s++;
		};
		for (let u = 0; u < 2; u++) for (let w = 0; w < 2; w++) {
			edge(o + u * A + w * AB, o + 1 + u * A + w * AB, 0, u, w, 0);
			edge(o + u + w * AB, o + u + A + w * AB, u, 0, w, 1);
			edge(o + u + w * A, o + u + w * A + AB, u, w, 0, 2);
		}
		if (!s) continue;
		let x = lo[0] + (a + X / s) * h, y = lo[1] + (j + Y / s) * h, z = lo[2] + (k + Z / s) * h, gx, gy, gz, d, lap;
		for (let r = 0; r < 2; r++) {
			d = f(x, y, z);
			const q = [f(x + e, y, z), f(x - e, y, z), f(x, y + e, z), f(x, y - e, z), f(x, y, z + e), f(x, y, z - e)];
			gx = q[0] - q[1]; gy = q[2] - q[3]; gz = q[4] - q[5];
			lap = (q[0] + q[1] + q[2] + q[3] + q[4] + q[5] - 6 * d) / e;
			const l = hypot(gx, gy, gz) || 1;
			const m = clamp(d * 2 * e / l, -h * .5, h * .5);
			gx /= l; gy /= l; gz /= l;
			if (!r) { x -= gx * m; y -= gy * m; z -= gz * m; }
		}
		id[o] = pos.length / 3;
		pos.push(x, y, z); nor.push(gx, gy, gz);
		// rdza siedzi w zagłębieniach i plamach; wypukłe krawędzie są wytarte do gołego metalu
		const spot = noise(x * 1.9 + seed * 7, y * 1.9, z * 1.9) + .5 * noise(x * 5, y * 5 + seed, z * 5) + .16 * noise(x * 15, y * 15, z * 15 + seed);
		const w = step(lap, .12, .75) * (.55 + .45 * step(noise(x * 7, y * 7, z * 7 + seed), -.4, .0)) * wear;
		uv.push(clamp(step(spot + rust + .08 + max(0, -lap) * .7, .22, .5) - w * .6), clamp(w));
	}
	const quad = (p, a, b, c, d) => (v[p] < 0 ? idx.push(a, b, c, a, c, d) : idx.push(a, c, b, a, d, c));
	for (let k = 1; k < C - 1; k++) for (let j = 1; j < B - 1; j++) for (let a = 1; a < A - 1; a++) {
		const o = a + j * A + k * AB, s = v[o] < 0;
		if (s !== v[o + 1] < 0) quad(o, id[o - A - AB], id[o - AB], id[o], id[o - A]);
		if (s !== v[o + A] < 0) quad(o, id[o - 1 - AB], id[o - 1], id[o], id[o - AB]);
		if (s !== v[o + AB] < 0) quad(o, id[o - 1 - A], id[o - A], id[o], id[o - 1]);
	}
	const g = new THREE.BufferGeometry();
	g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
	g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
	g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
	g.setIndex(idx);
	return g;
}

// ---------- materiały ----------

function table(fn, srgb) {
	const S = 64, d = new Uint8Array(S * S * 4);
	for (let y = 0; y < S; y++) for (let x = 0; x < S; x++)
		d.set([...fn(x / (S - 1), y / (S - 1)).map(k => Math.round(clamp(k) * 255)), 255], (y * S + x) * 4);
	const t = new THREE.DataTexture(d, S, S);
	if (srgb) t.colorSpace = THREE.SRGBColorSpace;
	t.minFilter = t.magFilter = THREE.LinearFilter;
	t.needsUpdate = true;
	return t;
}
const hex = s => new THREE.Color(s).convertLinearToSRGB().toArray();
const mix = (a, b, t) => a.map((k, i) => k + (b[i] - k) * t);

/** Stare żelazo: [goły metal, starta krawędź, rdza ciemna, rdza jasna]. */
function metal(iron = '#444758', edge = '#f0e2dc', r0 = '#6e2f1e', r1 = '#d06a34', rough = .34) {
	const c = [iron, edge, r0, r1].map(hex);
	const map = table((u, v) => mix(mix(c[0], mix(c[3], c[2], step(u, .45, 1)), step(u, .1, .6)), c[1], v), true);
	const rm = table((u, v) => [0, rough + (.85 - rough) * step(u, .1, .6) - (rough - .2) * v, 1 - .85 * step(u, .15, .7)]);
	return new THREE.MeshPhysicalMaterial({ map, roughnessMap: rm, metalnessMap: rm, roughness: 1, metalness: 1, side: THREE.DoubleSide });
}
const blood = () => new THREE.MeshPhysicalMaterial({
	color: '#8e050a', roughness: .6, clearcoat: 1, clearcoatRoughness: .02, emissive: '#7a0004', emissiveIntensity: .35, side: THREE.DoubleSide,
});

function put(parent, geo, mat, { at = [0, 0, 0], rot = [0, 0, 0], ink = 'facet' } = {}) {
	const m = new THREE.Mesh(geo, mat);
	m.position.set(...at);
	m.rotation.set(...rot);
	m.userData.ink = ink;
	parent.add(m);
	return m;
}
/** Bryła z krwią: ta sama powierzchnia odsunięta o grubość kropli i przycięta do obszaru `area`. */
function bloody(parent, fn, area, lo, hi, thick, o) {
	const f = (x, y, z) => {
		const a = area(x, y, z) + .035 * noise(x * 8, y * 8, z * 8);
		return smax(fn(x, y, z) - thick * (.75 + .6 * step(-a, 0, .12)), a, .04);
	};
	put(parent, sculpt(f, lo, hi, { n: 150 }), blood(), { ...o, ink: 'shape' });
}

// ---------- elementy ----------

/** Zębatka o osi Z. */
function gear(R, teeth, th, hole, holes, tooth = .2) {
	const s = TAU / teeth;
	return (x, y, z) => {
		const l = hypot(x, y), a = atan2(y, x), k = a - s * Math.round(a / s), tx = l * cos(k), ty = abs(l * sin(k));
		let d = l - R;
		const w = R * s * .29 - (tx - R) * .28; // ząb zwężany ku końcowi
		d = smin(d, max(tx - R - tooth, ty - w, .5 * R - tx), .03);
		d = max(d, hole - l);
		if (holes) {
			const q = TAU / holes, b = a - q * (floor(a / q) + .5), hx = l * cos(b) - R * .57, hy = l * sin(b);
			d = max(d, R * .2 - hypot(hx, hy));
		}
		const rim = th * (l > R * .8 || l < hole + .13 ? 1 : .6); // wyższy wieniec i piasta
		const Z = abs(z) - rim;
		return max(d, Z, (d + Z + .035) * Math.SQRT1_2) * .85;
	};
}
/** Śruba o osi Y: łeb sześciokątny u góry (y = 0 pod łbem), gwint w dół. */
const bolt = (r, len, head, hh) => (x, y, z) => min(
	prism(x, y - hh, z, 6, head, hh, .05),
	smin(hypot(max(hypot(x, z) - r, 0), max(-y - len * .3, y, 0)), thread(x, y, z, r, -len, -len * .2, .15, .075), .02),
);
/** Kuty kolec o osi Y: czworokątny, łeb u góry, szpic w dół na y = -len. */
const spike = (w, len, head) => (x, y, z) => {
	const t = clamp(-y / len), r = w * (1 - t) ** .75 + .004, tw = .5 * t, c = cos(tw), s = sin(tw);
	const X = abs(x * c - z * s), Z = abs(x * s + z * c);
	const shaft = max(max(X, Z) - r, (X + Z - r * 1.72) * Math.SQRT1_2, y, -y - len) * .8;
	return min(shaft, box(x, y - .09, z, head, .1, head, .08));
};
/** Ogniwo łańcucha w płaszczyźnie XY, wydłużone po X. */
const link = (a, r, t) => (x, y, z) => hypot(hypot(max(abs(x) - a, 0), y) - r, z) - t;

// ---------- warianty ----------

const IRON_LIGHT = {
	top: ['#8f93b4', .55], mid: ['#4c4c62', .32], bottom: ['#3a2228', .25],
	panels: [
		{ dir: [-.75, 1.2, .5], w: .5, h: .5, col: '#fff2ec', i: 10 },
		{ dir: [-.7, .3, 1], w: .12, h: .7, col: '#dfe2ff', i: 2.6 },
		{ dir: [-.3, .5, 1], w: .05, h: .09, col: '#ffffff', i: 40 },
		{ dir: [1, .3, -.35], w: .4, h: 1.4, col: '#a9b8ff', i: 9 },
		{ dir: [-1, .1, -.5], w: .3, h: 1.2, col: '#ffd9cc', i: 6 },
		{ dir: [.1, 1, -.6], w: 1.1, h: .4, col: '#dfe2ff', i: 3.5 },
		{ dir: [.4, -.9, .7], w: .7, h: .35, col: '#e0443c', i: .8 },
	],
};

function anvil() {
	const g = new THREE.Group();
	const dent = hammered(.016, 5, 3);
	const body = (x, y, z) => {
		const top = box(x - .2, y - .36, z, .68, .19, .33, .05);
		const t = clamp((-x - .4) / .78), r = .27 * (1 - t) ** .7 + .035; // róg
		const horn = max(hypot(y - (.55 - r), z) - r, y - .545, x + .36, -x - 1.2) * .8;
		const wy = clamp((y + .5) / .8), wx = .27 + .2 * (2 * wy - .9) ** 2; // talia
		const waist = max(abs(x - .1) - wx, abs(z) - .19 - .1 * (2 * wy - 1) ** 2, abs(y + .12) - .45) * .8;
		let d = smin(smin(top, waist, .12), horn, .05);
		d = smin(d, box(x - .1, y + .62, z, .62, .15, .4, .06), .05);
		return smax(d, .27 - hypot((x - .1) * .8, y + .86), .03); // łuk między stopami
	};
	const chips = (x, y, z) => {
		const n = noise(x * 4.2 + 2, y * 4.2, z * 4.2);
		return dent(x, y, z) + .09 * step(n, .33, .62);
	};
	const solid = (x, y, z) => body(x, y, z) + chips(x, y, z);
	const iron = metal();
	put(g, sculpt(body, [-1.3, -.85, -.5], [1, .65, .5], { n: 210, detail: chips, rust: -.02, seed: 2 }), iron);
	// kałuża na gładzi i zacieki po przodzie
	bloody(g, solid, (x, y, z) => {
		let d = (hypot((x + .02) / 1.5, (z - .1) * 1.05, (y - .55) * .8) - .3) * .9;
		for (const [a, l, r] of [[-.2, .3, .055], [.0, .74, .07], [.17, .42, .05], [.34, .2, .045]])
			d = smin(d, min(capsule(x, y, z, [a, .55, .34], [a + .01, .55 - l, .3], r * .8), ball(x, y, z, [a + .01, .55 - l, .3], r * 1.25)), .08);
		return d;
	}, [-.8, -.45, -.45], [.8, .72, .55], .026, {});
	// młot stoi obuchem na gładzi, trzonek w prawo w górę
	const h = new THREE.Group();
	h.position.set(-.2, .92, .06);
	h.rotation.set(.12, -.28, .12);
	const face = hammered(.012, 6, 9);
	const head = (x, y, z) => smin(box(x, y, z, .21, .2, .21, .06), box(x, abs(y) - .27, z, .25, .115, .25, .07), .03) + face(x, y, z);
	put(h, sculpt(head, [-.35, -.45, -.35], [.35, .45, .35], { n: 120, rust: -.1, seed: 5 }), metal('#545668'));
	const wood = metal('#5a2a22', '#a8604a', '#2a1314', '#6e2a22', .6);
	wood.metalness = 0;
	const grip = metal('#a80e14', '#e04038', '#5a080c', '#b81418', .45);
	grip.metalness = 0;
	const tilt = { rot: [0, 0, .34] };
	const pole = (x, y, z) => max(hypot(y, z * 1.05) - .085 - .018 * step(x, .5, 1.3), -x - .3, x - 1.32) + .008 * noise(x * 3, y * 30, z * 30);
	put(h, sculpt(pole, [-.35, -.2, -.2], [1.4, .2, .2], { n: 170, wear: .5 }), wood, tilt);
	const wrap = (x, y, z) => max(hypot(y, z) - .118 - .016 * abs(sin(x * 26 + atan2(z, y))), .5 - x, x - 1.2) * .8;
	put(h, sculpt(wrap, [.4, -.2, -.2], [1.3, .2, .2], { n: 150, rust: -.3 }), grip, tilt);
	g.add(h);
	return { group: g, tilt: [.3, -.36, 0], size: 1.42, center: [.06, .22, 0], bounces: [6, 2], env: IRON_LIGHT };
}

function pile() {
	const g = new THREE.Group();
	const rough = s => { const a = hammered(.014, 6, s); return (x, y, z) => a(x, y, z) + .08 * step(noise(x * 4.5 + s, y * 4.5, z * 4.5), .36, .6); };
	// zębatka wystaje zza sterty jak wschodzące słońce
	const gr = gear(.74, 8, .15, .22, 0, .26);
	put(g, sculpt(gr, [-1.05, -1.05, -.2], [1.05, 1.05, .2], { n: 230, detail: rough(4), rust: .1, seed: 4 }), metal('#5e6076'),
		{ at: [-.06, .16, -.3], rot: [-.1, .2, .12] });
	const bo = bolt(.17, 1.15, .31, .14);
	put(g, sculpt(bo, [-.42, -1.25, -.42], [.42, .4, .42], { n: 210, detail: rough(8), rust: -.12, seed: 8 }), metal('#62647a'),
		{ at: [-.72, .2, .34], rot: [.25, .4, .62] });
	const sp = spike(.15, 1.75, .25), sd = rough(12), at = { at: [-.28, -.76, .42], rot: [-.18, .2, 2.32] };
	put(g, sculpt(sp, [-.35, -1.85, -.35], [.35, .3, .35], { n: 230, detail: sd, rust: -.1, seed: 12 }), metal('#6a6b80'), at);
	bloody(g, (x, y, z) => sp(x, y, z) + sd(x, y, z), (x, y, z) => y + 1.02 + .08 * sin(atan2(z, x) * 2), [-.3, -1.9, -.3], [.3, -.7, .3], .022, at);
	const ln = link(.17, .17, .075), lm = metal('#585a6c');
	const lg = () => sculpt(ln, [-.5, -.32, -.12], [.5, .32, .12], { n: 130, detail: rough(15), rust: .12, seed: 15 });
	put(g, lg(), lm, { at: [.2, -.68, .62], rot: [-1.0, .1, .1] });
	put(g, lg(), lm, { at: [.62, -.62, .48], rot: [.25, .3, -.25] });
	put(g, lg(), lm, { at: [.98, -.76, .34], rot: [-1.1, .2, -.1] });
	return { group: g, tilt: [.2, -.12, 0], size: 1.5, center: [.1, -.02, 0], bounces: [6, 2], env: IRON_LIGHT };
}

function cross() {
	const g = new THREE.Group();
	const rough = s => { const a = hammered(.014, 6, s); return (x, y, z) => a(x, y, z) + .08 * step(noise(x * 4.5 + s, y * 4.5, z * 4.5), .36, .6); };
	const bo = bolt(.2, 1.75, .37, .16);
	put(g, sculpt(bo, [-.48, -1.85, -.48], [.48, .42, .48], { n: 250, detail: rough(3), rust: -.05, seed: 3 }), metal('#50526a'),
		{ at: [-.66, .66, -.2], rot: [.12, .3, .78] });
	const sp = spike(.2, 2.15, .3), sd = rough(6), at = { at: [.68, .72, .2], rot: [.1, .35, -.78] };
	put(g, sculpt(sp, [-.4, -2.25, -.4], [.4, .3, .4], { n: 260, detail: sd, rust: -.12, seed: 6 }), metal('#6a6b80'), at);
	bloody(g, (x, y, z) => sp(x, y, z) + sd(x, y, z), (x, y, z) => y + 1.18 + .16 * sin(atan2(z, x) * 5 + 1) * step(noise(x * 6, 3, z * 6), -.3, .3), [-.35, -2.3, -.35], [.35, -.8, .35], .026, at);
	// nakrętka na gwincie, przy końcu śruby
	const nut = (x, y, z) => max(prism(x, y + 1.42, z, 6, .36, .15, .05), .16 - hypot(x, z));
	put(g, sculpt(nut, [-.48, -1.64, -.48], [.48, -1.2, .48], { n: 130, detail: rough(9), rust: .05, seed: 9 }), metal('#50526a'),
		{ at: [-.66, .66, -.2], rot: [.12, .3, .78] });
	return { group: g, tilt: [.06, -.08, 0], size: 1.24, center: [0, -.02, 0], bounces: [6, 2], env: IRON_LIGHT };
}

Object.assign(STONES, { anvil, pile, cross });
