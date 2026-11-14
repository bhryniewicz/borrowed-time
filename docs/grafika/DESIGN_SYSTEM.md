# Rejestr systemu designu

Właściciel: Grafik (sekcje i grupa Animacje – Animator). Ten plik mówi każdej sesji Grafika, gdzie jest system designu, jak gra mapuje się na jego kategorie i kiedy był synchronizowany. Odtworzony w M0 (31.10.2026) po pivocie – stara wersja (13 kolorów, 640×360) jest w `docs/archiwum/stary_koncept_2026-10/grafika/` i nie obowiązuje.

## Link

| Co | Link |
| --- | --- |
| System designu „Borrowed Time” (typ Design System, źródło prawdy o wyglądzie) | https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K |
| Kopia w repo | `docs/grafika/` z 28.10.2026 (`tokens.json`, `makiety_html/`, `assets/`, opisy `00–05`) |
| Stary eksport Concept V2 (archiwum, nie edytować) | https://claude.ai/artifact/CKiZToX9ct7hXaTB7vgb43 |

Do systemu trafiają grafiki, komponenty i makiety – **ustalenia mechaniczne nie (A4)**. Przy sprzeczności makiety z mechaniką obowiązuje `docs/DECYZJE.md`.

## Kategorie systemu (stan indeksu 29.10.2026)

Grupy podglądów / assetów w `project/design-system.json`: `Resources`, `Characters`, `Backgrounds`, `Gore`, `Cards`, `Rooms`, `Counter`, `Backroom`, `Machine`, `Years` (od v161, M9: ikony Kajdan, Niepokoju, Kręgu, zrzuty ekranów M9), `Menu` (M12: logo robocze, tło menu, plansze intro, zrzuty ekranów menu), `Animations`. Fundamenty (tokeny, typografia, krawędzie, cienie) żyją w `project/tokens.json`; komponenty i ekrany w `components/`.

## Mapa: gra → system designu

Pole `category` w `data/assets.json` przyjmuje wartości z pierwszej kolumny; `tools/art/ds_sync.py` grupuje według niej zmiany (dla plików spoza manifestu – według ścieżki, `PATH_CATEGORY`).

| Kategoria (`category`) | Ścieżki w grze | Grupa assetów w systemie | Komponent / plik systemu |
| --- | --- | --- | --- |
| Fundamenty | `art/palette.json`, `assets/palette/`, `assets/theme/main_theme.tres`, `assets/fonts/` | – | `project/tokens.json` (`color.tokens`, `type`, `border`, `shadow`) |
| Interfejs | `assets/theme/9p_*.png`, `art/src/theme_9p_*.json`, `assets/sprites/ui/`, `scenes/ui/`, `shaders/` | – | komponenty w `components/bundle.js` + `bundle.css` + `preview.html` (`Panel`, `Button`, `Tag`, `Meter`, HUD…) |
| Zasoby | `assets/sprites/resources/` | `Resources` | `ResourceTile`, `ResourceCounter` |
| Maszyny | `assets/sprites/machines/`, `assets/sprites/gore/` | `Machine`, `Gore` | `MachineSprite`, `MachineCard`, `MachinePanel`, `MachineListItem`, `BloodStain` |
| Postacie | `assets/sprites/victims/`, `helpers/`, `characters/`, `backgrounds/` | `Characters`, `Backgrounds` | `Damned`, `HelperStatus`, `CharacterCard` |
| Zaplecze | `assets/sprites/backroom/`, `rooms/`, `trophies/` | `Backroom`, `Rooms` | ekrany Zaplecza |
| Lada | `assets/sprites/counter/` | `Counter` | `ScreenDemonCounter` |
| Koperty i karty | `assets/sprites/cards/` (atlasy + `atlas.json`, żetony `chip_*`), `art/cards/`, `shaders/demonic_holo.gdshader` | `Cards` | `FateCard`, `HandSlot`, `Envelope`, `EnvelopeRow`, `EffectChip` |
| Drzewka | ikony perków i premii (`assets/sprites/scar_tree/`, generator `art/scar_tree/`) | `Machine` (rendery) | `ScreenScarTree`, `ScreenUpgradeTree`, `ScreenSchematics` |
| Ekrany | `scenes/cellar/`, `scenes/screens/`, `scenes/main/`, `assets/sprites/menu/` (M12, `art/menu/gen_menu.py`) | zrzuty, `Menu` | `components/Screen<Nazwa>/preview.html`, sekcje `01-*-Ekrany-*.md` |
| Interfejs – Lata i Kajdany (M9) | `assets/sprites/ui/shackles/`, `art/shackles/gen_m9.py` | `Years` | `YearsBar`, `ShackleCard`, ikony Kajdan |
| Animacje (Animator) | `art/anim/`, `assets/anim/` | `Animations` | sekcje tematyczne (D42) |

Poza synchronizacją: `tests/scenes/`, `scenes/game/` (sceny testowe), `data/assets.json` (manifest – zmiana wpisu nie zmienia wyglądu sama w sobie).

## Makiety

