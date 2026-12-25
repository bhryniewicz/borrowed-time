# Klatka Rezonansu – kolory v3 (`trap_v3_resonance_cage`)

Bryła, kadr i klatki bez zmian z `../anim_trap_resonance_cage/` (`scene.js`, `frames.py`, `render.mjs` to kopie); inne są tylko kolory w `pack.py`:

- mosiądz → jasna, chłodna stal (`RAMP["brass"]`, nazwa materiału została), słabszy odblask ognia na metalu;
- proporzec bordo (`scab`), krzyż `flesh`; żywa czerwień tylko w ogniu i lampce; rdzeń płomienia `alarm` + `bone` zamiast `gold`;
- zieleń = duszek i rezonans. Bez błękitu: ta pułapka nie ma prądu.

Wynik: `assets/sprites/v3/roj/trap_v3_resonance_cage{,_idle,_work}.png` – 240×240; idle 6 kl. (5–6 kl./s), work 8 kl. (ok. 10 kl./s), **`hit_frame` = 4** (od 0).

    THREE_DIR=<…>/node_modules/three ./go.sh <katalog roboczy>   # wypisuje też kontrolę złota i sylwetki; raw/ potem usuń
