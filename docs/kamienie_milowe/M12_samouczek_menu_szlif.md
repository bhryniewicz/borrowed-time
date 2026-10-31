# M12 – Samouczek, menu, ustawienia, dźwięk, lokalizacja, szlif

**Szacunek:** 4 dni · **Gałąź:** `m12-szlif` · **Zależy od:** M10, M11 · **Test z autorem:** #4 (45 min, pełna gra od zera z włączonym samouczkiem; drugi gracz-nowicjusz jeśli dostępny)

---

## 1. Cel

Gra „do pokazania”: `TutorialSystem` w pełni (wszystkie kwestie z M1–M11 zebrane w `data/tutorial.json` i `../mechaniki/14_samouczki.md`, flagi, kolejność, warunki, „pomiń samouczek”, pierwsze życie ~3 min uczy pętli), **Menu główne / Ustawienia / Intro / Menu pauzy / Dymek samouczka w HD** (dotąd renderowane 640×360 – W4 „do przeróbki na HD”), **ostrzeżenie o treściach** (gore, PEGI 18) raz na instalację, **wybór Kręgu** (po pierwszej wygranej), **dźwięk** (tykanie, alarm, mechanizmy 12 Maszyn, krzyk filtrowany, papier Kopert, rzadkości 5/6/7, rzadcy, demon mówi), **muzyka** (2–3 pętle BeepBox: Piwnica, Zaplecze/Lada, podsumowanie), **lokalizacja PL/EN** (`tr()` wszędzie, `strings.csv` kompletne, przełącznik w ustawieniach, polskie znaki przez fallback), **„ogranicz ruch”** w każdym elemencie, **wstrząsy ekranu** (hit-stop 0,08 s wizualny, wstrząs 1–2 px całymi pikselami, off w ustawieniach), **suwak krwi** w ustawieniach (`full`/`reduced`) działający na żywo, **wielkość okna/pełny ekran/vsync**, **zapis Run w toku** (kontynuacja życia po wyjściu – **tak, `CONTINUE` w menu**, D29), ekran końcowy życia → menu, przegląd wszystkich ekranów pod kątem spójności z systemem designu, `assets.json` bez `placeholder` w elementach widocznych (albo lista do grafika po MVP).

## 2. Zakres

