// Klatki „Krwawego deszczu” (splash0…2, gush) i „Nadgodzin” (lamp). Krew = metakule z trajektorii kropli (R – światło
// na bryle, G – połysk, B – krycie; barwę daje shaders/skill_blood.gdshader). Lampa = bryła 3D, potem gruby piksel.
import * as THREE from 'three';
import { rng, lerp, clamp } from './rng.js';

const N = 150;

/** Metakule/kapsuły [ax, ay, bx, by, ra, rb] → kanały R G B. */
function blobs(w, h, warp, bump) {
  const ren = new THREE.WebGLRenderer({ preserveDrawingBuffer: true });
  ren.setSize(w, h);
  ren.outputColorSpace = THREE.LinearSRGBColorSpace;
  const un = { ab: { value: [...Array(N)].map(() => new THREE.Vector4()) }, rr: { value: [...Array(N)].map(() => new THREE.Vector2()) },
    n: { value: 0 }, sz: { value: new THREE.Vector2(w, h) } };
  const mat = new THREE.ShaderMaterial({ uniforms: un, vertexShader: 'varying vec2 u; void main(){ u = uv; gl_Position = vec4(position.xy, 0., 1.); }',
    fragmentShader: `#define W ${warp.toFixed(1)}
      uniform vec4 ab[${N}]; uniform vec2 rr[${N}]; uniform int n; uniform vec2 sz; varying vec2 u;
      float hs(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
      float vn(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
        return mix(mix(hs(i), hs(i + vec2(1, 0)), f.x), mix(hs(i + vec2(0, 1)), hs(i + vec2(1, 1)), f.x), f.y); }
      float F(vec2 p){ float f = 0.; p += (vec2(vn(p / W), vn(p / W + 31.)) + .5 * vec2(vn(p / W * 2.7), vn(p / W * 2.7 + 9.)) - .75) * W * .55; for (int i = 0; i < ${N}; i++) { if (i >= n) break;
        vec2 a = p - ab[i].xy, b = ab[i].zw - ab[i].xy; float k = clamp(dot(a, b) / max(dot(b, b), .001), 0., 1.);
        float r = mix(rr[i].x, rr[i].y, k) * 2.; float d = dot(a - b * k, a - b * k) / max(r * r, .01);
        if (d < 1.) f += (1. - d) * (1. - d); } return f; }
      void main(){ vec2 p = vec2(u.x, 1. - u.y) * sz; float f = F(p), e = 1.1;
        vec2 g = vec2(F(p + vec2(e, 0.)) - F(p - vec2(e, 0.)), F(p + vec2(0., e)) - F(p - vec2(0., e))) / (2. * e);
        float gl = length(g), a = smoothstep(-.6, .6, (f - .5) / max(gl, .004));
        float hh = exp(-(f - .5) * .55);                                  // spłaszczona wysokość: garby także w środku
        vec3 nn = normalize(vec3(-g * hh * ${bump.toFixed(1)}, 1.));
        float dif = clamp(dot(nn, normalize(vec3(-.45, -.75, .55))), 0., 1.);
        float sp = pow(clamp(dot(nn, normalize(vec3(-.30, -.55, .78))), 0., 1.), 18.);
        vec2 q = min(p, sz - p); float vg = smoothstep(0., 10., min(q.x, q.y));
        gl_FragColor = vec4(.18 + .82 * dif, sp, 1., 1.) * a * vg; }` });
  const sc = new THREE.Scene(), cam = new THREE.OrthographicCamera(-1, 1, 1, -1, -1, 1);
  sc.add(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), mat));
  return (list) => {
    list = list.filter((c) => c[4] > 0.4 || c[5] > 0.4).slice(0, N);
    list.forEach((c, i) => { un.ab.value[i].set(c[0], c[1], c[2], c[3]); un.rr.value[i].set(c[4], c[5]); });
    un.n.value = list.length;
    ren.render(sc, cam);
    return ren.domElement.toDataURL('image/png');
  };
}

