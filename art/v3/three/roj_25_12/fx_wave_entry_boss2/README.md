# fx_wave_entry_boss2 – pętla i zamknięcie wyrwy bossa (25.12.2026)

Dokończenie `../fx_wave_entry/` (`fx_wave_entry_boss.png`). `THREE_DIR=<pakiet three> node render.mjs <surowe>`, potem
`python3 pack.py <surowe> [katalog podglądu]`. Taśma `boss` renderuje się tylko do porównania i podglądu, nie jest zapisywana.
Komórka 2 px, klatka 320×360, kotwica (160, 296), wyświetlanie 1:1, Nearest.

| Taśma `assets/sprites/v3/roj/` | Klatki | Tempo | Pętla | Zdarzenie |
| --- | --- | --- | --- | --- |
| `fx_wave_entry_boss2_loop.png` | 6 | 8 kl./s | tak | ślepia mrugają w kl. 3 |
| `fx_wave_entry_boss2_close.png` | 8 | 12 kl./s | nie | **`hit_frame` = 4** – pokrywa uderza (0,33 s od startu) |

- **Pętla:** klatka 0 = klatka 7 `fx_wave_entry_boss.png` piksel w piksel (`pack.py` wypisuje różnicę: 0). Po otwarciu
  zacznij pętlę od klatki 1, inaczej ten sam obraz stoi dwa razy. Zamknięcie startuje najlepiej po klatce 5 pętli.
- **Zamknięcie:** 0 pokrywa z wiszącymi łańcuchami · 1 kolce wbijają się w posadzkę · 2–3 łańcuchy ściągają pokrywę, rogi
  chowają się · 4 uderzenie (znak biały, pierścień, ektoplazma na boki) · 5 odbicie, łańcuchy podskakują · 6 osiada ·
  7 spoczynek (może zostać, potem przenikanie ~0,4 s).
- **Warstwy:** pętla za stworami, zamknięcie nad nimi – dopiero gdy przy wyrwie nikt nie stoi.
- **Ogranicz ruch:** pętla klatka 0; zamknięcie od razu klatka 7 i natychmiastowe zdarzenie.