| Ekran | Makieta | Stan | W Godocie |
| --- | --- | --- | --- |
| Piwnica | **v4 (14.11.2026, D222): `views/ScreenCellar-v4.html` (karta `CellarV4Proposal`, kopia `docs/przeglad_13_11/ekrany/`) – w grze 1:1, opis w `01-1-Ekrany.md` „Piwnica v4 (przegląd 13.11 – w grze)” (v198), spec `ekrany/cellar.md` §Piwnica v4.** Wcześniej: `views/ScreenCellar.html` (system v121) / `makiety_html/ScreenCellar.html`, zrzut `assets/Ekrany_zrzuty/piwnica_hd_1920_1080_v4_zsyp_i_demon_na_dolnym_pasku.webp` (sprzed v120) | HD v4 + alarm/pauza (v121) | M0: rama; M1: rama z rurami/żarówkami, tablica, prawy panel HUD, dymek demona, `LAST CHANCE`, `TIME PAUSED`; **M2: ściana z Zsypem i pierścieniami, posadzka, Maszyny, ofiary z wyceną, plamy, zakładka MACHINES** (`scenes/cellar/cellar.tscn`, `wall.tscn`, `floor.tscn`, `scenes/ui/`, spec `ekrany/cellar.md`) |
| Budowa Maszyny | `views/ScreenBuildMachine.html` (system v127) / `makiety_html/ScreenBuildMachine.html` – zastępuje `ScreenBuildTrap` (pułapki) | HD, w grze M2 | **M2: nakładka z pauzą** (`scenes/screens/build/build_screen.tscn`, spec `ekrany/build.md`) |
| Drzewo Blizn, Koniec życia | `views/ScreenScarTree.html` (v131: zamienniki D17b – Chalk Outline, Ripe Sinners, Prayer Bones, Turned Glass), `views/ScreenLifeSummary.html` | HD koncept | **w grze (M3 faza B)**: `scenes/screens/scar_tree/`, `scenes/screens/life_summary/` (grafiki z kodu makiet – `art/scar_tree/gen_scar_tree.py`) |
| Lada, Zaplecze, Kaplica | `views/ScreenDemonCounter.html`, `views/ScreenBackroom.html`, `views/ScreenChapel.html` (v138) + `components/KeyChoicePopup` (v139) | HD v3 (demon B) | **w grze (M4 faza B)**: `scenes/screens/counter/`, `scenes/screens/backroom/` (mapa, Złomowisko-okno), `scenes/screens/chapel/`, `scenes/ui/components/key_choice_popup.tscn` (spec `ekrany/counter.md`, `ekrany/backroom.md`) |
| Stół kreślarski | `views/ScreenSchematics.html` (v141, kanon M5) / `makiety_html/ScreenSchematics.html`, zrzut `assets/Ekrany_zrzuty/schematy_hd_1920_1080_m5.webp` | HD, kanon | **tak (M5 faza B)** – `scenes/screens/schematics/drafting_screen.tscn`, spec `ekrany/drafting.md` |
| Oferta schematu 1 z 3 | `views/ScreenSchematicOffer.html` (v143) / `makiety_html/ScreenSchematicOffer.html`, zrzut z gry `assets/Ekrany_zrzuty/schematy_oferta_hd_1920_1080_m5.png` | HD | **tak (M5 faza B)** – `scenes/screens/schematics/offer_screen.tscn` + `OfferButton` na dolnym pasku |
| Chór, Alembik, Próg, karta Ocalonego, pomocnik | `views/ScreenChoir.html`, `views/ScreenAlembic.html` (sekcja **Ekrany · Zaplecze: Chór i Alembik** – akapit „W grze (M6)”, v147), `components/SurvivorCard` (v146) | HD v3 | **tak (M6 faza A, placeholdery na kontrakcie API §4.1)** – `scenes/screens/choir/`, `scenes/screens/alembic/`, `survivor_card.tscn`, `helper_view.tscn`, `helpers_tab.tscn`, Próg na mapie Zaplecza (spec `ekrany/choir.md`, `ekrany/alembic.md`) |
| Hakownia i Piec | `views/ScreenHooks.html` (sekcja **Ekrany · Zaplecze: Hakownia i Kaplica** – akapit „W grze (M7)”, v149) / `makiety_html/ScreenHooks.html`, zrzut `assets/Ekrany_zrzuty/hakownia_i_piec_hd_1920_1080_v3.webp` | HD v3 | **tak (M7 faza A, pusty stan / dane przykładowe w `tests/scenes/m7_screens_probe`)** – `scenes/screens/hooks/hooks_screen.tscn`, `trophy_pop.tscn`, `ChuteTip`, `RoomDemon` (spec `ekrany/hooks.md`) |
| Otwieranie Koperty, Drobny Druk, Ręka | `views/ScreenEnvelopeOpen.html` / `makiety_html/ScreenEnvelopeOpen.html`, zrzuty `otwieranie_koperty_*`, `drobny_druk_oferta_demona`, `piwnica_otwarta_reka_*` | HD | **tak (M8 faza A, stany przykładowe w `tests/scenes/m8_screens_probe`)** – `scenes/screens/envelope/envelope_open_screen.tscn`, `fate_card.tscn`, `envelope.tscn`, `hand_slot.tscn`, `hand_window.tscn`, `hand_button.tscn`, `fine_print_button.tscn`, `envelopes_tab.tscn` (spec `ekrany/envelope.md`, `ekrany/hand.md`) |
| Wybór Kajdan, Lata w HUD, Scena Demona, koniec gry, dział Lat na Ladzie | `views/ScreenShackles.html`, `views/ScreenDemonScene.html`, `views/ScreenGameEnd.html` (v161 faza A; **v163 – zrzuty z gry na prawdziwym stanie**, `Years/screens/m9b-*`), komponenty `ShackleCard`, `YearsBar`, `LastChanceButton` (ARMED) | HD, zaprojektowane w M9 (D83) | **tak (M9 faza B)** – `scenes/screens/shackles/shackle_pick.tscn`, `demon_scene/`, `game_end/`, `scenes/ui/hud/years_bar.tscn`; router `cellar.gd`; specyfikacje `ekrany/shackles.md`, `demon_scene.md`, `game_end.md`, `counter.md` §M9 |
| Drzewko Maszyny (THE MACHINE) | `views/ScreenUpgradeTree.html` (v164: render v2 + zrzuty z gry `Machine/screens/m10-*`), sekcja **Ekrany · Perki w grze** (akapit „W grze (M10)”), komponenty `GearNode`, `NodeCard` (Drzewka) | HD v2 render, w grze M10 | **tak (M10)** – `scenes/screens/upgrade_tree/upgrade_tree.tscn`, `gear_node.tscn`, `node_card.tscn`, `shaders/sand_flow.gdshader`, `mono_locked.gdshader`; przycisk `THE MACHINE · M` w `right_panel.gd`; spec `ekrany/upgrade_tree.md` |
| Wybór postaci, plansza odblokowania, wybór Paktu | `views/ScreenCharacterSelect.html`, `views/ScreenCharacterUnlock.html`, `views/ScreenPactChoice.html`; sekcje **Ekrany · Postacie** i **Ekrany · Wybór Paktu** (akapit „W grze (M11)”, zrzuty `Characters/screens/m11-*`); komponenty Postacie (`CharacterSidePanel`, `CharacterMod`, `UnlockGoal`, `UnlockBanner`, `SelectArrow`, `CharacterThumbs`) | HD koncept, w grze M11 (szkice postaci) | **tak (M11)** – `scenes/screens/character_select/`, `character_unlock/`, `pact_choice/`, `scenes/ui/components/boon_card.tscn`, `unlock_goal_row.tscn`, `pact_card.tscn`; specyfikacje `ekrany/character_select.md`, `character_unlock.md`, `pact_choice.md` |
| Menu główne, ustawienia, intro, pauza, ostrzeżenie, credits, podświetlenie samouczka | sekcja **Ekrany · Menu i samouczki** (`01-7-Ekrany-Menu.md`, HD od M12: zrzuty z gry `Menu/screens/m12-*`, grafiki `Menu/` – logo robocze, tło menu, 6 plansz intro) | HD w grze M12 (placeholdery) | **tak (M12)** – `scenes/screens/menu/*.tscn`, `scripts/ui/{main_menu,pause_menu,settings,content_warning,intro,credits}_screen.gd`, `menu_bits.gd`, `tutorial_hint.gd` (Overlay w `main.tscn`); spec `ekrany/menu.md`; audyt `audyt_M12.md` |
| Ekran startowy, Ustawienia, napisy końcowe (Z15–Z17, D211, 14.11.2026) | sekcja **Ekrany · Menu i samouczki** – „Menu główne (ekran startowy)”, „Ustawienia”, „Credits” (zrzuty z gry 14.11); komponent `PlaqueButton` (Fundamenty, obok Button) | w grze (v197) | **tak** – `main_menu_screen.gd`, `settings_screen.gd`, `credits_roll.gd`, `plaque_button.gd` (+ `plaque_button.tscn`), `chain_slider.gd`, `lever_toggle.gd`, `menu_backdrop.gd` + `shaders/menu_backdrop.gdshader`; spec `ekrany/menu.md` §3, §5, §6; zrzuty `~/Downloads/v3-zrzuty/14_przeglad/z16/` |
| Pozostałe ekrany | `makiety_html/Screen*.html` | wg `03_ekrany.md` | nie |

