// Kabina windy: 1 jednostka = 1 piksel kratki (w grze ×3, Nearest). Oś y w górę. Dwa przebiegi: część+głębokość, światło.
import * as THREE from 'three';

const S = 6, rad = Math.PI / 180, PI2 = Math.PI * 2;
const DEPTH = [-90, 60];                                     // zakres z zapisany w przebiegu „id”
// [krata 0..1, obrót rolek °, wychył latarni °]; drgania i lampy dokłada pack.py
const G = (g, r = 0, s = 0) => [g, r, s];
export const POSE = [
  G(0), G(.1), G(.32), G(.6), G(.86), G(1), G(1, 0, 1),       // 0–6 krata się zamyka, 6 = trzask
  G(1, -4, 3), G(1, 12, -4),                                 // 7–8 szarpnięcie i start
  ...[3, 5, 3, -3, -5, -3].map((s, k) => G(1, 30 + k * 15, s)), // 9–14 jazda, pętla (rolka co 90° taka sama)
  G(1, 126, -6), G(1, 134, 7), G(1, 136, -3),                 // 15–17 hamowanie
  G(1, 136, 2), G(.84, 136, -1), G(.55, 136), G(.26, 136), G(.06, 136), G(0, 136), // 18–23 krata się otwiera
];
const NEEDLE = Array.from({ length: 13 }, (_, k) => 72 - k * 12);   // wskazówka: od lewej do prawej co 12°

const SHEETS = {
  cabin: { w: 256, h: 360, n: POSE.length, tilt: .09 },
  back: { w: 176, h: 192, n: 1, persp: 250 },
  plate: { w: 204, h: 64, n: 1, tilt: .09 },
  dial: { w: 132, h: 80, n: 1, tilt: .09 },
  needle: { w: 132, h: 80, n: 13, tilt: .09 },
};

function kit(sc, parts) {
  const k = {};
  k.id = (mat) => { parts.push(mat); return parts.length - 1; };
  k.add = (geo, mat, x = 0, y = 0, z = 0, to = sc) => {      // mat: nazwa materiału albo numer istniejącej części
    const m = new THREE.Mesh(geo, null);
    m.position.set(x, y, z); m.userData.id = typeof mat === 'number' ? mat : k.id(mat);
    m.castShadow = m.receiveShadow = true; to.add(m); return m;
  };
  k.poly = (pts, s = new THREE.Shape()) => { pts.forEach((p, i) => (i ? s.lineTo(...p) : s.moveTo(...p))); s.closePath(); return s; };
  k.ext = (s, d, bev, mat, z, x = 0, y = 0, to = sc) => k.add(new THREE.ExtrudeGeometry(s, { depth: d - bev, bevelEnabled: bev > 0, bevelThickness: bev, bevelSize: bev, bevelSegments: 1, curveSegments: 40 }), mat, x, y, z, to);
  k.plate = (x0, y0, x1, y1, c, z, d, mat, b = 1.5, to = sc) => k.ext(k.poly([[x0 + c, y0 + b], [x1 - c, y0 + b], [x1 - b, y0 + c], [x1 - b, y1 - c], [x1 - c, y1 - b], [x0 + c, y1 - b], [x0 + b, y1 - c], [x0 + b, y0 + c]]), d, b, mat, z, 0, 0, to);
  k.box = (x0, y0, x1, y1, z, d, mat, to = sc) => k.add(new THREE.BoxGeometry(x1 - x0, y1 - y0, d), mat, (x0 + x1) / 2, (y0 + y1) / 2, z + d / 2, to);
  k.disc = (r, d, mat, x, y, z, to) => { const m = k.add(new THREE.CylinderGeometry(r, r, d, 64), mat, x, y, z + d / 2, to); m.rotation.x = Math.PI / 2; return m; };
  k.vert = (r, h, mat, x, y, z, to) => k.add(new THREE.CylinderGeometry(r, r, h, 32), mat, x, y + h / 2, z, to);
  k.bar = (x0, y0, x1, y1, z, w, d, mat, to) => { const m = k.add(new THREE.BoxGeometry(Math.hypot(x1 - x0, y1 - y0), w, d), mat, (x0 + x1) / 2, (y0 + y1) / 2, z, to); m.rotation.z = Math.atan2(y1 - y0, x1 - x0); return m; };
  k.riv = (x, y, z, r = 1.6, mat = 'rivet') => { const m = k.add(new THREE.SphereGeometry(r, 14, 10), mat, x, y, z); m.scale.z = .7; return m; };
  return k;
}

