// Uszkodzone pułapki: przeskoki prądu, iskry, dym, szczątki, osmalenie, naprawa. Jednostka = 1 piksel sztuki pułapki
// (trap_v3_*: 120×120, w pliku ×2). Układ: x w prawo, y w górę, (0,0) = kotwica taśmy.
// solid: R jasność, G rodzaj/8 (1 stal, 2 czerwień zaworu, 3 żelazo, 4 iskra, 5 rdzeń łuku, 6 kanał łuku);
// glow: poświata łuku (addytywnie); smoke: R światło, G żar od spodu, A krycie; `mask`: R osmalenie, G pęknięcia.
import * as THREE from 'three';
const SS = 8, D = Math.PI / 180, TAU = Math.PI * 2;
const TAPES = {
  spark: { n: 8, fps: 16, w: 56, h: 64, ax: 28, ay: 36 },
  arc_a: { n: 9, fps: 16, w: 88, h: 72, ax: 44, ay: 30 },
  arc_b: { n: 9, fps: 16, w: 72, h: 96, ax: 36, ay: 48 },
  arc_c: { n: 9, fps: 16, w: 112, h: 88, ax: 56, ay: 44 },
  wisp: { n: 16, fps: 10, w: 48, h: 88, ax: 20, ay: 8 },
  smoke: { n: 16, fps: 10, w: 88, h: 112, ax: 38, ay: 12 },
  wreck: { n: 20, fps: 10, w: 128, h: 128, ax: 56, ay: 16 },
  debris: { n: 1, fps: 1, w: 136, h: 44, ax: 68, ay: 14 },
  mask: { n: 1, fps: 1, w: 120, h: 120, ax: 60, ay: 2 },
  repair: { n: 18, fps: 18, w: 136, h: 144, ax: 68, ay: 14 },
};
let s = 1;
const rnd = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();
const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true, premultipliedAlpha: false });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace;
const VS = `varying vec3 n; varying vec3 q; void main(){ q = position; n = mat3(modelMatrix)*normal;
  gl_Position = projectionMatrix*viewMatrix*modelMatrix*vec4(position,1.); }`;
const mat = (kind, bias = 0) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { heat: { value: 0 } }, vertexShader: VS,
  fragmentShader: `varying vec3 n; varying vec3 q; uniform float heat; void main(){
    float l = clamp(dot(normalize(n), normalize(vec3(-.5,.62,.6)))*.62+.33+${bias.toFixed(2)}, 0., 1.);
    gl_FragColor = vec4(clamp(l+heat,0.,1.), ${(kind / 8).toFixed(3)}, 0., 1.); }` });
const flat = (kind) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { l: { value: 1 } }, vertexShader: VS,
  fragmentShader: `uniform float l; void main(){ gl_FragColor = vec4(l, ${(kind / 8).toFixed(3)}, 0., 1.); }` });
const boxG = new THREE.BoxGeometry(1, 1, 1), octG = new THREE.OctahedronGeometry(1, 0), planeG = new THREE.PlaneGeometry(2, 2);
const add = (g, geo, m, x = 0, y = 0, z = 0) => { const o = new THREE.Mesh(geo, m); o.position.set(x, y, z); g.add(o); return o; };
const heat = (o, h) => o.traverse((m) => { if (m.material?.uniforms?.heat) m.material.uniforms.heat.value = h; });

// ------------------------------------------------------------------ iskry
function sheaf(sc, list, o) {
  for (let i = 0; i < o.n; i++) {
    const a = rr(o.a0, o.a1) * D, v = rr(o.v0, o.v1), m = add(sc, boxG, flat(4));
    list.push({ m, t0: o.t + rr(0, o.spread || .02), x: o.x, y: o.y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, life: rr(o.l0, o.l1), z: 20,
      g: o.g ?? 190, w: rnd() < .45 ? 2 : 1.3 });
  }
}
function poseSparks(list, t) {
  const K = 5;
  for (const p of list) {
    const u = t - p.t0, k = u / p.life; p.m.visible = u >= 0 && k < 1; if (!p.m.visible) continue;
    const e = (1 - Math.exp(-K * u)) / K, q = Math.exp(-K * u), vx = p.vx * q, vy = p.vy * q - p.g * u, sp = Math.hypot(vx, vy);
    const len = Math.max(1.5, Math.min(9, sp * .05)) * (k > .7 ? .5 : 1);
    p.m.position.set(p.x + p.vx * e, p.y + p.vy * e - p.g * u * u / 2, p.z); p.m.rotation.z = Math.atan2(vy, vx);
    p.m.scale.set(len, k > .6 ? 1.2 : p.w, 1); p.m.material.uniforms.l.value = 1 - k;
  }
}
function star(sc, kind = 4) {
  const g = new THREE.Group();
  for (const [a, l, w] of [[0, 1, .1], [90, 1, .1], [45, .6, .1], [135, .6, .1]]) { const m = add(g, octG, flat(kind)); m.scale.set(l, w, .1); m.rotation.z = a * D; }
  g.position.z = 25; sc.add(g); return g;
}

