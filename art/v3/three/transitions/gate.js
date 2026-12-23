// WROTA: dwa żelazne skrzydła zatrzaskują się od strony widza (krawędzie przelatują obok kamery), pieczęć
// z klepsydrą składa się z dwóch połówek; potem skrzydła otwierają się w głąb, a kamera przez nie przelatuje.
// Klatki 0..CLOSE-1 zamykanie, CLOSE..CLOSE+OPEN-1 otwieranie, ostatnia = zamknięte wrota w 1920×1080.
import * as THREE from 'three';
import { W, H, PAL, rng, fbm, mapTex, envFrom, makeRenderer, accumulate, toPng, FOV, CAM_Z } from './common.js';

const CLOSE = 12, OPEN = 19, SAMPLES = 24;
const LW = 10.2, LH = 12.4, SEAL = 2.35;

export async function make() {
  const renderer = makeRenderer();
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.toneMappingExposure = 1.25;
  const scene = new THREE.Scene();
  const cam = new THREE.PerspectiveCamera(FOV, W / H, 0.05, 100);
  scene.environment = envFrom(renderer, 0x07060a, [
    [0xa69cc0, 4.6, [-9, 11, 8], 9, 5], [0x5f9a6c, 2.2, [-14, 1, 5], 4, 9], [PAL.alarm, 2.4, [13, -6, 7], 7, 6],
    [PAL.bone, 1.6, [6, 13, 3], 5, 3],
  ]);
  scene.environmentIntensity = 0.8;

  // --- materiały
  const S = 512, a = fbm(S, 3, 4, 7), b = fbm(S, 9, 8, 6), c = fbm(S, 17, 32, 4);
  const pit = (i) => a[i] * 0.55 + b[i] * 0.25 + c[i] * 0.2;
  const col = (rust) => mapTex(S, (i) => {
    const r = Math.max(0, Math.min(1, (b[i] - 0.52) * 7)) * rust, m = 0.62 + a[i] * 0.7;
    const base = [0.27 * m, 0.262 * m, 0.33 * m], ru = [0.36 * m, 0.13 * m, 0.12 * m];
    return base.map((v, k) => v * (1 - r) + ru[k] * r);
  }, true);
  const bump = mapTex(S, (i) => { const v = pit(i); return [v, v, v]; });
  const rough = mapTex(S, (i) => { const v = 0.38 + b[i] * 0.55; return [v, v, v]; });
  const iron = (rust, rep, extra = {}) => {
    const t = [col(rust), bump.clone(), rough.clone()];
    t.forEach((x) => { x.repeat.set(rep, rep); x.needsUpdate = true; });
    return new THREE.MeshStandardMaterial({ map: t[0], bumpMap: t[1], bumpScale: 5, roughnessMap: t[2],
      roughness: 1, metalness: 0.72, ...extra });
  };
  const mPlate = iron(0.75, 0.16, { color: 0x9a94aa });
  const mRib = iron(0.45, 0.35, { color: 0xd2cade });
  const mDark = iron(0.3, 0.3, { color: 0x4c4858 });
  const mChain = iron(0.55, 1, { color: 0xc8c0cc });
  const mGlass = new THREE.MeshStandardMaterial({ color: 0x40303a, roughness: 0.08, metalness: 0.3,
    transparent: true, opacity: 0.28, depthWrite: false });
  const grain = mapTex(S, (i) => { const v = c[i]; return [v, v, v]; });
  grain.repeat.set(7, 4);
  const hot = mapTex(S, (i) => { const v = 0.35 + Math.max(0, c[i] - 0.38) * 3.2; return [v, v * 0.5, v * 0.5]; }, true);
  hot.repeat.set(7, 4);
  const mSand = new THREE.MeshStandardMaterial({ color: 0x4a0808, emissive: 0xc81414, emissiveMap: hot, toneMapped: false,
    emissiveIntensity: 0.62, bumpMap: grain, bumpScale: 9, roughness: 0.75, side: THREE.DoubleSide });

  const ext = (shape, depth, bevel = 0.05) => new THREE.ExtrudeGeometry(shape, { depth, bevelEnabled: bevel > 0,
    bevelThickness: bevel, bevelSize: bevel, bevelSegments: 2, curveSegments: 24 });
  const box = (w, h, d, bv = 0.05) => {
    const s = new THREE.Shape([[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]]
      .map((p) => new THREE.Vector2(...p)));
    return ext(s, d, bv);
  };
  const lancet = (w, h) => {               // ostrołuk: podstawa y=0, szczyt y=h
    const s = new THREE.Shape(), r = w * 1.05, sp = h - r * 0.9;
    s.moveTo(-w / 2, 0); s.lineTo(-w / 2, sp);
    s.quadraticCurveTo(-w / 2, sp + r * 0.55, 0, h);
    s.quadraticCurveTo(w / 2, sp + r * 0.55, w / 2, sp);
    s.lineTo(w / 2, 0); s.closePath();
    return s;
  };

  // --- skrzydło: lokalnie x od zawiasu (0) do styku (LW), lico z = 0
  function leaf(side) {
    const g = new THREE.Group();
    const add = (geo, mat, x, y, z) => {
      const m = new THREE.Mesh(geo, mat);
      m.position.set(x, y, z); m.castShadow = m.receiveShadow = true;
      g.add(m); return m;
    };
    add(box(LW - 0.1, LH, 0.45), mDark, LW / 2, 0, -0.75);
    const n = 6;                             // pionowe płyty z fugami
    for (let i = 0; i < n; i++) add(box(LW / n - 0.14, LH, 0.14, 0.05), mPlate, (i + 0.5) * LW / n, 0, -0.3);
    const rib = 0.16;
    for (const [cx, w] of [[2.35, 3.3], [6.1, 3.3]]) {  // ostrołuki: żebro zewnętrzne + wewnętrzne
      for (const [k, d] of [[0, 0.3], [0.42, 0.16]]) {
        const o = lancet(w - k * 2, 8.8 - k * 1.6), i = lancet(w - k * 2 - rib * 2, 8.8 - k * 1.6 - rib * 2.3);
        o.holes.push(new THREE.Path(i.getPoints(24).map((p) => new THREE.Vector2(p.x, p.y + rib))));
        add(ext(o, d, 0.045), mRib, cx, -4.7 + k * 0.7, -0.12);
      }
      const spine = add(box(0.13, 7.0, 0.14, 0.04), mRib, cx, -0.9, -0.1);
      spine.castShadow = true;
    }
    const bands = [-5.05, -1.75, 1.75, 5.05];
    for (const y of bands) add(box(LW, 0.62, 0.2, 0.07), mRib, LW / 2, y, 0.0);
    add(box(0.55, LH, 0.3, 0.07), mRib, LW - 0.3, 0, -0.05);
    add(box(0.5, LH, 0.3, 0.07), mRib, 0.4, 0, -0.05);
    // nity
    const riv = [];
    for (const y of bands) for (let x = 0.95; x < LW - 0.6; x += 0.62) riv.push([x, y, 0.27]);
    for (let y = -5.8; y < 6; y += 0.62) riv.push([LW - 0.3, y, 0.32], [0.4, y, 0.32]);
    const im = new THREE.InstancedMesh(new THREE.SphereGeometry(0.115, 14, 9), mRib, riv.length);
    riv.forEach((p, i) => im.setMatrixAt(i, new THREE.Matrix4().makeTranslation(...p)
      .multiply(new THREE.Matrix4().makeScale(1, 1, 0.75))));
    im.castShadow = im.receiveShadow = true; g.add(im);
    // kolce na płytach
    const sp = [];
    for (const cx of [2.35, 6.1]) for (const y of [-3.35, 0.0, 3.0]) for (const dx of [-0.72, 0.72]) sp.push([cx + dx, y]);
    for (const [x, y] of sp) {
      const s = add(new THREE.ConeGeometry(0.24, 0.75, 4), mRib, x, y, 0.2); s.rotation.x = Math.PI / 2; s.rotation.y = 0;
    }
    // połówka pieczęci; styk w x = LW, środek y = 0
    const seal = new THREE.Group(); seal.position.set(LW, 0, 0.18); g.add(seal);
    const sadd = (geo, mat, z = 0) => { const m = new THREE.Mesh(geo, mat); m.position.z = z;
      m.castShadow = m.receiveShadow = true; seal.add(m); return m; };
    const half = (r, hole = 0) => { const s = new THREE.Shape(); s.absarc(0, 0, r, Math.PI / 2, Math.PI * 1.5, false);
      if (hole) s.absarc(0, 0, hole, Math.PI * 1.5, Math.PI / 2, true); s.closePath(); return s; };
    sadd(ext(half(SEAL), 0.22, 0.06), mDark);
    sadd(ext(half(SEAL, SEAL - 0.42), 0.42, 0.07), mRib);
    sadd(ext(half(SEAL - 0.62, SEAL - 0.74), 0.32, 0.03), mRib);
    for (let i = 0; i < 9; i++) {
      const an = Math.PI / 2 + (i + 0.5) * Math.PI / 9;
      const m = sadd(new THREE.SphereGeometry(0.1, 14, 9), mRib, 0.5);
      m.position.x = Math.cos(an) * (SEAL - 0.21); m.position.y = Math.sin(an) * (SEAL - 0.21);
      const t = sadd(new THREE.ConeGeometry(0.2, 0.62, 4), mRib, 0.2);   // promienie wokół pieczęci
      t.position.x = Math.cos(an) * (SEAL + 0.32); t.position.y = Math.sin(an) * (SEAL + 0.32);
      t.rotation.z = an - Math.PI / 2;
    }
    // klepsydra (pół bryły obrotowej): kapy, słupek, szkło, żarzący się piasek
    const lathe = (pts, mat) => sadd(new THREE.LatheGeometry(pts.map((p) => new THREE.Vector2(...p)), 28,
      Math.PI, Math.PI), mat, 0.4);
    const glass = [], up = [], lo = [];
    for (let i = 0; i <= 40; i++) { const t = i / 20 - 1; glass.push([0.09 + 0.74 * Math.pow(Math.abs(t), 0.75), t * 1.05]); }
    for (let i = 0; i <= 14; i++) { const t = i / 14 * 0.62; up.push([0.12 + 0.74 * Math.pow(t, 0.75), t * 1.05]); }
    up.push([0.3, 0.6], [0, 0.52]);
    for (let i = 0; i <= 14; i++) { const t = -1 + i / 14 * 0.5; lo.push([0.12 + 0.74 * Math.pow(-t, 0.75), t * 1.05]); }
    lo.push([0.3, -0.42], [0, -0.26]);
    up.forEach((p) => { p[0] *= 0.94; }); lo.forEach((p) => { p[0] *= 0.94; });
    lathe(up, mSand); lathe(lo, mSand); lathe(glass, mGlass).castShadow = false;
    lathe([[0.035, -0.4], [0.035, 0.1]], mSand);
    lathe([[0, 1.02], [1.0, 1.02], [1.05, 1.1], [1.05, 1.24], [0.8, 1.32], [0, 1.32]], mRib);
    lathe([[0, -1.32], [0.8, -1.32], [1.05, -1.24], [1.05, -1.1], [1.0, -1.02], [0, -1.02]], mRib);
    const post = sadd(new THREE.CylinderGeometry(0.07, 0.07, 2.1, 12), mRib, 0.62); post.position.x = -0.88;
    // łańcuchy: od obręczy pieczęci do rogów skrzydła, z lekkim zwisem
    const link = new THREE.TorusGeometry(0.17, 0.052, 10, 20); link.scale(1.45, 1, 1);
    for (const [x0, y0, x1, y1] of [[LW - 1.75, 1.6, 0.3, 5.9], [LW - 1.75, -1.6, 0.3, -5.6]]) {
      const A = new THREE.Vector3(x0, y0, 0.72), B = new THREE.Vector3(x1, y1, 0.62), nl = 30;
      const pt = (t) => A.clone().lerp(B, t).add(new THREE.Vector3(0, -0.75 * Math.sin(Math.PI * t), 0.05));
      const mesh = new THREE.InstancedMesh(link, mChain, nl);
      for (let i = 0; i < nl; i++) {
        const p = pt((i + 0.5) / nl), q = pt((i + 1) / nl).sub(pt(i / nl)).normalize();
        const m = new THREE.Matrix4().makeRotationZ(Math.atan2(q.y, q.x))
          .multiply(new THREE.Matrix4().makeRotationX(i % 2 ? 1.25 : 0.25));
        m.setPosition(p); mesh.setMatrixAt(i, m);
      }
      mesh.castShadow = mesh.receiveShadow = true; g.add(mesh);
    }
    const pivot = new THREE.Group();
    if (side > 0) {                          // prawe skrzydło = lustro (odwrócone ścianki naprawia three)
      g.scale.x = -1;
    }
    pivot.position.x = side * -LW; pivot.add(g);
    if (side < 0) pivot.position.x = LW * -1 * -1 * 1;
    scene.add(pivot);
    return pivot;
  }
  const left = leaf(1), right = leaf(-1);
  // lewe: zawias -LW, oś lokalna +x; prawe: zawias +LW, lustro
  left.children[0].scale.x = 1; left.position.x = -LW;
  right.children[0].scale.x = -1; right.position.x = LW;

  // --- światła
  const mk = (color, int, size) => { const l = new THREE.DirectionalLight(color, int); l.castShadow = true;
    l.shadow.mapSize.set(size, size); const s = l.shadow.camera; s.left = -13; s.right = 13; s.top = 9; s.bottom = -9;
    s.near = 1; s.far = 60; l.shadow.bias = -0.0006; l.shadow.normalBias = 0.03; scene.add(l, l.target); return l; };
  const key = mk(0xefe4f6, 4.4, 2048), dome = mk(0x9c96b4, 2.0, 1024);
  const red = new THREE.PointLight(PAL.alarm, 34, 9, 1.8); red.position.set(0, 0, 1.9); scene.add(red);
  const under = new THREE.PointLight(0xd0342a, 110, 22, 1.9); under.position.set(5, -7.5, 4.5); scene.add(under);
  const green = new THREE.PointLight(PAL.grace, 90, 22, 1.9); green.position.set(-9, 3, 5); scene.add(green);

  // światło nowego pomieszczenia wpadające między otwierane skrzydła
  const room = new THREE.PointLight(0xcfc4dc, 0, 40, 1.6); scene.add(room);

  const ease = (x) => x * x * x * 0.55 + x * x * 0.45;
  // stan w chwili u klatki zamykania/otwierania
  function pose(phase, u) {
    let ang, z = CAM_Z, y = 0;
    if (phase === 'close') {
      ang = -(1 - ease(Math.min(1, u))) * 1.0;      // od widza (−) do zamkniętych (0)
      z = CAM_Z + 0.5 * (1 - Math.min(1, u));
    } else {
      const k = Math.max(0, Math.min(1, u));
      ang = 1.5 * (1 - Math.pow(1 - k, 1.7)) * Math.min(1, k * 3 + 0.15);
      z = CAM_Z - (CAM_Z + 1.2) * Math.pow(k, 2.1);  // kamera przelatuje przez próg
      if (k === 0) ang = 0;
    }
    left.rotation.y = ang; right.rotation.y = -ang;
    cam.position.set(0, y, z); cam.lookAt(0, y, z - 10);
    room.position.set(0, 1.5, Math.min(z - 9, 1)); room.intensity = phase === 'open' ? 105 * Math.min(1, u * 5) : 0;
    red.position.z = 1.9; red.intensity = phase === 'open' ? 34 * (1 - Math.min(1, u * 2)) : 34;
  }

  function shot(phase, f, n, samples) {
    const r = rng(100 + f);
    return accumulate(renderer, samples, (i, m) => {
      const t = (i + 0.5) / m;                       // migawka 60% klatki
      if (phase === 'still') pose('close', 1);
      else if (phase === 'close') pose('close', (f + 0.2 + t * 0.6) / n);
      else pose('open', (f + 0.2 + t * 0.6) / n);
      key.position.set(-7 + (r() - 0.5) * 3, 10 + (r() - 0.5) * 3, 11 + (r() - 0.5) * 3);
      const an = (i + r()) / m * Math.PI * 2, el = 0.25 + r() * 0.9;
      dome.position.set(Math.cos(an) * 14 * Math.cos(el), Math.sin(an) * 14 * Math.cos(el), 14 * Math.sin(el) + 3);
      cam.setViewOffset(renderer.domElement.width, renderer.domElement.height, r() - 0.5, r() - 0.5,
        renderer.domElement.width, renderer.domElement.height);
      renderer.render(scene, cam);
    });
  }
  return {
    frames: CLOSE + OPEN + 1,
    render(f, s) {
      const n = s || SAMPLES, still = f === CLOSE + OPEN;
      renderer.setSize(still ? 1920 : W, still ? 1080 : H);
      const b0 = still ? shot('still', 0, 1, n * 2)
        : (f < CLOSE ? shot('close', f, CLOSE, n) : shot('open', f - CLOSE, OPEN, n));
      return { rgb: toPng(b0, (x, y, z) => [x, y, z]), mask: toPng(b0, (x, y, z, w) => [w, w, w]) };
    },
  };
}
