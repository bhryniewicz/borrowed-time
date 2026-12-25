# trap_penance_clock – Zegar Pokuty (pułapka, rodzina Tesla)

```
export THREE_DIR=<…>/node_modules/three        # Playwright globalny
node render.mjs /tmp/raw                       # {idle,work}_{id,lit,glow}.png, 720x720
python3 pack.py /tmp/raw [podglad.png kadr_gry.png]
```

`scene.js` – bryły (jednostka = komórka sprite'a), materiał i część w przebiegu `id`, światło z lewej-góry w `lit`,
odblask żaru w `glow`; poza z `?pose=idle|work`. `pack.py` – komórki 120x120, rampy z tokenów, kontur `void-deep`, x2.
Wynik: `assets/sprites/v3/roj/trap_penance_clock.png` i `_work.png` (240x240, ta sama kotwica).
