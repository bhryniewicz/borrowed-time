// Dzwonnica Egzorcyzmów: bryła i pozy ze starej sceny (roj_25_12/trap_v3_exorcism_bell), uproszczona do wyglądu matowego (mat.json).
// Zostaje jedna zębatka (na osi dzwonu) i jedno pasmo łańcucha z dużych ogniw; iskry uderzenia, kiedyś rysowane w pack.py, są tu bryłą.
import * as THREE from 'three';
import { WEJSCIA } from '../_wspolne/wejscia.mjs';
import { maszyna } from '../_wspolne/scena.mjs';
// własne numery materiałów = grupy w mat.json
const N = { slup: 1, tyl: 2, belka: 3, dach: 4, obrecz: 5, cokol: 6, skrzynia: 7, rura: 8, dzwon: 9, warga: 10, znak: 11, serce: 12, zebatka: 13, lancuch: 14, zar: 15, czern: 16, plotno: 17, cyna: 18, drazek: 19, blysk: 20, iskra: 21, drzwi: 22, podest: 23 };
const ZAR = { idle: [1, 1.05, 1.12, 1.18, 1.12, 1.05], work: [1, 1.15, 1.4, 1.35, 1.25, 1.18, 1.1, 1.05] };
const blisko = (a, b, e = .06) => Math.abs(a - b) < e;

/** rola części albo 0 = pomiń; poznaje ją po starym materiale, kształcie i położeniu */
function rola(m) {
  if (m.userData.nowy) return m.userData.nowy;
  const t = m.userData.mat, G = m.geometry, g = G.parameters || {}, p = m.position, w = g.width, h = g.height, d = g.depth, r = g.radiusTop, o = m.parent.position, typ = G.type;
  if (t === 3) return d > 40 ? N.cokol : 0;                                                  // ciosy licowe → dwa gładkie stopnie
  if (t === 4) return N.plotno;
  if (t === 5) return N.zar;
  if (t === 6) return N.znak;
  if (t === 7) return N.dzwon;
  if (t === 8) return N.czern;
  if (t === 9) return 0;                                                                     // znak na proporcu
  if (typ === 'TorusGeometry') {
    if (t === 2) return blisko(p.y, -33.4) ? 0 : N.warga;
    return m.userData.mov && m.userData.mov.dy !== undefined && p.x > 33 && m.rotation.y < 0 ? N.lancuch : 0;   // prawe pasmo, co drugie ogniwo
  }
  if (typ === 'ExtrudeGeometry') return blisko(o.x, 0) ? N.zebatka : 0;
  if (typ === 'CylinderGeometry' && blisko(r, 2.6, .01) && m.parent.type === 'Group' && blisko(p.length(), 0)) return blisko(o.x, 18.6) ? 0 : N.zebatka;   // piasty: dwie służą za koła łańcucha
  if (typ === 'TubeGeometry') return N.rura;
  if (typ === 'CylinderGeometry') {
    if (g.radialSegments === 4) return N.dach;
    if (blisko(h, 1.4, .01) || blisko(r, .6, .01) || blisko(r, .7, .01) || blisko(r, 1.2, .01)) return 0;      // nity, kraty latarni, wieszaki, zastrzał
    if (blisko(r, 1.7, .01)) return blisko(h, 38, .01) ? N.serce : 0;                          // zastrzały pod belką
    if (t === 2) return N.obrecz;                                                            // kołnierze rury
    if (blisko(r, 1.8, .01) || blisko(r, 1, .01)) return N.drazek;
    return p.x < -36 && p.y < 32 ? N.skrzynia : N.cyna;
  }
  if (typ === 'SphereGeometry') return blisko(g.radius, 5) ? N.serce : N.cyna;
  // pudełka
  if (w === 72) return N.podest;
  if (w === 6.5) return p.z > 0 ? N.slup : N.tyl;
  if (w === 11 || (w === 9 && h === 3) || w === 9.5) return p.z > 0 ? (w === 11 ? N.slup : N.obrecz) : N.tyl;
  if (w === 16) return N.belka;
  if (w === 3) return 0;
  if (w === 70) return p.z > 0 ? N.belka : N.tyl;
  if (w === 74) return p.z > 0 ? N.obrecz : N.tyl;
  if (w === 6 || w === 4) return N.tyl;
  if (w === 8) return N.cyna;
  if (w === 20) return N.skrzynia;
  if (w === 22) return N.obrecz;
  if (w === 10) return N.drzwi;
  return N.belka;
}

