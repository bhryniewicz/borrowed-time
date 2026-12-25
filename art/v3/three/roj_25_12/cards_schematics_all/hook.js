// Podstawiany za 'three' w scenach pułapek: przy pierwszym renderze (poza spoczynku) zapamiętuje bryły i kamerę.
import * as THREE from '/three/build/three.module.js';
export * from '/three/build/three.module.js';
export class WebGLRenderer extends THREE.WebGLRenderer {
  constructor(o) {
    super(o);
    const go = this.render;
    this.render = (scene, cam) => {
      if (!window.grab) {
        scene.updateMatrixWorld(true); cam.updateMatrixWorld(true);
        window.grab = { cam: cam.clone(), parts: [] };
        scene.traverseVisible((m) => {
          if (!m.isMesh || m.material?.visible === false) return;
          const g = m.geometry.index ? m.geometry.toNonIndexed() : m.geometry.clone();
          window.grab.parts.push(new Float32Array(g.applyMatrix4(m.matrixWorld).attributes.position.array));
        });
      }
      return go.call(this, scene, cam);
    };
  }
}
