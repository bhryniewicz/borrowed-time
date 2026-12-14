# Rejestr celów samouczka (`hint_target`)

Cel = węzeł UI zapisany `TutorialHint.tag(node, "<id>")` (grupa `hint_<id>`). Z tego rejestru – i tylko z niego – `data/tutorial.json` bierze `hint_target` kroków. Ten sam mechanizm obsługuje samouczek modalny (`TutorialModal`, D250: przyciemnienie + ramka `blood` + okno demona z DALEJ, spec `ekrany/tutorial_modal.md`) i niemodalną ramkę `TutorialHint`.

Zasady:
- Ten sam id może mieć kilka węzłów (np. `blood` w Piwnicy i w ramie pomieszczenia). Wygrywa **pierwszy widoczny i nieprzykryty** – cel w Piwnicy przy otwartym pomieszczeniu jest przykryty, więc obowiązuje węzeł z ekranu na wierzchu.
- Kontener bez własnego rozmiaru – ramka obejmuje jego widoczne dzieci.
- Cel niewidoczny / nieistniejący na bieżącym ekranie → krok bez ramki (okno na środku). Krok z `screen: any` warto więc celować w element, który jest na ekranie, na którym wyzwalacz zwykle zachodzi.
- „Pierwszy” w opisie = pierwszy w kolejności drzewa (zwykle lewy/górny).
- Kolumna ✓ – prostokąt sprawdzony zrzutem/odczytem `--dump-hints` (14.11.2026, 1920×1080); bez ✓ – tag jest, element pojawia się tylko w rzadkim stanie.
- Dodanie celu: `TutorialHint.tag(...)` w skrypcie UI (Grafik) + wiersz tutaj.

## Piwnica – pole gry (`scenes/cellar/cellar.tscn`)

| id | Element | Plik | ✓ |
| --- | --- | --- | --- |
| `play_field` | całe pole gry (x 0…1532) | `scripts/ui/cellar.gd` | ✓ |
| `chute` | Zsyp (łuk z kratą) | `scripts/ui/wall_view.gd` | ✓ |
| `wave_timer` | czas do następnej fali nad Zsypem | `scripts/ui/j4f/wave_badge_j4.gd` | ✓ |
| `rings` | czynne pierścienie z miejscem na ofiary (strefa) | `scripts/ui/wall_view.gd` | ✓ |
| `chute_mounts` | puste mocowania pierścieni (strefa; brak przy 8 pierścieniach) | `scripts/ui/wall_view.gd` | ✓ |
| `victim` | ofiara przy pierścieniu (pierwsza) | `scripts/ui/damned.gd` | ✓ |
| `machine` | Maszyna na posadzce (pierwsza) | `scripts/ui/machine_view.gd` | ✓ |
| `machine_start` | to samo co `machine` (seria / start Maszyny) | `scripts/ui/machine_view.gd` | ✓ |
| `helper_card` | pomocnik przy Maszynie | `scripts/ui/helper_view.gd` | ✓ |
| `survivor_card` | karta Ocalonego (SURVIVOR) | `scripts/ui/survivor_card.gd` | ✓ |
| `backroom_button` | przycisk BACKROOM w prawym panelu (19.11 – zamiast drzwi na polu) | `scripts/ui/j4/side_panel_j4.gd` | ✓ |
| `tab_rooms` | to samo co `backroom_button` | `scripts/ui/j4/side_panel_j4.gd` | ✓ |
| `keys` | przycisk BACKROOM w panelu Piwnicy; na mapie Zaplecza – żeton `KEYS n` | `side_panel_j4.gd`, `backroom_screen.gd` | ✓ |
| `last_chance_button` | `LAST CHANCE` (przy alarmie) | `scripts/ui/last_chance_button.gd` | |
| `effect_chips` | rząd efektów (gdy są aktywne) | `scripts/ui/effect_chips.gd` | |
| `machine_detail` | panel szczegółów Maszyny (klik w Maszynę) | `scripts/ui/machine_popup.gd` | |
| `crystal_sockets` | gniazda kryształu w panelu szczegółów | `scripts/ui/machine_popup.gd` | |
| `helper_detail` | okno pomocnika | `scripts/ui/helper_popup.gd` | |

## Piwnica – dolny pas

