// Zapadka bębna destylacji (`pawl`): mosiężny pazur, który przeskakuje po kołkach (w grze obracany wokół sworznia);
// 235 px na jednostkę. Reszta panelu – panel.js.
import * as THREE from 'three';
import { accumulate, toPng } from '/transitions/common.js';
import { at, metal, rivet, shadows, studio } from './kit.js';

function pawl() {
  const s = new THREE.Shape(), g = new THREE.Group();
  s.moveTo(-0.17, 0); s.quadraticCurveTo(-0.1, 0.034, -0.03, 0.042); s.absarc(0, 0, 0.05, Math.PI * 0.6, -Math.PI * 0.6, true);
  s.quadraticCurveTo(-0.1, -0.034, -0.17, 0);
  g.add(metal(new THREE.ExtrudeGeometry(s, { depth: 0.04, bevelThickness: 0.014, bevelSize: 0.011, bevelSegments: 5, curveSegments: 20 }), 'brass', 0.001));
  g.add(at(metal(new THREE.TorusGeometry(0.032, 0.009, 12, 30), 'iron', 0), 0, 0, 0.055), at(rivet(0.024, 'iron'), 0, 0, 0.052));
  g.position.z = 1.18;
  return g;
}

export async function make(kind) {
  const { r, scene, shot } = studio(72, 40, 235, { span: 0.4, map: 2048, cx: 52, cy: 20 });
  scene.add(shadows(pawl()));
  return {
    frames: 1,
    render(i, n) {
      const acc = accumulate(r, n || 96, shot);  // kolor premultiplied + osobna maska krycia
      return { [kind]: toPng(acc, (R, G, B) => [R, G, B]), [`${kind}_a`]: toPng(acc, (R, G, B, A) => [A, A, A]) };
    },
  };
}
