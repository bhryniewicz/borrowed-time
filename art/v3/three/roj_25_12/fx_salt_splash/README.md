# fx_salt_splash – wyrzut soli (Pompa Solna)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/fx_salt_splash.png` + `podglad.png/.gif`.

- `salt.js` – scena: 400 kryształków i 80 kłębów pyłu, tor liczony wzorem (stałe ziarno), czasy klatek w `T`.
- `pack.py` – siatka 96×64, tony kości z tokenów, obrys `void`, ×2.
- Taśma 1536×128: 8 klatek 192×128, ok. 12 kl./s, bez pętli. Dysza w punkcie (96, 100) klatki = wierzch pułapki.
- „Ogranicz ruch”: pokazać klatkę 2 (pełny stożek).