/** Rozbryzg kropli na posadzce (rzut 3/4): niska korona i krople odrywające się od niej. */
function splash(n) {
  const w = 192, h = 160, cx = 96, cy = 118, FY = 0.46, draw = blobs(w, h, 9, 7), r = rng(50 + n * 91);
  const m = 14, rim = [...Array(m)].map((_, i) => ({ an: (i + r() * 0.7) / m * 6.283, up: lerp(0.45, 1.25, r()), k: lerp(0.8, 1.25, r()) }));
  const dr = [...Array(17)].map(() => ({ an: r() * 6.283, v: lerp(60, 210, r()), vy: lerp(170, 390, r()), r: lerp(1.3, 3.6, r() ** 1.5), t0: r() * 0.035 }));
  return { frames: 12, render(f) {
    const t = (f + 0.6) / 30, out = [];
    const R = 37 * (1 - Math.exp(-t / 0.075)), up = 21 * Math.sin(clamp(t / 0.21) * 3.1416) ** 0.8, thin = clamp(1.15 - t / 0.36);
    for (const q of rim) {  // ściana korony: słupki od posadzki do brzegu
      const x = cx + Math.cos(q.an) * R * q.k, y = cy + Math.sin(q.an) * R * q.k * FY;
      out.push([x, y, x + Math.cos(q.an) * up * 0.35, y - up * q.up, 5.2 * thin, 2.2 * thin]);
    }
    if (t < 0.12) out.push([cx, cy, cx, cy - 8 * (1 - t / 0.12), 11 * (1 - t / 0.13), 6 * (1 - t / 0.13)]);
    for (let i = 0; i < 20; i++) {  // niski wał rozlewa się po kamieniu
      const a = (i / 20) * 6.283, b = ((i + 1) / 20) * 6.283, R1 = R * 1.12, s = 3.6 * clamp(1.05 - t / 0.21);
      out.push([cx + Math.cos(a) * R1, cy + Math.sin(a) * R1 * FY, cx + Math.cos(b) * R1, cy + Math.sin(b) * R1 * FY, s, s]);
    }
    for (const d of dr) {
      const u = t - d.t0, at = (s) => [cx + Math.cos(d.an) * d.v * s, cy + Math.sin(d.an) * d.v * s * FY - d.vy * s + 700 * s * s];
      if (u <= 0) continue;
      const a = at(u), b = at(Math.max(0, u - 0.022));
      if (a[1] > cy + Math.sin(d.an) * d.v * u * FY + 3) continue;
      const s = d.r * clamp(1.25 - u / 0.42);
      out.push([...a, ...b, s, s * 0.3]);
    }
    return draw(out);
  } };
}

/** Chlust z automatu przez pole gry: od prawej krawędzi w lewo, rwie się na nitki i krople. */
function gush() {
  const w = 1408, h = 560, ox = 1400, oy = 250, draw = blobs(w, h, 34, 26), r = rng(77);
  const ps = [...Array(N)].map((_, i) => {
    const fast = r(), an = (r() + r() + r() - 1.5) * 0.62;
    return { vx: -lerp(700, 5200, fast ** 1.3), vy: an * lerp(900, 1500, fast) - 160, r: lerp(3, 25, r() ** 2.4) * lerp(1.15, 0.7, fast), t0: r() * 0.10, k: r() };
  });
  return { frames: 14, render(f) {
    const t = (f + 0.7) / 24, out = [];
    for (const p of ps) {
      const D = 3.4, at = (s) => { const e = (1 - Math.exp(-D * s)) / D; return [ox + p.vx * e, oy + p.vy * e + 1500 * s * s * 0.5]; };
      const u = t - p.t0;
      if (u <= 0) continue;
      const a = at(u), b = at(Math.max(0, u - lerp(0.03, 0.075, p.k))), s = p.r * clamp(1.2 - u / lerp(0.35, 0.62, p.k));
      out.push([...a, ...b, s, s * 0.22]);
    }
    return draw(out);
  } };
}

