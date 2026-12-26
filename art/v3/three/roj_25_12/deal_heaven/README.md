# deal_heaven – NIMB, Towarzystwo Wzajemnej Łaski (pokój eventowy „Oferta obcej korporacji”)
three.js (rendery świateł) → malowanie w Pythonie (pędzel z `bg3d_a`). `RAW` = dowolny katalog roboczy.
1. `python3 sculpt.py RAW` – pan Klemens jako pola odległości (twarz 0 uprzejma, 1 urażona).
2. `THREE_DIR=<three> node render.mjs --m=rep|booth|seal --out=RAW --q=12` – `rep.js`, `booth.js`, `seal.js`; wspólne `kit.js`, `shapes.js` (znak: klucz z główką-chmurką).
3. `python3 paint.py RAW OUT [rep booth seal]`, `python3 paper.py OUT` (papier z `art/v3/gen_char_forms.py`), `python3 preview.py OUT PODGLAD`.

Wynik w `assets/sprites/v3/roj/` (filtr liniowy, skala 1):
- `deal_heaven_rep.png` 1040×640, 2 klatki 520×640: 0 uprzejma, 1 urażona (aureola przygasła). Na tle kantorka w (50, 272) – dłonie leżą na blacie.
- `deal_heaven_booth.png` 1400×1080 w (0, 0), prawy brzeg zanika w alfie (tło pod spodem: VOID_DEEP).
- `deal_heaven_seal.png` 720×240, 3 klatki 240×240: 0 lak, 1 tłok (hit_frame), 2 odcisk (stan końcowy, także dla „Ogranicz ruch”).
- `deal_heaven_paper.png` 420×560: nagłówek y 40–90 (tytuł od x 92), pola od y 100 / 242 / 358, pole pieczęci (262, 440)–(390, 522), linia podpisu y 510.
