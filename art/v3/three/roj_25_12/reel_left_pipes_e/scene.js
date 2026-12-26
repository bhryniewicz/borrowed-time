// Zwykły automat, LEWA strona: kolumna destylacyjna w klatce + cienkie rury (współrzędne panelu 519×1080, y w dół).
// Przebiegi: id (część), nrm (normalna), z (wysokość nad murem). Tony, faktura, szkło i ruch – pack.py.
// Części: 1 rura, 2 złącza i obręcze, 3 śruby, 4 motylek (czerwony), 5 szkło, 6 pręty klatki, 7 korpusy, 8 płyty w murze, 9 tarcza manometru, 10 tło klatki
import * as THREE from 'three';
const W = 519, H = 1080, S = 4, UP = 0, SIDE = Math.PI / 2;
const V = (x, y, z = 0) => new THREE.Vector3(x - W / 2, H / 2 - y, z);
const mats = [];
const mat = (id) => {
  const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { id: { value: id * 20 / 255 }, mode: { value: 0 } },
    vertexShader: 'varying vec3 n; varying float h; void main(){ n = normalMatrix * normal; h = (modelMatrix * vec4(position, 1.)).z; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'uniform float id; uniform int mode; varying vec3 n; varying float h; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; gl_FragColor = mode == 0 ? vec4(id, 0., 0., 1.) : mode == 2 ? vec4((h + 40.) / 100., 0., 0., 1.) : vec4(k * .5 + .5, 1.); }' });
  mats.push(m); return m;
};
const add = (g, geo, id, x, y, z = 0, rz = 0) => { const m = new THREE.Mesh(geo, mat(id)); m.position.copy(V(x, y, z)); m.rotation.z = rz; g.add(m); return m; };
const turn = (g, x, y, a, prof, id, z = 0) => add(g, new THREE.LatheGeometry(prof.map(([t, r]) => new THREE.Vector2(r, t)), 64), id, x, y, z, a);
const pipe = (g, x0, y0, x1, y1, r, id = 1, z = 0) => add(g, new THREE.CylinderGeometry(r, r, Math.hypot(x1 - x0, y1 - y0), 40), id, (x0 + x1) / 2, (y0 + y1) / 2, z, y0 === y1 ? SIDE : UP);
const bolt = (g, x, y, z = 8, r = 2.4) => add(g, new THREE.SphereGeometry(r, 16, 12), 3, x, y, z);
const bend = (g, pts, r) => g.add(new THREE.Mesh(new THREE.TubeGeometry(new THREE.QuadraticBezierCurve3(...pts.map((p) => V(...p))), 48, r, 32), mat(1)));
const box = (g, x, y, w, h, d, id, z = 0) => add(g, new THREE.BoxGeometry(w, h, d), id, x, y, z);
// kielichowe złącze: wałek z fazą; hoop: płaska obręcz
const ring = (g, x, y, a, r, h = 5, id = 2) => turn(g, x, y, a, [[-h, r - 4], [-h, r - 1.5], [-h + 1.5, r], [h - 1.5, r], [h, r - 1.5], [h, r - 4]], id);
const clampV = (g, x, y, w = 32) => { box(g, x, y, w, 13, 4, 8, -8); ring(g, x, y, UP, 9, 5); bolt(g, x - w / 2 + 4, y, -4); bolt(g, x + w / 2 - 4, y, -4); };