**Wchodzi:**
- `TutorialSystem` pełny: `data/tutorial.json` z ~70 flagami (M1: 3, M2: 7, M3: 4, M4: 7, M5: 8, M6: 9, M7: 10, M8: 12, M9: 9, M10: 3, M11: 2 + M12: `FIRST_MENU`, `FIRST_SETTINGS_BLOOD`), każda: `flag`, `key`, `when` (zdarzenie + warunek), `priority`, `screen` (gdzie może się pokazać), `once_per: game|life` (wszystkie `game` – T1; `DEMON_*` zdarzeniowe są poza samouczkiem), `skippable`; kolejka z priorytetem; max 1 dymek naraz, oferta ma pierwszeństwo (W2); `skip_all()` z ustawień (`Settings.tutorial_skip`) i `reset_tutorial()` (ustawienia → „Pokaż samouczek ponownie”); pierwsze życie: `balance.tutorial.first_life` – **ROBOCZE: bez zmian w balansie; 3:00 + 4 Złomu + Skrzynia Kluczy daje ~3 min** (Analityk potwierdza bot `nowicjusz`).
- **Menu główne** HD: tytuł (robocza nazwa `BORROWED TIME` zostaje – D11; Steam sprawdzić w M14), `CONTINUE` (jeśli zapis Run), `NEW LIFE` / `BEGIN`, `SCAR TREE`, `CIRCLE: I ▾` (po wygranej), `SETTINGS`, `CREDITS`, `QUIT`; tło: Piwnica z daleka (żarówka, klepsydra), muzyka; wersja w rogu.
- **Ostrzeżenie o treściach** (pierwsze uruchomienie): `THIS GAME CONTAINS GRAPHIC VIOLENCE AND GORE · 18+`, suwak krwi od razu do wyboru, `I UNDERSTAND`; `Settings.content_warning_seen`.
- **Intro** (po ostrzeżeniu, raz; `SKIP`): 4–6 plansz tekstowych z demonem (umowa, klepsydra, piwnica) – teksty robocze (D11: robocze zostają), pixel ilustracje proste (grafik) – **ROBOCZE: tekst na czarnym + demon ×4**.
- **Ustawienia**: zakładki `GAME` (Blood: Full/Reduced z podglądem, Tutorial: On/Off/Reset, Language: EN/PL, Screen shake, Reduce motion, Circle select (po wygranej)), `VIDEO` (Fullscreen, Window size 1280×720/1600×900/1920×1080, VSync, **Integer scale: Off/On** – D27: domyślnie `aspect=expand` bez pasów; `On` = `scale_mode=integer` z pasami), `AUDIO` (Master, Music, SFX, Demon voice (blips)), `CONTROLS` (lista skrótów: Esc, M, C, F11, Q/E, ← →; bez rebindingu w MVP), `BACK`; zapis `settings.cfg` natychmiast.
- **Menu pauzy** (Esc w Piwnicy/Zapleczu): pauza `&"menu"`, `RESUME`, `SETTINGS`, `SCAR TREE` (podgląd, bez zakupów? – **ROBOCZE: pełny, bo Blizny wydaje się między życiami – disabled `CARVE` w trakcie życia**), `MAIN MENU` (zapis Run), `QUIT`; tło Piwnicy przyciemnione ditherem + paski pauzy.
- **Dymek samouczka HD** – już jest (`demon_speech` M1); dopracowanie: pisanie literka po literce z dźwiękiem blipów, `SKIP` na klik, wskaźnik (strzałka) na element, o którym mowa (opcjonalnie: `hint_target` w `tutorial.json` → UI podświetla np. Zsyp, przycisk HAND) – ROBOCZE wchodzi.
- **Dźwięk**: `AudioSystem` (autoload `Audio`): `play(id, pos?)`, szyny Master/Music/SFX/Voice; dźwięki z `data/audio.json` (id → plik, głośność, wariacje pitch ±5% przez `Rng.stream(&"audio")`? – **nie: audio ma własny RNG, nie strumień gry**); lista: `tick` (co sekundę, tylko w alarmie szybciej), `alarm_enter`, `alarm_loop`, `sand_out`, `machine_<id>_work` ×12 (pętla krótka), `machine_hit_kill` (filtrowany krzyk + mechanizm; `_reduced` wariant bez krzyku? – **ROBOCZE: ten sam, krew to obraz**), `machine_hit_spare`, `backfire`, `victim_fall`, `victim_rare_fall`, `victim_marked`, `loot_blood`, `loot_souls`, `streak_up`, `build`, `dismantle`, `schematic_buy`, `offer_show`, `envelope_buy`, `envelope_tear`, `card_flip`, `card_r4/r5/r6/r7`, `card_bad`, `card_burn`, `hand_play`, `counter_buy`, `crystal_insert`, `trophy_drop`, `trophy_burn`, `hook_hang`, `choir_income`, `alembic_ready`, `helper_recruit`, `years_up`, `unrest`, `shackle_pick`, `demon_scene`, `game_won`, `scar_carve`, `tree_reset`, `ui_click`, `ui_hover`, `ui_back`, `demon_blip` (3 wysokości); generowane jsfxr/ChipTone przez grafika/animatora? – **właściciel dźwięku: animator** (ruch i rytm; brak osobnego agenta) z pomocą promotora narzędziowo; muzyka: 3 pętle BeepBox (`cellar_loop`, `backroom_loop`, `summary_loop`) + `menu_loop`; crossfade krokowy (bez płynnych krzywych – skok głośności w 4 krokach).
- **Lokalizacja**: audyt `tr()` (harness: grep literałów w `scenes/*.tscn` `text = "` bez `tr` → błąd; wyjątki: liczby, `·`, `×`), `strings.csv` PL dla wszystkich kluczy (projektant perków: teksty treści; kustosz: UI? – **UI PL pisze mechanik/grafik przy tworzeniu, kustosz audytuje spójność ze słownikiem**), `Settings.locale` → `TranslationServer.set_locale`; polskie znaki w Silkscreen przez fallback (sprawdzić wszystkie nagłówki); długości PL (dłuższe) – `autowrap`/skróty.
- **Ogranicz ruch**: audyt wszystkich `AnimatedSprite2D`/efektów (`Settings.reduce_motion` → pierwsza klatka, bez wstrząsu, bez drgania, holo statyczny, latające klepsydry stoją, wjazdy od razu); harness: każdy `*.gd` w `scripts/ui` z `AnimatedSprite2D` musi odwoływać się do `Settings.reduce_motion` (ostrzeżenie).
- **Wstrząsy/hit-stop**: `ScreenFX` (CanvasLayer): `shake(px, frames)` całymi pikselami przez `Camera2D.offset` (max 2 px), `hit_stop(0.08 s)` – zamraża **tylko** `AnimatedSprite2D` i cząsteczki (`Engine.time_scale` NIE – logika musi iść; UI `process_mode` na warstwie świata); wywoływane z UI na `victim_died`, `card_revealed r6`, `backfire`; off przy `screen_shake = false`.
- **Suwak krwi** w ustawieniach: natychmiastowe `settings_changed` → wszystkie `BloodStain`, animacje `_reduced`, ikony Kaplicy, Trofea, iskry, plansze (`ScreenLifeSummary` bez `blood`? – tło `blood` zostaje: to kolor UI, nie krew – decyzja grafika), podgląd w ustawieniach (kafel z Klatką z Piaskiem w obu wariantach).
- **Zapis Run w toku** (D29: tak): `Save.save_run()` co 60 s gry i przy `MAIN MENU`/`QUIT`; `Run.to_dict()/from_dict()` wszystkich systemów (każdy system `to_dict/from_dict`) + `Rng.state()`; `CONTINUE` w menu; po śmierci zapis Run kasowany; headless wyłączone; **duże** – mechanik szacuje czas; zakres zatwierdzony (D29).
- **Wybór Kręgu**: ustawienia/menu `CIRCLE I…n` (≤ `Meta.circle_unlocked`); `Run.circle`.
- **Debug**: F1–F10 tylko `OS.is_debug_build()`; w release `debug_*` akcje nieobecne; `--sim` działa w release (potrzebne Analitykowi na buildzie – M14).
- **Przegląd ekranów**: grafik przechodzi wszystkie 20+ ekranów z listą kontrolną systemu designu (krawędzie `ink`, cienie, brak zaokrągleń/gradientów/alfa, typografia HD, kolory ról `alarm`/`grace`), `docs/grafika/audyt_M12.md`; `assets.json` status `placeholder` → lista „po MVP”.
- **Promotor**: 15 s nagrania → wersje robocze (po tym kamieniu gra wygląda jak gra).
- Akcje: `open_menu`, `resume`, `main_menu`, `quit`, `set_setting {key, value}` (przez `Settings`, nie `GameAPI`? – ustawienia nie są decyzją gry → `Settings.set_value` bezpośrednio z UI – dozwolony wyjątek w harnessie), `skip_tutorial`, `continue_run`, `select_circle {n}`.

