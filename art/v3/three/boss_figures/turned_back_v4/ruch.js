// Ruch Odwróconego: pose(taśma, chwila w klatkach, także ułamkowa) -> pola POZY dla figure.js. Dół płaszcza czyta pozę sprzed `lag` klatek.
// Natura: wszystko w odwrotnej kolejności. Obręcz i kolce ruszają pierwsze i ciągną go za plecy, tułów idzie za nimi, głowa i rąbek zostają z tyłu.
const TAU = 6.28319, S = Math.sin, sm = (x) => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }, fr = (x) => x - Math.floor(x);
export const BASE = {
  // całe ciało
  dx: 0, lift: 0, lean: 0,        // przesunięcie, uniesienie, pochylenie (stopy stoją)
  hunch: 0, breath: 0,            // garb: >0 kuli się, oddech: barki w górę i w dół
  twist: 0,                       // skręt tułowia: tkanina i barki przesuwają się w bok, dół stoi
  // głowa i kapelusz
  head: 0, headDx: 0, headDy: 0,  // obrót (rad, >0 w stronę lewą) wokół karku, przesunięcie
  // ręce: bark, łokieć, nadgarstek (rad), zgięcie i rozstaw palców; fw, fp – fala po palcach
  armL: 0, elbL: 0, wrL: 0, curlL: 0, fanL: 0, armR: 0, elbR: 0, wrR: 0, curlR: 0, fanR: 0, fw: 0, fp: 0,
  // prawa dłoń na celu: ik (waga), grab (cel = trzon kolca 0, inaczej punkt tx, ty w px ilustracji); front – ręka przed plecami
  ik: 0, grab: 1, tx: 900, ty: 150, front: 0,
  // kolec 0 w dłoni: hold (waga), hAng (kąt ostrza, rad), sz (przed plecami); smear – smuga ostrza
  hold: 0, hAng: 1.72, sz: 0, smear: 0,
  // kolce w plecach: kąt i wysunięcie każdego, obręcz: przesunięcie, obrót, skala
  sp: [0, 0, 0, 0], pull: [0, 0, 0, 0], ringDx: 0, ringDy: 0, ringRot: 0, ringK: 1,
  // tkanina: faza i siła fali, odpływ dołu, krok (>0 lewa, <0 prawa noga wypycha tył płaszcza), strzępienie
  ph: .8, amp: .05, trail: 0, step: 0, tear: 1,
  thin: 0, rip: 0, dis: 0, dim: 1, // wędrujące przerzedzenia, trafienie, rozpad od dołu, światło obręczy
  fall: 0, t: -1, blood: -99,      // śmierć: opadnięcie pustego płaszcza, chwila (kolce i obręcz lecą same); krew: chwila wytrysku
};
// n klatek, fps, pętla, klatka zdarzenia, opóźnienie materii w klatkach
export const TAPES = [{ name: 'rest', frames: 1 },
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null, lag: 4 }, { name: 'walk', frames: 24, fps: 10, loop: true, hit: null, lag: 3 },
  { name: 'attack', frames: 16, fps: 14, loop: false, hit: 9, lag: 2 }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0, lag: 1.6 }, { name: 'die', frames: 24, fps: 12, loop: false, hit: 13, lag: 1.5 }];
export const REST = ['rest', 0]; export const tape = (n) => TAPES.find((t) => t.name === n);
const L4 = (f) => [0, 1, 2, 3].map(f);
/** klucze [[klatka, pola…]]: pola przechodzą gładko do następnego klucza, w którym występują (tablice po składnikach) */
const keys = (base, K, t) => { const o = { ...base }, F = new Set(K.flatMap((k) => Object.keys(k[1]))), lp = (a, b, w) => Array.isArray(a) ? a.map((x, i) => x + (b[i] - x) * w) : a + (b - a) * w;
  for (const f of F) { let p = [0, { [f]: base[f] }], v = null; for (const k of K) { if (!(f in k[1])) continue; if (t <= k[0]) { v = lp(p[1][f], k[1][f], k[0] === p[0] ? 1 : sm((t - p[0]) / (k[0] - p[0]))); break; } p = k; } o[f] = v ?? p[1][f]; } return o; };
