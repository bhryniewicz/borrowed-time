// Przycisk PLAY obok tabliczki czasu: kamienny blok, żelazny pierścień na śrubach, wciskany czerwony klawisz ze znakiem play.
// Jednostka = px panelu, komórka 84x70 (y w dół -> -y), kamera na wprost. Przebiegi x4 bez AA: n – normalne,
// i – materiał/obiekt, z – głębokość. Kolor, światło i farba: pack.py. Ujęcia: s0 – klawisz wysunięty, s1 – wciśnięty; a0, a1 – to samo ze strzałką.
import * as T from 'three';
const W = 84, H = 70, S = 4, PI = Math.PI;
const M = { STONE: 1, IRON: 2, RED: 3, BONE: 4, RECESS: 5 };
const r = new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
r.setPixelRatio(1); r.setSize(W * S, H * S); r.setClearColor(0, 0); r.outputColorSpace = T.LinearSRGBColorSpace;
const cam = new T.OrthographicCamera(0, W, 0, -H, 0, 100); cam.position.z = 100;
const scene = new T.Scene();
const VS = 'varying vec3 n;varying float z;void main(){n=normalMatrix*normal;vec4 p=modelViewMatrix*vec4(position,1.);z=-p.z;gl_Position=projectionMatrix*p;}';
const mat = (fs, u = {}) => new T.ShaderMaterial({ side: T.DoubleSide, uniforms: u, vertexShader: VS, fragmentShader: 'varying vec3 n;varying float z;uniform vec2 c;void main(){' + fs + '}' });
const matN = mat('vec3 m=normalize(n);if(!gl_FrontFacing)m=-m;gl_FragColor=vec4(m*.5+.5,1.);');
const matZ = mat('gl_FragColor=vec4(clamp((100.-z)/50.,0.,1.),0.,0.,1.);');
let oid = 1;
const mesh = (g, m, x, y, z, par = scene) => { const q = new T.Mesh(g, matN); q.position.set(x, -y, z); q.userData.i = mat('gl_FragColor=vec4(c,0.,1.);', { c: { value: new T.Vector2(m * 16 / 255, oid++ * 5 / 255) } }); par.add(q); return q; };
const cham = (w, h, c) => { w /= 2; h /= 2; return [[-w + c, -h], [w - c, -h], [w, -h + c], [w, h - c], [w - c, h], [-w + c, h], [-w, h - c], [-w, -h + c]]; };
const pts = (l) => l.map(([x, y]) => new T.Vector2(x, -y));
const ext = (s, d, b, seg) => new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelThickness: b, bevelSize: b, bevelOffset: -b, bevelSegments: seg });
const plate = (l, d, b, seg = 1) => ext(new T.Shape(pts(l)), d, b, seg);
const CX = 42, CY = 36;
mesh(plate(cham(79, 64, 6), 5, 2.4), M.STONE, CX, CY, 0);
// osada: żelazny pierścień z nacięciami, okrągły klawisz jak gałka wajchy (nie prostokąt – bez skojarzeń ze znakami firm)
const lathe = (l) => { const g = new T.LatheGeometry(l.map(([a, b]) => new T.Vector2(a, b)), 72); g.rotateX(PI / 2); return g; };
mesh(lathe([[22.4, 0], [22.4, 7], [23.6, 9], [27, 9], [29.4, 6.5], [29.4, 0]]), M.IRON, CX, CY, 7);
for (let k = 0; k < 12; k++) { const a = k / 12 * 2 * PI + PI / 12, q = mesh(new T.BoxGeometry(2, 3.4, 3), M.RECESS, CX + Math.sin(a) * 27.8, CY + Math.cos(a) * 27.8, 14.4); q.rotation.z = -a; }
mesh(new T.CircleGeometry(23, 64), M.RECESS, CX, CY, 7.4);
for (const [x, y] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
  const q = mesh(new T.SphereGeometry(3.4, 6, 8), M.IRON, CX + x * 32.6, CY + y * 25, 7.5); q.scale.z = .7; }
const key = new T.Group(); scene.add(key);
mesh(lathe([[21, 0], [21, 3.5], [20, 5.6], [17.4, 7], [16, 7.2], [15, 6.6], [0, 7.4]]), M.RED, CX, CY, 0, key);
const tri = [[-7, -9.6], [-5, -10], [9.6, -1.2], [9.6, 1.2], [-5, 10], [-7, 9.6]];
const play = mesh(plate(tri, 2, 1.6, 2), M.BONE, CX + .5, CY, 6.8, key);
// strzałka „do następnej sali” (28.12.2026): grot z trzonem
const arrow = [[-11, -3], [-.6, -3], [-.6, -9.2], [1.2, -10], [11.6, -1], [11.6, 1], [1.2, 10], [-.6, 9.2], [-.6, 3], [-11, 3]];
const next = mesh(plate(arrow, 2, 1.4, 2), M.BONE, CX - .3, CY, 6.8, key);
const shot = () => r.domElement.toDataURL();
window.api = {
  shots: () => ['s0', 's1', 'a0', 'a1'],
  render: (n) => { const down = n[1] === '1'; play.visible = n[0] === 's'; next.visible = !play.visible;
    key.position.set(0, down ? -1.5 : 0, down ? 1 : 10);
    return Object.fromEntries(['n', 'i', 'z'].map((k) => { scene.traverse((q) => { if (q.isMesh) q.material = k === 'n' ? matN : k === 'z' ? matZ : q.userData.i; }); r.render(scene, cam); return [k, shot()]; })); },
  data: () => ({ M }),
};
window.ready = 1;