**NIE wchodzi:** rebinding klawiszy, pad (podstawowa nawigacja UI pad – **ROBOCZE: tylko klawiatura+mysz w MVP; pad w M14 jeśli Steam Deck**), zakończenia narracyjne i głos demona docelowy (po MVP – D11), więcej języków, osiągnięcia (M14), docelowe grafiki (po MVP), docelowa muzyka (kompozytor po MVP).

## 3. Zależności

M10, M11 (wszystkie ekrany istnieją). System designu: „Menu i samouczki” (render 640×360 – wzór treści), tokeny, `PausedBadge`, `DemonSpeech`.

## 4. Mechaniki

- `../DECYZJE.md`: T1, T2, F4 (suwak krwi), W4, F13 (PL/EN), C1 (pauza menu), D8j (dźwięki rzadkości osobne), D11, D27, D29.
- `../mechaniki/14_samouczki.md` (pełny – zbiera wszystkie kwestie z M1–M11), `mechaniki/ustawienia_i_zapis.md` (nowy).

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `data/tutorial.json` (pełny) | ~72 wpisy: `{flag, key, when: {event, cond}, priority, screen, hint_target, skippable}`; kolejność priorytetów: oferty > zdarzenia krytyczne (alarm, śmierć) > nowości |
| `scripts/systems/tutorial_system.gd` (pełny) | kolejka z priorytetem, `hint_target` → emit `tutorial_hint {target}` (UI podświetla), `skip_all`, `reset`, `Settings.tutorial_skip` respektowane (nowe flagi nie pokazują się, ale są zapisywane jako widziane? – **nie: skip = nie pokazuj i nie zapisuj; Reset = wyczyść flagi**), `is_first_life()` |
| `scripts/autoload/audio.gd` | `Audio.play(id, opts)`, `play_music(id)`, `stop_music()`, szyny, `data/audio.json`, pula `AudioStreamPlayer` ×16, własny `RandomNumberGenerator` do wariacji, głośności z `Settings`; słucha `EventBus` (mapa zdarzenie → dźwięk w `audio.json → triggers`) – dzięki temu systemy nie znają audio |
| `data/audio.json` | `{"sounds": {"tick": {"file": "assets/sfx/tick.wav", "bus": "SFX", "volume_db": -6, "pitch_var": 0.03}, …}, "music": {"cellar_loop": "assets/music/cellar.ogg", …}, "triggers": {"victim_died": "machine_hit_kill", "card_revealed": {"by": "rarity", "map": {"4":"card_r4","5":"card_r5","6":"card_r6","7":"card_r7"}, "bad": "card_bad"}, …}}` |
| `assets/sfx/*.wav` (~60), `assets/music/*.ogg` (4) | animator (jsfxr/ChipTone/BeepBox); licencje własne |
| `scripts/ui/screen_fx.gd` + `scenes/ui/screen_fx.tscn` | `shake`, `hit_stop`, `flash_frame(color)` (rama alarm), respektuje `Settings` |
| `scenes/screens/menu/main_menu.tscn` + `.gd` | HD; przyciski; `CONTINUE` gdy `Save.has_run()`; `CIRCLE` dropdown (lista `I..n`); tło (grafik); muzyka `menu_loop` |
| `scenes/screens/menu/content_warning.tscn` | raz; suwak krwi; `I UNDERSTAND` |
| `scenes/screens/menu/intro.tscn` + `.gd` | plansze z `data/intro.json` (`[{text_key, image}]`), `NEXT`/`SKIP`, demon ×4, pisanie literka po literce |
| `scenes/screens/menu/settings.tscn` + `.gd` | zakładki; każda kontrolka → `Settings.set_value`; podgląd krwi (dwa kafle `machine_view` Klatka z Piaskiem `work` i `work_reduced`); `RESET TUTORIAL`; `CIRCLE`; `BACK` |
| `scenes/screens/menu/pause_menu.tscn` + `.gd` | Esc; pauza `&"menu"`; tło dither + paski; `RESUME`, `SETTINGS`, `SCAR TREE` (podgląd), `MAIN MENU` (zapis), `QUIT` |
| `scenes/screens/menu/credits.tscn` | autor, agenci, fonty OFL, narzędzia; przewijanie skokowe |
| `scripts/ui/screen_router.gd` (zmiana) | menu jako ekran startowy; `Esc` → pause_menu w Piwnicy/Zapleczu, `back()` w innych; `main_menu` → `Save.save_run()` + `GameAPI.suspend()` |
| `scripts/autoload/save.gd` (zmiana) | `save_run()`, `load_run() -> bool`, `clear_run()`, `has_run()`; format: `{version, meta, run: {systems: {hourglass:{…}, floor:{…}, …}, rng: Rng.state(), tick}}`; autosave co 60 s gry (ticki) – zapis jest I/O w autoloadzie `Save` (dozwolony), wyzwalany z `Run.tick()` przez licznik; migracje |
| każdy `scripts/systems/*_system.gd` (zmiana) | `to_dict() -> Dictionary`, `from_dict(d)` (serializacja instancji: Maszyny, ofiary, pomocnicy, Ocaleni, Trofea, sesja Koperty? – **sesja otwierania nie jest zapisywana: zapis blokowany w pauzach decyzyjnych → `save_run` tylko gdy `not Hourglass.is_paused()` lub powód `menu`; przy `MAIN MENU` z otwartym ekranem decyzji ekran jest najpierw zamykany: Koperta – `TAKE` wymuszone? → ROBOCZE: `MAIN MENU` niedostępne na ekranach decyzji poza pauzą menu**) |
| `scripts/autoload/game_api.gd` (zmiana) | `suspend()` / `resume_from_save()`; akcje `continue_run`, `select_circle`, `skip_tutorial`; stan `&"menu"` |
| `scripts/autoload/settings.gd` (zmiana) | nowe klucze: `tutorial_skip`, `content_warning_seen`, `intro_seen`, `window_size`, `vsync`, `volume_voice`, `circle`; `apply_video()` |
| `locale/strings.csv` (pełny audyt) | wszystkie klucze EN+PL; `tools/harness/check_strings.py` (klucze użyte w kodzie/scenach vs CSV; puste PL = błąd) |
| `tools/harness/harness.py` (zmiana) | nowe kontrole: literały tekstu w `.tscn`, `reduce_motion` w skryptach UI z animacjami, `blood_mode` w elementach z `assets.json category Gore`, `check_strings.py`, brak `debug_` w release (`export_presets` feature) |
| `assets/sprites/menu/*` (tło menu, logo robocze, plansze intro ×5, ikony ustawień, podgląd krwi), `assets/theme/main_theme.tres` (zmiana: `OptionButton`, `HSlider`, `CheckBox` warianty HD) | grafik |
| `assets/anim/menu/*` (żarówka menu, klepsydra tytułowa), blipy demona | animator |
| `data/intro.json`, `data/credits.json` | treść (projektant perków teksty; kustosz dane credits) |
| `docs/mechaniki/14_samouczki.md` (pełny), `ustawienia_i_zapis.md`, `API.md`; `docs/grafika/audyt_M12.md`; `docs/perki/teksty_demona.md` (wszystkie kwestie, ton) | spec |
| `tests/unit/test_tutorial_full.gd`, `test_audio_triggers.gd`, `test_save_run_roundtrip.gd`, `test_settings.gd`, `test_strings_complete.gd`; `tests/sim/test_novice_first_life.gd` | §12 |