const L = {}, C = 22, P = 20, R = 6;
{
  const g = L.main = new THREE.Group();
  // KOLUMNA: dzwon, klatka, szkło, kocioł
  turn(g, C, 0, UP, [[-298, 18], [-292, 18], [-287, 15], [-280, 12.5], [-274, 8], [-266, 7], [-265, 9], [-260, 9], [-259, 5]], 7);
  ring(g, C, 303, UP, 19.5, 5);
  box(g, C, 392, 32, 176, 2, 10, -18);
  pipe(g, C, 306, C, 480, 11.5, 5);
  for (const y of [362, 420]) { const m = add(g, new THREE.TorusGeometry(16.6, 2.7, 16, 64), 2, C, y, 0); m.rotation.x = Math.PI / 2 - .34; } // obręcze z góry: łuk przed szkłem
  for (const [y, k] of [[306, -1], [476, 1]]) turn(g, C, y, UP, [[-3 * k, 14], [0, 14.5], [3 * k, 12], [5 * k, 11]], 2);
  for (const d of [-16.3, 16.3]) pipe(g, C + d, 304, C + d, 480, 2.6, 6, 6);
  ring(g, C, 480, UP, 19.5, 5.5);
  turn(g, C, 0, UP, [[-548, 6], [-545, 10], [-536, 16], [-524, 19], [-506, 19], [-494, 17], [-486, 14]], 7);
  ring(g, C, 515, UP, 20, 3.5);
  for (const d of [-13, -4.5, 4.5, 13]) bolt(g, C + d, 515, Math.sqrt(400 - d * d), 1.8);
  // GÓRA: łabędzia szyja do belki nad bębnami
  pipe(g, C, 264, C, 184, R); bend(g, [[C, 185], [C, 168], [C + 17, 168]], R); pipe(g, C + 16, 168, 98, 168, R);
  bend(g, [[97, 168], [114, 168], [114, 185]], R); pipe(g, 114, 184, 114, 202, R);
  ring(g, C, 188, UP, 9.5, 4); ring(g, 44, 168, SIDE, 9.5, 4);
  box(g, 80, 168, 13, 30, 4, 8, -8); ring(g, 80, 168, SIDE, 9, 5); bolt(g, 80, 157, -4); bolt(g, 80, 179, -4);
  ring(g, 114, 199, UP, 12, 4.5);
  // zaworek pary na szyi
  pipe(g, 6, 240, C, 240, 3.2); ring(g, 9, 240, SIDE, 5.5, 3); ring(g, C, 240, UP, 9.5, 5);
  // DÓŁ: spust po murze do zbiornika
  pipe(g, P, 540, P, 902, R); clampV(g, C - 1, 556, 34);
  turn(g, P, 594, UP, [[-13, 6], [-13, 10], [-9, 10], [-7, 8.5], [7, 8.5], [9, 10], [13, 10], [13, 6]], 2);
  pipe(g, P, 588, P, 600, 4, 3, 12);
  clampV(g, P, 730); clampV(g, P, 850); ring(g, P, 690 - 5, UP, 9, 4);
  bend(g, [[P, 901], [P, 920], [P + 19, 920]], R); pipe(g, P + 18, 920, 62, 920, R); ring(g, P, 896, UP, 9.5, 4); ring(g, 51, 920, SIDE, 10, 4);
  // ZBIORNIK przy walutach
  const T = 78;
  turn(g, T, 0, UP, [[-958, 15], [-957, 19], [-952, 20.5], [-894, 20.5], [-888, 17], [-883, 10], [-881, 6.5], [-874, 6.5]], 7);
  ring(g, T, 899, UP, 22, 3.5); ring(g, T, 948, UP, 22, 3.5);
  for (const y of [899, 948]) for (const d of [-14, 14]) bolt(g, T + d, y, 18, 1.8);
  bend(g, [[T, 878], [T, 867], [T + 7, 867]], 4.8); bend(g, [[T + 6, 867], [93, 867], [93, 857]], 4.8);
  pipe(g, 93, 858, 93, 800, 4.8); ring(g, 93, 846, UP, 7, 3.5); ring(g, 93, 812, UP, 7, 3.5);
  bend(g, [[93, 801], [93, 789], [101, 789]], 5); ring(g, 100.4, 789, SIDE, 11.5, 5); // kolanko z kołnierzem na ramie walut
  // manometr
  { const m = turn(g, T, 924, UP, [[0, 12.5], [4, 12.5], [6, 11], [6, 9.5], [3, 9.5]], 2, 20); m.rotation.x = Math.PI / 2; const f = add(g, new THREE.CircleGeometry(9.7, 40), 9, T, 924, 23.5); }
}
for (let i = 0; i < 6; i++) { // motylek: dwa skrzydełka, 30° na klatkę, symetria 180° zamyka pętlę
  const g = L[`knob${i}`] = new THREE.Group(), a = -Math.PI / 6 - i * Math.PI / 6;
  const w = add(g, new THREE.CapsuleGeometry(2.4, 14, 8, 20), 4, P, 594, 20, a);
  for (const s of [-1, 1]) add(g, new THREE.CapsuleGeometry(4.3, 5, 8, 20), 4, P - s * 8.5 * Math.sin(a), 594 - s * 8.5 * Math.cos(a), 20, a);
}

const r = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true });
r.setSize(W * S, H * S, false); r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 300); cam.position.z = 150;
window.layers = Object.keys(L);
window.shoot = (k, p) => { const s = new THREE.Scene(); s.add(L[k]); for (const m of mats) m.uniforms.mode.value = p === 'id' ? 0 : p === 'z' ? 2 : 1; r.render(s, cam); return r.domElement.toDataURL('image/png'); };
window.ready = true;