## Rozjazdy gra → system (D56) – M1, 31.10.2026

Poprawione w grze według systemu: (1) `9p_frame` ma dolny pas `void-2` 4 px (`.cl-frame` inset −4), (2) tablica 4 px w prawo – x 462…1082 jak w makiecie, (3) rury na 4 bokach (10 px, border-box) + 6 złączek + żarówki z dwiema warstwami `bulb-glow` wg `.cl-pipe/.cl-joint/.cl-bulb`, (4) dolny pasek wg wariantu D (awatar 84×84 (264, 962), dymek 700 (368, 966), ogon), (5) interlinia etykiet jak `lineHeight` w tokenach (`silkscreen_<n>.tres`), `LabelBody` bez dodatkowych 6 px. Dodane do systemu (v121): `LastChanceButton` z ceną w Latach (L3) zamiast Blizn/szansy, położenie w alarmie i pauza bloku klepsydry w `ScreenCellar`, opis w `01-1-Ekrany.md`.

Wzór pasków pauzy – rozstrzygnięte (D57, Q-039, M2): jeden wzór jak w Piwnicy (`.cl-hg.paused`, 18/18); w grze kafel `9p_stripes_pause` 50×50 (`(x+y) mod 50 < 25` → `void`), opis w README `PausedBadge` (v127). Stare kafelki 6/2 itd. w innych widokach systemu – nieaktualne (poprawka tylko na prośbę autora).

## Rozjazdy gra → system – M2 faza B, 02.11.2026

- Siatka posadzki: makieta (wariant D) stawia Maszyny środkami podstaw w x 480…1120 co 160, y 500/680/860 (w px pola). Gra bierze pozycje z `balance.json → floor.origin_px` (Mechanik, ROBOCZE 80,300). Propozycja Grafika: `[400, 340]` (o 20 px niżej niż makieta – miejsce na plakietkę grzechu pod ofiarą, D17) – Q-048.
- Ceny mocowań `RING 40/80/160/320` (D28): brak klucza w danych – napis `RING` bez ceny do Q-048.
- Plakietka grzechu pod ofiarą (Tag „w grze”: znak Ciężaru + ikona grzechu + 3 litery) – makieta Piwnicy jej nie pokazuje (README `Tag` i `Damned` mówią o niej); zostaje wg D17.
- `MACH_HD` w `bundle.js`: cień `s` z alfy na `void` (v127) – spójnie z taśmami `machines_hd_b` (v126) i sprite'ami gry (Q-045).

## Rozjazdy systemu z kanonem (Q-002) – zamknięte 31.10.2026

Decyzja autora 31.10: system designu jest źródłem prawdy o wyglądzie; liczby mechaniki w makietach poprawiamy według `DECYZJE.md`. Publikacja: wersja 120 (`1793459705-902e`).

| Rozjazd | Było w systemie | Jest (kanon) | Pliki systemu |
| --- | --- | --- | --- |
| Pierścienie (D28) | `RING 60 / RING 120` | `RING 40 / 80` (dalej 160, 320 Krwi; pierścień = poziom Tłumu) | `views/ScreenCellar.html`, `01-1-Ekrany.md` |
| Pieczęć (D24) | `SEAL` 8 lat | 5 lat, opis „Two at once: you pick one.” | 7 widoków z Ladą (`ScreenCellar/DemonCounter/Backroom/Choir/Alembic/Hooks/Chapel`), `01-5-Ekrany-Lada-i-Zaplecze.md` |
| Mechanizm (D14, D14c) | kafel `Mechanism` w HUD, koszty `mechanism`, karty MECHANISM / TINKER'S CRATE, kafel części | tylko Złom; karty SCRAP HANDFUL (+4) / SCRAP CRATE (+12) | widoki j.w., `bundle.js` (`FATE_CARDS`), `PartTile`, `MachineCard`, `MachineListItem`, `index.d.ts` |
| Ceny Maszyn (balans §4.1, D14) | tier I z Złomem, tier II–III z piaskiem | tier I tylko piasek; tier II 75/15 + 3 Złom, Seria 125/25 + 6, tier III 250/50 + 10 (Próba 60+60 / 175+175) | widoki j.w., `MachineCard`, `MachineListItem` |
| Cela → Chór | `CELL` (kafel Dusz), WARM CELL, „flees the Cell”, CONVERTED | `CHOIR`, WARM CHOIR, „flees the Choir”, RECRUIT | widoki j.w., `bundle.js`, `EffectChip`, `ClassChoice` |
| Karty Losu (mechaniki/10) | „Play on the door / line”, „conversion”, THE KEY „+1 Slot” | Zsyp i pierścienie, rekrutacja −20%, KEY „Open a room or +1 Slot” (D1) | `bundle.js` (`FATE_CARDS`) |
| Postacie (mechaniki/12, D22b) | start TRAPDOOR / STOCKS / THE SCALE, „SELF-ACTING”, „CONVERT 5” | SAND CAGE / GLASS PATH / KEY CHEST (+ Kat u Zegarmistrza), „HAND ACTIONS 20% SLOWER”, „RECRUIT 5”, „+5 PTS” | `bundle.js` (`CHARACTERS`, `sprAt` rysuje Maszyny HD), `ScreenCharacterUnlock.html` |
| Nazwy zakazane w podglądach | HELP / HINDER, `durability`, THE PRESS, KEY IN GLASS, „Build traps” | BUILD / FURY, bez wytrzymałości, ACID VAT, BLOOD JAR, „Build machines” | `Button`, `Meter`, `MachinePanel`, `Cover` |
| Sekcja i grupa „Pułapki” | „Pułapki” (sekcja `02-Pulapki.md`, grupa kart, README) | „Maszyny” (ścieżka pliku `project/02-Pulapki.md` bez zmian) | `02-Pulapki.md`, `README.md`, podglądy `MachineSprite/MachineCard/MachinePanel/BloodStain`, `LastChanceButton` → „Koniec czasu” |

