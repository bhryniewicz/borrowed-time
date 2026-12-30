# Schemat – druk firmowy

Złożony arkusz rozkłada się w bok (`fold1`), w dół (`fold2`) i w górę (`hit` – wyskakuje czerwony nagłówek), kreski dorysowują się
tuszem (`ink`…`ink_on`), spada pieczątka (`stamp`). 81 klatek + lot z bębna 0,28 s.

- `paint.js` – papier i druk w stylu `assets/ui/form/form_*.png` (px arkusza 720×540), `motion.js`, `scene.js` – gięta siatka i stempel.
- Rysunek Maszyny (`schem_ink_<id>`) kładzie gra: `show.ink` = środek pola rysunku względem środka płótna i wysokość.
- `ink.py` – wygładza kreskę Maszyn (`ink_src/` 134 px → ×3), żeby nie było widać pikseli.
