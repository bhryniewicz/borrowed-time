// Separator Dusz: kadr i pozy (POSES) ze starej sceny roj_25_12/trap_v3_soul_separator, bryły złożone od nowa z mniejszej liczby dużych części.
// Stara scena miała ok. 300 kostek (ciosy, segmenty, znaki, ogniwa), więc zamiast wyrzucać – zawartość złapanej sceny jest podmieniana.
// Wymiary i osie obrotu te same (1 j. sceny = 1 px ekranu = 2 px taśmy). Płomień w latarni i światło: mat_hook.py.
import { maszyna } from '../_wspolne/scena.mjs';
import { WEJSCIA } from '../_wspolne/wejscia.mjs';
const THREE = await import('three');
const M = { podest: 1, stopien: 2, slup: 3, obrotnica: 4, pierscien: 5, klamra: 6, kolec: 7, okno: 8, maly: 9, klamraM: 10, pret: 11, daszek: 12, szklo: 13, kolnierz: 14, znicz: 15, misa: 16, plomien: 17, duch: 18, reka: 19, klab: 20, oczy: 21 };
// dusza jak w starej scenie: y0 ogon, y1 głowa, r promień, b wygięcie, a uniesienie rąk, f twarz, p kłęby [x, y, promień]
const DUSZA = [
  { p: [[-2.6, 60, 2.1], [3, 62.5, 1.7]] },
  { y0: 55, y1: 61, r: 4.6, b: .5, p: [[7, 66, 1.8]] },
  { y0: 56, y1: 72, r: 6.6, b: 1.4, f: .85, p: [[-9, 66, 2]] },
  { y0: 56, y1: 81, r: 8, b: 2.6, a: 0, f: 1, p: [[9.5, 65, 2], [-9, 69, 2.2]] },
  { y0: 67, y1: 87, r: 8.6, b: -2.6, a: 4, f: 1.2, p: [[-6, 61, 2.5], [6, 62, 2.3], [0, 64, 1.9]] },
  { y0: 70, y1: 88.5, r: 7.4, b: 2.4, a: 5, f: 1, p: [[-6.5, 71, 2.2], [5.5, 67, 1.9]] },
  { y0: 79, y1: 90.5, r: 5.4, b: -1.4, f: .8, p: [[-6.5, 82, 2.3], [5, 77, 1.9]] },
  { p: [[-3, 92, 2.6], [4.5, 88.5, 2.1], [0, 83, 1.8]] }];

