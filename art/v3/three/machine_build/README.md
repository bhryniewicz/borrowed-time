# Wbudowanie Maszyny w gniazdo (01.01.2027)

Klapa → szyb i para → podest na śrubach → cztery kotwy → biały błysk i osiadanie. 34 klatki, 30 kl./s, osiadanie = klatka 21.
Dwie warstwy: `back` (pod Maszyną) i `front` (nad nią: przednie kotwy, iskry, para, połowa błysku). Maszyny na taśmach nie ma – wsuwa ją
`scripts/ui/machine_build_fx.gd` według pola `lift` wpisu `machine_build_back`.

    export THREE_DIR=<pakiet three> W=<katalog roboczy>
    node render.mjs --out=$W [--frames=0,9,21]     # bufory; 68 obrazów, ok. 700 MB
    python3 pack.py $W                             # klatki $W/kl/ (gotowych nie maluje drugi raz – po zmianie skasuj)
    python3 pack.py $W --gra                       # taśmy WebP, .tres i wpisy w data/assets.json; potem import Godota

| Plik | Co |
| --- | --- |
| `motion.js` | ruch: klapa, podest (`lift`), kotwy; miary otworu – px gry |
| `scene.js` | bryły, para, iskry, błysk, bufory |
| `mat.json` | barwy grup, farba `boss_figures/_mat/mat_look.py` (preset `mat_b2`) |

Kadr 300×230 px gry, plik ×1,5; środek gniazda (150, 158), czyli 8 px nad punktem podstawy Maszyny (`SINK` w `nest_view.gd`).
Podgląd w grze: `tests/scenes/machine_build_probe.tscn`.
