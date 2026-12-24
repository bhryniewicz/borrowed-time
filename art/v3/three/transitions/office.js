// Wspólny „aparat” przejść biurowych (stamp, lift). Ekran gry jest płaską kartką (`page`, 19,2 × 10,8) w scenie
// 3D. Każda klatka = dwa obrazy: rgb – wszystko oprócz ekranu (kartka czarna), shade – ile ekranu widać w pikselu razem
// z cieniem (biały = ekran w pełnej jasności). Gra liczy: rgb + shade × ekran(H · piksel). H (piksel → miejsce na
// ekranie gry) idzie do danych, więc ekran w grze jest zawsze żywy i ostry, a nie wypalony w klatkach.
// Trzeci obraz, zone – jak bardzo malować piksel w paint.py: 0 = temat (dokument, stempel), 1 = otoczenie (biurko, mur);
// z `mesh.userData.soft` (domyślnie 1) i opcjonalnej mapy `userData.softMap`. Kanał zielony = `userData.keep`: znak firmy,
// jedyne miejsce, które paint.py zostawia czytelne; niebieski = `userData.tool`: płaskie bryły (stempel, krata).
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

/** Tło malowane szerokim pędzlem: pociągnięcia w kolorze obrazka pod spodem (`bg`), z odchyłką jasności. */
export function strokes(x, w, h, { n = 5000, seed = 5, len = [70, 220], wid = [12, 38], dir = 0, turn = 0.35, vary = 0.3,
  alpha = 0.4 }) {
  w = Math.floor(w); h = Math.floor(h);      // canvas ucina ułamki – inaczej wiersze pikseli się rozjeżdżają
  const q = rng(seed), src = x.getImageData(0, 0, w, h).data;
  x.save(); x.lineCap = 'butt';
  for (let i = 0; i < n; i++) {
    const px = q() * w, py = q() * h, k = ((py | 0) * w + (px | 0)) * 4, big = 1 - 0.65 * i / n;
    const v = 1 + (q() - 0.5) * 2 * vary, L = lerp(len[0], len[1], q()) * big, B = lerp(wid[0], wid[1], q()) * big;
    const a = dir + (q() - 0.5) * 2 * turn, dx = Math.cos(a) * L / 2, dy = Math.sin(a) * L / 2, bow = (q() - 0.5) * B;
    const c = [0, 1, 2].map((j) => Math.min(255, src[k + j] * v) | 0);
    for (let b = 0; b < 5; b++) {             // włosie: kilka smug o różnej sile
      const o = (b - 2) / 5 * B; x.strokeStyle = `rgba(${c},${alpha * (0.35 + q() * 0.65)})`; x.lineWidth = B / 4;
      const ox = -Math.sin(a) * o, oy = Math.cos(a) * o, e = 1 - q() * 0.25;
      x.beginPath(); x.moveTo(px - dx * e + ox, py - dy * e + oy);
      x.quadraticCurveTo(px + ox + bow, py + oy + bow, px + dx * e + ox, py + dy * e + oy); x.stroke();
    }
  }
  x.restore();
}

/** Farba bez światła: jeden kolor albo malowana tekstura – bryła jako plama, nie jako model 3D. */
export const matte = (hex, map = null) => new THREE.MeshBasicMaterial({ color: map ? 0xffffff : hex, map, toneMapped: false });
/** Plama farby do `matte`: kolor, smugi pędzla i jaśniejsze łaty o strzępiastych brzegach [x, y, rx, ry, kolor]. */
export const blot = (w0, h0, base, patches, seed = 3, len = [40, 130]) => ctex(canvas(w0, h0, (x, w, h) => {
  x.fillStyle = base; x.fillRect(0, 0, w, h);
  for (const [px, py, rx, ry, c] of patches) { x.fillStyle = c; x.filter = `blur(${Math.round(rx * w * 0.22)}px)`;
    x.beginPath(); x.ellipse(px * w, py * h, rx * w, ry * h, 0, 0, 7); x.fill(); }
  x.filter = 'none'; strokes(x, w, h, { n: 500, seed, len, wid: [14, 40], turn: 1.2, vary: 0.2, alpha: 0.5 }); }));

