// Fizyka fontanny: małe monety wylatują spod wielkiej i spadają w stos wokół niej.
import { T, G as GG, FLOOR, R, HH, big } from './motion.js';
export const END = T.end, G = GG, COUNT = 90, r = 0.255, hh = 0.034;
const h = (i, k) => { const v = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return v - Math.floor(v); };
const quat = (yaw, roll, lean) => {  // oś monety (y walca) → z, potem lean (x), roll (z), yaw (y)
  const mul = (a, b) => [a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1], a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0], a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3], a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2]];
  const ax = (i, a) => { const q = [0, 0, 0, Math.cos(a / 2)]; q[i] = Math.sin(a / 2); return q; };
  const q = mul(mul(mul(ax(1, yaw), ax(2, roll)), ax(0, lean)), ax(0, Math.PI / 2));
  return { x: q[0], y: q[1], z: q[2], w: q[3] };
};
export function build(world, P) {
  world.integrationParameters.normalizedMaxCorrectiveVelocity = 2.5;  // nakładające się monety rozsuwają się łagodnie
  // posadzka lekko wklęsła: monety nie uciekają poza kadr
  world.createCollider(P.ColliderDesc.cuboid(6, 0.5, 6).setTranslation(0, FLOOR - 0.5, 0).setFriction(0.9).setRestitution(0.25));
  for (let i = 0; i < 20; i++) {
    const a = i / 20 * 6.2832, s = Math.sin(a), c = Math.cos(a), t = -0.45, y = [Math.sin(a / 2), Math.cos(a / 2)], x = [Math.sin(t / 2), Math.cos(t / 2)];
    world.createCollider(P.ColliderDesc.cuboid(0.7, 0.5, 1.6).setTranslation(s * 1.62, FLOOR - 0.10, c * 1.42).setRotation({ x: y[1] * x[0], y: y[0] * x[1], z: -y[0] * x[0], w: y[1] * x[1] }).setFriction(1).setRestitution(0.1));
  }
  const k = world.createRigidBody(P.RigidBodyDesc.kinematicPositionBased().setTranslation(0, 9, 0));
  const kc = world.createCollider(P.ColliderDesc.cylinder(HH, R).setFriction(0.3).setRestitution(0.2), k);
  kc.setCollisionGroups(0);
  const bodies = [];
  for (let i = 0; i < COUNT; i++) {
    const early = i < 9, u = early ? 0 : (i - 9) / (COUNT - 9);
    const born = early ? T.drop + 0.004 * i : T.hit - 0.03 + 0.52 * u ** 1.1, a = h(i, 1) * 6.2832, vy = early ? 3 + 3 * h(i, 3) : (7 + 5 * h(i, 3)) * (1 - 0.38 * u);
    const spread = (early ? 0.9 + 0.4 * h(i, 2) : 0.15 + 1.05 * h(i, 2) ** 0.7) * GG / 2 / vy;  // cel lądowania ÷ czas lotu
    const body = world.createRigidBody(P.RigidBodyDesc.dynamic().setTranslation(Math.cos(a) * 0.22, FLOOR + 0.12 + 0.25 * h(i, 5), Math.sin(a) * 0.22)
      .setLinvel(Math.cos(a) * spread * 1.15, vy, Math.sin(a) * spread * 0.8).setAngvel({ x: (h(i, 6) - 0.5) * 34, y: (h(i, 7) - 0.5) * 12, z: (h(i, 8) - 0.5) * 34 }).setAngularDamping(0.5).setCcdEnabled(true)
      .setRotation((() => { const q = [h(i, 11) - 0.5, h(i, 12) - 0.5, h(i, 13) - 0.5, h(i, 14) - 0.5], n = Math.hypot(...q); return { x: q[0] / n, y: q[1] / n, z: q[2] / n, w: q[3] / n }; })()));
    const c = world.createCollider(P.ColliderDesc.roundCylinder(hh - 0.01, r - 0.01, 0.01).setFriction(0.55).setRestitution(0.28).setDensity(8), body);
    bodies.push({ body, born, c });
  }
  const ALL = 0xffffffff, FLIGHT = (0x0002 << 16) | 0x0001;
  for (const b of bodies) b.c.setCollisionGroups(FLIGHT);
  return { bodies, before: (t) => {
    const p = big(t);
    k.setNextKinematicTranslation({ x: p.x, y: p.y, z: 0 }); k.setNextKinematicRotation(quat(0, p.roll, p.lean));
    if (t > T.land - 0.12) { kc.setCollisionGroups(ALL); kc.setRadius(R * Math.min(1, 0.35 + (t - T.land + 0.12) * 2.6)); }
    for (const b of bodies) if (b.on && !b.solid && t > b.born + 0.25 && b.body.linvel().y < -1) { b.solid = true; b.c.setCollisionGroups(ALL); }  // w górę lecą przez siebie
    if (t > T.land + 0.2) for (const b of bodies) if (b.on) { b.body.setLinearDamping(1.2); b.body.setAngularDamping(3); }
  } };
}