/** odstęp od równego marszu gry: stoi, potem jedno szarpnięcie na krok; f – opóźnienie części */
const surge = (u, f) => { const p = fr(2 * u - f); return sm((p - .14) / .42) - p; };
const loop = (name, t) => { const n = 24, u = fr(t / n), h = u * TAU, q = { ...BASE };
  if (name === 'idle') {
    const b = S(h), a = sm((u - .50) / .05) * (1 - sm((u - .70) / .22)), j = a * S(u * TAU * 11);    // a: kark nagle chce się odwrócić, drży i opada
    q.breath = .75 * b; q.hunch = .16 - .14 * S(h - .4) - .10 * a; q.lean = .10 * S(h - 1.1); q.twist = .10 * S(h - 1.6) - .22 * a; q.trail = .12 * S(h - 1.9);
    q.head = -.05 + .06 * S(h - 1.2) + .30 * a + .05 * j; q.headDx = -.10 * a; q.headDy = .05 * a;
    q.armL = .05 * S(h - 1.4) - .05 * a; q.elbL = .06 * S(h - 2.1) - .10 * a; q.wrL = .08 * S(h - 2.8); q.armR = .05 + .05 * S(h - 1.6); q.elbR = -.04 + .06 * S(h - 2.3) + .10 * a; q.wrR = .09 * S(h - 3);
    q.fw = .16 + .30 * a; q.fp = 2 * h; q.curlL = .10 + .25 * a; q.curlR = .10 + .28 * a; q.fanL = q.fanR = .25 * a;
    q.sp = L4((k) => (.030 * S(h - .9 - k * .5) + .05 * a * S(u * TAU * 9 + k * 1.7)) * (k === 3 ? -1 : 1)); q.pull = L4((k) => .08 + .10 * S(h - .5 - k * .8));
    q.ringRot = .10 * S(h - .7) - .16 * a; q.ringDx = .07 * S(h - 2.2) + .10 * a; q.ringDy = .11 * S(h - 1.3); q.ringK = 1 + .015 * S(h); q.dim = 1 - .25 * a * (.5 + .5 * S(u * TAU * 8));
    q.ph = .8 + h; q.amp = .09; q.tear = 1.02 + .03 * S(h - 2); q.thin = .08; return q; }
  // chód: duży krok i krótki, kulawy; rąbek stoi na posadzce i jest dociągany
  const big = .5 + .5 * Math.cos(h - .8), A = .75 + .45 * big, p = fr(2 * u), dip = S(TAU * (p - .12)), sg = (f) => surge(u, f) * A;
  q.dx = .15 + .75 * sg(.06); q.lean = .30 + .55 * sg(.0); q.hunch = .30 + .20 * dip * A - .10 * big; q.breath = -.30 * dip * A; q.twist = .22 * S(h - .3);
  q.trail = .75 - 1.25 * sg(.24); q.step = 1.0 * S(h + .3); q.head = .02 + .30 * sg(.26) + .05 * S(h); q.headDx = -.12 + .35 * sg(.30); q.headDy = -.06 * dip;
  q.armL = .10 * S(h - .6) + .28 * sg(.30); q.elbL = .12 * S(h - 1.3) + .30 * sg(.42); q.wrL = .35 * sg(.52); q.armR = .02 + .12 * S(h + 2.2) + .28 * sg(.32); q.elbR = -.06 + .12 * S(h + 1.5) + .30 * sg(.44); q.wrR = .36 * sg(.54);
  q.curlL = .15 + .3 * sg(.5); q.curlR = .15 - .3 * sg(.5); q.fw = .10; q.fp = h * 2;
  q.sp = L4((k) => -.16 * sg(-.10 + k * .05) - .02); q.pull = L4((k) => .10 + .20 * Math.max(-.4, sg(-.12 + k * .04)));
  q.ringDx = .30 + .55 * sg(-.16); q.ringDy = -.05 + .12 * S(TAU * (p + .1)); q.ringRot = -h / 6.28319 * 0 - .25 * sg(-.1);
  q.ph = .8 + h; q.amp = .10; q.tear = 1.05; q.thin = .12; return q; };
