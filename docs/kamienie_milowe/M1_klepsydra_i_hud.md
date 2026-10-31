# M1 – Klepsydra i HUD

**Szacunek:** 1 dzień · **Gałąź:** `m01-klepsydra` · **Zależy od:** M0 · **Test z autorem:** nie

---

## 1. Cel

Piasek spada. `Hourglass` liczy czas w tickach, obsługuje stos pauz, mnożniki tempa i limit +1 s za zabójstwo (przygotowany pod M2), alarm poniżej 30 s i koniec życia przy 0. Prawy panel HUD pokazuje klepsydrę 64 px z timerem `m:ss`, tempo piasku, liczniki (Krew, Dusze, Złom, Gniazda – na razie zera; bez Mechanizmu – D14), rama i żarówki reagują na alarm, tablica pokazuje `LAST GRAINS`. Debug F1–F3. Przycisk Ostatniej Szansy jako zaślepka. Pierwsza kwestia samouczka (demon na dolnym pasku) – przez minimalny `TutorialSystem` i `DemonSystem` (tylko kolejka dymków).

## 2. Zakres

**Wchodzi:**
- `Hourglass` pełny: `sand_ticks`, `rate_mult` (stos mnożników z id), `push_pause/pop_pause` (stos powodów, licznik per powód), `add_sand(ticks, source)`, `remove_sand(ticks, source)` z zasadą „przekleństwo nie zabija” (min 0:05 dla źródła `curse`), `kill_bonus()` (+1 s z limitem 15 s/min, okno kroczące 60 s), alarm (`alarm_threshold_s = 30`), `life_ended` przy 0, `stop_for_ticks(n)` (Zatrzymana Klepsydra – piasek stoi, Maszyny pracują; to NIE pauza).
- `LifeSystem` minimalny: start życia ustawia `start_sand` z Balance (+ późniejsze modyfikatory), `life_ended(&"sand_out")` → `GameAPI.end_life`.
- Prawy panel (`right_panel.tscn`) wg makiety Piwnicy v4 §7: klepsydra (sprite 64 px z animacją przesypywania), timer `hd-timer`, tempo `1.0 S/S`, pasek `KILLS` (pusty), rząd żetonów efektów (pusty kontener `EffectChips`), kafle Krew (z miejscem na Passę) i Dusze (z miejscem na Chór), siatka zasobów 3×2 (Złom, Kryształy, Gniazda, Klucze, Pomocnicy, Haki – zera; bez Mechanizmu – D14), Waga (`THE SCALES`, placeholder), pasek zakładek `MACHINES · CRYSTALS · HELPERS · ENVELOPES · ROOMS · DEMON` (wszystkie disabled poza pustą MACHINES).
- Rama z rurami i żarówkami (grafik), stan alarmu: rama `alarm`, żarówki migają 2 kl./s, tablica `LAST GRAINS`.
- Przycisk `LAST CHANCE · 12 YEARS` przy alarmie – disabled z tooltipem `NOT YET` (zaślepka do M9).
- Debug: F1 +60 s, F2 −60 s, F3 pauza debug (`push_pause(&"debug")`), F4 zakończ życie, F5 nie (Godot).
- `TutorialSystem` (kolejka flag → kwestii) i `DemonSystem` (dolny pasek: awatar + dymek, kolejka dialog/oferta) w wersji minimalnej; pierwsza kwestia `TUT_FIRST_SAND`.
- `GameAPI`: akcje `debug_add_sand`, `debug_pause`, `dismiss_speech`; snapshot ma `sand_s`, `rate`, `alarm`, `paused`.
- Zdarzenia: `sand_changed`, `sand_rate_changed`, `pause_changed`, `alarm_started`, `alarm_ended`, `sand_added(amount, source)`, `sand_removed(amount, source)`, `tutorial_shown(flag)`, `demon_speech(kind, key)`.

