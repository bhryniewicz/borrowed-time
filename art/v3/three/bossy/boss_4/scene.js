// Aparat bossa 4: rzut równoległy 3/4 (postać idzie w prawo), lekko z góry, jak figury na sali. Kadr KW×KH px taśmy.
import * as THREE from 'three';
import { body, N } from './body.glsl.js';
import { PLAN, pose, rig, A, STANCE } from './rig.js';

const K = Number(new URLSearchParams(location.search).get('k') || 2);
export const KW = 480, KH = 500, PX = 160, FOOT = 462; // px taśmy; PX na jednostkę; FOOT = wiersz stóp
const YAW = 0.56, PITCH = 0.14;
const W = Math.round(KW * K), H = Math.round(KH * K);
const r = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true, premultipliedAlpha: false });
r.setPixelRatio(1); r.setSize(W, H); r.setClearColor(0, 0);
r.outputColorSpace = THREE.LinearSRGBColorSpace;
document.body.appendChild(r.domElement);
// kamera obiega postać: jej przód (+z) wypada w prawo i do widza
const F = new THREE.Vector3(Math.sin(YAW) * Math.cos(PITCH), -Math.sin(PITCH), -Math.cos(YAW) * Math.cos(PITCH));
const R = new THREE.Vector3().crossVectors(F, new THREE.Vector3(0, 1, 0)).normalize(), U = new THREE.Vector3().crossVectors(R, F);
const uni = { camF: { value: F }, camR: { value: R }, camU: { value: U }, view: { value: new THREE.Vector2(KW / PX, KH / PX) },
  mid: { value: new THREE.Vector2(0, (FOOT - KH / 2) / PX) } };
const mat = new THREE.ShaderMaterial({ uniforms: uni, fragmentShader: body, blending: THREE.NoBlending,
  vertexShader: 'varying vec2 vUv; void main(){ vUv = uv; gl_Position = vec4(position.xy, 0., 1.); }' });
const sc = new THREE.Scene(); sc.add(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), mat));
const cam = new THREE.Camera();
window.api = { plan: PLAN, size: [W, H], loop_px: 2 * A / STANCE * Math.abs(new THREE.Vector3(0, 0, 1).dot(R)) * PX,
  shot(anim, f) {
    const u = rig(pose(anim, f)); for (const k in u) { (uni[k] ||= { value: null }).value = u[k]; }
    mat.uniformsNeedUpdate = true;
    r.setScissorTest(true); // pasami: programowy OpenGL nie lubi długich klatek
    for (let y = 0; y < H; y += 125) { r.setScissor(0, y, W, 125); r.render(sc, cam); r.getContext().finish(); }
    r.setScissorTest(false);
    return r.domElement.toDataURL('image/png'); } };
console.log('loop_px', api.loop_px.toFixed(2));
