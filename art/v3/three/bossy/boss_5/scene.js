import * as THREE from 'three';
import { FRAG } from './scene.glsl.js';
import { pose, COUNT, LOOP_UNITS } from './pose.js';
// kadr taśm (jednostki): szerokość, wysokość, środek x, dół y; SCALE = px taśmy na jednostkę
export const VIEW = { idle: [11.4, 10.2, 0.4, -0.75], walk: [12, 10.2, 0.6, -0.75], attack: [13, 11.6, 0, -0.75], hit: [11.4, 10.2, 0.4, -0.75], die: [12, 10.4, 0, -0.7] };
const SS = +(new URLSearchParams(location.search).get('px') || 72);  // px renderu na jednostkę
try {
  const r = new THREE.WebGLRenderer({ alpha: true, premultipliedAlpha: false, preserveDrawingBuffer: true, antialias: false });
  r.outputColorSpace = THREE.LinearSRGBColorSpace; document.body.append(r.domElement);
  const tex = await new THREE.TextureLoader().loadAsync('/farba.png');
  tex.colorSpace = THREE.NoColorSpace; tex.generateMipmaps = false; tex.minFilter = THREE.LinearFilter;
  const V3 = (a) => a.map((x) => new THREE.Vector3(...x)), z3 = (n) => V3(Array(n).fill([0, 0, 0]));
  const U = { uView: [1, 1], uCam: [0, 0], uPaint: tex, uRoot: null, uBend: 0, uYaw: 0, uSquash: 1, uSpread: 0, uHem: null, uHood: null,
    uL: z3(4), uR: z3(4), uFoot: z3(2), uKnee: z3(2), uCurl: [0, 0], uSleeve: null, uGlass: null, uTime: 0 };
  const uniforms = Object.fromEntries(Object.entries(U).map(([k, x]) => [k, { value: x }]));
  const mat = new THREE.ShaderMaterial({ uniforms, transparent: false, fragmentShader: FRAG,
    vertexShader: 'varying vec2 vUv; void main(){ vUv=uv; gl_Position=vec4(position.xy,0.,1.); }' });
  const sc = new THREE.Scene(), cam = new THREE.Camera(); sc.add(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), mat));
  sc.children[0].frustumCulled = false;
  window.api = { COUNT, VIEW, LOOP_UNITS, render(s, i) {
    const p = pose(s, i), [w, h, cx, cy] = VIEW[s], u = mat.uniforms, set = (k, x) => { u[k].value = x; };
    r.setSize(Math.round(w * SS), Math.round(h * SS), false);
    set('uView', new THREE.Vector2(w, h)); set('uCam', new THREE.Vector2(cx, cy));
    set('uRoot', new THREE.Vector3(...p.root)); set('uBend', p.bend); set('uYaw', p.yaw); set('uSquash', p.squash); set('uSpread', p.spread);
    set('uHem', new THREE.Vector2(...p.hem)); set('uHood', new THREE.Vector3(...p.hood)); set('uL', V3(p.L)); set('uR', V3(p.R));
    set('uFoot', V3(p.foot)); set('uKnee', V3(p.knee)); set('uCurl', p.curl); set('uSleeve', new THREE.Vector3(...p.sleeve));
    set('uGlass', new THREE.Vector4(...p.glass)); set('uTime', p.t);
    r.setClearColor(0, 0); r.clear(); r.render(sc, cam);
    return { lit: r.domElement.toDataURL('image/png'), meta: { ...p, view: VIEW[s] } };
  } };
  window.ready = true;
} catch (e) { window.failed = String(e.stack || e); }
