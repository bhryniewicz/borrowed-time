# trap_v2_cleansing_furnace – Piec Oczyszczenia v2 pod 120 px (rój 25.12.2026)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` (`KEEP_RAW=1` zostawia surowe rendery). Klatka 240×240, komórka 2 px = 1 px w grze przy 120×120;
dół bryły w ostatnim wierszu klatki jak w v1 (kotwica: środek dołu).

| Plik (`assets/sprites/v3/roj/`) | Klatki | Ruch |
| --- | --- | --- |
| `trap_v2_cleansing_furnace.png` | 1 | = klatka 0 obu taśm |
| `trap_v2_cleansing_furnace_idle.png` | 6 (8 kl./s) | ogień, dym, proporzec, kocioł buja się lekko |
| `trap_v2_cleansing_furnace_work.png` | 8 (10 kl./s) | zamach kotła w lewo, wahnięcie do pieca, buchnięcie z paleniska i komina |

**`hit_frame` = 4** (od 0). Nic się nie kręci, więc nie ma cofających się kół.
Ogień i dym zależą tylko od fazy pętli i siły (`HEAT`), stąd wspólna klatka 0. Poświata na kamieniu jest stała – nieruchome części nie migoczą.
`pack.py` wypisuje kontrolę: niezgodne komórki nieruchome (ma być 0) i różnicę klatek 0 obu taśm (ma być 0).
