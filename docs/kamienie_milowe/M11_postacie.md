# M11 – Postacie

**Szacunek:** 2 dni · **Gałąź:** `m11-postacie` · **Zależy od:** M9 (Lata dla odblokowania Zegarmistrza, Kręgi dla `ScreenPactChoice`), M6 (Kat dla Zegarmistrza – D22, D22b) · **Test z autorem:** nie

---

## 1. Cel

Gracz gra postacią. `CharacterDef` ×5 (Skazaniec, Rzeźnik, Pokutnik, Hazardzista, Zegarmistrz) z 1 plusem i 1 minusem jako efektami z katalogu, Maszyną startową (Skrzynia Kluczy / Klatka z Piaskiem / Szklana Ścieżka wg mapowania H2) i warunkami odblokowania (`unlock.mode any/all`: Rzeźnik po 2 życiach; Pokutnik 5 nawróconych łącznie – **„nawróconych” = zrekrutowanych Ocalonych** (ROBOCZE, bo Nawrócenia nie ma); Hazardzista po 4 życiach **lub** 8:00 w jednym życiu; Zegarmistrz 25 Lat w jednym życiu). `CharacterSystem`: nakłada modyfikatory, stawia Maszynę startową, liczy postęp celów, na `life_settled` sprawdza odblokowania → `character_unlocked`. **Pierwszy start bez ekranu wyboru** (Skazaniec); po pierwszym odblokowaniu każdy start od **ekranu wyboru** (okno 1260×884, strzałki, prawy panel opis/warunki, tło postaci ×3 z ditherem, miniatury, klawiatura ← → Q E Enter). **Plansza odblokowania** pełnoekranowa po rozliczeniu, przed podsumowaniem (kolejka plansz; `PLAY AS` / `CONTINUE`). **Wybór aktywnego Paktu od Kręgu V** – osobny ekran `ScreenPactChoice` na samym początku gry, przed wyborem postaci (D13; pas `FREE SPACE · TBD` **nie** jest tym miejscem). Zegarmistrz (D22): Maszyny serii B są samoczynne, ale musi przy nich stać osoba – plus = **start z Katem przypisanym do Maszyny startowej** („Dyby z Katem”), minus = **ręczne akcje 20% wolniej**; Maszyna startowa = **Skrzynia Kluczy** (Kat obsługuje Wyrok/Próbę; ROBOCZE, patrz PYTANIA D22).

## 2. Zakres