/** obrót przekroju (zaokrąglony prostokąt) wokół osi z */
function obrecz(r0, r1, d, seg) {
  const pk = [], c = (r0 + r1) / 2, a = (r1 - r0) / 2, n = 2 / 3.2;
  for (let i = 0; i <= 28; i++) { const t = -i / 28 * Math.PI * 2, x = Math.cos(t), y = Math.sin(t); pk.push(new THREE.Vector2(c + a * Math.sign(x) * Math.abs(x) ** n, d / 2 * Math.sign(y) * Math.abs(y) ** n)); }
  return new THREE.LatheGeometry(pk, seg).rotateX(Math.PI / 2);
}
function bryla(P) {
  const root = new THREE.Group();
  const add = (g, m, x = 0, y = 0, z = 0, p = root) => { const o = new THREE.Mesh(g); o.userData.id = m; o.position.set(x, y, z); p.add(o); return o; };
  const box = (x, y, z, w, h, d, m, p) => add(new THREE.BoxGeometry(w, h, d), m, x, y, z, p), cyl = (x, y, z, r0, r1, h, m, p, n = 32) => add(new THREE.CylinderGeometry(r1, r0, h, n), m, x, y, z, p);
  const grp = (p, x, y, z) => { const g = new THREE.Group(); g.position.set(x, y, z); p.add(g); return g; };
  // podest: jeden blok, okap, trzy szerokie stopnie
  box(0, 5.5, 0, 92, 13, 30, M.podest); box(0, 14, 0, 97, 5, 34, M.stopien);
  for (let i = 0; i < 3; i++) box(0, (11 - 3.7 * i) / 2 - .5, 19 + 5 * i, 27, 12 - 3.7 * i, 8, M.stopien);
  cyl(0, 18.4, 0, 25, 24, 4, M.obrotnica, root, 48);
  for (const s of [-1, 1]) {
    box(s * 38.5, 20, 0, 16, 9, 17, M.slup); box(s * 39, 39, -1, 10, 32, 11, M.slup); box(s * 39.5, 55.5, 0, 15, 7.5, 15, M.stopien);
    cyl(s * 50, 55.5, 0, 3.2, .2, 9, M.kolec, root, 20).rotation.z = -s * Math.PI / 2;
  }
  // duży pierścień: jedna obręcz, osiem klamer z kolcem, osiem okien zamiast znaków
  const duzy = grp(root, 0, 57, -3); add(obrecz(31, 39.5, 8, 96), M.pierscien, 0, 0, 0, duzy);
  for (let i = 0; i < 8; i++) { const g = grp(duzy, 0, 0, 0); g.rotation.z = i * Math.PI / 4; box(0, 35.2, 0, 8, 12, 12, M.klamra, g); cyl(0, 43.2, 0, 3, .2, 7, M.kolec, g, 20);
    const o = grp(duzy, 0, 0, 0); o.rotation.z = (i + .5) * Math.PI / 4; box(0, 35.2, 4.2, 10.6, 4.4, 1.6, M.okno, o); }
  duzy.rotation.z = P.th;
  // mały pierścień na obrotnicy
  const stol = grp(root, 0, 0, 0); stol.rotation.y = P.sm; const maly = grp(stol, 0, 46, 0); add(obrecz(18.2, 24.4, 7, 80), M.maly, 0, 0, 0, maly);
  for (let i = 0; i < 4; i++) { const g = grp(maly, 0, 0, 0); g.rotation.z = (i + .5) * Math.PI / 2; box(0, 21.3, 0, 6.4, 8.6, 9.6, M.klamraM, g); }
  cyl(0, 21.6, 0, 9, 7, 5, M.slup, stol);
  // latarnia na pręcie
  const wah = grp(root, 0, 65, 1); wah.rotation.z = P.sway; const L = grp(wah, 0, -65, 0);
  cyl(0, 61, 0, 1.5, 1.5, 9, M.pret, L, 16); cyl(0, 54.6, 0, 8.4, 2, 6, M.daszek, L); cyl(0, 51.2, 0, 8.8, 8.8, 2.6, M.kolnierz, L);
  cyl(0, 42, 0, 6.8, 6.8, 17, M.szklo, L); cyl(0, 32.4, 0, 8.6, 8.6, 3, M.kolnierz, L); cyl(0, 29.6, 0, 3.4, 6.6, 3.4, M.daszek, L);
  // znicze
  for (const s of [-1, 1]) {
    const c = grp(root, s * 53, 0, 14); box(0, 2, 0, 11, 6, 10, M.znicz, c); box(0, 11, 0, 7.4, 15, 7.4, M.znicz, c); cyl(0, 20.4, 0, 3.6, 5.2, 4, M.misa, c);
    const f = grp(c, 0, 22, 0); f.scale.y = P.fl; f.rotation.z = P.lean;
    const k = []; for (let i = 0; i <= 20; i++) { const t = i / 20; k.push(new THREE.Vector2(t < .3 ? 4 * Math.sqrt(1 - (1 - t / .3) ** 2) : 4 * ((1 - t) / .7) ** .85, t * 12.5)); }
    add(new THREE.LatheGeometry(k, 24), M.plomien, 0, 0, 0, f);
  }
  // dusza
  const q = DUSZA[P.soul], g = grp(root, 0, 5.6, 45); if (!q) return root;
  if (q.y1) {
    // głowa = kula o promieniu r w y1, niżej ciało zwęża się w ogon
    const top = q.y1 + q.r, h = top - q.y0, tg = (q.y1 - q.y0) / h, R = (t) => (t < tg ? 1.4 + (q.r - 1.4) * (t / tg) ** .8 : q.r * Math.sqrt(Math.max(0, 1 - ((t - tg) * h / q.r) ** 2)));
    const geo = new THREE.LatheGeometry(Array.from({ length: 81 }, (_, i) => new THREE.Vector2(Math.max(R(i / 80), .01), i / 80)), 36), A = geo.attributes.position;
    for (let i = 0; i < A.count; i++) { const t = A.getY(i); A.setXYZ(i, A.getX(i) + q.b * Math.sin(t * Math.PI * 2) * (1 - t * .5), q.y0 + (top - q.y0) * t, A.getZ(i) * .7); }
    geo.computeVertexNormals(); add(geo, M.duch, 0, 0, 0, g);
    if (q.a !== undefined) for (const s of [-1, 1]) for (let i = 0; i < 9; i++) add(new THREE.SphereGeometry(2.9 - i * .15, 20, 14), M.reka, s * (q.r * .55 + i * 1.1), q.y1 - q.r - 1 + q.a * i / 7 + Math.sin(i / 2.5) * 1.5, 3, g);
    if (q.f) { for (const s of [-1, 1]) add(new THREE.SphereGeometry(1.8 * Math.min(1.1, q.f), 20, 14), M.oczy, s * q.r * .4, q.y1 + 1, 9, g).scale.set(1, 1.35, .3); if (q.f > .8) add(new THREE.SphereGeometry(1.55 * q.f, 20, 15), M.oczy, 0, q.y1 - q.r * .55, 9, g).scale.set(1, 1.45, .3); }
  }
  for (const [x, y, r] of q.p) add(new THREE.SphereGeometry(r, 20, 16), M.klab, x, y, 0, g);
  return root;
}
const ZAR = { idle: [1, 1.05, 1.12, 1.08, 1.02, .98], work: [1.05, 1.15, 1.25, 1.4, 1.5, 1.15, 1, 1] };
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_soul_separator/scene.js', import.meta.url), {
  kadr: [120, 236], mat: WEJSCIA.soul_separator.mat,
  klatka: (a, t, i) => { try { WEJSCIA.soul_separator.klatka(a, t, i); } catch (e) { if (!globalThis.__zlap) throw e; } const sc = globalThis.__zlap[0]; sc.clear(); sc.add(bryla(a.POSES[t + i])); },
  zaokraglij: { 2: [M.podest, M.stopien, M.slup, M.znicz], 1.8: [M.klamra, M.klamraM], 1.5: [M.okno] },
  zar: (t, i) => ({ zar: (ZAR[t] || [1])[i], faza: i / (t === 'work' ? 8 : 6) }),
});
