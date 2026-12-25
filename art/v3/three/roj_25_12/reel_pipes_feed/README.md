# reel_pipes_feed – rury zasilające komory (nakładka bitewna, nic nie podpięte)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy z ref_battle.png>` – three.js -> Playwright -> `pack.py` -> PNG + podgląd.

Układ: krąg (lewy dół) -> zawór główny (czerwony) -> wziernik z ektoplazmą -> magistrala na gzymsie -> 6 odnóg z zaworami -> komory;
prawy pion = powrót ciśnienia do kręgu z manometrem. Czerwone zawory: główny oraz odnogi 2 i 5.

| Plik (`assets/sprites/v3/roj/`) | Klatki 519×1080 | Co |
| --- | --- | --- |
| `reel_pipes_feed_battle.png` | 1 | stan bitewny |
| `reel_pipes_feed_calm.png` | 1 | pusty (w stanie zwykłym rur nie ma) |
| `reel_pipes_feed_in.png` | 8 | wejście, ok. 100 ms/kl.; ostatnia = battle |
| `reel_pipes_feed_loop.png` | 6 | pętla, 100–120 ms/kl.; klatka 0 = battle; rusza się para, wskazówka, zawór główny |

Kłaść na ramę i ołtarz, pod licznik, stawki, waluty, runy i wajchę. Nearest, skala 1, komórka 2 px (siatka parzysta jak panel).
Ruch klatek: tablica `F` w `scene.js`; napełnienie wziernika `FILL` i strefy bez cienia `KEEP` w `pack.py`.
