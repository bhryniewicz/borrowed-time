// Aparat zmiany bohatera. Stara ilustracja leży w z = 0 (19,2 × 10,8) i bywa pocięta na kawałki; nowa jest płaszczyzną
// za nią, zawsze 1:1 z ekranem. Każda klatka = trzy obrazy:
//   rgb  – przedmioty 3D (ilustracje czarne), dodawane do reszty;
//   mask – R: ile widać starej ilustracji × światło, B: ile widać nowej × cień;
//   ids  – numer kawałka starej ilustracji w pikselu (bez wygładzania); jego ruch (macierz piksel → ilustracja)
//          idzie do danych, więc w grze na odłamkach leży prawdziwa, ostra ilustracja.
import * as THREE from 'three';
import { W, H, rng, makeRenderer, accumulate, toPng, FOV, CAM_Z, VIEW_W, VIEW_H } from '../transitions/common.js';
import { canvas, span, lerp } from '../transitions/office.js';

export const FRAMES = 49;                 // 60 kl./s → 0,82 s
const OPEN = 0.1, SHUT = 0.7;             // migawka (część klatki)
export const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);
export { CAM_Z };

/** Materiał przebiegu maski: `chan` = (1,0,0) stara, (0,0,1) nowa; uK – siła światła, uN – normalizacja. */
function maskMat(chan, side) {
  const u = { uK: { value: 1 }, uN: { value: 1 } };
  const m = new THREE.MeshLambertMaterial({ color: 0xffffff, side });
  m.onBeforeCompile = (s) => {
    Object.assign(s.uniforms, u);
    s.fragmentShader = s.fragmentShader.replace('void main() {', 'uniform float uK,uN;\nvoid main() {')
      .replace('#include <opaque_fragment>', `float lit = pow(clamp(dot(outgoingLight, vec3(.3333)) * uN, 0., 1.), .6);
        gl_FragColor = vec4(${chan} * mix(1., lit, uK), 1.);`)
      .replace('#include <tonemapping_fragment>', '').replace('#include <colorspace_fragment>', '');
  };
  m.customProgramCacheKey = () => chan;
  m.u = u;
  return m;
}

