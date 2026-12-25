// Kaseta na części: jednostka sceny = 1 komórka ikony, kamera ortograficzna obejmuje dokładnie siatkę ikony.
// Cieniowanie schodkowe w shaderze: ton = próg oświetlenia (światło z lewej-góry), kolory wprost z tokenów.
import * as T from 'three';
const TOK = await (await fetch('/tokens.json')).json();
const hex = (n) => { const v = parseInt(TOK.color.tokens.find((t) => t.name === n).value.slice(1), 16); return new T.Vector3(v >> 16, v >> 8 & 255, v & 255).divideScalar(255); };
const RAMP = {                                                    // ciemny → jasny
  iron: ['panel', 'ash-light', 'ash-light', 'bone-shade'], steel: ['ash-light', 'flesh-dark', 'bone-shade', 'bone'],
  brass: ['gold-dark', 'gold', 'gold', 'bone-shade'], red: ['scab', 'blood', 'blood', 'alarm'],
  lining: ['scab', 'scab', 'blood', 'blood'], inner: ['void-2', 'void-2', 'panel', 'panel'], dark: ['void', 'void', 'void', 'void'],
  spring: ['flesh', 'flesh', 'bone', 'bone'],
  hot: ['alarm', 'alarm', 'alarm', 'alarm'],
  bone: ['bone', 'bone', 'bone', 'bone'], trim: ['ash-light', 'flesh-dark', 'flesh', 'bone-shade'],
};
const ID = { lid: 1, spring: 2, bolt: 3, gear: 4, body: 5, stamp: 6 };   // wyższy = bliżej (konturuje dalszych)
const mats = [];
function mat(ramp, part) {
  const m = new T.ShaderMaterial({
    side: T.DoubleSide,
    uniforms: { r: { value: RAMP[ramp].map(hex) }, id: { value: ID[part] / 16 }, pass: { value: 0 } },
    vertexShader: 'varying vec3 p; void main(){ vec4 v = modelViewMatrix*vec4(position,1.); p = v.xyz; gl_Position = projectionMatrix*v; }',
    fragmentShader: `uniform vec3 r[4]; uniform float id; uniform float pass; varying vec3 p;
      void main(){ vec3 n = normalize(cross(dFdx(p), dFdy(p)));
        float l = dot(n, normalize(vec3(-.6,.75,.5)));
        vec3 c = l < .1 ? r[0] : l < .42 ? r[1] : l < .68 ? r[2] : r[3];
        gl_FragColor = vec4(pass > .5 ? vec3(id) : c, 1.); }`,
  });
  mats.push(m);
  return m;
}
const add = (g, geo, m, x = 0, y = 0, z = 0) => { const o = new T.Mesh(geo, m); o.position.set(x, y, z); g.add(o); return o; };
const box = (w, h, d) => new T.BoxGeometry(w, h, d);

function gear(r, teeth, hole, depth, tooth) {
  const s = new T.Shape(), n = teeth * 4;
  for (let i = 0; i <= n; i++) {
    const a = (i - .5) / n * Math.PI * 2, R = i % 4 < 2 ? r : r - tooth;
    s[i ? 'lineTo' : 'moveTo'](Math.cos(a) * R, Math.sin(a) * R);
  }
  s.holes.push(new T.Path().absarc(0, 0, hole, 0, Math.PI * 2, true));
  return new T.ExtrudeGeometry(s, { depth, bevelEnabled: true, bevelSize: .35, bevelThickness: .35, bevelSegments: 1, curveSegments: 20 });
}

