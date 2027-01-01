#!/usr/bin/env python3
"""Kości i pozy wszystkich stworów z fali → <id>/pozy.json. URUCHOMIONE RAZ (1.01.2027), przed podmianą grafik; nie powtarzaj:
czyta stary sprite, a po podmianie jego obrys już nie jest układem współrzędnych lalki. Niczego w grze nie zapisuje.
Pozy liczy stary generator (art/anim_v3/src/creature_states.py: gait, attack_poses, hit_poses, die_poses), więc ruch, zwrot
i tempo stóp zostają co do piksela. pozy.json:
  sprite [szer., wys.], obrys [x0, y0, x1, y1] sprite'a, wh – rozmiar obrysu = układ współrzędnych bryły (px, lewy górny róg = 0,0);
  stawy {część: [[x, y] …]}, punkty {pelvis, chest, neck}; klatki {taśma: [{część: [macierz 2×3 na kość]}]}."""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../../../..')
sys.path.insert(0, ROOT + '/art/anim_v3/src')
import numpy as np                # noqa: E402
import creature_states as cs      # noqa: E402
import victim_idle as vi          # noqa: E402

D = json.load(open(ROOT + '/art/anim_v3/creature_states.json'))['chars']
ruch_stania = {c['id']: c for c in json.load(open(ROOT + '/art/anim_v3/victim_idle.json'))['chars']}
for kind in 'light medium heavy contrite hardened timebomb'.split():
    f = f'{HERE}/../{kind}/pozy.json'
    if os.path.exists(f) and '--jeszcze-raz' not in sys.argv:
        print('jest już', f)
        continue
    cid = 'victim_' + kind
    r = cs.Rig(cid, D[cid])
    zlap = {}

    def warp(tex, ms, js, W, H, org, soft):
        k = next(k for k, v in r.tex.items() if v is tex)
        zlap[k] = [np.round(m, 4).tolist() for m in ms]
        return np.zeros((8, 8, 4), np.float32)

    cs.warp = warp

    def kosci(p):
        zlap.clear()
        cs.render(r, p, 4, 4)
        return dict(zlap)

    n = int(r.walk.get('frames', 8))
    die = cs.die_poses(r)
    if kind == 'timebomb':
        die = die[:4] + [{**die[4], 'armN': [-34, -14, 0]}] * 5
    kl = {'walk': [kosci(cs.gait(r, k / n)) for k in range(n)], 'attack': [kosci(p) for p in cs.attack_poses(r)],
          'hit': [kosci(p) for p in cs.hit_poses(r)], 'die': [kosci(p) for p in die]}
    # stanie: dotychczasowy oddech (victim_idle.json) jako kości – stopy i biodra stoją, tułów, głowa i ręce jadą w górę
    c, a0 = ruch_stania.get(cid, {}), kosci({})
    prof = c.get('profile', [0, .5, 1, 1, .5, 0, 0, .5, 1, 1, .5, 0])
    amp, st = float(c.get('amp', 3)), []
    for k, v in enumerate(prof):
        up, e = [[1, 0, 0], [0, 1, -amp * v]], {}
        w = np.sin(2 * np.pi * k / len(prof))
        for part, ms in a0.items():
            js = r.j.get(part, [])
            if part in ('legN', 'legF'):
                e[part] = [[[1, 0, 0], [0, 1, 0]]] * len(ms)
            elif part == 'torso':
                e[part] = [[[1, 0, 0], [0, 1, 0]], up] if len(ms) > 1 else [up]
            elif part in ('cloth', 'tail'):
                e[part] = np.round(cs.chain(cs.mat(), js, [1.2 * w, 2.0 * w][:len(ms)]), 4).tolist()
            elif part in ('wingN', 'wingF'):
                s = (1 - np.cos(2 * np.pi * k / len(prof))) / 2 * (1 if part == 'wingN' else -1)
                e[part] = np.round(cs.chain(np.array(up, float), js, [2.2 * s, 2.6 * s]), 4).tolist()
            else:
                e[part] = [up] * len(ms)
        st.append(e)
    kl = {'idle': st, **kl}
    im = __import__('PIL.Image').Image.open(ROOT + '/' + vi.man_entry(cid)['file'])
    os.makedirs(os.path.dirname(f), exist_ok=True)
    tol = lambda p: [round(float(x), 2) for x in p]
    json.dump({'sprite': list(im.size), 'obrys': list(r.bb), 'wh': [r.w, r.h], 'stawy': {k: [tol(p) for p in v] for k, v in r.j.items() if v},
               'punkty': {'pelvis': tol(r.pelvis), 'chest': tol(r.chest), 'neck': tol(r.neck)}, 'miekko': {'torso': .16, 'wingN': .3, 'wingF': .3, 'inne': .07},
               'seed': r.d['seed'], 'klatki': kl}, open(f, 'w'), ensure_ascii=False)
    print(f, {k: len(v) for k, v in kl.items()}, list(kl['idle'][0]), r.w, r.h)
