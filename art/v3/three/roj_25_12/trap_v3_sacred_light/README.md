# trap_v3_sacred_light – Generator Światła Sakralnego, kolory wg decyzji z 25.12.2026

Kopia `anim_trap_sacred_light` – ta sama bryła, kadr 240×240, kotwica i klatki; zmienione tylko mapowanie kolorów w `pack.py`.
Mosiądz → jasna stal; szkło, łuki, poświata i brzeg wiązki → `volt` #559fe8 / `volt-dark` #275290, rdzeń `bone`; proporzec bordo i lampka żaru bez zmian.

| Plik | Klatki | Uwagi |
| --- | --- | --- |
| `trap_v3_sacred_light.png` | 1 | = klatka 0 spoczynku |
| `trap_v3_sacred_light_idle.png` | 6, pętla | 5–6 kl./s |
| `trap_v3_sacred_light_work.png` | 8, pętla | 10 kl./s, **`hit_frame = 5`** (od 0) |

```
THREE_DIR=<…>/node_modules/three node render.mjs <surowe>
python3 pack.py <surowe> ../../../../../assets/sprites/v3/roj [katalog podglądu]
python3 check.py
```
