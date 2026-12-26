# ability_relic_mill – PANCERZ Z OPIŁKÓW (25.12.2026, robocze)

`THREE_DIR=<pakiet three> ./run.sh <katalog roboczy>` → `assets/sprites/v3/roj/ability_relic_mill_*.png` + podgląd i `fx_fragment.json`.
Klocek 2×2 px, skala 1 (1 px pliku = 1 px świata Piwnicy).

| Taśma | Klatka | Klatek · kl./s | Kotwica | hit | Uwagi |
| --- | --- | --- | --- | --- | --- |
| `cast` | 192×160 | 10 · 14 | 96,144 (stopy młyna) | 3 | opiłki wirują coraz szybciej wokół kamienia, w klatce 3 wylatują na boki |
| `fly` | 64×48 | 6 · 12, pętla | 32,24 (środek) | 0 | rój lecący w prawo; w lewo `flip` |
| `armor` | 160×144 | 10 · 14, `hold` | 80,130 (stopy pułapki) | 6 | łuski siadają; 7–8 błysk; 9 = stan stały na czas wzmocnienia |
| `shed` | 160×144 | 9 · 12 | 80,130 | 1 | klatka 0 = `armor` 9 co do piksela; łuski spadają i nikną na posadzce |

Kamień młyna jest w scenie `cast` niewidoczną zasłoną: opiłki za nim znikają.
