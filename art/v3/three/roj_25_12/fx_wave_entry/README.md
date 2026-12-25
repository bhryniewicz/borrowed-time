# fx_wave_entry – wyrwa hordy na polu gry (25.12.2026)

`THREE_DIR=<pakiet three> node render.mjs <surowe> [taśma…]`, potem `python3 pack.py <surowe> [katalog podglądu]`.
`scene.js` daje bryły (części, normalne, położenie), `pack.py` nadaje tony z tokenów, żar, ektoplazmę, poświatę i iskry.
Komórka 2 px. Klatki w poziomym arkuszu, wyświetlanie 1:1, filtr Nearest.

| Taśma `assets/sprites/v3/roj/` | Klatki | Klatka | Kotwica (px w klatce) | Tempo | Pętla | Zdarzenie |
| --- | --- | --- | --- | --- | --- | --- |
| `fx_wave_entry_warn.png` | 6 | 200×120 | (100, 60) | 10 kl./s | tak | – |
| `fx_wave_entry_open.png` | 8 | 200×260 | (100, 212) | 12 kl./s | nie | 4 – wyrwa otwarta, pierwszy stwór od 5 |
| `fx_wave_entry_loop.png` | 6 | 200×260 | (100, 212) | 8 kl./s | tak | – |
| `fx_wave_entry_close.png` | 6 | 200×260 | (100, 212) | 12 kl./s | nie | 3 – pokrywa uderza (`hit_frame`) |
| `fx_wave_entry_boss.png` | 8 | 320×360 | (160, 296) | 10 kl./s | nie | 4 – rozwarcie, boss od 6 |

- **Kotwica** = środek krateru na posadzce, ten sam punkt we wszystkich taśmach; stopy wychodzącego stwora startują w niej.
- **Kolejność:** `warn` 1–2 s → `open` → `loop` (dopóki ktoś wychodzi) → `close`; klatka 5 `close` (zamknięta pokrywa)
  może zostać i zniknąć przenikaniem ~0,4 s. Klatka 7 `open` przechodzi w klatkę 0 `loop`. Postój bossa: klatki 6–7 na zmianę, 5 kl./s.
- **Kierunek:** dziś stwory spadają z niewidocznego Zsypu po lewej (`WallView._chute_mouth`) na miejsca `RING_X`, stopy na
  y = 482 pola. Wyrwa jest obrócona w prawo, struga ektoplazmy też. Proponowana kotwica: ok. (180, 482) pola gry.
  Dla zejścia z prawej – odbicie w poziomie (światło odbije się razem z nią).
- **Warstwy:** `warn` na posadzce (`FloorView.decal_layer`), pod Maszynami i stworami. `open`/`loop`/`boss` za stworami.
  `close` nad stworami, więc dopiero gdy przy wyrwie nikt nie stoi.
- **Ogranicz ruch:** `loop` klatka 0, zamknięcie od razu klatka 5, `warn` klatka 0.
