# floorcard_c – tło planszy tytułowej piętra (panorama)

Szeroki malowany pas: brama kręgu, schody w dół, mgła; tytuł gra wpisuje pod spodem na czystym `void-deep`.

1. `python3 scena.py <bufory.npz> 1` – podmalówka 3D (pole odległości, numba, bez three.js); `.5` = szybki szkic.
2. `python3 maluj.py <bufory.npz> <katalog> [neutral,zielen,czerwien]` – kolor, mgła, tusz, pędzel (z `bosscard_main/paint.py`).
3. `python3 podglad.py <katalog> <podglad.png>` – przykładowe napisy. Prostokąty napisów: `fragment.json`.
