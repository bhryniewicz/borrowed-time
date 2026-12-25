# anim_trap_sacred_light – animacje Generatora Światła Sakralnego

Kopia źródeł `trap_sacred_light` rozszerzona o fazy ruchu. Klatka 240×240 (kratka 120×120, piksel ×2), kadr i kotwica jak w sprite spoczynku.

| Taśma | Klatki | Tempo | Uwagi |
| --- | --- | --- | --- |
| `anim_trap_sacred_light_idle.png` | 6, pętla | 5–6 kl./s | klatka 0 = `trap_sacred_light.png` (piksel w piksel) |
| `anim_trap_sacred_light_work.png` | 8, pętla | 10 kl./s | **`hit_frame = 5`** (liczone od 0) – błysk wylotu wiązki |

Praca: 0–1 iskry i żar czaszy, 2 czasza, 3 soczewka 1, 4 soczewka 2 i wylot, 5 błysk, 6–7 wiązka gaśnie.
Korona: spoczynek 1 podziałka (40°) na pętlę, praca 3 podziałki (120°). Lustro składa się przed pustym miejscem przy szyi i rozkłada za nim.

```
THREE_DIR=<…>/node_modules/three node render.mjs <surowe>
python3 pack.py <surowe> ../../../../../assets/sprites/v3/roj [katalog podglądu]
```

`pack.py` bierze normalne, głębokość i cienie części nieruchomych zawsze z klatki spoczynku, więc nie migoczą;
na końcu sam sprawdza zgodność klatki 0 i zmiany poza maską ruchu (ma być 0; błysk w klatkach 5–6 rozjaśnia też metal).
