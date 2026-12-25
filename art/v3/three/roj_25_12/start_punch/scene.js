// Zegar do odbijania kart: 1 jednostka = 1 piksel kratki 130×130 (w grze ×2 = 260×260). Dwa przebiegi: część+głębokość, światło.
import * as THREE from 'three';

const W = 130, H = 130, S = 8, TILT = 0.14;
// klatki: 0 spoczynek, 1 najechanie, 2..9 taśma kliknięcia, 10 zablokowany
const CARD = [0, -4, -9, -21, -20, -20, -20, -20, -20, -20, -20];   // przesunięcie karty w dół
const JAW = [0, 1, 2, 3, -17, -17, -9, 1, 0, 0, 0];                 // szczęka stempla
const BELL = [0, 0, 0, 0, 0, 13, -12, 9, -6, 3, 0];                 // wychylenie dzwonka (°)
const GEAR = [0, 6, 12, 26, 44, 44, 52, 60, 66, 70, 70];
const CARD_Y = 64, CARD_H = 54, CARD_Z = 9.6, parts = [null];

export function make() {
  const canvas = document.createElement('canvas');
  const gl = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: true, preserveDrawingBuffer: true });
  gl.setSize(W * S, H * S, false);
  gl.outputColorSpace = THREE.LinearSRGBColorSpace;
  gl.shadowMap.enabled = true;
  const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 400);
  const mid = new THREE.Vector3(W / 2, H / 2 - 2, 0);
  cam.position.copy(mid).add(new THREE.Vector3(0, Math.sin(TILT) * 200, Math.cos(TILT) * 200));
  cam.lookAt(mid);
  const rad = Math.PI / 180;

  function build(i) {
    parts.length = 1;
    const sc = new THREE.Scene();
    const add = (geo, mat, x = 0, y = 0, z = 0, to = sc) => {
      parts.push(mat);
      const m = new THREE.Mesh(geo, null);
      m.position.set(x, y, z); m.userData = { id: parts.length - 1 };
      m.castShadow = m.receiveShadow = true; to.add(m); return m;
    };
    const poly = (pts, z, d, mat, b = 1, to = sc) => {
      const s = new THREE.Shape(); pts.forEach((p, k) => (k ? s.lineTo(...p) : s.moveTo(...p)));
      return add(new THREE.ExtrudeGeometry(s, { depth: d - b, bevelEnabled: b > 0, bevelThickness: b, bevelSize: b, bevelOffset: -b, bevelSegments: 1 }), mat, 0, 0, z, to);
    };
    const plate = (x0, y0, x1, y1, c, z, d, mat, b = 1.5) =>
      poly([[x0 + c, y0], [x1 - c, y0], [x1, y0 + c], [x1, y1 - c], [x1 - c, y1], [x0 + c, y1], [x0, y1 - c], [x0, y0 + c]], z, d, mat, b);
    const disc = (r, d, mat, x, y, z, to) => { const m = add(new THREE.CylinderGeometry(r, r, d, 48), mat, x, y, z + d / 2, to); m.rotation.x = Math.PI / 2; return m; };
    const riv = (x, y, z, r = 1.6) => { const m = add(new THREE.SphereGeometry(r, 14, 10), 'rivet', x, y, z); m.scale.z = 0.7; };

    // --- skrzynka: cokół, korpus o ściętych barkach, zagłębione lico
    plate(3, 2, 127, 10, 2, 0, 14, 'frame', 2);
    poly([[7, 6], [123, 6], [123, 84], [117, 91], [66, 91], [60, 97], [24, 97], [7, 80]], 0, 6, 'frame', 2);
    poly([[11, 9], [119, 9], [119, 82], [115, 87], [64, 87], [58, 92], [26, 92], [11, 78]], 6, 1.2, 'body', 0.6);
    for (const [x, y] of [[14, 45], [116, 14], [14, 14], [72, 42]]) riv(x, y, 7.5);

    // --- tarcza zegara w mosiężnym kołnierzu, żelazne różki po bokach
    disc(24, 5, 'plate', 40, 66, 6.5); disc(21.5, 4, 'brass', 40, 66, 11.5); disc(17.5, 0.8, 'dial', 40, 66, 15.5);
    for (const s of [-1, 1]) {
      const c = new THREE.CatmullRomCurve3([[17, 18], [23, 24], [26.5, 32], [24, 41]].map(([x, y]) => new THREE.Vector3(40 + s * x, 66 + y, 7)));
      const n = 9;
      for (let k = 0; k < n; k++) {
        const a = c.getPoint(k / n), b = c.getPoint((k + 1.15) / n > 1 ? 1 : (k + 1.15) / n), d = b.clone().sub(a);
        const m = add(new THREE.CylinderGeometry(4.2 * (1 - (k + 1) / n) + .3, 4.2 * (1 - k / n) + .3, d.length(), 20), 'horn' + (s < 0 ? 'L' : 'R'));
        m.position.copy(a.clone().add(b).multiplyScalar(.5)); m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize());
      }
    }
    // --- dzwonek na szczycie, zawieszony na trzpieniu
    add(new THREE.CylinderGeometry(3.4, 6, 8, 32), 'plate', 40, 97, 8);
    const g = new THREE.Group(); g.position.set(40, 98.5, 8); g.rotation.z = BELL[i] * rad; sc.add(g);
    const prof = [[0.01, 13.5], [4, 13], [7.6, 10.5], [9.2, 6.5], [9.8, 2.5], [11.4, .6], [11.4, 0], [0.01, 0]].map((p) => new THREE.Vector2(...p));
    add(new THREE.LatheGeometry(prof.reverse(), 48), 'bell', 0, 0, 0, g);
    add(new THREE.SphereGeometry(2.2, 20, 14), 'bell', 0, 15, 0, g);

    // --- lampka stanu i odsłonięta zębatka
    disc(6.4, 3, 'brass', 73, 78, 7); const l = add(new THREE.SphereGeometry(4.6, 28, 18), 'lamp', 73, 78, 9.5); l.scale.z = .7;
    const gr = new THREE.Group(); gr.position.set(73, 55, 7.4); gr.rotation.z = -GEAR[i] * rad; sc.add(gr);
    const gs = new THREE.Shape(), T = 9;
    for (let k = 0; k < T * 4; k++) { const a = (k / (T * 4)) * Math.PI * 2, r = k % 4 < 2 ? 8.6 : 6.4, p = [Math.cos(a) * r, Math.sin(a) * r]; k ? gs.lineTo(...p) : gs.moveTo(...p); }
    add(new THREE.ExtrudeGeometry(gs, { depth: 2, bevelEnabled: false }), 'gear', 0, 0, 0, gr);
    add(new THREE.BoxGeometry(2, 9, 1), 'nut', 0, 0, 2.4, gr); disc(2.6, 2, 'nut', 73, 55, 9.4);

    // --- gniazdo karty: wnęka, szyny, dolna półka; karta; szczęka stempla
    plate(83, 41, 119, 88, 2, 7, 1, 'slot', 0.4);
    add(new THREE.BoxGeometry(27, CARD_H, 1), 'card', 101, CARD_Y + CARD[i] + CARD_H / 2, CARD_Z);
    for (const x of [84.5, 117.5]) { plate(x - 3, 41, x + 3, 94, 1.2, 7, 7, 'plate', 1); riv(x, 46, 14.2, 1.3); }
    plate(81.5, 39, 120.5, 45, 1.2, 7, 7.5, 'brass', 1);
    const j = 81 + JAW[i];
    plate(82, j - 4, 120, j + 5, 1.5, 14, 6, 'brass', 1.3);
    plate(93, j - 8, 109, j + 7, 2, 15, 7, 'jaw', 1.4);

    // --- tabliczka na napis z gry
    plate(9, 9, 121, 38, 3, 7, 6, 'brass', 1.7);
    plate(12.5, 12.5, 117.5, 34.5, 1.5, 12.7, 0.8, 'field', 0.3);
    return sc;
  }
  const idMat = (id) => new THREE.ShaderMaterial({ uniforms: { id: { value: id / 255 } },
    vertexShader: 'varying float d;void main(){vec4 p=modelViewMatrix*vec4(position,1.);d=(-p.z-140.)/120.;gl_Position=projectionMatrix*p;}',
    fragmentShader: 'uniform float id;varying float d;void main(){float q=clamp(d,0.,1.)*255.;gl_FragColor=vec4(id,floor(q)/255.,fract(q),1.);}' });

  return {
    frames: CARD.length,
    render(i) {
      const sc = build(i), out = {};
      const shot = (n) => { gl.render(sc, cam); out[n] = canvas.toDataURL(); };
      gl.shadowMap.enabled = false;
      sc.traverse((m) => { if (m.isMesh) m.material = idMat(m.userData.id); });
      shot('id');
      gl.shadowMap.enabled = true;
      const key = new THREE.DirectionalLight(0xffffff, 2.5);
      key.position.set(0, 150, 105); key.target.position.set(65, 60, 0); sc.add(key, key.target);
      key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -0.002; key.shadow.normalBias = 0.4;
      Object.assign(key.shadow.camera, { left: -100, right: 100, top: 100, bottom: -100, near: 1, far: 400 });
      sc.add(new THREE.HemisphereLight(0xaaaaaa, 0x181818, 1));
      sc.traverse((m) => { if (m.isMesh) m.material = new THREE.MeshLambertMaterial({ color: 0xffffff }); });
      shot('lit');
      return out;
    },
    data() {                                                  // górna krawędź karty i półka w px kratki
      build(0);
      const py = (y, z) => H / 2 - ((y - mid.y) * Math.cos(TILT) - z * Math.sin(TILT));
      return { parts, card: CARD.map((c) => py(CARD_Y + CARD_H + c, CARD_Z + .5)), jaw: JAW.map((j) => py(81 + j, 22)) };
    },
  };
}
