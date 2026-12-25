# Rozdzielacz Klątw (pułapka, rodzina Pieczęci)

```
THREE_DIR=<…>/node_modules/three node render.mjs /tmp/raw
python3 pack.py /tmp/raw [podglad.png]
```

`scene.js` – bryły (1 jednostka = 1 komórka) i przebiegi: materiał/część, głębokość, światło, blask płynu.
`pack.py` – kratka 120×120, rampy z tokenów, kontur, płyn w słojach (`LEVEL` = poziomy), tarcze. Wynik ×2
(240×240) w `assets/sprites/v3/roj/trap_curse_splitter.png` i `trap_curse_splitter_work.png` (dźwignie
przestawione, zawory obrócone, płyn wyżej). Potok przejęty z `trap_seal_generator/`; ta sama kamera.
Podgląd bierze kadr posadzki z katalogu roboczego sesji – przy ponownym użyciu podaj własny kadr w `preview()`.
