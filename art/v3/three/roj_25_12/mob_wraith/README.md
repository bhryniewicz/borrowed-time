# mob_wraith – zjawa z ektoplazmy (stwór hordy)

three.js poza grą → Playwright → `pack.py` → PNG. Klatka 160×160 (kratka 80×80 ×2), kotwica: środek dołu, zwrócona w prawo.

`THREE_DIR=<node_modules/three> sh run.sh <katalog roboczy> <kadr gry.png>` – render, taśmy, podgląd; surowe przebiegi są kasowane.

| Plik (`assets/sprites/v3/roj/`) | Klatki | Uwagi |
| --- | --- | --- |
| `mob_wraith.png` | 1 | = klatka 0 `idle` |
| `mob_wraith_idle.png` | 6, pętla | unoszenie, fala ogona |
| `mob_wraith_walk.png` | 8, pętla | pochylenie, wymach rąk |
| `mob_wraith_hit.png` | 4, raz | klatka 0 = błysk i odrzut |
| `mob_wraith_die.png` | 8, raz | ektoplazma się rozwiewa, obroża spada (na posadzce od klatki 4) |

Ogon ma płynną alfę (bez progu); poświata i odblask na posadzce są w klatce. `scene.js` – bryła i pozy, `pack.py` – tony, alfa, kontur, dym.