**NIE wchodzi:** Maszyny, ofiary, waluty naprawdę rosnące (liczniki pokazują `Run.blood` itd., które są 0), Lada (Upust/Okup – M4), Ostatnia Szansa działająca (M9), ekran końca życia (M3 – w M1 po `life_settled` gra po prostu startuje nowe życie z komunikatem w dymku `THE SAND RAN OUT · LIFE n`).

## 3. Zależności

M0 (autoloady, GameAPI, tick, headless, Theme).

## 4. Mechaniki

- `../DECYZJE.md` F5, C1, C3, C4, C5, T1, T2, W1, W2.
- `../mechaniki/01_klepsydra_i_czas.md` (istnieje; mechanik uzupełnia w tym kamieniu): piasek = czas = waluta; 1 s/s; pauza tylko przez `push_pause/pop_pause`; alarm < 30 s; +1 s/zabójstwo max 0:15/min; przekleństwo nie zabija (0:05); `stop_for_ticks` ≠ pauza (Maszyny pracują, lata nie płyną – Lata liczą się od „piasek płynie”? – **ROBOCZE: Zatrzymana Klepsydra zatrzymuje też lata**, zgłosić w KOLEJKA).
- `../mechaniki/14_samouczki.md` (istnieje) – zalążek flag: T1 (raz na grę), T2 (nie blokuje, nie pauzuje).

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `scripts/autoload/hourglass.gd` (zmiana) | pola: `sand_ticks: int`, `_pauses: Dictionary[StringName,int]`, `_rate_mults: Dictionary[StringName,float]`, `_stop_ticks: int`, `_kill_bonus_window: Array[int]` (ticki zabójstw w ostatnich 60 s), `_kill_bonus_given_ticks: int`, `alarm: bool`; `start_life(start_ticks)`; `tick()`: jeśli `is_paused()` → return; jeśli `_stop_ticks>0` → `_stop_ticks -= 1`, return; `sand_ticks -= round(rate())` z akumulatorem ułamków; alarm on/off; `if sand_ticks <= 0: sand_ticks = 0; EventBus.emit(&"sand_out")`; `rate() -> float` = iloczyn mnożników; `push_rate_mult(id, m)`, `pop_rate_mult(id)`; `add_sand(ticks, source)`, `remove_sand(ticks, source, floor_ticks := 0)`; `kill_bonus()`: oblicza, ile z +1 s mieści się w limicie `kill_bonus_cap_s_per_min` i dodaje; `sand_s() -> float`; `format_mmss(ticks) -> String` (statyczna) |
| `scripts/systems/life_system.gd` | `class_name LifeSystem extends RefCounted`; `on_life_start()`: `Hourglass.start_life(DB.balance.s_to_ticks(stat("start_sand")))`; słucha `sand_out` → `GameAPI.end_life(&"sand_out")`; M3 rozbuduje |
| `scripts/systems/tutorial_system.gd` | `class_name TutorialSystem`; `var pending: Array[StringName]`; `func trigger(flag: StringName)`: jeśli `Meta.tutorial_flags.get(flag)` → nic; inaczej ustaw flagę, `DemonSystem.say(&"tutorial", "TUT_" + flag)`, `EventBus.emit(&"tutorial_shown", {flag})`; `func skip_all()` ustawia wszystkie flagi z `data/tutorial.json`; dane: `data/tutorial.json` (lista flag z kluczami i warunkami – M1 tylko `FIRST_SAND`, `FIRST_ALARM`, `FIRST_DEATH`) |
| `scripts/systems/demon_system.gd` | `class_name DemonSystem`; kolejka `queue: Array[Dictionary]` ({kind: dialog/offer, key, ttl_ticks, action}); `say(kind, key, ttl_s := 5)`; `tick()`: odlicza ttl bieżącego, zdejmuje; oferta ma pierwszeństwo (wstawiana na początek), dwóch ofert naraz nie ma (druga czeka); `current() -> Dictionary`; emituje `demon_speech`, `demon_speech_ended`; nastrój: `mood() -> StringName` zwraca `&"neutral"` (profil runu w M2+) |
| `scripts/autoload/run.gd` (zmiana) | pola: `blood: int`, `souls: int`, `scrap: int`, `slots_total: int`, `slots_used: int`, `crystals: Dictionary`, `keys: int`, `kills: int`, `spared: int`, `life_time_ticks: int`; `systems = [life, tutorial, demon]` (Hourglass tickowany pierwszy, osobno) |
| `scripts/autoload/game_api.gd` (zmiana) | akcje: `debug_add_sand {s}`, `debug_remove_sand {s}`, `debug_pause`, `debug_end_life` (tylko `OS.is_debug_build() or sim`), `dismiss_speech`; `start_life` woła `life.on_life_start()`, `tutorial.trigger(&"FIRST_SAND")` po 1 s (przez licznik w TutorialSystem, nie Timer) |
| `scripts/systems/effect_system.gd` (zalążek) | `class_name EffectSystem`; `StatLayer`: `base` z `stats.json`, `mods: Array[{stat, kind, value, source, until_tick}]`; `stat(id) -> float` = `(base + Σ add) × (1 + Σ pct) × Π layer` (`perki/00` §5.3, D43); `add_mod(...)`, `remove_source(source)`; M1 staty: `start_sand`, `sand_rate_mult`, `alarm_threshold_s`, `kill_bonus_s`, `kill_bonus_cap_s_per_min` |
| `data/stats.json` (zmiana) | wpisy: `start_sand` (180, add), `sand_rate_mult` (1.0, mult), `alarm_threshold_s` (30), `kill_bonus_s` (1), `kill_bonus_cap_s_per_min` (15), `last_chance_sand_s` (60), `curse_floor_s` (5) – owner `hourglass`, note „Koncept v2 §2 / Krew i Dusze 2.3 / ROBOCZE” |
| `data/balance.json` (zmiana) | `hourglass: {start_sand: 180, rate: 1.0, alarm_threshold_s: 30, kill_bonus_s: 1, kill_bonus_cap_s_per_min: 15, curse_floor_s: 5, tick_display_hz: 4}`; `tutorial: {first_speech_delay_s: 1, speech_ttl_s: 5}`; `demon: {speech_ttl_s: 5, offer_priority: true}` |
| `data/tutorial.json` | `[{"flag":"FIRST_SAND","key":"TUT_FIRST_SAND","when":"life_started+1s"},{"flag":"FIRST_ALARM","key":"TUT_FIRST_ALARM","when":"alarm_started"},{"flag":"FIRST_DEATH","key":"TUT_FIRST_DEATH","when":"life_ended"}]` |
| `scenes/ui/hud/right_panel.tscn` + `scripts/ui/right_panel.gd` | `PanelContainer` 372×1056: `VBox`: `HourglassHud` (scena), `KillsBar` (Meter blood, label `KILLS 0`), `EffectChips` (HBox, pusty), `CurrencyBlood` (kafel: ikona, liczba `hd-title`, podpis `STREAK ×1.0`), `CurrencySouls` (kafel: ikona, liczba, `CHOIR +0/20s`), `ResourceGrid` (GridContainer 3×2: `resource_counter.tscn` ×6), `Scales` (placeholder PanelContainer z napisem `THE SCALES · 50/50`), `Tabs` (HBox 6 przycisków `hd-label`), `TabContent` (Control). Skrypt: łączy `EventBus.sand_changed`, `alarm_started/ended`, `pause_changed` i odświeża; liczniki czytają `Run.*` na `tick_1s` |
| `scenes/ui/hud/hourglass_hud.tscn` + `scripts/ui/hourglass_hud.gd` | `AnimatedSprite2D` klepsydra 64 px (anim `flow` 4 kl. 4 fps, `alarm_flow` kolor alarm, `paused` 1 kl. – wg animatora), `LabelTimer` (`hd-timer`), `LabelRate` (`hd-label`, `1.0 S/S`), `PausedBadge` (Label `TIME PAUSED` z tłem w paski `pause-stripe`, widoczny gdy `Hourglass.is_paused()`); przy alarmie `modulate` nie (bez przezroczystości) – podmiana animacji i koloru tekstu; drganie 1 px co 0,5 s gdy alarm i `Settings.screen_shake` |
| `scenes/ui/components/resource_counter.tscn` | ikona 32 px + Label; `@export var resource_id: StringName`, `@export var icon: Texture2D`; `set_value(v)` |
| `scenes/ui/components/meter.tscn` | `ProgressBar` z wariantem `MeterSand`/`MeterBlood`/`MeterYears`; `@export kind` |
| `scenes/ui/components/tag.tscn` | Label z ramką (`Tag` z systemu), warianty `match` (`alarm`) |
| `scenes/ui/hud/plaque.tscn` + `plaque.gd` | tablica u góry ramy: `hd-plaque`; tekst z `DemonSystem.mood()` → `HUNGRY`/`INTRIGUED`/`THE DEMON`; przy alarmie `LAST GRAINS` w `alarm` |
| `scenes/ui/hud/demon_speech.tscn` + `demon_speech.gd` | dolny pasek: `Avatar` (84×84, sprite demona ×3, ramka `scab`), `Bubble` (bone, tekst void, nagłówek `THE DEMON` blood, pisanie literka po literce 2 znaki/0,06 s – przez `visible_characters` na `_process` UI, to UI więc wolno), `OfferButton` (ukryty do M5/M8), pasek czasu oferty; wsuwanie awatara od dołu w 3 klatkach (pozycje skokowe, bez tween) – przy `reduce_motion` od razu; klik w dymek → `GameAPI.decide({id:"dismiss_speech"})` |
| `scenes/ui/hud/last_chance_button.tscn` | `ButtonPrimary` `LAST CHANCE · 12 YEARS`, disabled, tooltip `tr("UI_NOT_YET")`; pojawia się nad klepsydrą przy alarmie |
| `scenes/cellar/cellar.tscn` (zmiana) | dodaje `RightPanel`, `Plaque`, `BottomBar/DemonSpeech`, `Frame` z rurami i żarówkami (grafik), `AlarmOverlay` (ramka 4 px `alarm` widoczna w alarmie) |
| `scripts/ui/debug_keys.gd` | `_unhandled_input`: F1→`decide(debug_add_sand 60)`, F2→`debug_remove_sand 60`, F3→`debug_pause`, F4→`debug_end_life`; tylko debug build |
| `assets/sprites/ui/hourglass_64.png` (taśma), `hourglass_64_alarm.png`, `icon_blood_32.png`, `icon_souls_32.png`, `icon_scrap_32.png`, `icon_slot_32.png`, `icon_crystal_32.png`, `icon_key_32.png`, `icon_hook_32.png`, `frame_pipes.png`, `bulb_on.png`, `bulb_alarm_0/1.png`, `demon_avatar_28.png` | grafik; ikony w palecie, obrys `void`; klepsydra z systemu designu `Resources/hourglass` przeskalowana/przerysowana do 64 px HD |
| `assets/anim/hourglass/hourglass.tres` | animator: `flow` (4 kl., 4 fps), `alarm_flow`, `empty` |
| `locale/strings.csv` (zmiana) | `HUD_SAND,SAND,PIASEK`, `HUD_RATE_FMT,{rate} S/S`, `HUD_KILLS,KILLS`, `HUD_BLOOD,BLOOD,KREW`, `HUD_SOULS,SOULS,DUSZE`, `HUD_SCRAP,SCRAP,ZŁOM`, `HUD_SLOTS,SLOTS,GNIAZDA`, `HUD_PLAQUE_ALARM,LAST GRAINS,OSTATNIE ZIARNA`, `HUD_TIME_PAUSED,TIME PAUSED,CZAS STOI`, `UI_LAST_CHANCE,LAST CHANCE · {years} YEARS`, `UI_NOT_YET,NOT YET`, `TAB_MACHINES…TAB_DEMON`, `TUT_FIRST_SAND,"Every grain is yours. Spend them well, or don't – they fall either way."`, `TUT_FIRST_ALARM,"Hear that? That's the last of you."`, `TUT_FIRST_DEATH,"The sand ran out. It always does."`, `DEMON_LIFE_RESTART,"Again. Life {n}."` |
| `tests/unit/test_hourglass.gd`, `test_tutorial_system.gd`, `test_demon_system.gd`, `test_effect_system.gd` | §12 |
| `docs/mechaniki/01_klepsydra_i_czas.md`, `docs/mechaniki/14_samouczki.md`, `docs/mechaniki/API.md` (zmiana) | spec + nowe akcje/zdarzenia |

