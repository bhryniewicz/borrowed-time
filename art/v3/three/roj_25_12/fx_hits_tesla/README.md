# fx_hits_tesla – efekty Tesli (prąd `volt`)

three.js to aparat poza grą: `kit.js` (kopia z `../fx_chain_lightning/`), `sets.js` (kształty 3D), `pack.py` (komórka
2 px, tokeny `bone`, `volt`, `volt-dark`, `void`), `podglad.py`. Z katalogu repo:

`THREE_DIR=<pakiet three> sh art/v3/three/roj_25_12/fx_hits_tesla/run.sh <roboczy> <kadr gry 1920x1080>`

Wynik w `assets/sprites/v3/roj/`, klatki w rzędzie, filtr Nearest:

| Plik | Klatki | Zaczep | Tempo (propozycja) |
| --- | --- | --- | --- |
| `fx_hits_tesla_zap.png` | 6 × 160×160, bez pętli, `hit_frame` 1 | ten sam kadr co stwór (dół = stopy) | 14 kl./s |
| `fx_hits_tesla_slowtime.png` | 8 × 96×96, pętla | środek (48, 52); cyferblat tuż nad głową | 8 kl./s |
| `fx_hits_tesla_fear.png` | 6 × 96×96, pętla | dół znaków y = 86, środek x = 48 | 10 kl./s |
| `fx_hits_tesla_arc.png` | 6 × 160×64, pętla, kafel w poziomie | oś y = 32 na obu brzegach | 12 kl./s |

- slowtime: wskazówka szarpie się o jedną godzinę i cofa, po obręczy biegnie iskra – czas się zacina.
- arc: sąsiednie segmenty muszą grać tę samą klatkę; błysk biegnie w prawo (`flip_h` = w lewo). Długość dopasuj
  liczbą segmentów i lekkim rozciągnięciem w x.
