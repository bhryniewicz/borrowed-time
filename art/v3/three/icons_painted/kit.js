// Klocki podmalówek ikon. Kadr: kwadrat −1.1…1.1, przód = +z, y w górę; światło z lewej-góry (jedno dla wszystkich ikon).
// Kolor bryły nie ma znaczenia – liczy się `ramp` (nazwa z RAMPS w gen_icons_painted.py) i jasność światła.
// Każda bryła = osobna część (`part`): na granicy części malarz kładzie kreskę tuszu. Ta sama część = bez kreski.
import * as THREE from 'three';

export const RAMP = ['ink', 'gold', 'dark', 'steel', 'bone', 'red', 'green', 'cloth', 'paper', 'wood', 'grey', 'glass'];
let next = 1;

export class Icon {
  constructor() { this.root = new THREE.Group(); }

  /** Bryła. o: ramp, tone (jaśniej/ciemniej w rampie, 1 = neutralnie), part, pos [x,y,z], rot [x,y,z], scale, rough. */
  add(geo, o = {}) {
    const m = new THREE.Mesh(geo, new THREE.MeshStandardMaterial({
      color: new THREE.Color().setScalar(0.62 * (o.tone ?? 1)), roughness: o.rough ?? 0.55, side: THREE.DoubleSide }));
    const part = o.part ?? next++;
    m.userData = { ramp: Math.max(0, RAMP.indexOf(o.ramp ?? 'steel')), part };
    if (o.ramp && !RAMP.includes(o.ramp)) throw new Error(`nieznana rampa ${o.ramp}`);
    m.position.set(...(o.pos ?? [0, 0, 0]));
    m.rotation.set(...(o.rot ?? [0, 0, 0]));
    if (o.scale) m.scale.set(...(Array.isArray(o.scale) ? o.scale : [o.scale, o.scale, o.scale]));
    m.castShadow = m.receiveShadow = true;
    (o.to ?? this.root).add(m);
    return m;
  }

  /** Płaski kształt z punktów [[x,y],…] wyciągnięty na `h`, ze ścięciem `bevel`; holes = lista konturów. */
  plate(pts, o = {}) {
    const s = pts.isShape ? pts : new THREE.Shape(pts.map((p) => new THREE.Vector2(...p)));
    for (const h of o.holes ?? []) s.holes.push(new THREE.Path(h.map((p) => new THREE.Vector2(...p))));
    const b = o.bevel ?? 0.03;
    return this.add(new THREE.ExtrudeGeometry(s, { depth: o.h ?? 0.1, bevelEnabled: b > 0, bevelSize: b, bevelOffset: -b,
      bevelThickness: o.lift ?? b, bevelSegments: 4, curveSegments: 40 }), o);
  }

  /** Bryła obrotowa: profil [[promień, z],…] wokół osi z (przodem do widza). */
  turn(profile, o = {}) {
    const g = new THREE.LatheGeometry(profile.map((p) => new THREE.Vector2(...p)), 128);
    g.rotateX(Math.PI / 2);
    return this.add(g, o);
  }

  tube(pts, r, o = {}) {
    const c = new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(p[0], p[1], p[2] ?? 0)), !!o.closed);
    return this.add(new THREE.TubeGeometry(c, 120, r, 20, !!o.closed), o);
  }

  ball(r, o = {}) { return this.add(new THREE.SphereGeometry(r, 64, 48), o); }
  ring(R, r, o = {}) { return this.add(new THREE.TorusGeometry(R, r, 32, 120), o); }
}

/** Gładki zamknięty kontur przez punkty. */
export const smooth = (pts, n = 120) => new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(p[0], p[1], 0)), true)
  .getPoints(n).map((p) => [p.x, p.y]);
export const mirror = (half) => [...half, ...half.slice().reverse().filter((p) => p[0] !== 0).map(([x, y]) => [-x, y])];

export function shoot(make, size) {
  next = 1;
  const it = new Icon();
  make(it, THREE);
  const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
  r.setSize(size, size, false);
  r.setClearColor(0, 0);
  r.shadowMap.enabled = true;
  r.shadowMap.type = THREE.PCFSoftShadowMap;
  const scene = new THREE.Scene(), cam = new THREE.OrthographicCamera(-1.1, 1.1, 1.1, -1.1, 0.1, 20);
  cam.position.z = 8;
  const key = new THREE.DirectionalLight(0xffffff, 2.6);
  key.position.set(-4.2, 4.2, 4.4);
  key.castShadow = true;
  key.shadow.mapSize.set(2048, 2048);
  key.shadow.normalBias = 0.02;
  Object.assign(key.shadow.camera, { left: -2, right: 2, top: 2, bottom: -2 });
  const sky = new THREE.HemisphereLight(0xffffff, 0x222222, 0.7);
  sky.position.set(-1, 1, 0.4);
  scene.add(key, sky, it.root);
  r.render(scene, cam);
  const lum = r.domElement.toDataURL();
  r.outputColorSpace = THREE.LinearSRGBColorSpace;
  it.root.traverse((m) => {
    if (!m.isMesh) return;
    const u = m.userData, v = new THREE.Vector3(u.ramp * 8 / 255, (u.part % 32) * 8 / 255, 1);
    m.material = new THREE.ShaderMaterial({ uniforms: { v: { value: v } }, side: THREE.DoubleSide,
      vertexShader: 'void main(){gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
      fragmentShader: 'uniform vec3 v;void main(){gl_FragColor=vec4(v,1.);}' });
  });
  r.render(scene, cam);
  const id = r.domElement.toDataURL();
  r.dispose();
  return { lum, id };
}
