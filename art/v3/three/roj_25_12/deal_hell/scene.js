import * as THREE from 'three';
import { buildBooth, boothCam } from '/booth.js';
const txt = async (f) => (await fetch(f)).text();
const [lib, shade, rep, seal, event, paper] = await Promise.all(['lib', 'shade', 'rep', 'seal', 'event', 'paper'].map((f) => txt(`/${f}.glsl.txt`)));
// [pitch, yaw, roll] [powieka g., d., brew wewn., skos] [uśmiech, rozwarcie, półszer., asym.] [gaze x, y, tęczówka, brew zewn.] [rogi, para, kosmyki, ramiona]
const REP = { w: 520, h: 640, v: [1.21, 1.49], c: [0.01, -0.17], src: rep };
const SMILE = { ...REP, pose: 0, u: { uHead: [0.05, 0.20, 0.10], uLid: [0.024, 0.020, 0.010, 0.16], uMouth: [1.35, 0.062, 0.178, 0.35], uGaze: [-0.014, 0.0, 0.042, 0.0], uX: [0, 0, 0, 0] } };
const FURY = { ...REP, pose: 1, u: { uHead: [0.16, 0.13, -0.05], uLid: [0.036, 0.036, -0.048, 0.42], uMouth: [-0.95, 0.105, 0.150, 0.1], uGaze: [-0.008, 0.006, 0.034, 0.045], uX: [1, 1, 1, 0.05] } };
const sl = (n) => ({ w: 320, h: 320, v: [1.60, 1.60], c: [0.24, 0.42], src: seal, pose: n, u: {} });
export const JOBS = { rep_smile: SMILE, rep_fury: FURY, seal0: sl(0), seal1: sl(1), seal2: sl(2),
  event: { w: 144, h: 144, v: [1.30, 1.30], c: [0, 0.06], src: event, pose: 0, u: {} }, paper: { w: 420, h: 560, v: [1, 1], c: [0, 0], raw: paper, pose: 0, u: {} } };
const r = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true }); document.body.appendChild(r.domElement);
const cam2 = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
window.renderPose = async (name, scale) => {
  if (name === 'booth') { r.setSize(1400 * scale, 1080 * scale); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap; r.outputColorSpace = THREE.SRGBColorSpace; r.toneMapping = THREE.ACESFilmicToneMapping; r.toneMappingExposure = 1.1;
    r.render(buildBooth(r), boothCam()); return r.domElement.toDataURL(); }
  const j = JOBS[name], w = Math.round(j.w * scale), h = Math.round(j.h * scale);
  const u = { uView: { value: new THREE.Vector2(...j.v) }, uCen: { value: new THREE.Vector2(...j.c) }, uPose: { value: j.pose } };
  for (const [k, v] of Object.entries(j.u)) u[k] = { value: v.length === 3 ? new THREE.Vector3(...v) : new THREE.Vector4(...v) };
  const mat = new THREE.ShaderMaterial({ uniforms: u, fragmentShader: j.raw ? lib + j.raw : lib + j.src + shade, vertexShader: 'varying vec2 vUv; void main(){ vUv=uv; gl_Position=vec4(position.xy,0.,1.); }', toneMapped: false, blending: THREE.NoBlending });
  const sc = new THREE.Scene(); sc.add(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), mat));
  r.setSize(w, h); r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace; r.setScissorTest(false); r.autoClear = false; r.setClearColor(0, 0); r.clear(); r.setScissorTest(true);
  const n = 12, gl = r.getContext(), px = new Uint8Array(4);
  for (let i = 0; i < n; i++) { r.setScissor(0, Math.floor(i * h / n), w, Math.ceil(h / n) + 1); r.render(sc, cam2); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); await new Promise((o) => setTimeout(o, 0)); }
  r.setScissorTest(false); return r.domElement.toDataURL();
};
window.ready = true;
