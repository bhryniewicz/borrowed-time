// DUSZE: okuta teczka akt na ołtarzu. W skórę od środka wpychają się twarze, palce podważają wieko → pasy pękają jeden
// po drugim → wieko odskakuje (HIT): zielony blask, akta w powietrzu, jedna dusza z krzykiem przelatuje tuż przed
// kamerą → reszta krąży nad teczką wirem → wir zwija się w jeden zielony kłąb (stąd lecą żetony).
import { THREE, stage, PAL, sculpt, surfaceZ, rng, V, clamp, lerp, seg, smooth, inC, outC, kick, fbm, mapTex, CAM_Z, FOV, W, H } from '../malarski.js';

const T = { hit: 0.80, slow: 1.10, out: 1.53, end: 1.80 };
const FLOOR = -4.3, TOP = -1.95;                         // posadzka, blat ołtarza
const CW = 6.0, CD = 2.7, LOW = 1.65, LID = 1.25;        // teczka: szerokość, głębokość, dół, wieko
const SEAM = TOP + 0.1 + LOW, BALL = V(0, 1.1, 0.6);     // szpara wieka; punkt, w który zwija się wir
const SNAP = [0.64, 0.44], STRAP = 1.32;                 // pęknięcie lewego i prawego pasa; ich położenie

const ell = (x, y, z, c, r) => { const q = Math.hypot((x - c[0]) / r[0], (y - c[1]) / r[1], (z - c[2]) / r[2]); return (q - 1) * Math.min(...r); };
const cap = (x, y, z, a, b, ra, rb) => { const p = [x - a[0], y - a[1], z - a[2]], d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], h = clamp((p[0] * d[0] + p[1] * d[1] + p[2] * d[2]) / (d[0] ** 2 + d[1] ** 2 + d[2] ** 2));
  return Math.hypot(p[0] - d[0] * h, p[1] - d[1] * h, p[2] - d[2] * h) - lerp(ra, rb, h); };
const sm = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * 0.25; };
const sub = (a, b, k) => -sm(-a, b, k);
const bev = (w, h, d, r = 0.08) => { const s = new THREE.Shape(), a = w / 2 - r, b = h / 2 - r;
  s.moveTo(-a, -b - r); s.lineTo(a, -b - r); s.lineTo(a + r, -b); s.lineTo(a + r, b); s.lineTo(a, b + r); s.lineTo(-a, b + r); s.lineTo(-a - r, b); s.lineTo(-a - r, -b); s.closePath();
  const g = new THREE.ExtrudeGeometry(s, { depth: d - 2 * r, bevelSize: r, bevelThickness: r, bevelSegments: 1, bevelOffset: -r }); g.translate(0, 0, -d / 2 + r); return g; };

// --- twarz duszy: wychudzona ludzka głowa – mocne łuki brwi, zapadnięte policzki, zjedzony nos, zęby w rozwartych ustach.
// o: jaw – opuszczenie żuchwy, m – usta [szer., wys.], tilt – opadanie oczu, w – szerokość czaszki
const mouthY = (o) => -0.46 - o.jaw * 0.22;
const faceSolid = (x, y, z, o) => { const X = Math.abs(x);
  let d = ell(x, y, z, [0, 0.36, -0.08], [0.62 * o.w, 0.66, 0.72]);
  d = sm(d, ell(x, y, z, [0, -0.3, 0.2], [0.4, 0.42, 0.4]), 0.22);                                           // szczęka górna
  d = sm(d, ell(x, y, z, [0, -0.72 - o.jaw * 0.4, 0.2], [0.34, 0.27, 0.32]), 0.24);                          // broda
  d = sm(d, ell(x, y, z, [0, mouthY(o), 0.14], [0.4, o.m[1] + 0.12, 0.42]), 0.1);                            // głębia ust
  d = sm(d, cap(X, y, z, [0.47, -0.2, 0.12], [0.24, -0.78 - o.jaw * 0.36, 0.22], 0.12, 0.13), 0.14);         // gałęzie żuchwy
  d = sm(d, cap(X, y, z, [0.54, -0.02, 0.2], [0.28, -0.13, 0.58], 0.1, 0.1), 0.12);                          // łuki jarzmowe
  d = sm(d, cap(X, y, z, [0.5, 0.38 - o.tilt * 0.12, 0.42], [0.1, 0.36 + o.tilt * 0.06, 0.64], 0.085, 0.1), 0.1);   // brwi
  d = sm(d, cap(x, y, z, [0, 0.3, 0.62], [0, 0.06, 0.73], 0.065, 0.075), 0.08);                             // nasada nosa
  d = sub(d, ell(X, y, z, [0.45, -0.42, 0.46], [0.15, 0.26, 0.24]), 0.12);
  d += 0.022 * Math.sin(y * 30 + X * 9) * clamp((y - 0.5) * 6) * clamp(z * 3) + 0.02 * Math.sin(X * 42 - y * 13) * clamp((-0.05 - y) * 4) * clamp(z * 3);   // zmarszczki
  return d; };
const teeth = (x, y, z, o) => { let d = 9; for (let i = 0; i < 3; i++) for (const q of [1, -1]) { const X = Math.abs(x), a = 0.052 + i * 0.1; if (a > o.m[0] + 0.05) continue;
  d = Math.min(d, ell(X, y, z, [a, mouthY(o) + q * (o.m[1] - 0.045 - a * a * 1.3), 0.56 - a * a * 1.7], [0.044, 0.09, 0.05])); } return d; };
const faceF = (o) => (x, y, z) => { const X = Math.abs(x); let d = faceSolid(x, y, z, o);
  d = sub(d, ell(X, y + (X - 0.27) * o.tilt, z, [0.27, 0.16, 0.64], [0.165, 0.15, 0.3]), 0.05);
  d = sub(d, ell(X, y, z, [0.05, -0.1, 0.72], [0.055, 0.1, 0.16]), 0.04);
  d = sub(d, ell(x, y, z, [0, mouthY(o), 0.52], [o.m[0], o.m[1], 0.4]), 0.05); return Math.min(d, teeth(x, y, z, o)); };
const KINDS = [{ jaw: 0.75, m: [0.27, 0.35], tilt: 0.25, w: 1 }, { jaw: 0.15, m: [0.29, 0.2], tilt: 0.6, w: 1.06 }, { jaw: 0.5, m: [0.26, 0.29], tilt: -0.3, w: 0.94 }];
function faceGeo(o, step = 0.045) {
  const g = sculpt(faceF(o), [-0.9, -1.6, -0.95], [0.9, 1.2, 1.05], step), p = g.attributes.position, h = new Float32Array(p.count);
  for (let i = 0; i < p.count; i++) { const a = [p.getX(i), p.getY(i), p.getZ(i), o]; h[i] = teeth(...a) < 0.02 ? 0 : clamp(-faceSolid(...a) / 0.15); }
  g.setAttribute('hole', new THREE.BufferAttribute(h, 1)); g.setAttribute('len', new THREE.BufferAttribute(new Float32Array(p.count), 1)); g.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(p.count * 2), 2)); return g;
}

