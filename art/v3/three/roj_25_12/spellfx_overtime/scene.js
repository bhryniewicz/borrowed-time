// Nadgodziny: cast (zegar we wnęce cofa wskazówki), stream (struga piasku wnęka -> licznik), hit (tarcza na posadzce).
// Jednostka = 1 logiczny piksel (w grze 2 px). Wyjście: R = jasność, G = rodzaj * 32 (pack.py zamienia na tokeny).
import * as THREE from 'three';
const SS = 6, STEEL = 0, BONE = 1, RED = 2, SAND = 3, FACE = 4, DARK = 5;
const TAPES = {
  cast: { w: 72, h: 88, ax: 36, ay: 46, pitch: 14, frames: 12, layers: ['all'] },
  stream: { w: 116, h: 160, ax: 46, ay: 146, pitch: 0, frames: 12, layers: ['all'] },
  hit: { w: 240, h: 168, ax: 120, ay: 104, pitch: 31, frames: 14, layers: ['ring', 'disc', 'wedge', 'hands', 'grain'] },
};
let s = 20251226;
const rnd = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd(), D = Math.PI / 180, clamp = (x) => Math.min(1, Math.max(0, x));

const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace;
const mats = {};
const mat = (kind) => mats[kind] ??= new THREE.ShaderMaterial({
  side: THREE.DoubleSide,
  vertexShader: `varying vec3 p; void main(){ vec4 w = modelMatrix*vec4(position,1.); p = w.xyz; gl_Position = projectionMatrix*viewMatrix*w; }`,
  fragmentShader: `varying vec3 p; void main(){ vec3 f = normalize(cross(dFdx(p), dFdy(p)));
    float l = clamp(dot(f, normalize(vec3(-.55,.62,.5)))*.6+.4, 0., 1.);
    gl_FragColor = vec4(l, ${kind}.0*32./255., 0., 1.); }` });
const mesh = (g, kind, parent, x = 0, y = 0, z = 0) => { const m = new THREE.Mesh(g, mat(kind)); m.position.set(x, y, z); parent.add(m); return m; };
const box = (a, b, c) => new THREE.BoxGeometry(a, b, c);

// tarcza w płaszczyźnie XY, przód = +Z, promień r; zwraca grupy: korpus i wskazówki
function dial(r, big) {
  const body = new THREE.Group(), hands = new THREE.Group(), k = r / 78;
  const cyl = (a, b, h, n, kind, z) => { const m = mesh(new THREE.CylinderGeometry(a, b, h, n), kind, body, 0, 0, z); m.rotation.x = Math.PI / 2; return m; };
  cyl(r * .93, r, big ? 9 : 5, 48, STEEL, big ? -4.5 : -2.5);
  cyl(r * .84, r * .84, .6, 48, FACE, .3);
  mesh(new THREE.TorusGeometry(r * .88, big ? 4.4 : 1.6, 8, 48), STEEL, body);
  if (big) {
    for (let i = 0; i < 24; i++) { const g = new THREE.Group(); g.rotation.z = i * 15 * D; body.add(g); mesh(box(9, 8, 8), STEEL, g, 0, r + 1, -4); }
    mesh(new THREE.TorusGeometry(r * .5, 1.3, 6, 48), STEEL, body, 0, 0, 1);
    for (let i = 0; i < 60; i++) if (i % 5) { const g = new THREE.Group(); g.rotation.z = i * 6 * D; body.add(g); mesh(box(1.3, 4, 1), STEEL, g, 0, r * .77, 1); }
  }
  for (let i = 0; i < 12; i++) {
    const g = new THREE.Group(); g.rotation.z = -i * 30 * D; body.add(g);
    if (big) { if (i % 3) mesh(box(4, 13, 1.6), BONE, g, 0, r * .69, 1.4); else for (const x of [-4.4, 4.4]) mesh(box(4.4, 17, 1.6), BONE, g, x, r * .68, 1.4); }
    else if (i % 3 === 0) mesh(box(1.7, 3, .8), DARK, g, 0, r * .66, 1);
  }
  const hand = (len, w, kind, z) => { const g = new THREE.Group(); hands.add(g); const sh = new THREE.Shape(); const t = big ? w * .95 : w * .5;
    sh.moveTo(-w / 2, -len * .16); sh.lineTo(w / 2, -len * .16); sh.lineTo(t, len * .72); sh.lineTo(0, len); sh.lineTo(-t, len * .72);
    mesh(new THREE.ExtrudeGeometry(sh, { depth: big ? 3 : 1, bevelEnabled: false }), kind, g, 0, 0, z); return g; };
  const hour = hand(r * (big ? .44 : .46), big ? 6 : 2, big ? BONE : DARK, big ? 3 : 1.4), min = hand(r * (big ? .76 : .74), big ? 5.5 : 2, RED, big ? 7 : 2.4);
  const hub = mesh(new THREE.CylinderGeometry(big ? 7 : 1.6, big ? 8 : 1.6, big ? 12 : 4, 16), STEEL, hands, 0, 0, big ? 6 : 2); hub.rotation.x = Math.PI / 2;
  return { body, hands, hour, min };
}
const grainGeo = [box(1, 1, 1), new THREE.OctahedronGeometry(.75, 0), box(.8, 1.3, .8)];
const grains = (n, parent, f) => Array.from({ length: n }, (_, i) => { const m = mesh(grainGeo[i % 3], SAND, parent); return { m, ...f(i) }; });
const spin = (g, t) => g.m.rotation.set(g.a + t * 9, g.b + t * 7, 0);

