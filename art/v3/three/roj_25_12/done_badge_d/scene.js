// done_badge_d – odznaka pracownika: tarcza z miotłą i chwytakiem-pułapką na krzyż.
// Jednostka sceny = 1 px rozmiaru docelowego (48×52). Kamera na wprost (ortho), światło z lewej-góry.
import * as THREE from 'three';

const W = 48, H = 52, K = 24;
const V2 = THREE.Vector2, V3 = THREE.Vector3;
const rnd = (() => { let s = 7; return () => ((s = (s * 16807) % 2147483647) / 2147483647); })();

const ren = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
ren.setSize(W * K, H * K, false);
ren.toneMapping = THREE.NeutralToneMapping;
ren.toneMappingExposure = 1.0;
ren.shadowMap.enabled = true;
ren.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 200);
cam.position.set(0, 0, 100);

// ---------- otoczenie: ciemny warsztat z trzema świetlikami (daje pasy na metalu zamiast plastikowego połysku)
const env = (() => {
  const s = new THREE.Scene();
  const box = (x, y, z, w, h, c, p) => {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(p), side: 2 }));
    m.position.set(x, y, z); m.lookAt(0, 0, 0); s.add(m);
  };
  s.add(new THREE.Mesh(new THREE.SphereGeometry(50, 24, 16), new THREE.MeshBasicMaterial({ color: 0x34323b, side: 1 })));
  box(-14, 17, 12, 12, 7, 0xfff1ec, 9);
  box(-20, 0, 9, 4, 20, 0xf3d8d8, 2.4);
  box(18, 6, 8, 3, 16, 0xb4b9cc, 1.6);
  box(6, -18, 8, 16, 3, 0xb06a6a, 1.2);
  box(0, 4, 30, 9, 3, 0xffffff, 0.8);
  return new THREE.PMREMGenerator(ren).fromScene(s, 0.02).texture;
})();

// ---------- faktury
function canvasTex(w, h, fn) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; fn(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 8; return t;
}
// kute żelazo: plamy + drobne rysy
const hammered = canvasTex(512, 512, (g, w, h) => {
  g.fillStyle = '#808080'; g.fillRect(0, 0, w, h);
  for (let i = 0; i < 700; i++) {
    const x = rnd() * w, y = rnd() * h, r = 8 + rnd() * 20, up = rnd() > 0.5 ? 255 : 0;
    const q = g.createRadialGradient(x, y, 0, x, y, r); q.addColorStop(0, `rgba(${up},${up},${up},.16)`); q.addColorStop(1, `rgba(${up},${up},${up},0)`);
    g.fillStyle = q; g.fillRect(x - r, y - r, 2 * r, 2 * r);
  }
  for (let i = 0; i < 160; i++) {
    g.strokeStyle = `rgba(${rnd() > 0.5 ? '255,255,255' : '0,0,0'},.18)`; g.lineWidth = 0.8 + rnd();
    const x = rnd() * w, y = rnd() * h, a = rnd() * 6.3, l = 10 + rnd() * 40;
    g.beginPath(); g.moveTo(x, y); g.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l); g.stroke();
  }
});
hammered.repeat.set(1 / 22, 1 / 22);
// giloszowany grunt pod szkliwem: promienie + koła. Współrzędne = jednostki sceny (UV 0..1 = −18..18)
const rays = canvasTex(1024, 1024, (g, w, h) => {
  g.fillStyle = '#777'; g.fillRect(0, 0, w, h); g.translate(w / 2, h / 2);
  for (let i = 0; i < 48; i++) {
    g.rotate(Math.PI / 24); g.fillStyle = i % 2 ? '#b8b8b8' : '#3c3c3c';
    g.beginPath(); g.moveTo(0, 0); g.lineTo(w, -w * 0.034); g.lineTo(w, w * 0.034); g.fill();
  }
  g.strokeStyle = 'rgba(0,0,0,.55)'; g.lineWidth = 7;
  for (const r of [120, 250, 380]) { g.beginPath(); g.arc(0, 0, r, 0, 7); g.stroke(); }
});

