// Fizyka sterty: dziewięć kół zaworów spada jedno na drugie; dziesiąte, największe (ruch z motion.js) rozpycha je na szczycie.
import { T, G as GG, FLOOR, R, Z, big } from './motion.js';
export const END = T.end, G = GG, COUNT = 9, SIZE = [0.60, 0.55, 0.62, 0.52, 0.58, 0.50, 0.56, 0.52, 0.48];
const h = (i, k) => { const v = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return v - Math.floor(v); };
const X = [-0.25, 0.55, -0.65, 0.20, 0.75, -0.40, 0.45, -0.75, 0.10];
export function build(world, P) {
  const solid = (hx, hy, hz, x, y, z, f = 0.8, e = 0.35) => world.createCollider(P.ColliderDesc.cuboid(hx, hy, hz).setTranslation(x, y, z).setFriction(f).setRestitution(e));
  solid(6, 0.5, 6, 0, FLOOR - 0.5, 0);
  solid(0.2, 0.35, 3, -1.75, FLOOR + 0.35, 0); solid(0.2, 0.35, 3, 1.75, FLOOR + 0.35, 0); solid(3, 0.6, 0.2, 0, FLOOR + 0.6, -1.2); solid(3, 0.35, 0.2, 0, FLOOR + 0.35, 1.15);  // niskie progi
  const k = world.createRigidBody(P.RigidBodyDesc.kinematicPositionBased().setTranslation(0, 9, Z)), s = Math.SQRT1_2;
  world.createCollider(P.ColliderDesc.cylinder(0.13, R).setRotation({ x: s, y: 0, z: 0, w: s }).setFriction(0.1).setRestitution(0.3), k);
  const bodies = [];
  for (let i = 0; i < COUNT; i++) {
    const S = SIZE[i], q = [0.6 * (h(i, 11) - 0.5) + 0.35, 0.6 * (h(i, 12) - 0.5), 0.7 * (h(i, 13) - 0.5), 0.8], n = Math.hypot(...q);
    const body = world.createRigidBody(P.RigidBodyDesc.dynamic().setTranslation(X[i], 3.1, (h(i, 2) - 0.5) * 0.7).setLinvel(-X[i] * 0.5, -6.5, 0).setAngvel({ x: (h(i, 6) - 0.5) * 9, y: (h(i, 7) - 0.5) * 6, z: (h(i, 8) - 0.5) * 11 })
      .setRotation({ x: q[0] / n, y: q[1] / n, z: q[2] / n, w: q[3] / n }).setAngularDamping(0.4).setCcdEnabled(true));
    const col = (d) => world.createCollider(d.setFriction(0.5).setRestitution(0.34).setDensity(6), body), M = 12, rr = 0.80 * S, half = Math.PI * rr / M;
    for (let j = 0; j < M; j++) { const a = (j + 0.5) / M * 6.2832; col(P.ColliderDesc.capsule(half, 0.155 * S).setTranslation(Math.cos(a) * rr, Math.sin(a) * rr, 0).setRotation({ x: 0, y: 0, z: Math.sin(a / 2), w: Math.cos(a / 2) })); }
    col(P.ColliderDesc.capsule(rr, 0.08 * S)); col(P.ColliderDesc.capsule(rr, 0.08 * S).setRotation({ x: 0, y: 0, z: s, w: s }));
    col(P.ColliderDesc.cylinder(0.16 * S, 0.28 * S).setRotation({ x: s, y: 0, z: 0, w: s }));
    bodies.push({ body, born: i * 0.095 });
  }
  return { bodies, before: (t) => {
    const p = big(t);
    k.setNextKinematicTranslation({ x: p.x, y: p.y, z: Z }); k.setNextKinematicRotation({ x: Math.sin(p.lean / 2), y: 0, z: 0, w: Math.cos(p.lean / 2) });
    if (t > T.hit + 0.5) for (const b of bodies) { b.body.setLinearDamping(1.5); b.body.setAngularDamping(4); }
  } };
}
