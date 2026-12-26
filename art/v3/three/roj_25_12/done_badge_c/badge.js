// Odznaka ukończenia „duszek w słoju". 1 jednostka sceny = 1 px odznaki w rozmiarze docelowym 48×52.
// Każda warstwa renderuje się osobno z przezroczystością; składa je pack.py.
import * as THREE from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';

const W = 48, H = 52, S = 24;             // render 1152×1248
const PX = 16;                            // gęstość płócien (px na jednostkę)
const C = { void: '#1b1a1d', deep: '#0d0c0f', iron: '#353441', ash: '#4b4a5a', bone: '#f3d8d8', shade: '#d8b5b5',
  alarm: '#ef1a1a', blood: '#ac1717', scab: '#6e1719', scabd: '#3a1416', grace: '#71b071', graced: '#4f7751',
  volt: '#559fe8', voltd: '#275290', steel: '#a9adb8', steeld: '#74778a' };

const ren = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
ren.setSize(W * S, H * S, false);
ren.setClearColor(0, 0);
ren.toneMapping = THREE.NoToneMapping;
document.body.appendChild(ren.domElement);
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 400);
cam.position.z = 200;
const env = new THREE.PMREMGenerator(ren).fromScene(new RoomEnvironment(), 0.02).texture;

function stage(o = {}) {                  // światło trzypunktowe: klucz z lewej-góry, wypełnienie, kontra
  const s = new THREE.Scene();
  s.environment = env; s.environmentIntensity = o.env ?? 0.5;
  const L = (c, i, x, y, z) => { const l = new THREE.DirectionalLight(c, i); l.position.set(x, y, z); s.add(l); };
  L('#fff1ec', o.key ?? 2.6, -5, 7, 7);
  L(o.fillc ?? '#8f93b0', o.fill ?? 0.7, 7, 0, 6);
  L(o.rimc ?? '#a9adb8', o.rim ?? 1.6, 6, -5, -1.5);
  return s;
}

