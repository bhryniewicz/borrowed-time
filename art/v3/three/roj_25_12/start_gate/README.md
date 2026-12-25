# start_gate – przycisk „ZACZNIJ FALĘ” (kołowrót kraty)

`scene.js` (three.js, 11 ustawień korby i kraty) → `render.mjs` (Playwright, ×8) → `pack.py` (kratka 140×140, tony z tokenów, ×2).
Całość z podglądem: `sh go.sh` (surowe rendery kasuje sam; ścieżki do scratchpadu są w skrypcie).

Wynik w `assets/sprites/v3/roj/`, wspólny kadr **280×280**, filtr Nearest:

- `start_gate_idle.png` – krata w dole, lampa zgaszona
- `start_gate_hover.png` – jaśniejsza tabliczka, oczy za kratą, korba lekko drgnęła
- `start_gate_press.png` – taśma 2240×280, 8 klatek, bez pętli (propozycja 12 kl./s): 0 zamach, 1 lampa zapala się,
  2–6 krata idzie w górę, 7 osiada; potem `locked`
- `start_gate_locked.png` – krata otwarta, lampa świeci, kłódka na kole

Pole na napis (px kadru): x 16, y 224, 248×42; `BT Silkscreen PL` 24 px mieści „ZACZNIJ FALĘ”. Napisu w PNG nie ma.
Podgląd stoi na zrzucie z trwającej walki; pozycja przy wejściu hordy: (6, 52).