function build(o) {
  const { w, h, d } = o, g = new T.Group();
  const iron = mat('iron', 'body'), trim = mat('trim', 'body'), dark = mat('dark', 'body');
  // korpus: cztery ścianki + ciemne wnętrze
  add(g, box(w, h, .8), iron, 0, h / 2, d / 2 - .4);
  add(g, box(w, h, .8), iron, 0, h / 2, -d / 2 + .4);
  for (const s of [-1, 1]) add(g, box(.8, h, d), iron, s * (w / 2 - .4), h / 2, 0);
  add(g, box(w - 1.6, .2, d - 1.6), dark, 0, h - 1.2, 0);
  // jasny rant z przodu i z boków, okucia narożne z mosiądzu
  add(g, box(w + .8, 1.15, .9), trim, 0, h - .45, d / 2 + .2);
  for (const s of [-1, 1]) add(g, box(.9, 1.15, d + .8), trim, s * (w / 2 + .1), h - .45, 0);
  const br = mat('brass', 'body');
  if (o.corners) for (const s of [-1, 1]) add(g, box(o.corners, o.corners, 1.2), br, s * (w / 2 - o.corners / 2 + .3), o.corners / 2 - .1, d / 2 + .1);
  // wieko na zawiasie z tyłu
  const lid = new T.Group();
  lid.position.set(0, h, -d / 2); lid.rotation.x = -o.open;
  add(lid, box(w, .9, o.lid), mat('iron', 'lid'), 0, .5, o.lid / 2);
  add(lid, box(w - 2 * o.frame, .3, o.lid - 2 * o.frame), mat(o.lining, 'lid'), 0, -.05, o.lid / 2);
  const lt = mat('trim', 'lid');
  add(lid, box(w + .6, 1.6, o.frame), lt, 0, .2, o.lid - o.frame / 2);
  for (const s of [-1, 1]) add(lid, box(o.frame, 1.6, o.lid), lt, s * (w / 2 - o.frame / 2 + .3), .2, o.lid / 2);
  g.add(lid);
  // zawartość
  if (o.gear) { const [x, y, z, r, n, hole, t] = o.gear; add(g, gear(r, n, hole, 1.6, t), mat('brass', 'gear'), x, y, z).rotation.set(-o.pitch, -(o.yaw || 0), 0, 'YXZ'); }   // zębatka patrzy prosto w kamerę
  if (o.bolt) {
    const [x, y, z, r, k, len] = o.bolt, b = new T.Group(), st = mat('steel', 'bolt');
    add(b, new T.CylinderGeometry(r, r, k, 6), st);
    add(b, new T.CylinderGeometry(r * .5, r * .5, len, 12), mat('steel', 'bolt'), 0, -len / 2, 0);
    b.position.set(x, y, z); b.rotation.z = o.boltTilt || 0; g.add(b);
  }
  if (o.spring) {
    const [x, y, z, r, n, step, th] = o.spring, st = mat('spring', 'spring');   // zwoje widziane z kantu: czyste paski
    for (let i = 0; i < n; i++) add(g, new T.CylinderGeometry(r, r, th, 16), st, x, y + i * step, z).rotation.set(-o.pitch, -(o.yaw || 0), -.12, 'YXZ');
  }
  // stempel firmy: czerwone pole z ciemnym rogatym znakiem (nie krzyż – biały krzyż na czerwieni czyta się jak apteczka)
  const [sx, sy, sw, sh, gl] = o.stamp, st = new T.Group();
  if (sw === sh) add(st, new T.CylinderGeometry(sw / 2 - .4, sw / 2, .8, 20), mat('red', 'stamp')).rotation.x = Math.PI / 2;
  else { add(st, box(sw, sh, .6), mat('red', 'stamp')); add(st, box(sw, 1, .9), mat('hot', 'stamp'), 0, sh / 2 - .5, 0); }
  if (gl) {
    const m = mat('dark', 'stamp'), [gx, gy, u, v] = gl;           // u, v – wielkość komórki znaku po skrócie kąta
    for (const [x, y, w2] of [[-1.5, 1, 1], [1.5, 1, 1], [0, 0, 4], [0, -1, 2]]) add(st, box(w2 * u, v, .5), m, gx + x * u, gy + y * v, .6);
  }
  st.position.set(sx, sy, d / 2 + .5); g.add(st);
  g.rotation.y = o.yaw || 0;
  const p = new T.Group(); p.add(g); p.rotation.x = o.pitch;
  return p;
}

const V = {
  '1': { grid: [22, 20], at: [0, -7.5], w: 18.4, h: 7.5, d: 7, pitch: .42, open: 1.9, lid: 5, frame: 1, lining: 'inner', corners: 0,
    gear: [-4, 12, 0, 4.8, 8, 1.6, 1.5], bolt: [2.9, 14.2, 0, 2.4, 2.4, 9], spring: [7.2, 8.6, 0, 1.6, 4, 2.19, .95], stamp: [0, 3.4, 10, 4.9, [0, -.6, 1, 1.09]] },
  '2': { grid: [22, 20], at: [-.4, -5.9], w: 16.4, h: 5.8, d: 7, yaw: -.5, pitch: .5, open: 1.9, lid: 7, frame: 1, lining: 'lining', corners: 0,
    gear: [-3.9, 7.4, 0, 4, 8, 1.4, 1.3], bolt: [1.9, 8.2, 0, 2, 2.2, 6], spring: [6, 4.6, 0, 1.5, 3, 2.28, .95], stamp: [-.4, 2.6, 6.2, 6.2] },
  '1s': { grid: [12, 12], at: [0, -4.3], w: 9, h: 4.4, d: 3.6, pitch: .42, open: 1.9, lid: 2.6, frame: .9, lining: 'inner', corners: 0,
    gear: [-1.5, 7.2, 0, 2.8, 6, .8, 1], bolt: [2.9, 7.6, 0, 1.2, 1.4, 5], stamp: [0, 1.6, 5, 2.4] },
  '2s': { grid: [12, 12], at: [-.3, -3.2], w: 7.8, h: 3.8, d: 3.8, yaw: -.5, pitch: .5, open: 1.9, lid: 4, frame: .8, lining: 'lining', corners: 0,
    gear: [-1.7, 4.6, 0, 2.4, 6, .7, .9], bolt: [1.8, 5, 0, 1.1, 1.3, 4], stamp: [-.3, 1.8, 3, 3] },
};
const S = 32;
const r = new T.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
r.outputColorSpace = T.LinearSRGBColorSpace; r.setClearColor(0, 0);
window.render = (k) => {
  const o = V[k], [gw, gh] = o.grid, sc = new T.Scene(), root = build(o);
  root.position.set(o.at[0], o.at[1], 0); sc.add(root);
  const cam = new T.OrthographicCamera(-gw / 2, gw / 2, gh / 2, -gh / 2, -100, 100);
  r.setSize(gw * S, gh * S);
  return [0, 1].map((p) => { mats.forEach((m) => { m.uniforms.pass.value = p; }); r.render(sc, cam); return r.domElement.toDataURL(); });
};
window.keys = Object.keys(V); window.ready = true;