// --- kształty „nadmuchane": rysunek 2D -> mapa odległości -> wypukła bryła ---------------------------------------
function canvas(draw) {
  const c = document.createElement('canvas'); c.width = W * PX; c.height = H * PX;
  const g = c.getContext('2d', { willReadFrequently: true });
  g.setTransform(PX, 0, 0, -PX, W / 2 * PX, H / 2 * PX);
  g.lineCap = g.lineJoin = 'round'; draw(g); return c;
}
function edt(mask, w, h) {                // dokładna transformata odległości (Felzenszwalb)
  const INF = 1e9, f = new Float64Array(w * h);
  for (let i = 0; i < f.length; i++) f[i] = mask[i] ? INF : 0;
  const n = Math.max(w, h), d = new Float64Array(n), v = new Int32Array(n), z = new Float64Array(n + 1), a = new Float64Array(n);
  const pass = (len, get, set) => {
    for (let i = 0; i < len; i++) a[i] = get(i);
    let k = 0; v[0] = 0; z[0] = -INF; z[1] = INF;
    for (let q = 1; q < len; q++) {
      let s;
      do { const p = v[k]; s = (a[q] + q * q - a[p] - p * p) / (2 * q - 2 * p); } while (s <= z[k] && --k > -1);
      k++; v[k] = q; z[k] = s; z[k + 1] = INF;
    }
    k = 0;
    for (let q = 0; q < len; q++) { while (z[k + 1] < q) k++; d[q] = (q - v[k]) ** 2 + a[v[k]]; }
    for (let i = 0; i < len; i++) set(i, d[i]);
  };
  for (let x = 0; x < w; x++) pass(h, (i) => f[i * w + x], (i, q) => { f[i * w + x] = q; });
  for (let y = 0; y < h; y++) pass(w, (i) => f[y * w + i], (i, q) => { f[y * w + i] = q; });
  return f.map(Math.sqrt);
}
function blur(a, w, h, r, n = 3) {
  const b = new Float64Array(a.length);
  for (let k = 0; k < n; k++) for (const [st, len, o, cnt] of [[1, w, w, h], [w, h, 1, w]]) {
    for (let j = 0; j < cnt; j++) {
      let sum = 0; const at = (i) => a[j * o + Math.max(0, Math.min(len - 1, i)) * st];
      for (let i = -r; i <= r; i++) sum += at(i);
      for (let i = 0; i < len; i++) { b[j * o + i * st] = sum / (2 * r + 1); sum += at(i + r + 1) - at(i - r); }
    }
    a.set(b);
  }
  return a;
}
function inflate(draw, { R = 3, soft = 0.4, k = 1, paint = null, mat = {}, z = 0, bump = null, holes = null } = {}) {
  const cm = canvas((g) => { g.fillStyle = g.strokeStyle = '#fff'; draw(g); });
  const hc = holes && canvas((g) => { g.fillStyle = g.strokeStyle = '#fff'; holes(g); }).getContext('2d').getImageData(0, 0, cm.width, cm.height).data;
  const w = cm.width, h = cm.height, px = cm.getContext('2d').getImageData(0, 0, w, h).data;
  const m = new Uint8Array(w * h); for (let i = 0; i < m.length; i++) m[i] = px[i * 4 + 3] > 127 ? 1 : 0;
  const D = edt(m, w, h), hh = new Float64Array(w * h);
  for (let i = 0; i < hh.length; i++) { const t = 1 - Math.min(D[i] / PX, R) / R; hh[i] = R * Math.sqrt(1 - t * t) * k; }
  if (soft) blur(hh, w, h, Math.max(1, Math.round(soft * PX)));
  if (bump) {                             // rowki i zgrubienia rysowane szarością (128 = zero)
    const cb = canvas((g) => { g.fillStyle = '#808080'; g.fillRect(-W, -H, 2 * W, 2 * H); bump(g); });
    const q = cb.getContext('2d').getImageData(0, 0, w, h).data, e = new Float64Array(w * h);
    for (let i = 0; i < e.length; i++) e[i] = (q[i * 4] - 128) / 64; blur(e, w, h, 3);
    for (let i = 0; i < e.length; i++) hh[i] += e[i];
  }
  if (hc) {                               // otwory (oczy, usta) z miękką fazą, bez grani na środku bryły
    const inv = new Uint8Array(w * h); for (let i = 0; i < inv.length; i++) { inv[i] = hc[i * 4 + 3] > 127 ? 0 : 1; if (!inv[i]) m[i] = 0; }
    const E = edt(inv, w, h); for (let i = 0; i < E.length; i++) E[i] = -.55 * Math.max(0, 1 - E[i] / PX / .8) ** 2;
    for (let i = 0; i < hh.length; i++) hh[i] += E[i];
  }
  // normalne liczone z mapy wysokości i podane teksturą – gładkie, bez śladów siatki
  const nd = new Uint8Array(w * h * 4), cd = new Uint8Array(w * h * 4);
  const pc = paint && canvas((g) => paint(g)).getContext('2d').getImageData(0, 0, w, h).data;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = y * w + x, X = Math.max(1, Math.min(w - 2, x)), Y = Math.max(1, Math.min(h - 2, y));
    const dx = (hh[Y * w + X + 1] - hh[Y * w + X - 1]) * PX / 2, dy = (hh[(Y - 1) * w + X] - hh[(Y + 1) * w + X]) * PX / 2;
    const l = Math.hypot(dx, dy, 1), o = ((h - 1 - y) * w + x) * 4;
    nd[o] = (-dx / l * .5 + .5) * 255; nd[o + 1] = (-dy / l * .5 + .5) * 255; nd[o + 2] = (1 / l * .5 + .5) * 255; nd[o + 3] = 255;
    for (let c = 0; c < 3; c++) cd[o + c] = pc ? pc[i * 4 + c] : 255;
    cd[o + 3] = m[i] ? 255 : 0;
  }
  const tex = (d, srgb) => { const t = new THREE.DataTexture(d, w, h); t.magFilter = t.minFilter = THREE.LinearFilter;
    if (srgb) t.colorSpace = THREE.SRGBColorSpace; t.needsUpdate = true; return t; };
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(W, H), new THREE.MeshPhysicalMaterial({
    map: tex(cd, true), normalMap: tex(nd), alphaTest: 0.5, roughness: 0.5, ...mat }));
  mesh.position.z = z; return mesh;
}