// ------------------------------------------------------------------ łuki
function channel(a, b, rough, bow = 0) { // łamana, odchylenia coraz drobniejsze
  let p = [a, [(a[0] + b[0]) / 2 + (a[1] - b[1]) * bow, (a[1] + b[1]) / 2 + (b[0] - a[0]) * bow], b];
  for (let k = 0; k < 4; k++) { const q = [p[0]];
    for (let i = 1; i < p.length; i++) { const [x0, y0] = p[i - 1], [x1, y1] = p[i], dx = x1 - x0, dy = y1 - y0, o = rr(-1, 1) * rough, m = rr(.38, .62);
      q.push([x0 + dx * m - dy * o, y0 + dy * m + dx * o], p[i]); }
    p = q; if (Math.hypot(p[1][0] - p[0][0], p[1][1] - p[0][1]) < 3) break; }
  return p;
}
const glowMat = (d) => new THREE.ShaderMaterial({ transparent: true, depthTest: false, blending: THREE.CustomBlending, blendEquation: THREE.MaxEquation, blendSrc: THREE.OneFactor,
  blendDst: THREE.OneFactor, uniforms: { d: { value: d } }, vertexShader: VS,
  fragmentShader: 'varying vec3 q; uniform float d; void main(){ float f = max(0., 1.-length(q.xy)); f = d*f; gl_FragColor = vec4(f,f,f,f); }' });
function bolt(solid, glow, p, w, power, taper) {
  for (let i = 1; i < p.length; i++) {
    const [x0, y0] = p[i - 1], [x1, y1] = p[i], L = Math.hypot(x1 - x0, y1 - y0), k = taper ? 1 - .7 * i / p.length : 1;
    for (const [kind, ww, z] of [[6, w * 2.1, 0], [5, w * .95, 5]]) { if (w * k < .8 && kind === 5) continue;
      const m = add(solid, boxG, flat(kind), (x0 + x1) / 2, (y0 + y1) / 2, z); m.rotation.z = Math.atan2(y1 - y0, x1 - x0); m.scale.set(L + ww * .5, ww * k, 1); m.material.uniforms.l.value = power; }
    const g = add(glow, planeG, glowMat(power * k), (x0 + x1) / 2, (y0 + y1) / 2); const r = 4 + w * 3.4 * power; g.scale.set(r + L / 2, r, 1); g.rotation.z = Math.atan2(y1 - y0, x1 - x0);
  }
}
// [grubość, od, do, odnogi] na klatkę; dwa błyski: 1 i 4
const BEAT = [[.9, 0, .55, 0], [2.3, 0, 1, 2], [1.7, 0, 1, 2], [1, 0, 1, 1], [2, 0, 1, 1], [1.2, 0, 1, 1], [.9, .1, .8, 0], [.7, .45, .75, 0], [0, 0, 0, 0]];
function arcs(solid, glow, sp, T, a, b, rough, bow, seed) {
  s = seed; const fr = [];
  for (let i = 0; i < T.n; i++) {
    const gs = new THREE.Group(), gg = new THREE.Group(); solid.add(gs); glow.add(gg); fr.push([gs, gg]);
    const [w, u0, u1, br] = BEAT[i]; if (!w) continue;
    const j = () => [rr(-2, 2), rr(-2, 2)], ja = j(), jb = j();
    const p = channel([a[0] + ja[0], a[1] + ja[1]], [b[0] + jb[0], b[1] + jb[1]], rough, bow * rr(.6, 1.35)), n = p.length - 1;
    const cut = p.slice(Math.round(u0 * n), Math.round(u1 * n) + 1); bolt(gs, gg, cut, w, Math.min(1, .45 + w * .25), false);
    for (let k = 0; k < br; k++) { const m = 2 + Math.floor(rnd() * (cut.length - 4)), [x, y] = cut[m], [x2, y2] = cut[m + 1], an = Math.atan2(y2 - y, x2 - x) + rr(.5, 1.1) * (rnd() < .5 ? 1 : -1), L = rr(11, 22);
      bolt(gs, gg, channel([x, y], [x + Math.cos(an) * L, y + Math.sin(an) * L], rough), w * .6, .7, true); }
    if (w > 1.5) for (const [x, y] of [cut[0], cut.at(-1)]) { const st = star(gs, 5); st.position.set(x, y, 8); st.scale.setScalar(w * 2.7); st.rotation.z = rr(0, 1);
      const g = add(gg, planeG, glowMat(1), x, y); g.scale.setScalar(w * 6.5); }
  }
  for (const [x, y, t, n] of [[...a, 1, 9], [...b, 1, 12], [...b, 4, 9]]) sheaf(solid, sp, { t: t / T.fps, x, y, n, a0: 5, a1: 175, v0: 50, v1: 150, l0: .16, l1: .4 });
  return (i) => fr.forEach(([p, q], k) => { p.visible = q.visible = k === i; });
}

