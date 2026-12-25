// Uszkodzenia pułapek rodziny Pieczęci: przestawianie gotowych brył ze scen i dokładanie gruzu. Pęknięcia, dym, iskry, żar – pack.py.
import * as THREE from 'three';
const T = new URLSearchParams(location.search).get('t'), V = (x, y, z) => new THREE.Vector3(x, y, z);
let g, all, np;
const cen = (m) => new THREE.Box3().setFromObject(m).getCenter(V(0, 0, 0));
const name = (m) => m.userData.mat ? Object.keys(window.__M).find((k) => window.__M[k] === m.userData.mat) : m.pid ? window.__parts[m.pid] : m.material.uniforms.id.value;
// wybór brył: f(środek, materiał, mesh)
const sel = (f) => all.filter((o) => o.m.visible && f(o.c, o.n, o.m)).map((o) => o.m);
const hide = (f) => sel(f).forEach((m) => { m.visible = false; });
// obrót grupy brył wokół punktu + przesunięcie
function turn(ms, [x, y, z], [rx, ry, rz], [dx, dy, dz] = [0, 0, 0]) {
  const p = new THREE.Group(); p.position.set(x, y, z); g.add(p); g.updateMatrixWorld(true); ms.forEach((m) => p.attach(m));
  p.rotation.set(rx, ry, rz); p.position.set(x + dx, y + dy, z + dz); g.updateMatrixWorld(true); return p;
}
function put(geo, mat, [x, y, z], [rx, ry, rz] = [0, 0, 0]) {
  const q = geo.index ? geo.toNonIndexed() : geo; q.computeVertexNormals(); let m;
  if (window.__add) m = window.__add(g, q, mat, x, y, z);
  else { m = new THREE.Mesh(q); if (window.__M) m.userData = { mat: window.__M[mat], part: ++np }; else m.material = window.__mat(mat); g.add(m); m.position.set(x, y, z); }
  m.rotation.set(rx, ry, rz); return m;
}
const box = (w, h, d) => new THREE.BoxGeometry(w, h, d), cyl = (r, h, n = 20, r2 = r) => new THREE.CylinderGeometry(r2, r, h, n);
const rnd = (i, k) => { const s = Math.sin(i * 12.9898 + k * 78.233) * 43758.5453; return s - Math.floor(s); };
function rubble(list, mat) { list.forEach(([x, y, z, s], i) => put(box(s * 2, s * 1.3, s * 1.5), mat, [x, y + s * .6, z], [rnd(i, 1) * .5, rnd(i, 2) * 3, rnd(i, 3) * .7 - .35])); }
const near = (c, x, y, r, z) => Math.hypot(c.x - x, c.y - y) < r && (z === undefined || Math.abs(c.z - z) < r);

