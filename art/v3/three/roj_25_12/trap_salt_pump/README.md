# Pompa Solna (`trap_salt_pump`)

```
export THREE_DIR=<…>/node_modules/three        # Playwright globalny
node render.mjs --out=/tmp/raw                 # klatka 000 = spoczynek, 001 = praca
python3 pack.py /tmp/raw [podglad.png]         # assets/sprites/v3/roj/trap_salt_pump{,_work}.png
```

- `scene.js` – bryły (1 jednostka = 1 komórka = 2 px) z numerami części; przebiegi: część + głębokość, normalna, światło z cieniem.
- `pack.py` – kratka 120×120 → 240×240, rampy z tokenów (`RAMP`), kontur, szwy, żar okienka. Obie klatki mają ten sam kadr.