// ------------------------------------------------------------------ dym: kłęby-kule z postrzępionym brzegiem, światło z góry-lewej
const NOISE = `float h2(vec2 p){ p = fract(p*vec2(.1031,.1030)); p += dot(p, p.yx+33.33); return fract((p.x+p.y)*p.x*p.y*7.13); }
  float vn(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h2(i),h2(i+vec2(1,0)),f.x), mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x), f.y); }
  float fbm(vec2 p){ return vn(p)*.55+vn(p*2.1+7.)*.3+vn(p*4.3+3.)*.15; }`;
const MAXP = 40;
function smoke(sc, T, o) {
  s = o.seed; const pf = [];
  for (let i = 0; i < o.n; i++) pf.push({ ph: i / o.n + rr(-.02, .02), x: rr(-1, 1) * o.src, y: rr(0, o.srcY ?? 2), r: rr(.75, 1.2), sw: rr(0, TAU), sd: rr(0, 90), dx: rr(-1, 1), top: rr(.82, 1.05) });
  const P = Array.from({ length: MAXP }, () => new THREE.Vector4()), Q = Array.from({ length: MAXP }, () => new THREE.Vector4());
  const m = new THREE.ShaderMaterial({ uniforms: { P: { value: P }, Q: { value: Q }, glowY: { value: o.glow || 0 } }, vertexShader: VS,
    fragmentShader: `varying vec3 q; uniform vec4 P[${MAXP}]; uniform vec4 Q[${MAXP}]; uniform float glowY; ${NOISE}
    float dens(vec2 p){ vec2 wv = vec2(fbm(p*.07+3.)-.5, fbm(p*.07+31.)-.5)*5.; float t = 0.;
      for (int i=0;i<${MAXP};i++){ vec4 c = P[i]; if (c.w <= 0.) continue; vec2 d = (p+wv-c.xy)/c.z; float r2 = dot(d,d); if (r2 > 2.6) continue;
        float sd = Q[i].x, a = Q[i].y, ca = cos(a), sa = sin(a); vec2 e = mat2(ca,sa,-sa,ca)*d;
        float nz = fbm(e*1.25+sd), n2 = fbm(e*vec2(3.6,2.4)+sd+40.);  // rozpada się na pasma, im starszy, tym mocniej
        float f = exp(-r2*1.7)*(1.15+nz*.9) - (1.-c.w)*(.25+n2*.75) - n2*.22; t += max(0., f)*(.35+.65*c.w); }
      return t; }
    void main(){ vec2 p = q.xy; float d0 = dens(p); if (d0 <= .02) discard;
      float up = dens(p+vec2(-2.2,3.4)), up2 = dens(p+vec2(-4.8,7.4)); // światło z góry po lewej: ile dymu je zasłania
      float lum = .74 - .42*(1.-exp(-up*.9)) - .24*(1.-exp(-up2*.7)) + (d0-up)*.16;
      float al = 1.-exp(-d0*1.55), em = glowY > 0. ? clamp(1.-p.y/glowY,0.,1.)*smoothstep(.3,1.1,d0)*(.55+fbm(p*.3)*.9) : 0.;
      gl_FragColor = vec4(clamp(lum,0.,1.), clamp(em,0.,1.), 0., al); }` });
  const pl = add(sc, new THREE.PlaneGeometry(T.w, T.h), m, 0, 0, 0); pl.geometry.translate(T.w / 2 - T.ax, T.h / 2 - T.ay, 0);
  const fl = Array.from({ length: o.embers || 0 }, () => ({ m: add(o.solid, boxG, flat(4)), ph: rnd(), x: rr(-1, 1) * o.src, sw: rr(0, TAU), h: rr(.3, .75) }));
  return (i) => { // życie kłębu = `loops` pętli: ciąg jest domknięty
    P.forEach((v) => v.set(0, 0, 1, 0)); let j = 0; const L = o.loops || 1;
    for (const f of pf) for (let k = 0; k < L; k++) {
      const u = ((((f.ph + i / T.n) % 1) + 1) % 1 + k) / L, rise = 1 - (1 - u) ** 1.35;
      if (j >= MAXP) throw new Error('za dużo kłębów');
      const x = f.x * (1 + u * .6) + o.lean * u ** 1.4 + Math.sin(u * 5 + f.sw) * o.sway * u + f.dx * o.spread * u;
      P[j].set(x, f.y + rise * o.h * f.top, f.r * (o.r0 + (o.r1 - o.r0) * u ** .7), Math.min(1, u * 7) * (1 - u) ** (o.fade || .8)); Q[j].set(f.sd, f.dx * u * 1.4, 0, 0); j++; }
    for (const f of fl) { const u = (f.ph + i / T.n) % 1; f.m.position.set(f.x + Math.sin(u * 7 + f.sw) * 4 + o.lean * .4 * u, 2 + u * o.h * f.h, 10); f.m.scale.set(u < .5 ? 2 : 1.4, u < .5 ? 2 : 1.4, 1); f.m.material.uniforms.l.value = (1 - u) * .6; f.m.visible = u < .9; } };
}

