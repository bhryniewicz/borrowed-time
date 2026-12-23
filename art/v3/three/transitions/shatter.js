// PĘKNIĘCIE: płaszczyzna ekranu jest grubą taflą fioletowego kryształu. Uderzenie → rysy ze światłem → tafla rozpada
// się na bryły (Woronoj zagęszczony przy uderzeniu), które obracają się i odlatują w głąb.
// Wyniki: rgb = samo światło i boki brył (na czerni), ids = numer bryły widocznej licem (0 = pusto, 255 = bok/tył –
// kryje w całości), data = macierze 3×3 ekran → UV starego ekranu dla każdej bryły i klatki (gra kładzie na lica
// ostry zrzut 1920×1080, a nie obraz z taśmy).
import * as THREE from 'three';
import { W, H, VIEW_W, VIEW_H, PAL, rng, fbm, mapTex, envFrom, makeRenderer, accumulate, toPng, FOV, CAM_Z }
  from './common.js';

const CRACK = 6, FLY = 30, SAMPLES = 24, SHUTTER = 0.0;
const HIT = [1.6, 0.7];
const THICK = 0.42;

/** Komórki Woronoja: obcinanie prostokąta dwusiecznymi. */
function cells(r) {
  const pts = [];
  const rings = [[0.45, 6], [1.45, 11], [3.4, 15], [6.3, 19], [10.2, 22]];
  for (const [rad, n] of rings) for (let i = 0; i < n; i++) {
    const a = (i + r() * 0.75) / n * Math.PI * 2, q = rad * (0.72 + r() * 0.6);
    const p = [HIT[0] + Math.cos(a) * q, HIT[1] + Math.sin(a) * q];
    if (Math.abs(p[0]) < VIEW_W / 2 + 0.4 && Math.abs(p[1]) < VIEW_H / 2 + 0.4) pts.push(p);
  }
  const X = VIEW_W / 2 + 0.02, Y = VIEW_H / 2 + 0.02;
  return pts.map((p, i) => {
    let poly = [[-X, -Y], [X, -Y], [X, Y], [-X, Y]];
    pts.forEach((q, j) => {
      if (i === j) return;
      const nx = q[0] - p[0], ny = q[1] - p[1], c = (q[0] ** 2 - p[0] ** 2 + q[1] ** 2 - p[1] ** 2) / 2;
      const f = (v) => v[0] * nx + v[1] * ny - c, nw = [];
      poly.forEach((v, k) => {
        const w = poly[(k + 1) % poly.length], a = f(v), b = f(w);
        if (a <= 0) nw.push(v);
        if (a * b < 0) nw.push([v[0] + (w[0] - v[0]) * a / (a - b), v[1] + (w[1] - v[1]) * a / (a - b)]);
      });
      poly = nw;
    });
    return poly;
  }).filter((p) => p.length > 2);
}