const enamel = (lo, mid, hi) => canvasTex(1024, 1024, (g, w, h) => {
  g.fillStyle = mid; g.fillRect(0, 0, w, h); g.save(); g.translate(w / 2, h / 2);
  for (let i = 0; i < 12; i++) { g.rotate(Math.PI / 6); g.fillStyle = hi; g.beginPath(); g.moveTo(0, 0); g.lineTo(w, -w * 0.105); g.lineTo(w, w * 0.105); g.fill(); }
  g.restore();
  const q = g.createRadialGradient(w / 2, h * 0.46, w * 0.08, w / 2, h / 2, w * 0.5); q.addColorStop(0, 'rgba(0,0,0,0)'); q.addColorStop(1, lo);
  g.fillStyle = q; g.fillRect(0, 0, w, h);
});
const srgb = (t) => { t.colorSpace = THREE.SRGBColorSpace; return t; };
const M = (o) => new THREE.MeshPhysicalMaterial({ envMap: env, ...o });
const iron = (c, r = 0.42, m = 0.85, b = 0.5) => M({ color: c, metalness: m, roughness: r, bumpMap: hammered, bumpScale: b });
const MAT = {
  1: {
    rim: iron(0x5a5963, 0.42), bead: iron(0x86848f, 0.32), back: iron(0x26252b, 0.5), rivet: iron(0x74727f, 0.3, 0.9, 0),
    field: M({ map: srgb(enamel('#08070a', '#121115', '#312f38')), metalness: 0.5, roughness: 0.62, bumpMap: rays, bumpScale: 0.8 }),
    wood: iron(0x9a98a4, 0.45), bristle: iron(0xb4b1bd, 0.5, 0.6, 0), band: iron(0x55535e, 0.4), jaw: iron(0xc8c6d2, 0.4, 0.7),
    cup: iron(0x6a6873, 0.42),
  },
  2: {
    rim: iron(0xa9adb8, 0.30, 0.95), bead: iron(0xd2d6df, 0.22, 0.95, 0.2), back: iron(0x4d505c, 0.45), rivet: iron(0xe4e7ee, 0.18, 0.95, 0),
    field: M({ map: srgb(enamel('#3a1416', '#98101a', '#d0201e')), metalness: 0.25, roughness: 0.38, bumpMap: rays, bumpScale: 1.4, clearcoat: 1, clearcoatRoughness: 0.12, emissive: 0x5a0508, emissiveIntensity: 0.2 }),
    wood: M({ color: 0x8a6a6c, metalness: 0.05, roughness: 0.55 }), bristle: M({ color: 0xe6c6c0, metalness: 0, roughness: 0.65 }),
    band: iron(0x7d818d, 0.3), jaw: iron(0xe4e7ee, 0.36, 0.7, 0.2),
    orb: M({ color: 0x71b071, metalness: 0, roughness: 0.12, clearcoat: 1, emissive: 0x4fae5a, emissiveIntensity: 0.75 }), cup: iron(0xb4b9c6, 0.36, 0.85),
    leaf: iron(0xb4bac8, 0.38, 0.85, 0), stem: iron(0x5c6270, 0.4), ribbon: M({ color: 0x8a1216, metalness: 0, roughness: 0.62, side: 2, sheen: 0.6, sheenColor: new THREE.Color(0xef6a5a), sheenRoughness: 0.5 }),
    ribbonDark: M({ color: 0x4a1012, metalness: 0, roughness: 0.75, side: 2 }), trim: M({ color: 0xd8b5b5, metalness: 0, roughness: 0.6 }),
  },
};