// ------------------------------------------------------------------ części
function wrench() {
  const g = new THREE.Group(), sh = new THREE.Shape(), r = 7.4, hw = 1.9, sw = 4.3, pts = [];
  const a0 = -Math.acos(hw / r), a1 = Math.acos(sw / r);
  for (let i = 0; i <= 14; i++) { const a = a0 + (a1 - a0) * i / 14; pts.push([Math.cos(a) * r, Math.sin(a) * r]); }
  const right = [[hw, -19], ...pts, [sw, -1.2], [2, -3.6]];
  right.forEach((p, i) => (i ? sh.lineTo(...p) : sh.moveTo(...p))); [...right].reverse().forEach((p) => sh.lineTo(-p[0], p[1]));
  const ex = { depth: 2.4, bevelEnabled: true, bevelThickness: 1.1, bevelSize: 1.05, bevelSegments: 1, curveSegments: 10 };
  add(g, new THREE.ExtrudeGeometry(sh, ex), mat(1));
  const ring = new THREE.Shape().absarc(0, -21.5, 4.3, 0, TAU); ring.holes.push(new THREE.Path().absarc(0, -21.5, 1.7, 0, TAU));
  add(g, new THREE.ExtrudeGeometry(ring, ex), mat(1)); add(g, new THREE.BoxGeometry(1.3, 8, 1), mat(3, .1), .4, -12.5, 3.4); return g;
}
function valve(k = 1) { // koło zaworu: wieniec z karbami, pięć szprych, nakrętka
  const g = new THREE.Group(); add(g, new THREE.TorusGeometry(15, 2.7, 8, 40), mat(2));
  for (let i = 0; i < 10; i++) add(g, new THREE.SphereGeometry(2.5, 8, 6), mat(2, .12), Math.cos(i * 36 * D) * 16.6, Math.sin(i * 36 * D) * 16.6, 1);
  for (let i = 0; i < 5; i++) { const b = add(g, boxG, mat(2, -.05), Math.cos(i * 72 * D) * 8, Math.sin(i * 72 * D) * 8, 0); b.rotation.z = i * 72 * D; b.scale.set(13, 2.8, 2.4); }
  const n = add(g, new THREE.CylinderGeometry(4.6, 5, 6, 6), mat(1), 0, 0, 2); n.rotation.x = Math.PI / 2; g.scale.setScalar(k); return g;
}
function gear(rad, teeth, from, to, m) {
  const sh = new THREE.Shape(); let first = true; const pt = (r, a) => { const p = [Math.cos(a) * r, Math.sin(a) * r]; first ? sh.moveTo(...p) : sh.lineTo(...p); first = false; };
  for (let i = from; i < to; i++) for (const [d, r] of [[0, rad * .8], [.2, rad], [.55, rad], [.75, rad * .8]]) pt(r, (i + d) / teeth * TAU);
  for (let i = to; i >= from; i -= .5) pt(rad * .46, i / teeth * TAU);
  return add(new THREE.Group(), new THREE.ExtrudeGeometry(sh, { depth: 2.6, bevelEnabled: true, bevelThickness: .8, bevelSize: .6, bevelSegments: 1 }), m).parent;
}

