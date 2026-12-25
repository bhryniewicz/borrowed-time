# trap_ecto_still – Destylator Ektoplazmy (rój 25.12.2026)

Pułapka z rodziny łapania duchów. three.js poza grą → PNG. Kratka 120×120, zapis ×2 = 240×240, klatki `spoczynek` i `praca`
(mgła, poziom płynu, bąble, wskazówka zegara, żar; żelazo nie rusza się między klatkami).

- `scene.js` – bryła i przebiegi (numer części, normalna, głębokość, światło główne, czerwień, zieleń); `render.mjs` – Chromium.
- `pack.py` – tony z tokenów, plamy zużycia, kontur, mgła (półprzezroczysta, 4 poziomy); `preview.py` – podgląd na kadrze gry.

```
THREE_DIR=<pakiet three> node render.mjs <raw>
python3 pack.py <raw> assets/sprites/v3/roj
python3 preview.py <kadr 1920×1080> assets/sprites/v3/roj <podglad.png>
```