Świadomie zostawione (koncepty do przerobienia razem z ekranem, nie liczby):
- ~~`views/ScreenSchematics.html`~~ – przerobiona na kanon w M5 (v141).
- `views/ScreenBuildTrap.html` – tylko wzór okna z pauzą (`03_ekrany.md` §15).
- Komponenty wycofane bez scen (`PerkBranch`, `SurvivorRow`, `TrapCard`, `Nest`, `SchematicRow`, `BetOption`…) – zostają w systemie do wglądu; usunięcie tylko na prośbę autora.
- Ilustracje kart `mechanism` / `tinkers_crate` / `warm_cell` (atlas `Cards/hd`) pokazują stary motyw – do przerysowania (lista DO NARYSOWANIA).
- Angielskie nazwy Maszyn w systemie (`THE RACK`, `GLASS PATH`, `GIBBET OF SHAME`) różnią się od propozycji w `SLOWNIK.md` §2.1 (`GREAT WHEEL`, `GLASS WALK`, `CAGE OF SHAME`) – słownik oddaje decyzję grafikowi; zostają nazwy systemu, zgłoszone Kustoszowi.

## Rozjazdy gra → system – M4 faza A, 02.11.2026

- Wszystkie grafiki Lady, Zaplecza i Kaplicy wzięte 1:1 z systemu (v136; zgodność piksel w piksel z `ScreenDemonCounter`). Nowe w systemie (v137): `Backroom/map-scrapyard-built.png`, `map-workshop-open.png`.
- `map-floor.png` jest w systemie w skali ekranu (1416×960, ×1) i ma ok. 800 px poza siatką ×3 (rejon x 220–380, y 152–173) – zostaje jak w systemie.
- `mechaniki/04` mówi o krysztale na bryle 8×8 ×2; makieta Piwnicy pokazuje pełną ikonę 13×17 ×2 przy prawym boku – obowiązuje system (D56).
- Ścieżki scen: `03_ekrany.md` (`scenes/counter/`, `scenes/backroom/`) vs kamień M4 (`scenes/screens/counter/`, `scenes/screens/backroom/`) – w fazie B wg kamienia i `zasoby-godot`.

## Rozjazdy gra → system – M4 faza B, 03.11.2026

- Nowy komponent w systemie (v139): `KeyChoicePopup` (D1) – makieta mapy nadal pokazuje stary modal `… IS LOCKED` (poprawka tylko na prośbę autora).
- 9-patche M4 z CSS makiet (`.rm-ptag`, `.rm-offer`, `.rm-part.given`, `.stamp`, `.ov-badge--run`, obrys wyboru) – bez zmiany wyglądu względem systemu; `9p_chip_*`, `9p_crystal_tile`, `9p_badge_run` powiększone o 2 px (środek 9-patcha był 0 px – rozjechane tło).
- Gra bez demona-awatara w rogu ramy na Ladzie/Zapleczu (W2) i bez Progu/tacy z Trofeami (M6/M7). Chór/Alembik/Piec/Hakownia na mapie jako `NOT YET`.
- Furia (makieta) = Szał `FRENZY` (dane); wybór Maszyny w karcie towaru (ROBOCZE, API.md).

## Rozjazdy gra → system – M7 faza A, 04.11.2026

- **Rozmiar rzadkich (Q1, D83, D56):** gra jak makiety – `victim-<typ>-glow-1/2` 36×52 **×2** (72×104) jako pełna postać zamiast zwykłego 24×36 ×3. Kanon O5 („32×48 HD”, „ramka wyceny `alarm`”) – obowiązuje system: ramka wyceny `bone` (Niewinny) / `flesh` (Szczególny), `alarm` niesie poświata. `00_styl_i_zasady.md` §6 i `05_animacje.md` (×3, „podkład pod sprite”) były niezgodne z makietami – §6 poprawione; `05` (Animator) do ujednolicenia.
- Demon ze stałym miejscem na ekranach pomieszczeń Zaplecza (W2, Q-132 a) jak w makietach v3, ale **bez przycisku `COUNTER`** pod portretem (W2: demon nie jest skrótem do Lady); na mapie Zaplecza bez demona (D82).
- Nowe w systemie (v149–150): `Backroom/trophy-hammer/purse/deck/rosary.png`, `trophy-tooth/mask/hair/clock-reduced.png`, `Characters/special-<typ>.png` (5), `Resources/marked.png`, `crowd.png`, `sieve.png`; README grup, `Damned` README, akapity „W grze (M7)” w sekcjach Hakownia/Kaplica i Chór/Alembik. Tooltip Zsypu nie ma makiety – opisany w sekcji Hakowni (nowy element, panel `.rm-det`).
- Hak w makiecie ×4 (36×68), belka/gwóźdź ×3, piec i Trofea ×5 – skale w `data/assets.json` wg makiety.

## Rozjazdy gra → system – M10, 07.11.2026

