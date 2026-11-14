# Dźwięk – lista, triggery, zasady

> Właściciel plików dźwięku: **Animator** (decyzja Reżysera Q-216 w ramach D83, M12). Id, szyny i triggery – **Mechanik** (`data/audio.json`, `AudioHub` w `scripts/main/audio.gd`, spec `docs/mechaniki/ustawienia_i_zapis.md` §5). Wszystkie dźwięki i głośności **ROBOCZE** (status `placeholder`).

## 0. Z18 – czyste dźwięki, zegar, zamek (D211, 14.11.2026)

- **Bez trzeszczenia:** generator `art/audio/gen_sfx.py` nie robi już bitcrusha ani redukcji próbkowania (`crush()` = łagodny dolnoprzepustowy 6 kHz), fale prostokątna i piłokształtna są pasmowo ograniczone (kilka harmonicznych zamiast ostrych skoków), ziarna `crackle()` mają okno Hanna (≥ 4 ms) i dolnoprzepustowy 2,5 kHz, obwiednie wchodzą ≥ 2 ms (`decay`) i każdy plik ma wejście 4 ms / wyjście 25 ms. Źródło: synteza własna (bez nagrań CC0 – Credits bez zmian).
- **Wymienione dźwięki (wszystkie 61 SFX przegenerowane):** szczególnie przerobione – `ui_click`, `ui_back`, `ui_hover` (czyste tony zamiast prostokąta z bitcrushem), `demon_blip_low/mid/high` (trójkąt przez formant zamiast prostokąta 8-bit), `tick` (drewniany „tik” zegara), `alarm_enter` (dwa dzwony zamiast prostokąta), `alarm_loop` (łagodny puls trójkątny), `streak_up` (sinus), `machine_coil_of_fate_work`, `machine_needle_chair_work`, `machine_sand_cage_work`, `machine_glass_walk_work`, `envelope_tear` (bez losowego bramkowania próbek), `card_r7` (miękki połysk). Pozostałe – te same przepisy, ale bez ostrych fal i trzasków.
- **Nowy `ui_lock`** (0,21 s): zatrzask z dwóch krótkich stuków i niskiego „klaku” zasuwy – gra go `PlaqueButton` przy wciśnięciu (wcześniej zastępczo `ui_click`).
- **Mniej końca rozgrywki:** `sand_out` 1,2 s bez echa i bez szumu sypania (ton + jedno uderzenie), `demon_scene` 1,7 s (pomruk + jeden dzwon, bez akordu), `game_won` dwa dzwony zamiast czterech z echem; głośności w `audio.json` niższe (`sand_out` −6, `demon_scene` −6, `game_won` −5, `alarm_enter` −7, `alarm_loop` −14 dB).
- **Zegar:** `tick` gra na nowej szynie **Clock** i tylko gdy piasku zostało ≤ `clock.tick_last_s` = 30 s (`data/audio.json`, ROBOCZE; `AudioHub.clock_audible()`); rytm bez zmian (`balance.audio.tick_s` 1 s, w alarmie `alarm_tick_s` 0,5 s). Suwak **CLOCK / ZEGAR** w Ustawieniach (AUDIO, `ChainSlider`) = `Settings.volume_clock` → szyna Clock.
- Muzyka (`assets/music/`) bez zmian – nie była przegenerowana (pętle mają już łagodne filtry).
- Test: `tests/scenes/test_audio_z18.gd` (zamek, szyna Clock, próg 30 s, suwak, brak „schodków” bitcrusha w plikach WAV).

## 1. Pliki i generator