| id | Element | Plik | ✓ |
| --- | --- | --- | --- |
| `hand_button` | wachlarz Ręki `HAND n` (lewy dół) | `scripts/ui/j4f/hand_fan_j4.gd` | ✓ |
| `hand_card` | karta w otwartej Ręce (pierwsza) | `scripts/ui/j4f/hand_overlay_j4.gd` | |
| `demon_bar` | ikona demona na dolnym pasku (tylko gdy mówi) | `scripts/ui/j4f/demon_bar_j4.gd` | |
| `demon_speech` | dymek demona (tylko gdy mówi) | `scripts/ui/j4f/demon_bar_j4.gd` | |
| `tribute` | Danina w dymku: `PAY · N` ×2 + pasek (tylko `demanded`) | `scripts/ui/j4f/demon_bar_j4.gd` | |
| `offer_button` | przycisk oferty schematu | `scripts/ui/offer_button.gd` | |
| `fine_print_button` | `FINE PRINT` (oferta Drobnego Druku; też na ekranie Koperty) | `scripts/ui/fine_print_button.gd` | |

## Piwnica – prawy panel

| id | Element | Plik | ✓ |
| --- | --- | --- | --- |
| `side_panel` | cały prawy panel | `scripts/ui/j4/side_panel_j4.gd` | ✓ |
| `hourglass` | nisza z klepsydrą i tabliczką czasu | `scripts/ui/j4/hourglass_niche.gd` | ✓ |
| `currency` | wiersz walut (Krew, Dusze + małe waluty) | `scripts/ui/j4/resource_row.gd` | ✓ |
| `blood` | Krew (ikona + liczba) | `scripts/ui/j4/resource_row.gd` | ✓ |
| `streak` | to samo co `blood` (Passa jest w podpowiedzi Krwi) | `scripts/ui/j4/resource_row.gd` | ✓ |
| `souls` | Dusze (ikona + liczba) | `scripts/ui/j4/resource_row.gd` | ✓ |
| `years` | plakietka Lat `n/Próg` | `scripts/ui/j4/resource_row.gd` | ✓ |
| `shackles` | plakietka Lat (Piwnica v4 nie ma rzędu Kajdan w HUD; `ShackleIcon` w `YearsBar` poza v4) | `resource_row.gd`, `shackle_icon.gd` | ✓ |
| `scars` | plakietka Blizn (Piwnica); na Drzewie Blizn – licznik `SCARS`; w Podsumowaniu – `TOTAL +n` | `resource_row.gd`, `scar_tree_screen.gd`, `life_summary_screen.gd` | ✓ |
| `slots` | plakietka Gniazd `used/total` | `scripts/ui/j4/resource_row.gd` | ✓ |
| `scrap` | plakietka Złomu | `scripts/ui/j4/resource_row.gd` | ✓ |
| `cat_build`, `build_button`, `tab_build`, `tab_crystals` | karta BUILD | `scripts/ui/j4/side_panel_j4.gd` | ✓ |
| `cat_schematics`, `drafting_button`, `schematics_button` | karta SCHEMATICS (Stół kreślarski) | `scripts/ui/j4/side_panel_j4.gd` | ✓ |
| `cat_helpers`, `tab_helpers`, `helpers_button` | karta HELPERS | `scripts/ui/j4/side_panel_j4.gd` | ✓ |
| `cat_demon`, `counter_button`, `tab_demon` | karta DEMON (Lada) | `scripts/ui/j4/side_panel_j4.gd` | ✓ |
| `cat_envelopes`, `envelopes_button`, `tab_envelopes` | karta ENVELOPES | `scripts/ui/j4/side_panel_j4.gd` | ✓ |
| `cat_perk_tree`, `upgrade_button`, `tab_perk_tree` | karta THE MACHINE (drzewko Maszyny); `upgrade_button` też przycisk drzewka na liście BUILD | `scripts/ui/j4/side_panel_j4.gd` | ✓ |
| `category_list` | otwarta lista kategorii (zamiast siatki kart) | `scripts/ui/j4/side_panel_j4.gd` | ✓ |
| `build_family`, `build_family_verdict` / `_trial` / `_penance` | wiersz rodziny Maszyn na liście BUILD | `scripts/ui/j4/side_panel_j4.gd` | |
| `tab_crystals` (lista) | kryształy na liście BUILD (gdy lista otwarta – zamiast karty) | `scripts/ui/crystals_tab.gd` | |
| `helpers_list` / `demon_list` / `envelopes_list` | zawartość list HELPERS / DEMON / ENVELOPES | `helpers_tab.gd`, `demon_tab.gd`, `envelopes_tab.gd` | ✓ (demon) |
| `envelope_row` | wiersz Koperty na liście ENVELOPES (cena) | `scripts/ui/envelope_row.gd` | ✓ |