## 6. Dane

`balance.json → hourglass` (wszystko ROBOCZE poza alarm 30 s i limitem 0:15/min, które są decyzjami): `start_sand: 180` (C4), `rate: 1.0`, `alarm_threshold_s: 30`, `kill_bonus_s: 1`, `kill_bonus_cap_s_per_min: 15`, `curse_floor_s: 5`.

`stats.json` – pierwsze 7 statów jak wyżej, każdy z `owner: "hourglass"`.

`effects_catalog.json` – pierwsze wpisy (`planned`, kod w M3 i M8): `stat_mod` (generic), `add_sand_instant`, `sand_rate_mult_timed`, `stop_sand_timed`. `implemented` już w M1: `stat_mod` (bo `EffectSystem.add_mod` działa), `add_sand_instant` (bo `Hourglass.add_sand`).

## 7. Logika krok po kroku

1. **Start życia:** `LifeSystem.on_life_start()` → `Hourglass.start_life(s_to_ticks(effects.stat("start_sand")))` → `sand_changed`. `Run.life_time_ticks = 0`.
2. **Tick Hourglass** (pierwszy w `Run.tick()`): pauza → nic (ale `pause_changed` tylko przy zmianie). `_stop_ticks` → odlicza, emituje `sand_changed` nie (piasek stoi). Normalnie: `_acc += rate(); whole = floor(_acc); _acc -= whole; sand_ticks -= whole; Run.life_time_ticks += 1`. Co `tick_display_hz` ticków emituje `sand_changed(sand_s)` (UI nie potrzebuje 20 Hz). Alarm: `if not alarm and sand_s() < threshold: alarm = true; emit alarm_started` i odwrotnie (histereza 1 s: wyłącza przy > threshold + 1).
3. **Zero:** `sand_ticks <= 0` → `sand_ticks = 0`, `EventBus.emit(&"sand_out")` jednorazowo (flaga). `LifeSystem` → `GameAPI.end_life(&"sand_out")`. Przed `end_life` M9 wstawi hook Ostatniej Szansy (`LifeSystem.before_death()` zwraca `true`, jeśli coś uratowało). W M1 hook istnieje i zwraca `false`.
4. **Pauza:** `push_pause(reason)` → `_pauses[reason] += 1`; `pop_pause(reason)` → `-= 1`, usuwa przy 0; `is_paused()` = `not _pauses.is_empty()`; `pause_changed(paused, reasons)` przy zmianie stanu. Powody: `&"build"`, `&"drafting"`, `&"envelope"`, `&"counter"`, `&"shackles"`, `&"demon_scene"`, `&"upgrade_tree"`, `&"menu"`, `&"debug"`. Pauza zatrzymuje **cały** `Run.tick()`? **Nie** – zatrzymuje tylko piasek, lata (M9) i liczniki efektów czasowych (E6). Maszyny w pauzie też stoją (ekrany decyzji zatrzymują grę logicznie). Decyzja techniczna: `Run.tick()` sprawdza `Hourglass.is_paused()` i wtedy tickuje tylko `DemonSystem` (ttl dymków) i `TutorialSystem`. Zapisane w `ARCHITEKTURA.md`.
5. **+1 s za zabójstwo (API gotowe na M2):** `kill_bonus()`: usuwa z okna ticki starsze niż 60 s; `given = sum(okno)`; `allowed = min(kill_bonus_s, cap - given)`; jeśli `allowed > 0`: `add_sand(s_to_ticks(allowed), &"kill")`, okno.append([tick, allowed]).
6. **Dodawanie/odejmowanie:** `add_sand(ticks, source)` → `sand_ticks += ticks; emit sand_added`; `remove_sand(ticks, source)`: jeśli `source` w `CURSE_SOURCES` → `sand_ticks = max(sand_ticks - ticks, s_to_ticks(curse_floor_s))`; inaczej zwykłe odjęcie z floor 0 (koszty budowy sprawdzają wcześniej, czy stać).
7. **Mnożniki:** `push_rate_mult(&"okup", 0.95)`, `push_rate_mult(&"curse_haste", 2.0)`; `rate()` = `stat("sand_rate_mult") × Π mults`. `sand_rate_changed(rate)`.
8. **Samouczek:** `TutorialSystem.tick()` sprawdza warunki czasowe (`life_started+1s`); zdarzeniowe (`alarm_started`, `life_ended`) przez `EventBus.connect` w `_init` systemu (systemy mogą łączyć sygnały EventBus – to nie są węzły). `trigger(flag)` raz na grę (`Meta.tutorial_flags`), flaga zapisywana w Meta od razu (Save przy `life_settled`).
9. **Demon:** `say()` kolejkowanie; UI (`demon_speech.gd`) słucha `demon_speech` i pokazuje; `dismiss_speech` → `DemonSystem.dismiss()`.
10. **Koniec życia w M1:** `life_settled` → `GameAPI.start_life()` automatycznie (UI: dymek `DEMON_LIFE_RESTART`). W M3 tu wejdzie ekran podsumowania.

