# mob_swarmling – Rój (trzy latające czorty, jeden cel)

`THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy>` → render (26 stanów) → `pack.py` → taśmy i podgląd; surowe przebiegi kasuje.

Klatka 160×160 (kratka 80×80 ×2), kotwica: środek dołu klatki (80, 160), zwrot w PRAWO (jak dzisiejsza horda). Rój unosi się
kilka–kilkanaście px nad kotwicą. Kolejność w głąb: kościany z kluczem (przód), czerwony z zerwaną obręczą, popielaty z dzwonkiem.

| Plik (`assets/sprites/v3/roj/`) | Klatki | Propozycja fps | Uwagi |
| --- | --- | --- | --- |
| `mob_swarmling.png` | 1 | – | = idle kl. 0 |
| `mob_swarmling_idle.png` | 6 | 8, pętla | machanie przesunięte w fazie co 2 klatki |
| `mob_swarmling_walk.png` | 8 | 12, pętla | dwa machnięcia na pętlę, czorty krążą w roju |
| `mob_swarmling_hit.png` | 4 | 12, raz | `hit_frame` 0 (jasny błysk), 1–2 odrzut w lewo, 3 powrót |
| `mob_swarmling_die.png` | 8 | 12, raz | `hit_frame` 0; pękają w ektoplazmę kolejno od kl. 1, 2, 3; kl. 7 = resztki, potem ukryć |
