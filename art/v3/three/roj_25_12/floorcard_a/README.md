# floorcard_a – plansza tytułowa piętra (sklepienie, schody w dół, poświata z portalu)
Bryła: sphere tracing w numba (bez three.js), potem malowanie pociągnięciami pędzla w Pythonie.
```
python3 scene.py <robocze> 1                                   # scene.npz (światło, otoczenie, głębia, normalne, mgła)
python3 paint.py <robocze> <robocze> zielony,czerwony,fioletowy  # floorcard_a*.png; kolory nastroju: MOOD
python3 preview.py <katalog png> podglad.png [nastrój] [tytuł] [numer] [podtytuł]
```
Prostokąty na napisy, kreska, pieczęć i zasada szerokiego ekranu: `fragment.json`. Skala 0.5 w scene.py = szybki szkic.