function build(name) {
  const solid = new THREE.Scene(), glow = new THREE.Scene(), smk = new THREE.Scene(), sp = [], T = TAPES[name]; let pose = () => {};
  const sparks = (i) => poseSparks(sp, (i + .45) / T.fps);
  if (name === 'spark') {
    const go = arcs(solid, glow, [], T, [-7, -2], [8, 5], .3, .35, 71), st = star(solid, 5), g = add(glow, planeG, glowMat(1)); s = 5;
    solid.children.forEach((c) => c.isMesh && (c.visible = false));
    sheaf(solid, sp, { t: 1 / T.fps, x: 0, y: 0, n: 24, a0: 0, a1: 180, v0: 50, v1: 170, l0: .18, l1: .42 });
    sheaf(solid, sp, { t: 3 / T.fps, x: 5, y: 3, n: 8, a0: 20, a1: 120, v0: 50, v1: 110, l0: .15, l1: .3 });
    const S = [4, 13, 9, 4, 7, 0, 0, 0]; pose = (i) => { go(i < 5 ? i : 8); st.visible = g.visible = S[i] > 0; st.scale.setScalar(S[i] || 1); st.rotation.z = i * .4; g.scale.setScalar(S[i] * 1.7 || 1); sparks(i); };
  } else if (name === 'arc_a') { const go = arcs(solid, glow, sp, T, [-29, -6], [28, -2], .24, .34, 12); pose = (i) => { go(i); sparks(i); };
  } else if (name === 'arc_b') { const go = arcs(solid, glow, sp, T, [-13, 34], [15, -30], .3, .14, 33); pose = (i) => { go(i); sparks(i); };
  } else if (name === 'arc_c') { const go = arcs(solid, glow, sp, T, [-42, 18], [40, -14], .28, .16, 58); pose = (i) => { go(i); sparks(i); };
  } else if (name === 'wisp') { pose = smoke(smk, T, { seed: 3, n: 8, src: 1, h: 72, r0: 2.6, r1: 9, lean: 9, sway: 5, spread: 3, loops: 2, fade: .7 });
  } else if (name === 'smoke') { pose = smoke(smk, T, { seed: 8, n: 9, src: 5, h: 86, r0: 5, r1: 17, lean: 14, sway: 6, spread: 9, loops: 2, fade: .7, glow: 16, embers: 7, solid });
  } else if (name === 'wreck') { pose = smoke(smk, T, { seed: 14, n: 7, src: 13, srcY: 6, h: 96, r0: 6, r1: 22, lean: 24, sway: 7, spread: 13, loops: 3, fade: .72, glow: 18, embers: 9, solid });
  } else if (name === 'debris') { s = 4;
    const iron = () => mat(3, rr(-.16, .02)), steel = () => mat(1, -.3), put = (o, x, y, z, rx, ry, rz) => { o.position.set(x, y, z); o.rotation.set(rx, ry, rz); solid.add(o); return o; };
    const plate = (w, h) => { const g = new THREE.Group(), sh = new THREE.Shape(); [[-w / 2, -h / 2], [w * .3, -h / 2], [w * .5, -h * .2], [w * .38, h * .1], [w * .5, h / 2], [-w * .1, h * .42], [-w * .2, h / 2], [-w / 2, h * .4]].forEach((p, i) => (i ? sh.lineTo(...p) : sh.moveTo(...p)));
      add(g, new THREE.ExtrudeGeometry(sh, { depth: 1.6, bevelEnabled: true, bevelThickness: .6, bevelSize: .5, bevelSegments: 1 }), iron());
      for (const [x, y] of [[-w * .38, -h * .34], [-w * .38, h * .26], [w * .18, -h * .34]]) add(g, new THREE.SphereGeometry(1.3, 8, 6), mat(1), x, y, 2.4); return g; };
    put(plate(30, 20), -44, 7, 0, -.55, .3, .32); put(plate(22, 17), 47, 6, 6, -.6, -.4, -.45); put(plate(17, 12), 10, 1, 12, -1, .2, .15);
    put(gear(13, 11, 0, 8, steel()), -19, 3, 10, -.75, .15, .7); put(gear(8, 9, 0, 9, iron()), 27, 0, 14, -.85, 0, .2);
    const pipe = put(new THREE.Group(), 55, -2, 16, 0, .3, 1.35); add(pipe, new THREE.CylinderGeometry(3.2, 3.2, 20, 12), iron()); add(pipe, new THREE.CylinderGeometry(4.2, 4.2, 3, 12), steel(), 0, 9); add(pipe, new THREE.CylinderGeometry(2, 2, 1, 10), mat(3, -.6), 0, 11);
    const v = put(new THREE.Group(), -56, -4, 14, 0, 0, 0); v.add(valve(.42)); v.rotation.set(-.8, .2, .5);
    for (const [x, y] of [[-30, -6], [-6, -7], [2, 6], [19, -8], [38, -7], [-39, -5], [62, 6], [-62, 4]]) { const b = put(new THREE.Group(), x, y, 20, rr(-1, 0), rr(-.5, .5), rr(0, 3)); add(b, new THREE.CylinderGeometry(2.4, 2.4, 2, 6), steel()); add(b, new THREE.CylinderGeometry(1.1, 1.1, 5, 8), iron(), 0, -3); }
  } else if (name === 'mask') {
    const m = new THREE.ShaderMaterial({ vertexShader: VS, fragmentShader: `varying vec3 q; ${NOISE}
      vec2 cell(vec2 p){ vec2 i=floor(p),f=fract(p); float a=9.,b=9.; for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){ vec2 g=vec2(x,y), o=vec2(h2(i+g+3.1),h2((i+g).yx+19.7)); float d=length(g+o-f); if(d<a){b=a;a=d;}else if(d<b)b=d; } return vec2(a,b); }
      void main(){ vec2 p=q.xy; float so=9.;
        vec4 B[6]; B[0]=vec4(-14,66,25,1); B[1]=vec4(26,38,20,1.25); B[2]=vec4(-32,24,18,1.5); B[3]=vec4(8,94,19,1.7); B[4]=vec4(38,82,17,2.); B[5]=vec4(2,12,30,2.2);
        for(int i=0;i<6;i++){ vec2 d=(p-B[i].xy)/B[i].z; d.y*=d.y>0.?.62:1.1; float r=length(d)+(fbm(p*.07+float(i)*9.)-.5)*.9+(fbm(p*.22)-.5)*.5; so=min(so, r*.26*B[i].w); }
        vec2 w=p+vec2(fbm(p*.09)-.5,fbm(p*.09+50.)-.5)*14.; vec2 c=cell(w*.042+.7); float e=(c.y-c.x)/.042;
        float hub=min(min(length(p-vec2(-14,62))/30., length(p-vec2(26,40))/27.), length(p-vec2(2,88))/24.);
        float cr = e < 1.7 - hub*.55 ? clamp(hub*.55+.1,0.,1.) : 1.;
        gl_FragColor=vec4(clamp(so,0.,1.), cr, 0., 1.); }` });
    const pl = add(solid, new THREE.PlaneGeometry(T.w, T.h), m); pl.geometry.translate(0, T.h / 2 - T.ay, 0);
  } else { // naprawa: zawór dokręcony dwoma skokami klucza, spaw, para
    s = 21; const X = 0, Y = 56, F = 1 / T.fps, g = new THREE.Group(), v = valve(1.12), w = wrench(), st = star(solid), gl = add(glow, planeG, glowMat(1), X, Y); g.position.set(X, Y, 0); w.position.z = 12; w.scale.setScalar(1.75); g.add(v, w); solid.add(g); st.position.set(X, Y, 40);
    sheaf(solid, sp, { t: 3 * F, x: X, y: Y, n: 44, a0: 5, a1: 175, v0: 120, v1: 340, l0: .2, l1: .42 });
    sheaf(solid, sp, { t: 7 * F, x: X, y: Y, n: 74, a0: -20, a1: 200, v0: 130, v1: 400, l0: .24, l1: .55 });
    const PH = [78, 104, 112, 36, 44, 62, 70, -14, -18, -14, -12, -4, 0], OUT = [16, 4, 0, 0, 0, 0, 0, 0, 0, 2, 9, 20, 0], VT = [0, 0, 0, -72, -72, -72, -72, -156, -156, -156, -156, -156, -156];
    const VS2 = [.55, .95, 1, 1.06, 1, 1, 1, 1.1, 1.03, 1, .96, .86, .55], ST = [0, 0, 0, 30, 17, 6, 0, 42, 27, 13, 0, 0, 0];
    const P = Array.from({ length: 22 }, (_, i) => ({ a: i / 22 * TAU + rr(-.1, .1), sp: rr(.8, 1.2), r: rr(.8, 1.25), sd: rr(0, 90) }));
    const steam = smoke(smk, T, { seed: 1, n: 1, src: 0, h: 0, r0: 1, r1: 1, lean: 0, sway: 0, spread: 0 }), U = smk.children[0].material.uniforms;
    pose = (i) => {
      const j = Math.min(i, 12); g.visible = i < 13; v.rotation.z = VT[j] * D; v.scale.setScalar(1.12 * VS2[j]); w.visible = i < 12; w.rotation.z = (PH[j] + 90) * D; w.position.x = Math.cos((PH[j]) * D) * OUT[j]; w.position.y = Math.sin(PH[j] * D) * OUT[j];
      heat(v, ST[j] > 15 && i < 13 ? .5 : 0); st.visible = gl.visible = i < 13 && ST[j] > 0; st.scale.setScalar(ST[j] || 1); st.rotation.z = i * .3; gl.scale.setScalar(ST[j] * 1.25 || 1); sparks(i);
      steam(0); U.P.value.forEach((q) => q.set(0, 0, 1, 0)); const u = (i - 6.4) / 11; // para ucieka przy podstawie, trochę spod zaworu
      if (u > 0) P.forEach((p, k) => { const e = 1 - (1 - u) ** 2.4, low = k % 5; U.P.value[k].set(low ? Math.cos(p.a) * 58 * e : Math.cos(p.a) * (14 + 40 * e * p.sp), low ? 3 + (k % 3) * 4 * p.r + 20 * u * p.sp : Y + Math.sin(p.a) * (12 + 34 * e * p.sp) + u * 14, p.r * (low ? 4 + 13 * u : 6 + 10 * u), Math.min(1, u * 8) * Math.max(0, 1 - u * 1.12) ** 1.25); U.Q.value[k].set(p.sd, u, 0, 0); });
    };
  }
  const cam = new THREE.OrthographicCamera(-T.ax, T.w - T.ax, T.h - T.ay, -T.ay, -200, 200);
  return { solid, glow, smoke: smk, pose, cam, T };
}
const B = {}; for (const n in TAPES) B[n] = build(n);
window.api = { tapes: Object.fromEntries(Object.entries(TAPES).map(([k, v]) => [k, v.n])), meta: TAPES, render(n, i, layer) {
  const b = B[n]; R.setSize(b.T.w * SS, b.T.h * SS, false); b.pose(i); R.render(b[layer], b.cam); return R.domElement.toDataURL('image/png'); } };
window.ready = true;