/** Bryła: lico (płaskie, z = 0), skos, nieregularny szlifowany tył. Grupy: 0 lico, 1 kryształ. */
function solid(poly, c, r) {
  const n = poly.length, pos = [], add = (...t) => t.forEach((v) => pos.push(...v));
  const F = poly.map((p) => [p[0] - c[0], p[1] - c[1]]);
  const front = F.map((p) => [p[0], p[1], 0]);
  const mid = F.map((p) => [p[0] * 1.0, p[1] * 1.0, -THICK * (0.35 + r() * 0.3)]);
  const back = F.map((p) => [p[0] * (0.55 + r() * 0.2), p[1] * (0.55 + r() * 0.2), -THICK * (1.1 + r() * 0.7)]);
  const tip = [0, 0, -THICK * (1.5 + r() * 0.9)];
  for (let i = 1; i < n - 1; i++) add(front[0], front[i], front[i + 1]);
  const g0 = pos.length / 3;
  for (let i = 0; i < n; i++) {
    const j = (i + 1) % n;
    add(front[i], mid[i], mid[j], front[i], mid[j], front[j]);
    add(mid[i], back[i], back[j], mid[i], back[j], mid[j]);
    add(back[i], tip, back[j]);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  const uv = []; for (let i = 0; i < pos.length; i += 3) uv.push((pos[i] + c[0] + pos[i + 2]) * 0.12, (pos[i + 1] + c[1]) * 0.12);
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.addGroup(0, g0, 0); g.addGroup(g0, pos.length / 3 - g0, 1);
  g.computeVertexNormals();
  return g;
}

export async function make() {
  const r = rng(77), renderer = makeRenderer();
  renderer.toneMappingExposure = 1.15;
  const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(FOV, W / H, 0.05, 200);
  cam.position.z = CAM_Z; cam.updateMatrixWorld();
  scene.environment = envFrom(renderer, 0x06040c, [
    [PAL.violetHi, 9, [-8, 10, 7], 5, 4], [PAL.violet, 7, [10, 5, 4], 3, 9], [PAL.bone, 7, [3, 11, 9], 3, 1.5],
    [PAL.violet, 5, [-10, -5, -8], 6, 6], [PAL.violetHi, 5, [2, 3, -12], 5, 2],
  ]);
  const veins = fbm(512, 5, 6, 7);
  const vm = mapTex(512, (i) => { const v = Math.pow(1 - Math.abs(veins[i] - 0.5) * 2, 14); return [v, v, v]; }, true);
  const mFace = new THREE.MeshPhysicalMaterial({ color: 0x000000, metalness: 0, roughness: 0.32, clearcoat: 0.3,
    clearcoatRoughness: 0.12, specularIntensity: 0.45, envMapIntensity: 0.22 });
  // odblask na licu najwyżej jako lekka poświata – pod spodem ma być czytelny stary ekran
  mFace.onBeforeCompile = (s) => { s.fragmentShader = s.fragmentShader.replace('#include <opaque_fragment>',
    'outgoingLight = outgoingLight / (1.0 + outgoingLight * 7.0) * vec3(0.9, 0.78, 1.0);\n#include <opaque_fragment>'); };
  const mCry = new THREE.MeshPhysicalMaterial({ color: 0x6c4a96, metalness: 0.45, roughness: 0.14, flatShading: true,
    clearcoat: 1, clearcoatRoughness: 0.05, emissive: PAL.violet, emissiveMap: vm, emissiveIntensity: 0.4,
    envMapIntensity: 1.5 });
  const sun = new THREE.DirectionalLight(0xf3e4ff, 3); sun.position.set(-5, 8, 9); scene.add(sun);
  const core = new THREE.PointLight(PAL.violetHi, 0, 40, 1.4); core.position.set(...HIT, -1.5); scene.add(core);

  const polys = cells(r), shards = polys.map((p) => {
    const c = [p.reduce((s, v) => s + v[0], 0) / p.length, p.reduce((s, v) => s + v[1], 0) / p.length];
    const mesh = new THREE.Mesh(solid(p, c, r), [mFace, mCry]);
    scene.add(mesh);
    const dx = c[0] - HIT[0], dy = c[1] - HIT[1], d = Math.hypot(dx, dy) + 0.001;
    const push = 1 / (1 + d * 0.22);
    return { mesh, c, d, poly: p,
      v: new THREE.Vector3(dx / d * (3 + 7 * push) * (0.7 + r() * 0.6), dy / d * (3 + 6 * push) * (0.7 + r() * 0.6) + 2.5 * r(),
        -(9 + 30 * push) * (0.7 + r() * 0.6)),
      ax: new THREE.Vector3(-dy / d + (r() - 0.5) * 0.9, dx / d + (r() - 0.5) * 0.9, (r() - 0.5) * 0.7).normalize(),
      w: (2.2 + 4.5 * push) * (0.7 + r() * 0.8), delay: d * 0.02 + r() * 0.03 };
  });
  if (shards.length > 250) throw new Error('za dużo brył');
  // odpryski: drobne kryształy bez obrazu (same boki)
  const bits = new THREE.InstancedMesh(new THREE.OctahedronGeometry(0.09), mCry, 260);
  const bd = [...Array(260)].map(() => { const a = r() * Math.PI * 2, q = Math.pow(r(), 0.8) * 9, s = 3 + r() * 9;
    return { p: new THREE.Vector3(HIT[0] + Math.cos(a) * q, HIT[1] + Math.sin(a) * q, -0.2),
      v: new THREE.Vector3(Math.cos(a) * s, Math.sin(a) * s + 2, -14 + r() * 20), w: 4 + r() * 14, s: 0.4 + r() * 1.5,
      ax: new THREE.Vector3(r() - 0.5, r() - 0.5, r() - 0.5).normalize(), d: q * 0.02 }; });
  scene.add(bits);

  // rysy: światło w szczelinach (krawędzie komórek), rozchodzi się promieniście od uderzenia
  const seg = [];
  shards.forEach((s) => s.poly.forEach((v, i) => seg.push([v, s.poly[(i + 1) % s.poly.length]])));
  const cp = [], cd = [], ce = [];
  for (const [a, b] of seg) {
    const L = Math.hypot(b[0] - a[0], b[1] - a[1]); if (L < 1e-4) continue;
    const m = Math.max(1, Math.ceil(L / 0.25)), nx = -(b[1] - a[1]) / L, ny = (b[0] - a[0]) / L;
    for (let k = 0; k < m; k++) {
      const P = (t, s) => { const x = a[0] + (b[0] - a[0]) * t, y = a[1] + (b[1] - a[1]) * t;
        cd.push(Math.hypot(x - HIT[0], y - HIT[1])); ce.push(s); cp.push(x + nx * s * 0.16, y + ny * s * 0.16, 0.012); };
      const t0 = k / m, t1 = (k + 1) / m;
      P(t0, -1); P(t1, -1); P(t1, 1); P(t0, -1); P(t1, 1); P(t0, 1);
    }
  }
  const cg = new THREE.BufferGeometry();
  cg.setAttribute('position', new THREE.Float32BufferAttribute(cp, 3));
  cg.setAttribute('d', new THREE.Float32BufferAttribute(cd, 1));
  cg.setAttribute('e', new THREE.Float32BufferAttribute(ce, 1));
  const mCrack = new THREE.ShaderMaterial({ transparent: true, depthTest: false, depthWrite: false,
    blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor, side: THREE.DoubleSide,
    uniforms: { front: { value: 0 }, power: { value: 1 }, hi: { value: new THREE.Color(PAL.bone) },
      lo: { value: new THREE.Color(PAL.violet) } },
    vertexShader: 'attribute float d,e;varying float vd,ve;void main(){vd=d;ve=e;'
      + 'gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader: 'uniform float front,power;uniform vec3 hi,lo;varying float vd,ve;void main(){'
      + 'float g=clamp((front-vd)*1.2,0.,1.);float tip=exp(-abs(front-vd)*.9);float a=abs(ve);'
      + 'float c=smoothstep(.2,.02,a),h=pow(1.-a,2.6);float n=1./(1.+vd*.13);'
      + 'gl_FragColor=vec4((hi*c*(.55+tip)+lo*h*(.35+.8*tip))*g*power*n,0.);}' });
  scene.add(new THREE.Mesh(cg, mCrack));
  const crackMesh = scene.children[scene.children.length - 1];

  const mIdF = [], idScene = new THREE.Scene();
  const solidMat = new THREE.MeshBasicMaterial({ color: 0xffffff, toneMapped: false });
  shards.forEach((s, i) => { const m = new THREE.MeshBasicMaterial({ toneMapped: false });
    m.color.setRGB((i + 1) / 255, (i + 1) / 255, (i + 1) / 255, THREE.LinearSRGBColorSpace); mIdF.push(m); });

  function pose(f) {                          // f – klatki (30 kl./s)
    const t = Math.max(0, (f - CRACK) / 30);
    shards.forEach((s) => {
      const q = Math.max(0, t - s.delay), g = 1 - Math.exp(-q * 9);      // szarpnięcie, potem lot
      const wave = Math.pow(Math.min(1, (f + 1) / CRACK), 1.5) * 13;   // czoło rys
      const pre = Math.min(1, Math.max(0, (wave - s.d - 1.5) / 4));
      s.mesh.position.set(s.c[0] + s.v.x * q, s.c[1] + s.v.y * q - 13 * q * q, s.v.z * (q * 0.55 + q * q * 0.9));
      const tilt = 0.035 * pre * Math.exp(-s.d * 0.28);
      s.mesh.quaternion.setFromAxisAngle(s.ax, tilt + s.w * (q * 0.55 * g + q * q * 0.8));
      const gone = Math.min(1, Math.max(0, (f - (CRACK + FLY - 10)) / 9));
      s.mesh.scale.setScalar(Math.max(0.0001, 1 - gone * gone));
    });
    bd.forEach((b, i) => { const q = Math.max(0, t - b.d), on = q > 0 ? b.s * Math.max(0, 1 - q * 1.15) : 0;
      const m = new THREE.Matrix4().compose(b.p.clone().addScaledVector(b.v, q).add(new THREE.Vector3(0, -12 * q * q, 0)),
        new THREE.Quaternion().setFromAxisAngle(b.ax, b.w * q), new THREE.Vector3(on, on * 1.8, on));
      bits.setMatrixAt(i, m); });
    bits.instanceMatrix.needsUpdate = true;
    mCrack.uniforms.front.value = Math.pow(Math.min(1, (f + 1) / CRACK), 1.5) * 13;
    mCrack.uniforms.power.value = t > 0 ? Math.max(0, 1 - t * 9) : 0.6 + 0.5 * f / CRACK;
    crackMesh.visible = mCrack.uniforms.power.value > 0;
    core.intensity = 160 * Math.min(1, f / CRACK) * Math.exp(-t * 4.5);
  }

  const homs = [];
  function hom(s) {                            // ekran (0..1, y w dół) → UV starego ekranu
    s.mesh.updateMatrixWorld(true);
    const M = new THREE.Matrix4().multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse)
      .multiply(s.mesh.matrixWorld).elements;  // kolumnami
    // uv → punkt lokalny: x = (u-.5)*VW - cx, y = (.5-v)*VH - cy
    const col = (k) => new THREE.Vector3(M[k * 4], M[k * 4 + 1], M[k * 4 + 3]);
    const cx = col(0), cy = col(1), cw = col(3);
    const A = cx.clone().multiplyScalar(VIEW_W), B = cy.clone().multiplyScalar(-VIEW_H);
    const C = cw.clone().addScaledVector(cx, -VIEW_W / 2 - s.c[0]).addScaledVector(cy, VIEW_H / 2 - s.c[1]);
    const P = new THREE.Matrix3().set(A.x, B.x, C.x, A.y, B.y, C.y, A.z, B.z, C.z);
    const toScr = new THREE.Matrix3().set(0.5, 0, 0.5, 0, -0.5, 0.5, 0, 0, 1);   // ndc → ekran 0..1, y w dół
    const inv = toScr.multiply(P).invert().elements;
    const n = Math.max(...inv.map(Math.abs)) || 1;
    return Array.from(inv, (v) => v / n);      // kolumnami
  }

  const N = CRACK + FLY;
  return {
    frames: N,
    render(f, samples) {
      const jr = rng(5);
      const rgb = accumulate(renderer, samples || SAMPLES, (i, m) => {
        pose(f + (i + 0.5) / m * SHUTTER);
        cam.setViewOffset(W, H, jr() - 0.5, jr() - 0.5, W, H);
        renderer.render(scene, cam);
      });
      cam.clearViewOffset(); pose(f);
      // numery brył – bez wygładzania (próbka w środku piksela)
      const rt = new THREE.WebGLRenderTarget(W, H, { samples: 0 });
      const old = shards.map((s) => s.mesh.material);
      shards.forEach((s, i) => { s.mesh.material = [mIdF[i], solidMat]; });
      const vis = crackMesh.visible, bm = bits.material; crackMesh.visible = false; bits.material = solidMat;
      const tm = renderer.toneMapping; renderer.toneMapping = THREE.NoToneMapping;
      renderer.setRenderTarget(rt); renderer.clear(); renderer.render(scene, cam);
      const buf = new Uint8Array(W * H * 4); renderer.readRenderTargetPixels(rt, 0, 0, W, H, buf);
      renderer.setRenderTarget(null); renderer.toneMapping = tm; rt.dispose();
      shards.forEach((s, i) => { s.mesh.material = old[i]; }); crackMesh.visible = vis; bits.material = bm;
      homs[f] = shards.map(hom);
      return { rgb: toPng(rgb, (x, y, z) => [x, y, z]), ids: toPng({ sum: buf, w: W, h: H }, (x) => [x, x, x]) };
    },
    data: () => ({ shards: shards.length, homs }),
  };
}
