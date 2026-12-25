# Separator Dusz v2 (`trap_v2_soul_separator`)

`THREE_DIR=<…/node_modules/three> sh run.sh <katalog roboczy>` → w `assets/sprites/v3/roj/`: `trap_v2_soul_separator.png` (240×240),
`…_idle.png` (6 kl., proponowane 5 kl./s), `…_work.png` (8 kl., 10 kl./s) + `podglad.png`, `podglad.gif` w katalogu roboczym.

- **`hit_frame` = 4** (od 0): pierścień staje bokiem i odcina duszka, wszystkie lampy łuku jasnozielone, wskazówka na czerwonym polu.
- Klatka 0 `idle` = klatka 0 `work` = sprite spoczynku, piksel w piksel. Pierścień: 22,5° na klatkę, 180° na pętlę, obie strony jednakowe
  (domyka się bez cofania); w spoczynku wychyla się o ±17°.
- Pod 120 px: bez łańcuszków, run, kolców, schodów i zniczy; duży pierścień stoi i ma 5 lamp, ruchomy jest tylko gruby mosiężny pierścień.
- Czerwień: tabliczka ze znakiem rodziny (słój z duchem), proporzec, lampy, żar latarni, pole manometru. Zieleń: duszek, słój, lampy w pracy.
- `scene.js` – bryły i pozy; `pack.py` – kolory, tabliczka i manometr (rysowane z mapy komórek), kontrola części nieruchomych, podgląd.
