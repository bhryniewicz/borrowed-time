// Przemiana automatu: 1 jednostka = 1 piksel kratki (w grze ×2). Kamera na wprost, oś y w dół kadru od 0.
// Bryły: roleta górna z kołem zamka (3 kąty), roleta dolna, dwie tabliczki. Przebiegi: id+głębokość, światło.
import * as THREE from 'three';

const S = 8;
export const SIZE = { shutter: [152, 176], badge: [84, 28] };
const SEAM = 88, SLAT = 22, WHEEL_Y = 12;                    // szew, wysokość lameli, środek koła nad szwem
const SHOTS = ['top_0', 'top_45', 'top_90', 'bottom', 'battle', 'calm'];

export function make() {
  const canvas = document.createElement('canvas');
  const gl = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: true, preserveDrawingBuffer: true });
  gl.outputColorSpace = THREE.LinearSRGBColorSpace;
  gl.shadowMap.enabled = true;
  const names = {};

  function build(shot) {
    const sc = new THREE.Scene(), parts = names[shot] = [null];
    const add = (geo, mat, x = 0, y = 0, z = 0, to = sc) => {
      parts.push(mat);
      const m = new THREE.Mesh(geo, null);
      m.position.set(x, y, z); m.userData = { id: parts.length - 1 };
      m.castShadow = m.receiveShadow = true; to.add(m); return m;
    };
    const poly = (pts, z, d, mat, bev = 1, to = sc) => {
      const s = new THREE.Shape(); pts.forEach((p, k) => (k ? s.lineTo(...p) : s.moveTo(...p)));
      return add(new THREE.ExtrudeGeometry(s, { depth: Math.max(.01, d - bev), bevelEnabled: bev > 0, bevelThickness: bev, bevelSize: bev, bevelOffset: -bev, bevelSegments: 1 }), mat, 0, 0, z, to);
    };
    const cut = (x0, y0, x1, y1, c) => [[x0 + c, y0], [x1 - c, y0], [x1, y0 + c], [x1, y1 - c], [x1 - c, y1], [x0 + c, y1], [x0, y1 - c], [x0, y0 + c]];
    const disc = (r, d, mat, x, y, z, to, seg = 48) => { const m = add(new THREE.CylinderGeometry(r, r, d, seg), mat, x, y, z + d / 2, to); m.rotation.x = Math.PI / 2; return m; };
    const riv = (x, y, z, r = 1.6, mat = 'rivet') => { const m = add(new THREE.SphereGeometry(r, 14, 10), mat, x, y, z); m.scale.z = .7; };
    // lamela: wypukły profil jak w rolecie, wyciągnięty w poprzek okna; y0 = dolna krawędź
    const slat = (y0, h) => {
      const s = new THREE.Shape(); s.moveTo(0, 0);
      for (let k = 0; k <= 10; k++) { const t = k / 10; s.lineTo(-(1.2 + 4.6 * Math.pow(Math.sin(Math.PI * (.12 + .82 * (1 - t))), .8)), t * h); }
      s.lineTo(0, h);
      const m = add(new THREE.ExtrudeGeometry(s, { depth: 152, bevelEnabled: false }), 'slat', 0, y0, 0); m.rotation.y = Math.PI / 2;
    };
    const straps = (y0, y1) => { for (const x of [18, 134]) poly(cut(x - 5, y0, x + 5, y1, 0), 5.4, 2, 'strap', .8); };

    const H = shot in { battle: 1, calm: 1 } ? 28 : 176, seam = H - SEAM;
    if (shot.startsWith('top')) {
      for (let k = 0; k < 4; k++) { slat(seam + k * SLAT, SLAT); for (const x of [18, 134]) riv(x, seam + k * SLAT + 11, 7.8, 1.9); }
      straps(seam + 9, 176);
      for (let x = 9.5; x < 152; x += 19) if (Math.abs(x - 76) > 8)                                // zęby kraty
        poly([[x - 5, seam + 2], [x + 5, seam + 2], [x + 3.4, seam - 5], [x, seam - 10], [x - 3.4, seam - 5]], 5.4, 3, 'fang', 1.3);
      poly(cut(-2, seam, 154, seam + 9, 0), 5.4, 3.6, 'beam', 1.2);
      for (let x = 9.5; x < 152; x += 19) if (Math.abs(x - 76) > 20) riv(x, seam + 4.5, 9.2, 1.5, 'stud');
      // koło zamka: mosiężna obręcz, cztery szprychy w krzyż, piasta
      const cy = seam + WHEEL_Y;
      disc(20, 3.4, 'plate', 76, cy, 6, sc, 8).rotation.y = Math.PI / 8;
      const g = new THREE.Group(); g.position.set(76, cy, 12); g.rotation.z = -Number(shot.split('_')[1]) * Math.PI / 180; sc.add(g);
      add(new THREE.TorusGeometry(14, 2.5, 12, 56), 'brass', 0, 0, 0, g);
      for (let k = 0; k < 4; k++) {
        const a = k * Math.PI / 2, m = add(new THREE.BoxGeometry(12, 3.6, 2.6), 'brass', Math.cos(a) * 8, Math.sin(a) * 8, 0, g); m.rotation.z = a;
        add(new THREE.SphereGeometry(2.9, 18, 12), k === 1 ? 'grip' : 'knob', Math.cos(a) * 17, Math.sin(a) * 17, 1, g);
      }
      disc(5, 4, 'steel', 76, cy, 11, sc, 6);
    } else if (shot === 'bottom') {
      for (let k = 0; k < 4; k++) { slat(k * SLAT, SLAT); for (const x of [18, 134]) riv(x, k * SLAT + 11, 7.8, 1.9); }
      straps(0, seam - 13);
      poly(cut(-2, seam - 13, 154, seam, 0), 3, 2.4, 'beam', 1.2);
      for (let x = 19; x < 150; x += 19) if (Math.abs(x - 76) > 20) riv(x, seam - 6.5, 5.4, 1.4, 'stud');
    } else {
      const war = shot === 'battle', rim = war ? 'frame' : 'brass';
      poly(cut(3, 1, 81, 21, 4), 0, 4, rim, 1.3);
      poly(cut(9.5, 4.2, 74.5, 17.8, 1.6), 4, .6, 'field', 0);
      if (war) for (const s of [-1, 1]) {                    // rogi z żelaznych okuć w górnych narożnikach
        const X = (v) => 42 + s * v, h = new THREE.Group(); sc.add(h);
        const p = new THREE.CatmullRomCurve3([[31, 19, 4], [36.5, 20.5, 5], [39.4, 23, 5], [37.6, 26.8, 5]].map(([a, b, c]) => new THREE.Vector3(X(a), b, c)));
        for (let k = 0; k <= 40; k++) { const t = k / 40, q = p.getPoint(t); const m = add(new THREE.SphereGeometry(2.7 * (1 - t) + .45, 14, 10), 'horn', q.x, q.y, q.z, h); m.userData.id = m.userData.id - k; }
        disc(3.6, 2.4, 'steel', X(32), 18.6, 3.6, sc, 6);
        riv(X(35.8), 6, 4, 1.4);
        poly([[X(36), 9], [X(41.6), 11], [X(36), 13]], 1, 4, 'steel', .5);
      } else for (const s of [-1, 1]) {                      // zębatki na końcach i kopułka na środku góry
        const cx = 42 + s * 34.5;
        for (let k = 0; k < 8; k++) { const a = k * Math.PI / 4; const m = add(new THREE.BoxGeometry(2.6, 2.4, 2.6), 'brass', cx + Math.cos(a) * 6.2, 11 + Math.sin(a) * 6.2, 5); m.rotation.z = a; }
        disc(5.6, 3, 'brass', cx, 11, 3.8); disc(2.2, 1.4, 'steel', cx, 11, 6.8);
      }
      if (!war) { const m = add(new THREE.SphereGeometry(5, 24, 16), 'knob', 42, 20.4, 1); m.scale.set(1.5, .8, .6); disc(1.5, 3, 'steel', 42, 23.6, 1); }
    }
    return sc;
  }
  const idMat = (id) => new THREE.ShaderMaterial({ uniforms: { id: { value: id / 255 } },
    vertexShader: 'varying float d;void main(){vec4 p=modelViewMatrix*vec4(position,1.);d=(-p.z-160.)/60.;gl_Position=projectionMatrix*p;}',
    fragmentShader: 'uniform float id;varying float d;void main(){float q=clamp(d,0.,1.)*255.;gl_FragColor=vec4(id,floor(q)/255.,fract(q),1.);}' });

  return {
    shots: () => SHOTS, data: () => names,
    render(shot) {
      const [W, H] = shot in { battle: 1, calm: 1 } ? SIZE.badge : SIZE.shutter;
      gl.setSize(W * S, H * S, false);
      const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 400);
      cam.position.set(W / 2, H / 2, 200);
      const sc = build(shot), out = {}, take = (n) => { gl.render(sc, cam); out[n] = canvas.toDataURL(); };
      sc.traverse((m) => { if (m.isMesh) m.material = idMat(m.userData.id); });
      take('id');
      const key = new THREE.DirectionalLight(0xffffff, 2.5);
      key.position.set(W / 2 - 60, H / 2 + 110, 95); key.target.position.set(W / 2, H / 2, 0); sc.add(key, key.target);
      key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -.002; key.shadow.normalBias = .4;
      Object.assign(key.shadow.camera, { left: -130, right: 130, top: 130, bottom: -130, near: 1, far: 400 });
      sc.add(new THREE.HemisphereLight(0xaaaaaa, 0x181818, 1));
      sc.traverse((m) => { if (m.isMesh) m.material = new THREE.MeshLambertMaterial({ color: 0xffffff }); });
      take('lit');
      return out;
    },
  };
}
