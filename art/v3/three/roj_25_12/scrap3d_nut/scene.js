// Nakrętka na śrubie. 1 jednostka = 1 komórka ikony, kamera prosto (orto), bez wygładzania.
// Piksel wyniku to dane dla pack.py: R = część (1 trzpień, 2 nakrętka, 3 łeb) + 128 gdy czerwień,
// G = ton 0..4 (cieniowanie schodkowe), B = głębokość (jaśniej = bliżej).
import * as THREE from 'three';

const PX = 32;                                           // px renderu na komórkę
const LIGHT = new THREE.Vector3();

// d – kierunek osi (koniec gwintu), roll – obrót sześciokąta, at – przesunięcie środka nakrętki,
// shaft [od, do, promień], pitch – skok gwintu, nut [środek, wys., promień], head [środek, wys., promień],
// red – które części czerwone, rust – plama nalotu na nakrętce, steps – progi tonów
const POSES = {
  '1': { size: [22, 20], d: [-0.34, 0.3, 0.89], roll: 0.1, at: [0.4, -0.3], shaft: [-1, 6.6, 3], pitch: 2.6, dim: 1,
    nut: [0, 5, 9.6], red: [], rust: 4.2 },
  '1_s': { size: [12, 12], d: [-0.34, 0.3, 0.89], roll: 0.1, at: [0.2, -0.2], shaft: [-1, 2.2, 1.4], pitch: 9, dim: 2,
    nut: [0, 2.6, 5.2], red: [], rust: 2.2 },
  '2': { size: [22, 20], d: [0.72, -0.64, 0.2], roll: 0, at: [0.8, -0.6], shaft: [-7, 9.6, 2.9], pitch: 3, dim: 0,
    nut: [3, 4.6, 6.9], head: [-6.8, 4, 6], red: [2], rust: 0, light: [-0.3, 0.85, 0.42] },
  '2_s': { size: [12, 12], d: [0.72, -0.64, 0.2], roll: 0, at: [0.4, -0.4], shaft: [-3, 5, 1.5], pitch: 9, dim: 0,
    nut: [1.6, 2.3, 3.6], head: [-3.3, 2, 2.9], red: [2], rust: 0, light: [-0.3, 0.85, 0.42] },
};

const mat = (part, red, rust, dim = 0) => new THREE.ShaderMaterial({
  uniforms: { part: { value: part }, red: { value: red ? 1 : 0 }, rust: { value: rust }, dim: { value: dim }, L: { value: LIGHT } },
  vertexShader: `varying vec3 n; varying vec3 w; void main(){ n = normalize(mat3(modelMatrix) * normal);
    w = (modelMatrix * vec4(position, 1.)).xyz; gl_Position = projectionMatrix * viewMatrix * vec4(w, 1.); }`,
  fragmentShader: `varying vec3 n; varying vec3 w; uniform float part, red, rust, dim; uniform vec3 L;
    void main(){ float l = dot(normalize(n), L);
      float t = l < -.15 ? 0. : l < .2 ? 1. : l < .52 ? 2. : l < .82 ? 3. : 4.;
      t = max(t - dim, 0.);
      float r = red;
      if (rust > 0. && w.x * .8 - w.y + 1.3 * sin(w.x * 1.1) + sin(w.y * 1.7) > rust) r = 1.;
      gl_FragColor = vec4((part + 128. * r) / 255., t / 4., clamp(w.z / 60. + .5, 0., 1.), 1.); }`,
});

function hexPrism(mid, h, r, chamfer) {                  // sześciokąt ze ściętymi krawędziami, oś Y
  const y0 = mid - h / 2, y1 = mid + h / 2, c = chamfer;
  const g = new THREE.LatheGeometry([[0, y0], [r - c, y0], [r, y0 + c], [r, y1 - c], [r - c, y1], [0, y1]]
    .map(([x, y]) => new THREE.Vector2(x, y)), 6).toNonIndexed();
  g.computeVertexNormals();
  return g;
}

const gl = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
gl.setClearColor(0, 0);
window.api = {
  names: Object.keys(POSES),
  render(name) {
    const p = POSES[name], [W, H] = p.size, scene = new THREE.Scene(), g = new THREE.Group();
    LIGHT.set(...(p.light || [-0.62, 0.66, 0.42])).normalize();
    const add = (geo, part) => g.add(new THREE.Mesh(geo, mat(part, p.red.includes(part), part === 2 ? p.rust : 0)));
    const [y0, y1, r] = p.shaft, cyl = (a, b, q, dim) => {      // gwint: rdzeń przyciemniony + jasne garby
      const m = new THREE.Mesh(new THREE.CylinderGeometry(q, q, b - a, 48), mat(1, 0, 0, dim));
      m.position.y = (a + b) / 2; g.add(m);
    };
    cyl(y0, y1 - 0.1, r * 0.8, 2);
    for (let y = y1; y > y0; y -= p.pitch) cyl(Math.max(y0, y - p.pitch * 0.62), y, r, p.dim);
    const k = p.nut[2] * 0.12;
    const nut = hexPrism(...p.nut, k); nut.rotateY(p.roll); add(nut, 2);
    if (p.head) { const h = hexPrism(...p.head, p.head[2] * 0.14); h.rotateY(p.roll); add(h, 3); }
    g.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), new THREE.Vector3(...p.d).normalize());
    g.position.set(p.at[0], p.at[1], 0);
    scene.add(g);
    const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 0.1, 200);
    cam.position.z = 100;
    gl.setPixelRatio(1); gl.setSize(W * PX, H * PX, false);
    gl.render(scene, cam);
    return gl.domElement.toDataURL('image/png');
  },
};
window.ready = true;
