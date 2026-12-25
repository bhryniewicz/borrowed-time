# fx_hits_seal – efekty pułapek-pieczęci (25.12.2026)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/fx_hits_seal_*.png` + `podglad.png/.gif`.
`scene.js` = bryły i dane (R światło/żar, G część), `pack.py` = komórka 2 px, barwy z tokenów, papier i czerwony pas próbkowane z `assets/ui/form/form_credit.png`.

| Taśma | Klatka | Klatki | Tempo | Kotwica |
| --- | --- | --- | --- | --- |
| `_stamp` | 160×160 | 8, bez pętli, `hit_frame` 2 | 12 kl./s | środek dołu; środek pieczęci 30 px nad dołem |
| `_burn` | 160×160 | 6, pętla | 10 kl./s | środek dołu |
| `_share` | 160×48 | 6, pętla | 10 kl./s | lewy środek; powiela się w poziomie |
| `_share_end` | 48×48 | 6, pętla (ta sama faza co `_share`) | 10 kl./s | środek; na każdy z 3 celów, nad nicią |
| `_stack` | 64×64 | 6 poziomów (nie animacja): n kart; od 4. żar | – | środek dołu, nad pułapką |

„Ogranicz ruch”: `_stamp` klatka 5, `_burn`/`_share`/`_share_end` klatka 0.
