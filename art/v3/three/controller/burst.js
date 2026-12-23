// WYBUCH DYREKTYWY: z pola bębna wyskakuje zmięty protokół z pękającą plombą, prostuje się w locie i kładzie na polu gry,
// stempel wbija ukośnie „KONTROLA” (HIT), potem druk rozrywa się na trzy pasy, które lecą na miejsca trzech rozporządzeń.
// Oś w klatkach 60/s. Obrazy: 0…TIMES-1 – taśma, dalej dwie ostre klatki (uderzenie, druk leży).
import * as THREE from 'three';
import { PAL, rng, fbm } from '../transitions/common.js';
import { canvas, ctex, fibre, surfaces, span, smooth, inOut, outCubic, lerp } from '../transitions/office.js';
import { studio } from './shot.js';

const LAND = 22, HIT = 34, REST = 60, END = 88;
const TIMES = [...Array(HIT).keys(), ...Array.from({ length: 13 }, (_, i) => HIT + 1 + i * 2),
  ...Array.from({ length: END - REST }, (_, i) => REST + i)];
const STILLS = [HIT, REST];
const px = (x, y) => new THREE.Vector3((x - 960) / 100, (540 - y) / 100, 0);
const FROM = px(1660, 405), AT = px(701, 596), DOC = { w: 10.2, h: 6.8, rot: 0.045 };     // środek automatu, druk na polu
const SLOTS = [px(243, 617), px(701, 617), px(1159, 617)], SLOT = { w: 4.3, h: 7.5 };      // miejsca trzech druków
const MARK = { w: 7.6, h: 2.75, x: 0.1, y: -0.35, rot: 0.2 };