**available_actions (M1):** `dismiss_speech` (enabled gdy jest dymek), `debug_*` (debug/sim). Boty w headless: `losowy` może wołać `debug_add_sand`? **Nie** – akcje `kind == &"debug"` są filtrowane z `legal()` w `BotBase` (chyba że `--allow-debug`).

## 8. UI / ekrany

- Makieta: Piwnica v4 (`ScreenCellar.html`) – prawy panel §7, rama §2, dolny pasek §5. Pozycje px grafik przepisuje do `docs/grafika/ekrany/cellar.md`.
- Komponenty → sceny: `HourglassHud`, `PausedBadge` (w HourglassHud), `ResourceCounter`, `Meter`, `Tag`, `DemonSpeech`, `ShopTabs` (jako `Tabs` w panelu).
- Pokazać: timer, tempo, alarm (kolor + rama + żarówki + tablica), liczniki zerowe, zakładki (disabled), dymek demona z pierwszą kwestią, `TIME PAUSED` przy F3.
- Zaślepki: Waga (`THE SCALES · 50/50` statyczne), pasek `KILLS` (0), żetony efektów (pusty), Ostatnia Szansa (disabled), zakładki poza MACHINES (disabled z tooltipem `UI_NOT_YET`), MACHINES pusta lista z napisem `NO SCHEMATICS YET`.

