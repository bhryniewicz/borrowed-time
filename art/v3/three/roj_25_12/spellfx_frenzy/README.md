# spellfx_frenzy – Rozruch / Overdrive (automat bitewny)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` (w nim `fx_fragment.json`: czasy do podglądu; surowe rendery kasowane)
→ `assets/sprites/v3/roj/spellfx_frenzy_{cast,fly,hit,spark}.png` + `klatki.png`, `podglad.png/.gif`, `podglad_x2.png`.

| taśma | klatka | klatek (w rzędzie) | kl./s | kotwica | hit_frame | co |
| --- | --- | --- | --- | --- | --- | --- |
| cast | 128×128 | 14 (7) | 18 | 64, 64 = środek wnęki | 6 (start lotu) | zębatka cofa się, zrywa, iskry i para, wraca do pozy ikony |
| fly | 144×96 | 8 (8), pętla | 16 | 40, 32 = koło | – | koło w łuku prądu; ogon zawsze w prawo-dół |
| hit | 192×192 | 13 (7) | 16 | 96, 156 = stopy pułapki | 1 | warstwa `ground` (pod pułapką): obręcz iskier i prądu (cała niebieska), prąd i strzałki po bokach, para za bryłą |
| spark | 176×96 | 10 (10), pętla | 14 | 88, 68 = stopy pułapki | – | dogasanie ok. 1 s: 4 zwarcia, żar, strużki pary |

`frenzy.js` – cztery sceny (materiał w kanale G, jasność w R, stałe ziarno); `pack.py` – rampy tokenów, siatka ×2 (Nearest).
„Ogranicz ruch”: cast 6, fly 0, hit 4, spark 0.