// ---------- narzędzia geometrii
function shieldShape(w, top, bot, k = 1) {   // herb: górna krawędź lekko wklęsła, ostre rogi, ostry dół
  const s = new THREE.Shape();
  s.moveTo(-w, top);
  s.quadraticCurveTo(-w * 0.5, top - 2.2 * k, 0, top - 0.4 * k);
  s.quadraticCurveTo(w * 0.5, top - 2.2 * k, w, top);
  s.bezierCurveTo(w * 1.02, top - (top - bot) * 0.5, w * 0.72, bot + (top - bot) * 0.2, 0, bot);
  s.bezierCurveTo(-w * 0.72, bot + (top - bot) * 0.2, -w * 1.02, top - (top - bot) * 0.5, -w, top);
  return s;
}
const ext = (shape, d, b, bs = b, seg = 5) => new THREE.ExtrudeGeometry(shape, { depth: d, bevelEnabled: b > 0, bevelThickness: b, bevelSize: bs, bevelOffset: -bs, bevelSegments: seg, curveSegments: 40 });
const ringShape = (o, i) => { o.holes.push(new THREE.Path(i.getPoints(40).slice(0, -1).reverse())); return o; };
const mesh = (g, m, z = 0) => { const x = new THREE.Mesh(g, m); x.position.z = z; x.castShadow = x.receiveShadow = true; return x; };
const tube = (pts, r, m, n = 40) => mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((p) => new V3(...p))), n, r, 10), m);

// ---------- tarcza
const C = { y: -1.5 };
function shield(m) {
  const g = new THREE.Group();
  g.add(mesh(ext(shieldShape(15.6, 15, -20), 1.4, 0.9), m.back, -2.4));
  g.add(mesh(ext(ringShape(shieldShape(15.6, 15, -20), shieldShape(12.6, 11.9, -15.9, 0.9)), 1.2, 1.1, 1.25, 7), m.rim, 0));
  g.add(mesh(ext(ringShape(shieldShape(12.9, 12.2, -16.4, 0.9), shieldShape(11.9, 11.2, -15.0, 0.9)), 0.2, 0.45, 0.45), m.bead, 1.5));
  const f = ext(shieldShape(12.8, 12.1, -16.2, 0.9), 0.4, 0), uv = f.attributes.uv, p = f.attributes.position;
  for (let i = 0; i < p.count; i++) uv.setXY(i, p.getX(i) / 36 + 0.5, (p.getY(i) + 1) / 36 + 0.5);
  g.add(mesh(f, m.field, 0.1));
  // nity
  for (const [x, y] of [[-13.6, 12.6], [13.6, 12.6], [-13.4, 1.5], [13.4, 1.5], [-5.4, -14.5], [5.4, -14.5]]) {
    const r = mesh(new THREE.SphereGeometry(1.0, 24, 16), m.rivet, 2.2); r.position.x = x; r.position.y = y; r.scale.z = 0.8; g.add(r);
  }
  return g;
}
// palniki na górnej krawędzi (poziom 1: zgaszone)
const CUPS = [[-8.6, 13.7, 1.0], [0, 14.9, 1.15], [8.6, 13.7, 1.0]];
function cups(m) {
  const g = new THREE.Group();
  for (const [x, y, s] of CUPS) {
    const pr = [[0, -1.4], [2.3, -1.4], [1.9, -0.7], [2.0, 0], [2.5, 1.0], [2.7, 1.5], [2.7, 2.1], [2.2, 2.1], [1.8, 1.4], [0, 1.2]].map(([a, b]) => new V2(a, b));
    const c = mesh(new THREE.LatheGeometry(pr, 40), m.cup, 1.2); c.position.x = x; c.position.y = y; c.scale.setScalar(s); g.add(c);
  }
  return g;
}

