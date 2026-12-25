# trap_v2_horn_crusher – Kruszarka Rogów, wersja 2 (pod 120 px)

three.js = aparat poza grą. `bash run.sh` (ok. 1 min) → `assets/sprites/v3/roj/trap_v2_horn_crusher{,_idle,_work}.png`; surowe rendery
(`raw/` w katalogu roboczym) skasuj po spakowaniu. Kratka 2 px, klatka 240×240, dół bryły y = 230 (jak v1): w 120 px jedna komórka = 1 px.

| Taśma | Klatki | Tempo | Uwagi |
| --- | --- | --- | --- |
| `_idle` | 6, pętla | 5 kl./s | wirnik STOI (nie ma skoku pozy przy starcie pracy); żar, proporzec, dym, drgnięcie wskazówki |
| `_work` | 8, pętla | 10 kl./s | **`hit_frame` = 4** (od 0); klatka 0 = klatka 0 spoczynku co do piksela |

- Wirnik jest sztywny (8 zębów, 4 szprychy, 3 × 8 kłów), 90° na pętlę; krok 5–15° (`ANG` w `scene.js`) < pół podziałki 22,5°, więc koło
  nie „cofa się"; przy zgryzie zwalnia, po nim przyspiesza.
- Części nieruchome: `CANON` w `pack.py`; skrypt porównuje wszystkie pary klatek (ma być 0 różnic) i pilnuje klatki 0 oraz marginesu.
- Czerwień: tablica `enamel` (12), proporzec (5), palenisko (6), pole manometru (14) – rampy w `RAMP`.
