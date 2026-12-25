// Bryły złapane ze sceny pułapki -> bufory rysunku: numer ściany, głębokość, normalna, numer bryły.
import * as THREE from '/three/build/three.module.js';
const VS = `attribute vec3 tag; attribute vec3 nor; flat out vec3 t; out vec3 n;
  void main(){ t = tag; n = (viewMatrix * vec4(nor, 0.)).xyz; gl_Position = projectionMatrix * viewMatrix * vec4(position, 1.); }`;
const FS = [
  'float d = floor(gl_FragCoord.z*65535.); gl_FragColor = vec4(mod(t.x,256.), floor(t.x/256.), mod(d,256.), floor(d/256.))/255.;',
  'vec3 k = normalize(n); if (k.z<0.) k=-k; gl_FragColor = vec4(k*.5+.5, 1.);',
  'gl_FragColor = vec4(mod(t.y,256.), floor(t.y/256.), 0., 255.)/255.;'].map((s) => `flat in vec3 t; in vec3 n; void main(){ ${s} }`);

/** Dzieli bryłę na powierzchnie: trójkąty o wspólnej krawędzi i kącie < crease należą do jednej. Zwraca numery i normalne wygładzone w obrębie powierzchni. */
function surfaces(p, crease) {
  const nt = p.length / 9, fn = [], par = [...Array(nt).keys()], edges = new Map(), cs = Math.cos(crease);
  const find = (i) => { while (par[i] !== i) i = par[i] = par[par[i]]; return i; };
  const key = (i) => [0, 1, 2].map((k) => Math.round(p[i * 3 + k] * 50)).join();
  const a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3(), keys = [];
  for (let t = 0; t < nt; t++) {
    a.fromArray(p, t * 9); b.fromArray(p, t * 9 + 3); c.fromArray(p, t * 9 + 6);
    fn.push(b.sub(a).cross(c.sub(a)).clone());
    keys.push([0, 1, 2].map((k) => key(t * 3 + k)));
  }
  const unit = fn.map((v) => v.clone().normalize());
  for (let t = 0; t < nt; t++) {
    if (fn[t].lengthSq() < 1e-12) continue;
    for (let k = 0; k < 3; k++) {
      const [u, v] = [keys[t][k], keys[t][(k + 1) % 3]], e = u < v ? u + '|' + v : v + '|' + u;
      if (!edges.has(e)) edges.set(e, []);
      for (const o of edges.get(e)) if (Math.abs(unit[o].dot(unit[t])) > cs) par[find(o)] = find(t);
      edges.get(e).push(t);
    }
  }
  const sum = new Map(), nor = new Float32Array(p.length);
  const each = (f) => { for (let t = 0; t < nt; t++) for (let k = 0; k < 3; k++) f(t, k, find(t) + '/' + keys[t][k]); };
  each((t, k, q) => { if (!sum.has(q)) sum.set(q, new THREE.Vector3()); sum.get(q).add(fn[t]); });
  each((t, k, q) => { sum.get(q).clone().normalize().toArray(nor, t * 9 + k * 3); });
  return { id: [...Array(nt).keys()].map(find), nor };
}

let r;
function shot(meshes, cam, W, H, mode) {
  r ??= new THREE.WebGLRenderer({ antialias: false });
  const rt = new THREE.WebGLRenderTarget(W, H, { minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter }), sc = new THREE.Scene();
  const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: VS, fragmentShader: FS[mode] });
  for (const g of meshes) { const q = new THREE.Mesh(g, m); q.frustumCulled = false; sc.add(q); }
  r.setClearColor(0, 0); r.setRenderTarget(rt); r.clear(); r.render(sc, cam);
  const px = new Uint8Array(W * H * 4); r.readRenderTargetPixels(rt, 0, 0, W, H, px); rt.dispose();
  return Array.from(px);
}

const call = { cleansing_furnace: () => api.render('idle'), curse_splitter: () => shoot('idle'), seal_generator: () => shoot('idle'), exorcism_bell: () => shoot('idle'),
  soul_separator: () => window.render(false), resonance_cage: () => shoot(false), fear_condenser: () => shoot() };
/** view = [obrót, pochylenie] w stopniach; tiny = najmniejsza bryła w px rysunku (mniejsze nity i śruby pomijamy). */
window.draw = async (kind, W, H, view, tiny) => {
  const mod = await import(`/trap/${kind}/scene.js`);
  if (!window.grab) {
    if (mod.make) window.api = mod.make(); else if (!window.api && mod.render) window.api = mod;
    (call[kind] || (() => api.render(0)))();
  }
  const { cam: old, parts } = grab, [az, el] = view.map((v) => v * Math.PI / 180);
  const cam = new THREE.OrthographicCamera(-1, 1, 1, -1, 1, 600);
  cam.position.set(Math.sin(az) * Math.cos(el), Math.sin(el), Math.cos(az) * Math.cos(el)).multiplyScalar(300);
  cam.lookAt(0, 0, 0); cam.updateMatrixWorld();
  const v = new THREE.Vector3(), all = new THREE.Box3(), boxes = parts.map((p) => {
    const b = new THREE.Box3();
    for (let i = 0; i < p.length; i += 3) b.expandByPoint(v.fromArray(p, i).applyMatrix4(cam.matrixWorldInverse));
    all.union(b); return b;
  });
  const s = Math.max((all.max.x - all.min.x) / (W - 4), (all.max.y - all.min.y) / (H - 4));
  let next = 1;
  const geos = parts.map((p, i) => {
    const { id, nor } = surfaces(p, 0.62), num = new Map(), tag = new Float32Array(p.length), g = new THREE.BufferGeometry();
    id.forEach((q, t) => { if (!num.has(q)) num.set(q, next++); for (let k = 0; k < 3; k++) tag.set([num.get(q), i + 1, 0], t * 9 + k * 3); });
    g.setAttribute('position', new THREE.BufferAttribute(p, 3)); g.setAttribute('nor', new THREE.BufferAttribute(nor, 3)); g.setAttribute('tag', new THREE.BufferAttribute(tag, 3));
    return g;
  });
  const big = geos.filter((_, i) => { const d = boxes[i].getSize(new THREE.Vector3()); return Math.max(d.x, d.y) / s >= tiny; });
  const cx = (all.max.x + all.min.x) / 2, by = all.min.y - 2 * s;
  Object.assign(cam, { left: cx - W * s / 2, right: cx + W * s / 2, bottom: by, top: by + H * s }); cam.updateProjectionMatrix();
  console.log(kind, 'brył', parts.length, 'rysowanych', big.length, 'powierzchni', next, 'skala', s.toFixed(3));
  return { id: shot(big, cam, W, H, 0), nrm: shot(big, cam, W, H, 1), part: shot(big, cam, W, H, 2), front: shot(geos, old, 120, 120, 2) };
};
window.ready = true;