**Wchodzi:**
- `CharacterDef` ×5, `data/characters/*.tres`; `Meta.characters_unlocked`, `Meta.character_goals` (postęp łączny), `Meta.last_character`, `Meta.active_pact`.
- `CharacterSystem`: `apply(character)` na `start_life` (przed perkami – kolejność: postać → perki → Pakty; wszystkie przez `EffectSystem` ze źródłem `character:<id>`), `start_machine`, liczniki celów (`lives_played` z Meta; `recruited_total`; `best_life_s`; `best_years`), `check_unlocks()` na `life_settled` → lista nowych → `Meta.characters_unlocked`, emit `character_unlocked {id}` (kolejka plansz), `unlock_progress(id) -> Array[{kind, current, target, met}]`.
- Modyfikatory (efekty ✓): Rzeźnik `build_cost_mult_verdict 0.85`, `build_cost_mult_penance 1.15` (czy też schematy? – **ROBOCZE: tylko budowa Maszyn**); Pokutnik odwrotnie; Hazardzista `survivor_chance_add +5`, `sand_rate_mult 1.05`; Zegarmistrz `start_helper executioner` (Kat przy Maszynie startowej od 0:00 – `HelperSystem.start_life`) i `manual_action_time_mult 1.2` (nowy stat: czas `occupied`/ręcznych akcji × gdy `placed_by == player`) – D22; Skazaniec nic.
- Ekran wyboru (`ScreenCharacterSelect.html`): tło postaci ×3 przyciemnione ditherem (podmiana bez mignięcia – preload 5 teł), górny pasek `CHOOSE YOUR CHARACTER` + `LIFE n · SCARS · YEARS best`, okno 1260×884 z postacią ×3 (384×600) na podeście, `CHARACTER 3 / 5`, `NEW`, strzałki (klik, ← →, Q/E), pas pod postacią: pusty (wybór Paktu to osobny ekran – D13); prawy panel 520: odblokowana → nazwa, motto, tagi (styl, Maszyna startowa), karta plusa, karta minusa (ikony), `BEGIN`; zablokowana → `???`, linijka, warunki (`AFTER LIVES 2/4` kwadrat + pasek, `REQUIREMENT · SURVIVE 8:00 · 6:12/8:00`, nagłówek `ANY ONE OF` gdy mode any i 2 warunki), `LOCKED` disabled; dół: miniatury głów 60 px (zablokowane czarne) + podpowiedzi; przewijanie w kółko; zablokowana nie startuje.
- Plansza odblokowania (`ScreenCharacterUnlock.html`): tło odbite, dither, snop światła, postać ×4 (512×800) wjeżdża z ciemności (sylwetka → kolor 7 kl.), okno: `NEW CHARACTER UNLOCKED`, nazwa 96 px, motto, `GOALS MET` odhaczone, Maszyna startowa + styl, karty plusa/minusa, `NOW AVAILABLE IN CHARACTER SELECT`, `PLAY AS <NAME>` (→ wybór z tą postacią zaznaczoną, po podsumowaniu Blizn? – **kolejność: plansze odblokowań → podsumowanie → Drzewo → wybór postaci (jeśli odblokowana > 1) → życie**; `PLAY AS` zapamiętuje wybór i pomija ekran wyboru – ROBOCZE), `CONTINUE`; kilka odblokowań → kolejka.
- Przepływ startu: `Boot/Menu` → **[Krąg ≥ V i ≥ 2 Pakty wyryte] `ScreenPactChoice`** (D13, D13b – raz na start gry na tym Kręgu) → jeśli `characters_unlocked.size() > 1` → `CharacterSelect` → `begin_life {character}`; inaczej od razu Skazaniec. Po śmierci: `[Unlock ×n] → LifeSummary → (ScarTree) → BEGIN LIFE → [CharacterSelect] → Cellar` (**bez** `PactChoice` między życiami – wybór Paktu obowiązuje całą grę na Kręgu; wraca dopiero przy `NEW GAME`/nowym Kręgu albo gdy `active_pact` wskazuje Pakt, którego gracz już nie ma po resecie drzewa).
- Aktywny Pakt (Krąg ≥ V): nowy ekran **`ScreenPactChoice`** (D13, D13b; spec `../mechaniki/16_wybor_paktu.md`) – do 3 kart `PactCard` wyrytych Paktów (nazwa, 3 ikony gałęzi, efekt, cena w ramce `scab`, pieczęć) + przycisk `NO PACT`; `SEAL THE PACT` potwierdza; demon komentuje 1 kwestią na dolnym pasku; zapis `Meta.active_pact` (`&""` = brak); `ScarTreeSystem.active_pacts()` czyta `Meta.active_pact`; `NO PACT` = żaden Pakt nie działa **i żadna cena nie działa**; poniżej Kręgu V ekran się nie pokazuje i działają wszystkie; przy 0 **lub 1** wyrytym Pakcie pomijany – jedyny Pakt włącza się sam (D13c). Tylko wyryte Pakty są renderowane. Klawisze ← → Enter Esc. Układ: grafika/03 §19; makieta `grafika/makiety_html/ScreenPactChoice.html` (gotowa 29.10).
- Grafiki postaci 128×200 ×3/×4, sylwetki, tła 640×360 ×3, miniatury – z systemu designu (szkice; docelowe „o wiele dokładniejsze” – po MVP).
- Akcje: `select_character {id}` (zmiana podglądu – UI; logicznie `begin_life {character}`), `pact_choose {id|null}` (ekran Paktu; `null` = `NO PACT`; emituje `pact_chosen(id)`), `begin_life {character}`, `continue_unlock`, `play_as {id}`; snapshot `meta.characters_unlocked`, `character`.
- Headless: `--character=<id>` (M0 arg) teraz respektowany przez `CharacterSystem` (dowolna postać w sim, także zablokowana – `--allow-locked`).
- Balans: cel H4 (±10% czasu życia vs Skazaniec) – Analityk.

**NIE wchodzi:** perki postaci (odrzucone), postacie po MVP, plusy z latami (Q12), docelowe grafiki, wybór Kręgu (M12 – na ekranie wyboru postaci może być w M12), Hazardzista z tańszą Czarną (Q12 nie).

## 3. Zależności

