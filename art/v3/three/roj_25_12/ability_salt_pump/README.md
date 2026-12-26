# ability_salt_pump – SOLNY ODRZUT (Pompa Solna)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/ability_salt_pump_{cast,wave,crust}.png` + podglądy w katalogu roboczym.

| Taśma | Klatka | Klatki · kl./s | `hit_frame` | Kotwica | Warstwa | Gdzie |
| --- | --- | --- | --- | --- | --- | --- |
| `cast` | 240×160 | 8 · 14 | 2 | (120, 68) = `muzzle` pompy | over | przy pompie: strumień z dyszy, pierścień soli po posadzce |
| `wave` | 384×128 | 10 · 14 | 3 | (0, 80) = lewa krawędź, linia stóp stworów | over | kafelek w x: co 384 px przez całą salę, start 2 klatki (0,14 s) po `cast`; sama jedzie w górę o ok. 40 px |
| `crust` | 384×64 | 8 · 3 | 2 | (0, 32) = linia stóp | under | kafelek w x: nalot, start razem z uderzeniem fali; 2,7 s ≈ odrzut |

- `scene.js`: pole wysokości + bryłki soli, stałe ziarno; szum okresowy co 192 komórki, więc kafelki `wave`/`crust` schodzą się bez szwu (muszą grać w tej samej klatce).
- `pack.py`: siatka komórek (1 = 2 px), szarości stal → kość z tokenów, obrys `void`; nalot półprzezroczysty (alfa 150). Bez złota.
- Bez pętli. „Ogranicz ruch”: `cast` 2, `wave` 4, `crust` 2.
