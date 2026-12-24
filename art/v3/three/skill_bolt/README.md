# „Burza” – wyładowania z three.js

three.js jest tu tylko aparatem poza grą (zasada jak w `../controller/`). Gra dostaje PNG z samą jasnością (1 kanał,
gamma 2), a barwę nadaje `shaders/skill_bolt.gdshader` z tokenów `Pal`.

- `kit.js` – łamany kanał z odnogami (ziarno → zawsze ten sam), rysowanie w HDR, poświata z 7 poziomów rozmycia.
- `sets.js` – zestawy: `bolt0…3` (piorun, 12 klatek), `hit0…2` (uderzenie i iskry, 14), `arc`, `jump` (przeskoki),
  `crawl` (wyładowanie z automatu przez pole, 12), `scorch` (4 osmalenia).

1. `THREE_DIR=<pakiet three 0.188> node render.mjs bolt0,bolt1,bolt2,bolt3,hit0,hit1,hit2,arc,jump,crawl,scorch --out=<k>`
   (ok. 2 min na procesorze)
2. z katalogu repo: `python3 art/v3/three/skill_bolt/pack.py <k>`, potem `godot --headless --import`

W grze: `scripts/ui/reel_skill_fx.gd`, `reel_skill_storm.gd`, `reel_skill_tape.gd`; sonda
`tests/scenes/reel_skill_probe.tscn`. Różnice względem ramy: `reel_skill_storm_show.gd`. Liczby klatek i kotwice – wpisy `skill_bolt_*` w `data/assets.json`.