- Render v2 drzewka ma staty sprzed D3 (COOLDOWN, QUEUE, STAINS, PICKUP, TO SAND, BLOOD CAP, CISTERN), demona ×3 i plakietkę `PENDULUM II` w pasku – w grze tory wg D3/D145, bez demona (W2) i bez `PENDULUM II`; render zostaje jako wzorzec wyglądu (poprawka tylko na prośbę autora).
- Nazwa wybranej premii w karcie: render `alarm`, gra `bone` (zasada 8 – `alarm` tylko zagrożenie). Opisane w README `NodeCard`.
- Prawy panel 492 px (render 484) – jak Stół kreślarski i stół Koperty.
- **Przyjęte przez Reżysera 07.11 (D83, rekomendacje Grafika):** (1) przycisk `THE MACHINE · M` na całą szerokość pod siatką zasobów prawego panelu (miga ramką 3 px `bone` do pierwszego otwarcia – flaga `FIRST_UPGRADE_TREE`); (2) górny pasek bez demona i bez `PENDULUM II`; (3) nazwa premii w `NodeCard` `bone`, nie `alarm`; (4) ramki rang IV `blood` / V `alarm` zostają wg README; (5) plakietka NOTABLE na drzewku – sama wartość (nazwa w karcie), KEYSTONE – nazwa i wartość. Zapisane w README `NodeCard` i sekcji Perki w grze (v165).
- `THIS LIFE · TOTALS`: krótkie nazwy premii (`UI_UT_SHORT_<KOD>`, ≤ 10 znaków, pełna w podpowiedzi), wartość w polu 52 px do prawej – bez obcinania etykiet w pół litery (render v2 miał pełne nazwy w szerszym panelu).
- `SchemNode` (bundle) – stary węzeł bez ikony; w grze `GearNode` (zębatka + płytka + ikona; assety `Machine/upgrade_tree/`). `GearNode`/`NodeCard` w systemie jako podglądy z renderów gry (bez kodu w `bundle.js`).

## Dziennik synchronizacji

