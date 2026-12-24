// Bryły do rysunku w kratce: części oznaczone numerami, rzut równoległy, 1 jednostka = 1 px grafiki (y w dół).
// `shoot` daje dwa przebiegi: `id` (R = część, G = głębokość) i `nrm` (normalna). Tony, obrys i tokeny – pack_*.py.
import * as THREE from 'three';
import { makeRenderer } from '/transitions/common.js';

export function solids(W, H, S) {
  const mats = [];
  const V = (x, y, z = 0) => new THREE.Vector3(x - W / 2, H / 2 - y, z);
  function mat(id) {
    const m = new THREE.ShaderMaterial({
      side: THREE.DoubleSide, uniforms: { id: { value: id / 255 }, mode: { value: 0 } },
      vertexShader: 'varying vec3 n; varying float z; void main(){ n = normalMatrix * normal; vec4 p = modelViewMatrix * vec4(position, 1.); z = (modelMatrix * vec4(position, 1.)).z; gl_Position = projectionMatrix * p; }',
      fragmentShader: 'uniform float id; uniform int mode; varying vec3 n; varying float z; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; gl_FragColor = mode == 0 ? vec4(id, z / 120. + .5, 0., 1.) : vec4(k * .5 + .5, 1.); }',
    });
    mats.push(m);
    return m;
  }
  const mesh = (g, id) => new THREE.Mesh(g, mat(id));
  /** Bryła obrotowa: profil [[y, r], …] wokół pionowej osi x. */
  function lathe(x, prof, id, z = 0) {
    const m = mesh(new THREE.LatheGeometry(prof.map(([y, r]) => new THREE.Vector2(r, -y)), 48), id);
    m.position.copy(V(x, 0, z)); m.position.y = H / 2;
    return m;
  }
  /** To samo wokół dowolnej osi: pierścień / kołnierz długości `l`, środek (x, y), oś pod kątem `a`. */
  function ring(x, y, a, prof, id, z = 0) {
    const m = mesh(new THREE.LatheGeometry(prof.map(([t, r]) => new THREE.Vector2(r, t)), 48), id);
    m.position.copy(V(x, y, z)); m.rotation.z = a;
    return m;
  }
  function box(x0, y0, x1, y1, d, id, z = 0) {
    const m = mesh(new THREE.BoxGeometry(x1 - x0, y1 - y0, d), id);
    m.position.copy(V((x0 + x1) / 2, (y0 + y1) / 2, z));
    return m;
  }
  function tube(pts, r, id, z = 0) {
    const path = new THREE.CatmullRomCurve3(pts.map(([x, y]) => V(x, y, z)), false, 'centripetal');
    return mesh(new THREE.TubeGeometry(path, 80, r, 20), id);
  }
  let r = null, cam = null;
  function shoot(kind, group) {
    if (!r) {
      r = makeRenderer(W * S, H * S);
      r.toneMapping = THREE.NoToneMapping;
      r.outputColorSpace = THREE.LinearSRGBColorSpace;
      cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 300);
      cam.position.z = 150;
    }
    const scene = new THREE.Scene(), out = {};
    scene.add(group);
    ['id', 'nrm'].forEach((p, m) => {
      for (const q of mats) q.uniforms.mode.value = m;
      r.render(scene, cam);
      out[`${kind}_${p}`] = r.domElement.toDataURL('image/png');
    });
    mats.length = 0;
    return out;
  }
  return { V, mesh, lathe, ring, box, tube, shoot };
}
