// Bryły efektów klasy tesla (prąd jako grube, matowe rury z jasnym rdzeniem). Wymiary w px kadru, zero w kotwicy, y w górę, z do widza.
// scena(rysuj) → { REST, build } dla boss_figures/_mat/bufory.mjs: siatki dopełnione do stałej liczby wierzchołków.
import * as THREE from 'three';
export const PRAD = 1, RDZEN = 2, PRZYGASZONY = 3, STAL = 4, TARCZA = 5, CZERN = 6;
const SLOTY = 40, V = THREE.Vector3, UP = new V(0, 1, 0);
export const los = (z) => { let s = (z * 2654435761) >>> 0 || 1; return () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; }; };
export const v = (x, y, z = 0) => new V(x, y, z);

export function scena(rysuj) {
  const klatka = (name, i) => {
    const S = new Map();
    const add = (g, mat, part) => { const k = `${part}:${mat}`; if (!S.has(k)) S.set(k, { mat, part, g: [] }); S.get(k).g.push(g.index ? g.toNonIndexed() : g); };
    const K = {
      kula: (p, r, mat, part, sk = [1, 1, 1]) => add(new THREE.SphereGeometry(r, 16, 12).scale(...sk).translate(p.x, p.y, p.z), mat, part),
      pret: (a, b, r0, r1, mat, part) => { const d = b.clone().sub(a), l = d.length(); if (l < .01) return; const g = new THREE.CylinderGeometry(r1, r0, l, 12, 1, true);
        g.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(UP, d.normalize())).translate((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2); add(g, mat, part); },
      /** łamana rura z okrągłymi stawami; r – liczba albo funkcja u 0…1 */
      rura: (P, r, mat, part) => { const R = typeof r === 'function' ? r : () => r, n = P.length - 1; P.forEach((p, j) => { K.kula(p, R(j / n), mat, part); if (j) K.pret(P[j - 1], p, R((j - 1) / n), R(j / n), mat, part); }); },
      /** prąd: rura w barwie prądu i jasny rdzeń przed nią (ta sama część – bez linii w środku) */
      prad: (P, r, part, o = {}) => { const R = typeof r === 'function' ? r : () => r, z = o.z ?? 8; K.rura(P, R, o.mat || PRAD, part); if (o.rdzen !== 0) K.rura(P.map((p) => v(p.x, p.y, p.z + z)), (u) => R(u) * (o.rdzen || .32), RDZEN, part); },
      bryla: add,
    };
    rysuj(name, i, K);
    const L = [...S.values()].map(({ mat, part, g }) => { const n = g.reduce((s, q) => s + q.attributes.position.count, 0), pos = new Float32Array(n * 3), nrm = new Float32Array(n * 3); let at = 0;
      for (const q of g) { pos.set(q.attributes.position.array.map((x) => x / 32), at); nrm.set(q.attributes.normal.array, at); at += q.attributes.position.array.length; }
      return { pos, nrm, mat, part }; });
    if (L.length > SLOTY) throw new Error(`za dużo części: ${L.length}`);
    return L;
  };
  // bufory.mjs chce tej samej siatki w spoczynku: spoczynek bierze rozmiary z klatki policzonej jako następna
  const zlap = process.argv.slice(4).map((j) => { const [n, i] = j.split(':'); return klatka(n, +i).map((m) => m.pos.length); });
  const LEN = Array.from({ length: SLOTY }, (_, k) => Math.max(9, ...zlap.map((l) => l[k] || 0)));
  const pelne = (L) => LEN.map((n, k) => { const m = L[k], pos = new Float32Array(n).fill(-99), nrm = new Float32Array(n); if (m) { pos.set(m.pos); nrm.set(m.nrm); }
    return { pos, nrm, idx: null, a: new Float32Array(n / 3 * 4), b: [m ? m.mat : PRAD, m ? m.part : 1, 0, 0] }; });
  return { REST: ['spoczynek', 0], build: (name, i) => ({ L: pelne(name === 'spoczynek' ? [] : klatka(name, i)), q: {} }) };
}

/** zygzak od a do b: n węzłów, wychył ±amp, końce przybite */
export const zygzak = (a, b, n, amp, R) => Array.from({ length: n }, (_, j) => { const u = j / (n - 1), p = a.clone().lerp(b, u), d = b.clone().sub(a).normalize(); if (!j || j === n - 1) return p;
  const w = (j % 2 ? 1 : -1) * amp * (.12 + .88 * R()); p.x += -d.y * w + d.x * (R() - .5) * 15; p.y += d.x * w + d.y * (R() - .5) * 15; return p; });
/** elipsa na posadzce albo obręcz w przestrzeni: środek, promień, obrót (Euler), zakres kąta */
export const luk = (c, r, e, a0 = 0, a1 = Math.PI * 2, n = 48) => { const q = new THREE.Quaternion().setFromEuler(new THREE.Euler(...e)); return Array.from({ length: n + 1 }, (_, j) => { const t = a0 + (a1 - a0) * j / n; return v(Math.cos(t) * r, Math.sin(t) * r).applyQuaternion(q).add(c); }); };
export { THREE };