const BUILD = {
  cabin(sc, k, i) {
    const [g, roll, swing] = POSE[i], CX = 128;
    // --- ściana czołowa z ostrołukiem
    const f = k.poly([[20, 4], [236, 4], [236, 282], [20, 282]]), h = new THREE.Path();
    h.moveTo(46, 82); h.lineTo(46, 218); h.quadraticCurveTo(50, 243, CX, 257); h.quadraticCurveTo(206, 243, 210, 218); h.lineTo(210, 82); h.closePath();
    f.holes.push(h);
    k.ext(f, 10, 1, 'frame', 0);
    // --- słupki, próg, gzyms, dach
    for (const s of [0, 1]) {
      const X = (x) => (s ? 256 - x : x), P = (a, y0, b, y1, c, z, d, m, bv) => k.plate(Math.min(X(a), X(b)), y0, Math.max(X(a), X(b)), y1, c, z, d, m, bv);
      P(17, 80, 43, 262, 2, 8, 6, 'post', 1.5);
      P(22, 88, 38, 212, 1.5, 14, 1.5, 'body', .6);
      P(15, 74, 46, 86, 2, 8, 11, 'cap', 1.5); P(15, 256, 46, 270, 2, 8, 11, 'cap', 1.5);
      for (const y of [92, 208]) { k.riv(X(25.5), y, 15.6); k.riv(X(34.5), y, 15.6); }
      for (const y of [222, 234, 246]) k.riv(X(30), y, 14.4, 2.2);
      // proporzec z godłem na słupku
      k.box(X(30) - 9, 198, X(30) + 9, 201, 17, 2, 'steel');
      k.ext(k.poly([[-7, 0], [7, 0], [7, -62], [0, -70], [-7, -62]]), 1, 0, 'cloth', 17, X(30), 198.5);
      // lampa sygnałowa na gzymsie
      k.vert(8, 3, 'cap2', X(30), 290, 6); 
      const pr = [[0, 0], [5.4, 0], [5.8, 3], [5.4, 8], [3.8, 11], [0, 12.4]].map((q) => new THREE.Vector2(...q));
      k.add(new THREE.LatheGeometry(pr, 40), 'lamp', X(30), 293, 6);
      for (const x of [-6.4, 0, 6.4]) k.vert(.75, x ? 9 : 12, 'cage', X(30) + x, 293, x ? 6 : 12.6);
      k.vert(4.4, 1.8, 'cap2', X(30), 304.6, 6);
      // rolki prowadzące na szynie
      for (const y of [112, 226]) {
        k.plate(Math.min(X(8), X(24)), y - 6, Math.max(X(8), X(24)), y + 6, 2, 4, 5, 'cap', 1);
        const w = new THREE.Group(); w.position.set(X(11), y, 11); w.rotation.z = (s ? -roll : roll) * rad; sc.add(w);
        k.disc(9, 5, 'wheel', 0, 0, 0, w); k.disc(6.6, 1, 'hub', 0, 0, 5, w);
        for (let q = 0; q < 4; q++) k.disc(1.7, .8, 'gap', Math.cos(q * PI2 / 4) * 4.4, Math.sin(q * PI2 / 4) * 4.4, 5.7, w);
        k.disc(2, 2, 'nut', 0, 0, 6, w);
      }
      // zawieszenie: sprężyna, cięgło
      k.vert(1.6, 30, 'steel', X(58), 288, 4);
      for (let q = 0; q < 6; q++) { const t = k.add(new THREE.TorusGeometry(4.6, 1.15, 8, 28), 'spring', X(58), 294 + q * 3.4, 4); t.rotation.x = Math.PI / 2 - .25; }
      k.plate(X(58) - 7, 314, X(58) + 7, 321, 1.5, 0, 9, 'cap2', 1);
      k.vert(3.4, 9, 'cap2', X(58), 321, 4);
    }
    k.plate(12, 281, 244, 291, 2, 0, 20, 'roof', 1.6);
    k.plate(46, 258, 210, 282, 2, 9, 4, 'body', 1);           // pas pod wskaźnikiem
    for (const x of [51, 205]) for (const y of [264, 276]) k.riv(x, y, 13.4);
    k.plate(66, 302, 190, 314, 2, -2, 7, 'beam', 1);           // trawers za tarczą
    for (const x of [80, 176]) k.bar(x, 288, x + (x < CX ? 14 : -14), 304, 0, 4, 4, 'beam');
    // --- fartuch pod drzwiami: gniazdo tabliczki
    k.plate(12, 2, 244, 78, 3, 8, 6, 'frame2', 1.6);
    for (const x of [17.5, 238.5]) for (const y of [9, 40, 71]) k.riv(x, y, 14.4, 1.8);
    k.box(46, 78, 210, 83, -2, 16, 'sill');
    // --- latarnia pod łukiem (w kabinie, za kratą)
    const l = new THREE.Group(); l.position.set(CX, 262, -10); l.rotation.z = swing * rad; sc.add(l);
    k.box(-.8, -20, .8, 0, 0, 1.6, 'steel', l);
    k.vert(12, 2.6, 'cap2', 0, -20, 0, l); k.vert(10, 15, 'glow', 0, -35, 0, l); k.vert(12, 2.6, 'cap2', 0, -37.4, 0, l);
    for (const x of [-10.6, 10.6]) k.vert(.8, 15, 'cage', x, -35, 2, l);
    // --- krata nożycowa: dwa skrzydła, pręty + krzyżaki stałej długości
    const N = 6, w = 20 + 62 * g, p = (w - 5) / N, L = 23.5, hh = Math.sqrt(L * L - p * p) / 2;
    for (const s of [0, 1]) {
      const X = (x) => (s ? 256 - x : x), a = k.id('link'), b = k.id('link2');
      for (let q = 0; q < N; q++) {
        const x = 45 + q * p;
        k.box(X(x) - .85, 84, X(x) + .85, 262, 1, 2, 'gate');
        for (const y of [106, 148, 190, 232]) {
          k.bar(X(x), y - hh, X(x + p), y + hh, 4.6, 1.5, 1.2, a); k.bar(X(x), y + hh, X(x + p), y - hh, 3.4, 1.5, 1.2, b);
        }
      }
      const e = 46 + w;
      k.box(Math.min(X(e), X(e - 4.6)), 83, Math.max(X(e), X(e - 4.6)), 262, 1, 6, 'stile');
      k.plate(X(e - 2.3) - 2.3, 150, X(e - 2.3) + 2.3, 176, 1, 7, 2, 'cap2', .6);
      k.box(X(e - 2.3) - .9, 155, X(e - 2.3) + .9, 171, 9, 2.4, 'knob');
    }
  },

  back(sc, k) {                                              // wnętrze w perspektywie: kadr = otwór drzwi
    const D = 60, W = 176, H = 192;
    k.box(-4, -4, W + 4, H + 4, -D - 4, 2, 'gapw');
    for (let q = 0; q < 8; q++) k.plate(4 + q * 21 + .6, 40, 25 + q * 21 - .6, 150, 1.5, -D - 2, 3, 'wood', 1);
    for (let q = 0; q < 4; q++) k.plate(4 + q * 42 + .8, 4, 46 + q * 42 - .8, 36, 2, -D - 2, 4, 'wood2', 1.6);
    k.box(0, 35, W, 41, -D, 5, 'trim'); k.box(0, 150, W, 158, -D, 6, 'trim'); k.box(0, 0, W, 5, -D, 4, 'trim');
    k.box(0, 158, W, H, -D - 2, 2, 'wood2');
    for (let q = 0; q < 9; q++) k.box(q * 20 + .4, -3, q * 20 + 19, 0, -D, D + 4, 'plank');    // podłoga
    k.box(0, H - 2, W, H + 2, -D, D, 'ceil');
    for (const s of [0, 1]) {
      const X = s ? W + 1 : -1;
      k.box(X - 1, 0, X + 1, H, -D, D, 'gapw');
      for (let q = 0; q < 3; q++) for (const [a, b] of [[4, 34], [42, 150]]) k.box(X - 2, a, X + 2, b, -D + 3 + q * 19, 17, 'side');
      k.box(X - 3, 35, X + 3, 41, -D, D, 'trim');
    }
    const r = k.add(new THREE.CylinderGeometry(1.8, 1.8, 164, 20), 'steel', 88, 62, -D + 9); r.rotation.z = Math.PI / 2;   // poręcz
    for (const x of [14, 88, 162]) k.box(x - 1.5, 60, x + 1.5, 64, -D, 9, 'steel');
    // proporzec firmy
    k.box(66, 143, 110, 146, -D + 3, 3, 'steel');
    k.ext(k.poly([[70, 144], [106, 144], [106, 84], [88, 72], [70, 84]]), 1.5, 0, 'cloth', -D + 4);
    // zlecenia na deseczkach
    for (const [x, y, w, h, a] of [[34, 112, 24, 34, -.04], [28, 84, 14, 18, .1], [48, 88, 12, 16, -.12]]) {
      const c = new THREE.Group(); c.position.set(x, y, -D + 2); c.rotation.z = a; sc.add(c);
      if (w > 20) k.box(-w / 2 - 2, -h / 2 - 2, w / 2 + 2, h / 2 + 4, 0, 1.5, 'trim', c);
      k.box(-w / 2, -h / 2, w / 2, h / 2, 1.5, .8, 'paper', c); k.box(-3, h / 2 - 1, 3, h / 2 + 3, 2.2, 1.6, 'steel', c);
    }
    // pulpit: dźwignia, przyciski, zawór, rura
    k.plate(122, 84, 156, 140, 3, -D + 1, 6, 'panelbox', 1.5);
    k.disc(9, 2, 'hub', 139, 122, -D + 7); k.bar(139, 122, 146, 133, -D + 11, 2.6, 2.4, 'steel'); k.add(new THREE.SphereGeometry(3.4, 20, 14), 'knob', 146.6, 134, -D + 12);
    for (const [x, m] of [[130, 'knob'], [139, 'steel'], [148, 'steel']]) k.disc(2.7, 2, m, x, 98, -D + 7);
    k.vert(2.4, 60, 'pipe', 139, 140, -D + 4); k.vert(2.4, 44, 'pipe', 131, 41, -D + 4);
    // skrzynka z papierami na podłodze
    k.box(12, 0, 46, 19, -D + 8, 18, 'crate'); k.box(12, 7, 46, 9, -D + 26, 1, 'trim');
    for (const [x, a, y] of [[18, .1, 27], [25, -.08, 30], [32, .05, 26], [39, -.12, 29]]) { const m = k.box(x - 3, 10, x + 3, y, -D + 14, 1.2, 'paper'); m.rotation.z = a; }
  },

  plate(sc, k) {
    k.plate(0, 0, 204, 64, 6, 0, 8, 'frame2', 2);
    k.plate(4, 4, 200, 60, 4, 8, 3, 'steelp', 1.2).receiveShadow = false;
    k.plate(7, 7, 197, 33, 2, 11, .6, 'field', .3); k.plate(50, 37, 154, 57, 2, 11, .6, 'field2', .3);
    for (const x of [12, 192]) for (const y of [47]) { k.disc(4, 2, 'cap2', x, y, 11); k.box(x - 2.8, y - .6, x + 2.8, y + .6, 13, .6, 'gap'); }
    for (const s of [0, 1]) for (const q of [0, 1, 2]) k.box(s ? 160 : 22, 41 + q * 5, s ? 182 : 44, 43 + q * 5, 10.6, 1.4, 'gap');
  },

  dial(sc, k) {
    const half = (r, y0) => { const s = new THREE.Shape(); s.moveTo(-r, y0); s.lineTo(-r, -.01); s.absarc(0, 0, r, Math.PI, 0, true); s.lineTo(r, y0); s.closePath(); return s; };
    const X = 66, Y = 16;
    k.ext(half(59, -13), 8, 2, 'frame2', 0, X, Y);
    k.ext(half(53, -9), 3, 1.2, 'steelp', 8, X, Y).receiveShadow = false;
    k.ext(half(49, -4), .6, .2, 'face', 11, X, Y).receiveShadow = false;
    for (let q = 0; q < 13; q++) {                             // podziałka co 12°, trzy grube znaki = trzy piętra biegu
      const a = (162 - q * 12) * rad, big = q % 6 === 0, r0 = big ? 38 : 43;
      k.bar(X + Math.cos(a) * r0, Y + Math.sin(a) * r0, X + Math.cos(a) * 47, Y + Math.sin(a) * 47, 12.4, big ? 3 : 1.3, .5, big ? 'tickb' : 'tick').receiveShadow = false;
    }
    const arc = k.add(new THREE.TorusGeometry(35, .7, 6, 60, Math.PI), 'tick', X, Y, 12); arc.receiveShadow = false;
    k.ext(half(14, -5), 2, .8, 'body', 11.5, X, Y);
    for (const [x, y] of [[-55, -8], [55, -8], [-40, 40], [40, 40]]) k.riv(X + x * .99, Y + y * 1, 8.6, 1.7);
    // zębatka napędu wystająca z obudowy u góry
    const p = []; for (let q = 0; q < 12; q++) for (const [t, r] of [[-.3, 7], [-.2, 9.4], [.2, 9.4], [.3, 7]]) { const a = (q + t) / 12 * PI2; p.push([Math.cos(a) * r, Math.sin(a) * r]); }
    k.ext(k.poly(p), 3, .5, 'hub', -4, X, Y + 57);
  },

  needle(sc, k, i) {
    const g = new THREE.Group(); g.position.set(66, 16, 16); g.rotation.z = NEEDLE[i] * rad; sc.add(g);
    k.ext(k.poly([[-2.4, -10], [2.4, -10], [1.6, 28], [5.4, 28], [0, 43], [-5.4, 28], [-1.6, 28]]), 2, .4, 'knob', 0, 0, 0, g);
    k.disc(6, 3, 'cap2', 0, 0, 2, g); k.disc(2.4, 1.6, 'nut', 0, 0, 5, g);
  },
};

