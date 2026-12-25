// Kołowrót kraty: 1 jednostka = 1 piksel kratki 140×140 (w grze ×2 = 280×280). Dwa przebiegi: część+głębokość, światło.
import * as THREE from 'three';

const W = 140, H = 140, S = 8, TILT = 0.12, rad = Math.PI / 180;
// 0 spoczynek, 1 najechanie, 2..9 taśma kliknięcia, 10 zablokowany (krata w górze)
export const ANG = [52, 44, 60, 30, -28, -92, -155, -212, -266, -258, -258];   // kąt korby
export const LIFT = [0, 0, 0, 2, 9, 18, 27, 34, 37, 35, 35];                    // podniesienie kraty (px kratki)
const LOCK = 10, HUB = [113, 58], GX = 44, PX = 97, TOP = 128;
const parts = [null];

export function make() {
  const canvas = document.createElement('canvas');
  const gl = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: true, preserveDrawingBuffer: true });
  gl.setSize(W * S, H * S, false);
  gl.outputColorSpace = THREE.LinearSRGBColorSpace;
  gl.shadowMap.enabled = true;
  const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 400);
  const mid = new THREE.Vector3(W / 2, H / 2 - 1, 0);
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
    const poly = (pts, s = new THREE.Shape()) => { pts.forEach((p, k) => (k ? s.lineTo(...p) : s.moveTo(...p))); s.closePath(); return s; };
    const ext = (s, d, bev, mat, z, x = 0, y = 0, to = sc) => add(new THREE.ExtrudeGeometry(s, { depth: d - bev, bevelEnabled: bev > 0, bevelThickness: bev, bevelSize: bev, bevelSegments: 1, curveSegments: 24 }), mat, x, y, z, to);
    const plate = (x0, y0, x1, y1, c, z, d, mat, b = 1.5) => ext(poly([[x0 + c, y0 + b], [x1 - c, y0 + b], [x1 - b, y0 + c], [x1 - b, y1 - c], [x1 - c, y1 - b], [x0 + c, y1 - b], [x0 + b, y1 - c], [x0 + b, y0 + c]]), d, b, mat, z);
    const box = (x0, y0, x1, y1, z, d, mat) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, d), mat, (x0 + x1) / 2, (y0 + y1) / 2, z + d / 2);
    const disc = (r, d, mat, x, y, z, to) => { const m = add(new THREE.CylinderGeometry(r, r, d, 48), mat, x, y, z + d / 2, to); m.rotation.x = Math.PI / 2; return m; };
    const vert = (r, h, mat, x, y, z, to) => add(new THREE.CylinderGeometry(r, r, h, 32), mat, x, y + h / 2, z, to);
    const riv = (x, y, z, r = 1.5) => { const m = add(new THREE.SphereGeometry(r, 14, 10), 'rivet', x, y, z); m.scale.z = 0.7; };
    const gear = (r, n, h, d, mat, x, y, z, to) => {
      const p = [];
      for (let k = 0; k < n; k++) for (const [t, q] of [[-.3, r], [-.2, r + h], [.2, r + h], [.3, r]]) { const a = (k + t) / n * 2 * Math.PI; p.push([Math.cos(a) * q, Math.sin(a) * q]); }
      return ext(poly(p), d, 0.6, mat, z, x, y, to);
    };
    const chain = (x0, y0, x1, y1, z, ph) => {                // ogniwa na przemian: płaskie i bokiem
      const len = Math.hypot(x1 - x0, y1 - y0), a = Math.atan2(y1 - y0, x1 - x0), P = 3.5;
      for (let k = Math.floor(-ph / P) - 1; k * P + ph < len; k++) {
        const t = k * P + ph; if (t < 0) continue;
        const flat = ((k % 2) + 2) % 2 === 0;
        const m = add(flat ? new THREE.TorusGeometry(1.75, 0.75, 8, 20) : new THREE.BoxGeometry(4.4, 1.5, 1.5), flat ? 'chain' : 'chain2', x0 + Math.cos(a) * t, y0 + Math.sin(a) * t, z);
        if (flat) m.scale.x = 1.35;
        m.rotation.z = a;
      }
    };
    const up = LIFT[i];

    // --- cokół z tabliczką na napis z gry
    plate(0.5, 1, 139.5, 35, 4, 0, 12, 'frame', 1.6);
    plate(5, 4.5, 135, 31.5, 3, 12, 4, 'brass', 1.5).receiveShadow = false;   // cień korby nie wchodzi na tabliczkę
    plate(8, 7.5, 132, 28.5, 1.5, 16, 0.6, 'field', 0.3);
    // --- brama: mur z ostrołukiem, za nim ciemność i krata
    const wall = poly([[4, 33], [84, 33], [84, 94], [4, 94]]), hole = new THREE.Path();
    hole.moveTo(17, 34.5); hole.lineTo(17, 62); hole.quadraticCurveTo(18, 78, 44, 88); hole.quadraticCurveTo(70, 78, 71, 62); hole.lineTo(71, 34.5); hole.closePath();
    wall.holes.push(hole);
    ext(wall, 10, 0.8, 'stone', 0);
    plate(1, 32, 16.5, 40, 1.5, 6, 7, 'stone2', 1); plate(71.5, 32, 87, 40, 1.5, 6, 7, 'stone2', 1);
    plate(1, 88, 87, 96, 1.5, 4, 8, 'stone2', 1);
    box(12, 30, 76, 90, -14, 1, 'dark');
    // --- prowadnice i belka z krążkami nad murem
    box(9, 94, 14, 126, -3, 5, 'beamv'); box(74, 94, 79, 126, -3, 5, 'beamv');
    plate(4, 121, 108, 129, 2, -4, 7, 'beam', 1);
    for (const x of [11.5, 76.5]) riv(x, 125, 3.4, 1.6);
    // --- krata (cała jeździ za murem)
    for (let x = 20; x <= 68; x += 8) {
      box(x - 1.2, 38 + up, x + 1.2, 85 + up, -6, 2.4, 'gate');
      const c = add(new THREE.ConeGeometry(1.9, 5.5, 4), 'spike', x, 36 + up, -4.8); c.rotation.x = Math.PI;
    }
    for (const y of [43, 53, 63, 73, 83]) box(18, y + up - 1.2, 70, y + up + 1.2, -4.4, 1.8, 'gate2');
    for (let x = 20; x <= 68; x += 8) for (const y of [43, 53, 63, 73, 83]) riv(x, y + up, -2.6, 1.3);
    // --- łańcuch: krata → krążek → krążek → bęben
    chain(GX, 84 + up, GX, 124, 5, 0); chain(GX + 5, TOP + 5, PX - 3, TOP + 5, 7, up % 7); chain(PX + 5, HUB[1] + 4, PX + 5, TOP, 8, 7 - (up % 7));
    for (const x of [GX, PX]) { disc(6.4, 3, 'brass', x, TOP, 4); disc(4.4, 1, 'pul', x, TOP, 7); disc(2, 1.6, 'nut', x, TOP, 8); }

    // --- słup kołowrotu
    plate(88, 33, 138, 88, 5, 0, 8, 'frame', 1.6);
    plate(92, 37, 134, 84, 4, 8, 1.5, 'body', 0.6);
    for (const [x, y] of [[93.5, 38.5], [132.5, 38.5], [132.5, 81.5]]) riv(x, y, 9.5);
    disc(13, 5, 'drum', ...HUB, 9);
    const g = new THREE.Group(); g.position.set(HUB[0], HUB[1], 15); g.rotation.z = ANG[i] * rad; sc.add(g);
    gear(13.2, 14, 2.8, 3, 'gear', 0, 0, 0, g);
    for (let k = 0; k < 4; k++) disc(2.6, 0.7, 'gap', Math.cos((k + .5) * Math.PI / 2) * 8.6, Math.sin((k + .5) * Math.PI / 2) * 8.6, 3, g);
    ext(poly([[-7, -2.6], [20, -2], [20, 2], [-7, 2.6]]), 3, 0.6, 'arm', 5, 0, 0, g);
    disc(4.6, 4, 'brass', 0, 0, 7, g); disc(2, 1.6, 'nut', 0, 0, 11, g);
    disc(3.4, 3, 'brass', 20, 0, 7, g);
    add(new THREE.SphereGeometry(5.4, 32, 20), 'knob', 20, 0, 14, g);
    // --- zapadka
    const p = new THREE.Group(); p.position.set(131, 74, 18); p.rotation.z = (i > 2 && i < 9 ? (i % 2 ? 214 : 221) : 226) * rad; sc.add(p);
    ext(poly([[-2, -2], [8, -1.4], [9.5, 0], [8, 1.4], [-2, 2]]), 2, 0.5, 'pawl', 0, 0, 0, p); disc(1.8, 1, 'nut', 0, 0, 2, p);
    // --- lampa na słupie
    disc(0.1, 0.1, 'nut', 120, 88, 0);
    vert(8, 3.4, 'brass', 121, 87, 5); vert(6.6, 1.6, 'nozzle', 121, 90.4, 5);
    const pr = [[0, 0], [5.6, 0], [6, 3], [5.6, 8], [4, 11.5], [0, 13]].map((q) => new THREE.Vector2(...q));
    add(new THREE.LatheGeometry(pr, 40), 'lamp', 121, 92, 5);
    for (const x of [-6.6, 0, 6.6]) vert(0.75, x ? 10 : 13, 'cage', 121 + x, 92, x ? 5 : 11.8);
    const rg = add(new THREE.TorusGeometry(6.9, 0.8, 8, 40), 'cage', 121, 98, 5); rg.rotation.x = Math.PI / 2;
    vert(4.6, 1.8, 'brass', 121, 104.4, 5); vert(1.6, 3, 'brass', 121, 106, 5);

    if (i === LOCK) {                                       // kłódka przez koło zębate
      const px = 127, py = 50;
      const sh = add(new THREE.TorusGeometry(4.6, 1.35, 12, 40, Math.PI), 'steel', px, py + 1.5, 32); sh.scale.y = 1.35;
      for (const s of [-1, 1]) vert(1.35, 4, 'steel', px + s * 4.6, py - 2.4, 32);
      plate(px - 7.6, py - 12, px + 7.6, py - 0.6, 2.2, 30, 5, 'lock', 1.1);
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
      key.position.set(0, 170, 110); key.target.position.set(70, 70, 0); sc.add(key, key.target);
      key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -0.002; key.shadow.normalBias = 0.4;
      Object.assign(key.shadow.camera, { left: -110, right: 110, top: 110, bottom: -110, near: 1, far: 400 });
      sc.add(new THREE.HemisphereLight(0xaaaaaa, 0x181818, 1));
      sc.traverse((m) => { if (m.isMesh) m.material = new THREE.MeshLambertMaterial({ color: 0xffffff }); });
      shot('lit');
      const pp = parts.slice();                              // numeracja części zależy od klatki (ogniwa, kłódka)
      out.parts = pp;
      return out;
    },
    data: () => ({ ang: ANG, lift: LIFT }),
  };
}
