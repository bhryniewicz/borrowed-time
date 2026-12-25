# anim_trap_horn_crusher – Kruszarka Rogów, taśmy

Kopia źródeł `trap_horn_crusher` + pozy klatek. `bash run.sh` (ok. 20 s) → `assets/sprites/v3/roj/anim_trap_horn_crusher_{idle,work}.png`,
podgląd (`podglad.png`, `podglad.gif`) w katalogu roboczym z `run.sh`; surowe rendery (`raw/`, ok. 15 MB) skasuj po spakowaniu.

| Taśma | Klatki 240×240 | Tempo | Uwagi |
| --- | --- | --- | --- |
| `_idle` | 6, pętla | 5 kl./s | klatka 0 = sprite spoczynku co do piksela; wolny obrót, żar, proporzec |
| `_work` | 8, pętla | 10 kl./s | **`hit_frame` = 5** (od 0): róg pęka na belce, wyrzut odprysków, szczyt żaru |

- Obrót na pętlę to całkowita liczba podziałek (`TURN` w `scene.js`), nie 360°: praca – walce 80°, wieńce 77°, szprychy 60°.
  Pełne 360° w 8 klatkach (45° na klatkę przy zębach co 25,7°) wyglądałoby na obrót wstecz. Pętla przechodzi bez skoku.
- Szum powierzchni walców i wieńców przechodzi płynnie w szum obrócony o pętlę (`lam()`).
- Części nieruchome: światło, szwy i żar liczone raz (`CANON` w `pack.py`); zmienia je tylko natężenie żaru (`EYE`, `UNDER`).
  `pack.py` porównuje wszystkie pary klatek i wypisuje liczbę różnic (ma być 0).
