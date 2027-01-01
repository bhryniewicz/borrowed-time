// Kruszarka Rogów: bryła i pozy ze starej sceny (roj_25_12/trap_v3_horn_crusher), uproszczona do wyglądu matowego (mat.json).
import { maszyna } from '../_wspolne/scena.mjs';
import { WEJSCIA } from '../_wspolne/wejscia.mjs';
const THREE = await import('three');
const ZAR = { idle: [1, 1.05, 1.12, 1.18, 1.12, 1.05], work: [1, 1.08, 1.15, 1.22, 1.34, 1.5, 1.35, 1.15] };
// Stara scena ma 11 materiałów; farba potrzebuje ról, więc numer zależy też od kształtu i miejsca części.
const ROLA = { rama: 1, kamien: 2, rog: 3, cyna: 4, plotno: 5, zar: 6, czern: 7, rant: 8, kopiec: 10, kolec: 11, walec: 12, kolo: 13, lej: 14, piec: 15, drzewce: 16, rura: 17, okruch: 18, gardziel: 19, gruz: 20, zawor: 21 };
let n = {};                                                        // liczniki części w klatce (stos i cokół: zostaje jedna bryła z wielu)
const ile = (k) => (n[k] = (n[k] || 0) + 1);
function rola(m) {
  const t = m.geometry.type, p = m.position, s = m.userData.m, x = Math.abs(p.x);
  if (s === 1) {
    if (p.y === 83) return ROLA.lej;
    if (t === 'TubeGeometry') return ROLA.rura;
    if (t === 'LatheGeometry') return m.geometry.parameters.points.length === 6 ? ROLA.walec : ROLA.kolo;
    if (m.parent.parent?.position.y === 43) return t === 'CylinderGeometry' && m.geometry.parameters.height < 2 ? 0 : ROLA.kolo;   // stopki kolców – drobnica
    if (m.parent.position.y === 43) return ROLA.kolo;              // wspólna oś
    if (p.y === 72.5) return ROLA.lej;
    if (p.x < -48 || (p.x < -46 && p.y > 60)) return ROLA.drzewce;
    if (p.x < -26 && p.z > 20 && p.y > 19.5) return ROLA.piec;
    return ROLA.rama;
  }
  if (s === 2) return ile(p.y < 7 ? 'dol' : 'gora') > 1 ? 0 : ROLA.kamien;
  if (s === 3) return t === 'CylinderGeometry' ? ROLA.rog : t === 'TetrahedronGeometry' ? ROLA.okruch : 0;
  if (s === 7) return p.y === 85 ? ROLA.gardziel : ROLA.czern;
  if (s === 8) return p.y > 90 && p.z > -19 && p.x < 19 && t === 'BoxGeometry' ? ROLA.rant : p.y === 37.5 ? ROLA.piec : p.y === 75 ? ROLA.drzewce : t === 'BoxGeometry' && p.y > 90 ? ROLA.rant : 0;   // śruby, łańcuch, listwy leja
  if (s === 9) return 0;
  if (s === 10) return ile('kopiec') === 1 ? ROLA.kopiec : n.kopiec <= GRUZ.length + 1 ? ROLA.gruz : 0;
  if (s === 4 && p.z === 25.5) return t === 'TorusGeometry' || ile('zawor') === 1 ? ROLA.zawor : 0;
  return { 4: ROLA.cyna, 5: ROLA.plotno, 6: ROLA.zar, 11: ROLA.kolec }[s] || 0;
}
/** Duże kawałki na kopcu: x, y, z, promień, obrót. */
const GRUZ = [[-12, 3.5, 46, 5.2, .3], [-3, 9.5, 43, 5.4, 1.1], [11, 4, 52, 5, 2.2], [13, 11.5, 42, 5.6, .7], [27, 4, 47, 5.4, 1.7], [2, 3.5, 53, 4.6, 2.9]];
/** Róg bez prążków i grubszy: każdy pierścień skalowany wokół swojego środka. */
function gladkiRog(g, f) {
  const a = g.attributes.position, K = 15, c = (j) => { const s = [0, 0, 0]; for (let i = 0; i < 14; i++) { s[0] += a.getX(j * K + i) / 14; s[1] += a.getY(j * K + i) / 14; s[2] += a.getZ(j * K + i) / 14; } return s; };
  const C = Array.from({ length: 29 }, (_, j) => c(j)), uv = g.attributes.normal;
  for (let i = 0; i < a.count; i++) {
    let j = Math.floor(i / K); if (j > 28) { const d = (q) => Math.hypot(a.getX(i) - C[q][0], a.getY(i) - C[q][1], a.getZ(i) - C[q][2]); j = d(0) < d(28) ? 0 : 28; }
    const t = 1 - j / 28, k = f / (1 + .1 * Math.sin(t * 44) * (1 - t)), [x, y, z] = C[j];
    a.setXYZ(i, x + (a.getX(i) - x) * k, y + (a.getY(i) - y) * k, z + (a.getZ(i) - z) * k);
  }
  g.computeVertexNormals(); return uv;
}
/** Kopiec zmielonych rogów: jedna miękka, lekko falista bryła. */
function kopiec() {
  const g = new THREE.SphereGeometry(1, 40, 20, 0, Math.PI * 2, 0, Math.PI / 2), a = g.attributes.position;
  for (let i = 0; i < a.count; i++) { const x = a.getX(i), y = a.getY(i), z = a.getZ(i), q = Math.atan2(z, x), r = Math.hypot(x, z), f = 1 + .07 * Math.sin(q * 5 + 1) * r; a.setXYZ(i, x * f * 25, (y ** 1.35) * 14 * (1 + .08 * Math.sin(q * 3) * r), z * f * 13); }
  g.computeVertexNormals(); return g;
}
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_horn_crusher/scene.js', import.meta.url), {
  ...WEJSCIA.horn_crusher, kadr: [120, 236],
  klatka: (a, t, i) => { n = {}; return WEJSCIA.horn_crusher.klatka(a, t, i); },
  mat: rola,
  zaokraglij: { 2.5: [2], 1.2: [1, 14, 15, 8], 0.8: [16] },
  zmien: (m, mt, t, i) => {
    const p = m.position;
    if (mt === ROLA.kamien) { const g = p.y < 7; m.geometry = new THREE.BoxGeometry(g ? 92 : 88, 7.5, g ? 42 : 39); p.set(0, g ? 3.7 : 11.2, 0); }
    if (mt === ROLA.kopiec) { m.geometry = kopiec(); p.set(8, 0, 40); m.rotation.set(0, 0, 0); }
    if (mt === ROLA.rog) { const stos = p.z > 46; gladkiRog(m.geometry, stos ? 1.35 : 1.2); if (stos) m.scale.setScalar(1.15); }
    if (mt === ROLA.gruz) { const [x, y, z, q, o] = GRUZ[n.gruz = (n.gruz ?? -1) + 1]; m.geometry = new THREE.DodecahedronGeometry(q, 0); m.scale.set(1.15, .85, .9); p.set(x, y, z); m.rotation.set(o, o * 2, 0); }
    if (mt === ROLA.piec && m.geometry.type === 'BoxGeometry' && p.z === 30) m.scale.set(2, 1, 2);      // jeden gruby pręt: dwa pasy żaru jak w pompie
    if (mt === ROLA.zawor) { if (m.geometry.type === 'TorusGeometry') m.geometry = new THREE.TorusGeometry(4.6, 1.5, 10, 24); else m.scale.set(1.5, 1, 1.5); }
    if (mt === ROLA.rog && t === 'work' && i === 5 && p.y < 64.5 && p.y > 60) return false;              // róg w gardzieli widać tylko od spodu, jako plamę
    if (mt === ROLA.kolec) { const walec = m.geometry.parameters.height > 6; m.scale.set(walec ? 1.25 : 1.35, walec ? 1.1 : 1.15, walec ? 1.25 : 1.35);
      if (walec) m.scale.multiplyScalar(Math.min(1, Math.max(.01, (Math.cos(m.rotation.x + m.parent.rotation.x) + .8) / .4))); }   // pod spodem walca kolce zlewały się w czarne plamy
    if (mt === ROLA.okruch) {                                      // mniej odprysków, kanciaste, rozrzucone na wysokość (w cios leciały w jednym rządku)
      const k = ile('okruch'); if (k > 9) return false;
      m.geometry = new THREE.OctahedronGeometry([4.2, 2.6, 3.4][k % 3] * (i === 5 ? 1 : .85), 0); m.scale.set(1.2, .75, .8); p.y += [7, -4, 2, 10, -1][k % 5] * (p.y > 4 ? 1 : 0);
    }
  },
  zar: (t, i) => ({ zar: (ZAR[t] || [1])[i], faza: i / (t === 'work' ? 8 : 6) }),
});
