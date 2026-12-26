# ability_seal_generator – ŚCIANA PIECZĘCI (umiejętność Generatora pieczęci)

`bash run.sh` (ok. 1 min) → `assets/sprites/v3/roj/ability_seal_generator_{rise,wall,shatter}.png` + podgląd i `fx_fragment.json` w katalogu roboczym.
`scene.js` – bryły three.js (przebiegi id i światło), `pack.py` – kratka 2 px, tony z tokenów, kontur `void-deep`.
Taśma = JEDNA płyta; ścianę układa się z płyt co **40 px** (rygle stykają się na brzegach), kotwica = podstawa płyty.

| Taśma | Klatka | Klatki, tempo | hit_frame | Kotwica | Warstwa |
| --- | --- | --- | --- | --- | --- |
| `rise` | 64×104 | 8, 14 kl./s, bez pętli | 3 (cała płyta stoi, 0,21 s); kl. 5–6 rygle i zapłon pieczęci; kl. 7 = `wall` 0 | [32, 94] | `under` |
| `wall` | 64×104 | 12 = 3 stopnie × 4 kl. pętli, 6 kl./s | 0 | [32, 94] | `under` |
| `shatter` | 144×208 | 10, 14 kl./s, bez pętli | 4 (odłamki na piersi stworów, 0,29 s) | [72, 198] | `over` |

`wall`: kl. 0–3 cała, 4–7 porysowana, 8–11 pęknięta z gasnącą pieczęcią. Nie puszczać jako jednej pętli 0–11:
klatka = `stopień * 4 + int(t * 6) % 4` (rysować regionem w `paint()`), stopień z `hp_part()` (> 0,66 / > 0,33 / reszta).
`shatter`: co drugą–trzecią płytę puścić z `flip`, start opóźniony 0,0008 s na px od generatora.
„Ogranicz ruch”: rise 7, wall pierwsza klatka stopnia, shatter 3.
