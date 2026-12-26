# ability_horn_crusher – PRASA PANCERNA (umiejętność Kruszarki Rogów)

`bash run.sh` (ok. 1 min) → `assets/sprites/v3/roj/ability_horn_crusher_{cast,press,cracks}.png` + podgląd w katalogu roboczym.
`scene.js` – bryły three.js (przebiegi id i światło), `pack.py` – kratka 2 px, tony z tokenów, kontur `void-deep`.

| Taśma | Klatka | Klatki, tempo | hit_frame | Kotwica | Miejsce |
| --- | --- | --- | --- | --- | --- |
| `press` | 288×176 | 11, 14 kl./s, bez pętli | 4 (zwarcie, 0,29 s) | [144, 88] | pierś celu, `over` |
| `cracks` | 48×68 | 8, 8 kl./s, pętla | 0 | [24, 34] | pierś celu do końca `brittle`, `over`; start razem z hit `press` |
| `cast` | 240×144 | 8, 14 kl./s, bez pętli | 2 | [120, 134] | stopy pułapki, `over` |

Szczęki przesuwają się o całe komórki; kl. 5–6 to zgrzyt (szczęki o komórkę w pionie w przeciwne strony).
Obrys `cracks` jest stały we wszystkich klatkach, zmienia się tylko barwa żaru. „Ogranicz ruch”: press 4, cast 2, cracks 0.
