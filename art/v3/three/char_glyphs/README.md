# Znaki kamieni wyboru postaci: komputer Pracownika i znak zapytania (28.12.2026, robocze)

three.js to tylko podmalówka (części + normalne); wygląd nakłada `pack.py` tą samą techniką co pozostałe znaki
(`../../gen_char_stone_glyphs_klasy.py`): skokowe tony kości i stali, ciemna kreska, krew, ziarno, siatka 168 → 84 px.

```
THREE_DIR=<…>/node_modules/three node render.mjs /tmp/raw
python3 pack.py /tmp/raw                 # assets/ui/char_select/glyph_{condemned,unknown}.png
```

Znak zapytania (27.12, po przeglądzie): okucie z blachy z rowkiem i nitami, kropka = tarcza zamka z dziurką od klucza;
mniejszy i w przygaszonej rampie (`RAMPA_CIEMNA`), żeby zablokowany kamień ustępował odblokowanym.