## Lada Demona (`scenes/screens/counter/`)

| id | Element | Plik | ✓ |
| --- | --- | --- | --- |
| `counter_item` | towar na półce (pierwszy – Rabat) | `scripts/ui/counter_screen.gd` | ✓ |
| `counter_item_<id>` | konkretny towar: `discount`, `crowd`, `hire_executioner`, `frenzy`, `quartz`, `ransom`, `grace`, `hire_confessor`, `garnet`, `sieve`, `seal`, `break_shackle`, `last_chance` | `scripts/ui/counter_screen.gd` | ✓ |
| `seal_icon` | Pieczęć na ladzie Lat (= `counter_item_seal`) | `scripts/ui/counter_screen.gd` | ✓ |
| `counter_price` | cena pod towarem (pierwsza) | `scripts/ui/counter_screen.gd` | ✓ |
| `counter_offer` | karta wybranego towaru (opis, stan, odnowienie `RESTOCK m:ss`, cena) | `scripts/ui/counter_screen.gd` | ✓ |
| `counter_buy` | przycisk `BUY` w karcie | `scripts/ui/counter_screen.gd` | ✓ |
| `counter_demon` | demon za ladą | `scripts/ui/counter_screen.gd` | ✓ |
| `counter_back` | `BACK TO THE CELLAR` | `scripts/ui/counter_screen.gd` | ✓ |

## Zaplecze – mapa (`scenes/screens/backroom/`) i rama pomieszczeń

| id | Element | Plik | ✓ |
| --- | --- | --- | --- |
| `room_map` | pole mapy Zaplecza (panorama, bez ramy) | `scripts/ui/backroom_screen.gd` | ✓ |
| `room_choir`, `room_alembic`, `room_tray`, `room_chapel`, `room_threshold`, `room_hooks`, `room_furnace`, `room_scrapyard`, `room_workshop` | pole pomieszczenia na mapie | `scripts/ui/backroom_screen.gd` | ✓ |
| `choir`, `alembic`, `hooks`, `chapel`, `furnace` | na mapie – pole pomieszczenia; w otwartym pomieszczeniu – jego główny element (niżej) | `backroom_screen.gd` + ekrany | ✓ |
| `trophy_tray` | na mapie – Taca; w Hakowni – taca Trofeów | `backroom_screen.gd`, `hooks_screen.gd` | ✓ |
| `threshold_room` | pole Progu na mapie | `scripts/ui/backroom_screen.gd` | ✓ |
| `threshold` | okno Progu (`ThresholdPanel`) | `scripts/ui/threshold_panel.gd` | |
| `backroom_helpers` | żeton pomocników na dole mapy | `scripts/ui/backroom_screen.gd` | ✓ |
| `key_choice` | popup Klucza (wybór: pomieszczenie / SLOT / rok) | `scripts/ui/key_choice_popup.gd` | ✓ |
| `room_back` | `‹ BACK TO THE CELLAR` w ramie pomieszczeń | `scripts/ui/room_frame_v3.gd` | ✓ |
| `blood`, `souls`, `scrap`, `slots`, `hourglass`, `currency` | żetony walut i czasu w górnym pasku ramy (przykrywają cele Piwnicy) | `scripts/ui/room_frame_v3.gd` | ✓ |

## Pomieszczenia

