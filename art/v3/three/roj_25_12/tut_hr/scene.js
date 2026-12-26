import * as THREE from 'three';
import { buildOffice } from '/office.js';

// [pitch, yaw, roll] [powieka g., d., brew wewn., zewn.] [uśmiech, rozwarcie, półszer., asym.] [gaze x, y, tęczówka, brew] [okulary dy, dz, obrót, policzki] [pióro, ramiona, kosmyki]
const N = { h: [0.02, 0.20, 0.03], l: [0.036, 0.034, 0.004, 0.004], m: [0.5, 0.0, 0.120, 0], g: [0.014, 0.0, 0.041, 0], o: [0, 0, 0, 0], q: [0, 0, 0] };
export const POSES = {
  neutral: N,
  smile: { ...N, h: [0.0, 0.19, 0.075], l: [0.031, 0.022, 0.018, 0.016], m: [1.6, 0.004, 0.142, 0], o: [0, 0, 0, 1] },
  impatient: { ...N, h: [0.115, 0.17, -0.03], l: [0.047, 0.030, 0.010, 0.010], m: [-0.55, 0, 0.100, 0.9], g: [0.014, 0.018, 0.040, 0.04], o: [-0.115, 0.04, 0, 0] },
  scared: { ...N, h: [-0.05, 0.16, -0.05], l: [0.066, 0.056, 0.075, 0.03], m: [-0.2, 0.060, 0.074, 0], g: [0.012, 0.002, 0.032, 0], o: [-0.10, 0.04, 0.17, 0], q: [1, 0.10, 1] },
  talk1: { ...N, h: [0.028, 0.20, 0.03], m: [0.35, 0.026, 0.115, 0] },
  talk2: { ...N, h: [0.045, 0.205, 0.038], l: [0.038, 0.034, 0.014, 0.012], m: [0.25, 0.058, 0.108, 0] },
  talk3: { ...N, h: [0.030, 0.20, 0.034], l: [0.036, 0.034, 0.008, 0.006], m: [0.0, 0.042, 0.082, 0] },
};

const W = 1280, H = 960;
const r = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
r.setSize(W, H); document.body.appendChild(r.domElement);
const cam2 = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
const frag = await (await fetch('/hr_frag.txt')).text();
const u = { uHead: { value: new THREE.Vector3() } };
for (const k of ['uLid', 'uMouth', 'uGaze', 'uGlass', 'uQuill']) u[k] = { value: new THREE.Vector4() };
const quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), new THREE.ShaderMaterial({ uniforms: u, fragmentShader: frag,
  vertexShader: 'varying vec2 vUv; void main(){ vUv=uv; gl_Position=vec4(position.xy,0.,1.); }', toneMapped: false, blending: THREE.NoBlending }));
const sc = new THREE.Scene(); sc.add(quad);

window.renderPose = async (name, scale) => {
  if (name === 'bg') {
    r.setSize(W, H); r.toneMapping = THREE.ACESFilmicToneMapping; r.toneMappingExposure = 1.15;
    const c = new THREE.PerspectiveCamera(36, 4 / 3, 0.1, 40); c.position.set(0, 0, 5.2);
    r.render(buildOffice(), c); return r.domElement.toDataURL();
  }
  const w = Math.round(W * scale), h = Math.round(H * scale), p = POSES[name];
  r.setSize(w, h); r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace;
  u.uHead.value.set(...p.h); u.uLid.value.set(...p.l); u.uMouth.value.set(...p.m); u.uGaze.value.set(...p.g); u.uGlass.value.set(...p.o); u.uQuill.value.set(...p.q, 0);
  r.setScissorTest(false); r.autoClear = false; r.setClearColor(0, 0); r.clear(); r.setScissorTest(true);
  const n = 12; const gl = r.getContext(); const px = new Uint8Array(4);
  for (let i = 0; i < n; i++) { r.setScissor(0, Math.floor(i * h / n), w, Math.ceil(h / n) + 1); r.render(sc, cam2); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); await new Promise((o) => setTimeout(o, 0)); }
  r.setScissorTest(false); return r.domElement.toDataURL();
};
window.ready = true;