const PRE = { blending: THREE.CustomBlending, blendEquation: THREE.AddEquation, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, blendSrcAlpha: THREE.OneFactor, blendDstAlpha: THREE.OneMinusSrcAlphaFactor };
const lin = (c) => { const q = new THREE.Color(c); return new THREE.Vector3(q.r, q.g, q.b); };
/** Ciało duszy: półprzezroczyste, światło z lewej-góry, jaśniejszy brzeg, dziury ciemne; ogon rwie się na pasma. */
function soulMat(tex) {
  return new THREE.ShaderMaterial({ uniforms: { n: { value: tex }, a: { value: 1 }, seed: { value: 0 }, hot: { value: 0 }, lo: { value: lin(0x0b2214) }, mid: { value: lin(0x437a4b) }, hi: { value: lin(0xa6e2a0) }, op: { value: 0 } },
    vertexShader: `attribute float hole, len; varying vec3 vN, vP, vO; varying float vH, vL; varying vec2 vU;
      void main() { vO = position; vH = hole; vL = len; vU = uv; vN = normalize(normalMatrix * normal); vec4 q = modelViewMatrix * vec4(position, 1.); vP = q.xyz; gl_Position = projectionMatrix * q; }`,
    fragmentShader: `uniform sampler2D n; uniform float a, seed, hot, op; uniform vec3 lo, mid, hi; varying vec3 vN, vP, vO; varying float vH, vL; varying vec2 vU;
      void main() { vec3 N = normalize(vN), E = normalize(-vP); float f = 1. - abs(dot(N, E)), l = max(dot(N, normalize(vec3(-.5, .68, .5))), 0.);
        float s = texture2D(n, vec2(vU.x * 3. + seed, vU.y * .55 + seed)).r * .6 + texture2D(n, vec2(vU.x * 7. + seed, vU.y * 1.1)).g * .4;
        float g = texture2D(n, vO.xy * vec2(.55, .16) + seed + vO.z * .1).r * .7 + texture2D(n, vO.xy * vec2(2.2, .5) + seed).g * .3; if (vL < .001) l *= .55 + smoothstep(.38, .6, g) * .6;
        vec3 c = mix(lo, mid, smoothstep(0., .8, l + f * .4)); c = mix(c, hi, smoothstep(.6, 1.1, l + pow(f, 2.5) * .5 + hot * .15)); c *= 1. + hot * .7; if (vL < .001) { float v = abs(texture2D(n, vO.xy * vec2(.42, .3) + vO.z * .15 + seed).r - .5); c *= 1. - .5 * smoothstep(.022, .004, v); }
        float al = mix(max(.93, op), 1., max(f, l));
        if (vL > .001) { float t = smoothstep(.45 - (1. - vL) * .3, .56 - (1. - vL) * .2, s + .02); al = t * (1. - smoothstep(.45, 1., vL)) * .62; c = mix(c, mix(lo, hi, smoothstep(.35, .68, s)) * (1.1 - vL * .4), .75); }
        c = mix(c, vec3(.002, .008, .004), smoothstep(.05, .5, vH)); al = mix(al, 1., smoothstep(.1, .5, vH)); float ey = smoothstep(.055, .012, distance(vec2(abs(vO.x), vO.y * .8), vec2(.262, .125))) * step(.25, vH) * step(vL, .001); c += vec3(.35, 1.1, .35) * ey * (1. - .72 * op);
        al *= a; if (al < .01) discard; gl_FragColor = vec4(c * al, al); }`,
    transparent: true, side: THREE.DoubleSide, ...PRE });
}
/** Dusza = twarz + ogon ciągnięty po torze lotu. set(path, t, camPos, { s, a, hot, tail }) */
function makeSoul(S, geo, tex, i) {
  const N = 18, M = 14, m = soulMat(tex), dep = new THREE.MeshBasicMaterial({ colorWrite: false }), g = new THREE.Group(); m.uniforms.seed.value = i * 0.37;
  S.scene.add(g); const pre = new THREE.Mesh(geo, dep), head = new THREE.Mesh(geo, m); pre.renderOrder = 40 + i * 3; head.renderOrder = 41 + i * 3; g.add(pre, head); g.matrixAutoUpdate = false;
  const tg = new THREE.BufferGeometry(), pos = new Float32Array((N + 1) * (M + 1) * 3), len = new Float32Array((N + 1) * (M + 1)), uv = new Float32Array((N + 1) * (M + 1) * 2), ix = [];
  for (let a = 0; a <= N; a++) for (let b = 0; b <= M; b++) { const k = a * (M + 1) + b; len[k] = 0.002 + a / N; uv[k * 2] = b / M; uv[k * 2 + 1] = a / N; if (a < N && b < M) ix.push(k, k + 1, k + M + 1, k + 1, k + M + 2, k + M + 1); }
  tg.setAttribute('position', new THREE.BufferAttribute(pos, 3)); tg.setAttribute('len', new THREE.BufferAttribute(len, 1)); tg.setAttribute('hole', new THREE.BufferAttribute(new Float32Array(len.length), 1)); tg.setAttribute('uv', new THREE.BufferAttribute(uv, 2)); tg.setIndex(ix);
  const tail = new THREE.Mesh(tg, m.clone()); tail.material.uniforms = m.uniforms; tail.material.depthWrite = false; tail.frustumCulled = false; tail.renderOrder = 10 + i; S.scene.add(tail);
  const r = rng(70 + i), rag = [...Array(M + 1)].map(() => 0.72 + r() * 0.5); rag[M] = rag[0];
  const locks = [...Array(7)].map((_, j) => ({ a: lerp(-0.4, 3.54, (j + r() * 0.8) / 7), r: 0.03 + r() * 0.04, p: r() * 6 }));
  return (path, t, cam, { s = 1, a = 1, hot = 0, dur = 0.3, up0 = 0.9, turn = 0.16, op = 0, hair = null }) => {
    const on = a > 0.01 && s > 0.02; g.visible = tail.visible = on; if (!on) return; m.uniforms.a.value = a; m.uniforms.hot.value = hot; m.uniforms.op.value = op;
    const P = path(t), vel = P.clone().sub(path(t - 0.02)); if (vel.lengthSq() < 1e-6) vel.set(0, 1, 0); vel.normalize();
    const f = cam.clone().sub(P).normalize().addScaledVector(vel, turn).normalize(), up = vel.clone().add(V(0, up0, 0)); if (up.lengthSq() < 0.05) up.set(0, 1, 0);
    const x = up.cross(f).normalize(), y = f.clone().cross(x).normalize(); g.matrix.makeBasis(x, y, f).scale(V(s, s, s)).setPosition(P); g.matrixWorldNeedsUpdate = true;
    const root = P.clone().addScaledVector(y, -0.25 * s).addScaledVector(f, -0.42 * s), c = [];
    for (let k = 0; k <= N; k++) { const u = k / N, q = path(t - dur * u), w = smooth(clamp(u / 0.35)); q.addScaledVector(y, -s * 1.5 * u * (1 - w * 0.5)); c.push(root.clone().addScaledVector(y, -s * 1.7 * u).lerp(q, w)); }
    for (let k = 0; k <= N; k++) { const u = k / N, tan = c[Math.min(N, k + 1)].clone().sub(c[Math.max(0, k - 1)]).normalize(), sx = tan.clone().cross(f); if (sx.lengthSq() < 1e-4) sx.copy(x); sx.normalize(); const sz = sx.clone().cross(tan);
      const R = s * lerp(0.62, 0.04, u ** 0.6) * (1 + 0.18 * Math.sin(u * 9 - t * 9 + i)) * (0.55 + 0.45 * smooth(clamp(u / 0.12 + 0.4)));
      for (let b = 0; b <= M; b++) { const an = b / M * Math.PI * 2, q = lerp(1, rag[b], clamp(u * 3)) * R, o = (k * (M + 1) + b) * 3; for (const [j, e] of ['x', 'y', 'z'].entries()) pos[o + j] = c[k][e] + sx[e] * Math.cos(an) * q + sz[e] * Math.sin(an) * q * 0.7; } }
    tg.attributes.position.needsUpdate = true; tg.computeVertexNormals();
    if (hair) locks.forEach((l, j) => { const h0 = P.clone().addScaledVector(x, Math.cos(l.a) * 0.52 * s).addScaledVector(y, (0.42 + 0.42 * Math.sin(l.a)) * s).addScaledVector(f, -0.12 * s), n = 9; let q0 = h0;      // włosy ciągną się za głową
      for (let e = 1; e <= n; e++) { const u = e / n, q = path(t - dur * 0.75 * u).add(h0).sub(P).addScaledVector(y, -s * 1.1 * u).addScaledVector(x, Math.cos(l.a) * s * (0.25 * u + 0.12 * Math.sin(u * 7 - t * 11 + l.p) * u)); const w = (v) => s * l.r * (1 - v) ** 0.7 * a; hair.put(q0, q, w((e - 1) / n), w(u), 0.05); q0 = q; } });
  };
}

