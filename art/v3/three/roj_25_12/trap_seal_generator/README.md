# Generator Pieczęci (pułapka, rodzina Pieczęci)

```
THREE_DIR=<…>/node_modules/three node render.mjs /tmp/raw
python3 pack.py /tmp/raw [podglad.png]
```

`scene.js` – bryły (1 jednostka = 1 komórka) i przebiegi: materiał/część, głębokość, światło, blask żaru.
`pack.py` – kratka 120×120, rampy z tokenów, kontur, płomień, błysk pieczęci. Wynik ×2 (240×240) w
`assets/sprites/v3/roj/trap_seal_generator.png` i `trap_seal_generator_work.png` (tłok opuszczony); obie klatki
mają wspólny punkt zaczepienia: podstawa na y = 236, środek prasy x ≈ 122.
Podgląd bierze kadr posadzki z katalogu roboczego sesji – przy ponownym użyciu podaj własny kadr w `preview()`.