export function make() {
  const canvas = document.createElement('canvas');
  const gl = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: true, preserveDrawingBuffer: true });
  gl.outputColorSpace = THREE.LinearSRGBColorSpace;
  const [z0, z1] = DEPTH;
  const idMat = (id) => new THREE.ShaderMaterial({ uniforms: { id: { value: id / 255 } },
    vertexShader: `varying float d;void main(){vec4 p=modelMatrix*vec4(position,1.);d=(${z1.toFixed(1)}-p.z)/${(z1 - z0).toFixed(1)};gl_Position=projectionMatrix*viewMatrix*p;}`,
    fragmentShader: 'uniform float id;varying float d;void main(){float q=clamp(d,0.,1.)*255.;gl_FragColor=vec4(id,floor(q)/255.,fract(q),1.);}' });
  return {
    render(name, i) {
      const { w, h, tilt, persp } = SHEETS[name], parts = [null], sc = new THREE.Scene(), out = {};
      gl.setSize(w * S, h * S, false);
      BUILD[name](sc, kit(sc, parts), i);
      if (parts.length > 255) throw new Error(`za dużo części: ${parts.length}`);
      let cam;
      if (persp) { cam = new THREE.PerspectiveCamera(2 * Math.atan(h / 2 / persp) / rad, w / h, 1, 600); cam.position.set(w / 2, h / 2, persp); }
      else {
        cam = new THREE.OrthographicCamera(-w / 2, w / 2, h / 2, -h / 2, 1, 600);
        const mid = new THREE.Vector3(w / 2, h / 2, 6);
        cam.position.copy(mid).add(new THREE.Vector3(0, Math.sin(tilt) * 250, Math.cos(tilt) * 250)); cam.lookAt(mid);
      }
      const shot = (n) => { gl.render(sc, cam); out[n] = canvas.toDataURL(); };
      gl.shadowMap.enabled = false;
      sc.traverse((m) => { if (m.isMesh) m.material = idMat(m.userData.id); });
      shot('id');
      gl.shadowMap.enabled = true;
      sc.traverse((m) => { if (m.isMesh) m.material = new THREE.MeshLambertMaterial({ color: 0xffffff }); });
      if (persp) {                                           // światło latarni pod sufitem
        const p = new THREE.PointLight(0xffffff, 16000, 0, 1.9); p.position.set(w / 2, 150, -12); p.castShadow = true;
        p.shadow.mapSize.set(1024, 1024); p.shadow.bias = -.003; p.shadow.normalBias = .5; p.shadow.camera.near = 2; p.shadow.camera.far = 300; sc.add(p);
        sc.add(new THREE.HemisphereLight(0xb0b0b0, 0x555555, 1.5));
      } else {
        const m = Math.max(w, h) * .75, key = new THREE.DirectionalLight(0xffffff, 2.5);
        key.position.set(w / 2 - 110, h / 2 + 150, 160); key.target.position.set(w / 2, h / 2, 0); sc.add(key, key.target);
        key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -.002; key.shadow.normalBias = .4;
        Object.assign(key.shadow.camera, { left: -m, right: m, top: m, bottom: -m, near: 1, far: 600 });
        sc.add(new THREE.HemisphereLight(0xaaaaaa, 0x181818, 1));
      }
      shot('lit');
      out.parts = parts; return out;
    },
    data: () => ({ sheets: SHEETS, s: S }),
  };
}
