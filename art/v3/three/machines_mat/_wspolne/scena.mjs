// Stara scena pułapki (roj_25_12/trap_v3_<id>/scene.js, bez zmian) → części `L` w układzie figur bossów, żeby dało się użyć
// boss_figures/_mat/ (bufory.mjs, mat.js, czesci.mjs). Scena woła renderer przeglądarki; tu podstawiony jest atrapą, która
// zapamiętuje scenę i kamerę z pierwszego `render()`. Instrukcja: ../README.md.
//   export const { build, REST } = await maszyna(new URL('…/scene.js', import.meta.url), { klatka, mat, zaokraglij, zmien, zar, kadr });
//   klatka(api, tasma, i)  uruchamia rysowanie klatki tak jak render.mjs maszyny; api = eksporty scene.js + window
//   przebieg               ile pierwszych `render()` pominąć (np. 1, gdy scena najpierw rysuje mapę cienia)
//   mat(mesh)              numer materiału (liczba > 0) albo 0 = pomiń część
//   zaokraglij             { promień: [materiały] } – pudełka (BoxGeometry) dostają miękkie krawędzie
//   zmien(mesh, mat, t, i) opcjonalnie: własna poprawka części (skala, położenie); zwraca false = część znika
//   przed()                opcjonalnie: przygotowanie przed wczytaniem scene.js (np. globalThis.location)
//   zar(tasma, i)          opcjonalnie: { zar, faza } klatki (siła żaru, faza płomienia) → mat.json "zar"
//   kadr                   [stopy x, stopy y] w px taśmy, takie same jak w mat.json; taśma ma 240×240
import { registerHooks } from 'node:module';
const ATRAPA = new URL('./three_atrapa.mjs', import.meta.url).href;
registerHooks({ resolve: (s, c, next) => (s === 'three' && /\/roj_25_12\//.test(c.parentURL || '') ? { url: ATRAPA, shortCircuit: true } : next(s, c)) });
const THREE = await import('three');
const PX = 240, J = 32;
const el = () => ({ style: {}, append() {}, appendChild() {}, toDataURL: () => ',', getContext: () => new Proxy({}, { get: (t, k) => (k in t ? t[k] : () => ({ data: [] })), set: (t, k, v) => ((t[k] = v), true) }) });
globalThis.window ??= globalThis; globalThis.document ??= { createElement: el, body: el() };

/** BoxGeometry → ta sama bryła z krawędziami o promieniu r. */
async function zaokraglacz() {
  const { RoundedBoxGeometry } = await import(new URL('examples/jsm/geometries/RoundedBoxGeometry.js', 'file://' + process.env.THREE_DIR + '/').href);
  return (g, r) => { const p = g.parameters, R = Math.min(r, Math.min(p.width, p.height, p.depth) * .48); g.computeBoundingBox(); const c = g.boundingBox.getCenter(new THREE.Vector3()), n = new RoundedBoxGeometry(p.width, p.height, p.depth, 4, R); n.translate(c.x, c.y, c.z); return n; };
}

export async function maszyna(url, o) {
  const api = { ...(o.przed?.(), await import(url.href)), window: globalThis, ...(globalThis.api || {}) }, okragle = o.zaokraglij ? await zaokraglacz() : null;
  const [AX, AY] = o.kadr, memo = new Map(), spis = new Map();             // spis: klucz części → { nr, wzór } wspólny dla wszystkich klatek
  async function klatka(tasma, i) {
    const id = `${tasma}:${i}`; if (memo.has(id)) return memo.get(id);
    globalThis.__zlap = null; globalThis.__pomin = o.przebieg || 0;
    try { await o.klatka(api, tasma, i); } catch (e) { if (!globalThis.__zlap) throw e; }   // po złapaniu sceny reszta (canvas, piksele) nie ma znaczenia
    const [sc, cam] = globalThis.__zlap; sc.updateMatrixWorld(true); cam.updateMatrixWorld(true); cam.updateProjectionMatrix();
    const licz = {}, out = new Map(), s = PX * cam.zoom / (cam.right - cam.left) / J, v = new THREE.Vector3(), nm = new THREE.Matrix3(), mv = new THREE.Matrix4();
    sc.traverse((m) => {
      if (!m.isMesh) return; const mt = o.mat(m, tasma, i); if (!mt) return;
      if (o.zmien && o.zmien(m, mt, tasma, i) === false) return; m.updateMatrixWorld(true);
      let g = m.geometry; for (const [r, l] of Object.entries(o.zaokraglij || {})) if (l.includes(mt) && g.type === 'BoxGeometry') { g = okragle(g, +r); break; }
      if (!g.attributes.normal) g.computeVertexNormals();
      const P = g.attributes.position, N = g.attributes.normal, n = P.count, k0 = `${mt}:${n}`, k = `${k0}:${(licz[k0] = (licz[k0] || 0) + 1)}`;
      const pos = new Float32Array(n * 3), nrm = new Float32Array(n * 3); mv.multiplyMatrices(cam.matrixWorldInverse, m.matrixWorld); nm.getNormalMatrix(mv);
      for (let q = 0; q < n; q++) {
        v.fromBufferAttribute(P, q).applyMatrix4(mv); const z = v.z * s; v.applyMatrix4(cam.projectionMatrix);
        pos[q * 3] = ((v.x + 1) * PX / 2 - AX) / J; pos[q * 3 + 1] = (AY - (1 - v.y) * PX / 2) / J; pos[q * 3 + 2] = z;
        v.fromBufferAttribute(N, q).applyMatrix3(nm).normalize(); nrm[q * 3] = v.x; nrm[q * 3 + 1] = v.y; nrm[q * 3 + 2] = v.z;
      }
      const idx = g.index ? Array.from(g.index.array) : undefined; if (!spis.has(k)) spis.set(k, { nr: spis.size + 1, n, mt, idx, pos, nrm });
      out.set(k, { pos, nrm, idx, a: new Float32Array(n * 4), b: [mt, spis.get(k).nr] });
    });
    memo.set(id, out); return out;
  }
  // głębia: środek sceny w zerze, żeby progi cienia i konturu znaczyły to samo co u bossów
  await klatka('idle', 0); const z0 = (() => { let a = 1e9, b = -1e9; for (const m of memo.get('idle:0').values()) for (let q = 2; q < m.pos.length; q += 3) { a = Math.min(a, m.pos[q]); b = Math.max(b, m.pos[q]); } return (a + b) / 2; })();
  for (const [t, n] of Object.entries(o.tasmy || { idle: 6, work: 8 })) for (let i = 0; i < n; i++) await klatka(t, i);   // pełny spis części przed pierwszym użyciem
  const przesun = (p) => { const r = p.slice(); for (let q = 2; q < r.length; q += 3) r[q] -= z0; return r; };
  /** Lista ma w każdej klatce te same części w tej samej kolejności; część nieobecna jest ściągnięta do punktu. */
  function build(tasma, i) {
    const K = memo.get(`${tasma}:${i}`), rest = tasma === 'spoczynek';
    const L = [...spis].map(([k, S]) => { const m = K.get(k); return m ? { ...m, pos: przesun(m.pos) } : rest ? { pos: przesun(S.pos), nrm: S.nrm, idx: S.idx, a: new Float32Array(S.n * 4), b: [S.mt, S.nr] } : { pos: new Float32Array(S.n * 3).fill(-99), nrm: S.nrm, idx: S.idx, a: new Float32Array(S.n * 4), b: [S.mt, S.nr] }; });
    return { L, q: o.zar ? o.zar(tasma, i) : {} };
  }
  memo.set('spoczynek:0', memo.get('idle:0'));
  return { build, REST: ['spoczynek', 0] };
}