## 6. Dane

`tutorial.json` ~72 wpisów (zebrane z kamieni). `audio.json` ~60 dźwięków + 4 pętle + triggery. `intro.json` 5 plansz. `balance.json → tutorial: {first_speech_delay_s, speech_ttl_s, blip_chars_per_s: 33, hint_pulse_s: 10}`, `audio: {crossfade_steps: 4, crossfade_s: 1}`, `save: {autosave_every_s: 60}`.

## 7. Logika krok po kroku

1. **Boot:** `Settings.load()`; `content_warning_seen` false → ekran ostrzeżenia → `intro_seen` false → Intro → Menu. `Save.load_meta()`; `Save.has_run()` → `CONTINUE` aktywny.
2. **Menu → `BEGIN`:** jak M11 (wybór postaci lub od razu); `CIRCLE` z ustawień/menu → `Run.circle`. `CONTINUE` → `Save.load_run()` → `from_dict` wszystkich systemów → `Rng.restore` → `resume_from_save()` → Piwnica (dymek `DEMON_RESUME`).
3. **Samouczek:** `TutorialSystem.on_event(name, payload)` → znajdź wpisy z `when.event == name` i `cond` spełnionym i flaga nieustawiona i `not Settings.tutorial_skip` → kolejka wg priorytetu; `tick()` → jeśli brak dymka/oferty → pokaż najważniejszy; flaga zapisana przy pokazaniu; `hint_target` → UI podświetla element pulsem 10 s (`alarm`? – nie: `bone` obrys); `skippable` → klik zamyka.
4. **Pauza menu:** Esc → `push_pause(&"menu")`; `RESUME` → pop; `MAIN MENU` → `save_run()` (jeśli dozwolone) → `suspend()` → menu; `QUIT` → zapis → `get_tree().quit()`; `NOTIFICATION_WM_CLOSE_REQUEST` → zapis.
5. **Autosave:** `Run.tick()` co `autosave_every_s` (gdy `not is_paused()`) → `Save.save_run()` (deferred, poza tickiem – I/O w `Save`, wyzwolone `call_deferred`; w headless wyłączone).
6. **Śmierć/wygrana:** `Save.clear_run()`; po podsumowaniu → `BEGIN LIFE` lub `MAIN MENU` (przycisk dodany w podsumowaniu).
7. **Audio:** `Audio` nasłuchuje `EventBus` wg `triggers`; `tick` w alarmie co 0,5 s; muzyka per ekran (router emituje `screen_changed` → `Audio.music_for(screen)`); głośności z `Settings` na żywo; `demon_blip` przy pisaniu dymka (UI woła `Audio.play`).
8. **Ustawienia na żywo:** `settings_changed` → `BloodStain`, `machine_view` (podmiana `work`↔`work_reduced` nawet w trakcie – od następnego cyklu), `ScreenFX`, `Audio`, `TranslationServer`, okno.
9. **Lokalizacja:** `tr()` wszędzie; `Settings.locale` → `TranslationServer.set_locale("pl")`; `strings.csv` importowane jako `Translation` (Godot CSV import); teksty dynamiczne przez `tr("KEY").format({…})`.
10. **available_actions:** `menu` stan: `begin_life`, `continue_run`, `select_circle`, `open_settings`…; w Piwnicy `open_menu`; boty ignorują (poza `continue_run` w teście zapisu).