function docTex(over) {
  const K = 200, w = DOC.w * K, h = DOC.h * K;
  return ctex(canvas(w, h, (x) => {
    x.fillStyle = '#ecd9cd'; x.fillRect(0, 0, w, h); fibre(x, w, h, 0.5, 31, 3);
    const e = x.createRadialGradient(w / 2, h / 2, h * 0.4, w / 2, h / 2, w * 0.62);
    e.addColorStop(0, 'rgba(120,70,60,0)'); e.addColorStop(1, 'rgba(96,48,42,.5)'); x.fillStyle = e; x.fillRect(0, 0, w, h);
    const ink = '#6e1719'; x.strokeStyle = x.fillStyle = ink;
    x.lineWidth = 9; x.strokeRect(38, 38, w - 76, h - 76); x.lineWidth = 3; x.strokeRect(56, 56, w - 112, h - 112);
    x.fillRect(56, 56, w - 112, 118);
    for (let i = 0; i < 26; i++) { x.fillStyle = i % 2 ? '#1b1a1d' : '#d79a1e';                  // pas ostrzegawczy
      const a = 56 + (w - 112) / 26 * i, s = (w - 112) / 26; x.save(); x.beginPath(); x.rect(56, 174, w - 112, 34); x.clip();
      x.beginPath(); x.moveTo(a, 174); x.lineTo(a + s, 174); x.lineTo(a + s - 26, 208); x.lineTo(a - 26, 208); x.fill(); x.restore(); }
    eye(x, w / 2, 112, 74, '#ecd9cd', ink);
    x.fillStyle = '#ecd9cd'; for (const s of [-1, 1]) for (const [y, l] of [[92, 620], [118, 430]])
      x.fillRect(w / 2 + s * (120 + l / 2) - l / 2, y, l, 9);
    for (let c = 0; c < 3; c++) {                                                               // trzy paragrafy
      const x0 = 56 + (w - 112) / 3 * c, cw = (w - 112) / 3;
      x.fillStyle = x.strokeStyle = ink;
      if (c) for (let y = 230; y < h - 70; y += 34) x.fillRect(x0 - 2, y, 4, 18);
      x.font = '150px Doc'; x.textAlign = 'left'; x.fillText(`§ ${c + 1}`, x0 + 46, 390);
      x.fillStyle = '#4a3a3c'; const r = rng(7 + c);
      for (let i = 0; i < 9; i++) { let q = x0 + 48; const y = 470 + i * 62, end = x0 + cw - 60 - (i % 4 === 3 ? 240 : r() * 40);
        while (q < end) { const l = 26 + r() * 88; x.fillRect(q, y, Math.min(l, end - q), 13); q += l + 15; } }
      x.lineWidth = 7; x.strokeRect(x0 + 48, h - 270, 78, 78); x.lineWidth = 14; x.strokeStyle = '#ac1717';
      x.beginPath(); x.moveTo(x0 + 40, h - 278); x.lineTo(x0 + 136, h - 184); x.moveTo(x0 + 140, h - 284); x.lineTo(x0 + 36, h - 186); x.stroke();
      x.strokeStyle = ink; x.lineWidth = 4; x.beginPath(); x.moveTo(x0 + 180, h - 200); x.lineTo(x0 + cw - 60, h - 200); x.stroke();
    }
    if (over) over(x, w, h, K);
  }));
}
/** Oko w trójkącie – godło kontrolera (to samo co symbol 1). */
function eye(x, cx, cy, s, c, iris) {
  x.save(); x.translate(cx, cy); x.fillStyle = c; x.strokeStyle = c; x.lineJoin = 'round'; x.lineWidth = s * 0.12;
  x.beginPath(); x.moveTo(0, -s * 0.72); x.lineTo(s * 0.86, s * 0.6); x.lineTo(-s * 0.86, s * 0.6); x.closePath(); x.stroke();
  x.beginPath(); x.moveTo(-s * 0.46, s * 0.2); x.quadraticCurveTo(0, -s * 0.28, s * 0.46, s * 0.2);
  x.quadraticCurveTo(0, s * 0.6, -s * 0.46, s * 0.2); x.fill();
  x.fillStyle = iris; x.beginPath(); x.arc(0, s * 0.17, s * 0.15, 0, 7); x.fill(); x.restore();
}
/** Odcisk: podwójna rama, napis, wżery i niedobity tusz. */
function markCanvas(text) {
  const w = 1520, h = 550;
  return canvas(w, h, (x) => {
    x.strokeStyle = x.fillStyle = '#c21414'; x.lineJoin = 'miter'; x.lineWidth = 26; x.strokeRect(26, 26, w - 52, h - 52);
    x.lineWidth = 8; x.strokeRect(58, 58, w - 116, h - 116);
    x.textAlign = 'center'; x.textBaseline = 'alphabetic'; let p = 380; do { x.font = `${p}px Doc`; p -= 6; } while (x.measureText(text).width > w - 200);
    const m = x.measureText(text), y = h / 2 + (m.actualBoundingBoxAscent - m.actualBoundingBoxDescent) / 2;
    x.lineWidth = 16; x.lineJoin = 'round'; x.strokeText(text, w / 2, y); x.fillText(text, w / 2, y);
    const n = 512, a = fbm(n, 5, 48, 3), b = fbm(n, 8, 5, 4), im = x.getImageData(0, 0, w, h);
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) { const k = (j % n) * n + (i % n);
      const v = 1 - Math.max(0, Math.min(1, (a[k] * 0.6 + b[k] * 0.55 - 0.63) * 9)); im.data[(j * w + i) * 4 + 3] *= v; }
    x.putImageData(im, 0, 0);
  });
}