export function rig({ exposure = 1.1, keyPos = [-7, 11, 13], keyInt = 4, domeInt = 1.8, keyCol = 0xf2e2dc,
  domeCol = 0x9c92b4, behind = -1.2, shine = 0.14 }) {
  const renderer = makeRenderer();
  renderer.setClearColor(0, 1);
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.toneMappingExposure = exposure;
  const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(FOV, W / H, 0.25, 90);
  cam.position.set(0, 0, CAM_Z);
  const mk = (c, i) => { const l = new THREE.DirectionalLight(c, i); l.castShadow = true;
    l.shadow.mapSize.set(1536, 1536); const s = l.shadow.camera; s.left = s.bottom = -14; s.right = s.top = 14;
    s.near = 1; s.far = 60; l.shadow.bias = -0.0008; l.shadow.normalBias = 0.04; scene.add(l, l.target); return l; };
  const key = mk(keyCol, keyInt), dome = mk(domeCol, domeInt), points = [];
  const point = (c, i, d, p, decay = 1.8) => { const l = new THREE.PointLight(c, i, d, decay); l.position.set(...p);
    scene.add(l); points.push(l); return l; };

  const black = new THREE.MeshBasicMaterial({ color: 0, side: THREE.DoubleSide });
  const page = new THREE.Mesh(new THREE.PlaneGeometry(60, 40), black);
  page.position.z = behind; page.receiveShadow = true; scene.add(page);
  const newMat = maskMat('vec3(0.,0.,1.)', THREE.FrontSide), oldMat = maskMat('vec3(1.,0.,0.)', THREE.FrontSide);
  // połysk kawałków starej ilustracji (szkliwo) – w spoczynku zero
  const gloss = new THREE.MeshPhysicalMaterial({ color: 0, roughness: 0.62, specularIntensity: 0, envMapIntensity: 0 });
  const pieces = [];                      // { mesh (front), node, rest (odwrotność spoczynku) }

  /** Kawałek starej ilustracji: `pts` – wielokąt w układzie ekranu, `side` – materiał grubości. */
  function piece(pts, th, side) {
    const c = pts.reduce((a, p) => a.add(V(p[0], p[1])), V(0, 0)).divideScalar(pts.length);
    const s = new THREE.Shape(pts.map((p) => new THREE.Vector2(p[0] - c.x, p[1] - c.y)));
    const node = new THREE.Group(); node.position.copy(c); scene.add(node);
    const mesh = new THREE.Mesh(new THREE.ShapeGeometry(s), gloss);
    mesh.castShadow = false; mesh.receiveShadow = true;
    const g = new THREE.ExtrudeGeometry(s, { depth: th, bevelEnabled: false });
    g.translate(0, 0, -th - 0.004);
    const body = new THREE.Mesh(g, side); body.castShadow = body.receiveShadow = true;
    node.add(mesh, body);
    const o = { mesh, body, node, c, id: pieces.length + 1 };
    mesh.userData.id = o.id; pieces.push(o);
    return o;
  }
  /** Całość w spoczynku (bez szczelin i grubości) albo rozbita. */
  const whole = new THREE.Mesh(new THREE.PlaneGeometry(VIEW_W * 1.3, VIEW_H * 1.3), gloss);
  whole.userData.id = 255; whole.receiveShadow = true; scene.add(whole);

  const state = { oldLit: 0, newLit: 0, whole: true, focus: V(0, 0, 0) };
  let pose = () => {};
  const swap = (fn) => { const undo = [];
    scene.traverse((m) => { if (!m.isMesh && !m.isSprite && !m.isPoints) return;
      const n = fn(m); undo.push([m, m.material, m.visible]);
      if (n === null) m.visible = false; else m.material = n; });
    return () => undo.forEach(([m, a, v]) => { m.material = a; m.visible = v; }); };
  const holds = new Map();
  const hold = (m) => { if (!holds.has(m)) holds.set(m, new THREE.MeshBasicMaterial({ color: 0, side: m.side,
    transparent: m.transparent, map: m.transparent ? m.map : null, depthWrite: m.depthWrite }));
    const h = holds.get(m); h.opacity = m.opacity; return h; };

  function hom(node, c) {
    node.updateMatrixWorld(true); cam.updateMatrixWorld();
    const M = new THREE.Matrix4().multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse)
      .multiply(node.matrixWorld).multiply(new THREE.Matrix4().makeTranslation(-c.x, -c.y, 0)).elements;
    const col = (k) => V(M[k * 4], M[k * 4 + 1], M[k * 4 + 3]);
    const A = col(0).multiplyScalar(VIEW_W), B = col(1).multiplyScalar(-VIEW_H);
    const C = col(3).addScaledVector(col(0), -VIEW_W / 2).addScaledVector(col(1), VIEW_H / 2);
    const P = new THREE.Matrix3().set(A.x, B.x, C.x, A.y, B.y, C.y, A.z, B.z, C.z);
    const e = new THREE.Matrix3().set(0.5, 0, 0.5, 0, -0.5, 0.5, 0, 0, 1).multiply(P);
    if (Math.abs(e.determinant()) < 1e-9) return [1, 0, 0, 0, 1, 0, 0, 0, 1];
    const v = e.invert().elements, k = Math.max(...v.map(Math.abs));
    return [...v].map((q) => q / k);
  }
  const at = (t) => { cam.clearViewOffset(); pose(t); whole.visible = state.whole;
    for (const p of pieces) p.node.visible = !state.whole && p.node.position.z < CAM_Z - 0.3 && !p.gone; };
  const homs = [];
  const idRT = new THREE.WebGLRenderTarget(W, H, { samples: 0 });
  const idMats = [...Array(256).keys()].map((i) => new THREE.MeshBasicMaterial({ color: new THREE.Color(i / 255, 0, 0),
    side: THREE.FrontSide }));

  function render(f, n) {
    const r1 = rng(100 + f);
    // macierze kawałków na początku i końcu migawki
    for (const t of [f + OPEN, f + SHUT]) { at(t);
      homs.push(pieces.length ? pieces.map((p) => (state.whole ? [1, 0, 0, 0, 1, 0, 0, 0, 1] : hom(p.node, p.c)))
        : [[1, 0, 0, 0, 1, 0, 0, 0, 1]]); }
    at(f + (OPEN + SHUT) / 2);
    let undo = swap((m) => (m.userData.add ? null : m.userData.id ? idMats[m.userData.id] : m === page ? black
      : hold(m.material)));
    renderer.setRenderTarget(idRT); renderer.render(scene, cam);
    const px = new Uint8Array(W * H * 4); renderer.readRenderTargetPixels(idRT, 0, 0, W, H, px);
    renderer.setRenderTarget(null); undo();
    const shoot = (r, i, m) => {
      at(f + OPEN + (SHUT - OPEN) * (i + r()) / m);
      const j = () => (r() - 0.5);
      key.position.set(keyPos[0] + j() * 3.5, keyPos[1] + j() * 3.5, keyPos[2] + j() * 3.5);
      const an = (i + r()) / m * 6.283 * 3, el = 0.3 + r() * 0.9;
      dome.position.set(Math.cos(an) * 14 * Math.cos(el), Math.sin(an) * 14 * Math.cos(el), 14 * Math.sin(el) + 3);
      gloss.specularIntensity = state.whole ? 0 : state.oldLit * shine; gloss.envMapIntensity = state.whole ? 0 : 0.35;
      const cz = (l) => l.intensity * l.position.z / l.position.length();
      const nn = Math.PI / (cz(key) * keyLum + cz(dome) * domeLum);
      for (const x of [newMat, oldMat]) x.u.uN.value = nn;
      newMat.u.uK.value = state.newLit; oldMat.u.uK.value = state.oldLit;
      cam.setViewOffset(W, H, j(), j(), W, H);
    };
    const lum = (c) => (c.r + c.g + c.b) / 3, keyLum = lum(key.color), domeLum = lum(dome.color);
    let r = rng(100 + f);
    const a = accumulate(renderer, n, (i, m) => { shoot(r, i, m); renderer.render(scene, cam); });
    r = rng(100 + f);
    const b = accumulate(renderer, n, (i, m) => { shoot(r, i, m);
      undo = swap((q) => (q.userData.add ? null : q.userData.id ? oldMat : q === page ? newMat : hold(q.material)));
      const vis = points.map((l) => l.visible); points.forEach((l) => { l.visible = false; });
      renderer.render(scene, cam);
      points.forEach((l, k) => { l.visible = vis[k]; }); undo(); });
    return { rgb: toPng(a, (x, y, z) => [x, y, z]), mask: toPng(b, (x, y, z) => [x, 0, z]),
      ids: toPng({ sum: px, w: W, h: H }, (x) => [x, x, x]) };
  }
  return { renderer, scene, cam, key, dome, point, pieces, piece, whole, page, state,
    api(fn) { pose = fn; return { frames: FRAMES, render: (f, s) => render(f, s || 20),
      data: () => ({ pieces: Math.max(1, pieces.length), homs }) }; } };
}