- Generator: `python3 art/audio/gen_sfx.py` (wszystko, ~1 min) · `… <id> [id…]` · `--sfx` · `--music` · `--list`. Czysty Python 3.9 (bez numpy), deterministyczny (seed = crc32 id). Poprawka dźwięku = zmiana funkcji `sfx_<id>` / `music_<id>` i ponowne uruchomienie; WAV/OGG nie edytujemy ręcznie.
- SFX: `assets/sfx/<id>.wav` – mono, 16 bit, 44,1 kHz, szczyt −12 dBFS, bez clippingu, wejście 2 ms / wyjście 10 ms (bez trzasków).
- Muzyka: `assets/music/<id>.ogg` – Vorbis stereo (natywny koder `ffmpeg`, eksperymentalny; lepszy koder – Q-009), szczyt −12 dBFS, pętla w imporcie (`loop=true`). Brak `ffmpeg` = generator zapisuje WAV (wtedy zmienić `file` w `audio.json`).
- Pętle (`alarm_loop`, 4 muzyczne) liczone kołowo: zdarzenia za końcem zawijają się na początek, częstotliwości dronów = całkowita liczba okresów, filtry dwa przebiegi – szew bez trzasku.
- Po zmianie plików: `godot --headless --import --path .`.

## 2. Zasady

1. **Dźwięk to warstwa wyglądu**: `AudioHub` słucha `EventBus` i czyta stan; nic w logice gry nie zależy od dźwięku. Brak pliku = cisza bez błędu.
2. **Ciężko i nisko, piwnica**: uderzenia z niskim „ciałem” (60–120 Hz), metal nieharmoniczny, krótkie echo zamiast pogłosu hali. Lekki bitcrush tylko w UI, blipach i alarmie (pikselowy charakter).
3. **Szczyt plików −12 dBFS**, różnice głośności między dźwiękami robi `volume_db` w `audio.json` (Animator może stroić – to nie balans), szyny `Master/Music/SFX/Voice` z ustawień.
4. **Krzyk** (`machine_hit_kill`) jest filtrowany (stłumiony dolnoprzepustowym, bez realistycznego głosu) i **nie ma wariantu `_reduced`** – krew to obraz (ROBOCZE M12, brief). Zmiana tej zasady = decyzja autora i nowy id u Mechanika.
5. **Rzadkość Kart słychać** (D8j): `card_r4`–`card_r7` rosną liczbą nut (2/3/5/7), r6–r7 dodają dzwon, r7 iskrzenie; `card_bad` = dysonans.
6. **Alarm** (`alarm_enter`) tylko przy zagrożeniu; `alarm_loop` ma pętlę w imporcie – kto go gra, musi go zatrzymać (dziś nikt go nie gra – Q-226).
7. Bez cytatów z prawdziwych utworów, marek, sampli; nic ze znaków „Piły”.
8. Wariacja wysokości (`pitch_var`) – własny RNG audio, nie strumień `Rng` gry.

## 3. Efekty (60)

