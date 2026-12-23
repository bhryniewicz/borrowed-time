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

## Ekran główny, starodawne dźwięki ekranów, wizyta kontrolera (23.12.2026)

Pliki w `ui/` (stereo, 16 bit, 44,1 kHz, ta sama normalizacja co wyżej), robocze, nikt ich jeszcze nie odsłuchał:
- `python3 tools/audio/gen_menu_sfx.py` – `menu_start_1/2` (sygnał startu gry; stempel pada w 2,20 s pliku) i
  `title_stamp_1/2` (stempel tytułu UNDEVIL INC., uderzenie od 0,00 s). Gra: `MainMenuScreen.sfx_start`,
  `MenuTitle.sfx_hit`; muzyka menu wchodzi dopiero po wejściu (`AudioHub.hold_music`).
- `python3 tools/audio/gen_old_sfx.py` – starodawny stempel `stamp_hit_1/2` (dawne pliki z 21.12 w `_nieuzywane/`),
  kuźnia `forge_build` / `forge_dismantle` (id `build`, `dismantle`), `crystal_insert`, Alembik (`alembic_bubble`,
  `alembic_bubble_loop` – pętla, jeszcze niepodpięta, `alembic_glass`, `alembic_win_1/2/3`, `alembic_fly`,
  `alembic_land`), wizyta kontrolera (`controller_alarm`, `controller_sting_1/2`).

## Automat – zestaw v3 „starodawny” (23.12.2026)

Pliki w `v3/` (stereo, 16 bit, 44,1 kHz, ta sama normalizacja), robocze, nikt ich jeszcze nie odsłuchał. Generator:
`python3 tools/audio/gen_reel_sfx.py [id…] [--list] [--review DIR]` (czasy zgrania z animacją – w docstringu).
To alternatywa dla dźwięków automatu z `v2/` – stare pliki zostają. Wpisy w `data/audio.json` mają końcówkę `_v3`
(np. `reel_win_blood_v3`), a klucz **`reel_set`** wybiera zestaw dla odtwarzaczy automatu (`ReelSfx`): `"v3"` – nowe,
`""` – stare. Nowe w v3: osobny dźwięk każdego symbolu (`reel_win_<symbol>`), warstwy wielkości wygranej
(`reel_win_tier_2/3`, dogrywane obok dźwięku symbolu), zapowiedź bonusu (`reel_bonus_tease_1/2/3` – symbol bonusu na
kolejnym bębnie od lewej), ostatni bęben i zawód przy „prawie trafione” (`reel_stop_tense`, `reel_near_miss`).
