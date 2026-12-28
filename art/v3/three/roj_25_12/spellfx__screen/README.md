# spellfx__screen – ekran bębnów przy rzuconym zaklęciu (25.12.2026)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> [taśma]`, potem `python3 podglad.py <kadr 1920x1080> <katalog roboczy>`.
`scene.js` (rury energii, woksele symbolu, nity) → `render.mjs` (Chromium) → `pack.py` (komórka 2 px, tokeny) →
`assets/sprites/v3/roj/spellfx__screen_*.png` + `fx_fragment.json` (gotowe `tapes` i `params` do `data/spell_fx/_screen.json`).

| taśma | klatka, liczba, kl./s | kotwica | hit | co |
| --- | --- | --- | --- | --- |
| `cell_<barwa>` | 128×144, 12, 24 | środek pola | 4 | iskry obiegają pole, błysk, wir w symbol |
| `cast_<barwa>` | 352×392, 12 (6 w rzędzie), 20 | środek okna 3×3 | 5 | prąd po szczelinach, błysk ramy, spływ w dół |
| `travel_<zaklęcie>` | 144×176, 8, 20 | środek | 0 | symbol z wokseli skręca się w warkocz; lot 0,4 s = jeden przebieg |
| `impact_<barwa>` | 176×192, 12, 20 | środek wnęki | 4 | lej, błysk, fala po dnie wnęki |

Barwy: `red`, `ghost` (prąd na panelu jest zielony); przypisanie zaklęć w `params.hue`. Przebieg: `cast` i `cell` (każde `hit_cells`) od 0 s,
`travel` od `travel_at`, `impact` od `travel_at + travel_s - impact_lead` (błysk w chwili dolotu). Pochylenie warkocza
(`TILT`) policzone dla położenia wnęk na ołtarzu. Układ szczelin i ramy (`GX, GY, FW, FH`) – dla pól 100×109 px.
