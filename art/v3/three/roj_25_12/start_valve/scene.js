// Zawór startu fali: 1 jednostka = 1 piksel kratki 170×80 (w grze ×2 = 340×160). Dwa przebiegi: część+głębokość, światło.
import * as THREE from 'three';

const W = 170, H = 80, S = 8, TILT = 0.14;
// kąt dźwigni (°): 0 spoczynek, 1 najechanie, 2..9 taśma kliknięcia, 10 zablokowany
export const ANG = [27, 31, 31, 24, 4, -17, -24, -18, -21, -20, -20];
const LOCK = 10;
const PIV = [115, 20];
const parts = [null];

export function make() {
  const canvas = document.createElement('canvas');
  const gl = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: true, preserveDrawingBuffer: true });
  gl.setSize(W * S, H * S, false);
  gl.outputColorSpace = THREE.LinearSRGBColorSpace;
  gl.shadowMap.enabled = true;
  const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 400);
  const mid = new THREE.Vector3(W / 2, H / 2 - 1.5, 0);
  cam.position.copy(mid).add(new THREE.Vector3(0, Math.sin(TILT) * 200, Math.cos(TILT) * 200));
  cam.lookAt(mid);

  function build(i) {
    parts.length = 1;
    const sc = new THREE.Scene();
    const add = (geo, mat, x = 0, y = 0, z = 0, to = sc) => {
      parts.push(mat);
      const m = new THREE.Mesh(geo, null);
      m.position.set(x, y, z); m.userData = { id: parts.length - 1 };
      m.castShadow = m.receiveShadow = true; to.add(m); return m;
    };
    // płyta z fazą i ściętymi narożnikami, od z do z+d
    const plate = (x0, y0, x1, y1, c, z, d, mat, bev = 1.5) => {
      const s = new THREE.Shape(), b = bev;
      [[x0 + c, y0 + b], [x1 - c, y0 + b], [x1 - b, y0 + c], [x1 - b, y1 - c], [x1 - c, y1 - b], [x0 + c, y1 - b], [x0 + b, y1 - c], [x0 + b, y0 + c]]
        .forEach((p, k) => (k ? s.lineTo(...p) : s.moveTo(...p)));
      return add(new THREE.ExtrudeGeometry(s, { depth: d - b, bevelEnabled: true, bevelThickness: b, bevelSize: b, bevelSegments: 1 }), mat, 0, 0, z);
    };
    const disc = (r, d, mat, x, y, z, to) => { const m = add(new THREE.CylinderGeometry(r, r, d, 48), mat, x, y, z + d / 2, to); m.rotation.x = Math.PI / 2; return m; };
    const vert = (r, h, mat, x, y, z, to) => add(new THREE.CylinderGeometry(r, r, h, 40), mat, x, y + h / 2, z, to);
    const horz = (r0, r1, l, mat, x, y, z, to) => { const m = add(new THREE.CylinderGeometry(r1, r0, l, 40), mat, x + l / 2, y, z, to); m.rotation.z = -Math.PI / 2; return m; };
    const riv = (x, y, z, r = 1.5) => { const m = add(new THREE.SphereGeometry(r, 14, 10), 'rivet', x, y, z); m.scale.z = 0.7; };

    // --- korpus: żelazna rama, w niej zagłębione lico
    plate(1, 2, 169, 58, 6, 0, 5, 'frame', 2);
    plate(5, 6, 165, 54, 5, 5, 1.5, 'body', 0.8);
    for (const [x, y] of [[8, 9], [8, 51], [162, 9], [162, 51], [101, 9]]) riv(x, y, 7);

    // --- tabliczka: mosiężna rama + emaliowane pole na napis z gry
    plate(10, 17, 100, 51, 3.5, 6.5, 4.5, 'brass', 1.6);
    plate(13.5, 20.5, 96.5, 47.5, 2, 11, 0.6, 'field', 0.3);
    // --- ruszt z żarem pod tabliczką
    plate(18, 8, 92, 15, 1.5, 6.5, 0.8, 'ember', 0.3);
    for (let x = 18; x <= 92; x += 9.25) add(new THREE.BoxGeometry(2, 8, 2), 'bar', x, 11.5, 8);

    // --- gwizdek/upust pary na górze i rura do zaworu
    vert(2.6, 34, 'pipe', 106, 25, 8);
    vert(4.2, 3, 'brass', 106, 55, 8); vert(3.4, 5, 'nozzle', 106, 58, 8); vert(4.4, 1.8, 'brass', 106, 62, 8);
    // --- manometr
    disc(11.2, 5, 'brass', 124, 42, 6.5); disc(8.6, 1, 'dial', 124, 42, 11.6);
    // --- łuk oporowy za dźwignią, dwa kołki
    const a0 = -29, a1 = 37, arc = new THREE.Shape(), rad = Math.PI / 180;
    arc.absarc(0, 0, 33, a0 * rad, a1 * rad, false); arc.absarc(0, 0, 28.5, a1 * rad, a0 * rad, true);
    add(new THREE.ExtrudeGeometry(arc, { depth: 1.6, bevelEnabled: false, curveSegments: 40 }), 'arc', PIV[0], PIV[1], 6.5);
    // --- korpus zaworu
    vert(7, 4, 'plate', PIV[0], 8, 10); vert(5.4, 24, 'pipe', PIV[0], 8, 9);
    disc(9, 6, 'plate', PIV[0], PIV[1], 9);
    // --- dźwignia: obsada, ramię, bordowy uchwyt, mosiężna gałka
    const g = new THREE.Group(); g.position.set(PIV[0], PIV[1], 19); g.rotation.z = ANG[i] * rad; sc.add(g);
    horz(3, 2.3, 24, 'brass', 0, 0, 0, g);
    horz(3.5, 3.5, 2.2, 'brass', 23, 0, 0, g);
    horz(3.1, 4, 14, 'grip', 25, 0, 0, g);
    add(new THREE.SphereGeometry(4.7, 32, 20), 'knob', 42, 0, 0, g);
    disc(6.2, 5, 'brass', PIV[0], PIV[1], 18); disc(3, 2.5, 'nut', PIV[0], PIV[1], 23);

    if (i === LOCK) {                                       // kłódka przełożona przez ramię i ucho w płycie
      const px = 134, py = 12.6;
      const sh = add(new THREE.TorusGeometry(4.6, 1.35, 12, 40, Math.PI), 'steel', px, py + 1.5, 25);
      sh.scale.y = 1.35;
      for (const s of [-1, 1]) vert(1.35, 4, 'steel', px + s * 4.6, py - 2.4, 25);
      plate(px - 7.6, py - 11, px + 7.6, py - 0.6, 2.2, 23, 5, 'lock', 1.1);
    }
    return sc;
  }
  const idMat = (id) => new THREE.ShaderMaterial({ uniforms: { id: { value: id / 255 } },
    vertexShader: 'varying float d;void main(){vec4 p=modelViewMatrix*vec4(position,1.);d=(-p.z-140.)/120.;gl_Position=projectionMatrix*p;}',
    fragmentShader: 'uniform float id;varying float d;void main(){float q=clamp(d,0.,1.)*255.;gl_FragColor=vec4(id,floor(q)/255.,fract(q),1.);}' });

  return {
    frames: ANG.length,
    render(i) {
      const sc = build(i), out = {};
      const shot = (n) => { gl.render(sc, cam); out[n] = canvas.toDataURL(); };
      gl.shadowMap.enabled = false;
      sc.traverse((m) => { if (m.isMesh) m.material = idMat(m.userData.id); });
      shot('id');
      gl.shadowMap.enabled = true;
      const key = new THREE.DirectionalLight(0xffffff, 2.5);
      key.position.set(20, 135, 95); key.target.position.set(85, 30, 0); sc.add(key, key.target);
      key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -0.002; key.shadow.normalBias = 0.4;
      Object.assign(key.shadow.camera, { left: -110, right: 110, top: 80, bottom: -80, near: 1, far: 400 });
      sc.add(new THREE.HemisphereLight(0xaaaaaa, 0x181818, 1));
      sc.traverse((m) => { if (m.isMesh) m.material = new THREE.MeshLambertMaterial({ color: 0xffffff }); });
      shot('lit');
      return out;
    },
    data: () => ({ parts, ang: ANG }),
  };
}