// --- cast
const cast = new THREE.Scene(), cd = dial(15, false), cg = new THREE.Group(); cg.add(cd.body, cd.hands); cast.add(cg);
const CAST_MIN = [70, 88, 40, -40, -135, -235, -330, -410, -470, -510, -532, -540];
const swirl = grains(150, cast, () => ({ a: rr(0, 6), b: rr(0, 6), ph: rr(0, 6.28), y0: rr(-20, 14), r: rr(20, 30), size: rr(1.3, 2.7), sp: rr(5.5, 8), born: rr(-1.5, 6), life: rr(4.5, 7), up: rr(1.4, 3.4) }));
function poseCast(i) {
  const pop = [.55, .9, 1.12, 1.04, 1, 1, 1, 1, 1, 1, .8, .42][i]; cg.scale.setScalar(pop);
  cd.min.rotation.z = -CAST_MIN[i] * D; cd.hour.rotation.z = -(120 + CAST_MIN[i] / 6) * D;
  for (const g of swirl) { const u = i - g.born, k = u / g.life; g.m.visible = u >= 0 && k < 1; if (!g.m.visible) continue;
    const th = g.ph - u * g.sp * .085, r = g.r * (1 - .35 * k); // przeciwnie do wskazówek
    g.m.position.set(Math.cos(th) * r, g.y0 + u * g.up, Math.sin(th) * r * .9);
    g.m.scale.setScalar(g.size * (k > .65 ? .75 : 1)); spin(g, i * .2); }
}
// --- stream: ścieżka od wnęki prawym skrajem panelu (obok zasobów, pod bębnami) do prawej ściany licznika (-6, 124)
const stream = new THREE.Scene();
const path = new THREE.CatmullRomCurve3([[0, 0], [34, 22], [49, 46], [50, 84], [42, 112], [22, 127], [4, 127], [-6, 124]].map(([x, y]) => new THREE.Vector3(x, y, 0)));
const ARR = 6;
const flow = grains(760, stream, () => ({ a: rr(0, 6), b: rr(0, 6), born: 6.2 * rnd() - .6, sp: rr(.94, 1.08), off: (rnd() + rnd() + rnd() - 1.5) * 6.5, ph: rr(0, 6), size: rr(1.2, 2.9), vx: rr(-7.5, 7.5), vy: rr(1.5, 6.5) }));
function poseStream(i) {
  for (const g of flow) { const u = i + .55 - g.born, k = u / ARR * g.sp; g.m.visible = u > 0 && k < 1.55; if (!g.m.visible) continue;
    if (k < 1) { const p = path.getPointAt(k), t = path.getTangentAt(k), w = g.off * (.5 + .4 * Math.sin(Math.PI * k)) + 1.6 * Math.sin(k * 11 + g.ph * .25);
      g.m.position.set(p.x - t.y * w, p.y + t.x * w, g.off); g.m.scale.setScalar(g.size); }
    else { const v = (k - 1) * ARR; g.m.visible = v < 2.6 && g.ph < 2.6; // rozprysk na liczniku
      g.m.position.set(-5 + Math.abs(g.vx) * 1.3 * v, 124 + (g.vy + 1.5) * v - 2.3 * v * v, 2); g.m.scale.setScalar(g.size * .8); }
    spin(g, i * .2); }
}
// --- hit
const hit = new THREE.Scene(), hd = dial(78, true), flat = (o) => { o.rotation.x = -Math.PI / 2; hit.add(o); return o; };
const L = { ring: flat(new THREE.Group()), disc: flat(hd.body), wedge: flat(new THREE.Group()), hands: flat(hd.hands), grain: new THREE.Group() }; hit.add(L.grain);
const HIT = 4, HIT_MIN = [62, 62, 62, 74, 8, -9, 4, 0, 0, 0, 0, 0, 0, 0], HIT_Y = [34, 13, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
const rings = [0, 1].map(() => mesh(new THREE.BufferGeometry(), STEEL, L.ring)); rings[1].material = mat(BONE);
const wedge = mesh(new THREE.BufferGeometry(), RED, L.wedge, 0, 0, 2);
const kick = grains(260, L.grain, (i) => ({ a: rr(0, 6), b: rr(0, 6), th: i * 2.39996 + rr(-.2, .2), land: i % 4 === 0, r0: rr(84, 104), vr: rr(1.5, 7), vy: rr(5, 13), born: rr(0, 2.6), size: rr(1.4, 3) }));
function poseHit(i) {
  hd.body.position.y = hd.hands.position.y = HIT_Y[i];
  hd.min.rotation.z = -HIT_MIN[i] * D; hd.hour.rotation.z = -(236 + HIT_MIN[i] / 6) * D;
  const u = i - HIT, rad = [0, 1.8].map((d) => { const v = (u - d + .6) / 7; return v <= 0 || v > 1.15 ? 0 : 82 + 37 * (1 - (1 - clamp(v)) ** 2.2); });
  rings.forEach((m, j) => { m.visible = rad[j] > 0; if (!m.visible) return; m.geometry.dispose(); const w = (j ? 3 : 8) * (1 - .4 * clamp(u / 8));
    m.geometry = new THREE.RingGeometry(rad[j] - w, rad[j], 96); });
  wedge.visible = u >= 0 && u < 6; if (wedge.visible) { wedge.geometry.dispose(); const a0 = Math.max(0, HIT_MIN[i]), a1 = 62 - u * 5; wedge.geometry = new THREE.RingGeometry(40.5, 62, 32, 1, (90 - a1) * D, (a1 - a0) * D); }
  for (const g of kick) { const v = g.land ? i - 2 + .5 : u - g.born + .5, r = g.land ? 80 + g.vr * 1.5 * v : g.r0 + g.vr * v, vy = g.land ? g.vy * .55 : g.vy, y = vy * v - 1.7 * v * v;
    g.m.visible = v > 0 && y > -1 && Math.abs(Math.cos(g.th) * r) < 116; if (!g.m.visible) continue;
    g.m.position.set(Math.cos(g.th) * r, Math.max(0, y), Math.sin(g.th) * r); g.m.scale.setScalar(g.size); spin(g, i * .2); }
}
const SC = { cast: [cast, poseCast], stream: [stream, poseStream], hit: [hit, poseHit] };
window.api = { tapes: TAPES, render(k, i, layer) {
  const T = TAPES[k], [sc, pose] = SC[k]; R.setSize(T.w * SS, T.h * SS, false);
  const cam = new THREE.OrthographicCamera(-T.ax, T.w - T.ax, T.ay, T.ay - T.h, -500, 500); cam.rotation.x = -T.pitch * D;
  pose(i); if (layer !== 'all') for (const n in L) L[n].visible = n === layer;
  R.render(sc, cam); return R.domElement.toDataURL('image/png'); } };
window.ready = true;