## 9. Grafika i animacje

- **W systemie designu:** `Resources/hourglass`, `hourglassAlarm` (16 px – za małe; wzorzec), ikony zasobów `soul/blood/scar/years` 16 px, `Characters/demon.svg`, zasady ramy (Piwnica v4), typografia HD.
- **Grafik dorabia:** klepsydra 64 px HD (4 klatki przesypywania + wariant alarm), ikony zasobów 32 px (Krew, Dusze, Złom, Gniazdo, Kryształ, Klucz, Hak), rama z rurami `flesh-dark` i żarówkami `bone` (+ wariant alarm), awatar demona 28×28 (×3 = 84), tło panelu, tablica. Aktualizuje system designu (Interfejs: `HourglassHud` HD, `ResourceCounter` HD; Ekrany: Piwnica – stan „rama + HUD w grze”).
- **Animator:** `assets/anim/hourglass/hourglass.tres` (`flow` 4 fps, `alarm_flow`, `empty`), `assets/anim/frame/bulbs.tres` (`on`, `alarm_blink` 2 fps), awatar demona `talk` 2 kl. 4 fps; przy `reduce_motion` pierwsza klatka.
- Placeholdery dopuszczalne na start: prostokąty `flesh` jako piasek w ColorRect; grafik podmienia w tej samej sesji.

