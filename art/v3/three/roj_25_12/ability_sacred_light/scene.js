// Umiejętność OŚLEPIENIE (sacred_light): trzy taśmy. 1 jednostka = 1 komórka (2×2 px pliku), y w górę.
// Piksel: R = jasność, G = rodzaj/8 (1 stal, 2 ciemna szczelina, 3 mrok, 4 światło, 5 oko, 6 czerwień, 7 snop na posadzce), B = krycie światła.
import * as THREE from 'three';
const S = 6, V = (x, y, z = 0) => new THREE.Vector3(x, y, z);
const TAPES = [['cast', 10, 96, 80], ['rays', 8, 240, 128], ['hit', 9, 32, 48]];
const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
r.outputColorSpace = THREE.LinearSRGBColorSpace; r.setClearColor(0, 0);
const L = V(-.55, .66, .52).normalize();
// k: rodzaj, lum: stała jasność albo null = światło z normalnej; b: krycie; rad: gaśnięcie od–do (promień lokalny)
function mat(k, lum = null, b = 1, rad = null) {
  return new THREE.ShaderMaterial({ side: THREE.DoubleSide,
    uniforms: { L: { value: L }, k: { value: k / 8 }, lum: { value: lum ?? -1 }, b: { value: b }, rad: { value: new THREE.Vector2(...(rad || [1e5, 2e5])) } },
    vertexShader: 'varying vec3 n, p; void main(){ n = normalMatrix * normal; p = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: `uniform vec3 L; uniform float k, lum, b; uniform vec2 rad; varying vec3 n, p;
      void main(){ vec3 q = normalize(n); if (q.z < 0.) q = -q; float d = lum < 0. ? .22 + .78 * max(dot(q, L), 0.) : lum;
        gl_FragColor = vec4(d, k, b * (1. - smoothstep(rad.x, rad.y, length(p.xy))), 1.); }` });
}
function add(g, m, to, x = 0, y = 0, z = 0) { const o = new THREE.Mesh(g, m); o.position.set(x, y, z); to.add(o); return o; }
const poly = (pts) => { const s = new THREE.Shape(); pts.forEach(([x, y], i) => i ? s.lineTo(x, y) : s.moveTo(x, y)); return new THREE.ShapeGeometry(s, 24); };
const pol = (a, q) => [Math.cos(a) * q, Math.sin(a) * q];
// promień: ostry klin od r0 do r1 (ostrze na zewnątrz; dla r0 > 0 także ku środkowi)
function ray(to, a, r0, r1, w, m, z = 0) {
  const u = pol(a, 1), v = [-u[1], u[0]], at = (d, k) => [u[0] * d + v[0] * k, u[1] * d + v[1] * k], mid = r0 + (r1 - r0) * (r0 > 0 ? .3 : .02);
  add(poly([at(r0, 0), at(mid, w), at(r1, 0), at(mid, -w)]), m, to, 0, 0, z);
}
const rnd = (i) => { const s = Math.sin(i * 127.1 + 3.7) * 43758.5; return s - Math.floor(s); };

// --- cast: przysłona na talerzu (środek -12, -3), wylot lampy w (0, 0) ---------------------------------------
const DIR = V(.70, .36, .74).normalize(), RI = 13;
function iris(sc, ap, turn, size) {                                    // ap: 0 zamknięta … 1 otwarta
  const g = new THREE.Group(); g.quaternion.setFromUnitVectors(V(0, 0, 1), DIR); g.position.set(-12, -3, 0); g.scale.setScalar(size); sc.add(g);
  const N = 8, a = ap * RI * .92 + .01;
  for (let i = 0; i < N && ap < .97; i++) {
    const t = i / N * Math.PI * 2 + turn, t2 = t + Math.PI * 2 / N, sk = .75;
    const pts = [pol(t, a), pol(t2, a)];
    for (let j = 0; j <= 6; j++) pts.push(pol(t2 + sk - j / 6 * (t2 - t), RI));
    const b = add(poly(pts), mat(1, .30 + .30 * (.5 + .5 * Math.cos(t + sk - 2.1)) + (i % 2) * .09), g, 0, 0, -i * .01);
    const e = pol(t, a), o = pol(t + sk, RI), dx = o[0] - e[0], dy = o[1] - e[1], l = Math.hypot(dx, dy);          // szczelina między listkami
    const s = add(new THREE.PlaneGeometry(l, .75), mat(2, .1), g, (e[0] + o[0]) / 2, (e[1] + o[1]) / 2, .4); s.rotation.z = Math.atan2(dy, dx); void b;
  }
  add(new THREE.TorusGeometry(RI + .8, 1.25, 12, 60), mat(1), g, 0, 0, .6);
  for (let i = 0; i < 8; i++) { const [x, y] = pol(i / 8 * Math.PI * 2 + turn * .5, RI + 2.2); add(new THREE.BoxGeometry(1.8, 1.8, 2.4), mat(1), g, x, y, .6).rotation.z = i / 8 * Math.PI * 2 + turn * .5; }
  return g;
}
const dark = (sc, q) => { const m = add(new THREE.CircleGeometry(q, 60), mat(3, .1, 1, [q * .55, q]), sc, -4, -2, -60); m.scale.y = .88; };
function burst(sc, q, core, long, w, r0 = 0) {
  if (core) { add(new THREE.CircleGeometry(core * 1.45, 40), mat(4, .5), sc, 0, 0, 20); add(new THREE.CircleGeometry(core, 40), mat(4, 1), sc, 0, 0, 24); }
  for (let i = 0; i < 16; i++) {
    const main = i % 4 === 0, mid = i % 2 === 0, len = main ? (i % 8 === 0 ? long : long * .72) : mid ? long * .55 : long * (.3 + .12 * rnd(i));
    ray(sc, i / 16 * Math.PI * 2 + (main ? 0 : .06 * (rnd(i + 9) - .5)), r0 * (main ? 1 : .8), Math.min(r0 + (len - r0 * .6), i % 8 === 4 ? long * .84 : long), w * (main ? 1 : mid ? .7 : .45), mat(4, main ? 1 : mid ? .75 : .5), 22);
  }
  void q;
}
// fala: pięć nierównych łuków zamiast pełnego koła (pełne koło z krzyżem czytało się jak celownik)
const ring = (sc, q, t, l) => { for (let i = 0; i < 5; i++) { const a = i / 5 * Math.PI * 2 + .22 + .3 * rnd(i + 3); const o = add(new THREE.TorusGeometry(q * (1 + .06 * (i % 2)), t, 8, 40, .5 + .35 * rnd(i + 11)), mat(4, l), sc, 0, 0, 18); o.rotation.z = a; } };
function suck(sc, k, n = 9) {                                           // resztki światła wciągane w soczewkę
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2 + rnd(i) * .5, q = 16 + (1 - k) * 14 + rnd(i + 20) * 5; const g = new THREE.Group(); g.position.set(-10, -2, 0); g.scale.y = .8; sc.add(g); ray(g, a, q, q + 6 - k * 2, .8, mat(4, .55), 15); }
}
function shards(sc, q, n, l, s = 1.1) { for (let i = 0; i < n; i++) { const [x, y] = pol(i / n * Math.PI * 2 + .3 + rnd(i) * .4, q * (.8 + .35 * rnd(i + 5))); const o = add(new THREE.PlaneGeometry(s, s), mat(4, l), sc, x * 1.15, y * .85, 20); o.rotation.z = Math.PI / 4; } }
const CAST = [
  (s) => { iris(s, .95, 0, 1.12); suck(s, 0); },
  (s) => { iris(s, .66, .25, 1); dark(s, 24); suck(s, .45); },
  (s) => { iris(s, .32, .55, 1); dark(s, 32); suck(s, .95); },
  (s) => { iris(s, 0, .85, 1); dark(s, 37); },
  (s) => { iris(s, .05, .85, 1); dark(s, 38); const g = new THREE.Group(); g.position.set(-12, -3, 0); s.add(g); ray(g, .0, 0, 11, .9, mat(4, 1), 30); ray(g, Math.PI, 0, 11, .9, mat(4, 1), 30); ray(g, Math.PI / 2, 0, 7, .8, mat(4, .8), 30); ray(g, -Math.PI / 2, 0, 7, .8, mat(4, .8), 30); },
  (s) => { iris(s, .6, .6, 1); burst(s, 0, 11, 46, 3.6); },
  (s) => { iris(s, .85, .35, 1); burst(s, 0, 7, 40, 2.4); ring(s, 30, 1.2, .8); },
  (s) => { iris(s, .98, .2, 1.05); burst(s, 0, 3, 44, 1.5, 17); ring(s, 34, .8, .55); },
  (s) => { burst(s, 0, 0, 43, 1, 30); shards(s, 24, 9, .75, 1.6); },
  (s) => { shards(s, 31, 7, .5, 1.2); },
];
// --- rays: snopy światła po posadzce sali (płasko, kamera z góry) ---------------------------------------------
function fan(sc, r0, r1, wide, lum, b) {
  const g = new THREE.Group(); g.scale.y = .54; sc.add(g);
  for (let i = 0; i < 17; i++) {                                        // długi, zaostrzony z obu stron klin
    const a = i / 17 * Math.PI * 2 + (rnd(i) - .5) * .2 + .1, w = wide * (.06 + .075 * rnd(i + 40)), q1 = r1 * (.74 + .26 * rnd(i + 70)), qm = r0 + (q1 - r0) * .62;
    add(poly([pol(a, r0 * (.85 + .3 * rnd(i + 90))), pol(a - w, qm), pol(a - w * .75, q1), pol(a + w * .75, q1), pol(a + w, qm)]), mat(7, lum, b, [r0 + (q1 - r0) * .3, q1 * 1.04]), g, 0, 0, i * .1);
  }
}
const pool = (sc, q, b) => { const g = add(new THREE.CircleGeometry(q, 60), mat(7, 1, b, [q * .3, q]), sc, 0, 0, 5); g.scale.y = .54; };
const halo = (sc, q, w, l, b) => { const g = add(new THREE.RingGeometry(q - w, q, 90), mat(7, l, b), sc, 0, 0, 8); g.scale.y = .54; };
const RAYS = [
  (s) => { fan(s, 4, 46, .5, 1, .8); pool(s, 26, .9); },
  (s) => { fan(s, 5, 119, 1, 1, 1); pool(s, 52, 1); },
  (s) => { fan(s, 14, 119, 1, 1, .85); pool(s, 44, .7); halo(s, 66, 5, 1, .8); },
  (s) => { fan(s, 34, 119, .8, 1, .72); halo(s, 90, 4, 1, .62); },
  (s) => { fan(s, 54, 119, .62, 1, .62); halo(s, 107, 3, 1, .45); },
  (s) => { fan(s, 72, 119, .46, 1, .55); },
  (s) => { fan(s, 88, 119, .32, 1, .5); },
  (s) => { fan(s, 98, 118, .2, 1, .45); },
];
// --- hit: rozbłysk w oczach → oko zamyka się i zostaje przekreślone ------------------------------------------
function eye(sc, open, slash = 0, off = 0) {                            // open: 1 otwarte … 0 kreska powieki
  const up = (k) => { const c = []; for (let i = 0; i <= 14; i++) { const x = -11 + 22 * i / 14; c.push([x, k * (1 - (x / 11) ** 2) + off]); } return c; };
  const line = (c, w, l, z) => { for (let i = 0; i < c.length - 1; i++) { const [a, b] = [c[i], c[i + 1]], d = Math.hypot(b[0] - a[0], b[1] - a[1]); add(new THREE.PlaneGeometry(d + w * .6, w), mat(5, l), sc, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z).rotation.z = Math.atan2(b[1] - a[1], b[0] - a[0]); } };
  if (open > .1) {
    add(poly([...up(6.5 * open), ...up(-5.5).reverse()]), mat(5, .18), sc, 0, 0, 1);
    add(new THREE.CircleGeometry(3.6, 24), mat(5, .75), sc, 0, off + (open > .8 ? .2 : -1), 2); add(new THREE.CircleGeometry(1.5, 16), mat(5, .05), sc, 0, off + (open > .8 ? .2 : -1), 3);
    if (open < .8) add(poly([...up(7), ...up(6.5 * open - 1).reverse()]), mat(2, .05), sc, 0, 0, 4);
    line(up(6.5 * open), 1.7, 1, 6); line(up(-5.5), 1.5, .8, 5);
  } else { line(up(-5), 1.9, 1, 6); for (const x of [-7.5, -2.7, 2.7, 7.5]) { const y = -5 * (1 - (x / 11) ** 2) + off - 2.2; add(new THREE.PlaneGeometry(1.4, 3.4), mat(5, .8), sc, x * 1.08, y, 5).rotation.z = x * .06; } }
  if (slash) { const q = add(new THREE.PlaneGeometry(27 * slash, 2.1), mat(6, 1), sc, -13.5 * (1 - slash) * .74, off - 2 - 13.5 * (1 - slash) * .67, 10); q.rotation.z = .74; }
}
const grp = (sc, y) => { const g = new THREE.Group(); g.position.y = y; sc.add(g); return g; }, FACE = -10;   // błysk na pysku, znak nad głową
const HIT = [
  (s) => { burst(grp(s, FACE), 0, 2.6, 10, 1); },
  (s) => { burst(grp(s, FACE), 0, 6.5, 14.8, 2.4); },
  (s) => { const g = grp(s, FACE); burst(g, 0, 3, 14.5, 1.6, 6); shards(g, 11, 6, .6, 1.5); },
  (s) => { eye(grp(s, 4), 1, 0); shards(grp(s, FACE), 13, 5, .8, 1.5); },
  (s) => { eye(grp(s, 10), .35, 0); },
  (s) => { eye(grp(s, 12), 0, .6, 1); },
  (s) => { eye(grp(s, 12), 0, 1, 1); },
  (s) => { eye(grp(s, 12), 0, 1, 1); },
  (s) => { shards(grp(s, 11), 10, 7, .6, 1.5); },
];
const DRAW = { cast: CAST, rays: RAYS, hit: HIT }, jobs = TAPES.flatMap(([n, k, w, h]) => Array.from({ length: k }, (_, i) => [n, i, w, h]));
window.api = { frames: jobs.length, render(i) {
  const [n, f, w, h] = jobs[i], sc = new THREE.Scene(), cam = new THREE.OrthographicCamera(-w / 2, w / 2, h / 2, -h / 2, 1, 400);
  cam.position.z = 200; DRAW[n][f](sc); r.setSize(w * S, h * S); r.render(sc, cam); return r.domElement.toDataURL();
} };
window.ready = 1;
