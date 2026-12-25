# Fala Dzwonnicy Egzorcyzmów (`fx_bell_wave`) i znaczniki

`THREE_DIR=<pakiet three> node render.mjs --out=<raw>` → `python3 pack.py <raw> [podglad.png kadr.png]`
(playwright globalny: `NODE_PATH=/opt/node-tools/node_modules`). `scene.js` daje dane (światło, energia, część), kolor z tokenów nadaje `pack.py`.

| Plik w `assets/sprites/v3/roj/` | Rozmiar | Użycie |
| --- | --- | --- |
| `fx_bell_wave.png` | 2048×128, 8 klatek 256×128 | jednorazowo, propozycja 12 kl./s, skala ×3, Nearest; środek klatki przy podstawie pułapki, warstwa pod pułapkami i stworami |
| `fx_bell_wave_mark.png` | 24×24 | „osłabiony”, pęknięta tarcza, ×1 albo ×2 nad głową |
| `fx_slow_mark.png` | 24×24 | „spowolniony”, zegar |
