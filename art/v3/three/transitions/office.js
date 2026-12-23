// Wspólny „aparat” przejść biurowych (stamp, drawer, lift). Ekran gry jest płaską kartką (`page`, 19,2 × 10,8) w scenie
// 3D. Każda klatka = dwa obrazy: rgb – wszystko oprócz ekranu (kartka czarna), shade – ile ekranu widać w pikselu razem
// z cieniem (biały = ekran w pełnej jasności). Gra liczy: rgb + shade × ekran(H · piksel). H (piksel → miejsce na
// ekranie gry) idzie do danych, więc ekran w grze jest zawsze żywy i ostry, a nie wypalony w klatkach.
import * as THREE from 'three';
import { W, H, VIEW_W, VIEW_H, rng, fbm, mapTex, makeRenderer, accumulate, toPng, FOV, CAM_Z } from './common.js';

export const SUB = 4;                       // wierszy danych na klatkę
const SHUTTER = 0.6;

export const lerp = (a, b, t) => a + (b - a) * t;
export const clamp01 = (x) => Math.max(0, Math.min(1, x));
/** Postęp 0..1 między klatkami a i b. */
export const span = (f, a, b) => clamp01((f - a) / (b - a));
export const smooth = (x) => x * x * (3 - 2 * x);
export const inOut = (x) => (x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2);
export const outCubic = (x) => 1 - Math.pow(1 - x, 3);

export async function img(path) {           // grafika gry: /game/<ścieżka w repo>
  const i = new Image(); i.src = `/game/${path}`; await i.decode(); return i;
}
export function canvas(w, h, draw) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h); return c;
}
export function ctex(c, srgb = true) {
  const t = new THREE.CanvasTexture(c); t.anisotropy = 8; if (srgb) t.colorSpace = THREE.SRGBColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping; return t;
}
/** Drobne włókna na powiększonej grafice (mnożenie), żeby z bliska nie była rozmyta. */
export function fibre(x, w, h, amount, seed, stretch = 3) {
  const n = 512, a = fbm(n, seed, 32, 4), b = fbm(n, seed + 1, 64, 3);
  const c = canvas(n, n, (g) => { const d = g.createImageData(n, n);
    for (let i = 0; i < n * n; i++) { const v = 255 * (1 - amount * Math.max(0, 1.1 - (a[i] + b[i]) * 0.9 - 0.1) * 1.6);
      d.data[i * 4] = d.data[i * 4 + 1] = d.data[i * 4 + 2] = v; d.data[i * 4 + 3] = 255; }
    g.putImageData(d, 0, 0); });
  x.save(); if (x.globalCompositeOperation === 'source-over') x.globalCompositeOperation = 'multiply';
  x.scale(stretch * 0.5, 0.5);
  x.fillStyle = x.createPattern(c, 'repeat'); x.fillRect(0, 0, w / stretch * 2, h * 2); x.restore();
}

export const PAPER = { x0: -10.7, x1: 10.7, y0: -13.4, y1: 7.5 };   // druk wokół ekranu 19,2 × 10,8
/** Druk: papier z gry (nagłówek, włókna, poszarpany brzeg), ramka zdjęcia, pole pieczęci. */
export function formTex(sheet) {
  const K = 96, px = (v) => (v - PAPER.x0) * K, py = (v) => (PAPER.y1 - v) * K;
  return ctex(canvas((PAPER.x1 - PAPER.x0) * K, (PAPER.y1 - PAPER.y0) * K, (x, w, h) => {
    x.drawImage(sheet, 2, 1, 536, 802, 0, 0, w, h);
    x.strokeStyle = '#6e1719'; x.fillStyle = '#6e1719'; x.lineWidth = 5;
    x.strokeRect(px(-9.6) - 10, py(5.4) - 10, 19.2 * K + 20, 10.8 * K + 20);
    x.fillRect(px(-9.7), py(-6.15), 19.4 * K, 5);
    x.globalAlpha = 0.55;
    for (const y of [-7.6, -8.7, -9.8, -10.9]) { x.beginPath(); x.setLineDash([4, 9]); x.lineWidth = 4;
      x.moveTo(px(-9.5), py(y)); x.lineTo(px(-1.2), py(y)); x.stroke(); }
    x.globalAlpha = 0.9; x.setLineDash([34, 16]); x.lineWidth = 5;
    x.strokeRect(px(-0.3), py(-6.75), 9.6 * K, 5.0 * K);
  }));
}
export const paperMat = (map, o = {}) => new THREE.MeshStandardMaterial({ map, color: 0xf0e2d2, roughness: 0.92,
  metalness: 0, envMapIntensity: 0.5, ...o });

