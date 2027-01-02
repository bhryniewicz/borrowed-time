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
  `alembic_bubble_loop` – pętla, tło ekranu Alembiku, `alembic_glass`, `alembic_win_1/2/3`, `alembic_fly`,
  `alembic_land`), wizyta kontrolera (`controller_alarm`, `controller_sting_1/2`).

## Automat – zestaw v3 „starodawny” (23.12.2026)

Pliki w `v3/` (stereo, 16 bit, 44,1 kHz, ta sama normalizacja), robocze, nikt ich jeszcze nie odsłuchał. Generator:
`python3 tools/audio/gen_reel_sfx.py [id…] [--list] [--review DIR]` (czasy zgrania z animacją – w docstringu).
To alternatywa dla dźwięków automatu z `v2/` – stare pliki zostają. Wpisy w `data/audio.json` mają końcówkę `_v3`
(np. `reel_win_blood_v3`), a klucz **`reel_set`** wybiera zestaw dla odtwarzaczy automatu (`ReelSfx`): `"v3"` – nowe,
`""` – stare. Nowe w v3: osobny dźwięk każdego symbolu (`reel_win_<symbol>`), warstwy wielkości wygranej
(`reel_win_tier_2/3`, dogrywane obok dźwięku symbolu), zapowiedź bonusu (`reel_bonus_tease_1/2/3` – symbol bonusu na
kolejnym bębnie od lewej), ostatni bęben i zawód przy „prawie trafione” (`reel_stop_tense`, `reel_near_miss`).

## Maszyny, łup, wygrane, koniec czasu – brzmienie automatu (24.12.2026)

`python3 tools/audio/gen_machine_sfx.py [id…] [--list]` → `v3/` (te same klocki, pogłos i normalizacja co zestaw v3
automatu). Rozstrzygnięcie gra warstwami: `machine_<def>_hit` (podpis Maszyny, `machine_cycle_finished`) +
`machine_hit_kill` / `machine_hit_spare` / `machine_trial_win` / `machine_trial_lose` + `loot_blood` / `loot_souls`.
Reszta: `machine_<def>_work` (start cyklu), `alembic_win_1/2/3`, `alembic_land`, `alembic_ready`, `helper_recruit`,
`streak_up`, `backfire`, `choir_income`, `card_r7`. `alarm_enter` – jedno tyknięcie zegara, gdy timer robi się
czerwony (`alarm_started`, próg `hourglass.alarm_threshold_s`); tykania w pętli nie ma.

## Tła zakładek, wygrywające linie v4, wielki bęben (24.12.2026)

Robocze, nikt ich jeszcze nie odsłuchał.
- `python3 tools/audio/gen_bed_sfx.py` → `bed/forge_bed_loop.wav` (MASZYNY: kuźnia w oddali, 10 s) i
  `bed/whisper_bed_loop.wav` (SKLEP: szepty bez słów, 12 s). Pętle bez szwu z konstrukcji (warstwy okresowe), w
  imporcie `edit/loop_mode=2`. Mapa zakładka → pętla: `data/audio.json → tab_beds`; na czas zakładki z tłem muzyka gry
  cichnie do zera (`AudioHub.set_tab_bed`, woła `PanelTabs`). Alembik: `ui/alembic_bubble_loop.wav` (szew poprawiony).
- `python3 tools/audio/gen_win_sfx.py` → `v4/`: wygrana linia mała / średnia / duża (`reel_win_tier_1/2/3`, wpisy
  `…_v3` – klucze bez zmian), kolejna linia (`reel_line_step`), doliczenie do licznika (`reel_count_tick`), wielki
  strzał (`reel_big_shot`), wielki bęben bonusu (`reel_drum_spin`, `reel_drum_stop`). Czasy zgrania – w docstringu.
  Bez wpisu zostały: `v3/reel_win_tier_2.wav`, `v3/reel_win_tier_3.wav`, `v3/reel_big_shot.wav`.

## Zdarzenia bez dźwięku – zestaw v6 (01.01.2027)

Autor: „dodaj do wszystkich rzeczy dźwięki i zobaczymy, jak to wyjdzie”. Robocze, nikt ich jeszcze nie odsłuchał.
`python3 tools/audio/gen_event_sfx.py [id…] [--list]` → `v6/` (96 plików; klocki, pogłos i normalizacja jak `ui/`):
sala (start i koniec fali, zapłata, śmierć stwora, kradzież czasu, bomby, dym, bójka), bossowie (wejście, trafienie,
śmierć, zapowiedź, osobny dźwięk każdej umiejętności – `triggers.boss_ability_fired`, nieznana gra `boss_ability`),
eventy (wejście per rodzaj – `triggers.encounter_opened`, wymiana, odbiór, podpis, złe eventy), drzwi, umowy na boku,
Sklep, Alembik, piętra, `sand_out` (koniec czasu – wcześniej wpis bez pliku), dziennik, samouczek, wózek trasy.
Wszystko wpięte danymi (`data/audio.json → triggers`), bez zmian w ekranach; gęste zdarzenia mają `gap_ms` / `max_voices`.
Test: `tests/unit/test_audio_soundtrack.gd` (każdy klucz `AudioHub.play` z kodu i każdy trigger ma plik).

## Chóry demonów – trzej nowi bossowie (02.01.2027)

Autor: „i jakieś takie chóry demonów niech się odzywają”. Robocze, nikt ich jeszcze nie odsłuchał. Ten sam generator
`python3 tools/audio/gen_event_sfx.py [id…]` → `v6/` (klocki `demon_voice`, `demon_choir`, `hum`; czysta synteza,
bez nagrań i bez słów). Dla `storm_wraith`, `chain_brute`, `censer_priest`: `boss_choir_<id>` (wejście, gra obok
`boss_enter` – `triggers.boss_started`, pole `id`), `boss_choir_call_<id>` (krótki akcent na zapowiedź, obok
`boss_warn` – `triggers.boss_ability_announced`, pole `boss`) oraz skutki: `boss_discharge`, `boss_floor_slam`,
`boss_censer_swing` (`triggers.boss_ability_fired`). Test: `test_new_bosses_have_demon_choirs`.

## Intro gry i wbudowanie Maszyny – zestaw v7 (02.01.2027)

Autor: „Intro i animacja budowy maszyny. Tak, dorobić dźwięk.” Robocze, nikt ich jeszcze nie odsłuchał.
`python3 tools/audio/gen_intro_sfx.py [id…] [--list]` → `v7/` (20 plików; te same klocki, pogłos i normalizacja co v6,
czysta synteza, bez nagrań). Czasy zgrania z obrazem – w docstringu generatora.
- Intro (`scripts/ui/intro/shot_*.gd`, `cue`): 16 dźwięków `intro_*` – każdy plik zaczyna się w chwili swojego `cue`;
  pominięcie intra je ucina (`hush`), „Ogranicz ruch” = stojące kadry bez dźwięków ujęć. Stempel tytułu gra `title_stamp`.
- Wbudowanie Maszyny (`scripts/ui/machine_build_fx.gd`): `machine_build_rise` / `_lock` / `_steam` / `_ready`, klatki
  w `data/balance.json → ui.machine_build.cues` (`frame` albo `after_hit` od klatki osiadania), „Ogranicz ruch” –
  sam `reduced_cue`. Zakup dalej gra `build` i dźwięk rodziny (`triggers.machine_built`) – w chwili kliknięcia.
Testy: `test_every_cue_has_a_sound_file` (test_intro_film), `test_cues_have_files_and_fit_the_tape` (test_machine_build_fx).