// --- wspólny rysunek motywu ---------------------------------------------------------------------------------------
function jar(g, e = 0) {                  // obrys słoja, e = wcięcie do środka
  const r = 19.5 - e, b = -23.5 + e, n = 12 - e, t = 11.5;
  g.beginPath(); g.moveTo(-n, t); g.lineTo(-n, 9.5);
  g.bezierCurveTo(-n, 6.5, -r, 6.5, -r, 0.5); g.lineTo(-r, b + 6 - e * .4);
  g.quadraticCurveTo(-r, b, -r + 6 - e * .4, b); g.lineTo(r - 6 + e * .4, b); g.quadraticCurveTo(r, b, r, b + 6 - e * .4);
  g.lineTo(r, 0.5); g.bezierCurveTo(r, 6.5, n, 6.5, n, 9.5); g.lineTo(n, t); g.closePath();
}
const K = .88;                            // duszek trochę mniejszy: różki mieszczą się pod wstążką
function pose(g, p, f) {
  g.save(); g.translate(p.x || 0, (p.y || 0) - 20); g.rotate(p.a || 0); g.scale(K * (p.sx || 1), K * (p.sy || 1)); g.translate(0, 20); f(); g.restore();
}
function ghostShape(g, p) {
  const R = 10.2, cy = -4.2;
  pose(g, p, () => {
    g.beginPath(); g.moveTo(-R, cy); g.arc(0, cy, R, Math.PI, 0, true);
    g.bezierCurveTo(R, -10, 11.2, -14, 12, -18.6);
    g.quadraticCurveTo(10.6, -20.6, 8.6, -18.4); g.quadraticCurveTo(6.3, -15.8, 4.2, -18.6);
    g.quadraticCurveTo(0, -22.6, -4.2, -18.6); g.quadraticCurveTo(-6.3, -15.8, -8.6, -18.4);
    g.quadraticCurveTo(-10.6, -20.6, -12, -18.6); g.bezierCurveTo(-11.2, -14, -R, -10, -R, cy); g.fill();
    for (const s of [-1, 1]) {
      g.beginPath(); g.moveTo(s * 3.6, 4.6); g.quadraticCurveTo(s * 6, 6.6, s * 7.4, 10); // różek
      g.quadraticCurveTo(s * 10.6, 5.6, s * 8.6, 1); g.closePath(); g.fill();
      const up = p.arms ?? 0;             // łapki: 0 = opuszczone, 1 = w górze
      g.lineWidth = 5; g.beginPath(); g.moveTo(s * 9, -10.5); g.lineTo(s * 12.6, -12 + up * 5.4); g.stroke();
    }
  });
}
const EYES = [-4.3, 4.3];
function grumpy(g) {                      // poziom 1: nadąsany – oczy i usta to otwory
  for (const x of EYES) {                 // te same duże oczy co na poziomie 2, z opadającą powieką
    const s = Math.sign(x);
    g.beginPath(); g.moveTo(x - s * 2.35, -2); g.quadraticCurveTo(x + s * .6, -1.2, x + s * 2.3, -2.9);
    g.bezierCurveTo(x + s * 3, -8.4, x - s * 2.9, -8.8, x - s * 2.35, -2); g.fill();
  }
  g.lineWidth = 1.45; g.beginPath(); g.moveTo(-1.7, -10.9); g.lineTo(1.7, -10.9); g.stroke();
}
function happy(g, p) {                    // poziom 2: oczko, szelmowski uśmiech z kłem
  pose(g, p, () => {
    const gr = g.createLinearGradient(0, 8, 0, -21);
    gr.addColorStop(0, '#fbeeea'); gr.addColorStop(.5, '#e9ecdc'); gr.addColorStop(.8, '#a9d0a2'); gr.addColorStop(1, '#6fae70');
    g.fillStyle = gr; g.fillRect(-30, -40, 60, 70);
    for (const s of [-1, 1]) {            // czerwone różki
      const h = g.createLinearGradient(s * 5.5, 3.6, s * 7.4, 6); h.addColorStop(0, 'rgba(172,23,23,0)'); h.addColorStop(.25, C.blood); h.addColorStop(1, C.alarm);
      g.fillStyle = h; g.beginPath(); g.moveTo(s * 2.6, 6.6); g.lineTo(s * 9.6, 0.8); g.lineTo(s * 14, 12); g.lineTo(s * 4, 12); g.fill();
      const c = g.createRadialGradient(s * 7.9, -7.6, 0, s * 7.9, -7.6, 2.5); c.addColorStop(0, 'rgba(226,70,66,.95)'); c.addColorStop(.6, 'rgba(226,80,76,.75)'); c.addColorStop(1, 'rgba(226,90,86,0)');
      g.fillStyle = c; g.fillRect(-14, -12, 28, 9);
    }
    const ink = '#171619'; g.fillStyle = g.strokeStyle = ink;
    const eye = (x, k) => {
      if (k === 'open') {
        g.fillStyle = ink; g.beginPath(); g.ellipse(x, -3.6, 2.35, 3.3, 0, 0, 7); g.fill();
        g.fillStyle = '#fff'; g.beginPath(); g.ellipse(x - .75, -2.2, .95, 1.15, 0, 0, 7); g.fill();
        g.fillStyle = C.grace; g.beginPath(); g.ellipse(x + .7, -5.2, .7, .6, 0, 0, 7); g.fill();
      } else { g.strokeStyle = ink; g.lineWidth = 1.75; g.beginPath(); g.moveTo(x - 2.6, -5); g.quadraticCurveTo(x, -.7, x + 2.6, -5); g.stroke(); }
    };
    eye(-4.3, p.l || 'open'); eye(4.3, p.r || 'wink');
    g.fillStyle = C.scabd; g.beginPath(); g.moveTo(-4.4, -8.3); g.quadraticCurveTo(0, -9.8, 4.6, -7.9); g.quadraticCurveTo(4.4, -13.9, .2, -14); g.quadraticCurveTo(-4, -13.7, -4.4, -8.3); g.fill();
    g.save(); g.clip(); g.fillStyle = C.alarm; g.beginPath(); g.ellipse(.6, -13.7, 3, 2.1, 0, 0, 7); g.fill(); g.restore();
    g.fillStyle = '#fff6f2'; g.beginPath(); g.moveTo(1.1, -9); g.lineTo(3.7, -8.2); g.lineTo(2.6, -11.6); g.fill();
    g.strokeStyle = ink; g.lineWidth = .7; g.beginPath(); g.moveTo(-4.4, -8.3); g.quadraticCurveTo(0, -9.8, 4.6, -7.9); g.stroke();
  });
}