// ---------- godło
const ANG = 0.72;                        // odchylenie od pionu
function broom(m) {                      // oś lokalna +y, głowa u góry
  const g = new THREE.Group();
  g.add(tube([[0, -13.2, 0], [0.12, -6, 0], [-0.08, 0, 0], [0, 4.4, 0]], 1.1, m.wood));
  for (const y of [-12.6, -9.4]) { const r = mesh(new THREE.TorusGeometry(1.0, 0.38, 10, 30), m.band); r.rotation.x = Math.PI / 2; r.position.y = y; g.add(r); }
  // głowa: 2 warstwy witek
  for (let l = 0; l < 2; l++) for (let i = 0; i < 9 - l; i++) {
    const u = (i - (8 - l) / 2) / 4, tip = 12.6 - Math.abs(u) * 1.5 + (rnd() - 0.5) * 1.4;
    g.add(tube([[u * 1.1, 3.0, l * 0.5], [u * 2.0, 5.4, 0.6 + l * 0.5], [u * 3.3, 8.6, 0.9 + l * 0.5], [u * 4.5, tip, 0.2 + l * 0.6]], 0.58, m.bristle, 20));
  }
  const core = new THREE.Shape(); core.moveTo(-1.2, 3); core.lineTo(1.2, 3); core.lineTo(4.1, 11); core.lineTo(-4.1, 11);
  g.add(mesh(ext(core, 0.6, 0.2), m.band, -0.3));
  for (const [y, w] of [[3.4, 1.9], [5.4, 2.6]]) { const b = tube([[-w, y - 0.15, 0.4], [-w * 0.5, y + 0.05, 1.7], [w * 0.5, y + 0.05, 1.7], [w, y - 0.15, 0.4]], 0.55, m.band); g.add(b); }
  return g;
}
function catcher(m) {                    // chwytak: drzewce + rozwarte zębate szczęki, w nich pochwycona kula
  const g = new THREE.Group();
  g.add(tube([[0, -13.2, 0], [0, 3.4, 0]], 1.05, m.wood));
  for (const y of [-12.6, -9.4]) { const r = mesh(new THREE.TorusGeometry(0.98, 0.38, 10, 30), m.band); r.rotation.x = Math.PI / 2; r.position.y = y; g.add(r); }
  const cy = 8.3, R = 5.3;
  for (const sg of [-1, 1]) {
    const a0 = -Math.PI / 2 + 0.05, a1 = Math.PI / 2 - 0.72, s = new THREE.Shape(), n = 3, ri = R - 1.15;
    const P = (a, r) => [sg * Math.cos(a) * r, cy + Math.sin(a) * r];
    s.moveTo(...P(a0, R)); for (let i = 1; i <= 40; i++) s.lineTo(...P(a0 + (a1 - a0) * i / 40, R));
    s.lineTo(...P(a1 + 0.20, R + 0.9)); s.lineTo(...P(a1 + 0.05, ri - 0.3));
    for (let i = n; i > 0; i--) {        // zęby do środka
      const b = a0 + 0.3 + (a1 - a0 - 0.3) * i / n, c = a0 + 0.3 + (a1 - a0 - 0.3) * (i - 1) / n;
      s.lineTo(...P(b, ri)); s.lineTo(...P((b + c) / 2, ri - 2.0)); s.lineTo(...P(c, ri));
    }
    g.add(mesh(ext(s, 0.7, 0.55, 0.38, 5), m.jaw, 0.4));
  }
  const hub = mesh(new THREE.CylinderGeometry(1.55, 1.75, 1.5, 6), m.band, 0.9); hub.rotation.x = Math.PI / 2; hub.position.y = cy - R; g.add(hub);
  const bolt = mesh(new THREE.SphereGeometry(0.75, 20, 14), m.rivet, 1.7); bolt.position.y = cy - R; g.add(bolt);
  if (m === MAT[2]) { const orb = mesh(new THREE.SphereGeometry(1.75, 40, 28), m.orb, 0.9); orb.position.y = cy; g.add(orb); }  // poziom 1: pułapka pusta
  return g;
}
function emblem(m) {
  const g = new THREE.Group();
  const b = broom(m); b.rotation.z = -ANG; b.scale.x = 1.12; b.position.set(0, -1.2, 1.6); g.add(b);
  const c = catcher(m); c.rotation.z = ANG; c.position.set(0, -1.2, 3.4); g.add(c);
  g.position.y = -0.5; g.scale.set(1.0, 1.0, 1);
  return g;
}