M9 (Lata, Kręgi dla aktywnego Paktu); M6 (rekrutacja dla Pokutnika). Grafika: `Characters/char-*.png` ×5, `char-*-locked.png` ×5, `Backgrounds/bg-*.png` ×5 + `bg-locked`, makiety `ScreenCharacterSelect.html`, `ScreenCharacterUnlock.html`, ikony plusa/minusa (sprite'y systemu).

## 4. Mechaniki

- `../DECYZJE.md`: H1–H4, D13, D13b, D22, D22b, L5, B6, sekcja 3 „Nazwy 12 Maszyn” (mapowanie startowych).
- `../mechaniki/16_wybor_paktu.md` – ekran wyboru Paktu (zasady, dane, samouczek, Analityk).
- `../mechaniki/12_postacie.md` – istnieje, mechanik uzupełnia (z `03_postacie.md` §1–5 + przemapowanie Zegarmistrza).

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `scripts/resources/character_def.gd` | `class_name CharacterDef`: `id` (condemned/butcher/penitent/gambler/clockmaker), `name_key`, `motto_key`, `style_key`, `start_machine: StringName`, `boon: Array[Dictionary]` (efekty), `bane: Array[Dictionary]`, `boon_key/bane_key` (teksty), `boon_icon/bane_icon`, `unlock: Dictionary` (`{mode: "any"|"all", after_lives: int|null, goal: {kind, target}|null}`; kinds: `recruited_total`, `best_life_s`, `best_years`), `portrait: Texture2D`, `silhouette`, `background`, `head_region: Rect2` (miniatura 60×60), `order: int`; `validate()`: poza Skazańcem dokładnie 1 boon i 1 bane |
| `data/characters/condemned.tres`, `butcher.tres`, `penitent.tres`, `gambler.tres`, `clockmaker.tres` (liczby boon/bane wpisuje Projektant, klasę `CharacterDef` pisze Mechanik – D38) | §6 |
| `scripts/systems/character_system.gd` | `class_name CharacterSystem`; `current: StringName`; `apply(id)` → `EffectSystem.apply_effects(def.boon + def.bane, source)`; `start_machine(id)`; `goal_progress(id)`; `check_unlocks() -> Array[StringName]` (`mode any`: którykolwiek spełniony; `all`: oba; brak warunku = pominięty); hooki: `helper_recruited` → `Meta.character_goals.recruited_total += 1`; `life_settled` → `best_life_s`, `best_years` (Meta), potem `check_unlocks`; emit `character_unlocked {id}`, `character_selected {id}` |
| `scripts/systems/life_system.gd` (zmiana) | `settle()` → po Meta: `unlocks = CharacterSystem.check_unlocks()`; `summary.unlocks = unlocks`; `start_life(opts)` → `CharacterSystem.apply(opts.character)` przed perkami, `start_machine` zamiast stałej Skrzyni |
| `scripts/systems/scar_tree_system.gd` (zmiana) | `active_pacts()`: Krąg ≥ V → `[Meta.active_pact]` albo `[]` przy `NO PACT` (`&""`) (D13, D13b); `price_effects` nakładane tylko dla aktywnego |
| `scripts/systems/machine_system.gd` (zmiana) | `placed_by` na instancji → `manual_action_time_mult` (czas `occupied`) dla gracza (D22) |
| `scripts/systems/helper_system.gd` (zmiana) | `start_life(start_helper, start_machine)`: Zegarmistrz dostaje Kata `origin: character` przypisanego do Maszyny startowej (D22) |
| `scenes/screens/pact_choice/pact_choice.tscn` + `.gd` (`ScreenPactChoice`) | **nowy ekran** (D13, D13b; `mechaniki/16`): warunek `Meta.circle >= 5 and carved_pacts.size() >= 1`; tło `void` z ditherem skóry (jak Drzewo Blizn), górny pasek `CIRCLE V · CHOOSE YOUR PACT`, rząd do 3 `PactCard` 480×680 (`scenes/ui/components/pact_card.tscn`: `pact`, `selected`, sygnał `selected(id)`), przyciski `NO PACT` i `SEAL THE PACT` (aktywny po wyborze), dolny pasek z demonem i dymkiem (1 kwestia, zmienia się po najechaniu); ← → Enter Esc; `SEAL` → `decide({id:"pact_choose", id: <id>|null})`; stan `&"pact_choice"`; piasek nie płynie (poza życiem) |
| `scripts/autoload/meta.gd`, `run.gd`, `game_api.gd` (zmiana) | `characters_unlocked`, `character_goals`, `last_character`, `active_pact`, `best_life_s`, `best_years`; `Run.character`; stany: `&"character_select"`, `&"character_unlock"`; akcje §2; `begin_life {character}` waliduje odblokowanie (sim: `--allow-locked`) |
| `scripts/ui/screen_router.gd` (zmiana) | przepływ §2; `pending_unlocks` kolejka |
| `scenes/screens/character_select/character_select.tscn` + `.gd` | wg makiety; `Background` (TextureRect 1920×1080, podmiana natychmiastowa, dither overlay `void` co drugi piksel jako tekstura), górny pasek, `Window` 1260×884 (wycinek tła, podest, postać ×3 `AnimatedSprite2D` idle 2 kl.? – statyczna w systemie → `idle` jeśli animator doda, `CHARACTER n / 5`, `NEW` plakietka, strzałki), (pas `FREE SPACE · TBD` usunięty – wybór Paktu na `ScreenPactChoice`, D13), `RightPanel` 520 (dwa warianty), `Thumbs` (5 głów 60 px → 42 px w pasku; zablokowane czarne), podpowiedzi; sterowanie: ← → Q E, Enter = `BEGIN`, Esc = menu (M12); `BEGIN` → `decide({id:"begin_life", character})` |
| `scenes/screens/character_unlock/character_unlock.tscn` + `.gd` | wg makiety: tło odbite + dither + snop (`bone-shade` dither), postać ×4 wjazd 7 kl. (sylwetka `void` → kolor przez podmianę klatek), okno prawe (plakietka, nazwa 96 px Silkscreen – wielokrotność 8 ✓, motto, `GOALS MET` lista z odhaczeniami, Maszyna startowa + styl, karty plusa/minusa, `NOW AVAILABLE…`), `PLAY AS <NAME>` (primary), `CONTINUE` (secondary); `reduce_motion`: postać od razu |
| `scenes/ui/components/boon_card.tscn` | karta plusa/minusa: ikona ×2–×4 (`mach*`, `hourglass`, `victim`, `cursor`, zębatka), tytuł, opis; plus ramka `bone`, minus `blood` |
| `scenes/ui/components/unlock_goal_row.tscn` | `AFTER LIVES` / `REQUIREMENT`, kwadrat (odhaczony), pasek postępu `current/target` |
| `scenes/screens/life_summary/life_summary.gd` (zmiana) | pasek wyboru postaci? – Perki §2 „Lata są na pasku wyboru postaci” → górny pasek Select pokazuje `YEARS best`; podsumowanie bez zmian |
| `assets/sprites/characters/char_*.png` ×5, `char_*_locked.png` ×5, `bg_*.png` ×6 (import z systemu), `thumbs_60.png` (wycięte), `boon_icons_32.png` (10), `podium.png`, `dither_overlay.png`, `light_cone.png` | grafik |
| `assets/anim/characters/unlock_enter.tres` (7 kl. sylwetka→kolor – generowane per postać przez progowanie jasności? – animator robi 7 klatek ręcznie albo skrypt `anim.py --silhouette-fade`), `char_idle.tres` (2 kl. oddech, opcjonalnie) | animator |
| `data/balance.json` (zmiana) | `characters: {butcher_verdict_cost: 0.85, butcher_penance_cost: 1.15, penitent_penance_cost: 0.85, penitent_verdict_cost: 1.15, gambler_survivor_pts: 5, gambler_sand_rate: 1.05, clockmaker_start_helper: "executioner", clockmaker_start_machine: "key_chest" (D22b), clockmaker_manual_action: 1.2, unlock: {butcher_lives: 2, penitent_recruited: 5, gambler_lives: 4, gambler_best_life_s: 480, clockmaker_best_years: 25}, balance_target_pct: 0.10}` |
| `data/stats.json` (zmiana) | `manual_action_time_mult` (1.0), `start_helper` (none), `build_cost_mult_*` (M5 ✓) |
| `data/effects_catalog.json` (zmiana) | ✓ `character_boon/bane` jako `stat_mod` ze źródłem; nic nowego poza `manual_action_time_mult` i `start_helper` |
| `data/tutorial.json` (zmiana) | `FIRST_CHARACTER_SELECT` (na ekranie: „Oh. You've made friends. Pick one. They all end the same.”), `FIRST_UNLOCK` (na planszy – kwestia stała, nie flaga), `pact_choice_first` (Krąg V, raz na grę; EN „Five circles down and you still think you can bargain. Pick one promise. Only one holds.”) |
| `locale/strings.csv` (zmiana) | `CHAR_<id>_NAME/MOTTO/STYLE/BOON/BANE/LOCKED_HINT` ×5 (EN: THE CONDEMNED, THE BUTCHER, THE PENITENT, THE GAMBLER, THE CLOCKMAKER), `UI_CHOOSE_CHARACTER`, `UI_CHARACTER_FMT,CHARACTER {n} / {max}`, `UI_NEW`, `UI_BEGIN`, `UI_LOCKED`, `UI_AFTER_LIVES`, `UI_REQUIREMENT`, `UI_ANY_ONE_OF`, `UI_NEW_CHARACTER_UNLOCKED`, `UI_GOALS_MET`, `UI_NOW_AVAILABLE`, `UI_PLAY_AS_FMT`, `UI_CONTINUE`, `UI_ACTIVE_PACT`, `GOAL_RECRUITED_FMT`, `GOAL_SURVIVE_FMT`, `GOAL_YEARS_FMT`, `TUT_*` |
| `tests/unit/test_character_system.gd`, `test_character_unlocks.gd`, `test_character_flow.gd`; `tests/sim/test_characters_matrix.gd` | §12 |
| `docs/mechaniki/12_postacie.md`, `API.md`; `docs/perki/postacie.md` (projektant) | spec |

## 6. Dane

| id | start_machine | boon | bane | unlock |
| --- | --- | --- | --- | --- |
| condemned | key_box | – | – | od startu |
| butcher | sand_cage | `build_cost_mult_verdict ×0.85` | `build_cost_mult_penance ×1.15` | after_lives 2 |
| penitent | glass_path | `build_cost_mult_penance ×0.85` | `build_cost_mult_verdict ×1.15` | goal recruited_total 5 |
| gambler | key_box | `survivor_chance_add +5` | `sand_rate_mult ×1.05` | any: after_lives 4 / best_life_s 480 |
| clockmaker | key_chest (D22, D22b – potwierdzone) | `start_helper executioner` (Kat przy Maszynie startowej) | `manual_action_time_mult ×1.2` | goal best_years 25 |

Teksty motto/opisów – projektant. Tła: cela, rzeźnia, kaplica z witrażem, jaskinia hazardu, warsztat z tarczą.

## 7. Logika krok po kroku

1. **Boot:** `Meta.characters_unlocked` (domyślnie `[condemned]`); `characters_unlocked.size() == 1` → `begin_life {character: condemned}` bez ekranu; inaczej `ScreenRouter.show(&"character_select", {selected: Meta.last_character})`.
2. **Wybór:** UI przewija (`select_character` to zdarzenie UI → podgląd; nie zmienia stanu gry); `BEGIN` → `decide({id:"begin_life", character})` → walidacja odblokowania → `Meta.last_character = id` → `start_life`.
3. **start_life:** `EffectSystem.reset()` → `CharacterSystem.apply(character)` → perki + Pakty (`active_pacts()` wg Kręgu i `pact`) → `LifeSystem.on_life_start()` (start_sand już z modyfikatorami) → `MachineSystem.build_free(def.start_machine)` → `SchematicSystem.start_life()` (`bought = [start_machine]`) → reszta.
4. **Postęp celów:** `recruited_total` na `helper_recruited {source: recruit}` (najem nie liczy – ROBOCZE), `best_life_s` i `best_years` na `settle`.
5. **settle:** `unlocks = check_unlocks()` (tylko niedblokowane; `any`/`all`); `Meta.characters_unlocked += unlocks`; `summary.unlocks`; `Save`.
6. **Po śmierci (router):** `unlocks` → `character_unlock` ×n (kolejka) → `life_summary` → (`scar_tree`) → `BEGIN LIFE` → jeśli `unlocked > 1` i nie `play_as_pending` → `character_select`; `PLAY AS` → `Meta.last_character = id`, `play_as_pending = true` → po `BEGIN LIFE` start bez ekranu wyboru (ROBOCZE) – albo ekran wyboru z zaznaczoną (makieta: „od razu do wyboru postaci z nią zaznaczoną”) → **przyjmujemy makietę: `PLAY AS` → po podsumowaniu ekran wyboru z zaznaczoną postacią**.
7. **Aktywny Pakt:** `ScreenPactChoice` tylko Krąg ≥ V i ≥ 2 Pakty wyryte (D13, D13b), raz na start gry na tym Kręgu (nie co życie); `pact_choose(id|null)` zapisuje `Meta.active_pact` (`null` → `&""`), emituje `pact_chosen(id)`; `ScarTreeSystem.active_pacts()`; `NO PACT` zeruje efekty i ceny wszystkich Paktów. Jeśli `active_pact` wskazuje Pakt już niewyryty (reset drzewa) → ekran pojawia się ponownie przy następnym starcie.
8. **Zegarmistrz (D22, D22b – Skrzynia Kluczy + Kat):** `HelperSystem.start_life`: Kat (`origin: character`) przypisany do Maszyny startowej od 0:00, zajmuje 1 z 2 miejsc, normalne utrzymanie (5 Krwi / 30 s; brak Krwi → `UNPAID`); `manual_action_time_mult` → czas `occupied` × 1.2 gdy `placed_by == &"player"` (nie `work_time`). Z Pact of the Flock: 2 pomocnicy na start (ROBOCZE).
9. **available_actions:** stan `pact_choice`: `pact_choose` per wyryty Pakt + `null` (`NO PACT`); stan `character_select`: `begin_life` per odblokowana postać; `character_unlock`: `continue_unlock`, `play_as`. Boty: parametr `character` z argów; macierz postać × bot u Analityka.

## 8. UI / ekrany

- Makiety: `ScreenCharacterSelect.html`, `ScreenCharacterUnlock.html` (HD koncept; „styl i rozmieszczenie będą inne – makieta mówi, co ma być”).
- Komponenty: `BoonCard`, `UnlockGoalRow`, `Thumbs`, `CharacterCard` (system) → wariant duży; `ScreenPactChoice` – układ w grafika/03 §19, komponent `PactCard` (grafika/02 #31a), makieta `ScreenPactChoice.html` (grafik, równolegle), zrzut `assets/Ekrany_zrzuty/ScreenPactChoice.png`.
- Pokazać: pierwszy start bez ekranu; po 2 życiach plansza Rzeźnika (wjazd), `PLAY AS` → wybór z Rzeźnikiem; wybór: tła zmieniają się bez mignięcia, zablokowane `???` z paskami postępu (`ANY ONE OF` u Hazardzisty), `LOCKED`; `BEGIN` → życie z Klatką z Piaskiem i cenami Wyroków −15%; Krąg V: pas Paktów.
- Zaślepki: pas pod postacią usunięty (D13), wybór Kręgu (M12 może tu trafić – zostawić miejsce w górnym pasku), docelowe grafiki.

## 9. Grafika i animacje

- **W systemie designu:** postacie 128×200 ×5 + locked, tła 640×360 ×6, makiety 2 ekranów, ikony plusa/minusa ze sprite'ów (`mach*`, `hourglass`, `victim`, `cursor`) + zębatka.
- **Grafik dorabia:** import i cięcie miniatur, podest, dither overlay (tekstura 2×2), snop światła ditherem, karty plusa/minusa, wiersze celów, `PactCard` ×3 (pieczęć Paktu ×3, 3 ikony gałęzi `ICON24` ×2), przyciski `NO PACT`/`SEAL THE PACT`, górny pasek; **docelowe postacie i tła „o wiele dokładniejsze” – po MVP** (wpis `assets.json` status `sketch`). System designu: Ekrany Postacie „w grze M11 (szkice)”.
- **Animator:** `unlock_enter` 7 kl. (sylwetka → kolor: klatki z progowaniem palety – skrypt `anim.py --fade-in 7` generuje z PNG postaci przez stopniowe odsłanianie rzędów/ditheru), opcjonalny `idle` 2 kl.; `reduce_motion`: od razu.

## 10. Samouczek

`FIRST_CHARACTER_SELECT` (kwestia na ekranie wyboru – demona na tym ekranie **nie ma** (Postacie §4) → **kwestia jako tekst w górnym pasku bez awatara**, ROBOCZE; albo pominąć – do decyzji), `pact_choice_first` (Krąg V, na `ScreenPactChoice` – tu demon **jest**: awatar + dymek na dolnym pasku, raz na grę; po najechaniu na kartę dymek zmienia się na kwestię danego Paktu – `mechaniki/16` §6). Plansza odblokowania nie ma demona.

## 11. Zadania per agent

1. **Mechanik:** `CharacterDef`, `CharacterSystem`, zmiany Life/ScarTree/Machine/Helper/Meta/GameAPI/Router, `ScreenPactChoice` + `PactCard` (D13, D13b; `mechaniki/16`), `pact_choose`/`pact_chosen`, `manual_action_time_mult`, `start_helper`, `--allow-locked`, testy, `postacie.md`, `API.md`. Kolejka: „nawróceni” = zrekrutowani, najem nie liczy, `PLAY AS` przepływ, Steady Hand × Zegarmistrz, Rzeźnik tylko budowa.
2. **Projektant perków:** 5 `.tres` (teksty motto/styl/boon/bane EN/PL, `LOCKED_HINT`), `docs/perki/postacie.md` (propozycje po MVP: postacie „różne”, nie pod styl – H4; Zegarmistrz rozstrzygnięty – D22b: Skrzynia Kluczy + Kat), kwestie demona na `ScreenPactChoice` (`PACT_SAY_<id>` ×3 + `PACT_SAY_NONE`, EN/PL), ikony plusa/minusa mapowanie.
3. **Grafik:** oba ekrany, komponenty, import grafik, `docs/grafika/ekrany/character_select.md`, `character_unlock.md`, `assets.json` (status `sketch`), system designu.
4. **Animator:** `unlock_enter`, `idle`; skrypt fade; Animacje w systemie.
5. **Recenzent:** walidator 1 boon + 1 bane; modyfikatory przez `EffectSystem` (nie `if character == butcher` w kodzie); odblokowanie dopiero na `life_settled` (test: cel spełniony w trakcie nie odblokowuje); stary zapis bez pól postaci wczytuje się (Skazaniec); `docs/recenzje/M11.md`.
6. **Kustosz:** `STAN.md`, słownik (character ids, boon/bane, unlock mode, goal kinds, pact choice), `KOLEJKA.md`, Propozycje, brief M12.
7. **Analityk:** **macierz postać × bot** (5 × 5 botów: krwawy, duszny, pół na pół, hazardzista, automation) × 3 seedy × konto średnie; metryki `life_length_by_character`, `delta_vs_condemned_pct` (cel H4 ±10%), `character_best_style` (w którym bocie postać jest najlepsza), `unlock_life_index` (w którym życiu kampanii odblokowuje się każda postać – bot nowicjusz-stub), `active_pact_share` (Krąg V); scenariusze: sweep `butcher_verdict_cost ∈ {0.8,0.85,0.9}`, A/B Zegarmistrz wariant ROBOCZE vs propozycja projektanta, kampania 10 żyć → kiedy odblokowania; regresja `m11_postacie.yaml` (5 postaci × 1 seed, `--allow-locked`). Katalog: „Postacie” aktywny (alarm: `|delta_vs_condemned| > 10%`; jedna postać najlepsza we wszystkich stylach; postać bez stylu, w którym jest najlepsza; odblokowanie nigdy w 20 życiach). Raport skrótowy dla autora (kustosz).

## 12. Testy

- `test_character_system.gd`: `test_apply_butcher_costs`, `test_apply_penitent_costs`, `test_gambler_survivor_and_sand`, `test_clockmaker_helper_and_manual`, `test_condemned_none`, `test_start_machine_per_character`, `test_validator_one_boon_one_bane`, `test_order_character_before_perks`.
- `test_character_unlocks.gd`: `test_butcher_after_2_lives`, `test_penitent_5_recruited_cumulative`, `test_gambler_any_lives_or_8min`, `test_clockmaker_25_years`, `test_unlock_only_on_settle`, `test_multiple_unlocks_queue`, `test_mode_all`, `test_old_save_defaults_condemned`.
- `test_character_flow.gd`: `test_first_start_no_select`, `test_select_after_first_unlock`, `test_locked_cannot_begin`, `test_play_as_preselects`, `test_clockmaker_starts_with_key_chest_and_executioner`.
- `test_pact_choice.gd`: `test_screen_hidden_below_circle5`, `test_screen_skipped_with_zero_pacts`, `test_only_carved_pacts_listed`, `test_choice_persists_across_lives`, `test_no_pact_zeroes_effects_and_prices`, `test_active_pact_prices_only_active`, `test_screen_returns_after_tree_reset`.
- `tests/sim/test_characters_matrix.gd`: 5 postaci × bot krwawy × seed 1 → wszystkie życia kończą się; `test_allow_locked_arg`; `test_determinism_m11`.
- Statystyczne: brak (bez nowej losowości); Hazardzista +5 pkt sprawdzany w teście Ocalonego 10 000 (M6 test parametryzowany).

## 13. Kryteria akceptacji

- [ ] Świeże konto: start od razu jako Skazaniec, bez śladu innych postaci.
- [ ] Po 2 życiach: plansza `NEW CHARACTER UNLOCKED · THE BUTCHER` z wjazdem, `GOALS MET ✓ 2 LIVES`, `PLAY AS` / `CONTINUE`; potem podsumowanie; kolejny start od ekranu wyboru.
- [ ] Ekran wyboru: ← → przewija w kółko, tło zmienia się bez mignięcia, `CHARACTER 2 / 5`, `NEW` na Rzeźniku; zablokowani `???` z warunkami i postępem (`ANY ONE OF` u Hazardzisty); `LOCKED` nie startuje; `BEGIN` → życie z właściwą Maszyną startową i modyfikatorami (Rzeźnik: Klatka z Piaskiem za 0:13 zamiast 0:15; Hazardzista: tempo 1,05 S/S; Zegarmistrz: Kat stoi przy Skrzyni Kluczy od startu, ręczne wejście ofiary 20% dłuższe).
- [ ] Pokutnik po 5 rekrutacjach łącznie (przez kilka żyć); Hazardzista po 4 życiach **lub** 8:00; Zegarmistrz po 25 latach w życiu; dwa odblokowania naraz → dwie plansze.
- [ ] Krąg V: `ScreenPactChoice` po menu, przed wyborem postaci; na Kręgu < 5 ekran się **nie pokazuje** (działają wszystkie wyryte); z 0 wyrytymi Paktami **pomijany**; pokazuje tylko wyryte Pakty jako `PactCard` z nazwą, 3 gałęziami, efektem, ceną i pieczęcią; wybór działa **przez całą grę** (kolejne życia nie pokazują ekranu, `Meta.active_pact` zachowany); `NO PACT` **zeruje efekty i ceny** wszystkich Paktów; `SEAL THE PACT` aktywny dopiero po wyborze; ← → Enter Esc; demon komentuje 1 kwestią; `pact_chosen(id)` w dzienniku.
- [ ] Zegarmistrz startuje ze Skrzynią Kluczy i Katem przy niej (D22b).
- [ ] Restart gry zachowuje odblokowania i ostatnią postać; stary zapis działa.
- [ ] `reduce_motion`: postać bez wjazdu; brak przezroczystości (dither).
- [ ] Macierz Analityka: każda postać ±10% od Skazańca albo zgłoszone odchylenie; testy, harness, regresja `m11_postacie`; `STAN.md`, słownik.

## 14. Ryzyka i pułapki

- **Zegarmistrz** – D22 rozstrzyga plus/minus, D22b Maszynę startową (Skrzynia Kluczy); ewentualna podmiana = zmiana `.tres`.
- **`ScreenPactChoice` a `CONTINUE`** (D29): wznowienie zapisanego życia nie pokazuje ekranu – `active_pact` jest w zapisie.
- **Tła 640×360 ×3** – pełny ekran; dither jako tekstura nakładana (bez alfa).
- **Kolejność modyfikatorów** – postać przed perkami; `Pact of the Flock` + Zegarmistrz: pomocnik startowy bez Maszyny – OK.
- **`best_life_s` 8:00** – życie 1 ma ~3 min; cel osiągalny ok. 5. życia – Analityk sprawdza `unlock_life_index`.
- **Ekran wyboru a Analityk** – headless pomija ekran (`--character`), ale `begin_life` musi walidować odblokowanie tak samo (z `--allow-locked` jako wyjątek).

## 15. Co zostawiamy na później

Docelowe grafiki postaci i teł, kolejne postacie („różne”), plusy z latami (Q12), wybór Kręgu (M12), osiągnięcia za odblokowania (M14), zmiana Paktu w trakcie gry na Kręgu (poza MVP – wybór jest na całą grę, D13b).