// --- metal: pokrywa, elektrody, stopka ----------------------------------------------------------------------------
function lathe(pts, mat, seg = 96) { return new THREE.Mesh(new THREE.LatheGeometry(pts.map((p) => new THREE.Vector2(...p)), seg), mat); }
function metal(cold) {
  const M = (c, r, m = 1) => new THREE.MeshPhysicalMaterial({ color: cold ? '#1f1e24' : c, roughness: cold ? .36 : r, metalness: cold ? .55 : m });
  const G = new THREE.Group(), st = M('#b4b8c4', .22), dk = M('#5d6072', .36), bl = M('#c9ccd6', .12);
  const lid = new THREE.Group(); G.add(lid); lid.position.y = 14; lid.rotation.x = .17; lid.scale.set(.97, .92, .97);
  lid.add(lathe([[0, -3], [14, -3], [14.7, -2.4], [14.7, -1.5], [14, -1], [14, 1.6], [14.7, 2.1], [14.7, 2.9], [14, 3.5], [9.6, 3.9], [9, 4.4], [9, 5.4], [8.3, 6], [0, 6.2]], st));
  const n = 34;                           // radełko na obwodzie
  const kn = new THREE.InstancedMesh(new THREE.CylinderGeometry(.68, .68, 2.6, 8), dk, n), mt = new THREE.Matrix4();
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2; kn.setMatrixAt(i, mt.makeTranslation(Math.sin(a) * 14, .3, Math.cos(a) * 14)); }
  lid.add(kn);
  for (let i = 0; i < 7; i++) {           // nity na wieku
    const a = (i / 7) * Math.PI * 2 + .22, s = new THREE.Mesh(new THREE.SphereGeometry(.75, 24, 16), bl);
    s.position.set(Math.sin(a) * 11.8, 3.7, Math.cos(a) * 11.8); lid.add(s);
  }
  for (const s of [-1, 1]) {              // elektrody: izolator z żebrami, trzpień, kulka
    const e = new THREE.Group(); e.position.set(s * 5.4, 18.7, 2); e.rotation.z = -s * .1; G.add(e);
    e.add(lathe([[0, -1], [2.3, -1], [2.3, 0], [1.7, .3], [2.1, .7], [2.1, 1.2], [1.4, 1.6], [.8, 1.8], [.8, 3.4], [0, 3.4]], dk, 48));
    const b = new THREE.Mesh(new THREE.SphereGeometry(1.75, 48, 32), bl); b.position.y = 4.3; e.add(b);
  }
  const foot = lathe([[19.2, -1.6], [20.1, -1.1], [20.1, .6], [19.4, 1.2]], st); foot.position.y = -21.2; foot.rotation.x = .06;
  if (!cold) G.add(foot);
  return G;
}