/** Żelazo / drewno z szumu. */
export function surfaces() {
  const S = 512, a = fbm(S, 3, 4, 7), b = fbm(S, 9, 8, 6), c = fbm(S, 17, 32, 4);
  const bump = mapTex(S, (i) => { const v = a[i] * 0.55 + b[i] * 0.25 + c[i] * 0.2; return [v, v, v]; });
  const rough = mapTex(S, (i) => { const v = 0.36 + b[i] * 0.6; return [v, v, v]; });
  const col = (base, rust, amt) => mapTex(S, (i) => {
    const r = clamp01((b[i] - 0.52) * 7) * amt, m = 0.6 + a[i] * 0.75;
    return base.map((v, k) => (v * (1 - r) + rust[k] * r) * m);
  }, true);
  const std = (base, rep, o = {}) => {
    const { rust = 0.5, rustCol = [0.36, 0.13, 0.12], bumpScale = 4, ...rest } = o;
    const t = [col(base, rustCol, rust), bump.clone(), rough.clone()];
    t.forEach((x) => { x.repeat.set(...(Array.isArray(rep) ? rep : [rep, rep])); x.needsUpdate = true; });
    return new THREE.MeshStandardMaterial({ map: t[0], bumpMap: t[1], bumpScale, roughnessMap: t[2], roughness: 1,
      metalness: 0.7, ...rest });
  };
  return { std };
}

export function boxGeo(w, h, d, bv = 0.05) {
  const s = new THREE.Shape([[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]]
    .map((p) => new THREE.Vector2(...p)));
  return new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: bv > 0, bevelThickness: bv, bevelSize: bv,
    bevelSegments: 2 });
}

/** Kadr kamery: cel (tx, ty, tz), odległość, pochylenie (patrzy od dołu kartki), przechył. Ekran 1:1 = SCREEN. */
export const SCREEN = { tx: 0, ty: 0, tz: 0, dist: CAM_Z, tilt: 0, yaw: 0, roll: 0 };
export const mixCam = (a, b, t) => Object.fromEntries(Object.keys(SCREEN).map((k) => [k, lerp(a[k] ?? 0, b[k] ?? 0, t)]));