## 8. UI / ekrany

- Makiety: „Menu i samouczki” (640×360 – wzór treści, **grafik robi HD makiety 5 ekranów** przez `/design` → system designu, krótka pętla z autorem), `PausedBadge`, `DemonSpeech`.
- Komponenty: `MenuButton` (ButtonPrimary/Secondary duże), `SettingRow` (label + kontrolka), `BloodPreview`, `IntroPanel`, `Credits`.
- Pokazać: ostrzeżenie → intro → menu → gra; Esc menu pauzy; ustawienia działają na żywo (krew, ruch, język, głośność, okno); `CONTINUE` po wyjściu w trakcie życia; samouczek od zera (wszystkie dymki w pierwszych 2–3 życiach), `RESET TUTORIAL`; dźwięki i muzyka; wstrząsy; PL w całej grze.
- Zaślepki: docelowe grafiki menu/intro (robocze), docelowa muzyka, głos demona (blipy), zakończenia narracyjne (po MVP – D11), pad.

## 9. Grafika i animacje

- **W systemie designu:** renders menu/ustawień/intro/pauzy/dymka 640×360 (treść), tokeny, komponenty UI.
- **Grafik dorabia:** 5 ekranów HD (makiety → sceny), tło menu (Piwnica z daleka), logo robocze, plansze intro ×5 (proste), kontrolki Theme HD (`OptionButton`, `HSlider` z uchwytem 16 px, `CheckBox` kwadrat 24 px), podgląd krwi, ikony ustawień, `audyt_M12.md` (lista poprawek na wszystkich ekranach + wykonanie), lista `placeholder` → „po MVP”. System designu: Ekrany „Menu i samouczki – HD, w grze M12”.
- **Animator:** **dźwięk** (jsfxr/ChipTone ~60 efektów w stylu 8-bit, krótkie; krzyk filtrowany – syntetyczny, nie sample; BeepBox 4 pętle 60–90 s), żarówka/klepsydra w menu, blipy demona (3), `hint_pulse` 2 kl.; tabela `docs/grafika/dzwiek.md` (id, plik, długość, kiedy); wszystkie `reduce_motion` warianty sprawdzone.