function kolo(rad, zeby, gr) {
  const s = new THREE.Shape(), tau = Math.PI * 2;
  for (let i = 0; i < zeby; i++) for (const [t, k] of [[-.32, -3], [-.2, 0], [.2, 0], [.32, -3]]) { const a = (i + t) / zeby * tau, q = rad + k; s[i || t > -.3 ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); }
  return new THREE.ExtrudeGeometry(s, { depth: gr, bevelEnabled: false });
}
function gwiazda(R, r, n) {
  const s = new THREE.Shape(); for (let i = 0; i < n * 2; i++) { const a = i / n * Math.PI + .35, q = i % 2 ? r : R * (i % 4 ? .72 : 1); s[i ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); }
  return new THREE.ExtrudeGeometry(s, { depth: 1, bevelEnabled: false });
}
/** iskry z wargi dzwonu: błysk w klatce uderzenia (2), rozlot w następnej (3) */
function iskry([sc, cam], t, i) {
  if (t !== 'work' || (i !== 2 && i !== 3)) return;
  const sw = -.42, c = Math.cos(sw), s = Math.sin(sw), P = new THREE.Vector3(19 * c + 39 * s + 10, 89 + 20 * s - 39 * c, 30);   // warga trafiona w klatce 2
  const g = new THREE.Group(); g.position.copy(P); g.quaternion.copy(cam.quaternion); sc.add(g);
  const dodaj = (geo, x, y, z, nowy) => { const m = new THREE.Mesh(geo, null); m.userData = { nowy }; m.position.set(x, y, z); g.add(m); };
  const kula = (x, y, r) => dodaj(new THREE.SphereGeometry(r, 12, 9), x, y, 2, N.iskra);
  if (i === 2) { dodaj(gwiazda(13, 5.6, 7), 0, 0, 0, N.iskra); dodaj(gwiazda(8, 3.2, 7), 0, 0, 2, N.blysk); [[12, 7, 1.7], [11, -12, 1.9], [2, -15, 1.7]].forEach((q) => kula(...q)); }
  else [[9, 2, 1.9], [15, -6, 1.6], [7, -12, 1.8]].forEach((q) => kula(...q));
}

const FLAT = new WeakSet();
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_exorcism_bell/scene.js', import.meta.url), {
  kadr: [120, 236],
  klatka: (a, t, i) => { try { WEJSCIA.exorcism_bell.klatka(a, t, i); } catch (e) { if (!globalThis.__zlap) throw e; } iskry(globalThis.__zlap, t, i); },
  mat: rola,
  zaokraglij: { 1.4: [N.cokol], 1.6: [N.skrzynia, N.podest, N.belka], 1.3: [N.slup, N.tyl], 1: [N.obrecz, N.drzwi, N.cyna] },
  zmien: (m, r) => {
    const g = m.geometry.parameters || {}, s = m.scale;
    if (r === N.cokol) { s.set(1.005, 1, 1); if (g.width > 85) { s.y = .84; m.position.y = 4.05; } }   // dolny stopień: kontur mieści się w płótnie
    if (r === N.dach && !FLAT.has(m.geometry)) { m.geometry = m.geometry.toNonIndexed(); m.geometry.computeVertexNormals(); FLAT.add(m.geometry); s.x *= 1.14; s.z *= 1.14; }
    if (r === N.obrecz && g.width === 74) s.y = 1.5;
    if (r === N.obrecz && g.width === 9) s.set(1.1, 1.35, 1.1);
    if (r === N.obrecz && g.radiusTop) s.set(1.15, 1.4, 1.15);
    if (r === N.warga) { const dol = m.position.y < -30; s.set(1, 1, dol ? 1.5 : 1.3); }
    if (r === N.zebatka) {
      if (m.geometry.type === 'ExtrudeGeometry') { m.geometry = kolo(10.2, 9, 4); m.parent.position.y = 90; }
      else { const x = m.parent.position.x; if (x === 31.5) s.set(2.1, 1, 2.1); else if (x === 33) s.set(3.1, .9, 3.1); else s.set(1.7, 1.1, 1.7); }
    }
    if (r === N.lancuch) { s.set(1.65, 2.05, 1.7); m.rotation.y = 0; }
    if (r === N.serce && g.radius) s.setScalar(1.05);
    if (r === N.cyna && g.radiusBottom === 1.9) s.set(1.45, 1.1, 1.45);                       // sterczyny narożne
    if (r === N.cyna && g.radius === 2.6) s.setScalar(1.25);
    if (r === N.zar && g.radiusTop) s.set(1.3, 1, 1.3);
    if (r === N.skrzynia && m.position.x < -36) s.set(1.15, 1, 1.15);
    if (r === N.drazek) s.set(1.4, 1, 1.4);
    if (r === N.czern) s.set(1.5, 1, 1);
  },
  zar: (t, i) => ({ zar: (ZAR[t] || [1])[i], faza: i / (t === 'work' ? 8 : 6) }),
});