export function rig({ exposure = 1.2, keyPos = [-8, 11, 15], keyInt = 4.2, domeInt = 2.2, dark = 0.72, shadow = 26 }) {
  const renderer = makeRenderer();
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.toneMappingExposure = exposure;
  const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(FOV, W / H, 0.2, 300);
  const mk = (color, int) => { const l = new THREE.DirectionalLight(color, int); l.castShadow = true;
    l.shadow.mapSize.set(2048, 2048); const s = l.shadow.camera; s.left = s.bottom = -shadow; s.right = s.top = shadow;
    s.near = 1; s.far = 120; l.shadow.bias = -0.0008; l.shadow.normalBias = 0.05; scene.add(l, l.target); return l; };
  const key = mk(0xfff0e6, keyInt), dome = mk(0xb4a8c8, domeInt);
  const page = new THREE.Mesh(new THREE.PlaneGeometry(VIEW_W, VIEW_H), new THREE.MeshBasicMaterial({ color: 0 }));
  page.receiveShadow = true; scene.add(page);
  const focus = new THREE.Vector3();         // środek świateł (cienie) – przesuwa go `pose`
  const uK = { value: 0 }, uN = { value: 1 };
  const shadeMat = new THREE.MeshLambertMaterial({ color: 0xffffff });
  shadeMat.onBeforeCompile = (s) => { s.uniforms.uK = uK; s.uniforms.uN = uN;
    s.fragmentShader = s.fragmentShader.replace('void main() {', 'uniform float uK,uN;\nvoid main() {')
      .replace('#include <opaque_fragment>', `float lit = dot(outgoingLight, vec3(.333)) * uN;
        outgoingLight = vec3(mix(1.0, min(lit, 1.0), uK));
        #include <opaque_fragment>`); };
  const holds = new Map();                  // materiał → czarna wersja do przebiegu shade
  const hold = (m) => { if (!holds.has(m)) holds.set(m, new THREE.MeshBasicMaterial({ color: 0, map: m.map || null,
    alphaTest: m.alphaTest, transparent: m.transparent, opacity: m.opacity, side: m.side, depthWrite: m.depthWrite,
    polygonOffset: m.polygonOffset, polygonOffsetFactor: m.polygonOffsetFactor,
    polygonOffsetUnits: m.polygonOffsetUnits })); const h = holds.get(m); h.opacity = m.opacity; return h; };

  function setCam(c) {
    const o = new THREE.Vector3(0, 0, c.dist).applyEuler(new THREE.Euler(c.tilt, c.yaw || 0, 0));
    cam.position.set(c.tx, c.ty, c.tz || 0).add(o);
    cam.up.set(Math.sin(c.roll || 0), Math.cos(c.roll || 0), 0); cam.lookAt(c.tx, c.ty, c.tz || 0);
    cam.updateMatrixWorld();
  }
  /** Piksel (0..1, y w dół) → miejsce na ekranie gry (0..1, y w dół); macierz kolumnami, h[8] = 1. */
  function hom() {
    page.updateMatrixWorld(true); cam.updateMatrixWorld();
    const M = new THREE.Matrix4().multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse)
      .multiply(page.matrixWorld).elements;
    const col = (k) => new THREE.Vector3(M[k * 4], M[k * 4 + 1], M[k * 4 + 3]);
    const A = col(0).multiplyScalar(VIEW_W), B = col(1).multiplyScalar(-VIEW_H);
    const C = col(3).addScaledVector(col(0), -VIEW_W / 2).addScaledVector(col(1), VIEW_H / 2);
    const P = new THREE.Matrix3().set(A.x, B.x, C.x, A.y, B.y, C.y, A.z, B.z, C.z);
    const inv = new THREE.Matrix3().set(0.5, 0, 0.5, 0, -0.5, 0.5, 0, 0, 1).multiply(P).invert().elements;
    return Array.from(inv, (v) => v / inv[8]);
  }

  /** `pose(f)` ustawia scenę w chwili f (klatki) i zwraca { k: 0..1 światło sceny na ekranie, warp: 0/1 }.
   *  `stills` – numery klatek renderowanych dodatkowo w 1920×1080 bez rozmycia. */
  function api({ frames, pose, stills = [], samples = 20 }) {
    const jr = (n) => rng(100 + n);
    let homs = null;
    function shot(f, n, still, shade) {
      const r = jr(f), list = [];
      renderer.toneMapping = shade ? THREE.NoToneMapping : THREE.ACESFilmicToneMapping;
      renderer.outputColorSpace = shade ? THREE.LinearSRGBColorSpace : THREE.SRGBColorSpace;
      const out = accumulate(renderer, n, (i, m) => {
        const st = pose(still ? f : f + (i + 0.5) / m * SHUTTER);
        key.position.set(...keyPos).add(new THREE.Vector3((r() - 0.5) * 3.4, (r() - 0.5) * 3.4, (r() - 0.5) * 3.4));
        key.position.add(focus); key.target.position.copy(focus); dome.target.position.copy(focus);
        const an = (i * 0.381966 + r() * 0.1) * Math.PI * 2, el = 0.3 + ((i + 0.5) / m) * 1.0;
        const v = new THREE.Vector3(Math.cos(an) * Math.cos(el), Math.sin(an) * Math.cos(el), Math.sin(el));
        dome.position.copy(v.multiplyScalar(40)).add(focus);
        uK.value = st.k; uN.value = Math.PI / (keyBase + domeBase) * 0.97;
        const w = renderer.domElement.width, h = renderer.domElement.height;
        cam.setViewOffset(w, h, r() - 0.5, r() - 0.5, w, h);
        if (shade) {
          list.length = 0;
          scene.traverse((o) => { if (o.isMesh) { list.push([o, o.material]);
            o.material = o === page ? shadeMat : hold(o.material); } });
          const env = scene.environment; scene.environment = null;
          renderer.render(scene, cam); scene.environment = env;
          list.forEach(([o, m]) => { o.material = m; });
        } else renderer.render(scene, cam);
      });
      cam.clearViewOffset();
      return out;
    }
    /** Lampa nad biurkiem: brzegi kadru w półmroku (razem ze światłem sceny k – na ekranie 1:1 nic nie ciemnieje). */
    function vignette(o, f) {
      const k = pose(f).k * dark;
      for (let y = 0, i = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) {
        const u = x / o.w * 2 - 1 + 0.12, v = y / o.h * 2 - 1 - 0.05, q = 1 - k * Math.min(1, Math.pow(u * u * 0.62 + v * v * 0.5, 1.3));
        for (let c = 0; c < 4; c++, i++) o.sum[i] *= q;
      }
      return o;
    }
    const cosOf = (p) => p[2] / Math.hypot(...p), lum = (l) => (l.color.r + l.color.g + l.color.b) * 0.333;
    const keyBase = keyInt * cosOf(keyPos) * lum(key);
    const domeBase = domeInt * lum(dome) * 0.68;  // średni sinus wysokości kopuły
    return {
      frames: frames + stills.length,
      render(i, s) {
        const n = s || samples, still = i >= frames, f = still ? stills[i - frames] : i;
        renderer.setSize(still ? 1920 : W, still ? 1080 : H);
        const a = vignette(shot(f, n, still, false), f), b = vignette(shot(f, n, still, true), f);
        return { rgb: toPng(a, (x, y, z) => [x, y, z]), shade: toPng(b, (x) => [x, x, x]) };
      },
      data() {
        homs = [];
        for (let i = 0; i <= frames * SUB; i++) { const st = pose(i / SUB); homs.push([...hom(), st.k, st.warp ? 1 : 0]); }
        return { sub: SUB, homs };
      },
    };
  }
  return { focus, renderer, scene, cam, page, key, dome, setCam, api };
}
