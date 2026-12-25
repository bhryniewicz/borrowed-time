# mob_shieldbearer – Tarczownik (stwór hordy)

Przygarbiony demon z okrągłymi drzwiami skarbca zamiast tarczy; pęknięcie z ektoplazmą na garbie = słaby punkt z tyłu.
`THREE_DIR=<pakiet three> bash run.sh <katalog roboczy> <zrzut gry 1920×1080>` (ok. 25 s; surowe rendery kasuje sam) →
`assets/sprites/v3/roj/mob_shieldbearer.png`, taśmy `_idle/_walk/_hit/_die`, w katalogu roboczym `podglad.png` i `podglad.gif`.

| Taśma | Klatki 160×160 | Tempo (propozycja) | Uwagi |
| --- | --- | --- | --- |
| `_idle` | 6, pętla | 6 kl./s | klatka 0 = `mob_shieldbearer.png`; stopy i tarcza stoją |
| `_walk` | 8, pętla | 10 kl./s | kontakt stóp w klatkach 0 i 4; krok bez ślizgu: ok. 6 px na klatkę (ok. 47 px na cykl) |
| `_hit` | 4, raz | 12 kl./s | cios w tarczę: błysk i iskry w klatkach 0–1, potem powrót do spoczynku |
| `_die` | 8, raz | 10 kl./s | puszcza tarczę, klęka, rozpad w ektoplazmę; tarcza znika ostatnia |

Patrzy w PRAWO (jak dzisiejsze demony na polu, od schodów po lewej); w lewo – `flip_h`. Kotwica: środek dołu klatki,
podeszwy 8–12 px nad dolną krawędzią. Pozy: `pose()` w `scene.js`; kolory, rozpad i dym: `pack.py`.
