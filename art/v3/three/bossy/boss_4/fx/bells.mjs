// Gdzie na każdej klatce taśm wiszą trzy dzwony postaci: node bells.mjs → JSON {stan: [[x1,y1,k1, x2,y2,k2, x3,y3,k3]…]}
// px ekranu od stóp (jak BossFigure), k = przechył w radianach. Wynik wkleja się w pole `bells` taśm w data/assets.json.
import * as THREE from 'three';
import { PLAN, pose, rig } from '../../../boss_figures/bell_bailiff/rig.js';

const YAW = 0.56, PITCH = 0.14, PX = 160, PACK = 0.8, SCREEN = 0.9444; // PX × PACK = 128 px taśmy na jednostkę, SCREEN = px taśmy -> ekran
const F = new THREE.Vector3(Math.sin(YAW) * Math.cos(PITCH), -Math.sin(PITCH), -Math.cos(YAW) * Math.cos(PITCH));
const R = new THREE.Vector3().crossVectors(F, new THREE.Vector3(0, 1, 0)).normalize(), U = new THREE.Vector3().crossVectors(R, F);
const k = PX * PACK * SCREEN, at = (v) => [v.dot(R) * k, -v.dot(U) * k], out = {};
for (const a in PLAN) out[a] = [...Array(PLAN[a]).keys()].map((f) => { const u = rig(pose(a, f));
  return u.bellP.flatMap((p, i) => { const [x, y] = at(p), [x2, y2] = at(p.clone().add(new THREE.Vector3(0, -0.25, 0).applyMatrix3(u.bellR[i])));
    return [Math.round(x), Math.round(y), +Math.atan2(x2 - x, y2 - y).toFixed(2)]; }); });
console.log(JSON.stringify(out));