/** Wstęga o szerokości w wzdłuż punktów [y, z] (pasy teczki); at(punkty) przestawia. */
function ribbon(S, w, n, m, parent, x) {
  const g = new THREE.BoxGeometry(w, 1, 0.09, 2, n, 1), rest = g.attributes.position.array.slice(), q = S.mesh(g, m, parent, x, 0, 0);
  return (pt) => { const a = g.attributes.position; for (let i = 0; i < a.count; i++) { const u = clamp(rest[i * 3 + 1] + 0.5), p = pt(u), e = pt(Math.min(1, u + 0.02)), d = pt(Math.max(0, u - 0.02)), l = Math.hypot(e[0] - d[0], e[1] - d[1]) || 1, z = rest[i * 3 + 2];
    a.setXYZ(i, rest[i * 3] + (p[2] || 0), p[0] - (e[1] - d[1]) / l * z, p[1] + (e[0] - d[0]) / l * z); } a.needsUpdate = true; g.computeVertexNormals(); };
}

function makeCase(S, tex, r) {
  const { mat, mesh, scene } = S, g = new THREE.Group(), lid = new THREE.Group(); scene.add(g); g.position.y = TOP + 0.1; g.add(lid); lid.position.set(0, LOW, -CD / 2);
  const hide = mat(0x74201f, { stain: 0x2a0a10, stainK: 0.8, rough: 0.55, metal: 0, bump: 4, rep: 0.35 }), strap = mat(0x8a6a60, { stain: 0x3a201e, stainK: 0.7, rough: 0.6, metal: 0, bump: 3, rep: 0.8 });
  const steel = mat(0x8d8490, { stain: 0x3a2428, stainK: 0.7, rough: 0.42, metal: 0.45, bump: 3 }), dark = mat(0x18211b, { stainK: 0, rough: 0.9, metal: 0, bump: 5 }), hd = mat(0x4a4452, { rough: 0.45, metal: 0.45 });
  // przód dolnej połowy: siatka, w którą od środka wpychają się twarze
  const fg = new THREE.PlaneGeometry(CW - 0.1, LOW, 150, 42), fp = fg.attributes.position, rest = fp.array.slice(), press = [new Float32Array(fp.count), new Float32Array(fp.count)], K = 0.68;
  [-1, 1].forEach((q, j) => { const f = faceF(KINDS[j ? 0 : 1]); for (let i = 0; i < fp.count; i++) { const x = (rest[i * 3] - q * 2.18) / K * (j ? 1 : 1), y = rest[i * 3 + 1] / K - 0.24; if (Math.abs(x) > 0.95) continue; const z = surfaceZ((a, b, c) => f(a * 0.96 + b * 0.12 * q, b, c), x, y, 1.2); press[j][i] = z < -1 ? 0 : clamp((z + 0.25) * 0.95, 0, 1.1); } });
  // skóra napina się wokół twarzy – rozmycie brzegów wysokości
  for (const h of press) for (let k = 0; k < 4; k++) { const o = h.slice(), s = 151; for (let i = s + 1; i < h.length - s - 1; i++) h[i] = Math.max(o[i] * 0.955, (o[i - 1] + o[i + 1] + o[i - s] + o[i + s]) / 4); }
  const win = (i) => smooth(clamp((LOW / 2 - Math.abs(rest[i * 3 + 1])) / 0.22)) * smooth(clamp((CW / 2 - 0.05 - Math.abs(rest[i * 3])) / 0.2));
  const front = mesh(fg, hide, g, 0, LOW / 2, CD / 2);
  mesh(bev(CW, LOW, 0.14, 0.05), hide, g, 0, LOW / 2, -CD / 2 + 0.07); for (const q of [-1, 1]) { const w = mesh(bev(CD, LOW, 0.14, 0.05), hide, g, q * (CW / 2 - 0.07), LOW / 2, 0); w.rotation.y = Math.PI / 2; }
  mesh(bev(CW, 0.14, CD, 0.05), hide, g, 0, 0.07, 0); mesh(new THREE.BoxGeometry(CW - 0.3, 0.05, CD - 0.3), dark, g, 0, 0.2, 0);
  for (const [y, p] of [[LOW - 0.07, g], [0.07, lid]]) mesh(bev(CW + 0.06, 0.13, 0.12, 0.03), steel, p, 0, y, p === g ? CD / 2 + 0.02 : CD + 0.02);      // okucie szpary
  // wieko
  mesh(bev(CW, LID, 0.14, 0.05), hide, lid, 0, LID / 2, CD - 0.05); mesh(bev(CW, LID, 0.14, 0.05), hide, lid, 0, LID / 2, 0.07); for (const q of [-1, 1]) { const w = mesh(bev(CD, LID, 0.14, 0.05), hide, lid, q * (CW / 2 - 0.07), LID / 2, CD / 2); w.rotation.y = Math.PI / 2; }
  mesh(bev(CW, 0.16, CD, 0.06), hide, lid, 0, LID - 0.05, CD / 2); mesh(new THREE.BoxGeometry(CW - 0.3, 0.05, CD - 0.3), dark, lid, 0, LID - 0.17, CD / 2);
  // narożniki z nitami, szwy
  for (const q of [-1, 1]) for (const [p, y, z] of [[g, 0.27, CD / 2], [lid, LID - 0.27, CD]]) { mesh(bev(0.62, 0.62, 0.62, 0.14), steel, p, q * (CW / 2 - 0.24), y, z - 0.22); const b = mesh(new THREE.SphereGeometry(0.08, 10, 8), hd, p, q * (CW / 2 - 0.26), y, z + 0.1); b.scale.z = 0.6; }
  for (const [p, y, z] of [[g, 0.16, CD / 2 + 0.01], [lid, LID - 0.16, CD + 0.03]]) for (let i = 0; i < 24; i++) { const x = (i - 11.5) * 0.205; if (Math.abs(Math.abs(x) - STRAP) < 0.3) continue; mesh(new THREE.BoxGeometry(0.11, 0.035, 0.03), strap, p, x, y, z); }
  const hp = new THREE.CatmullRomCurve3([[-0.95, 0], [-0.95, 0.42], [-0.62, 0.62], [0.62, 0.62], [0.95, 0.42], [0.95, 0]].map(([x, y]) => V(x, LID + y, CD / 2 + 0.5))); mesh(new THREE.TubeGeometry(hp, 40, 0.13, 10), hd, lid);
  for (const q of [-1, 1]) mesh(bev(0.5, 0.18, 0.5, 0.05), steel, lid, q * 0.95, LID + 0.08, CD / 2 + 0.5);
  // pasy: górny na wieku, dolny na teczce, klamra na szparze
  const belts = [-1, 1].map((q, j) => { const up = ribbon(S, 0.5, 16, strap, lid, q * STRAP), lo = ribbon(S, 0.5, 16, strap, g, q * STRAP), b = new THREE.Group(); scene.add(b);
    mesh(bev(0.52, CD, 0.09, 0.03), strap, lid, q * STRAP, LID + 0.06, CD / 2).rotation.x = Math.PI / 2;
    for (const [w, h, x, y] of [[0.78, 0.13, 0, 0.33], [0.78, 0.13, 0, -0.33], [0.13, 0.7, 0.33, 0], [0.13, 0.7, -0.33, 0]]) mesh(bev(w, h, 0.16, 0.03), steel, b, x, y, 0); mesh(bev(0.09, 0.66, 0.1, 0.02), hd, b, 0, 0.02, 0.09);
    return { q, up, lo, b, at: SNAP[j], w: V(5 + r() * 5, 3 * q, 7 * q), v: V(q * 3.2, 4.4, 9) }; });
  // zapadka-czaszka na dolnej połowie
  const sk = (x, y, z) => { const X = Math.abs(x); let d = ell(x, y, z, [0, 0.3, 0], [0.78, 0.72, 0.62]); d = sm(d, ell(X, y, z, [0.42, -0.1, 0.3], [0.2, 0.16, 0.2]), 0.15); d = sm(d, ell(x, y, z, [0, -0.32, 0.28], [0.4, 0.3, 0.34]), 0.2); d = sm(d, ell(X, y, z, [0.28, 0.4, 0.5], [0.22, 0.08, 0.12]), 0.12);
    d = sub(d, ell(X, y, z, [0.29, 0.13, 0.6], [0.2, 0.19, 0.3]), 0.05); return sub(d, ell(x, y, z, [0, -0.13, 0.66], [0.08, 0.13, 0.14]), 0.04); };
  const skG = new THREE.Group(); g.add(skG); skG.position.set(0, LOW - 0.1, CD / 2 + 0.16); skG.scale.setScalar(0.86); const bone = mat(0xbfa79c, { stain: 0x5a3c36, stainK: 0.45, rough: 0.6, metal: 0, bump: 3, rep: 0.7 });
  const sg = sculpt(sk, [-0.95, -0.8, -0.75], [0.95, 1.15, 0.95], 0.045), sp = sg.attributes.position, su = new Float32Array(sp.count * 2); for (let i = 0; i < sp.count; i++) { su[i * 2] = sp.getX(i); su[i * 2 + 1] = sp.getY(i) + sp.getZ(i) * 0.6; } sg.setAttribute('uv', new THREE.BufferAttribute(su, 2)); mesh(sg, bone, skG);
  const black = new THREE.MeshBasicMaterial({ color: 0x050407 }), eyes = [-1, 1].map((q) => { const e = new THREE.Mesh(new THREE.SphereGeometry(0.06, 12, 10), new THREE.MeshBasicMaterial({ color: 0xff2020 })); e.position.set(q * 0.29, 0.12, 0.6); skG.add(e); mesh(new THREE.SphereGeometry(0.2, 14, 12), black, skG, q * 0.29, 0.13, 0.42); return e; }); for (const q of [-1, 1]) { const n = mesh(new THREE.SphereGeometry(0.07, 10, 8), black, skG, q * 0.05, -0.12, 0.56); n.scale.set(0.8, 1.6, 0.6); }
  const jaw = new THREE.Group(); skG.add(jaw); jaw.position.set(0, -0.52, 0.03); const jg = sculpt((x, y, z) => sub(ell(x, y, z, [0, -0.22, 0.2], [0.42, 0.22, 0.36]), ell(x, y, z, [0, 0.02, 0.1], [0.3, 0.2, 0.32]), 0.04), [-0.6, -0.6, -0.3], [0.6, 0.2, 0.7], 0.045); jg.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(jg.attributes.position.count * 2).map((_, i) => jg.attributes.position.array[i >> 1] * 0.8), 2)); mesh(jg, bone, jaw);
  for (let i = 0; i < 6; i++) { const x = (i - 2.5) * 0.115, z = 0.6 - x * x * 1.6; mesh(bev(0.095, 0.17, 0.09, 0.02), bone, skG, x, -0.58, z - 0.02); mesh(bev(0.09, 0.15, 0.09, 0.02), bone, jaw, x, 0.0, z - 0.1); }
  // wnętrze: warstwa światła
  const fire = new THREE.ShaderMaterial({ uniforms: { n: { value: tex }, k: { value: 0 }, t: { value: 0 } }, vertexShader: 'varying vec2 u; void main() { u = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'uniform sampler2D n; uniform float k, t; varying vec2 u; void main() { float v = texture2D(n, u * vec2(1.3, .5) + vec2(t * .3, t * .5)).r; vec3 c = mix(vec3(.05, .25, .1), vec3(.55, 1., .5), smoothstep(.35, .7, v)); gl_FragColor = vec4(c * k, 1.); }' });
  const glow = new THREE.Mesh(new THREE.PlaneGeometry(CW - 0.3, CD - 0.25), fire); glow.rotation.x = -Math.PI / 2; glow.position.y = LOW - 0.3; g.add(glow);
  const slit = new THREE.Mesh(new THREE.PlaneGeometry(CW - 0.3, 0.8), fire); slit.position.set(0, LOW, CD / 2 - 0.2); g.add(slit);
  return { g, lid, front, skG, jaw, eyes, fire, slit, set(t, open, rattle, pushes) {
    const h = t - T.hit, L = LOW; lid.rotation.x = -(open + rattle);
    for (let i = 0; i < fp.count; i++) fp.array[i * 3 + 2] = rest[i * 3 + 2] + press[0][i] * pushes[0] * 0.62 * win(i) + press[1][i] * pushes[1] * 0.62 * win(i) + 0.05 * Math.sin((rest[i * 3 + 1] / LOW + 0.5) * Math.PI) * (pushes[0] + pushes[1]);
    fp.needsUpdate = true; fg.computeVertexNormals();
    for (const e of belts) { const a = t - e.at, k = a < 0 ? 0 : 1 - Math.exp(-a * 16), wob = a < 0 ? 0 : Math.sin(a * 26) * Math.exp(-a * 5);
      const A = k * 2.3 + wob * 0.9, B = k * 1.5 - wob * 0.6, arc = (y0, z0, len, dir, ang) => (u) => { const n = 8; let y = y0, z = z0; for (let i = 0; i < n * u; i++) { const s = Math.min(1, n * u - i), th = ang * (i + 0.5) / n * 1.5; y += dir * Math.cos(th) * len / n * s; z += Math.sin(th) * len / n * s; } return [y, z, k * e.q * 0.25 * u * u]; };
      e.up(arc(LID - 0.02, CD + 0.08, LID + 0.1, -1, A)); e.lo(arc(0.03, CD / 2 + 0.08, L - 0.02, 1, B));
      const f = Math.max(0, a), p = V(e.q * STRAP, SEAM + 0.02 + rattle * 1.0, CD / 2 + 0.2); e.b.position.set(p.x + e.v.x * f, p.y + e.v.y * f - 13 * f * f, p.z + e.v.z * f); e.b.rotation.set(e.w.x * f, e.w.y * f, e.w.z * f); e.b.visible = e.b.position.y > FLOOR; }
    const bite = h < 0 ? 0.12 * Math.abs(Math.sin(t * 38)) * seg(t, 0.2, T.hit) : 0.75 * outC(seg(h, 0, 0.08)); jaw.rotation.x = bite; jaw.position.y = -0.52 - bite * 0.2;
    const gr = smooth(seg(t, 0.3, 0.7)); for (const e of eyes) { e.material.color.setRGB(lerp(1, 0.16, gr), lerp(0.05, 0.72, gr), lerp(0.05, 0.2, gr)); e.scale.setScalar(1 + 0.15 * gr); }
  } };
}

export function make() {
  const S = stage({ tint: 0x3f9a50, rim: 0x55d868, key: 3.1, exposure: 1.05 }), r = rng(29), R = (a, b) => lerp(a, b, r()), { scene, mat, mesh } = S;
  const n1 = fbm(256, 31, 6, 5), n2 = fbm(256, 32, 9, 5), tex = mapTex(256, (i) => [n1[i], n2[i], 0]);
  const box = makeCase(S, tex, r);
  S.backdrop({ glow: 0x1f4a2c, mist: 0x2a2440, at: [0.5, 0.42], r: 0.32, draw(x, w, h) { x.fillStyle = '#000'; x.strokeStyle = '#000';           // kaplica: łuki, kolumny, łańcuchy
    for (const [a, b] of [[-20, 105], [215, 282], [742, 809], [919, 1050]]) { x.fillRect(a, 0, b - a, h * 0.86); x.fillRect(a - 14, 190, b - a + 28, 22); x.fillRect(a - 16, h * 0.78, b - a + 32, 40); }
    x.lineWidth = 30; for (const [cx, w2] of [[160, 58], [512, 236], [864, 58]]) { x.beginPath(); x.moveTo(cx - w2, 200); x.quadraticCurveTo(cx - w2 * 0.9, 70, cx, 12); x.quadraticCurveTo(cx + w2 * 0.9, 70, cx + w2, 200); x.stroke(); } x.fillRect(0, 0, w, 24);
    x.lineWidth = 12; for (const cx of [430, 512, 594]) { x.beginPath(); x.moveTo(cx, 60); x.lineTo(cx, 470); x.stroke(); } for (const y of [190, 330]) { x.beginPath(); x.moveTo(280, y); x.lineTo(745, y); x.stroke(); }     // okno za ołtarzem
    const ch = (cx, y1) => { x.lineWidth = 7; for (let y = 0, i = 0; y < y1; y += 24, i++) { x.beginPath(); x.ellipse(cx, y, i % 2 ? 3 : 10, 17, 0, 0, 7); x.stroke(); } x.fillRect(cx - 24, y1, 48, 8); x.beginPath(); x.ellipse(cx, y1 + 34, 26, 30, 0, 0, 7); x.fill(); }; ch(338, 215); ch(692, 150); ch(150, 300); } });
  // --- ołtarz: blat i kamienny blok, świece
  const stone = mat(0x3b3547, { stain: 0x1c1a24, stainK: 0.7, rough: 0.85, metal: 0, bump: 9, rep: 0.3 }), wax = mat(0xa8968c, { stain: 0x5a4848, stainK: 0.5, rough: 0.6, metal: 0, bump: 2 });
  mesh(bev(9.6, 0.42, 4.4, 0.12), stone, scene, 0, TOP - 0.21, 0); mesh(bev(8.9, 0.3, 3.9, 0.1), stone, scene, 0, TOP - 0.55, 0); mesh(bev(8.2, 2.2, 3.4, 0.12), stone, scene, 0, TOP - 1.6, 0);
  for (const x of [-3.7, -1.25, 1.25, 3.7]) mesh(bev(0.5, 1.9, 0.3, 0.08), stone, scene, x, TOP - 1.65, 1.75);
  const floor = mesh(new THREE.CircleGeometry(10, 48), mat(0x211c29, { stainK: 0.3, rough: 0.9, bump: 8, rep: 5 })); floor.rotation.x = -Math.PI / 2; floor.position.y = FLOOR; floor.scale.y = 0.75;
  floor.material.transparent = true; floor.material.onBeforeCompile = (s) => { s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec2 vQ;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvQ = position.xy;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec2 vQ;').replace('#include <opaque_fragment>', '#include <opaque_fragment>\ngl_FragColor.a *= smoothstep(9.4, 3., length(vQ) + sin(atan(vQ.y, vQ.x) * 7.) * .5);'); };
  const candles = [[-4.15, 1.15, 0.95, 0.2], [-3.75, 0.65, 0.1, 0.17], [4.05, 0.95, 0.9, 0.2], [4.35, 1.55, 0.05, 0.18], [-4.4, 1.7, -0.3, 0.17]].map(([x, h, z, q], i) => { const c = mesh(new THREE.CylinderGeometry(q * 0.92, q * 1.08, h, 14, 5), wax, scene, x, TOP + h / 2, z); const a = c.geometry.attributes.position; for (let k = 0; k < a.count; k++) { const s = 1 + 0.12 * Math.sin(k * 2.7 + i); a.setX(k, a.getX(k) * s); a.setZ(k, a.getZ(k) * s); } c.geometry.computeVertexNormals();
    for (let k = 0; k < 4; k++) { const b = mesh(new THREE.SphereGeometry(0.07, 8, 8), wax, scene, x + Math.sin(k * 1.9 + i) * q, TOP + h - 0.1 - k * 0.13, z + Math.abs(Math.cos(k * 1.9 + i)) * q); b.scale.y = 2.6; } return { p: V(x, TOP + h + 0.16, z), ph: i * 1.7 }; });

  // --- światło
  const lamp = new THREE.PointLight(0x58e070, 0, 15, 1.5); lamp.position.set(0, SEAM + 0.3, -0.35); scene.add(lamp);
  const flash = new THREE.PointLight(0x9cf0a0, 0, 16, 1.4); flash.position.set(0, SEAM + 1.6, 2.2); scene.add(flash);
  // smugi blasku z teczki: wachlarz liczony z kąta, tło za bryłami
  const rayM = new THREE.ShaderMaterial({ uniforms: { n: { value: tex }, k: { value: 0 }, t: { value: 0 }, w: { value: 1 } }, vertexShader: 'varying vec2 p; void main() { p = position.xy; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: `uniform sampler2D n; uniform float k, t, w; varying vec2 p;
      void main() { vec2 q = p; q.x *= 1. - .5 * smoothstep(0., 6., q.y) * 0.; float x = q.x / (2.4 + max(q.y, 0.) * w), d = length(q);
        float s = texture2D(n, vec2(x * .16 + .3, t * .09)).r * .6 + texture2D(n, vec2(x * .42, .6 - t * .13)).g * .4; s = smoothstep(.42, .72, s);
        float e = smoothstep(1., .35, abs(x)) * smoothstep(-.3, .5, q.y) * exp(-q.y * .2); gl_FragColor = vec4(vec3(.14, .52, .2) * (.25 + s) * e * k, 0.); }`,
    transparent: true, depthTest: false, depthWrite: false, ...PRE });
  const rays = new THREE.Mesh(new THREE.PlaneGeometry(26, 20), rayM); rays.position.set(0, SEAM, -0.9); rays.renderOrder = -4; S.layers.back.add(rays);

  const smoke = S.puffs('back', { max: 160 }), glow = S.puffs('back', { max: 40, soft: true, order: -5 }), mist = S.puffs('front', { max: 200 }), spark = S.puffs('front', { max: 260, soft: true, order: 3 });
  const ecto = S.fluid({ max: 5200, deep: 0x0d2b18, thin: 0x3f7a48, spec: 0xcfe8c8, glow: 0x71c078, bump: 0.6, cut: 0.32, alpha: 0.72, specK: 0.5, back: 0.9 });

  // --- palce podważające wieko
  const fm = soulMat(tex), fingers = [[-0.62, 0.30, 0.50], [0.86, 0.42, 0.50], [-2.45, 0.5, 0.45], [2.35, 0.34, 0.5]].flatMap(([x, t0, s], h) => [0, 1, 2, 3].map((k) => { const X = x + (k - 1.5) * 0.17, L = [0.42, 0.54, 0.5, 0.36][k], g = new THREE.TubeGeometry(new THREE.CatmullRomCurve3([V(0, 0.1, -0.5), V(0, 0.14, -0.05), V(0.01, 0.09, 0.14), V(0.02, -L * 0.55, 0.2), V(0.02, -L, 0.13)]), 22, 0.068, 8), a = g.attributes.position, uv = g.attributes.uv, c = V();
    for (let i = 0; i < a.count; i++) { const u = uv.getX(i), kn = 1 + 0.28 * Math.exp(-(((u - 0.52) / 0.05) ** 2)) + 0.2 * Math.exp(-(((u - 0.76) / 0.05) ** 2)) - 0.75 * smooth(clamp((u - 0.9) / 0.1)); g.parameters.path.getPointAt(clamp(u), c); a.setXYZ(i, c.x + (a.getX(i) - c.x) * kn, c.y + (a.getY(i) - c.y) * kn, c.z + (a.getZ(i) - c.z) * kn); }
    g.computeVertexNormals(); g.setAttribute('hole', new THREE.BufferAttribute(new Float32Array(a.count), 1)); g.setAttribute('len', new THREE.BufferAttribute(new Float32Array(a.count), 1)); const m = new THREE.Mesh(g, fm); m.renderOrder = 30; scene.add(m); return { m, X, t0: t0 + k * 0.018, h, k }; }));

  // --- dusze: wir nad teczką
  const geos = KINDS.map((o) => faceGeo(o)), count = 10;
  const coil = (t) => { const u = seg(t, 1.38, 1.63); return u * u * (1.6 - 0.6 * u); };
  const souls = [...Array(count)].map((_, i) => { const q = { t0: T.hit + [0.0, 0.02, 0.05, 0.03, 0.09, 0.07, 0.12, 0.1, 0.16, 0.14, 0.2][i], ph: i * 2.399 + 0.6, R: [4.4, 2.6, 5.0, 3.6, 1.7, 5.3, 3.0, 4.6, 2.2, 5.6, 1.2][i], y: [1.0, 2.9, 2.7, 4.1, 1.9, 0.5, 3.6, 3.7, 0.9, 1.9, 4.5][i], s: [0.92, 0.8, 0.86, 0.7, 0.78, 0.8, 0.62, 0.74, 0.66, 0.7, 0.55][i], w: R(0.85, 1.15), x0: R(-2, 2) };
    q.path = (t) => { const a = t - q.t0; if (a < 0) return V(q.x0, SEAM - 0.8, 0); const e = outC(seg(a, 0, 0.34)), k = coil(t), th = q.ph + q.w * (3.0 * (1 - Math.exp(-3.2 * a)) + 1.1 * a) + k * 2.6, rad = q.R * e * (1 - k);
      return V(lerp(q.x0 * (1 - e), 0, k) + Math.cos(th) * rad, lerp(lerp(SEAM - 0.5, q.y + Math.sin(a * 5 + q.ph) * 0.18, e), BALL.y, k) + rad * (0.2 * Math.cos(th + q.ph) - 0.12 * Math.sin(th)), Math.sin(th) * rad * 0.42 + BALL.z * k - 0.4 * (1 - k)); };
    q.set = makeSoul(S, geos[i % 3], tex, i); return q; });
  // dusza, która leci prosto w obiektyw
  const hero = makeSoul(S, faceGeo(KINDS[0], 0.036), tex, count + 1);

  // --- akta wyrwane wybuchem
  const paperT = mapTex(256, (i, x, y) => { const e = Math.min(x, y, 255 - x, 255 - y), v = 0.72 + n1[i] * 0.35 - (n2[i] > 0.6 ? 0.18 : 0), l = y % 20 < 5 && x > 34 && x < 222 - ((y * 37) % 90) && y > 40 && y < 200 ? 0.45 : 1, s = Math.hypot(x - 190, y - 34) < 17 ? 1 : 0, a = e > 3 + n2[(i * 7) & 65535] * 9 ? 1 : 0; return s ? [0.42, 0.06, 0.07, a] : [v * l, v * l * 0.9, v * l * 0.8, a]; }, true, false);
  const papM = new THREE.MeshStandardMaterial({ map: paperT, emissiveMap: paperT, emissive: 0x4a6a4e, roughness: 0.9, side: THREE.DoubleSide, alphaTest: 0.5 }), papers = [...Array(20)].map((_, i) => { const g = new THREE.PlaneGeometry(0.85, 1.15, 6, 8), a = g.attributes.position, b = R(0.15, 0.6), c = R(-0.4, 0.4); for (let k = 0; k < a.count; k++) a.setZ(k, a.getY(k) ** 2 * b + a.getX(k) * a.getY(k) * c); g.computeVertexNormals();
    const an = lerp(-1.25, 1.25, (i + r()) / 20); return { m: mesh(g, papM), p: V(R(-2, 2), SEAM, R(-0.6, 0.7)), v: V(Math.sin(an) * R(9, 19), Math.cos(an) * R(9, 20), R(-3, 9)), w: V(R(-9, 9), R(-9, 9), R(-7, 7)), rot: V(r() * 6, r() * 6, r() * 6), s: R(0.75, 1.15) }; });

  // --- wstęgi ektoplazmy: spirale wznoszące się z teczki
  const wisps = [...Array(15)].map((_, i) => ({ ph: i / 15 * Math.PI * 2 + r(), t0: T.hit - 0.01 + r() * 0.24, R: R(1.6, 6.2), y: R(0.8, 5.6), w: R(0.8, 1.3), r: R(0.07, 0.17), l: R(0.16, 0.3), lift: R(0.6, 2.2), x0: R(-2.4, 2.4) }));
  const wpath = (q, t, o) => { const a = t - q.t0; if (a < 0) return o.set(q.x0, SEAM - 0.5, 0.2); const e = outC(seg(a, 0, 0.42)), k = coil(t), th = q.ph + q.w * (3.4 * (1 - Math.exp(-3 * a)) + 1.3 * a) + k * 2.6, rd = q.R * e * (1 - k); return o.set(q.x0 * (1 - e) * (1 - k) + Math.cos(th) * rd, lerp(lerp(SEAM - 0.3, q.y, e), BALL.y, k) + rd * (0.22 * Math.cos(th + q.ph * 2) - 0.12 * Math.sin(th)), Math.sin(th) * rd * 0.4 + 0.5 * k); };
  const haze = [...Array(18)].map((_, i) => ({ x: R(-7.5, 7.5), y: R(-4.6, -1.6), z: R(-3, 3), s: R(1.8, 3.4), rot: r() * 6, v: i % 4, d: R(-0.5, 0.5) }));
  const puffy = [...Array(24)].map((_, i) => ({ a: r() * 6.28, d: R(1.5, 5.2), s: R(1.0, 2.1), t: T.hit + r() * 0.05, rot: r() * 6, v: i % 4, k: R(0.5, 1) }));
  const dust = [...Array(46)].map(() => ({ x: R(-6, 6), y: R(-3, 4.5), z: R(-1, 7), v: R(0.15, 0.6), ph: r() * 6, s: R(0.02, 0.05) }));
  const motes = [...Array(80)].map(() => { const a = R(-1.3, 1.3), v = R(5, 20); return { p: V(R(-2.4, 2.4), SEAM, R(-0.5, 1)), v: V(Math.sin(a) * v, Math.cos(a) * v, R(-2, 8)), t: T.hit + r() * 0.12, l: R(0.35, 0.9), s: R(0.03, 0.075), ph: r() * 6 }; });
  const leak = [...Array(26)].map(() => ({ x: R(-2.8, 2.8), t: r(), v: R(0.8, 2.2), s: R(0.25, 0.6), rot: r() * 6, q: Math.floor(r() * 4) }));
  const A = V(), B = V();

  return S.ready(T, (t) => {
    const h = t - T.hit, pre = smooth(seg(t, 0.1, T.hit)), boom = kick(t, T.hit, 7), k = coil(t), ex = Math.max(0, h);
    // wieko: trzy szarpnięcia od środka, potem odskok ze sprężyną
    const jolt = (at, m) => m * Math.exp(-(((t - at) / 0.045) ** 2)), rat = h < 0 ? 0.035 * pre + jolt(0.20, 0.07) + jolt(SNAP[1] + 0.02, 0.12) + jolt(SNAP[0] + 0.02, 0.17) + 0.02 * Math.abs(Math.sin(t * 46)) * pre + 0.1 * seg(t, 0.7, T.hit) : 0;
    const open = h < 0 ? 0 : 1.92 * outC(seg(h, -0.01, 0.13)) + 0.2 * Math.sin(h * 24) * Math.exp(-h * 6), shk = h < 0 ? pre * 0.03 + jolt(0.2, 0.03) + jolt(SNAP[1], 0.05) + jolt(SNAP[0], 0.06) : 0;
    const push = (a, m) => clamp(smooth(seg(t, a, a + 0.16)) * m * (0.86 + 0.14 * Math.sin(t * 21 + a * 9))) * (1 - smooth(seg(h, 0, 0.08)));
    box.set(t, open, rat, [push(0.36, 1), push(0.12, 1)]);
    box.g.position.set(Math.sin(t * 83) * shk, TOP + 0.1 + Math.abs(Math.sin(t * 57)) * shk + 0.22 * Math.sin(Math.PI * seg(h, 0, 0.14)), 0); box.g.rotation.z = Math.sin(t * 71) * shk * 0.4;
    box.fire.uniforms.t.value = t; box.fire.uniforms.k.value = lerp(0.35 + rat * 5, 1.5, seg(h, -0.02, 0.03)) * (1 - 0.5 * k) + boom * 0.5; box.slit.visible = h < 0; box.slit.scale.y = 0.2 + rat * 3;
    // kamera: powolny najazd na zatrzaski, odrzut przy wybuchu
    const z = h < 0 ? lerp(0.80, 0.545, smooth(seg(t, 0, T.hit))) : lerp(0.545, 1.0, outC(seg(h, 0, 0.2))) + 0.03 * seg(h, 0.2, 1), sh = kick(t, T.hit, 14) * 0.12;
    const look = V(lerp(-0.2, 0, pre) + Math.sin(t * 97) * sh, h < 0 ? lerp(-0.55, -0.35, pre) : lerp(-0.35, 0, outC(seg(h, 0, 0.2))) + Math.cos(t * 83) * sh, 0), pos = V(look.x + lerp(-1.9, 0.5, smooth(seg(t, 0, 1.6))), look.y + lerp(1.0, 2.1, seg(t, 0, 1.0)), z * CAM_Z);
    S.state.look = look; S.state.pos = pos;
    lamp.intensity = 5 + rat * 120 + boom * 18 + (h > 0 ? 46 * (1 - 0.6 * k) : 0); flash.intensity = kick(t, T.hit, 10) * 18 + (h > 0 ? 9 : 0) + k * 26; flash.position.copy(h > 0.3 ? V(0, lerp(SEAM + 1.6, BALL.y, k), 2.2) : V(0, SEAM + 1.6, 2.2));
    S.state.key = 1 - 0.25 * seg(h, 0, 0.1); S.state.back = 0.55 + 0.3 * pre + 1.2 * boom + 0.35 * seg(h, 0, 0.2);
    rayM.uniforms.t.value = t; rayM.uniforms.k.value = (h < 0 ? rat * 3.4 : 0.5 * outC(seg(h, 0, 0.06)) * (1 - k * 0.8)) + boom * 0.7; rayM.uniforms.w.value = h < 0 ? 0.25 : lerp(0.35, 0.9, outC(seg(h, 0, 0.15)));

    for (const f of fingers) { const u = outC(seg(t, f.t0, f.t0 + 0.09)), grip = Math.sin(t * 30 + f.h * 2 + f.k) * 0.05; f.m.visible = u > 0.02 && h < 0.03; f.m.position.set(f.X + box.g.position.x, box.g.position.y + LOW + 0.02, CD / 2 - 0.1 - (1 - u) * 0.6); f.m.rotation.set(-0.1 + grip - (1 - u) * 0.5, 0, (f.k - 1.5) * -0.09); }

    ecto.begin(); souls.forEach((q, i) => { const a = t - q.t0, app = smooth(seg(a, 0.01, 0.12)); q.set(q.path, t, pos, { s: q.s * lerp(0.5, 1.5, app) * (1 - 0.72 * k), a: app * (1 - inC(k)), hot: 0.4 * kick(t, q.t0, 9) + k * 0.8, dur: 0.34 * (1 - 0.6 * k), hair: ecto }); });
    { // dusza w obiektyw: rośnie prawie liniowo na ekranie, mija kamerę z lewej strony u góry
      const F = look.clone().sub(pos).normalize(), X = F.clone().cross(V(0, 1, 0)).normalize(), Y = X.clone().cross(F), tn = Math.tan(FOV * Math.PI / 360);
      const at = (tt) => { const u = (tt - T.hit + 0.02) / 0.26, e = clamp(u), d = 1 / lerp(1 / 11, 1 / 2.9, e ** 1.5) - 1.2 * Math.max(0, u - 1), sx = lerp(0.04, -0.12, e) - 1.5 * inC(seg(u, 0.5, 1.15)), sy = lerp(0.34, 0.16, e) + 0.55 * inC(seg(u, 0.55, 1.15));
        return pos.clone().addScaledVector(F, Math.max(d, 1.2)).addScaledVector(X, sx * d * tn * W / H).addScaledVector(Y, sy * d * tn); };
      const u = (h + 0.02) / 0.26; hero(at, t, pos, { s: 0.95, a: u <= 0 || u > 1.2 ? 0 : smooth(seg(u, 0, 0.12)), hot: 0.1, op: 1, dur: 0.12, up0: 2.2, turn: 0.3, hair: ecto }); }

    for (const q of papers) { const e = (1 - Math.exp(-2.6 * ex)) / 2.6; q.m.visible = h > 0 && k < 0.98; q.m.position.copy(q.p).addScaledVector(q.v, e); q.m.position.y -= 1.1 * ex * ex; q.m.position.lerp(BALL, inC(k)); q.m.rotation.set(q.rot.x + q.w.x * e * 1.6, q.rot.y + q.w.y * e * 1.6, q.rot.z + q.w.z * e); q.m.scale.setScalar(q.s * (1 - 0.8 * inC(k))); }

    for (const q of wisps) { const a = t - q.t0; if (a < 0) continue; const n = 26, w = smooth(seg(a, 0, 0.1)); for (let i = 0; i < n; i++) { const u = i / n; wpath(q, t - q.l * (1 - 0.6 * k) * u, A); wpath(q, t - q.l * (1 - 0.6 * k) * (u + 1 / n), B); A.y -= q.lift * u * (1 - k); B.y -= q.lift * (u + 1 / n) * (1 - k); const f = (v) => q.r * w * (1 + 0.6 * k) * Math.sin(Math.PI * clamp(v * 0.94 + 0.05)) ** 0.7 * (1 + 0.35 * Math.sin(v * 21 + q.ph)); ecto.put(A, B, f(u), f(u + 1 / n), 0.15 + 0.5 * k); } }
    if (k > 0.12) for (let i = 0; i < 30; i++) ecto.drop(V(BALL.x + Math.sin(i * 2.4 + t * 14) * 1.05 * (1.5 - k), BALL.y + Math.cos(i * 1.9 + t * 11) * 0.95 * (1.5 - k), BALL.z), 0.5 * seg(k, 0.12, 0.8) * (0.7 + 0.3 * Math.sin(i * 3)), 0.8);
    ecto.end();

    glow.begin(); glow.put({ p: V(0, 0.3, -3), s: 5 + boom * 3, a: 0.12 + 0.12 * pre + boom * 0.35 + (h > 0 ? 0.12 : 0), c: 0x3c9a4c, add: 1 }); glow.put({ p: V(0, SEAM + 0.3, -1.5), s: [3.6 + boom * 2, 1.2 + rat * 4 + boom * 2.5 + (h > 0 ? 0.8 : 0)], a: 0.1 + rat * 2.4 + boom * 0.55 + (h > 0 ? 0.25 : 0), c: 0x8cf090, add: 1 });
    glow.put({ p: BALL.clone().setZ(-1), s: 2.6 + 3.2 * k, a: k * 0.7, c: 0x7ce888, add: 1 }); glow.end();
    smoke.begin(); for (const q of haze) smoke.put({ p: V(q.x + q.d * t, q.y + 0.9, q.z - 3), s: q.s * 1.4, rot: q.rot + t * 0.1 * q.d, a: 0.36, c: 0x40384e, v: q.v });
    for (const q of puffy) { const a = t - q.t; if (a < 0) continue; const e = outC(seg(a, 0, 0.55)); smoke.put({ p: V(Math.cos(q.a) * q.d * e, SEAM + 1.8 + Math.sin(q.a) * q.d * 0.75 * e, -2), s: q.s * (0.7 + e * 1.6), rot: q.rot + a * 0.5, a: q.k * 0.42 * (1 - seg(a, 0.15, 0.95)), c: 0x24502f, k: 1 + 1.6 * kick(t, T.hit, 9), v: q.v, add: 0.2 }); } smoke.end();
    mist.begin(); for (const q of haze) mist.put({ p: V(q.x * 0.8 - q.d * t, q.y - 0.4, q.z + 1.8), s: q.s, rot: -q.rot + t * 0.12 * q.d, a: 0.2, c: 0x2e3038, v: q.v });
    for (const q of leak) { const a = ((t * q.v * 0.9 + q.t) % 1), on = h < 0 ? pre * 0.5 + rat * 2 : 0.35 * (1 - k); mist.put({ p: V(q.x + Math.sin(a * 4 + q.rot) * 0.15, SEAM + a * 1.3 * (h < 0 ? 1 : 1.8), CD / 2 + 0.2 + a * 0.4), s: q.s * (0.5 + a), rot: q.rot + a, a: on * Math.sin(Math.PI * a) * 0.6, c: 0x3f8a4c, v: q.q, add: 0.5 }); } mist.end();
    spark.begin(); for (const q of dust) spark.put({ p: V(q.x + Math.sin(t * 2 + q.ph) * 0.15, q.y + q.v * t, q.z), s: q.s, a: 0.6 * (0.5 + 0.5 * Math.sin(t * 5 + q.ph)), c: 0x8ad890, add: 1 });
    for (const q of motes) { const a = t - q.t; if (a < 0 || a > q.l) continue; const e = (1 - Math.exp(-2.4 * a)) / 2.4, p = A.copy(q.p).addScaledVector(q.v, e); p.x += Math.sin(a * 9 + q.ph) * 0.25; p.lerp(BALL, k); const vv = Math.exp(-2.4 * a); spark.put({ p, s: [q.s * 1.1, q.s * (1.2 + vv * 5)], rot: -Math.atan2(q.v.x, q.v.y), a: 0.9 * smooth(clamp((q.l - a) / 0.2)), c: 0xa8f0a4, add: 1 }); }
    const blow = seg(h, 0, 0.07); if (blow < 1) for (const q of candles) { const f = 0.8 + 0.2 * Math.sin(t * 23 + q.ph); spark.put({ p: V(q.p.x + Math.sign(q.p.x) * blow * 0.5, q.p.y, q.p.z), s: [0.1, 0.26 * f], rot: -Math.sign(q.p.x) * blow, a: 0.9 * (1 - blow), c: 0xb8f0a8, add: 1 }); spark.put({ p: q.p, s: 0.9 * f, a: 0.22 * (1 - blow), c: 0x58b060, add: 1 }); }
    if (h > -0.02 && boom > 0.02) spark.put({ p: V(0, SEAM + 0.6, 1.4), s: [5.2, 3], a: kick(t, T.hit, 26) * 0.3, c: 0x9cf09c, add: 1 });
    if (k > 0.3) spark.put({ p: BALL, s: 0.9 + 1.0 * k, a: 0.6 * seg(k, 0.3, 1), c: 0xb8f8b0, add: 1 }); spark.end();
  });
}