export const PAPER = { x0: -10.7, x1: 10.7, y0: -13.4, y1: 7.5 };   // druk wokół ekranu 19,2 × 10,8
/** Druk: papier z gry (nagłówek, poszarpany brzeg) zamalowany pędzlem, ramka zdjęcia – bez drobnego druku. */
export function formTex(sheet) {
  const K = 96, px = (v) => (v - PAPER.x0) * K, py = (v) => (PAPER.y1 - v) * K;
  return ctex(canvas((PAPER.x1 - PAPER.x0) * K, (PAPER.y1 - PAPER.y0) * K, (x, w, h) => {
    x.drawImage(sheet, 2, 1, 536, 802, 0, 0, w, h);
    x.strokeStyle = '#6e1719'; x.fillStyle = '#6e1719'; x.lineWidth = 14;
    x.strokeRect(px(-9.6) - 10, py(5.4) - 10, 19.2 * K + 20, 10.8 * K + 20);
    strokes(x, w, h, { n: 1500, seed: 77, len: [120, 420], wid: [30, 80], turn: 0.3, vary: 0.1, alpha: 0.35 });
  }));
}
export const paperMat = (map, o = {}) => new THREE.MeshStandardMaterial({ map, color: 0xf0e2d2, roughness: 0.92,
  metalness: 0, envMapIntensity: 0.5, ...o });

/** Malowane powierzchnie. */
export function surfaces() {
  const S = 512;
  /** Farba zamiast metalu z szumu: płaski kolor, szerokie pociągnięcia, mało połysku (konwencja teł gry). */
  const paint = (hex, rep, o = {}) => {
    const { stain = '#4a1f28', stains = 7, dir = Math.PI / 2, ...rest } = o, q = rng(hex & 0xffff);
    const t = ctex(canvas(S, S, (x, w, h) => {
      x.fillStyle = `#${hex.toString(16).padStart(6, '0')}`; x.fillRect(0, 0, w, h);
      for (let i = 0; i < stains; i++) { x.globalAlpha = 0.25 + q() * 0.3; x.fillStyle = i % 3 ? stain : '#121116';
        x.beginPath(); x.ellipse(q() * w, q() * h, 30 + q() * 90, 20 + q() * 50, q() * 3, 0, 7); x.fill(); }
      x.globalAlpha = 1; strokes(x, w, h, { n: 900, seed: hex & 0xff, len: [60, 190], wid: [16, 44], dir, vary: 0.28 }); }));
    t.repeat.set(...(Array.isArray(rep) ? rep : [rep, rep]));
    return new THREE.MeshStandardMaterial({ map: t, roughness: 0.82, metalness: 0.15, envMapIntensity: 0.5, ...rest });
  };
  return { paint };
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

  const zones = new Map();                  // materiał × miękkość → płaska szarość do przebiegu zone
  const zone = (o, m) => {
    const soft = o === page ? 0 : o.userData.soft ?? 1, sm = o.userData.softMap || null, { keep = 0, tool = 0 } = o.userData;
    const id = `${m.uuid}:${soft}:${keep}:${tool}`;
    if (!zones.has(id)) {
      const z = new THREE.MeshBasicMaterial({ map: sm || (m.alphaTest || keep ? m.map : null), alphaTest: m.alphaTest, side: m.side,
        transparent: !!keep, depthWrite: !keep, toneMapped: false });
      if (sm) z.color.setScalar(1); else z.color.setRGB(soft, keep, tool);
      if (!sm) z.onBeforeCompile = (s) => { s.fragmentShader = s.fragmentShader.replace('#include <map_fragment>',
        '#ifdef USE_MAP\n diffuseColor.a *= texture2D(map, vMapUv).a;\n#endif'); };
      z.customProgramCacheKey = () => (sm ? 'zone-map' : 'zone'); zones.set(id, z);
    }
    return zones.get(id);
  };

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
    function shot(f, n, still, mode) {
      const shade = mode !== 'rgb';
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
            if (mode === 'zone') { if (o.material.transparent && !o.userData.keep) list.at(-1)[2] = o.visible, o.visible = false;
              else o.material = zone(o, o.material); return; }
            o.material = o === page ? shadeMat : hold(o.material); } });
          const env = scene.environment; scene.environment = null;
          renderer.render(scene, cam); scene.environment = env;
          list.forEach(([o, m, v]) => { o.material = m; if (v !== undefined) o.visible = v; });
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
        const a = vignette(shot(f, n, still, 'rgb'), f), b = vignette(shot(f, n, still, 'shade'), f);
        const z = shot(f, Math.min(n, 10), still, 'zone');
        return { rgb: toPng(a, (x, y, z) => [x, y, z]), shade: toPng(b, (x) => [x, x, x]),
          zone: toPng(z, (x, y, b) => [x, y, b]) };
      },
      data() {
        homs = [];
        const fog = [];                       // tylko brama: droga kamery w mgle (oktawy) dla paint.py
        for (let i = 0; i <= frames * SUB; i++) { const st = pose(i / SUB); homs.push([...hom(), st.k, st.warp ? 1 : 0]);
          if (st.fog !== undefined) fog.push(st.fog); }
        return fog.length ? { sub: SUB, homs, fog } : { sub: SUB, homs };
      },
    };
  }
  return { focus, renderer, scene, cam, page, key, dome, setCam, api };
}
