# anim_trap_penance_clock – taśmy Zegara Pokuty

```
export THREE_DIR=<…>/node_modules/three                 # Playwright globalny
node render.mjs <raw>                                   # 14 klatek x {id,lit,glow}, ok. 4 MB – skasuj po spakowaniu
python3 pack.py <raw> <katalog podglądu> <kadr_gry.png> # taśmy + podglad.png + podglad.gif
```

Kopia źródeł `trap_penance_clock`; pozy klatek w `poses.json`. Klatka 240x240, kadr i kotwica jak sprite spoczynku.

- `anim_trap_penance_clock_idle.png` – 6 klatek (proponowane 6 kl./s): wolne wahadło, wskazówka rusza i cofa się, żar, proporzec.
  Klatka 0 = `trap_penance_clock.png` poza ciemniejszą tarczą.
- `anim_trap_penance_clock_work.png` – 8 klatek (10 kl./s): wahadło lewo–środek–prawo, przekładnie, wskazówka co 90 st.,
  ładunek szkła. **`hit_frame = 6`** (od zera): prawe wychylenie, pełne łuki, biała kula cewki.
- Przekładnie: zęby idą w pętli o 3 podziałki, szprychy o jedną – dzięki temu pętla się domyka bez pełnego obrotu.
- Klatki 5–7 pracy: odblask łuków na cewce i hełmie (jedyna celowa zmiana na częściach nieruchomych poza cieniami ruchomych).