## 10. Samouczek

Kwestie (każda raz na grę): `FIRST_SAND` (1 s po pierwszym starcie), `FIRST_ALARM` (pierwszy alarm), `FIRST_DEATH` (pierwsza śmierć). Flagi w `Meta.tutorial_flags`. `data/tutorial.json` jest źródłem listy – M2+ dopisują wiersze. Ustawienie „pomiń samouczek” → M12 (API `skip_all()` już jest).

## 11. Zadania per agent

1. **Mechanik:** `Hourglass`, `LifeSystem`, `TutorialSystem`, `DemonSystem`, `EffectSystem` zalążek, akcje i zdarzenia w `GameAPI`/`EventBus`, `stats.json` wpisy, `balance.json`, `tutorial.json`, testy, `klepsydra.md`, `samouczki.md`, `API.md`. Nowe nazwy do słownika zgłasza kustoszowi (`pause reason`, `stop` vs `pause`, `kill bonus`).
2. **Projektant perków:** przegląda `stats.json` pod perki Klepsydry (Sand Reserve, Slow Grains, Borrowed Minute, Deep Reserve) i karty czasu (A Few Grains, Stilled Glass, Loose Sand, Haste): czy staty/efekty wystarczą; dopisuje do `effects_catalog.json` wpisy `planned`: `sand_rate_mult_timed`, `stop_sand_timed`, `extra_life_minute_once`; notatka `docs/perki/klepsydra.md`.
3. **Grafik:** sprite'y z §9, `right_panel.tscn`, `hourglass_hud.tscn`, `plaque.tscn`, `demon_speech.tscn`, `resource_counter.tscn`, `meter.tscn`, `tag.tscn`, rama w `cellar.tscn`, `docs/grafika/ekrany/cellar.md`, `assets.json`, synchronizacja systemu designu.
4. **Animator:** klepsydra, żarówki, awatar – taśmy + `.tres`, sekcja Animacje w systemie designu (`hourglass_hd`).
5. **Recenzent:** czy `Hourglass` nie używa `Timer`/`delta`; czy UI nie zapisuje do `Run`/`Hourglass` (tylko `GameAPI.decide`); czy liczby są w danych; czy alarm/rama działa przy `reduce_motion`; czy test deterministyczny headless dalej przechodzi; werdykt `docs/recenzje/M1.md`.
6. **Kustosz:** `STAN.md` (M1 zrobione), słownik (`pause`, `stop`, `rate`, `kill bonus`, `plaque`, `speech`), `KOLEJKA.md` (zamknięcie Q grafika z M0; nowa: pytanie do autora, czy Zatrzymana Klepsydra zatrzymuje lata), brief M2.
7. **Analityk:** dopisuje metrykę `life_length_s` (z `life_ended.t`), `pause_total_s`, `alarm_entered` (bool), `sand_added_by_source`; bot `losowy` bez debug-akcji powinien żyć dokładnie `start_sand` ± 1 tick; scenariusz regresji `m1_klepsydra.yaml`: 5 seedów, sprawdza `life_length_s ∈ [179, 181]`; sweep `hourglass.start_sand ∈ {120,180,240}` → długość życia liniowa (test, że override działa końcowo). Katalog: wpis „Klepsydra” → status `aktywny`, kontrola: „długość życia poza celami `life_1/5/10_s`” (cele z D7, na razie tylko logowane), „dochód piasku ≥ odpływ przez > 60 s” (metryka `sand_net_rate_60s`, liczona od M2). Aktualizuje `stan_silnika.json`, `LOG.md`. **Progi alarmu:** życie bez akcji ≠ `start_sand ± 1 s`; `pause_total_s > 0` u bota, który nie pauzuje; brak zdarzenia `alarm_started` przed `sand_out`.