const MID = () => { const a = loop('idle', 0), b = loop('walk', 0), w = .5; return Object.fromEntries(Object.keys(a).map((k) => [k, Array.isArray(a[k]) ? a[k].map((x, i) => x + (b[k][i] - x) * w) : a[k] + (b[k] - a[k]) * w])); };
const back = (base, ...f) => Object.fromEntries(f.map((k) => [k, base[k]]));
export function pose(name, t) {
  if (name === 'rest') return { ...BASE };
  if (name === 'idle' || name === 'walk') return loop(name, t);
  t = Math.max(0, t); const base = MID();
  if (name === 'attack') {   // sięga za siebie, wyrywa kolec z pleców, dźga nim i wbija go sobie z powrotem
    const q = keys(base, [
      [1.5, { hunch: .45, twist: -.25, head: -.12, armR: .55, elbR: 1.3 }],
      [3.2, { ik: 1, front: 1, curlR: -.1, fanR: .5, twist: -.35, dx: base.dx - .35, lean: -.15, head: -.30, headDx: .30, headDy: -.18, hold: 0, armL: -.12, elbL: -.15, trail: .1 }],
      [3.6, { hold: 1, grab: 1, hAng: 1.72, sz: 0, curlR: 1.1, fanR: 0, hunch: .55 }],
      [4.4, { ik: 1, grab: 1, hunch: .50, sz: 0 }], [5.4, { grab: 0, tx: 915, ty: 180, hAng: 2.15, sz: 1, hunch: .25, lean: -.35, dx: base.dx - .7, armR: 2.0, elbR: 1.0, wrR: .1, head: .22, headDx: -.1, headDy: .1, ringDx: -.3, ringRot: .3 }],
      [7.2, { ik: 0, armR: 1.90, elbR: 1.05, hAng: 2.85, hunch: -.15, lean: -.75, dx: base.dx - 1.0, trail: -.5, armL: .25, elbL: .2, twist: -.45, smear: 0 }],
      [8, { armR: 1.72, elbR: .72, hAng: 1.35, lean: -.05, dx: base.dx - .45, hunch: .1, smear: 1 }],
      [9, { armR: .62, elbR: -.05, wrR: -.1, hAng: -.62, lean: .75, dx: base.dx + .40, hunch: .80, trail: 2.0, armL: -.45, elbL: -.35, twist: .35, head: -.32, headDx: .25, headDy: -.2, ringDx: .7, ringRot: -.45, smear: 1, step: -1.1 }],
      [9.9, { smear: 0, hAng: -.70, dx: base.dx + .50, hunch: .86, trail: 2.3 }], [10.7, { armR: .60, elbR: -.08, hAng: -.66, smear: 0, lean: .70, dx: base.dx + .40, hunch: .7, sz: 1, front: 1, ik: 0, twist: .2 }],
      [12.2, { ik: 1, grab: 0, tx: 895, ty: 185, armR: 2.0, elbR: 1.0, hAng: 1.85, sz: 1, hunch: .1, lean: base.lean - .1, dx: base.dx, armL: 0, elbL: 0, trail: .6, step: 0 }],
      [13, { grab: 1, hAng: 1.72, sz: 0, hold: 1, hunch: .5, front: 1, armR: 1.3, elbR: 1.0 }], [13.3, { hold: 0, ik: 1, curlR: .3 }],
      [14.9, { ...back(base, 'ik', 'front') }], [15.8, { ...back(base, 'armR', 'elbR', 'wrR', 'curlR', 'fanR', 'hunch', 'lean', 'dx', 'trail', 'twist', 'head', 'headDx', 'headDy', 'armL', 'elbL', 'ringDx', 'ringRot', 'step') }]], t);
    q.blood = t < 12 ? 4.2 : 12.8; q.t = -1; const r = (a, k) => t > a ? Math.exp(-(t - a) * .55) * S((t - a) * 2.6 + k) : 0; q.sp = L4((k) => base.sp[k] + .10 * r(4.4, k) + .13 * r(9, k)); q.pull = L4((k) => k ? base.pull[k] : base.pull[0] * (1 - sm(t / 3)) * 1);
    q.ph = base.ph + t / 16 * TAU; q.amp = .10; return q; }
  if (name === 'hit') { const f = ['dx', 'lean', 'hunch', 'head', 'headDx', 'armL', 'elbL', 'armR', 'elbR', 'curlL', 'curlR', 'fanL', 'fanR', 'rip', 'tear', 'ringDx', 'ringDy', 'ringRot', 'dim', 'trail', 'pull', 'breath'];
    const q = keys({ ...base, dx: base.dx - .35, lean: -.35, hunch: -.35, head: .32, armR: .35, elbR: .35, armL: -.30, elbL: -.3, fanL: 1, fanR: 1, rip: .55, tear: 1.35, dim: .45, ringDx: -.35, ringDy: .15, ringRot: .3, pull: [.35, .5, .45, .3] },
      [[1.2, { dx: base.dx - .75, lean: -.75, hunch: -.55, head: .50, headDx: -.2, armR: .55, elbR: .5, armL: -.45, elbL: -.45, rip: .65, tear: 1.45, ringDx: -.6, trail: -.6, dim: .3, pull: [.55, .75, .7, .5] }], [3.5, { rip: .30, hunch: .35, head: -.15, dim: .8, trail: 1.0, curlL: .6, curlR: .6 }], [7.6, back(base, ...f)]], t);
    q.blood = -.6; q.sp = L4((k) => base.sp[k] + .20 * Math.exp(-t * .42) * S(t * 1.9 + 1.2 + k * 1.3)); q.ph = base.ph - 1.4 + t / 8 * 1.4; q.amp = .10; return q; }
  // śmierć: prostuje się, kolce wylatują z pleców jeden po drugim (one go trzymały), pusty płaszcz opada, obręcz odtacza się i kładzie
  const q = keys({ ...base, hunch: -.2, lean: -.3, head: .3, fanL: .8, fanR: .8, rip: .4 }, [
    [2.5, { hunch: -.75, lean: -.55, head: .62, headDx: -.25, headDy: .12, armL: -.55, elbL: -.5, armR: .75, elbR: .55, fanL: 1.1, fanR: 1.1, curlL: -.3, curlR: -.3, rip: .15, trail: -.3, dx: base.dx - .4 }],
    [6, { hunch: -.6, lean: -.35, rip: .22, armL: -.35, armR: .45, dim: .7 }], [10, { hunch: .3, lean: .1, head: .15, headDx: 0, headDy: 0, armL: -.45, elbL: -.1, armR: .60, elbR: .1, dim: .5 }],
    [13, { armL: -1.12, elbL: -.15, wrL: .2, armR: 1.10, elbR: .05, wrR: -.15, curlL: .3, curlR: .3, head: .62, headDx: .1, headDy: -.35, trail: 0, dx: base.dx }], [14.5, { head: .74, headDy: -.10 }], [16, { head: .60, headDy: -.32, curlL: .9, curlR: .9, fanL: .2, fanR: .2, dim: .35 }], [23, { dim: .1, curlL: 1.1, curlR: 1.1 }]], t);
  q.fall = Math.min(1, Math.max(0, (t - 5) / 8)) ** 1.9; if (t > 13) q.fall = 1 - .05 * Math.exp(-(t - 13) * .9) * S((t - 13) * 2); q.dis = t < 18 ? .75 * Math.max(0, t - 15.5) / 2.5 : .75 + .09 * (t - 18); q.t = t; q.blood = 0; q.ph = base.ph + t / 24 * TAU; q.amp = .10 * (1 - q.fall) + .02; q.tear = base.tear + .15 * sm(t / 8);
  q.sp = L4((k) => base.sp[k] + .09 * S(t * 2.4 + k) * (1 - sm((t - 3) / 3))); q.pull = L4((k) => .1 + .35 * sm((t - k * .6) / 3)); return q; }
