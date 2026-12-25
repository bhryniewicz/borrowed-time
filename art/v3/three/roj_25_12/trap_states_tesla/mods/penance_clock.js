const LIST = () => meshes.slice();
const is = (...n) => (c, m) => n.some((k) => M[k] === m.userData.mat);
const hat = () => W(-15, 15, 98, 128), redHand = () => W(-22, 22, 60, 100, (c, m) => is('red')(c, m) && c.z > 15);
const big = () => W(-37, -33, 61, 65, (c) => c.z > 2), small = () => W(-45, -41, 38, 42, (c) => c.z > 4), pipe = () => W(24, 41, 60, 85, (c, m) => m.geometry.type === 'TubeGeometry');
const banner = () => W(-62, -40, 76, 100), insul = (s) => W(s * 19 - 2, s * 19 + 2, 96, 112, (c) => c.z > 3);
if (STATE === 'damaged') {
  move(hat().filter((m) => cen(m).y > 102), [11, 101, 0], [0, 0, -.2], [1, 0, 0]);
  drop(insul(1), [33, 15.5, 18], [0, 0, 1.3]);
  move(big(), [-35, 63, 2], [0, .35, .3], [-3, -7, 6]);
  move(redHand(), [0, CY, 17], [0, 0, -2.25]);
  move(W(-14, 14, 25, 50, (c) => c.z > 3.5 && Math.abs(c.x) < 4), [0, 57, 5], [0, 0, .34]);
  move(banner(), [-24, 93, 0], [0, 0, .14]);
  for (const [x, y, z, s] of [[-14, 9, 27, 4], [36, 2, 34, 5]]) shard('stone', [x, y, z], s);
}
if (STATE === 'broken') {
  drop(hat().filter((m) => cen(m).y > 102), [35, 12, 34], [0, 0, -1.85]);
  drop(insul(1), [9, 16, 26], [0, 0, 1.4]); const l = insul(-1); hide(l.slice(2));
  drop(big(), [-49, 15, 26], [-.3, .3, .3]); drop(small(), [-24, 9.5, 34], [-.9, 0, .2]);
  drop(redHand(), [-6, 14, 27], [-.4, 0, -1.1]);
  drop(W(-6, 6, 25, 50, (c) => c.z > 3.5), [-3, 28, 12], [0, 0, 1.0]);
  hide(W(-2, 2, 18, 20, is('glow')));
  hide(W(39, 41, 41, 43)); W(33, 47, 41, 43).forEach((o, i) => move([o], [cen(o).x, 30, cen(o).z], [0, 0, [.35, -.3, .12][i % 3]]));
  hide(pipe()); wire([[24, 82, -4], [34, 83.5, -4], [38, 80, -2], [38.5, 74, 0]], 2.6, 'iron');
  drop(W(39, 41, 56, 58), [47, 3, 26], [.4, 0, .5]);
  // tarcza: odpadła prawa-dolna część, widać mechanizm
  hide(W(-1, 1, 74, 76, is('bone'))); hide(W(3, 20, 54, 80, (c, m) => c.z > 14 && c.z < 16.5 && m.userData.mat === M.ink)); hide(W(-1, 2, 55, 63, is('ink')));
  hide(W(-1, 1, 74, 76, is('ring')));
  put(new X.CylinderGeometry(21, 21, 3, 40, 1, false, 1.75, 4.1), 'bone', [0, CY, 13.2], [Math.PI / 2, 0, 0]);
  disc(20.8, 1, 'recess', 0, CY, 13.2); gear(9.5, 10, 1, 'copper', 8, CY - 6, 13.4, .2, 4);
  move(W(-27, 27, 52, 102, (c) => c.z > -3), [-20, 56, 0], [0, 0, .13], [0, -1, 0]);
  move(banner(), [-24, 93, 0], [0, 0, .62], [0, 0, 2]);
  for (const [x, y, z, s] of [[42, 31, 3, 5], [18, 15, 23, 5], [26, 9, 27, 4], [55, 2, 18, 5]]) shard('bone', [x, y, z], s);
  for (const [x, y, z, s] of [[-37, 2, 38, 5], [4, 3, 34, 5]]) shard('stone', [x, y, z], s);
}