| id | szyna | długość | `volume_db` | trigger | brzmienie |
| --- | --- | --- | --- | --- | --- |
| `tick` | SFX | 0.03 s | -8 | UI / `AudioHub` wprost | klik drewna + krótki ton (tykanie klepsydry) |
| `alarm_enter` | SFX | 0.50 s | -4 | `alarm_started` | dwutonowy „bek” kwadratu w dół + uderzenie |
| `alarm_loop` | SFX | 1.00 s | -10 | UI / `AudioHub` wprost | pulsujący niski kwadrat 110 Hz, 2 impulsy/s (pętla) |
| `sand_out` | SFX | 2.62 s | -2 | `sand_out` | osypujący się piasek, ton opadający o oktawę, głuche uderzenie, echo |
| `machine_acid_vat_work` | SFX | 1.40 s | -8 | `machine_cycle_started` (szablon) | bulgotanie (bąble w górę) + syk |
| `machine_blood_jar_work` | SFX | 1.27 s | -8 | `machine_cycle_started` (szablon) | chlupot (niskie „glug” w dół) + kropla |
| `machine_breath_chamber_work` | SFX | 1.50 s | -8 | `machine_cycle_started` (szablon) | syk gazu (pasmo w górę) + buczenie 60 Hz |
| `machine_cage_of_shame_work` | SFX | 1.06 s | -8 | `machine_cycle_started` (szablon) | brzęk łańcuchów + skrzypienie klatki |
| `machine_clock_collar_work` | SFX | 1.45 s | -8 | `machine_cycle_started` (szablon) | szybkie tik-tak mechanizmu + sprężyna |
| `machine_coil_of_fate_work` | SFX | 1.20 s | -8 | `machine_cycle_started` (szablon) | brzęczenie prądu + trzaski iskier |
| `machine_glass_walk_work` | SFX | 1.09 s | -8 | `machine_cycle_started` (szablon) | chrzęst szkła (4 kroki) + brzęki odłamków |
| `machine_great_wheel_work` | SFX | 1.60 s | -8 | `machine_cycle_started` (szablon) | grzechotka zwalniającego koła + skrzypienie osi |
| `machine_iron_maiden_work` | SFX | 1.58 s | -8 | `machine_cycle_started` (szablon) | skrzypienie drzwi → trzask metalu, echo |
| `machine_key_chest_work` | SFX | 1.05 s | -8 | `machine_cycle_started` (szablon) | dwa kliknięcia zamka, brzęk, skrzypienie wieka |
| `machine_needle_chair_work` | SFX | 1.20 s | -8 | `machine_cycle_started` (szablon) | warkot mechanizmu + 6 ukłuć igieł |
| `machine_sand_cage_work` | SFX | 1.50 s | -8 | `machine_cycle_started` (szablon) | sypiący się piasek (ziarna) + szum |
| `machine_hit_kill` | SFX | 0.78 s | -3 | `victim_died` | mokre uderzenie + **krzyk filtrowany** (piła, glissando, formant „a”, dolnoprzepustowy 2,6 kHz) |
| `machine_hit_spare` | SFX | 1.40 s | -4 | `victim_spared` | łagodne arpeggio w górę (ulga) + echo |
| `backfire` | SFX | 1.23 s | -3 | `machine_backfired` | trzask + niski huk + metal, echo |
| `victim_fall` | SFX | 0.63 s | -8 | `victim_arrived` rare=false, marked=false | świst w dół + upadek |
| `victim_rare_fall` | SFX | 1.81 s | -5 | `victim_arrived` rare=true | upadek + jasny dzwon (rzadki) |
| `victim_marked` | SFX | 1.73 s | -5 | `victim_arrived` marked=true | upadek + niski dzwon (naznaczony) |
| `loot_blood` | SFX | 0.15 s | -8 | `currency_changed` currency=blood, source=machine | mokre „plink” (Krew z Maszyny) |
| `loot_souls` | SFX | 0.72 s | -8 | `currency_changed` currency=souls, source=machine | dwa ciche dzwonki (Dusze z Maszyny) |
| `streak_up` | SFX | 0.22 s | -6 | `streak_changed` reason=kill | dwie nuty w górę (seria) |
| `build` | SFX | 0.61 s | -4 | `machine_built` free=false | 3 uderzenia młotka w metal |
| `dismantle` | SFX | 0.80 s | -4 | `machine_dismantled` | opadające brzęki + upadek |
| `schematic_buy` | SFX | 0.64 s | -5 | `schematic_bought` source=buy | szelest pergaminu, skrobanie pióra, stuk |
| `offer_show` | SFX | 1.40 s | -5 | `demon_offer_shown` | narastający niski akord demona (piła, filtr) |
| `envelope_buy` | SFX | 0.30 s | -5 | `envelope_bought` | stuk + szelest papieru |
| `envelope_tear` | SFX | 0.40 s | -4 | `envelope_torn` | darcie papieru |
| `card_flip` | SFX | 0.08 s | -5 | `card_revealed` (inne rzadkości) | trzask karty |
| `card_r4` | SFX | 1.31 s | -4 | `card_revealed` rarity=4 | karta + 2 nuty |
| `card_r5` | SFX | 1.39 s | -3 | `card_revealed` rarity=5 | karta + 3 nuty |
| `card_r6` | SFX | 1.55 s | -2 | `card_revealed` rarity=6 | karta + 5 nut + dzwon |
| `card_r7` | SFX | 2.05 s | -1 | `card_revealed` rarity=7 | karta + 7 nut, dzwon, iskrzenie, uderzenie |
| `card_bad` | SFX | 0.84 s | -3 | `card_revealed` is_bad=true | karta + dysonans (pryma, sekunda mała, tryton) |
| `card_burn` | SFX | 1.00 s | -5 | `card_burned` | świst + ogień |
| `hand_play` | SFX | 0.12 s | -4 | `card_played` | klaśnięcie karty o stół |
| `counter_buy` | SFX | 0.72 s | -5 | `counter_bought` | brzęk monet + dzwonek Lady |
| `crystal_insert` | SFX | 0.75 s | -4 | `crystal_inserted` | szklany klik + buczenie kryształu |
| `trophy_drop` | SFX | 0.29 s | -5 | `trophy_added` | kościany stuk, odbicie |
| `trophy_burn` | SFX | 1.20 s | -4 | `trophy_burnt` | ryk ognia w Piecu |
| `hook_hang` | SFX | 0.60 s | -5 | `trophy_hung` | brzęk haka + skrzypienie |
| `choir_income` | SFX | 1.00 s | -10 | `choir_income` | krótkie „ooo” trzech głosów (formant) |
| `alembic_ready` | SFX | 1.25 s | -5 | `alembic_ready` | bąble + dzwonek |
| `helper_recruit` | SFX | 2.20 s | -4 | `helper_recruited` | niski gong + dwie nuty |
| `years_up` | SFX | 2.55 s | -6 | `years_changed` | dzwon zegara (Lata), echo |
| `unrest` | SFX | 1.20 s | -2 | `unrest_stage` | pomruk tłumu (szum + warczenie) |
| `shackle_pick` | SFX | 0.70 s | -3 | `shackle_picked` | ciężkie łańcuchy + upadek |
| `demon_scene` | SFX | 3.10 s | -2 | `demon_scene_started` | dudnienie, dysonansowy pad, dzwon |
| `game_won` | SFX | 3.42 s | -1 | `game_won` | akord dzwonów (finał) |
| `scar_carve` | SFX | 0.52 s | -4 | `perk_carved` | stuk + skrobanie ostrza |
| `tree_reset` | SFX | 1.25 s | -4 | `tree_reset` | świst w górę + uderzenie |
| `ui_click` | SFX | 0.04 s | -8 | UI / `AudioHub` wprost | krótki blip |
| `ui_hover` | SFX | 0.03 s | -14 | UI / `AudioHub` wprost | cichy ton |
| `ui_back` | SFX | 0.08 s | -8 | UI / `AudioHub` wprost | dwa blipy w dół |
| `demon_blip_low` | Voice | 0.07 s | -8 | UI / `AudioHub` wprost | blip głosu demona (kwadrat + formant), niski |
| `demon_blip_mid` | Voice | 0.07 s | -8 | UI / `AudioHub` wprost | blip głosu demona, średni |
| `demon_blip_high` | Voice | 0.07 s | -8 | UI / `AudioHub` wprost | blip głosu demona, wysoki |

## 4. Muzyka (4 pętle)

| id | `volume_db` | ekrany (`screen_changed`) |
| --- | --- | --- |
| `menu_loop` | -8 | `content_warning`, `intro`, `main_menu`, `credits` |
| `cellar_loop` | -8 | `cellar` |
| `backroom_loop` | -8 | `backroom`, `counter`, `hooks`, `chapel`, `choir`, `alembic` |
| `summary_loop` | -8 | `life_summary`, `scar_tree`, `character_unlock`, `character_select`, `pact_choice` |

Charakter: `menu_loop` – dron A + powolne arpeggio moll (trójkąt); `cellar_loop` – 100 BPM, „serce maszyny” (uderzenia), bas, krople; `backroom_loop` – niski dron, skrzypienia, dzwony; `summary_loop` – smutne akordy (piła przez filtr), dzwon co 8 s.

## 5. Do zrobienia (po MVP / M14)

- Lepszy koder OGG (Q-009), głośności po odsłuchu autora (status `ok` po akceptacji).
- Ewentualne warianty: kilka wersji krzyku i uderzeń (losowane), `tick` w alarmie wyżej.