/** Lampa alarmowa pod stropem: zacisk, klosz z kratą i obracający się odbłyśnik; 24 klatki = pół obrotu (dwa lustra). */
function lamp() {
  const w = 448, h = 512, ren = new THREE.WebGLRenderer({ alpha: true, antialias: true, preserveDrawingBuffer: true });
  ren.setSize(w, h);
  const sc = new THREE.Scene(), cam = new THREE.OrthographicCamera(-1.4, 1.4, 1.6, -1.6, -10, 10);
  cam.position.set(0, -0.55, 3); cam.lookAt(0, 0, 0);
  const M = (c, o = {}) => new THREE.MeshStandardMaterial({ color: c, roughness: 0.55, metalness: 0.35, ...o });
  const iron = M(0x4b4a5a), dark = M(0x2c2b37), add = (g, m, y = 0) => { const q = new THREE.Mesh(g, m); q.position.y = y; sc.add(q); return q; };
  add(new THREE.CylinderGeometry(0.16, 0.16, 0.9, 20), dark, 1.35);
  add(new THREE.BoxGeometry(1.5, 0.16, 0.6), iron, 1.02);
  add(new THREE.CylinderGeometry(0.62, 0.78, 0.30, 32), iron, 0.80);
  add(new THREE.CylinderGeometry(0.80, 0.80, 0.10, 32), dark, 0.62);
  const spin = new THREE.Group();
  sc.add(spin);
  const hot = new THREE.MeshBasicMaterial({ color: 0xf3d8d8 });
  spin.add(new THREE.Mesh(new THREE.SphereGeometry(0.17, 20, 16), hot));
  for (const s of [1, -1]) {  // dwa lustra plecami do siebie
    const m = new THREE.Mesh(new THREE.CylinderGeometry(0.36, 0.36, 0.72, 24, 1, true, -1.1, 2.2), new THREE.MeshBasicMaterial({ color: 0xf3d8d8, side: THREE.BackSide }));
    const o = new THREE.Mesh(m.geometry, new THREE.MeshBasicMaterial({ color: 0x3a1416, side: THREE.FrontSide }));
    for (const q of [m, o]) { q.rotation.y = s > 0 ? 0 : Math.PI; q.position.z = s * -0.02; spin.add(q); }
  }
  spin.position.y = 0.05;
  const glass = new THREE.MeshStandardMaterial({ color: 0xac1717, emissive: 0xac1717, emissiveIntensity: 0.8, roughness: 0.15, transparent: true, opacity: 0.62 });
  add(new THREE.CylinderGeometry(0.58, 0.58, 0.95, 40, 1, true), glass, 0.12);
  add(new THREE.SphereGeometry(0.58, 40, 20, 0, 6.2832, Math.PI / 2, Math.PI / 2), glass, -0.355);
  const bar = M(0x6f6c80);
  for (let i = 0; i < 6; i++) {
    const a = i / 6 * 6.2832 + 0.26, x = Math.sin(a) * 0.68, z = Math.cos(a) * 0.68;
    const q = add(new THREE.CylinderGeometry(0.045, 0.045, 1.0, 8), bar, 0.1);
    q.position.x = x; q.position.z = z;
  }
  for (const y of [0.18, -0.30]) { const q = add(new THREE.TorusGeometry(0.68, 0.045, 8, 48), bar, y); q.rotation.x = Math.PI / 2; }
  const d = new THREE.DirectionalLight(0xf3d8d8, 2.2); d.position.set(-2, 3, 3); sc.add(d, new THREE.AmbientLight(0x4b4a5a, 2.5));
  return { frames: 24, render(f) {
    spin.rotation.y = f / 24 * Math.PI;
    ren.render(sc, cam);
    return ren.domElement.toDataURL('image/png');
  } };
}

export const make = (k) => (k.startsWith('splash') ? splash(+k[6]) : { gush, lamp }[k]());
