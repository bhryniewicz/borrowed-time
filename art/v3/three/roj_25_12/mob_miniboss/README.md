# mob_miniboss – mini-boss piętra (robocza nazwa „Kierownik Zmiany Piekielnej")

`bash run.sh` (ok. 1 min) → `assets/sprites/v3/roj/mob_miniboss_{idle,walk,hit,die,cast}.png`; surowe rendery kasują się same.
Klatka 240×240 (kratka 120×120 ×2), kotwica: środek dołu klatki, stopy ok. 8 px nad dolną krawędzią; zwrócony w PRAWO.

| Taśma | Klatki | Czas klatki | Uwagi |
| --- | --- | --- | --- |
| `_idle` | 6, pętla | 170 ms | oddech, zegarek na dewizce, poły surduta |
| `_walk` | 8, pętla | 110 ms | chód w miejscu; stopa cofa się ok. 9 px na klatkę (≈ 85 px/s w skali 1:1 – z tą prędkością nie ślizga się) |
| `_hit` | 4 | 80 ms | uderzenie w klatce 0 (rozjaśnienie + iskry), powrót do spoczynku |
| `_die` | 10 | 100 ms | klęka, od klatki 4 rozpada się w zieloną ektoplazmę; zostaje cylinder (klatka 9 = koniec, wygasić w grze) |
| `_cast` | 8 | 100 ms | **`hit_frame` = 4** (od 0): wyrzut kuli; pocisk rusza z ok. (200, 110) px klatki |

Pozy: `pose()`/`K` w `scene.js`; kolory, rozpad, iskry i dym: `pack.py`. Tekstu nie ma (kreski na podkładce to nie litery).
