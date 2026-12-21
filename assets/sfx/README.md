# Efekty dźwiękowe (`assets/sfx/`)

Robocze (M12, Animator – Q-216/Q-223). Generowane – **nie edytuj WAV ręcznie**: `python3 art/audio/gen_sfx.py [id…]` (czysty Python, deterministyczny).
Format: WAV mono, 16 bit, 44,1 kHz, szczyt −12 dBFS. Głośność w grze: `data/audio.json → sounds.<id>.volume_db` (szyny `SFX` / `Voice`).

Mapa id → plik, szyna i triggery `EventBus`: `data/audio.json` (odtwarza `AudioHub`, `scripts/main/audio.gd`). Lista z opisami i zasady: `docs/grafika/dzwiek.md`.
`alarm_loop.wav` ma w imporcie pętlę (`edit/loop_mode=2`); reszta bez pętli. Krzyk w `machine_hit_kill` bez wariantu `_reduced` (krew to obraz – ROBOCZE M12).

## v2 – dźwięki „kasynowe” w mrocznej tonacji (21.12.2026)

Pikselowe/chiptune'owe dźwięki wyrzucone z gry (decyzja autora): pliki w `_nieuzywane/` (z `.gdignore` – Godot ich
nie importuje), wpisy w `data/audio.json` mają `status: missing` (cisza), `demon_blip_*` usunięte. Nowe pliki:
`v2/*.wav` (stereo, 16 bit, 44,1 kHz, ta sama głośność krótkoterminowa −18 dBFS; miks – `volume_db`), generator
`python3 tools/audio/gen_sfx.py [id…] [--list] [--review DIR]` (numpy/scipy, deterministyczny). Pliki zgrane z osią
animacji (`reel_spin`, `reel_bonus_spin`, `win_*`, `bonus_trigger`, `big_shot`, `bonus_card_hit`, `schematic`) –
czasy w docstringu generatora. Pętle (`spin_loop`, `payout_loop`) mają `edit/loop_mode=2` w imporcie.
