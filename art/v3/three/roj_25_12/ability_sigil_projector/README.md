# ability_sigil_projector – ŁADUNEK SĄSIADÓW (25.12.2026, robocze)

`THREE_DIR=<pakiet three> ./run.sh <katalog roboczy>` → `assets/sprites/v3/roj/ability_sigil_projector_*.png` + podgląd i `fx_fragment.json`.
Klocek 2×2 px, skala 1 (1 px pliku = 1 px świata Piwnicy).

| Taśma | Klatka | Klatek · kl./s | Kotwica | hit | Uwagi |
| --- | --- | --- | --- | --- | --- |
| `cast` | 192×160 | 9 · 14 | 96,120 (stopy projektora) | 3 | pierścienie po cewce → łuk do soczewki → krąg na posadzce; warstwa `over` |
| `line` | 200×32 | 12 · 18 | 0,16 (lewy środek, `span`) | 3 (dobiegła) | ścieżki prądu, impulsy w stronę celu, znika od projektora; warstwa `under`, start 0,2 s |
| `lamp` | 48×48 | 8 · 14, `hold` | 24,24 (środek) | 2 (błysk) | klatki 5–7 identyczne = stan stały; zgaszenie: ta sama taśma z `backward`; warstwa `mid` |

Jedna `lamp` na każde naładowane uderzenie (odstęp 26 px, 26 px nad stopami sąsiada).
