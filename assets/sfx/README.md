# Efekty dźwiękowe (`assets/sfx/`)

Robocze (M12, Animator – Q-216/Q-223). Generowane – **nie edytuj WAV ręcznie**: `python3 art/audio/gen_sfx.py [id…]` (czysty Python, deterministyczny).
Format: WAV mono, 16 bit, 44,1 kHz, szczyt −12 dBFS. Głośność w grze: `data/audio.json → sounds.<id>.volume_db` (szyny `SFX` / `Voice`).

Mapa id → plik, szyna i triggery `EventBus`: `data/audio.json` (odtwarza `AudioHub`, `scripts/main/audio.gd`). Lista z opisami i zasady: `docs/grafika/dzwiek.md`.
`alarm_loop.wav` ma w imporcie pętlę (`edit/loop_mode=2`); reszta bez pętli. Krzyk w `machine_hit_kill` bez wariantu `_reduced` (krew to obraz – ROBOCZE M12).