| id | Element | Ekran | Plik | ✓ |
| --- | --- | --- | --- | --- |
| `choir`, `choir_singers` | chór (miejsca śpiewaków) | Chór | `scripts/ui/choir_screen.gd` | ✓ |
| `choir_tiles` | kafle stanu Chóru | Chór | `scripts/ui/choir_screen.gd` | ✓ |
| `choir_threshold` | goście Progu do Chóru | Chór | `scripts/ui/choir_screen.gd` | ✓ |
| `choir_souls` | panel Dusz / śpiewania | Chór | `scripts/ui/choir_screen.gd` | ✓ |
| `alembic`, `alembic_kettle` | kotły Alembiku | Alembik | `scripts/ui/alembic_screen.gd` | ✓ |
| `alembic_threshold` | goście Progu do Alembiku | Alembik | `scripts/ui/alembic_screen.gd` | ✓ |
| `alembic_table` | stół (przepis / wynik) | Alembik | `scripts/ui/alembic_screen.gd` | ✓ |
| `alembic_stock` | zapas kryształów | Alembik | `scripts/ui/alembic_screen.gd` | ✓ |
| `hooks`, `hooks_rack` | haki z Trofeami | Hakownia | `scripts/ui/hooks_screen.gd` | ✓ |
| `furnace` | Piec | Hakownia | `scripts/ui/hooks_screen.gd` | ✓ |
| `trophy_tray` | taca Trofeów | Hakownia | `scripts/ui/hooks_screen.gd` | ✓ |
| `hooks_summary` | pasek sumy premii | Hakownia | `scripts/ui/hooks_screen.gd` | ✓ |
| `trophy_detail` | karta wybranego Trofeum | Hakownia | `scripts/ui/hooks_screen.gd` | ✓ |
| `chapel_altar`, `chapel_parts` | ołtarz z częściami (karty) | Kaplica | `scripts/ui/chapel_screen.gd` | ✓ |
| `chapel_note` | notka pod ołtarzem | Kaplica | `scripts/ui/chapel_screen.gd` | ✓ |

## Stół kreślarski, Budowa, oferta schematu

| id | Element | Ekran | Plik | ✓ |
| --- | --- | --- | --- | --- |
| `schematic_row` | pierwszy schemat do kupienia albo z celem (`available` / `goal`) | Stół kreślarski | `scripts/ui/drafting_screen.gd` | ✓ |
| `schem_<id>` | konkretny schemat (np. `schem_iron_maiden`, `schem_blood_jar`, `schem_legendary_verdict`) | Stół kreślarski | `scripts/ui/drafting_screen.gd` | ✓ |
| `schematic_cost` | `SCHEMATIC COST` z wyborem kryształu | Stół kreślarski | `scripts/ui/drafting_screen.gd` | ✓ |
| `schematic_goal` | `GOAL` (cel schematu, gdy jest) | Stół kreślarski | `scripts/ui/drafting_screen.gd` | |
| `schematic_buy` | `BUY` | Stół kreślarski | `scripts/ui/drafting_screen.gd` | ✓ |
| `build_list` | lista Maszyn rodziny | Budowa | `scripts/ui/build_screen.gd` | |
| `build_machine_card` | karta Maszyny na liście (pierwsza) | Budowa | `scripts/ui/build_screen.gd` | |
| `build_detail` | szczegóły wybranej Maszyny | Budowa | `scripts/ui/build_screen.gd` | |
| `build_cost` | koszt + `SLOTS used/total` | Budowa | `scripts/ui/build_screen.gd` | |
| `build_confirm` | przycisk `BUILD` | Budowa | `scripts/ui/build_screen.gd` | |
| `build_slots` | tabliczka Gniazd w nagłówku | Budowa | `scripts/ui/build_screen.gd` | |
| `offer_cards` | karta oferty schematu (pierwsza) | Oferta schematu | `scripts/ui/offer_screen.gd` | ✓ |
| `offer_buttons` | przyciski pod kartami | Oferta schematu | `scripts/ui/offer_screen.gd` | ✓ |

## Koperty

| id | Element | Plik | ✓ |
| --- | --- | --- | --- |
| `envelope_table` | stół z Kopertą / kartami | `scripts/ui/envelope_open_screen.gd` | ✓ |
| `envelope_closed` | zamknięta Koperta | `scripts/ui/envelope_open_screen.gd` | ✓ |
| `envelope_buttons` | przyciski pod stołem | `scripts/ui/envelope_open_screen.gd` | ✓ |
| `envelope_hand` | Ręka w prawym panelu | `scripts/ui/envelope_open_screen.gd` | ✓ |
| `envelope_row` | wiersz Koperty z ceną (prawy panel) | `scripts/ui/envelope_row.gd` | ✓ |

## Drzewko Maszyny (`scenes/screens/upgrade_tree/`)

