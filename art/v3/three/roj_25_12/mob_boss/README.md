# mob_boss – boss piętra: demon-dyrektor na tronie z akt i łańcuchów

Potok: `run.sh` → `render.mjs` + `scene.js` (three.js, przebiegi id / lit / glow) → `pack.py` (kratka 160×160, ×2, efekty 2D).
`./run.sh idle:0 attack:5` = próba wybranych klatek (`proba.png`), bez zapisu taśm. Surowe rendery skrypt kasuje sam.

Klatka 320×320, kotwica: środek dołu (podest kończy się 6 px nad dolną krawędzią), światło z lewej-góry, postać lekko w prawo.

| Taśma (`assets/sprites/v3/roj/`) | Klatki | fps | Uwagi |
| --- | --- | --- | --- |
| `mob_boss_idle.png` | 6 | 6 | pętla |
| `mob_boss_attack.png` | 8 | 12 | bez pętli, `hit_frame` = 5 (od 0): pieczęć uderza w posadzkę |
| `mob_boss_hit.png` | 4 | 12 | bez pętli, klatka 0 = błysk |
| `mob_boss_die.png` | 12 | 12 | bez pętli, zostaje klatka 11 (sterta akt, czaszka z rogami, pieczęć) |
| `mob_boss_enrage.png` | 6 | 8 | pętla szału (zamiennik idle), nie przejście |
