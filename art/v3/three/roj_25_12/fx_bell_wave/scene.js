// Fala Dzwonnicy i dwa znaczniki. Render zapisuje DANE (nie kolor): fala R = światło, G = energia, B = część;
// znaczniki: osobny przebieg numerów części i normalnych. Kolor z tokenów nadaje pack.py.
import * as THREE from 'three';

const gl = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
gl.outputColorSpace = THREE.LinearSRGBColorSpace;
const shot = (sc, cam, w, h) => {
  gl.setSize(w, h, false); gl.setClearColor(0, 0); gl.render(sc, cam);
  return gl.domElement.toDataURL('image/png');
};

// ---------- fala ----------
const FRAMES = 8;
const VERT = `varying vec3 vN; varying vec3 vP; varying float vA; varying float vS;
  void main(){ vS = uv.y; vN = normalize(normal); vP = position; vA = atan(position.z, position.x);
  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }`;
const FRAG = `varying vec3 vN; varying vec3 vP; varying float vA; varying float vS;
  uniform float energy, part, seed, r0, r1;
  float h(float n){ return fract(sin(n * 91.7 + seed * 37.1) * 4375.5); }
  float noise(float a, float k){ float x = (a / 6.28318 + .5) * k; float i = floor(x), f = smoothstep(0., 1., fract(x));
    return mix(h(mod(i, k)), h(mod(i + 1., k)), f); }
  void main(){
    float n = noise(vA, 17.) * .65 + noise(vA, 41.) * .35;
    float e = energy;
    if (part < 1.5) { if (n > .34 + energy * .85) discard; e *= mix(1.15, .7, n) * mix(.22, 1., smoothstep(.05, .5, vS)); }   // grzbiet rwie się przy gaśnięciu
    else if (part < 2.5) { float t = (length(vP.xz) - r0) / (r1 - r0); e *= t * t * mix(1.2, .55, n); }  // smuga za czołem
    vec3 N = normalize(vN); if (!gl_FrontFacing) N = -N;
    float l = clamp(dot(N, normalize(vec3(-.6, .75, .15))), 0., 1.);
    gl_FragColor = vec4(l, clamp(e, 0., 1.), part / 8., 1.);
  }`;
const mat = (u) => new THREE.ShaderMaterial({ vertexShader: VERT, fragmentShader: FRAG, side: THREE.DoubleSide,
  uniforms: Object.fromEntries(Object.entries({ energy: 1, part: 1, seed: 1, r0: 0, r1: 1, ...u }).map(([k, v]) => [k, { value: v }])) });

function ridge(r, w, h) {                       // przekrój fali: łagodny tył, strome czoło
  const p = [[-1, 0], [-.6, .22], [-.25, .7], [0, 1], [.2, .8], [.3, .4], [.32, 0]];
  return new THREE.LatheGeometry(p.map(([x, y]) => new THREE.Vector2(Math.max(r + x * w, .01), y * h)), 160);
}
const ease = (x) => 1 - (1 - x) ** 1.7;
const rnd = (i) => { const s = Math.sin(i * 127.1 + 3.7) * 43758.5; return s - Math.floor(s); };