| Data | Co zsynchronizowano | Kto |
| --- | --- | --- |
| 2026-10-31 | bez zmian w systemie: sceny Mechanika (boot/main) i scena testowa Animatora (3 plików) | grafik |
| 2026-10-31 | pierwsza synchronizacja po pivocie (M0): 17 tokenów = project/tokens.json systemu, Theme HD i 9-patche z tokenów, rama Piwnicy v4 z prostokątów – bez publikacji (45 plików) | grafik |
| 2026-10-31 | bez zmian w systemie: wpisy animacji Animatora w manifeście (1 plików) | grafik |
| 2026-10-31 | Q-002: makiety zgodne z kanonem (RING 40/80 D28, SEAL 5 D24, tylko Złom D14, Chór zamiast Celi, postacie seria B, sekcja Pułapki → Maszyny) – system v120 (0 plików) | grafik |
| 2026-10-31 | M1 HUD Piwnicy: rama (pas void-2, rury 4 boki, złączki, żarówki, alarm), tablica 462…1082, prawy panel, dymek demona (wariant D), LAST CHANCE, TIME PAUSED, interlinia fontów wg tokenów; system v121: LastChanceButton (12 Lat, L3) + alarm/pauza w ScreenCellar (94 plików) | grafik |
| 2026-10-31 | M1 v122: hourglass flow/alarm_flow/empty, bulbs on/alarm_blink, demon_avatar talk (Ekrany › Piwnica); executioner_hd/confessor_hd bez zmian względem systemu; pendulum = stary koncept, nie publikowany (Q-032) (23 plików) | animator |
| 2026-10-31 | bez zmian w systemie: jedyna zmiana w data/assets.json to 6 wpisów Animacje animatora (hourglass, bulbs, demon_avatar), już opublikowanych w v122 (1 plików) | grafik |
| 2026-11-02 | M2 faza A: system v124 – Maszyny tier I (spoczynek, _reduced, obrys), ofiary v3, plamy + rozbryzg, posadzka/ściana/Zsyp/pierścienie z makiety ScreenCellar, ikony 7 grzechów i 6 Ciężarów, waluta ⊘, HUD STREAK/KILLS, 9-patche M2 (PULL!, fala, wycena, Tag grzechu, MachineCard) (132 plików) | grafik |
| 2026-11-02 | M2 v125: Maszyny tier I work/work_reduced/idle_pulse, ofiary idle/walk/fall(+glow), gore_splash, cellar_chute_legs, hourglass_empty alarm (Q-040); sekcja 02-Pulapki-Posadzka.md (61 plików) | animator |
| 2026-11-02 | v126: machines_hd_b (36 plików) w palecie 17 tokenów (0 plików) | animator |
| 2026-11-02 | M2 faza B: system v127 – Ekrany: ScreenBuildMachine (Budowa w grze), Piwnica M2 (ściana/posadzka/Maszyny/ofiary/plamy, zakładka MACHINES); Interfejs: paski pauzy 18/18 (D57, README PausedBadge), MachineListItem w grze, 9p_mcard 28×28, Theme M2; Maszyny: MACH_HD cień s → void (Q-045); manifest: aliasy Q-043 (22 plików) | grafik |
| 2026-11-02 | M3 faza A: Drzewka – ikona Deeper Pockets w ScreenScarTree (v128); reszta grafik Drzewa Blizn/Końca życia i 9-patche wyeksportowane 1:1 z kodu makiet systemu (bez zmiany wyglądu) (119 plików) | grafik |
| 2026-11-02 | M3 Q-055: hourglass_rain (6 tumble), scar_tree (carve, carve_flash×6, scar_pop, seam_burst+_reduced); sekcja 01-3-Ekrany-Miedzy-zyciami-ruch.md (v129) (34 plików) | animator |
| 2026-11-02 | M3 faza B: system v131 – Ekrany: ScreenScarTree i ScreenLifeSummary w grze (sceny), zamienniki D17b w makiecie (Q-063: 4 ikony ICON24 co/rs/pb/tg, nazwy); Interfejs: PerkNode README (węzły v2 w grze), Theme M3 (warianty 9p; 8 9-patchy z niezerowym środkiem – wygląd bez zmian); manifest: stare id slotów usunięte (39 plików) | grafik |
| 2026-11-02 | Postacie: demon wariant A (bez znaków Piły, Q-067) – GRIDS.demon, Characters/demon.svg + README; Animacje: demon_avatar talk (GIF/PNG, 01-1-Ekrany); system v132 (3 plików) | grafik |
| 2026-11-02 | Animacje: demon_avatar talk przebudowany po przeprojektowaniu demona (wariant A, Q-067) – GIF/PNG w systemie v132 (2 plików) | animator |
| 2026-11-02 | Animacje: demon_avatar talk przebudowany po przeprojektowaniu demona (wariant A, Q-067) – GIF/PNG w systemie v132 (2 plików) | animator |
| 2026-11-02 | Drzewka: icon_perk_quick_conversion → icon_perk_quick_recruit, ScreenScarTree Quick Recruit (Q-073); Postacie: demon za Ladą wariant A (Q-069) – system v133 (9 plików) | grafik |
| 2026-11-02 | Postacie: demon wariant B (wybór autora) – GRIDS.demon, Characters/demon.svg, demon-counter-*.png (B), Characters/README, ScreenDemonCounter; Animacje: demon_avatar talk (B) – system v135–136 (8 plików) | grafik |
| 2026-11-02 | Animacje: demon_avatar talk przebudowany po wyborze wariantu B demona – GIF/PNG i wpis 01-1-Ekrany w systemie v135–136 (2 plików) | animator |
| 2026-11-02 | M4 faza A: system v137 – Zaplecze: map-scrapyard-built, map-workshop-open (Backroom + README); reszta grafik Lady/Zaplecza/Kaplicy, kryształy, demon za Ladą (B) i 9-patche M4 (CSS makiet) skopiowane 1:1 z systemu (106 plików) | grafik |
| 2026-11-02 | M4: map/ (6), crystal/ (4), demon_counter/ (4) – v138 (31 plików) | animator |
| 2026-11-03 | M4 faza B: system v139 – Interfejs: KeyChoicePopup (preview + README); Ekrany: Lada, Zaplecze, Kaplica, Złomowisko w grze (sceny wg ScreenDemonCounter/ScreenBackroom/ScreenChapel v138); Theme M4 (9p ptag/offer/part_given/stamp/badge_run/select z CSS makiet, poprawka rozmiaru chip/crystal_tile/badge_run); manifest: aliasy id z danych M4 (27 plików) | grafik |
| 2026-11-03 | M5 faza A (v141): Maszyny – 9 Maszyn seria B (+_reduced, _outline); Drzewka – Stół kreślarski na kanon (ScreenSchematics), rysunki tuszem/sylwetki 12 Maszyn, węzły, pieczęcie, pergamin, karta oferty; Interfejs – ikony Serii/tierów, żetony Szału/Łaski; Zaplecze – 5 ikon pomieszczeń (Q-093) (151 plików) | grafik |
| 2026-11-03 | M5 v142: 9 Maszyn seria B (work/_reduced/idle_pulse, Słój backfire), schematics/ ink_blot + seal_stamp; sekcje 02-Pulapki-Seria-B-ruch(-2), wpis w 01-4-Ekrany-Schematy; pendulum usunięte (D83, Q-032) (75 plików) | animator |
| 2026-11-03 | M5 faza B: system v143 – Ekrany: ScreenSchematicOffer (oferta 1 z 3 + przycisk oferty), Ekrany · Schematy w grze (Stół, oferta – sceny), Lada: chip-slow-sand; manifest: chip_slow_sand; anim_probe (scena testowa Animatora) bez zmian w systemie (6 plików) | grafik |
| 2026-11-04 | Q-116: Ekrany – ScreenSchematics v145, tier I bez piasku (BUY · waluta / FREE) (0 plików) | grafik |
| 2026-11-04 | M6 faza A: HUD – SurvivorCard (karta Ocalonego, Próg, plakietki pomocnika; v146), Postacie – survivor-band.png; Ekrany · Chór i Alembik – akapit W grze (M6) (v147); pomocnicy HD, nisze bay-*, kotły alembic-* i 9p_survivor*/tag_grace = assety systemu (25 plików) | grafik |
| 2026-11-04 | M6: helper_executioner/confessor (idle, execute(+reduced), spare, walk), alembic work_anim/ready (+reduced), choir_sing; system v148 (28 plików) | animator |
| 2026-11-04 | Q-124: usunięte stare źródła executioner_hd/confessor_hd (zastąpione helper_*) (5 plików) | animator |
| 2026-11-04 | bez zmian w systemie: wpisy animacji M6 Animatora (helper_*, alembic_*, choir_sing – system v148); faza B Grafika M6 – sceny/skrypty UI na prawdziwym stanie, teksty wg systemu, bez nowych grafik (1 plików) | grafik |
| 2026-11-04 | M7 faza A: system v149–150 – Zaplecze: Trofea specjalne (Młot, Sakiewka, Talia, Różaniec) i Trofea _reduced; Postacie: rzadcy z poświatą ×2 (Q1), znaki zawodów Szczególnych; Zasoby: Naznaczony, Tłum, Sito; Ekrany: Hakownia w grze, demon w pomieszczeniach Zaplecza (Q-132 a), tekst Szczególnego w Chórze (Q-132 b), tooltip Zsypu; Interfejs: 9p trophy_card/sum_blood/bang; reszta grafik Hakowni i rzadkich 1:1 z systemu (72 plików) | grafik |
| 2026-11-04 | M7: victim_<5 Szczególnych>_glow, furnace burn/flare, trophy pop/pop_special, hooks sway ×8 (+4 _reduced), marked hourglass_badge, schematics parchment_burn; nowa sekcja 01-5-Ekrany-Zaplecze-Hakownia-ruch (v151) (57 plików) | animator |
| 2026-11-04 | M7 faza B: system v152 – Maszyny: bryły 2/4 Gniazd plinth_2/plinth_4 (placeholder, assety Machine/plinth/); Ekrany · Zaplecze: Hakownia w grze – karta od BURN (Q-137 a), +1 TROPHY obok Maszyny, spalenie z plakietką, dymek Próby −15, wybór Różańca, Stół płonie, strumień lat, ceny mocowań; manifest: plinth_2/4 (5 plików) | grafik |
| 2026-11-05 | M8 faza A: system v154 – Koperty i karty: atlasy Cards/hd 1:1 w grze (assets/sprites/cards, wycinki po id z region), żetony chip_* 16×16 (placeholdery), icon_seal_alarm, icon_hand, 9p_slot_dashed; README Cards/EffectChip/FateCard – stan w grze; Ekrany: ScreenEnvelopeOpen w grze (scena + FateCard/EnvelopeRow/HandSlot/HandWindow/HandButton/FinePrintButton/EnvelopesTab), holo rz. 7 shaderem (50 plików) | grafik |
| 2026-11-05 | Przegląd zmian autora: od v120 (pivot) brak zmian treści spoza agentów – wersje 123/130/134/140/144/153 to aktualizacje runtime typu przy odczycie; system v155 – Koperty i karty: HandSlot max 3 sloty (D18, README + podgląd 3 sloty), EffectChip ikona ×2 (gra: żetony w panelu ×2 jak makieta) (0 plików) | grafik |
| 2026-11-05 | M8: animacje card/ (reveal r1–r7, bad, r5_reduced, hesitate, flip, seal_break) – sekcje Koperty i karty · ruch 1–3; env/ i pętle ilustracji 1:1 z atlasów Cards/hd (78 plików) | animator |
| 2026-11-05 | M8 faza B: system v157 – Koperty i karty: 9 nowych żetonów kart (chip_stall, slow_machines, slow_chute, thin_loot, haste, hardened, usury, brittle, remembers); README Cards/EffectChip/FateCard/HandSlot/EnvelopeRow/FinePrintOffer – stan w grze (odsłonięcie z taśm, Ręka na dolnym pasku); MachineSprite STALLED/DOOMED, Damned SUMMONED; Ekrany: cellar.tscn (dymek demona +16 px); manifest: card_art_* missing ×26, aliasy kart i żetonów (20 plików) | grafik |
| 2026-11-05 | Koperty i karty: FateCard README – klauzula z liczbami, wiersz karty zastępczej w podpowiedzi (recenzja M8) (0 plików) | grafik |
| 2026-11-05 | Koperty i karty: HandSlot README – karta niegrywalna i powód odrzucenia (Q-163) (0 plików) | grafik |
| 2026-11-07 | M9 faza A: system v161 – nowa grupa Years (18 ikon Kajdan, oko Niepokoju 0–4, znak Kręgu, zrzuty M9), komponenty ShackleCard i YearsBar, widoki ScreenShackles / ScreenDemonScene / ScreenGameEnd, LastChanceButton ARMED, Meter years z progami; Cards: shackle-card-frame; Characters: demon zdenerwowany (+ portret); przegląd autora: od v157 brak zmian treści spoza agentów (lastChange 05.11 grafik) (61 plików) | grafik |
| 2026-11-07 | M9 Q-171: shackle_lock ×18, years tick/bloody_hour/sand_to_demon, unrest to_1–4, demon_counter talk/angry_talk, demon_avatar angry_talk; sekcja 01-91-Ekrany-Lata-i-Kajdany-ruch (v162) (61 plików) | animator |
| 2026-11-07 | M9 faza B: system v163 – Ekrany: ScreenShackles / ScreenDemonScene / ScreenGameEnd ze zrzutami z gry na prawdziwym stanie (Years/screens/m9b-* ×10); Interfejs: YearsBar (ruch, Pieczęć na kresce), ShackleCard (stopka pod kartą), LastChanceButton (stan z akcji), HourglassHud (prawy panel 372 px – kafel Dusz w 2 wierszach, right_panel.tscn); Lada: dział Lat (cena scab + ikona Lat); manifest bez zmian wyglądu (2 plików) | grafik |
| 2026-11-07 | M10: drzewko Maszyny – system v164: widok ScreenUpgradeTree (zrzuty z gry Machine/screens/m10-*), komponenty GearNode i NodeCard (Drzewka), rury z piaskiem (sand_flow), sekcja Ekrany · Perki w grze (W grze M10), Machine/upgrade_tree (21 ikon 16×16, 9 zębatek, 6 płytek, napęd); przycisk THE MACHINE w HUD, szanse w dymku Maszyny; przegląd autora: od v163 brak zmian treści spoza agentów (80 plików) | grafik |
| 2026-11-07 | M10 poprawki: system v165 – TOTALS z krótkimi nazwami (bez obcinania, EN/PL), rodzaj węzła pod nazwą w NodeCard, puls THE MACHINE do pierwszego otwarcia (FIRST_UPGRADE_TREE), przyjęte rozjazdy stylu; nowe zrzuty Machine/screens (1 plików) | grafik |
| 2026-11-07 | bez zmian w systemie: wpisy animacji Animatora w manifeście (taśmy zębatek M10, w toku – synchronizuje Animator) (1 plików) | grafik |
| 2026-11-07 | M10 Q-191: cog/ – gear_{normal,notable,keystone}_spin(+_rev), hub_spin, install_flash(+_notable,_keystone); sekcja 01-6-Ekrany-Perki-w-grze, część Ruch drzewka Maszyny (v166) (21 plików) | animator |
| 2026-11-07 | bez zmian w systemie: notatka icon_cog_tally (zapas, Q-197); karta węzła – drugi wiersz TOTAL z danych, ten sam wygląd (1 plików) | grafik |
| 2026-11-07 | Fundamenty: hd-body – cyfry Silkscreen (BTBodyDigits.ttf, pixelify.tres), opis hd-body w tokens.json (v167) (2 plików) | grafik |
| 2026-11-08 | M11: system v168–169 – Ekrany · Postacie i Wybór Paktu: akapity W grze (M11) ze zrzutami z gry (Characters/screens/m11-*); Characters: 8 ikon plusa/minusa (game/icon-boon/bane-*), 3 pieczęcie Paktu; README Characters/CharacterMod/UnlockGoal; szkice postaci i teł 1:1 z systemu (+_reduced, miniatury), Theme M11 (20 9-patchy z CSS makiet) (109 plików) | grafik |
| 2026-11-08 | M11: char_<id>_unlock_enter x5 (+3 _reduced), Animations/char_*/, sekcje Ekrany · Postacie · ruch (2), v170 (21 plików) | animator |
| 2026-11-08 | bez zmian w systemie: _reduced Skazańca/Rzeźnika bez kropek scab (Q-208; warianty _reduced nie są assetami systemu, opis w README Characters aktualny); wpisy animacji Animatora (unlock_enter) w manifeście (4 plików) | grafik |
| 2026-11-08 | M11 Q-210: _reduced condemned/butcher; pact_seal_<id>_stamp x3; v171 (11 plików) | animator |
| 2026-11-08 | bez zmian w systemie: pact_seal_<id>_reduced ×3 (scab bez blood) – realizacja opisu sekcji Wybór Paktu (krew ograniczona); warianty _reduced nie są assetami systemu (7 plików) | grafik |
| 2026-11-08 | M11: pact_seal_<id>_stamp_reduced x3; v172 (10 plików) | animator |
| 2026-11-08 | bez zmian w systemie: wpisy animacji Animatora w manifeście (M11 unlock_enter/_reduced – synchronizuje Animator w sekcji Postacie) (1 plików) | grafik |
| 2026-11-08 | M11 Q-212: icon_bane_clockmaker (kaptur Kata nad 3 kroplami) + _reduced (żetony); Characters + README CharacterMod; v173 (5 plików) | grafik |
| 2026-11-08 | M12: system v174 – sekcja Ekrany · Menu i samouczki w HD (ostrzeżenie, intro, menu główne + ABANDON, ustawienia z OptionButton/HSlider/CheckBox, pauza, podświetlenie samouczka; 14 zrzutów z gry EN/PL, krew pełna/ograniczona); nowa grupa Menu (logo robocze, tło menu, 6 plansz intro); Theme M12; literały .tscn usunięte bez zmiany wyglądu (45 plików) | grafik |
| 2026-11-08 | M12: menu/ (menu_bulb_flicker, menu_hourglass_idle) w Animations + część Ruch w Ekrany · Menu; grupa Sound (README z dzwiek.md, 24 próbki WebM); v175 (5 plików) | animator |
| 2026-11-08 | Fundamenty: font BT Silkscreen PL (Silkscreen + glify PL, Q-004) – tokens.json type (hd-label-pl, fonts/BTSilkscreenPL.ttf + OFL), silkscreen*.tres; manifest: wpisy menu_* (Animator) (v176) (7 plików) | grafik |
| 2026-11-08 | bez zmian w systemie: cień Label/LabelTimer i ramka PanelField ink→void (uwaga Recenzenta M12), różnica niewidoczna w artefakcie (1 plików) | grafik |
| 2026-11-09 | bez zmian w systemie: J4-P etap A – wycinki z grupy UI systemu (karty kategorii, nisza klepsydry) i sceny panelu J4 zgodne z ekranem Piwnica v3 J4 (2 plików) | grafik |
| 2026-11-09 | bez zmian w systemie: J4-P etap A – wycinki z grupy UI systemu (karty kategorii, nisza klepsydry) i sceny panelu J4 zgodne z ekranem Piwnica v3 J4 (17 plików) | grafik |
| 2026-11-09 | A5: przenikanie work/work_reduced 12 Maszyn (placeholder płynności, wariant B) – bez publikacji do systemu designu: system trzyma oryginalne klatki v3, przenikanie to pochodna w grze; docelowe klatki pośrednie zamawia grafik w systemie (613 plików) | animator |
| 2026-11-09 | bez zmian w systemie: 26 ilustracji Kart Losu E2b (+4 _reduced) pochodzą z systemu designu (grupa CardArt, paczka borrowed-time-v3-cards) (1 plików) | grafik |
| 2026-11-10 | bez zmian w systemie: sprzątanie po v3 – usunięte stary pixel art bez odwołań (332 PNG + atlas kart M8) i martwy stary HUD (8 scen); system trzyma wersje v3 (340 plików) | grafik |
| 2026-11-14 | bez zmian w systemie: Z01 kotwice Piwnicy (wygląd w 1920×1080 bez zmian) (1 plików) | grafik |
| 2026-11-14 | bez zmian w systemie: scena testowa Z01 (1 plików) | grafik |
| 2026-11-14 | Z15–Z17 (D211): komponent PlaqueButton (Fundamenty), sekcja Ekrany · Menu – ekran startowy, Ustawienia, napisy końcowe; system v197 (2 plików) | grafik |
| 2026-11-14 | Z05/Z06/Z10/Z14/Z22 Piwnica v4 w grze – system v198: Ekrany (01-1-Ekrany.md: część Piwnica v4 + 2 zrzuty, spis); grafiki v4 (tło/ściana/panel-ściana z Scenes/cellar2-j2-bg.webp, placeholdery: światło Zsypu, drzwi zamknięte, słup, łańcuch); Theme bez tagów grzechu (Q-271) (20 plików) | grafik |
| 2026-11-14 | Z08-UI/Z11-UI/Z12 Piwnica fala 3 – system v199: Ekrany (01-1: klik Maszyny → ofiara, panel szczegółów, pasek 6 px, wbicie pierścienia, dymek; 2 zrzuty), Lada (01-5: WYKUJ PIERŚCIEŃ, SITO, bez Daniny; zrzut); manifest: counter_crowd/sieve (placeholder), cellar_ring_forge_sparks (missing), bez counter_tribute (35 plików) | grafik |
| 2026-11-14 | Z19 + Z20: ScreenScarTree = gra (korytarze krwi, okrągłe ramki, ruchome tło, tabliczki); ikona Dusz – płomyk z rdzeniem grace (Resources soul.png, Sprites soul/soulNone); system v200 (2 plików) | grafik |
| 2026-11-14 | bez zmian w systemie (odłożone): Z21 nowy Kat – statyczny + ikona; grupa Cast po taśmach Animatora (2 plików) | grafik |
| 2026-11-14 | bez zmian w systemie (odłożone): Z21 Kat – zakrwawione ostrze + pary _reduced; grupa Cast po taśmach Animatora (4 plików) | grafik |
| 2026-11-14 | System v201/v203: cellar_ring_forge_sparks (Z08, Maszyny · Posadzka w ruchu), nowy Kat Z21 helper_executioner idle/walk/execute + _reduced (Pomocnicy, Animations, Cast); Sound 24 WebM po Z18. Starsze zmiany anim (demon v7, card_fate src) już w systemie z 10.11 – grafik (112 plików) | animator |
| 2026-11-14 | Runda 2 po recenzji 13.11 – system v204 (demon w ramie pomieszczeń v4, panel Maszyny na środku); zweryfikowane publikacje v197–v203 (Piwnica v4, fala 3, Danina, Lada Z08; animacje i menu innych agentów) – punkt odniesienia obejmuje cały wygląd v3 w repo (581 plików) | grafik |
| 2026-11-14 | Runda 2: PlaqueButton – napis wyśrodkowany w całej tabliczce; Menu – SCAR TREE wraca (5 tabliczek); system v205 (1 plików) | grafik |
| 2026-11-14 | 14.11 – postacie v4d, ekran wyboru v6 (bez publikacji – pauza D235; char_* podmienione, head_char_* nowe, spec docs/grafika/ekrany/character_select.md) | grafik |