## 12. Testy

- `test_hourglass.gd`: `test_sand_decreases_one_per_second` (20 ticków = 1 s), `test_rate_mult_stack` (0.95×2.0), `test_pause_stack_two_reasons` (pop jednego nie odpauzowuje), `test_pause_stops_sand`, `test_stop_for_ticks_not_pause` (is_paused false, piasek stoi), `test_alarm_threshold_and_hysteresis`, `test_sand_out_emits_once`, `test_kill_bonus_cap_15_per_min` (60 zabójstw w minucie → +15 s), `test_kill_bonus_window_slides`, `test_curse_floor_5s`, `test_add_sand_logged_with_source`, `test_format_mmss`.
- `test_effect_system.gd`: `test_stat_base_from_json`, `test_mult_and_add_order`, `test_remove_source`, `test_timed_mod_expires_on_tick`, `test_timed_mod_frozen_in_pause`.
- `test_tutorial_system.gd`: `test_flag_once_per_game` (drugie życie nie powtarza), `test_delayed_trigger_by_ticks`, `test_skip_all`.
- `test_demon_system.gd`: `test_offer_before_dialog`, `test_no_two_offers`, `test_ttl_expires`, `test_dismiss`.
- `tests/sim/test_headless_life.gd` (rozszerzenie): `test_random_bot_dies_at_start_sand` (179–181 s), `test_override_start_sand_changes_length`.
- Statystyczny: brak nowego (brak losowości w M1).

