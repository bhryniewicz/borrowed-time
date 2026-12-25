# Projektor Sigili v2 (rodzina Tesla) – wersja pod 120 px

```
export THREE_DIR=<…>/node_modules/three      # Playwright globalny
node render.mjs /tmp/raw                      # 14 póz z poses.json; surowe rendery skasować po spakowaniu
python3 pack.py /tmp/raw [katalog podglądu]   # sprite, taśmy, podglad.png, podglad.gif, kontrola różnic
```

| Plik (`assets/sprites/v3/roj/`) | Klatki | Ruch |
| --- | --- | --- |
| `trap_v2_sigil_projector.png` | 1 | = klatka 0 obu taśm |
| `trap_v2_sigil_projector_idle.png` | 6 × 240×240 | koło 15°/kl., Tuba ±2,4°, proporzec, żar latarni, mała iskra cewki (kl. 2–3) |
| `trap_v2_sigil_projector_work.png` | 8 × 240×240 | koło i pierścień sigila 22,5°/kl., ładowanie, odrzut Tuby, snop, łuki `volt`, manometr do czerwonego pola |

**`hit_frame` = 4** (od 0), tempo robocze 10 kl./s. Kotwica jak w v1: środek dołu, spód bryły w y = 231.
Koło (4 szprychy) i pierścień (4 wycięcia) mają symetrię 90°, krok ≤ 1/4 podziałki – nie cofają się, pętle się domykają.
Każde światło zależy tylko od pozy, dlatego praca 0 = spoczynek 0. `volt` tylko na cewce i łukach; sigil i snop w `grace`.