export async function make(_kind, stampText) {
  const S = studio({}), { scene } = S, { std } = surfaces(), r = rng(12);
  const paper = (map, o = {}) => new THREE.MeshStandardMaterial({ map, color: 0xf2e6da, roughness: 0.92, metalness: 0,
    envMapIntensity: 0.45, side: THREE.DoubleSide, flatShading: true, ...o });
  const mark = markCanvas(stampText);
  const clean = docTex(), stamped = docTex((x, w, h, K) => { x.save(); x.translate(w / 2 + MARK.x * K, h / 2 - MARK.y * K);
    x.rotate(-MARK.rot); const q = rng(19); x.fillStyle = '#ac1717';
    for (let i = 0; i < 130; i++) { const a = q() * 6.283, e = 1 + q() ** 2 * 0.8, s = q() ** 3 * 13 + 2;   // rozbryzg tuszu
      x.beginPath(); x.ellipse(Math.cos(a) * MARK.w * K * 0.54 * e, Math.sin(a) * MARK.h * K * 0.6 * e, s * (1 + q() * 2), s, a, 0, 7); x.fill(); }
    x.globalCompositeOperation = 'multiply'; x.drawImage(mark, -MARK.w * K / 2, -MARK.h * K / 2, MARK.w * K, MARK.h * K); x.restore(); });

  // --- druk: trzy pasy o poszarpanych brzegach, na co dzień złożone w całość
  const doc = new THREE.Group(); scene.add(doc);
  const NX = 26, NY = 60, N1 = fbm(128, 3, 4, 4), N2 = fbm(128, 9, 5, 4), N3 = fbm(128, 21, 7, 3), J = fbm(256, 33, 24, 4);
  const at = (n, u, v) => n[(Math.floor(v * 127) % 128) * 128 + Math.floor(u * 127)] - 0.5;
  const cut = (k, v, j) => k === 0 ? 0 : k === 3 ? 1 : k / 3 + (J[(Math.floor(v * 255)) * 256 + k * 60] - 0.5) * 0.05
    + (j ? (J[(Math.floor(v * 255)) * 256 + k * 60 + 20] - 0.35) * 0.035 * j : 0);
  const bump = ctex(canvas(1024, 1024, (x) => { const n = 512, a = fbm(n, 61, 5, 5), im = x.createImageData(n, n);
    for (let i = 0; i < n * n; i++) { const v = Math.abs(a[i] - 0.5) * 6 * 255; im.data[i * 4] = im.data[i * 4 + 1] = im.data[i * 4 + 2] = v; im.data[i * 4 + 3] = 255; }
    const c = canvas(n, n, (g) => g.putImageData(im, 0, 0)); x.drawImage(c, 0, 0, 1024, 1024); }), false);
  const face = paper(clean, { bumpMap: bump, bumpScale: 1.6 }), torn = paper(null, { color: 0xfff4ea });
  const strips = [];
  for (let k = 0; k < 3; k++) for (const under of [0, 1]) {
    const g = new THREE.PlaneGeometry(1, 1, NX, NY), uv = g.attributes.uv, st = [];
    for (let i = 0; i < uv.count; i++) { const s = uv.getX(i), v = uv.getY(i);
      const u = lerp(cut(k, v, -under), cut(k + 1, v, under), s); st.push([u, v, s]); uv.setXY(i, u, v); }
    const m = new THREE.Mesh(g, under ? torn : face); m.castShadow = m.receiveShadow = true; m.frustumCulled = false;
    const box = new THREE.Group(); box.add(m); doc.add(box); strips.push({ k, under, g, st, box });
  }
  function shape(c, rip) {                                  // c – zmięcie 0..1, rip – rozdarcie 0..1
    for (const { k, under, g, st, box } of strips) {
      const p = g.attributes.position, mid = (k - 1) / 3 * DOC.w;
      for (let i = 0; i < p.count; i++) {
        const [u, v, s] = st[i], a = at(N1, u, v), b = at(N2, u, v), d = at(N3, u, v);
        const th = u * 8.2 + a * 5, ph = v * 3.1 + b * 3, R = 1.75 * (1 + d * 1.1);
        const fx = (u - 0.5) * DOC.w, fy = (v - 0.5) * DOC.h, cz = Math.abs(a) * 5 * c;
        const open = smooth(span(rip * 1.7 - (1 - v), 0, 0.7)), edge = k === 0 ? s : k === 2 ? 1 - s : Math.abs(s - 0.5) * 2;
        p.setXYZ(i, lerp(fx, Math.sin(th) * Math.sin(ph) * R, c) + (k - 1) * open * 0.9 - (rip > 0 ? mid * smooth(rip) : 0),
          lerp(fy, Math.cos(ph) * R, c), lerp(cz + d * 0.10, Math.cos(th) * Math.sin(ph) * R, c)
            + open * edge ** 3 * 1.1 * (1 - smooth(span(rip, 0.55, 1))) - under * 0.014);
      }
      p.needsUpdate = true; g.computeVertexNormals();
      box.userData = { mid };
    }
  }

  // --- plomba na druku (pęka przy wybuchu), odłamki, strzępy, kurz
  const wax = new THREE.MeshStandardMaterial({ color: 0xb01414, roughness: 0.3, emissive: 0x3c0404, flatShading: true });
  const stone = new THREE.MeshStandardMaterial({ color: 0x4b4a5a, roughness: 0.9, flatShading: true });
  const scrapMat = paper(null, { color: 0xeadbd0 });
  const swarm = (n, geo, mat, born, make_) => { const m = new THREE.InstancedMesh(geo, mat, n); m.castShadow = true; m.frustumCulled = false;
    scene.add(m); return { m, born, p: [...Array(n)].map(() => ({ ...make_(),
      k: new THREE.Vector3(0.45 + r() * 1.1, 0.45 + r() * 1.1, geo === bit ? 1 : 0.3 + r() * 0.5) })) }; };
  const dir = (min, max, up = 0, bias = 0) => { const a = r() * 6.283, s = lerp(min, max, r());
    return new THREE.Vector3(Math.cos(a) * s - bias, Math.sin(a) * s + up, (r() * 0.8 + 0.1) * s); };
  const spin = () => new THREE.Vector3(r() - 0.5, r() - 0.5, r() - 0.5).multiplyScalar(26);
  const bit = new THREE.PlaneGeometry(0.42, 0.3, 2, 2); bit.attributes.position.setXYZ(0, -0.1, 0.17, 0.12); bit.attributes.position.setX(5, 0.13); bit.attributes.position.setX(3, -0.26); bit.attributes.position.setZ(8, 0.1);
  bit.computeVertexNormals();
  const sets = [
    swarm(70, bit, scrapMat, 0, () => ({ p: FROM.clone(), v: dir(4, 20, 3, 5), w: spin(), s: 0.5 + r() * 1.3, g: 14, d: 2.2 })),
    swarm(46, new THREE.IcosahedronGeometry(0.15, 0), wax, 0, () => ({ p: FROM.clone(), v: dir(6, 22, 3, 3), w: spin(), s: 0.4 + r() ** 2 * 1.9, g: 32, d: 0.8 })),
    swarm(26, new THREE.IcosahedronGeometry(0.14, 0), stone, 0, () => ({ p: FROM.clone(), v: dir(5, 15, 3), w: spin(), s: 0.4 + r() * 1.2, g: 36, d: 0.5 })),
    swarm(60, new THREE.SphereGeometry(0.08, 8, 6), wax.clone(), HIT, () => { const a = r() * 6.283, s = 8 + r() * 20;
      return { p: AT.clone().add(new THREE.Vector3(Math.cos(a) * 3.8, Math.sin(a) * 1.5, 0.2)), v: new THREE.Vector3(Math.cos(a) * s, Math.sin(a) * s + 3, 4 + r() * 12),
        w: spin(), s: 0.4 + r() ** 2 * 1.8, g: 60, d: 0.6 }; }),
    swarm(64, bit, scrapMat, REST + 2, () => { const k = r() < 0.5 ? -1 : 1, y = (r() - 0.5) * 6.4;
      return { p: AT.clone().add(new THREE.Vector3(k * DOC.w / 6, y, 0.2)), v: new THREE.Vector3((r() - 0.5) * 12, 2 + r() * 8, 3 + r() * 8), w: spin(),
        s: 0.25 + r() * 0.7, g: 22, d: 2.4, lag: (3.2 - y) * 1.6 }; }),
  ];
  function fly(f) {
    const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler();
    for (const { m, born, p } of sets) { p.forEach((o, i) => {
      const t = (f - born - (o.lag || 0)) / 60, on = t > 0 && t < 0.9 ? o.s * Math.min(1, (0.9 - t) * 6) : 0, k = (1 - Math.exp(-o.d * t)) / o.d;
      E.set(o.w.x * t, o.w.y * t, o.w.z * t);
      m.setMatrixAt(i, M.compose(new THREE.Vector3(o.p.x + o.v.x * k, o.p.y + o.v.y * k - o.g * t * t / 2, Math.max(-0.9, o.p.z + o.v.z * k - 6 * t * t)),
        Q.setFromEuler(E), new THREE.Vector3(on * o.k.x, on * o.k.y, on * o.k.z))); }); m.instanceMatrix.needsUpdate = true; }
  }
  const puffTex = [1, 2, 3].map((k) => ctex(canvas(256, 256, (x) => { const a = fbm(256, 70 + k, 4, 5), im = x.createImageData(256, 256);
    for (let j = 0; j < 256; j++) for (let i = 0; i < 256; i++) { const d = Math.hypot(i - 128, j - 128) / 128, q = (j * 256 + i) * 4;
      im.data[q] = im.data[q + 1] = im.data[q + 2] = 255; im.data[q + 3] = 255 * Math.max(0, Math.min(1, (1 - d) * 1.7 * (a[j * 256 + i] * 2.2 - 0.55))); }
    x.putImageData(im, 0, 0); })));
  const puffs = [...Array(44)].map((_, i) => {
    const hit = i >= 20, a = r() * 6.283, s = hit ? 3 + r() * 5 : 2 + r() * 7;
    const m = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: puffTex[i % 3], transparent: true, depthWrite: false,
      color: hit ? 0x9a8580 : i % 3 ? 0x7d6a6c : 0x8e3434 })); scene.add(m);
    return { m, born: hit ? HIT : 0, p: hit ? AT.clone().add(new THREE.Vector3(Math.cos(a) * 4.7, Math.sin(a) * 3.1, -0.5)) : FROM.clone().setZ(0.5),
      v: new THREE.Vector3(Math.cos(a) * s - (hit ? 0 : 3), Math.sin(a) * s + 1, 0), s: 1.4 + r() * 2.2, rot: r() * 6, life: 0.4 + r() * 0.35, o: hit ? 0.42 : 0.6 };
  });

  // --- stempel (jak w przejściu `stamp`): żelazna podstawa, guma z tuszem, drewniany trzonek
  const tool = new THREE.Group(); scene.add(tool);
  const wood = std([0.3, 0.1, 0.09], [2, 0.6], { rust: 0.6, rustCol: [0.2, 0.05, 0.06], metalness: 0.05, bumpScale: 1.4 }); wood.roughness = 0.55;
  const iron = std([0.34, 0.33, 0.42], 0.25, { rust: 0.35 }), dark = std([0.16, 0.155, 0.19], 0.25, { rust: 0.25 });
  const rbox = (w, h, d, q, bv) => { const s = new THREE.Shape(), a = w / 2 - q, b = h / 2 - q; s.absarc(a, b, q, 0, 1.5708); s.absarc(-a, b, q, 1.5708, 3.1416);
    s.absarc(-a, -b, q, 3.1416, 4.7124); s.absarc(a, -b, q, 4.7124, 6.2832);
    return new THREE.ExtrudeGeometry(s, { depth: d, bevelThickness: bv, bevelSize: bv, bevelSegments: 4, curveSegments: 10 }); };
  const part = (geo, mat, z, turn) => { const m = new THREE.Mesh(geo, mat); m.position.z = z; if (turn) m.rotation.x = Math.PI / 2;
    m.castShadow = m.receiveShadow = true; tool.add(m); };
  part(rbox(MARK.w, MARK.h, 0.25, 0.2, 0.04), new THREE.MeshStandardMaterial({ color: 0xac1717, roughness: 0.25, emissive: 0x4a0505 }), 0.05);
  part(rbox(MARK.w + 0.3, MARK.h + 0.3, 0.8, 0.4, 0.1), dark, 0.4); part(rbox(MARK.w - 0.8, MARK.h - 0.5, 0.35, 0.4, 0.15), iron, 1.35);
  const prof = [[0, 1.7], [1.1, 1.7], [1.15, 1.95], [0.85, 2.2], [0.62, 2.6], [0.5, 3.1], [0.52, 3.6], [0.8, 4.2], [0.98, 4.7], [0.88, 5.2], [0.55, 5.5], [0, 5.65]]
    .map((p) => new THREE.Vector2(...p));
  part(new THREE.LatheGeometry(prof.slice(0, 4), 40), iron, 0, true);
  part(new THREE.LatheGeometry(new THREE.CatmullRomCurve3(prof.slice(3).map((p) => new THREE.Vector3(p.x, p.y, 0))).getPoints(48)
    .map((p) => new THREE.Vector2(Math.max(0, p.x), p.y)), 40), wood, 0, true);

  function pose(f) {
    const u = span(f, 0, LAND), e = outCubic(u), rip = span(f, REST, END - 1), go = inOut(span(rip, 0.28, 1));
    const jolt = f >= HIT ? Math.exp(-(f - HIT) / 3) * Math.cos((f - HIT) * 0.9) : 0;
    shape(1 - smooth(span(u, 0.12, 0.98)), rip);
    doc.position.lerpVectors(FROM, AT, inOut(Math.pow(u, 0.8))); doc.position.z += Math.sin(Math.PI * Math.pow(u, 0.75)) * 4.6 - Math.max(0, jolt) * 0.35;
    doc.position.y += Math.sin(Math.PI * u) * 1.1;
    doc.scale.setScalar(lerp(0.22, 1, e));
    doc.rotation.set((1 - e) * 3.4, (1 - e) * -4.2, DOC.rot * (1 - go) + (1 - e) * 2.2 + jolt * 0.012);
    face.map = f >= HIT ? stamped : clean;
    for (const { k, box } of strips) {
      if (rip <= 0) { box.position.set(0, 0, 0); box.rotation.set(0, 0, 0); box.scale.setScalar(1); continue; }
      const back = smooth(rip), mid = (k - 1) / 3 * DOC.w * back, to = SLOTS[k].clone().sub(AT);   // środek pasa jest już w zerze
      box.position.set(lerp(mid, to.x - (k - 1) * 0.9, go), to.y * go, Math.sin(Math.PI * rip) * (1.6 + (k === 1 ? 0.8 : 0)));
      box.rotation.set(Math.sin(Math.PI * rip) * 0.25, Math.sin(Math.PI * go) * 0.55 * (k === 1 ? 0.4 : k - 1), Math.sin(Math.PI * rip) * [0.16, -0.05, -0.18][k]);
      box.scale.set(lerp(1, SLOT.w / (DOC.w / 3), go), lerp(1, SLOT.h / DOC.h, go), 1);
    }
    const fall = Math.pow(span(f, 21, HIT), 2.2), lift = Math.pow(span(f, HIT + 2, HIT + 12), 1.4), hi = f < HIT ? 1 - fall : lift;
    tool.visible = f > 21 && f < HIT + 12;
    tool.position.set(AT.x + MARK.x + hi * (f < HIT ? 2 : 1), AT.y + MARK.y - hi * (f < HIT ? 8 : 13), 0.1 + hi * (f < HIT ? 8 : 5)); tool.rotation.set(hi * -0.4, hi * 0.6, MARK.rot + DOC.rot + hi * 0.5);
    for (const q of puffs) { const t = (f - q.born) / 60, k = (1 - Math.exp(-4 * t)) / 4, a = t / q.life; q.m.visible = t > 0 && a < 1; if (!q.m.visible) continue;
      q.m.position.copy(q.p).addScaledVector(q.v, k); q.m.scale.setScalar(q.s * (0.5 + outCubic(a) * 1.7)); q.m.rotation.z = q.rot + t; q.m.material.opacity = q.o * (1 - a) ** 1.4; }
    fly(f);
  }
  const fast = (f) => f > HIT && f < REST;
  return { frames: TIMES.length + STILLS.length, render(i, n) {
    const still = i >= TIMES.length, f = still ? STILLS[i - TIMES.length] : TIMES[i];
    return S.render(pose, f, n || (fast(f) ? 18 : 24), { still, scale: still ? 2 : f > HIT ? 1.5 : 1 }); } };
}