function wave(f) {
  const sc = new THREE.Scene();
  const out = 1 - f / FRAMES;                   // całość gaśnie do ostatniej klatki
  [[0, 1], [1.5, .72], [3, .5]].forEach(([lag, amp], k) => {
    const age = f - lag;
    if (age < 0) return;
    const r = .2 + .78 * ease(Math.min(1, (age + .25) / 7.25));
    const e = amp * Math.min(1, out * 1.5 + .05);
    sc.add(new THREE.Mesh(ridge(r, .062 * (1 - k * .2), .05 * (1 - k * .25) * (.45 + .55 * out)), mat({ energy: e, seed: k + 1 })));
    if (k === 0) {
      const g = new THREE.RingGeometry(Math.max(.05, r - .3), r - .05, 128, 1).rotateX(-Math.PI / 2);
      const m = new THREE.Mesh(g, mat({ energy: e * .8, part: 2, seed: 9, r0: Math.max(.05, r - .3), r1: r - .05 }));
      m.position.y = .001; sc.add(m);
      for (let i = 0; i < 16; i++) {            // okruchy posadzki podrzucone czołem fali
        const a = (i + rnd(i) * .8) / 16 * Math.PI * 2, s = .008 + rnd(i + 40) * .008;
        const rr = r + .02 - rnd(i + 80) * .07, y = .05 + .13 * Math.sin(Math.min(1, (f + .6) / 7) * Math.PI) * rnd(i + 20);
        if (rnd(i + 60) > out * 1.25) continue;
        const c = new THREE.Mesh(new THREE.TetrahedronGeometry(s * 1.6).rotateX(f + i).translate(Math.cos(a) * rr * .97, y, Math.sin(a) * rr * .97),
          mat({ energy: e, part: 3 }));
        sc.add(c);
      }
    }
  });
  const cam = new THREE.PerspectiveCamera(20, 2, .1, 50);
  const d = 3.4, p = 27 * Math.PI / 180;
  cam.position.set(0, d * Math.sin(p), d * Math.cos(p)); cam.lookAt(0, .0, .07);
  return shot(sc, cam, 1024, 512);
}

// ---------- znaczniki ----------
const ext = (pts, d, bevel = 0) => new THREE.ExtrudeGeometry(new THREE.Shape(pts.map((p) => new THREE.Vector2(...p))),
  { depth: d, bevelEnabled: bevel > 0, bevelSize: bevel, bevelThickness: bevel, bevelOffset: -bevel, bevelSegments: 1, steps: 1 });
// układ: 1 jednostka = 1 piksel znacznika, środek w (0,0)
function shield() {
  const parts = [];
  const crack = [[1, 9], [-1.5, 5], [1.8, 1.6], [-1.6, -2], [1, -5.5], [0, -10]];
  const L = [[-8, 7.4], [-4, 7.4], [0, 9], ...crack, [-4.4, -6.6], [-7.2, -2.6], [-8, 2]];
  const R = [[8, 7.4], [8, 2], [7.2, -2.6], [4.4, -6.6], ...[...crack].reverse(), [4, 7.4]];
  const half = (pts, id, dx, dy, rot) => {
    const g = ext(pts, 2, 1.6).rotateZ(rot).translate(dx, dy, 0); parts.push([g, id]);
  };
  half(L, 1, -.9, .5, .03); half(R, 2, 1.2, -.5, -.03);
  return parts;
}
function clock() {
  const parts = [], bar = (len, w, a, z, id) => parts.push([new THREE.BoxGeometry(w, len, 1).translate(0, len / 2 - .4, z).rotateZ(a), id]);
  parts.push([new THREE.TorusGeometry(7.6, 1.6, 8, 40).translate(0, -1, 0), 1]);
  parts.push([new THREE.CircleGeometry(7, 40).translate(0, -1, 0), 2]);
  parts.push([new THREE.BoxGeometry(3, 2.4, 2).translate(0, 9, 0), 3]);
  const at = (i) => parts[i][0].translate(0, -1, 0);
  bar(5.6, 1.6, 0, 3, 4); at(3); bar(4.6, 1.6, -Math.PI / 2, 3, 5); at(4);
  return parts;
}
const NORMAL = new THREE.MeshNormalMaterial({ side: THREE.DoubleSide });
function mark(parts) {
  const cam = new THREE.OrthographicCamera(-12, 12, 12, -12, .1, 100); cam.position.z = 50;
  const id = new THREE.Scene(), nr = new THREE.Scene();
  for (const [g, i] of parts) {
    id.add(new THREE.Mesh(g, new THREE.MeshBasicMaterial({ color: new THREE.Color().setRGB(i * 20 / 255, 0, 0, THREE.LinearSRGBColorSpace), side: THREE.DoubleSide })));
    nr.add(new THREE.Mesh(g, NORMAL));
  }
  return { id: shot(id, cam, 384, 384), nrm: shot(nr, cam, 384, 384) };
}
window.api = { frames: FRAMES, wave, marks: () => ({ shield: mark(shield()), clock: mark(clock()) }) };
window.ready = true;