## 10. Samouczek

Pełna lista (~72) w `../mechaniki/14_samouczki.md` z kolumnami: flaga, kwestia EN/PL, zdarzenie, warunek, kamień, `hint_target`. Nowe w M12: `FIRST_MENU` (po pierwszym powrocie do menu – demon nie mówi w menu; → pominąć), `FIRST_SETTINGS_BLOOD` (pominąć). Zasady: raz na grę, nie blokuje, nie pauzuje; `Settings.tutorial_skip`; `RESET TUTORIAL`. Pierwsze życie ok. 3 min uczy: fala → Maszyna → łup → śmierć → Blizny → perk (potwierdza bot `nowicjusz` i test z autorem #4).

## 11. Zadania per agent

1. **Mechanik:** `TutorialSystem` pełny, `Audio` (szkielet i triggery), `ScreenFX` logika zamrażania (UI, ale kontrakt), `Save.save_run/load_run` + `to_dict/from_dict` we wszystkich systemach (największa praca), `Settings` rozszerzenie, router menu, akcje, release bez debug, `samouczki.md`, `ustawienia_i_zapis.md`, `API.md`, harness nowe kontrole. Kolejka: zapis Run – zakres i ryzyko (decyzja autora), `MAIN MENU` na ekranach decyzji.
2. **Projektant perków:** wszystkie kwestie demona przegląd tonu i PL (`docs/perki/teksty_demona.md`), `intro.json` teksty (robocze, D11), PL dla treści (`PERK_*`, `CARD_*`, `MACHINE_*`, `SHACKLE_*`, `NODE_*`, `CHAR_*`), propozycja 2–3 zakończeń do Propozycji.
3. **Grafik:** makiety 5 ekranów → sceny, Theme kontrolki, tła, intro, podgląd krwi, audyt wszystkich ekranów i poprawki, `assets.json` porządek, PL długości (autowrap), system designu.
4. **Animator:** dźwięki + muzyka robocza, `audio.json` wpisy plików, animacje menu, blipy, audyt `reduce_motion`; sekcja „Dźwięk” w systemie designu (nowa) i Animacje.
5. **Recenzent:** harness nowe kontrole przechodzą; żadnego `tr()`-less tekstu; `Engine.time_scale` nieużywany; zapis Run round-trip deterministyczny (snapshot przed = po); release nie ma `debug_*`; `blood_mode`/`reduce_motion` w 100% elementów; `docs/recenzje/M12.md`.
6. **Kustosz:** `STAN.md` („MVP grywalne”), słownik finalny (audyt całości: kod vs słownik), `credits.json`, `DECYZJE.md` porządek (wszystkie ROBOCZE z M1–M12 zebrane w jednej tabeli dla autora – **sesja decyzyjna z autorem**), **test z autorem #4** (45 min od zera + nowicjusz), brief M13.
7. **Analityk:** bot `nowicjusz` (opóźnienia decyzji 2–6 s, błędy: 20% ofiar do złej Maszyny, nie kupuje Upustu do 2. życia, nie otwiera Zaplecza do 3. życia) – pierwsze życie ≈ 3 min? (`first_life_s` cel 150–240); **pełna regresja** wszystkich scenariuszy `regresja/` po zmianach M12 (zapis Run nie zmienia logiki – sprawdzić determinizm `save → load → continue` = ciągły przebieg); metryka `tutorial_flags_seen_by_life` (ile dymków w życiu 1/2/3 – alarm: > 15 w życiu 1 = zalew); scenariusz `kampania` nowicjusz 10 żyć (krzywa długości życia dla nowego gracza vs cele D7: życie 1 3–4 min, życie 10 10–15 min); `LOG.md`; przygotowanie do M13: lista braków w zdarzeniach/akcjach dla 9 profili botów → `KOLEJKA.md`.

## 12. Testy

- `test_tutorial_full.gd`: `test_all_flags_have_keys_and_strings`, `test_priority_queue`, `test_offer_blocks_tutorial`, `test_skip_setting_hides_without_saving`, `test_reset_clears`, `test_once_per_game_across_lives`, `test_hint_target_event`.
- `test_audio_triggers.gd`: `test_every_trigger_maps_existing_sound`, `test_every_sound_file_exists`, `test_volume_from_settings`, `test_no_rng_stream_used` (audio nie dotyka `Rng`).
- `test_save_run_roundtrip.gd`: `test_all_systems_to_from_dict_identity` (snapshot hash), `test_continue_deterministic` (przebieg A: 600 ticków ciągłe; B: 300 → save → load → 300 → identyczny stan i dziennik), `test_clear_on_death`, `test_no_save_in_decision_pause`, `test_migration_stub`.
- `test_settings.gd`: `test_blood_mode_live`, `test_reduce_motion_live`, `test_locale_switch`, `test_window_size_apply`, `test_circle_select_bounds`.
- `test_strings_complete.gd`: każdy klucz użyty w kodzie/scenach jest w CSV z EN i PL; brak nieużywanych (ostrzeżenie).
- `tests/sim/test_novice_first_life.gd`: bot nowicjusz, świeże konto, seed 1 → `life_length_s ∈ [150, 240]`, `tutorial_flags_seen ≤ 15`.

## 13. Kryteria akceptacji

- [ ] Pierwsze uruchomienie: ostrzeżenie o treściach z suwakiem krwi → intro (`SKIP` działa) → menu HD; kolejne: od razu menu.
- [ ] Menu: `BEGIN`, `CONTINUE` (po wyjściu w trakcie życia – stan identyczny: Maszyny, ofiary, pomocnicy, czas), `SCAR TREE`, `CIRCLE` (po wygranej), `SETTINGS`, `CREDITS`, `QUIT`.
- [ ] Ustawienia działają na żywo: krew (plamy znikają, Klatka gra `_reduced`), ogranicz ruch (wszystko statyczne), wstrząsy off, język PL (cała gra, polskie znaki poprawne, bez obcięć), głośności, okno/pełny ekran/vsync, `RESET TUTORIAL`, `TUTORIAL OFF`.
- [ ] Esc w Piwnicy → menu pauzy z pauzą piasku; `RESUME`; `MAIN MENU` zapisuje.
- [ ] Samouczek od zera: każda kwestia raz, bez blokowania, z podświetleniem celu; po restarcie nie wraca; pierwsze życie ok. 3 min i uczy pętli (test #4 potwierdza).
- [ ] Dźwięk: tykanie, alarm, 12 Maszyn, krzyk filtrowany, Koperty, rzadkości, rzadcy, demon-blipy; muzyka per ekran; głośności.
- [ ] Wstrząs 1–2 px całymi pikselami i hit-stop wizualny; logika nie zwalnia (test determinizmu z FX włączonymi).
- [ ] Release build bez F1–F10 i `debug_*`; `--sim` działa w release.
- [ ] Harness nowe kontrole zielone; `assets.json` bez `placeholder` w widocznych elementach albo lista „po MVP”; audyt ekranów wykonany; system designu zsynchronizowany (5 nowych ekranów HD + Dźwięk).
- [ ] Pełna regresja Analityka zielona; bot nowicjusz w celu; `STAN.md` = „MVP grywalne”; tabela ROBOCZE dla autora gotowa; test #4 zapisany.

## 14. Ryzyka i pułapki

- **Zapis Run** – największy koszt i źródło błędów; serializacja każdej instancji (id, stany, ticki) – robić od razu generycznie (`to_dict` z listy pól) i testować round-trip hashem; zakres zatwierdzony (D29), nie wycinamy.
- **`Engine.time_scale`** dla hit-stopu zepsułby determinizm – zakaz; zamrażać tylko warstwę wizualną.
- **Audio na `EventBus`** – dziesiątki zdarzeń na sekundę przy Tłumie 4; pula 16 playerów i throttling per id (min 50 ms).
- **PL dłuższe o 20–30%** – przyciski `hd-label 16` mogą się nie mieścić; grafik ustala skróty w CSV (nie zmniejsza fontu).
- **Silkscreen bez polskich znaków** – fallback miesza kroje w jednym słowie (`ŻNIWA`) – akceptowalne w MVP; alternatywa: nagłówki PL w Pixelify (decyzja grafika w `typografia.md`).
- **Samouczek a oferty** – oferta ma pierwszeństwo, dymek czeka; przy ttl ofert 20 s dymki mogą się kumulować – kolejka z priorytetem i limit 3 oczekujących (starsze przepadają, flaga nie zapisana).

## 15. Co zostawiamy na później

Pad i Steam Deck UI (M14), rebinding, więcej języków, docelowa muzyka i głos, zakończenia narracyjne i imię demona (po MVP – D11), docelowe grafiki menu/intro/postaci (po MVP), osiągnięcia (M14), pełnoekranowa Scena Demona.