// --- szkło: fresnel + odblaski z softboxu ---------------------------------------------------------------------------
function glass(side) {
  const pts = [[.01, -23.4], [13, -23.4], [17.4, -22.2], [19.2, -19], [19.5, -16], [19.5, 0], [18.6, 3.4], [15.8, 6.4], [13, 8.2], [12, 9.6], [12, 11.5]];
  const crv = new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(p[0], p[1], 0)), false, 'centripetal').getPoints(160);
  return new THREE.Mesh(new THREE.LatheGeometry(crv.map((p) => new THREE.Vector2(Math.max(0, p.x), p.y)), 160), new THREE.ShaderMaterial({
    transparent: true, side, vertexShader: 'varying vec3 n; varying vec3 q; void main(){ n = normalize(normalMatrix*normal); q = position; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: `varying vec3 n; varying vec3 q;
      float box(vec2 p, vec2 c, vec2 s, float f){ vec2 d = abs(p-c)-s; return (1.-smoothstep(0.,f,d.x))*(1.-smoothstep(0.,f,d.y)); }
      void main(){ vec3 N = normalize(n); if(N.z<0.) N=-N; float fr = pow(1.-N.z, 2.6);
        vec3 r = reflect(vec3(0.,0.,-1.), N);
        float t = clamp((q.y+16.)/18.,0.,1.); float wd = .012+.05*sin(3.1416*pow(t,.75));
        float e1 = smoothstep(0.,.10,t)*(1.-smoothstep(.93,1.,t));
        float hl = .8*(1.-smoothstep(wd,wd+.02,abs(N.x+.74-.05*t)))*e1*(1.-.9*smoothstep(.10,.13,t)*(1.-smoothstep(.17,.20,t)));
        hl += .3*(1.-smoothstep(.015,.04,abs(N.x-.83)))*box(vec2(0.,q.y), vec2(0.,-13.), vec2(1.,3.5), 2.);
        float sp = pow(max(dot(N, normalize(vec3(-.55,.62,.6))),0.), 60.);
        vec3 c = mix(vec3(.31,.47,.32), vec3(.72,.86,.78), fr);
        float a = fr*.8; vec3 w = vec3(.97,.98,1.); float s = clamp(hl*.88+sp*.7,0.,1.);
        gl_FragColor = vec4(mix(c,w,s), max(a, s)); }` }));
}

// --- wstążka --------------------------------------------------------------------------------------------------------
const BX = 9.4, BY = 9.6;
const loop = (g, s) => { g.beginPath(); g.moveTo(BX, BY); g.bezierCurveTo(BX + s * 2, BY + 5.4, BX + s * 9.4, BY + 6.6, BX + s * 9.6, BY + 1.6); g.bezierCurveTo(BX + s * 9.8, BY - 3.2, BX + s * 3.4, BY - 3, BX, BY); };
const tail = (g, s) => { g.beginPath(); g.moveTo(BX - 1, BY); g.quadraticCurveTo(BX + s * 1.6, BY - 5, BX + s * 4.4 - .6, BY - 9.4); g.lineTo(BX + s * 5 + 1.7, BY - 7.8); g.lineTo(BX + s * 5.6 + 3.2, BY - 9.6 + s * .8); g.quadraticCurveTo(BX + s * 4.6 + 1.4, BY - 5, BX + 1.6, BY); g.closePath(); };
function ribbon(s) {
  const mat = { roughness: .46, metalness: .0, clearcoat: .15, clearcoatRoughness: .4, sheen: .6, sheenColor: new THREE.Color('#ff5a4a') };
  const red = (g) => { g.fillStyle = '#c41a1a'; g.fillRect(-30, -30, 60, 60); };
  s.add(inflate((g) => { g.beginPath(); g.moveTo(-12.9, 11.8); g.quadraticCurveTo(0, 9.6, 12.9, 11.8); g.lineTo(12.9, 8.9); g.quadraticCurveTo(0, 6.5, -12.9, 8.9); g.closePath(); g.fill(); },
    { R: 1.4, k: .8, paint: red, mat, z: 1 }));
  for (const [i, k] of [[0, -1], [1, 1]]) s.add(inflate((g) => { tail(g, k); g.fill(); }, { R: 1.6, k: .8, paint: (g) => { g.fillStyle = '#a51616'; g.fillRect(-30, -30, 60, 60); }, mat, z: 3 + i }));
  for (const [i, k] of [[0, -1], [1, 1]]) s.add(inflate((g) => { loop(g, k); g.fill(); }, { R: 3.4, k: .9, mat, z: 6 + i,
    paint: (g) => { red(g); const q = g.createRadialGradient(BX + k * 5.6, BY + 1.3, .3, BX + k * 5.6, BY + 1.3, 3); q.addColorStop(0, C.scabd); q.addColorStop(.55, C.scab); q.addColorStop(1, 'rgba(110,23,25,0)'); g.save(); g.translate(BX + k * 5.6, BY + 1.3); g.scale(1, .62); g.translate(-BX - k * 5.6, -BY - 1.3); g.fillStyle = q; g.fillRect(-30, -30, 60, 60); g.restore(); },
    bump: (g) => { g.strokeStyle = '#484848'; g.lineWidth = .5; for (const a of [.35, -.1]) { g.beginPath(); g.moveTo(BX + k * 1.2, BY); g.lineTo(BX + k * 4, BY + a * 7); g.stroke(); } } }));
  s.add(inflate((g) => { g.beginPath(); g.roundRect(BX - 2.1, BY - 2.2, 4.2, 4.6, 1.5); g.fill(); }, { R: 2, paint: (g) => { g.fillStyle = '#e02020'; g.fillRect(-30, -30, 60, 60); }, mat, z: 9 }));
}

// --- łuk --------------------------------------------------------------------------------------------------------------
function arc(s, seed) {
  let q = seed * 7919 + 17; const rnd = () => (q = (q * 16807) % 2147483647) / 2147483647;
  const line = (a, b, w, amp, n = 6) => {
    const p = []; for (let i = 0; i <= n; i++) { const t = i / n, j = i && i < n ? (rnd() - .5) * amp : 0; p.push(new THREE.Vector3(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + j + Math.sin(t * Math.PI) * 1.1, 0)); }
    const cp = new THREE.CurvePath(); for (let i = 0; i < n; i++) cp.add(new THREE.LineCurve3(p[i], p[i + 1]));
    s.add(new THREE.Mesh(new THREE.TubeGeometry(cp, 90, w, 8), new THREE.MeshBasicMaterial({ color: '#ffffff' })));
    return p;
  };
  line([-4.6, 23], [4.6, 23], .5, 2.4);
}

const GP = { idle: { x: -1, a: .05, arms: 1 }, squash: { x: 0, y: -.6, sx: 1.08, sy: .9, arms: 0, l: 'c', r: 'c' }, jump: { x: -1.4, y: .5, a: -.04, sx: .95, sy: 1.04, arms: 1.2, l: 'open', r: 'open' } };
const LAYERS = {
  l1_jar() { const s = stage({ env: .3, key: 2.6, fill: .5, rim: 3.2 });
    s.add(inflate((g) => { jar(g); g.fill(); g.globalCompositeOperation = 'destination-out'; jar(g, 3); g.fill(); }, { R: 1.5, soft: .2, k: .8, paint: (g) => { g.fillStyle = '#1d1c21'; g.fillRect(-30, -30, 60, 60); }, mat: { roughness: .38, metalness: .55 } })); return s; },
  l1_metal() { const s = stage({ env: .3, key: 2.6, fill: .5, rim: 3.2 }); s.add(metal(true)); return s; },
  l1_ghost() { const s = stage({ env: .3, key: 2.6, fill: .5, rim: 3.2 });
    s.add(inflate((g) => { ghostShape(g, { y: 1.3 }); }, { holes: (g) => pose(g, { y: 1.3 }, () => grumpy(g)), R: 6.5, soft: .95, k: .8, paint: (g) => { g.fillStyle = '#1d1c21'; g.fillRect(-30, -30, 60, 60); }, mat: { roughness: .5, metalness: .35 } })); return s; },
  jarmask() { const s = new THREE.Scene(); const m = inflate((g) => { jar(g); g.fill(); }, { R: 1 }); m.material = new THREE.MeshBasicMaterial({ map: m.material.map, alphaTest: .5 }); s.add(m); return s; },
  metal() { const s = stage({ env: .85, key: 2.8 }); s.add(metal(false)); return s; },
  glass() { const s = new THREE.Scene(); s.add(glass(THREE.FrontSide)); return s; },
  ribbon() { const s = stage({ env: .3, key: 2.7, rimc: '#ff8a7a', rim: 1 }); ribbon(s); return s; },
  arc0() { const s = new THREE.Scene(); arc(s, 3); return s; },
  arc1() { const s = new THREE.Scene(); arc(s, 8); return s; },
};
for (const [k, p] of Object.entries(GP)) LAYERS['ghost_' + k] = () => {
  const s = stage({ env: .3, key: 2.1, fillc: '#71b071', fill: .9, rimc: '#8fe08f', rim: 2.4 });
  s.add(inflate((g) => ghostShape(g, p), { R: 6.5, soft: .5, k: .8, paint: (g) => happy(g, p), mat: { roughness: .6, clearcoat: .15, clearcoatRoughness: .5 } }));
  return s;
};
window.api = { layers: Object.keys(LAYERS), render(k) { const s = LAYERS[k](); ren.clear(); ren.render(s, cam); return ren.domElement.toDataURL('image/png'); } };
window.ready = true;