// --- pękanie: komórki Woronoja z poszarpanymi, wspólnymi krawędziami
export function voronoi(seeds, bx = 9.7, by = 5.5) {
  return seeds.map((s, i) => {
    let poly = [[-bx, -by], [bx, -by], [bx, by], [-bx, by]];
    seeds.forEach((q, j) => { if (i === j || !poly.length) return;
      const nx = q[0] - s[0], ny = q[1] - s[1], d = (q[0] ** 2 + q[1] ** 2 - s[0] ** 2 - s[1] ** 2) / 2, o = [];
      for (let k = 0; k < poly.length; k++) { const a = poly[k], b = poly[(k + 1) % poly.length];
        const da = a[0] * nx + a[1] * ny - d, db = b[0] * nx + b[1] * ny - d;
        if (da <= 0) o.push(a);
        if (da * db < 0) { const t = da / (da - db); o.push([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]); } }
      poly = o; });
    return poly.filter((p, k) => { const q = poly[(k + 1) % poly.length]; return Math.hypot(p[0] - q[0], p[1] - q[1]) > 1e-3; });
  }).filter((p) => p.length > 2);
}
export function jag(poly, amp, bx = 9.7, by = 5.5) {
  const out = [], key = (p) => `${Math.round(p[0] * 50)},${Math.round(p[1] * 50)}`;
  poly.forEach((a, k) => { const b = poly[(k + 1) % poly.length], L = Math.hypot(b[0] - a[0], b[1] - a[1]);
    out.push(a);
    const edge = (Math.abs(Math.abs(a[0]) - bx) < 0.01 && Math.abs(a[0] - b[0]) < 0.01)
      || (Math.abs(Math.abs(a[1]) - by) < 0.01 && Math.abs(a[1] - b[1]) < 0.01);
    if (L < 0.5 || edge) return;
    const ka = key(a), kb = key(b), flip = ka > kb; let h = 7;
    for (const ch of flip ? kb + ka : ka + kb) h = (h * 31 + ch.charCodeAt(0)) >>> 0;
    const r = rng(h), n = Math.min(7, Math.max(2, Math.round(L / 0.45))), pts = [];
    for (let i = 1; i < n; i++) pts.push([i / n + (r() - 0.5) * 0.4 / n, (r() - 0.5) * 2 * amp * Math.min(1, L / 2)]);
    const nx = -(b[1] - a[1]) / L * (flip ? -1 : 1), ny = (b[0] - a[0]) / L * (flip ? -1 : 1);
    const q = pts.map(([t, o]) => { const u = flip ? 1 - t : t; return [u, a[0] + (b[0] - a[0]) * u + nx * o, a[1] + (b[1] - a[1]) * u + ny * o]; });
    q.sort((m, n2) => m[0] - n2[0]).forEach((m) => out.push([m[1], m[2]])); });
  return out;
}

