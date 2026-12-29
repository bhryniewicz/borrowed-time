# ikona_naprawy – koszt naprawy Maszyny (`icon_repair`)
Klucz skrzyżowany z kołem zaworu (naprawę płaci się Zaworami). Stoi przy cenie nad uszkodzoną Maszyną w przygotowaniu.
- `ikona.js` – bryły three.js, warianty: `a` klucz płaski przed kołem (w grze), `b` koło przed kluczem, `c` klucz nastawny.
  Kadr i światło (z góry-lewej) z `../icons_painted/kit.js`.
- `buduj.py` – farba: płaskie plamy z tokenów, falujący tusz, gładkie brzegi; plik 128 px = ×4 rozmiaru na ekranie.
- `THREE_DIR=<…>/node_modules/three python3 -B buduj.py <roboczy> --gra=a`, potem import Godota (mipmapy włączone).
