# Klatka Rezonansu – animacje (`anim_trap_resonance_cage`)

Kopia sceny z `../trap_resonance_cage/` z parametrami klatek → `assets/sprites/v3/roj/anim_trap_resonance_cage_{idle,work}.png`
(klatka 240×240, piksel 2 px, ten sam kadr co sprite spoczynku).

    THREE_DIR=<…>/node_modules/three ./go.sh <katalog roboczy>   # frames.json, raw/, taśmy, podglad.png/.gif (raw/ potem usuń)

- **idle**: 6 klatek, pętla; pierścienie obracają się wokół własnej osi o 90° (cztery obejmy = pętla bez szwu), zalecane 5–6 kl./s. Klatka 0 = sprite spoczynku.
- **work**: 8 klatek, pętla, ok. 10 kl./s; **`hit_frame` = 4** (licząc od 0): pierścienie stają płasko i świecą, duszek zamknięty.
  0–3 żar zielenieje od dołu, duszek rośnie; 4 zamknięcie; 5–7 duszek uchodzi górą, wraca żar.
- `frames.py` – wszystkie parametry klatek (kąty, zieleń, duszek, płomienie); `scene.js` – bryły; `pack.py` – cieniowanie i kontrola klatek.
- Cień części nieruchomych pochodzi ze stałego wzorca (`stat`, `idle0`), więc nie migocze; w `work` zmienia się na nich tylko odblask czerwony → zielony.