const MOD = {
  seal_generator: {
    damaged() {
      const ram = g.children.find((o) => o.isGroup); ram.position.set(-2.5, -4.5, 0); ram.rotation.z = -.1;
      turn(sel((c, n) => c.y > 88 && Math.abs(c.x) < 22 && n !== 'cloth'), [16, 88, 0], [0, 0, .09]);           // pokrywa siłownika
      turn(sel((c, n) => near(c, 46.5, 55, 7) && ['brass', 'dial', 'hand'].includes(n)), [46.5, 60, 13], [0, 0, -.45], [1, -2, 1]);
      sel((c, n) => n === 'hand').forEach((m) => { m.rotation.z -= 1.9; });
      turn(sel((c, n) => n === 'brass' && c.x < -40), [-46, 36, 6], [.25, 0, .4]);
      turn(sel((c, n) => c.y > 80 && c.x < -36 && n !== 'cloth'), [-26, 84, 4], [0, 0, .1]); sel((c, n) => n === 'cloth').forEach((m) => { m.position.y -= 3; });
      rubble([[-24, 9, 24, 2.2], [-17, 9, 23, 1.5], [22, 9, 24, 1.8], [49, 9, 22, 1.4]], 'stone');
    },
    broken() {
      const ram = g.children.find((o) => o.isGroup), rm = []; ram.traverse((m) => m.isMesh && rm.push(m));
      const col = sel((c, n) => near(c, -29, 47, 24) && c.x < -22 && c.y > 26 && c.y < 71 && n === 'iron' && Math.abs(Math.abs(c.z) - 14.5) < 2);
      col.forEach((m) => { m.visible = false; });
      for (const [z, h] of [[14, 13], [-15, 27]]) { put(cyl(3.9, h), 'iron', [-29, 26 + h / 2, z]); put(cyl(3.6, 4, 5, .8), 'iron', [-29.6, 27 + h, z], [0, .4, .3]); }
      // głowica siada na lewą stronę
      const head = sel((c, n, m) => !rm.includes(m) && c.y > 70 && c.x < 36.2 && !(n === 'iron' && c.x > 34 && c.z < 10) && n !== 'cloth' && !(c.x < -36.3));
      turn(head.filter((m) => cen(m).x > -22 || cen(m).y < 90), [29, 72, 0], [0, 0, .19], [1, -1, 0]);
      hide((c, n) => (c.x < -36.6 && c.y > 50 && n === 'iron') || (n === 'iron' && c.x < -26 && c.y > 86 && c.z > 2 && c.z < 6));                                                      // wysięgnik urwany
      turn(sel((c, n) => n === 'cloth'), [-50, 93, 5], [0, 0, 0], [1, -66, 26]).scale.set(1.2, .52, .4);
      put(box(20, 4, 4.4), 'iron', [-47, 28, 27], [0, .1, .5]);
      turn(rm, [0, 38, 0], [0, 0, -.13], [-1, -11.6, 0]);
      hide((c, n) => near(c, 46.5, 55, 7) && ['brass', 'dial', 'hand'].includes(n));
      put(cyl(6, 3, 24), 'brass', [27, 13.5, 24], [1.1, 0, .3]); put(cyl(4.4, .6, 24), 'dial', [27.2, 14.8, 25.2], [1.1, 0, .3]);
      hide((c, n) => n === 'brass' && c.x < -40);
      put(new THREE.TorusGeometry(4, 1, 8, 20), 'brass', [-20, 10.4, 25], [1.35, 0, .2]);
      put(cyl(3.9, 17), 'iron', [-14, 13, 23], [0, .35, 1.5]); 
      rubble([[-31, 9, 23, 3], [-39, 9, 21, 2.2], [3, 9, 24, 2.2], [9, 9, 23, 1.6], [16, 9, 24, 2.8], [38, 9, 23, 2], [-24, 19.5, 18, 2], [20, 19.5, 18, 1.8]], 'stone');
    },
  },
  cleansing_furnace: {
    damaged() {
      turn(sel((c, n) => c.y > 80 && Math.abs(c.x - 16) < 14 && n !== 8), [16, 72, 0], [0, 0, -.1], [0, -1, 0]);
      turn(sel((c, n) => c.y > 95 && Math.abs(c.x - 21) < 14 && [4, 16, 20].includes(n)), [20, 97, 0], [0, 0, -.14], [1, -1, 0]);
      const b = sel((c, n) => c.x < -38 && c.y < 72 && c.y > 40 && [4, 9, 10, 17].includes(n));
      const cut = b.filter((m) => name(m) === 9 && cen(m).x > -48.5 && cen(m).y < 71); cut.forEach((m) => { m.visible = false; });
      turn(b.filter((m) => !cut.includes(m)), [-49.5, 72, 12], [0, 0, -.26], [3.5, 0, 0]);
      for (let i = 0; i < 3; i++) put(new THREE.TorusGeometry(1.1, .5, 5, 9), 9, [-47 + i * .5, 69 - i * 2.4, 14], [0, i % 2, 0]);
      turn(sel((c, n) => n === 13 && c.y > 52 && c.x > 38), [44, 50, 0], [0, 0, -.5]);
      turn(sel((c, n) => n === 6 && near(c, 16, 40, 3)), [16, 40, 27], [0, 0, .14], [.4, -2, 1]);
      turn(sel((c, n) => [11, 19].includes(n) || (n === 4 && near(c, -9, 79.5, 2))), [-2, 79.5, 17], [0, 0, .22]);
      rubble([[4, 13, 36, 1.8], [-14, 13, 32, 1.6], [30, 13, 36, 1.5]], 1);
    },
    broken() {
      hide((c, n) => c.y > 80 && Math.abs(c.x - 16) < 14 && n !== 8); hide((c, n) => n === 5);
      put(new THREE.CylinderGeometry(9.3, 11.5, 9, 10, 1, true), 5, [16, 75.5, 0]);
      [[-.4, 5], [.7, 8], [1.9, 3], [3, 6], [4.1, 9], [5.2, 4]].forEach(([a, h]) => put(box(5, h, 3), 5, [16 + Math.sin(a) * 8.4, 79 + h / 2, Math.cos(a) * 8.4], [0, a, 0]));
      put(cyl(7.4, 1, 10), 20, [16, 79.4, 0]);
      // odłamany czubek komina na podeście
      put(cyl(9, 15, 10, 8.4), 5, [36, 21.5, 34], [.25, .3, 1.35]); put(cyl(11.2, 5.5, 10), 4, [27, 19.5, 36], [.25, .3, 1.35]); put(cyl(7.6, 5.7, 10), 20, [26.8, 19.5, 36.1], [.25, .3, 1.35]);
      // żuraw: ramię pęka przy słupie, kocioł na ziemi
      hide((c, n) => c.x < -37 && c.y > 40 && c.z > 5); hide((c, n) => n === 8 && near(c, -21.5, 85.5, 4)); hide((c, n) => n === 8 && near(c, -29, 78, 4));
      const bar = (a, b, w) => { const A = V(...a), B = V(...b), m = put(box(w, A.distanceTo(B), w), 8, A.clone().lerp(B, .5).toArray()); m.quaternion.setFromUnitVectors(V(0, 1, 0), B.sub(A).normalize()); };
      bar([-22, 86, 12], [6, 74, 12], 5); bar([-25, 85, 14], [-41, 55, 17], 4.6); put(box(7, 8, 8), 4, [-42.5, 52, 17], [0, 0, -.5]);
      hide((c, n) => n === 9 && c.x < -30 && c.x > -35);
      hide((c, n) => near(c, -32, 54.5, 3.5));
      const pot = put(new THREE.LatheGeometry([[-13, 0], [-12.4, 4], [-9.5, 7.4], [-5, 9], [0, 10], [1.5, 9.8], [1.5, 8.4]].map(([y, r]) => new THREE.Vector2(r, y)), 12), 10, [-31, 22, 29], [.5, 0, -1.15]);
      put(cyl(8.2, .4, 12), 20, [-31.4, 21.8, 29.2], [.5, 0, -1.15]); void pot;
      for (let i = 0; i < 6; i++) put(new THREE.TorusGeometry(1.35, .55, 5, 9), 9, [-17 + i * 2.2, 14, 34 + (i % 3)], [1.2, i % 2, i * .5]);
      turn(sel((c, n) => [11, 19].includes(n) || (n === 4 && near(c, -9, 79.5, 2))), [-2, 79.5, 17], [0, 0, .95]);
      hide((c, n) => n === 13 && c.y > 52 && c.x > 38); hide((c, n) => [13, 14].includes(n) && near(c, 52, 27, 4));
      hide((c, n) => n === 6 && (near(c, 16, 40, 3) || (c.x < 14 && c.y > 34)));
      turn(sel((c, n) => n === 15), [-31, 13, 31], [0, 0, .25]);
      rubble([[6, 13, 34, 2.8], [10, 13, 37, 2], [1, 13, 37, 1.8], [-8, 13, 34, 1.6], [17, 13, 38, 2.2], [13, 16, 34, 1.9], [21, 13, 35, 1.6]], 1);
    },
  },
  curse_splitter: {
    damaged() {
      const gauge = (x) => sel((c, n) => Math.abs(c.x - x) < 5 && c.y > 80 && c.y < 92 && ['brass', 'dial', 'hand'].includes(n));
      turn(gauge(-20), [-24, 90, 5], [0, 0, -.35], [0, -3, 1]); gauge(0).filter((m) => name(m) === 'hand').forEach((m) => { m.rotation.z = -2; });
      const lev = (x) => sel((c, n) => Math.abs(c.x - x) < 1 && c.y > 60 && c.y < 78 && ['steel', 'knob'].includes(n));
      turn(lev(5.2), [5.2, 68, 4], [0, 0, -.6], [0, 0, 1]); lev(26).filter((m) => name(m) === 'knob').forEach((m) => { m.visible = false; });
      turn(sel((c, n) => n === 'brass' && near(c, 20, 52.8, 7)), [20, 52.8, 8.5], [.4, .3, .5], [2.5, -5.5, 4]);
      turn(sel((c, n) => c.x > 34.6 && c.y > 65 && c.y < 95 && !near(c, 33.2, 72, 1.5) && !(Math.abs(c.x - 33.25) < .8)).filter((m) => cen(m).x > 36), [36, 89, 0], [0, 0, -.14]);
      turn(sel((c) => c.x < -30 && c.y > 99), [-34, 99, 1], [0, 0, .4]);
      turn(sel((c, n) => Math.abs(c.x) < 10 && c.y > 101.8 && (n === 'mark' || c.z > 2)), [0, 100, 5], [0, 0, -.2], [1, -1.5, 0]);
      rubble([[17, 9.5, 22, 1.7], [-18, 9.5, 23, 1.4], [23, 9.5, 24, 1.2]], 'stone');
    },
    broken() {
      const G = (x) => (c, n) => Math.abs(c.x - x) < 5 && c.y > 80 && c.y < 92 && ['brass', 'dial', 'hand'].includes(n);
      hide((c, n) => G(0)(c, n) && n !== 'dark'); put(cyl(6, .8, 24), 'dark', [0, 85.7, 3.4], [Math.PI / 2, 0, 0]);
      hide((c, n) => ['steel', 'knob'].includes(n) && [-15.6, 5.2, 26].some((x) => Math.abs(c.x - x) < 1));
      hide((c, n) => n === 'brass' && near(c, -20, 52.8, 7)); hide((c, n) => n === 'brass' && near(c, 20, 52.8, 7));
      const crest = sel((c, n) => Math.abs(c.x) < 10 && c.y > 101.8 && (n === 'mark' || c.z > 2));
      const arm = sel((c, n) => n !== 'cloth' && c.x > 36 && c.y > 65 && c.y < 95), pipe = sel((c) => c.x < -36.5 && c.y > 38 && c.y < 80);
      turn(sel((c, n, m) => c.y > 43.2 && c.y < 111 && n !== 'cloth' && !arm.includes(m) && !pipe.includes(m) && !crest.includes(m)), [32, 43, 0], [0, 0, .13], [1, -1, 0]);
      hide((c, n) => Math.abs(c.x + 27) < 1.5 && c.y > 13 && c.y < 40 && n === 'iron');
      put(box(7, 13, 10), 'iron', [-27, 20, -2], [0, 0, .12]); put(box(7, 15, 8), 'iron', [-19, 14, 21], [1.45, .5, .1]);
      turn(pipe, [-49, 10, -4], [0, 0, .07], [0, -3, 0]);
      turn(arm, [36, 89, 0], [0, 0, -1.0], [-1, -3, 4]).scale.set(.95, .95, 1); turn(sel((c, n) => n === 'cloth'), [47, 88, 3], [0, 0, .1], [1, -17, 5]);
      turn(crest, [0, 103, 5], [-.35, 0, .5], [17.5, -83, 21]);
      put(cyl(7, 3, 24), 'brass', [-17, 13, 25], [1.2, 0, -.3]); put(cyl(5.5, .7, 24), 'dial', [-16.8, 14.6, 26], [1.2, 0, -.3]);
      const w = put(new THREE.TorusGeometry(5, 1.05, 8, 24), 'brass', [37, 11, 27], [1.25, 0, 0]); void w;
      hide((c, n) => n === 'brass' && c.y > 33 && c.y < 36 && Math.abs(c.x) < 40);
      const cap = sel((c, n) => Math.abs(c.x) < 6 && c.y > 28.5 && c.y < 34 && c.z > 12); turn(cap, [0, 29, 15], [0, 0, .5], [-5, -5, 4]);
      hide((c) => Math.abs(c.x) < 10 && Math.abs(c.y - 21.5) < .6 && c.z > 15);
      const c1 = sel((c, n) => Math.abs(c.x + 36) < 6 && c.y > 28.5 && c.y < 34 && c.z > 12); turn(c1, [-30, 29, 15], [0, 0, .3], [0, -1, 1]);
      rubble([[-44, 9.5, 25, 2], [-24, 9.5, 26, 1.6], [10, 9.5, 26, 1.7], [45, 9.5, 25, 1.8], [-6, 9.5, 27, 1.5]], 'stone');
      put(new THREE.SphereGeometry(2.1, 12, 10), 'knob', [26, 11.6, 27]); put(new THREE.SphereGeometry(2.1, 12, 10), 'knob', [-30, 6.6, 29]);
    },
  },
  sin_archive: {
    damaged() {
      const [dr, dm] = [g.children.find((o) => o.isGroup && Math.abs(o.position.y - 55) < .1), g.children.find((o) => o.isGroup && Math.abs(o.position.y - 65) < .1)];
      dr.rotation.set(.12, 0, -.12); dr.position.y -= 2.5; dr.position.z += 3;
      const w = dm.children.filter((o) => o.isGroup); [2, 3, 7, 12].forEach((i) => { w[i].visible = false; w[i].traverse((m) => { m.visible = false; }); });
      w[4].rotation.z += .25; w[13].rotation.z -= .18; dm.position.y -= 2; dm.rotation.z = -.12; dm.rotation.x = .1;
      const ge = all.filter((o) => o.m.geometry.type === 'ExtrudeGeometry' && near(o.c, 35, 37, 3)).map((o) => o.m); turn(ge, [35, 37, 19], [0, .35, .2], [-2, -2, 2]);
      turn(sel((c, n) => c.y > 122 && Math.abs(c.x + 13) < 10), [-6, 123, 6], [0, 0, -.22]);
      turn(sel((c, n) => n.startsWith('book') && c.x > -20 && c.x < -8), [-10, 64, 15], [0, 0, .16], [0, 0, 1]);
      turn(sel((c, n) => ['wood', 'brass', 'bone'].includes(n) && near(c, -13, 32, 5)), [-20, 27, 14], [0, -.25, -.1], [0, 0, 3]);
      [[-2, 9.5, 22, .4, 'card'], [12, 9.5, 21, -.5, 'bone'], [44, 9.5, 20, .9, 'card']].forEach(([x, y, z, a, m]) => { put(box(10, .8, 7), m, [x, 12, z], [.25, a, .05]); put(box(5, 1, 1.4), 'mark_r', [x, 12.6, z], [.25, a, .05]); });
      turn(sel((c, n) => ['cloth', 'cross'].includes(n)), [-51, 81, 5], [0, 0, .16]);
    },
    broken() {
      const [dr, dm] = [g.children.find((o) => o.isGroup && Math.abs(o.position.y - 55) < .1), g.children.find((o) => o.isGroup && Math.abs(o.position.y - 65) < .1)];
      put(box(45, 12, 1), 'groove', [-13, 55, 14]);
      dr.position.set(-9, 19, 34); dr.rotation.set(.3, .12, -.16);
      const w = dm.children.filter((o) => o.isGroup); w.forEach((q, i) => { if (![1, 5, 6, 9, 10, 14].includes(i)) q.traverse((m) => { m.visible = false; }); });
      dm.position.set(37, 47, 9); dm.rotation.set(.15, -.15, .5); w[1].rotation.z -= .3; w[9].rotation.z += .3;
      hide((c, n) => n === 'iron_l' && near(c, 38, 54, 2));
      sel((c, n) => n === 'iron' && c.x > 26 && c.y > 28 && c.y < 36 && c.z > 8).forEach((m) => { m.rotation.z *= 1.5; m.position.y -= 7; });
      const ge = all.filter((o) => o.m.geometry.type === 'ExtrudeGeometry' && near(o.c, 35, 37, 3)).map((o) => o.m); turn(ge, [35, 37, 19], [-1.15, 0, .3], [9, -20, 9]);
      hide((c, n) => n === 'iron_l' && near(c, 35, 37, 2)); const ck = g.children.find((o) => o.isGroup && Math.abs(o.position.y - 28.4) < .1); ck.rotation.z = -2.2; ck.position.y -= 5;
      // lampa: dach leży na gzymsie, szkło stłuczone
      turn(sel((c, n) => c.y > 122 && Math.abs(c.x + 13) < 10), [-13, 125, 6], [0, 0, -1.9], [19, -23, 6]);
      hide((c, n) => n === 'glass'); put(cyl(6.6, 4, 9, 6.6), 'glass', [-13, 113, 6]);
      [[.3, 5], [1.6, 3], [2.7, 7], [4.4, 4], [5.5, 6]].forEach(([a, h]) => put(cyl(1.8, h, 3, .2), 'glass', [-13 + Math.sin(a) * 5.6, 114.5 + h / 2, 6 + Math.cos(a) * 5.6]));
      // księgi: kilka zostaje przewróconych, reszta na cokole
      const bk = sel((c, n) => c.y > 64 && c.y < 86 && c.z > 14 && c.x > -36 && c.x < 12 && (n.startsWith('book') || n === 'bone' || n === 'brass'));
      bk.forEach((m) => { const x = cen(m).x; if (x > -30 && x < -1) m.visible = false; });
      put(box(5, 5, 18), 'book_b', [-20, 66.8, 14], [0, .5, 0]); put(box(18, 4.4, 5), 'book_r', [-13, 66.4, 16], [0, 0, .02]); put(box(17, 4, 5), 'book_g', [-12, 70.8, 16], [0, .1, .05]);
      put(box(16, 4, 12), 'book_r', [-46, 13, 20], [.1, .4, .05]); put(box(14, 2.4, 11), 'bone', [-46, 13, 20.8], [.1, .4, .05]);
      // szufladki: dwie wypadły
      for (const [x, y] of [[-28.4, 32], [2.4, 20.6]]) { hide((c, n) => near(c, x, y + 0, 5.4) && c.z > 13.9 && ['wood', 'brass', 'bone'].includes(n)); put(box(14, 10, 1), 'groove', [x, y, 14.6]); }
      turn(sel((c, n) => c.x < -34 && c.y > 90 && c.y < 110 && c.z > 5), [-40, 92, 9], [0, 0, .5]);
      turn(sel((c, n) => ['cloth', 'cross'].includes(n)), [-51, 81, 5], [0, 0, .5], [0, -1, 0]);
      [[14, 24, .5, 'card'], [24, 27, -.4, 'bone'], [-36, 26, .2, 'card'], [-29, 30, -.5, 'bone'], [50, 21, .8, 'card'], [19, 20, 1.3, 'card'], [33, 28, .15, 'card']].forEach(([x, z, a, m]) => {
        const y = z > 23 ? 7 : 12; put(box(10, .9, 7.4), m, [x, y, z], [.3, a, .04]); put(box(5, 1.1, 1.5), 'mark_r', [x, y + .6, z], [.3, a, .04]); });
      put(box(11, 9, .8), 'card', [-19, 47, 16.5], [0, 0, .5]);
    },
  },
};
window.__lit = () => ({ ok: 1, damaged: .4, broken: 0 })[window.__s];
window.__mod = (q) => {
  g = q; np = 200; if (window.__s === 'ok') return g;
  g.updateMatrixWorld(true); all = []; g.traverse((m) => { if (m.isMesh) all.push({ m, c: cen(m), n: name(m) }); });
  MOD[T][window.__s](); return g;
};
