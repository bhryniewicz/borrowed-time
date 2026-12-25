# mob_imp – mały chochlik hordy

`bash run.sh` (ok. 10 s) → `assets/sprites/v3/roj/mob_imp{,_idle,_walk,_hit,_die}.png`; podgląd (`podglad.png`, `podglad.gif`,
`pole.png` – na zrzucie pola) w katalogu roboczym z `run.sh`. Surowe rendery kasuje sam skrypt.

Klatka 160×160 (kratka 80×80 ×2), kotwica: środek dołu; najniższy piksel stóp 4 px nad dołem klatki. Zwrócony w PRAWO (marsz od schodów).

| Taśma | Klatki | Tempo w podglądzie | Uwagi |
| --- | --- | --- | --- |
| `_idle` | 6, pętla | 160 ms | klatka 0 = `mob_imp.png`; oddech 1 komórka, strzygnięcie uchem w klatce 4 |
| `_walk` | 8, pętla | 70 ms | bieg; krok na pętlę ok. 41 px, czyli ok. 5 px na klatkę, by stopy się nie ślizgały |
| `_hit` | 4, bez pętli | 80 ms | klatka 0 = jasny błysk trafienia, potem odrzut i powrót |
| `_die` | 8, bez pętli | 90 ms | cios (0–1), rozpad w zieloną ektoplazmę (2–7), bez krwi; po klatce 7 zdjąć sprite |

`scene.js`: `pose()` – cały ruch, `build()` – bryła. `pack.py`: rampy z tokenów, jasna obwódka od światła, dym 2D (`die()`).
