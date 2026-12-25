# fx_hits_mech – trafienia pułapek mechanicznych i ogłuszenie

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` → taśmy w `assets/sprites/v3/roj/` + `podglad.png/.gif`.
`scene.js` daje jasność i materiał, `pack.py` siatkę 80×80, tony z tokenów, obrys `void` i ×2.
Klatka 160×160, kotwica środek dołu (jak stwory), Nearest, warstwa nad stworem.

| Taśma | Klatki | Tempo | Uwagi |
| --- | --- | --- | --- |
| `fx_hits_mech_crush.png` | 8, bez pętli | 12 kl./s | `hit_frame` = 1 (zwarcie szczęk, błysk); od kl. 3 same odpryski rogu |
| `fx_hits_mech_grind.png` | 8, bez pętli | 12 kl./s | `hit_frame` = 2 (pełny wir); tył wiru wycięty za ciałem stwora |
| `fx_hits_mech_stun.png` | 6, pętla | 8–10 kl./s | środek okręgu (80, 30) klatki – ustawić ok. 8 px nad głową stwora (przesunięcie na stwora) |

„Ogranicz ruch”: crush kl. 1, grind kl. 2, stun kl. 0.