| id | Element | Plik | ✓ |
| --- | --- | --- | --- |
| `upgrade_hub` | napęd na dole pola (środek, pod torem środkowym) | `scripts/ui/upgrade_tree_screen.gd` | ✓ |
| `cog_open` | pierwsza zębatka do kupienia (`available`) w bieżącej zakładce gałęzi | `scripts/ui/upgrade_tree_screen.gd` | ✓ |
| `cog_<id>` | konkretna zębatka (np. `cog_drive_hp_0`, `cog_drive_keystone`) – tylko w otwartej zakładce | `scripts/ui/upgrade_tree_screen.gd` | ✓ |
| `upgrade_card` | `NodeCard` w prawym panelu: koszt w Krwi / Duszach (+ dopłata piasku), INSTALL | `scripts/ui/upgrade_tree_screen.gd` | ✓ |
| `upgrade_sand` | ramka `SAND LEFT` + timer nad kartą | `scripts/ui/upgrade_tree_screen.gd` | ✓ |

Uwaga (D269 v2): pole pokazuje jedną gałąź bez przewijania – zębatka z innej gałęzi nie ma węzła na ekranie, dopóki gracz nie przełączy zakładki (`TAB` / `1–4`); krok najlepiej celować w `upgrade_hub` / `cog_open`.

## Między życiami

| id | Element | Ekran | Plik | ✓ |
| --- | --- | --- | --- | --- |
| `summary_scars` | `TOTAL +n` Blizn | Podsumowanie | `scripts/ui/life_summary_screen.gd` | ✓ |
| `summary_score` | wynik życia (`THIS LIFE`) | Podsumowanie | `scripts/ui/life_summary_screen.gd` | ✓ |
| `scar_tree_button` | przycisk Drzewa Blizn | Podsumowanie | `scripts/ui/life_summary_screen.gd` | ✓ |
| `perk_root` | korzeń Drzewa Blizn | Drzewo Blizn | `scripts/ui/scar_tree_screen.gd` | ✓ |
| `perk_<id>` | konkretny perk (np. `perk_slow_grains`, `perk_pact_of_flesh`) | Drzewo Blizn | `scripts/ui/scar_tree_screen.gd` | ✓ |
| `scar_perk_open` | pierwszy perk do wyrycia (`open` / `poor`) | Drzewo Blizn | `scripts/ui/scar_tree_screen.gd` | ✓ |
| `scar_tree_scars`, `scars` | licznik `SCARS` | Drzewo Blizn | `scripts/ui/scar_tree_screen.gd` | ✓ |
| `scar_tree_reset` | `RESET TREE` | Drzewo Blizn | `scripts/ui/scar_tree_screen.gd` | ✓ |
| `character_arrows`, `character_arrow_left` / `_right` | strzałki wyboru (lewa = `character_arrows`) | Wybór postaci | `scripts/ui/character_select_screen.gd` | ✓ |
| `character_portrait` | portret postaci | Wybór postaci | `scripts/ui/character_select_screen.gd` | ✓ |
| `character_info` | panel opisu (boon/bane) | Wybór postaci | `scripts/ui/character_select_screen.gd` | ✓ |
| `character_begin` | `BEGIN` | Wybór postaci | `scripts/ui/character_select_screen.gd` | ✓ |
| `character_thumbs` | miniatury postaci | Wybór postaci | `scripts/ui/character_select_screen.gd` | |
| `pact_cards` | karta Paktu (pierwsza) | Wybór Paktu | `scripts/ui/pact_choice_screen.gd` | ✓ |
| `pact_seal` | przycisk przypieczętowania | Wybór Paktu | `scripts/ui/pact_choice_screen.gd` | ✓ |
| `pact_none` | „bez Paktu” | Wybór Paktu | `scripts/ui/pact_choice_screen.gd` | ✓ |
| `shackle_cards` | karty Kajdan do wyboru | Wybór Kajdan | `scripts/ui/shackle_pick_screen.gd` | |

## Id z `data/tutorial.json` bez osobnego elementu

- `character_select`, `life_summary`, `pact_choice`, `scar_tree` – to wartości pola `target` (ekran), nie `hint_target`.
- Wszystkie `hint_target` z `data/tutorial.json` (stan 14.11) mają tag – zob. tabele wyżej.
