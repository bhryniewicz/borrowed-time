# reel_pipes_alembic – rury bitewnego automatu w języku Alembiku (25.12.2026)

Nakładki 519×1080 (komórka 2 px, faza 0,0) kładzione na dzisiejszy panel bitewny; panel się nie zmienia.
`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy z base.png>` (base.png = panel wycięty ze zrzutu, x od 1401).

- `_battle` stan w fali · `_calm` pusta (w stanie zwykłym bez rur) · `_in` 8 klatek, ok. 90 ms, ostatnia = battle · `_loop` 6 klatek, ok. 120 ms, klatka 0 = battle.
- Powrót do stanu zwykłego: `_in` od tyłu.
- Obieg: krąg -> wężownica (lewa góra) -> łuk kaptura -> prawa krawędź -> krąg -> dwa piony -> ołtarz; kolba oddaje do lewego pionu.
- `scene.js` bryły i ruch wejścia, `pack.py` tony, cienie, `KEEP` = pola chronione (alfa 0), `CLEAN` = świece i pieczęć bez cienia.