// ---------- listki, wstęga, płomyki (poziom 2)
function leafGeo(L, w) {                 // migdał: dwie gładkie połówki spotykające się w ostrym nerwie
  const nu = 24, nv = 8, pos = [], idx = [], uv = [];
  for (const h of [-1, 1]) {
    const o = pos.length / 3;
    for (let i = 0; i <= nu; i++) for (let j = 0; j <= nv; j++) {
      const u = i / nu, v = h * j / nv, hw = w * Math.pow(Math.sin(Math.PI * Math.pow(u, 0.8)), 0.85);
      pos.push(v * hw + 0.7 * Math.sin(u * 2.4), u * L, (1 - Math.pow(Math.abs(v), 1.4)) * hw * 0.7 + Math.sin(u * 3) * 0.5); uv.push(u * 4, v * 4);
    }
    for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const p = o + i * (nv + 1) + j, q = p + nv + 1; idx.push(...(h > 0 ? [p, p + 1, q, p + 1, q + 1, q] : [p, q, p + 1, q, q + 1, p + 1])); }
  }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); return g;
}
function wreath(m, k) {
  const g = new THREE.Group(); if (k <= 0) return g;
  m.leaf.side = 2;
  for (const sg of [-1, 1]) {
    const b = new THREE.Group(); b.scale.x = sg;
    const at = (t) => { const a = -1.35 + t * 1.75; return [15.9 * Math.cos(a) + 0.6, -2.2 + 17.6 * Math.sin(a) + (t > 0.7 ? (t - 0.7) * 3 : 0)]; };
    const pts = []; for (let i = 0; i <= 16; i++) { const [x, y] = at(i / 16 * Math.min(1, k * 1.15)); pts.push([x, y, -2.2]); }
    b.add(tube(pts, 0.55, m.stem));
    const n = 5;
    for (let i = 0; i < n; i++) for (const side of [1, -1]) {
      const t = 0.12 + i / (n - 1) * 0.86, s = Math.max(0, Math.min(1, (k * 1.5 - t) * 2)); if (s <= 0) continue;
      const [x, y] = at(t), [x2, y2] = at(Math.min(1.02, t + 0.02)), dir = Math.atan2(y2 - y, x2 - x) - Math.PI / 2;
      const last = i === n - 1;
      const l = new THREE.Mesh(leafGeo(last ? 8.2 : 7.8, 2.25), m.leaf); l.castShadow = l.receiveShadow = true;
      l.position.set(x, y, -1.8 + i * 0.12 + (side > 0 ? 0.5 : 0)); l.rotation.z = dir - side * (last ? 0.26 : 0.52) * (0.5 + 0.5 * s); l.scale.setScalar(s); l.scale.x *= side > 0 ? -1 : 1; b.add(l);
    }
    g.add(b);
  }
  return g;
}
function band(fn, w, n = 60) {           // pasek: fn(t) -> [x, y, z], szerokość w pionie
  const pos = [], idx = [], uv = [];
  for (let i = 0; i <= n; i++) { const [x, y, z, ww] = fn(i / n); for (let j = 0; j <= 4; j++) { pos.push(x, y + (j / 4 - 0.5) * (ww || w), z); uv.push(i / n, j / 4); } }
  for (let i = 0; i < n; i++) for (let j = 0; j < 4; j++) { const a = i * 5 + j; idx.push(a, a + 5, a + 1, a + 5, a + 6, a + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); return g;
}
function ribbon(m, k) {
  const g = new THREE.Group(); if (k <= 0) return g;
  const X = 12.5 * k, yc = (x) => -20.6 + 0.020 * x * x;
  const add = (geo, mat) => { const o = new THREE.Mesh(geo, mat); o.castShadow = o.receiveShadow = true; g.add(o); };
  const main = (t) => { const x = (t * 2 - 1) * X; return [x, yc(x), 4.6 + 0.9 * Math.cos(x * 0.2) + 0.25 * Math.sin(x * 1.1)]; };
  add(band(main, 5.6), m.ribbon);
  for (const e of [-2.1, 2.1]) add(band((t) => { const p = main(t); return [p[0], p[1] + e, p[2] + 0.12]; }, 0.5), m.trim);
  for (const u of [0.12, 0.88]) { const p = main(u), b = mesh(new THREE.SphereGeometry(0.75, 20, 14), m.rivet, p[2]); b.position.x = p[0]; b.position.y = p[1]; g.add(b); }
  for (const sg of [-1, 1]) {
    const x0 = X, y0 = yc(X);
    add(band((t) => [sg * (x0 - 3.6 * t), y0 - 1.5 * t, 4.4 - 3.2 * t], 5.6, 12), m.ribbonDark);   // zakładka
    const s = new THREE.Shape(), a = x0 - 3.6, l = 9.4 * k;                                        // ogon z wcięciem
    const yy = (x) => y0 - 1.5 + 0.13 * (x - a);
    s.moveTo(sg * a, yy(a) - 2.8); s.lineTo(sg * (a + l), yy(a + l) - 2.8); s.lineTo(sg * (a + l - 2.7), yy(a + l)); s.lineTo(sg * (a + l), yy(a + l) + 2.8); s.lineTo(sg * a, yy(a) + 2.8);
    add(ext(s, 0.3, 0.12), m.ribbon); g.children.at(-1).position.z = 0.9;
  }
  return g;
}
const flameMat = (y0, h) => new THREE.ShaderMaterial({
  uniforms: { y0: { value: y0 }, h: { value: h } },
  vertexShader: 'varying vec3 n; varying vec3 p; void main(){ n = normalize(normalMatrix*normal); vec4 w = modelMatrix*vec4(position,1.); p = w.xyz; gl_Position = projectionMatrix*viewMatrix*w; }',
  fragmentShader: `varying vec3 n; varying vec3 p; uniform float y0,h; void main(){
    float t = clamp((p.y-y0)/h,0.,1.); float f = clamp(abs(n.z),0.,1.);
    float hot = smoothstep(.35,1.,f)*(1.-smoothstep(.25,.85,t));
    vec3 c = mix(vec3(.15,.36,.20), vec3(.36,.74,.38), smoothstep(.05,.65,f));
    c = mix(c, vec3(.90,1.,.86), hot); gl_FragColor = vec4(c,1.); }`,
});
function flames(k) {
  const g = new THREE.Group();
  CUPS.forEach(([x, y, s], i) => {
    const h = [7.0, 8.6, 7.0][i] * k[i]; if (h <= 0) return;
    const dir = [-1, 1, 1][i], base = y + 1.4 * s;
    const tongue = (R, h, x0, y0, lean) => {
      const pr = []; for (let j = 0; j <= 40; j++) { const u = j / 40; pr.push(new V2(R * Math.pow(Math.sin(Math.PI * Math.pow(u, 0.52)), 0.95) * (1 - 0.25 * u) + 0.001, u * h)); }
      const geo = new THREE.LatheGeometry(pr, 40), p = geo.attributes.position;
      for (let j = 0; j < p.count; j++) { const u = p.getY(j) / h; p.setX(j, p.getX(j) + lean * (Math.sin(u * 4.6) * 0.85 * u + u * u * 0.6)); }
      geo.computeVertexNormals();
      const m = new THREE.Mesh(geo, flameMat(y0 + C.y, h)); m.position.set(x0, y0, 2.5); g.add(m);
    };
    const q = Math.min(1.12, 0.45 + 0.55 * k[i]);
    tongue(2.2 * s * q, h, x, base, dir);
    tongue(1.35 * s * q, h * 0.62, x - dir * 1.35 * s * q, base + 0.2, -dir * 1.5);
    tongue(1.1 * s * q, h * 0.48, x + dir * 1.55 * s * q, base + 0.2, dir * 1.4);
  });
  return g;
}

// ---------- pozy i render
const POSES = {
  L1: { lv: 1, leaf: 0, rib: 0, fl: [0, 0, 0] },
  L2: { lv: 2, leaf: 1, rib: 1, fl: [1, 1, 1] },
  N2: { lv: 2, leaf: 0, rib: 0, fl: [0, 0, 0] },
  G2: { lv: 2, leaf: 0.5, rib: 0.55, fl: [0, 0, 0] },
  G3: { lv: 2, leaf: 1, rib: 1, fl: [0.35, 0.7, 0.35] },
  G4: { lv: 2, leaf: 1, rib: 1, fl: [1.15, 1.1, 1.15] },
};
function shot(scene, n, jitter) {
  const w = W * K, h = H * K, acc = new Float32Array(w * h * 4), c = document.createElement('canvas'); c.width = w; c.height = h;
  const g = c.getContext('2d', { willReadFrequently: true });
  for (let i = 0; i < n; i++) {
    if (jitter) jitter(i, n);
    ren.render(scene, cam); g.clearRect(0, 0, w, h); g.drawImage(ren.domElement, 0, 0);
    const d = g.getImageData(0, 0, w, h).data; for (let j = 0; j < acc.length; j++) acc[j] += d[j];
  }
  const im = g.createImageData(w, h); for (let j = 0; j < acc.length; j++) im.data[j] = Math.round(acc[j] / n);
  g.putImageData(im, 0, 0); return c.toDataURL();
}
const flat = (c) => new THREE.MeshBasicMaterial({ color: c, side: 2, toneMapped: false });
window.api = {
  poses: Object.keys(POSES),
  render(name, n) {
    const P = POSES[name], m = MAT[P.lv], s = new THREE.Scene(), g = new THREE.Group(); s.add(g); g.position.y = C.y;
    s.environment = env; s.environmentIntensity = P.lv === 1 ? 0.85 : 0.8;
    const em = emblem(m), fl = flames(P.fl), body = [shield(m), cups(m), wreath(m, P.leaf), ribbon(m, P.rib)];
    g.add(...body, em, fl);
    const light = (c, i, shadow) => {
      const l = new THREE.DirectionalLight(c, i); s.add(l, l.target); l.castShadow = shadow;
      if (shadow) { l.shadow.mapSize.set(1536, 1536); Object.assign(l.shadow.camera, { left: -30, right: 30, top: 30, bottom: -30, near: 1, far: 160 }); l.shadow.bias = -0.0006; l.shadow.normalBias = 0.06; }
      return l;
    };
    const key = light(0xfff0ea, 3.0, true), dome = light(0xcfd0e6, 1.3, true), rim = light(0xaab4d0, 0.7, false);
    rim.position.set(60, -18, 22);
    const glow = CUPS.map(([x, y], i) => { const l = new THREE.PointLight(0x6fd07a, 60 * P.fl[i], 14, 1.6); l.position.set(x, y + 4 + C.y, 7); s.add(l); return l; });
    fl.visible = false;
    const out = {};
    out.body = shot(s, n, (i, N) => {
      const a = i * 2.39996, r = Math.sqrt((i + 0.5) / N);
      key.position.set(-42 + Math.cos(a) * r * 9, 58 + Math.sin(a) * r * 9, 52);
      const q = r * 0.93; dome.position.set(Math.cos(a) * q * 80, Math.sin(a) * q * 80, Math.sqrt(1 - q * q) * 80 + 6);
    });
    glow.forEach((l) => l.removeFromParent());
    if (P.fl.some((v) => v > 0)) { fl.visible = true; body.forEach((b) => { b.visible = false; }); em.visible = false; out.flame = shot(s, 1); body.forEach((b) => { b.visible = true; }); em.visible = true; fl.visible = false; }
    // maska części (do ręcznych konturów): R = godło, G = tarcza+palniki, B = listki, RB = wstęga
    const paint = (o, c) => o.traverse((x) => { if (x.isMesh) x.material = flat(c); });
    paint(em, 0xff0000); paint(body[0], 0x00ff00); paint(body[1], 0x00ff00); paint(body[2], 0x0000ff); paint(body[3], 0xff00ff);
    out.mask = shot(s, 1);
    return out;
  },
};
window.ready = true;