## 13. Kryteria akceptacji

- [ ] Piasek spada płynnie od 3:00, timer `m:ss`, tempo `1.0 S/S`.
- [ ] F3 zatrzymuje piasek i pokazuje `TIME PAUSED` w paski; drugie F3 wznawia; pauza nie zatrzymuje dymka demona.
- [ ] Poniżej 0:30: timer i klepsydra `alarm`, rama `alarm`, żarówki migają, tablica `LAST GRAINS`, przycisk Ostatniej Szansy (disabled) się pojawia; powyżej 0:31 wszystko wraca.
- [ ] Przy 0:00: `life_ended`, `life_settled`, nowe życie startuje automatycznie, dymek `Again. Life 2.`; `Meta.lives_played` rośnie i zapisuje się (restart gry pokazuje `LIFE 3`).
- [ ] Pierwsza kwestia demona pojawia się raz; po restarcie gry już nie.
- [ ] F1/F2 zmieniają piasek o 60 s; F2 poniżej 0 daje 0 (nie ujemne).
- [ ] Headless: `--bot=random --lives=3` → każde życie 180 s ± 1; JSONL ma `sand_changed` co 0,25 s, `alarm_started` raz na życie.
- [ ] `reduce_motion`: brak drgania HUD i migania (żarówki stale `alarm`).
- [ ] Testy, harness, regresja Analityka `m1_klepsydra` zielone; `STAN.md`, `API.md`, `SLOWNIK.md` zaktualizowane.

## 14. Ryzyka i pułapki

- **Ułamkowe tempo** (0,95 S/S) – akumulator `_acc` zamiast odejmowania float; test sprawdza, że 100 s przy 0,95 daje 95 ± 1 tick.
- **Pauza a `Run.tick()`** – decyzja, że pauza zatrzymuje wszystkie systemy poza Demon/Tutorial, musi być zapisana w `ARCHITEKTURA.md`; w M2 Maszyny muszą się do tego stosować (ekran Budowy = Maszyny stoją).
- **Pisanie literka po literce** w UI używa `_process` – to wolno (UI), ale nie może wpływać na stan gry.
- **`modulate`/alfa** – zakaz przezroczystości: alarm przez podmianę tekstur/kolorów, nie przez `modulate.a`.
- **Save przy każdym `life_settled`** w M1 to co 3 min – OK; w headless wyłączone.

## 15. Co zostawiamy na później

Ostatnia Szansa (M9), Upust/Okup (M4), żetony efektów naprawdę (M8), Waga z profilem (M2 liczniki, M9 pełna), nastrój na tablicy z profilu (M2), ekran śmierci (M3), ustawienie „pomiń samouczek” (M12), dźwięk tykania i alarmu (M12).
