# trap_build_fx – uniwersalne efekty pułapek

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` → taśmy w `assets/sprites/v3/roj/` + `podglad.png/.gif`.
`scene.js` daje jasność, materiał i numer części; `pack.py` siatkę 120×120, tony z tokenów, obrys, ×2.
Klatka 240×240, kotwica środek dołu (jak `trap_*`), Nearest, warstwa nad pułapką.

| Taśma | Klatki | Tempo | Uwagi |
| --- | --- | --- | --- |
| `trap_build_fx_place.png` | 8, bez pętli | 12 kl./s | `hit_frame` = 2 (uderzenie skrzyni); pułapkę pokazać na kl. 5 (para zasłania pole); kl. 7 pusta |
| `trap_build_fx_repair.png` | 8, bez pętli | 12 kl./s | pociągnięcia klucza kl. 2 i 5; `hit_frame` = 6 (dokręcone, pułapka wraca do pełnej jasności) |
| `trap_build_fx_destroyed.png` | 8, bez pętli | 12 kl./s | `hit_frame` = 0; na kl. 2 podmienić pułapkę na zniszczoną |
| `trap_build_fx_upgrade.png` | 6, bez pętli | 12 kl./s | biel `bone`, barwić `modulate`; `hit_frame` = 2 |
| `trap_build_fx_ghost.png` | 6, pętla | 8 kl./s | `bone` z alfą w pliku, można barwić `modulate` |

Po taśmie bez pętli węzeł ukryć (tylko `place` kończy się pustą klatką).
„Ogranicz ruch”: place – od razu pułapka, repair kl. 6, destroyed kl. 5, upgrade kl. 2, ghost kl. 0.