/** Lot swobodny: τ w sekundach od startu; opór wygaszający prędkość. */
export function fly(node, o, tau) {
  const t = Math.max(0, tau), k = o.drag ? (1 - Math.exp(-o.drag * t)) / o.drag : t;
  node.position.copy(o.p).addScaledVector(o.v, k); node.position.y -= (o.g ?? 20) * t * t / 2;
  node.quaternion.setFromAxisAngle(o.axis, o.w * k); if (o.q) node.quaternion.multiply(o.q);
}
export const axis = (r) => V(r() - 0.5, r() - 0.5, r() - 0.5).normalize();

/** Rój drobinek (jedna siatka): start `born` (klatka), lot i obrót jak `fly`, zanik skali po `life` s. */
export function swarm(scene, geo, mat, list, add = false) {
  const m = new THREE.InstancedMesh(geo, mat, list.length); m.frustumCulled = false; m.castShadow = !add;
  m.userData.add = add; scene.add(m);
  const o = new THREE.Object3D(), z = new THREE.Matrix4().makeScale(0, 0, 0);
  return (f) => { list.forEach((p, i) => { const t = (f - p.born) / 60;
    if (t < 0 || t > (p.life ?? 9)) { m.setMatrixAt(i, z); return; }
    fly(o, p, t);
    const s = p.s * Math.min(1, ((p.life ?? 9) - t) / 0.12);
    if (p.along) {                         // kropla / iskra wydłużona wzdłuż lotu
      const d = p.v.clone().multiplyScalar(Math.exp(-(p.drag || 0) * t)); d.y -= (p.g ?? 20) * t;
      o.quaternion.setFromUnitVectors(V(0, 1, 0), d.clone().normalize());
      o.scale.set(s, s * (1 + d.length() * p.along), s);
    } else o.scale.set(s * (p.k ? p.k.x : 1), s * (p.k ? p.k.y : 1), s * (p.k ? p.k.z : 1));
    o.updateMatrix(); m.setMatrixAt(i, o.matrix); }); m.instanceMatrix.needsUpdate = true; };
}

/** Miękka plamka światła (dodawana). */
export function glow(scene, color, size) {
  const c = canvas(128, 128, (x) => { const g = x.createRadialGradient(64, 64, 0, 64, 64, 64);
    g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(0.25, 'rgba(255,255,255,.42)');
    g.addColorStop(0.6, 'rgba(255,255,255,.08)'); g.addColorStop(1, 'rgba(255,255,255,0)');
    x.fillStyle = g; x.fillRect(0, 0, 128, 128); });
  const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: new THREE.CanvasTexture(c), color,
    blending: THREE.AdditiveBlending, depthWrite: false, depthTest: false, transparent: true }));
  s.userData.add = true; s.scale.setScalar(size); scene.add(s); return s;
}
export { span, lerp };
