# SŁOWNIK – nazwy w grze ↔ identyfikatory w kodzie, klasy, sygnały, schematy danych

> Stan na 29.10.2026 (druga runda decyzji D1, D5b, D13b, D14b/c, D17b, D22b). Właściciel: kustosz. Zasada: **polska nazwa w grze, angielski identyfikator w kodzie, angielski tekst na ekranie** (PL przez `tr()`/`locale/strings.csv`). Każdy nowy byt w grze dostaje tu wiersz, zanim trafi do kodu. Nazwy przestarzałe są w sekcji 11 – **nie używać**.

Konwencje kodu: pliki i funkcje `snake_case`, klasy i węzły `PascalCase`, identyfikatory danych `snake_case` z kropką jako separatorem przestrzeni (`machine.sand_cage`, `perk.sand_reserve`, `card.borrowed_hour`), sygnały EventBus `snake_case` w czasie przeszłym (`victim_died`), akcje GameAPI czasownik + rzeczownik (`place_victim`, `buy_machine`).

---

## 1. Pojęcia główne

| PL (w grze) | EN (na ekranie) | W kodzie | Definicja |
| --- | --- | --- | --- |
| Życie | life | `life`, `Run` (stan bieżącego życia) | Od startu do 0 piasku. Numer `life_index`. |
| Gra / kampania | game | `Meta` (stan trwały) | Wszystkie życia do końca gry na danym Kręgu. |
| Klepsydra | hourglass | `Hourglass` (autoload), `sand` | Czas i waluta w jednym. |
| Piasek | sand | `sand` (float, sekundy) | Jednostka czasu i waluty. `sand_rate` = tempo (s/s). |
| Pauza decyzyjna | TIME PAUSED | `Hourglass.push_pause(reason)` / `pop_pause(reason)` | Stos powodów; piasek stoi, gdy stos niepusty. |
| Alarm | LAST GRAINS | `alarm_started`, `alarm_threshold` | < 30 s. |
| Zatrzymana Klepsydra | (żeton `STOPPED`) | `Hourglass.stop_for_ticks(n)`, `is_stopped()` | Piasek i Lata stoją, Maszyny/fale płyną; ≠ pauza (D54). |
| Tempo | `1.0 S/S` | `Hourglass.rate()`, stat `sand_rate_mult` | Mnożnik s/s; zdarzenie `sand_rate_changed`. |
| Premia za zabójstwo | `+1` | `Hourglass.kill_bonus()`, `kill_bonus_s`, `kill_bonus_cap_s_per_min` | +1 s, limit 15 s / 60 s (`kill_bonus_capped`). |
| Dymek (demona) | speech | `Run.demon.say()`, `demon_speech`, `demon_speech_ended`, akcja `dismiss_speech` | Kolejka dymków; klik zamyka. |
| Powód pauzy | pause reason | `Hourglass.PAUSE_REASONS` (`mechaniki/01` §2.2 + `debug`) | Licznik per powód; `pause_changed`. |
| Czas życia | – | `Run.life_time_ticks` | Bez pauz; zegar efektów na czas. |
| Krew | Blood | `blood` (int) | Waluta „teraz”. |
| Dusze | Souls | `souls` (int) | Waluta „później”. |
| Passa | STREAK | `streak` (int 0–20), `streak_window_s` | +5% Krwi za stopień. |
| Waga | THE SCALES | `scales_profile` (`bloody` / `even` / `soulful`) | Widok profilu runu. |
| Profil runu | – | `run_profile {kill, spare, gamble, automation}` (udziały 0–1) | Liczony z całego życia. |
| Blizny | Scars | `scars` (Meta) | Waluta meta. |
| Lata | Years | `years`, `years_peak`, `years_threshold` | Waluta/licznik końca gry. |
| Próg | Threshold | `years_threshold` | 100 na Kręgu I. |
| Krąg | Circle | `circle` (1–7) | Poziom trudności. |
| Demon | THE DEMON (wygląd v7: „Zawoalowany”, The Veiled One, D202) | `DemonSystem`, `demon_mood`; grafiki `demon_veiled_*` | Gospodarz; fazy 1–3 = `demon_phase`. |
| Nastrój demona | HUNGRY / INTRIGUED | `demon_mood` (float −1…1) | Z profilu runu; tylko napis i komentarz. |
| Piwnica | Cellar | `ScreenCellar`, `scenes/main/cellar.tscn` | Ekran główny. |
| Zaplecze | ROOMS | `ScreenBackroom` | Mapa pomieszczeń. |
| Lada Demona | DEMON (counter) | `ScreenDemonCounter` | Sklep demona, bez pauzy (D237). |

## 2. Maszyny, części, kryształy

| PL | EN | W kodzie | Uwagi |
| --- | --- | --- | --- |
| Maszyna | Machine | `machine`, `MachineDef`, `MachineSystem` | dawniej pułapka |
| Rodzina | family | `machine_family` ∈ {`verdict`, `penance`, `trial`} | Wyrok / Pokuta / Próba |
| Wyrok | Verdict | `verdict` | zawsze śmierć → Krew |
| Pokuta | Penance | `penance` | żywa → Dusze |
| Próba | Trial | `trial` | los |
| Tier | tier | `tier` (1–3) | |
| Gniazdo | Slot | `slot`, `slots_used`, `slots_total` | liczba w HUD; start 4; +1 za Klucz użyty jako `slot` (D1) – ponad limit perków, nie ponad 15 miejsc |
| Rozmiar | size | `slot_size` ∈ {1, 2, 4} | |
| Miejsce na posadzce | – | `floor_spot` (0–14) | siatka 5×3, niewidoczna |
| Czas pracy | cycle | `cycle_time_s` | |
| Stany | – | `MachineState` ∈ {`idle`, `occupied`, `active`, `cooldown`} | |
| Tag Seria | SERIES n | `tag.series`, `series_size` (2–3) | |
| ~~Tag Grzech~~ | ~~SIN MATCH~~ | ~~`tag.sin`, `sin`~~ | **USUNIĘTE z gry (D206, 13.11.2026)** – nazwa w §11; kod i dane do usunięcia w Z09 |
| Rozbiórka | TEAR DOWN | `dismantle_machine` | 50% części, kryształ zniszczony |
| Złom | Scrap | `part.scrap` | jedyna część (D14, D14c – kryształy osobno); tier I bez części; liczby Złomu w kosztach ROBOCZE |
| Kryształ | Crystal | `crystal`, `CrystalDef` | 4 rodzaje |
| Kwarc / Granat / Onyks / Opal | Quartz / Garnet / Onyx / Opal | `crystal.quartz`, `.garnet`, `.onyx`, `.opal` | rzadkość: uncommon / rare / epic / legendary |
| Slot kryształu | crystal slot | `crystal_slots` (0 / 1), `crystal_installed` | |
| Serce Demona | Demon's Heart | `demon_heart` | poza MVP |
| Legendarna | Legendary | `tier = 4` / `legendary` | poza MVP |

### 2.1 Katalog 12 Maszyn (seria B) – id w kodzie

| Rodzina | Tier | PL | EN (na ekranie) | `id` |
| --- | --- | --- | --- | --- |
| Wyrok | I | Klatka z Piaskiem | SAND CAGE | `machine.sand_cage` |
| Wyrok | II | Żelazna Panna | IRON MAIDEN | `machine.iron_maiden` |
| Wyrok | II (S2) | Kwasowa Kadź | ACID VAT | `machine.acid_vat` |
| Wyrok | III (S3) | Wielki Kołowrót | GREAT WHEEL | `machine.great_wheel` |
| Pokuta | I | Szklana Ścieżka | GLASS PATH | `machine.glass_walk` |
| Pokuta | II | Krzesło Igieł | NEEDLE CHAIR | `machine.needle_chair` |
| Pokuta | II (S2) | Klatka Wstydu | CAGE OF SHAME | `machine.cage_of_shame` |
| Pokuta | III (S3) | Komora Oddechu | BREATH CHAMBER | `machine.breath_chamber` |
| Próba | I | Skrzynia Kluczy (startowa) | KEY CHEST | `machine.key_chest` |
| Próba | II | Obroża z Zegarem | CLOCK COLLAR | `machine.clock_collar` |
| Próba | II (S2) | Słój Krwi | BLOOD JAR | `machine.blood_jar` |
| Próba | III (S3) | Cewka Losu | COIL OF FATE | `machine.coil_of_fate` |

Angielskie nazwy na ekranie – **propozycja** do potwierdzenia z systemem designu (`02-Pulapki.md (sekcja „Pułapki” = Maszyny w systemie designu)` używa nazw PL; grafik ustala EN).

## 3. Ofiary, Zsyp

| PL | EN | W kodzie | Uwagi |
| --- | --- | --- | --- |
| Potępiony / ofiara | the Damned / victim | `victim`, `VictimDef`, `VictimSystem` | |
| Zsyp | THE CHUTE | `chute`, `ChuteSystem` | rynna w ścianie |
| Fala | WAVE | `wave`, `wave_size`, `wave_interval_s` | |
| Pierścień | RING | `ring`, `rings_max` | miejsce przy ścianie |
| Tłum (ścieżka Krwi) | CROWD | `chute.crowd_level` (0–4) | |
| Sito (ścieżka Dusz) | SIEVE | `chute.sieve_level` (0–4) | |
| Wycena | – | `valuation {blood, souls}` | nad głową |
| Ciężar grzechu | weight | `weight` ∈ {`contrite`, `light`, `medium`, `heavy`, `hardened`, `innocent`} | Skruszony / Lekki / Średni / Ciężki / Zatwardziały / Niewinny |
| Grzech | sin | `sin` ∈ {`greed`, `wrath`, `sloth`, `pride`, `envy`, `gluttony`, `lust`} | Chciwość, Gniew, Lenistwo, Pycha, Zazdrość, Obżarstwo, Rozpusta. **D218 (Q39, 14.11): grzechy usuwane całkowicie (dane, `SIN MATCH`); Ciężar zostaje wewnętrznie, bez nazwy na ekranie** |
| Wygląd | – | `look` ∈ {`plain`, `mask`, `sack`} | twarz / maska / worek |
| Rzadki | rare | `rare: bool` | poświata, automat nie bierze |
| Niewinny | Innocent | `weight.innocent` / `special.innocent` | |
| Szczególny Potępiony | Special | `special` ∈ {`clockmaker`, `smith`, `usurer`, `gambler`, `priest`} | Zegarmistrz, Kowal, Lichwiarz, Hazardzista, Kapłan |
| Naznaczony | Marked | `marked: bool` | niesie lata |
| Przyzwanie | CALL THE … | `summon` (karta) | na Zsyp |
| Straceni (licznik `−N`) | LOST `−N` | ROBOCZE: `chute.lost` (licznik fali), zdarzenie `wave_lost` | D204: ofiary bez wolnego pierścienia przepadają od razu; szary licznik nad Zsypem; nazwy potwierdza Mechanik w `API.md` |

## 4. Ocaleni, pomocnicy, Zaplecze

| PL | EN | W kodzie | Uwagi |
| --- | --- | --- | --- |
| Ocalony | Survivor | `survivor`, `SurvivorSystem` | z Próby/Pokuty/Opalu |
| Karta przy Maszynie | – | `survivor_card`, `survivor_decision_timeout_s` (15 / 30 rzadki) | CHOIR / ALEMBIC / RECRUIT |
| Chór | CHOIR | `choir`, `choir_slots`, `choir_income` | zastępuje Celę |
| Alembik | ALEMBIC | `alembic`, `run.alembic.cauldrons` (1–3), `survivors.alembic_time_s` (180) | M6; `alembic_vats` nieużywane |
| Kocioł | cauldron (EN w UI: KETTLE) | `cauldron` (`empty`/`working`/`ready`) | M6; `vat` nieużywane |
| Próg (Zaplecza) | THE THRESHOLD | `survivors.threshold` (`threshold_count`, `threshold_rare`), `survivor_to_threshold` | czekający Ocaleni; `!n` na ROOMS |
| Rekrutacja | RECRUIT | akcje `survivor_recruit {survivor, class}`, `choir_recruit {member, class}` | 0:15 piasku (`helpers.recruit_cost_s`); `recruit_survivor` nieużywane |
| Najem | HIRE | `buy_counter {item: hire_executioner / hire_confessor}`, zdarzenie `helper_hired` | Lada; licznik wspólny (D98); `hire_helper` nieużywane |
| Pomocnik | Helper | `helper`, `HelperDef`, `HelperSystem`, stat `helper_slots_start` | w kodzie `helper_slots_start` (nie `helper_slots`) |
| Kat | Executioner | `helper.executioner` | Wyrok/Próba, Ciężcy+Średni |
| Spowiednik | Confessor | `helper.confessor` | Pokuta/Próba, Lekcy+Średni |
| Czeka | WAITING | `HelperState.waiting` | brak pasującej |
| Nie płaci / UNPAID (M6) | UNPAID | `HelperState.waiting` + `reason: unpaid` | Kat bez Krwi na utrzymanie; ROBOCZE |
| Przyprowadza (M6) | fetching | `HelperState.fetching`, `fetch_time_s` (2) | pomocnik idzie po ofiarę; gracz ma pierwszeństwo |
| Stany Ocalonego (M6) | – | `SurvivorInst.state`: `card` / `threshold` / `choir` / `alembic` / `recruited` / `gone`; `kind`: `common` / `innocent` / `special` | |
| Kocioł (stan) | – | `cauldron {survivor, left_ticks, result}`, `ready` | wynik czeka na `alembic_collect` |
| Utrzymanie | upkeep | `upkeep {blood_per_30s}` / `{sand_per_10s}` | |
| Trofeum | TROPHY | `trophy`, `TrophyDef`, `TrophySystem` | |
| Specjalne Trofeum | – | `trophy.special.<special>` (`clock`, `hammer`, `purse`, `deck`, `rosary`), `trophy.marked_hourglass` | EN/PL nazwy – §18 |
| Klepsydra Naznaczonego (Trofeum) | MARKED GLASS | `marked_hourglass` (kod), `TROPHY_MARKED_HOURGLASS_NAME` | PL zawsze „Klepsydra Naznaczonego” (nie samo „Klepsydra” – kolizja z Klepsydrą gracza); nie da się powiesić, nie daje Blizny (D103) |
| Taca | TRAY | `tray` (max 4) | |
| Hak | HOOK | `hooks`, `hooks_max` (2→5) | +5% Krwi |
| Piec | FURNACE | `burn_trophy` | +0:20 |
| Hakownia | HOOKS | `ScreenHooks` | |
| Złomowisko | SCRAPYARD | `room.scrapyard` (`BUILD`) | 5 Złomu/min |
| Warsztat | WORKSHOP | `room.workshop` (klucz), staty `build_sand_mult` 0.85 i `schematic_sand_mult` 0.85 | −15% piasku budowy Maszyn **i schematów** tier II/III do końca życia (D14b + D88); nic nie produkuje |
| Lombard Ciała (D249) | FLESH PAWNSHOP | `room.pawnshop`, `ScreenPawnshop` (otwarte od startu, bez Klucza) | sprzedaż części ciała za piasek; nazwa „Rzeźnia” odrzucona (zakazana) |
| ~~Kaplica / Pokój Ofiary~~ – **usunięta (D249)** | ~~CHAPEL~~ | ~~`room.chapel`, `ScreenChapel`~~ | zastąpiona Lombardem Ciała |
| Część ciała | – | `sacrifice` ∈ {`finger`×4, `ear`×2, `eye`×2, `hand`×2, `leg`×2, `head`×1} | dowolna kolejność, każda raz na życie |
| Noga / Głowa | LEG / HEAD | `leg`, `head` | Noga +2:00, Maszyny wolniej o 10%; Głowa +10:00 (ROBOCZE) |
| Sama Głowa | HEAD ONLY | `head_only`, zdarzenie `head_only_reached`, `Meta.totals.head_only` | oddane wszystko poza Głową; nagroda – `POZA_MVP` P29 |
| Koniec ciała | BODY GONE | `body_gone` (powód końca życia), odmowa `head_gone` | Głowa oddana jako ostatnia = śmierć |
| Pierwsza część +50% | PAWN TICKET | stat `sacrifice_first_sand_mult` (perk `chapel_key`, id bez zmian) | PL „Lombardowy Kwit” |
| Kara (z Lombardu) | – | `sacrifice_penalty.<part>` | plakietka w HUD |
| Klucz | KEY | `keys` (int), `use_key(target)`, `target` ∈ {`room_id`, `"slot"`, `"year"`}; okno `KeyChoicePopup` | karta `card.the_key` (`KEY · OPEN A ROOM OR +1 SLOT`); jeden Klucz, wybór przy użyciu: pomieszczenie albo +1 Gniazdo; `year` tylko gdy gracz nie chce żadnego (D1) |

## 5. Schematy, Koperty, karty, Ręka

| PL | EN | W kodzie | Uwagi |
| --- | --- | --- | --- |
| Schemat | Schematic | `schematic`, `SchematicDef`, `SchematicSystem` | |
| Stół kreślarski | DRAFTING TABLE | `ScreenSchematics` | bez pauzy (D237) |
| Cel schematu | goal | `goal {kind, target, progress}`; `family_victims` 30 (tier II) / 60 + `extra` 1 (tier III) | tylko w życiu; liczby D5b (weryfikacja w balansie) |
| Oferta demona | DEMON'S OFFER | `demon_offer`, `offer_at_s` (300, co 600) | 3 schematy |
| Stany węzła schematu (M5) | – | `SchematicSystem.STATE_*`: `bought` / `available` / `goal` (cel niespełniony) / `locked` / `legendary_locked` (`???`) / `unknown` (sylwetka) | inne niż stany węzła Drzewa Blizn (`carved`/`open`/`poor`/`locked`) |
| Czekanie Serii | – | `machines.series_wait_s` (**12** – D87, było 8), `series_wait_left_s` | grupa niepełna czeka, potem rusza |
| Reguła specjalna Maszyny | – | `special_rule:*` (`effects_catalog.json`), `MachineDef.desc_args` | Kołowrót, Klatka Wstydu, Komora, Słój, Cewka |
| Odbicie Słoja | BACKFIRE | `jar_backfire` (śmierć z Krwią + `resolve.jar_backfire_s` **5 s** – D86, było 15; próg `curse_floor_s`) | D83, D86, D90 |
| Opis z liczbami z danych | – | `TextFmt.text(holder, field)`, `desc_args` | Q-095; nie wpisywać liczb w `strings.csv` |
| Koperta | Envelope | `envelope`, `EnvelopeDef`, `EnvelopeSystem` | |
| Szara / Czerwona / Popielata / Czarna / Drobny Druk | Grey / Red / Ash / Black / Fine Print | `envelope.grey`, `.red`, `.ash`, `.black`, `.fine_print` | |
| Lakowa / Cudza | Wax / Stranger's | `envelope.wax`, `.strangers` | poza MVP |
| Karta Losu | Fate Card | `card`, `FateCardDef` | |
| Rodzaj karty | kind | `kind` ∈ {`time`, `parts`, `crystal`, `currency`, `boon`, `blessing`, `summon`, `pact`, `key`, `years`, `curse`} | `key` = +1 do `keys`, bez automatycznego `+1 YEAR` (D1) |
| Rzadkość | rarity | `rarity` (1–7) | |
| Kiedy działa | timing | `timing` ∈ {`instant`, `hand`, `life`} | |
| Wzmocnienie | BOON | `boon` | na chwilę |
| Łaska | BLESSING | `blessing` | do końca życia, tylko Popielata, max 2 |
| Klauzula | CLAUSE | `clause` | Popielata, podwójny efekt + krótka kara |
| Pakt | PACT | `pact` | Ręka; daje, potem zabiera |
| Przekleństwo | CURSE | `curse`, `is_bad` | |
| Pieczęć siły | seals | `seal_count` (1–3) | Drobny Druk |
| Ręka | HAND | `hand`, `hand_slots` (2, max 3 – perk Deeper Pockets, D18), `HandSystem` | klik = zagranie; tylko Ofiary i Pakty |
| Żeton efektu | – | `EffectChip`, `active_effects[]` | pod klepsydrą |
| Odsłonięcie | REVEAL | `reveal_card` | |
| Przelosowanie | REROLL | `reroll_envelope` (perk) | raz na życie |

Id kart: `card.<snake_case_en>` wg `mechaniki/10_koperty_i_karty.md` (np. `card.a_few_grains`, `card.borrowed_hour`, `card.the_key`, `card.demons_hunger`).

## 6. Lata, Kajdany, finał

| PL | EN | W kodzie | Uwagi |
| --- | --- | --- | --- |
| Niepokój demona | Unrest | `unrest_stage` (int 0–4, D130) + etykieta `demon_unrest` ∈ {`calm`, `watchful`, `uneasy`, `wrathful`, `furious`} | Spokój / Czujność / Niepokój / Gniew / Furia |
| Kajdany | Shackle | `shackle`, `ShackleDef` (`data/shackles/*.tres` ×18: 12 + 6 Ostatnich – D125), `shackles[]` | tagi: `kill`, `spare`, `gamble`, `automation`, `time`, `economy`. **Nie istnieje klasa `ShackleSystem`** – Kajdany żyją w `YearsSystem` (oferta, wybór, Zerwanie, efekty przez `EffectSystem`) |
| Ostatnie Kajdany | Final Shackle | `final_shackle` | bez wyboru |
| Scena Demona | – | `demon_scene`, `scene_done` (D130) | −`scene_pct` Progu lat (D131) |
| Pieczęć | SEAL | `years.seal` | 5 lat (D24); przy 2 Kajdanach blokuje jedne z dwóch (wybór gracza) |
| Zerwanie Kajdan | BREAK SHACKLES | `years.break_shackle` | 12 lat |
| Ostatnia Szansa | LAST CHANCE | `last_chance_uses` (1, perk 2), `use_last_chance`, stan `ARMED` | 12 lat; uzbrojenie, działa przy 0:00 (D122) |
| Danina (pozycja Lady) | TRIBUTE | `counter.tribute` | +2 lata za Krew, `not_yet`. **USUNIĘTA (D223, 14.11.2026): jedna mechanika – patrz §25; `counter.tribute` i `counter_tribute` do usunięcia z danych i kodu** |
| Krwawa Godzina | BLOODY HOUR | `bloody_hour` (D130; nie `blood_hour`) | +1 rok |
| Etapy Niepokoju (6) | Unrest stages | `unrest_stage` (int **0–6**, D244; było 0–4, D130) | progi 20/40/55/70/80/90% Progu, po 1 Kajdanach; fazy demona 0–2 → 1, 3–4 → 2, 5–6 → 3 (D245) |

## 7. Perki, drzewka, postacie

| PL | EN | W kodzie | Uwagi |
| --- | --- | --- | --- |
| Drzewo Blizn | Scar Tree | `ScreenScarTree`, `ScarTreeSystem`, `PerkDef` | 34 perki; 4 wolne węzły po D2/D17 wypełnia projektant perków od razu w danych (D17b) |
| Wybór Paktu (od Kręgu V) | CHOOSE YOUR PACT | `ScreenPactChoice`, `scenes/pact_choice/pact_choice.tscn`; `Meta.active_pact: StringName` (`&""` = brak); akcja `pact_choose(id|null)`; sygnał `pact_chosen(id)`; warunek `circle >= 5` i ≥ 1 wyryty Pakt | osobny ekran na początku gry, przed wyborem postaci; wybór na całą grę na tym Kręgu; `NO PACT` zeruje efekty i ceny (D13, D13b; `mechaniki/16_wybor_paktu.md`) |
| Karta Paktu (ekran wyboru) | – | `PactCard` (props `pact`, `selected`, `onSelect`) | stany: dostępny / wybrany; niewyryte nie są pokazywane |
| Gałąź | branch | `branch` ∈ {`hourglass`, `machines`, `draftsman`, `victims`, `helpers`, `gamble`, `junction`, `pact`, `capstone`} | |
| Zbieg | junction | `junction` | III dwóch sąsiednich |
| Pakt (drzewa) | Pact | `pact` (`requires` IV trzech) | stała cena |
| Druga Szansa | ONE MORE CHANCE | `perk.one_more_chance` | 2 Pakty |
| Wyryć | CARVE | `carve_perk(id)` | |
| Reset drzewa | RESET TREE | `reset_scar_tree()` | darmowy |
| Podsumowanie życia | – | `ScreenLifeSummary` | |
| Drzewko Maszyny (na życie) | THE MACHINE | `ScreenUpgradeTree`, `UpgradeTreeSystem`, `MachineNodeDef` | za piasek, reset po śmierci |
| Zębatka (węzeł) | gear | `node`, stany `installed` / `available` / `locked` / `keystone` / `notable` | |
| Napęd | hub | `hub` | |
| Postać | Character | `character`, `CharacterDef`, `CharacterSystem` | |
| Skazaniec / Rzeźnik / Pokutnik / Hazardzista / Zegarmistrz | THE CONDEMNED / BUTCHER / PENITENT / GAMBLER / CLOCKMAKER | `character.condemned`, `.butcher`, `.penitent`, `.gambler`, `.clockmaker` | Zegarmistrz: start z Katem przy Maszynie startowej Skrzynia Kluczy (D22, D22b), ręczne akcje 20% wolniej |
| Plus / minus | boon / bane | `boon`, `bane` | |
| Warunek odblokowania | AFTER LIVES / REQUIREMENT | `unlock {mode: any/all, lives, goal}` | |
| Samouczek | – | `TutorialSystem`, `tutorial_seen.<key>` | raz na grę |

## 8. Schematy danych (klasy `Resource`, pola minimum)

Wszystkie w `scripts/resources/`, instancje w `data/<folder>/*.tres`, ładowane przez `DB` (`scripts/systems/db.gd`): `DB.machine("sand_cage")`, `DB.card("the_key")`.

```
MachineDef      id, name_key, family, tier, slot_size(1|2|4), cycle_time_s, cost{sand,blood,souls,scrap},
                crystal_slots(0|1), tags[series_size?, sin?], family_params{survival_base?, series_rules?},
                yield_mult, trophy_chance, survivor_chance, sprite_idle, anim_work, sfx
CrystalDef      id, rarity, effect_verdict, effect_penance, effect_trial (każdy: EffectDef)
PartDef         id, name_key, rarity, icon
SinDef          id, name_key, icon
VictimDef       id, weight, sin, look, rare, special?, marked?, valuation{blood,souls}, work_time_mult, sprite
ChuteLevelDef   path(crowd|sieve), level, price, rings_add, wave_size, wave_interval_s, valuation_mult, rare_share, light_share
HelperDef       id(executioner|confessor), families[], weights[], bonus{blood_mult?, trophy_add?, survival_add?}, upkeep
TrophyDef       id, special?, burn_effect: EffectDef, hangable: bool
RoomDef         id, kind(start|build|key), price{blood,souls}, produces{part, every_s}?, on_open_effects[EffectDef]? (Warsztat: build_sand_mult 0.85), screen
SacrificeDef    id(part), sand_now, penalty: EffectDef
CounterItemDef  id, section(time|years|crystals|boost|hire), currency, price_rule(flat|percent_owned|growing), effect: EffectDef
SchematicDef    id, machine_id, tier, requires[prev ids], goal{kind,target}, cost{currency,second,sand,scrap,crystal}
EnvelopeDef     id, source(shop|demon_offer), price{blood,souls,sand}, price_growth{mult|add_sand}, price_round,
                card_count, pick(all|one_of|blind|all_or_nothing), rarity_weights{}, bad_chance, max_bad, pool_tags[]
FateCardDef     id, name_en, kind, rarity, timing, effects[EffectDef], duration_s?, charges?, pool_tags[], is_bad, art, clause_ok
EffectDef       type(add|mult|flag|once_per_life|trigger|set), stat (z rejestru), value, duration_s?, charges?, condition?, status(implemented|planned)
PerkDef         id, branch, tier, base_cost, requires[], requires_any(int), effects[EffectDef], pact_price?: EffectDef, icon, pos{angle,radius,offset}
MachineNodeDef  id, branch(drive|spring|hook|floor), lane, ring (k), rank(1–5), kind(hub|normal|notable|keystone), cost_sand_s, neighbors[], stat/op/value (+ extra[] dla kilku statów naraz – D150), code, shown/unit, gear_size, pos  (w kodzie M10; nazwy z M0 `ring_k`/`requires[]`/`effects[]` nieaktualne)
CharacterDef    id, start_machine, modifiers[EffectDef], unlock{mode, lives?, goal?}, background, portrait, silhouette
ShackleDef      id, tag, final: bool, effects[EffectDef], text_key
Balance         start_sand, sand_rate, alarm_threshold, slots_start(4), rings_start(4), wave_size(2), wave_interval_s(15),
                kill_bonus_s(1), kill_bonus_cap_s_per_min(15), streak_window_s(4), streak_step(0.05), streak_max(20),
                life_progress_mult(1.25), life_progress_every_s(300), survivor_timeout_s(15), rare_timeout_s(30),
                recruit_sand(15), choir_income{souls:5, every_s:20}, alembic_time_s(180), tray_max(4), hook_bonus(0.05),
                burn_sand(20), hire_cost(100), hire_growth(1.5), helper_slots(2), hand_slots(2),
                years_threshold(100), years_per_min[1,1.5,2], unrest_thresholds[0.25,0.5,0.75,0.9], scene_loss(0.10),
                offer_first_s(300), offer_every_s(600), fine_print_first_s(300), fine_print_every_s(600), fine_print_window_s(20)
```

Stan: `Run` (życie: sand, blood, souls, streak, machines[], victims[], survivors[], helpers[], trophies[], rooms{}, keys, hand[], active_effects[], schematics_unlocked[], years, shackles[], unrest, profile, upgrade_nodes[]) i `Meta` (trwałe: scars, perks_owned{}, perks_paid{}, characters_unlocked[], character_goals{}, lives_played, circle_unlocked, machines_known[], tutorial_flags{}, active_pact (Krąg V+, D13b), settings; od M0: `Run.run_seed`, `Run.is_alive`, `Meta.SCHEMA_VERSION`).

## 9. Sygnały EventBus (dziennik zdarzeń)

Każdy sygnał ma odpowiednik w dzienniku JSONL (`{t, sand, life, seed, e, p}` – `mechaniki/symulacja.md` §3) i **jeden argument `payload: Dictionary`** (`API.md` §3; zapisy typu `life_started(life_index, character)` poniżej to skrót pól payloadu). Emisja tylko `EventBus.emit(&"nazwa", {...})`. Zdarzenia M0: `life_started`, `life_ended`, `life_settled`, `tick_1s`, `settings_changed`, `action` (każda próba `GameAPI.decide`). Minimum:

`sand_changed(sand_s, sand_ticks, reason)`, `sand_rate_changed(rate)`, `sand_added(source)`, `sand_removed(source)`, `sand_out`, `sand_stopped`, `sand_resumed`, `pause_changed(paused, reason, reasons)` (zastępuje `pause_pushed/pause_popped`), `alarm_started`, `alarm_ended` (nie `alarm_entered`), `kill_bonus_capped`, `effect_added`, `effect_removed`, `life_started(life_index, character)`, `life_ended(reason)`, `life_settled(summary)`,
`wave_dropped(victims[])`, `victim_placed(victim, machine)`, `victim_died(victim, machine, loot)`, `victim_survived(victim, machine, loot)`, `victim_spared_nothing(victim, machine)`,
`machine_built(machine)`, `machine_dismantled(machine)`, `machine_state_changed(machine, state)`, `crystal_installed(machine, crystal)`,
`streak_changed(streak)`, `blood_changed`, `souls_changed`, `scrap_changed`,
`survivor_appeared(survivor, machine)`, `survivor_decided(survivor, choice)`, `choir_joined`, `alembic_started`, `alembic_resolved(result)`,
`helper_recruited(class, source)`, `helper_picked_victim`, `helper_waiting`,
`trophy_dropped(trophy)`, `trophy_hung`, `trophy_burnt(effect)`, `tray_overflow`,
`room_built(room)`, `room_unlocked(room, by_key)`, `key_used(target)`, `sacrifice_given(part)`,
`counter_bought(item)`, `schematic_goal_met(id)`, `schematic_bought(id)`, `offer_shown(ids)`, `offer_taken(id)`,
`envelope_bought(kind)`, `card_revealed(card)`, `card_played(card, target)`, `hand_full_discard(card)`, `fine_print_shown`, `fine_print_signed|refused`,
`years_changed(years, peak)`, `unrest_changed(stage)`, `shackle_offered(cards[])`, `shackle_chosen(id)`, `demon_scene`, `game_won`,
`scar_found(amount, source)`, `perk_carved(id)`, `scar_tree_reset`, `node_installed(id)`,
`character_unlocked`, `character_selected`, `pact_chosen` (payloady i pola: §22), `tutorial_shown(flag, key)`, `demon_speech(kind, key, args, ttl_s)`, `demon_speech_ended(kind, key, reason)` (zastępują `demon_said`).

## 10. GameAPI (interfejs decyzji – to samo dla gracza, pomocników i botów)

`GameAPI.available_actions() -> Array[Action]` (kształt od M0: `{id, kind, params, cost, enabled, why_disabled, label_key}`; `kind` ∈ {`debug`, …}) i `GameAPI.decide(action: Dictionary) -> Dictionary` (`{id, params}` → `{ok, reason, result}`; D45). Akcje M1: `noop` (`kind: wait`), `dismiss_speech` (`ui`), `debug_add_sand`, `debug_remove_sand`, `debug_pause`, `debug_end_life` (zastępuje `end_life`) – wszystkie `debug_*` z `kind: debug`, boty je pomijają (Q-019b). Docelowe akcje (`id` + `params`):

`place_victim(victim_id, machine_id)`, `buy_machine(machine_id, spot?)`, `dismantle_machine(machine_id)`, `install_crystal(machine_id, crystal_id)`,
`survivor_choice(survivor_id, choir|alembic|recruit, class?)`, `recruit_from_choir(member_id, class)`, `hire_helper(class)`, `assign_helper(helper_id, machine_id)`,
`trophy_hang(trophy_id)`, `trophy_burn(trophy_id)`, `trophy_unhang_burn(hook_id)`,
`build_room(room_id)`, `use_key(target)` (`target` ∈ {`room_id`, `"slot"`, `"year"`} – D1), `give_sacrifice(part)`, `upgrade_chute(crowd|sieve)`, `buy_choir_slot()`, `buy_vat()`, `buy_hook()`,
`counter_buy(item_id)`, `years_spend(item_id)`,
`schematic_buy(id)`, `offer_pick(id)`, `offer_reroll()`,
`envelope_buy(kind)`, `card_reveal(i)`, `card_pick(i)`, `envelope_take()`, `envelope_reroll()`, `fine_print_sign()`, `fine_print_refuse()`, `hand_play(card_id)`, `hand_discard(card_id)`,
`shackle_choose(id)`, `last_chance()`,
`node_install(node_id)`, `perk_carve(id)`, `scar_tree_reset()`, `pact_choose {pact}` (`""` = `NO PACT` – D13b), `next_life`, `begin_life {character}`, `continue_unlock`, `play_as {character}` (M11, §22; dawne `character_select(id)` nie istnieje), `open_screen(name)`, `close_screen()`.

### 10.2 Aliasy typów efektów (Q-030; kanon = `data/effects_catalog.json`, mapa `perki/00` §5.1)

| W dokumentach/kamieniach | W katalogu |
| --- | --- |
| `add_sand_start` (M3) | `stat_mod` na `start_sand` |
| `timed_stat_mod`, „`stat_mod timed`” (M4) | `stat_mod` + `duration_s` |
| `start_helper` (M11) = `start_with_helper` (M3) | `start_with_helper` (planned, M6) |
| `upgrade_stat_mod` (M10) | `stat_mod` ze źródłem `node:<id>` |

### 10.1 Nazwy infrastruktury z M0 (kod: `scripts/`)

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| seed życia | `Run.run_seed` (w `snapshot()`: `seed`) | `seed` zasłaniałoby funkcję globalną GDScript |
| zapis ustawień | `Settings.load_settings()` / `save_settings()` | `load` zasłaniałoby wbudowane |
| pętla gry (węzeł) | `GameLoop` (`scripts/main/game_loop.gd`) | stały krok `TICK` z `time.tick_seconds` |
| router ekranów | `ScreenRouter` (`scripts/main/screen_router.gd`) | `register/show/back` (bez `PAUSING_SCREENS` od D237) |
| runner headless | `headless_runner.gd` + `SimSession` (`sim_session.gd`) | autoloady niewidoczne przy kompilacji skryptu `-s`, stąd podział |
| bot | `BotBase` (`legal()`, filtruje `kind == debug`), `BotRandom` | `bot_base.gd` Mechanik, `bot_*.gd` strategii – Analityk (D50) |
| dziennik zdarzeń | `EventLog` (`event_log.gd`), `EventBus.enable_log(path)` | JSONL, klucze sortowane |
| klasa balansu | `Balance` (`DB.balance`): `get_value`, `override`, `s_to_ticks`, `ticks_to_s` | nadpisania tylko w pamięci |
| nadpisanie definicji | `DB.override_def("kategoria/id", pole, wartość)` | CLI: Q-019 |
| tryb krwi | usunięty (D270) – krew zawsze pełna; dawne `Settings.blood_mode`, `_reduced`, `BloodStain`, `gore_splash` nie istnieją | nie przywracać bez decyzji autora |
| skala | `Settings.scale_mode` (`fractional` / `integer`, D27) | |
| powody końca życia | `sand_out`, `end_life_action`, `max_ticks`, `restarted`, `test` | `API.md` §1 |

## 11. Nazwy przestarzałe – NIE UŻYWAĆ

| Stare | Zamiast |
| --- | --- |
| **`SIN MATCH`**, `UI_SIN_MATCH_LOOT/_TRIAL`, `sin_match`, `sin_match_bonus_pct`, `resolve.sin_match_*`, tag grzechu na Maszynie (`tag.sin`) (D206, 13.11.2026) | usunięte z gry (kod, dane, napisy, grafika komponentów – Z09); nie wprowadzać zamienników |
| Rynna jako bufor nadwyżki: `gutter`, `chute_backlog`, `CHUTE FULL · n WAITING`, `wave_timer_stops_when_full`, „czekanie w rynnie” (D204) | nadwyżka fali przepada, licznik `−N` (Z07); `rings_shuffled`/Przetasuj Kolejkę – P-089 |
| `NEXT WAVE` jako napis i panel z paskiem, tabliczka strefy `+ HUNGRY · BLOOD +`, schody `LEVEL 2 · YEAR 20`, `CLICK HIM · COUNTER` + licznik, stały portret demona w Piwnicy (D212, D216) | sam czerwony timer nad Zsypem; dymek demona tylko gdy mówi; v4 Piwnicy |
| Zakup pierścienia `RING n` na ścianie Piwnicy; węzeł RINGS drzewka Maszyny jako źródło pierścieni (D207) | kucie pierścieni w Ladzie Demona; Maszyny nie dodają pierścieni (wykonanie: P-089, Q47, Q49) |
| `BEGIN` w menu głównym, PEGI i numer buildu na ekranie startowym, przycisk `CREDITS` w menu (D211) | `NEW LIFE` / `CONTINUE`; build w Ustawieniach; Credits jako zakładka Ustawień |
| `PERKS n / 34`, minimapa i legenda Drzewa Blizn, cena pod perkiem, „klik = kup” (D209) | cena w tooltipie, przytrzymanie 0,6 s |
| „Klik ofiary, potem klik Maszyny” (kolejność ręcznego położenia) (D208) | klik Maszyny, potem klik ofiary; podwójny klik = widok szczegółów |
| `marked_glass` (kamień M7), `sift` (Sito), `hook_blood_add` (08 §5), `TrophyDef` | `marked_hourglass`, `sieve`, `hook_bonus_each`, dane w `data/trophies.json` (bez klasy `Resource`) |
| `trap`, `TrapDef`, `TrapSystem`, `trap_slot`, `nest`, Gniazdo jako miejsce na ekranie | `machine`, `MachineDef`, `MachineSystem`, `slot` jako licznik, `floor_spot` |
| `durability`, `base_durability`, Mechanik (pomocnik naprawiający) | usunięte |
| `demon_cog`, Trybik demona, 7 części (`rusty_spring`, `chain`, `barbed_wire`, `clockwork`, `poison_vial`, `machine_heart`) | `part.scrap` |
| Mechanizm, `part.mechanism`, `mechanism_changed`, `cost.mechanism`, karty „Mechanizm” / „Skrzynia Mechanika” | tylko Złom (D14); karty „Garść Złomu” / „Skrzynia Złomu” |
| Ruletka o lata, `years_wager`, `WAGER YEARS` | poza MVP (D9, `POZA_MVP.md` P2) |
| `auto_pull`, „Samoczynne” jako flaga Maszyny, `auto_loot_penalty` | Zegarmistrz: start z Katem przy Skrzyni Kluczy / ręczne akcje 20% wolniej (D22, D22b) |
| `use_key(room)`, `key_turned_to_year`, `all_open() → +1 rok`, „karta KEY zamienia się w +1 YEAR” | `use_key(target)` z wyborem pomieszczenie / `slot` / `year` (D1) |
| `workshop_rate`, `workshop_tick`, `workshop_scrap_per_min`, „Warsztat produkuje Mechanizm / Złom” | `build_sand_mult` 0.85 po otwarciu Warsztatu (D14b) |
| Cele schematów 15 / 30 | 30 / 60 (+1 Trofeum/Ocalony) (D5b) |
| Kajdany „Zatwardziałe Serca” / „Twarde Serca” / HARD HEARTS | usunięte (D31); pula Kajdan 11 |
| Perki Loaded Help, Kept Sketch, Sin Revealed, Demon's Wager, Double or Nothing | Deeper Pockets zamiast Loaded Help (D18); reszta usunięta / poza MVP (D2, D17) |
| Pas `FREE SPACE · TBD` jako wybór Paktu; `NONE` jako przycisk | `ScreenPactChoice`, przycisk `NO PACT` (D13, D13b) |
| Ruletka jako rodzina (`roulette`), Bęben, Trzy Fiolki, Koło Demona | `trial` (Słój Krwi = odbicie) |
| `help` / `hinder`, zakład o Próbę, `BetOption`, `StakeStepper`, `ScreenKillOrSpare` | brak zakładów; pomocnik ±10 pkt (D16) |
| Zapadnia, Wahadło, Prasa, Gilotyna, Waga, Klucz w Szkle, Trzy Fiolki, Labirynt Luster, Dyby, Piętno, Studnia Oczyszczenia, Brama Odkupienia | 12 Maszyn serii B (sekcja 2.1) |
| Kolejka przy drzwiach, `queue_size`, `DOOR QUEUE`, Hak (bufor), Kontrakt, Odprawienie | Zsyp, pierścienie, Tłum/Sito |
| Cela (`cell`), Wypuszczenie (`release`), pasek Nawrócenia (`conversion`), `ConversionSystem`, `SurvivorRow` z paskiem; perk „Quick Conversion” / `quick_conversion` / „Szybkie Nawrócenie” | Chór, Rekrutacja natychmiastowa; perk `quick_recruit` (D75) |
| Ołtarz, Rzeźnia, Cele, Konfesjonał, strefy Wagi | Zaplecze (Chór, Alembik, Hakownia, Piec, Złomowisko, Warsztat, Lombard Ciała) |
| Sala Prób, Archiwum | wypadły |
| Kronika (`chronicle`), Karta Schematu (`blueprint`), `pity_counter`, Brzemię (`burden`) | usunięte |
| Klucz „tylko +1 Gniazdo” (Koperty v2), Klucz „tylko pomieszczenie” (Kolejka v3) | jeden Klucz z wyborem (D1) |
| Kuźnia, Kostnica (schematy Warsztatu) | poza MVP |
| `PerkDef.branch` 7 gałęzi (HOURGLASS, TRAPS, VICTIMS, HELPERS, ENVELOPES, GAMBLE, KEYS) | 6 gałęzi + junction/pact/capstone |
| Lakowa Koperta w MVP | poza MVP |
| 640×360, „dziel przez 2” | Full HD 1920×1080, piksel ×3 |
| Oko Demona (HUD) | Waga |
| Demon stały portret / klik = Lada | zakładka DEMON, dolny pasek |
| Ostatnia Szansa za Blizny | za 12 lat |
| Lata trwałe między życiami | reset co życie |
| ~~`tear_envelope` jako przestarzała~~ – od v3 (D179) **obowiązuje** (patrz §24); przestarzałe pozostają: `envelope_blood_cost_mult`, `envelope_reroll_per_life` (kamień M8), „48 kart” | (v3: zakup → `envelope_placed`, `tear_envelope` → `envelope_torn`), `envelope_price_blood_mult`, `envelope_reroll_uses` (D111), ok. 70 kart (74 w danych – D107) |
| „Mechanizm” i „Gniazdo” w tekstach kart (kamień M8 §2) | „Złom”, `+1 SLOT` (D111) |
| `spring_kc_6`, BUTCHER'S TALLY / RACHUNEK RZEŹNIKA, `icon_cog_tally` jako ikona węzła (P-068 A) | `spring_bc_6` LEVER VII / DŹWIGNIA VII (BUILD −5 s); limit zabójstw podnosi `hook_rc_3` (`extra`) – D150; `icon_cog_tally` = zapas |
| `data/machine_tree/` (perki), źródło efektu `upgrade:` (kamień M10 §2, Q-187), stat `rings_add` (kamień M10) | `data/upgrade_nodes/` (D36), źródło `node:<id>`, `rings_start` (Q-190) |
| Okup maks. −30%, 6 stopni Okupu (D145 pierwotne) | maks. −40%, 8 stopni (D151) |
| „Lichwa (karta)” (`mechaniki/10`, SLOWNIK) | Zdzierstwo / PRICE GOUGE (karta `usury`); Lichwa / USURY zostaje tylko Kajdanami (Q-186) |
| `key_box`, `glass_path` (kamień M11 §6), stat `start_helper` (kamień M11 §5), minus Zegarmistrza „ręczne akcje 20% wolniej” / `clockmaker_manual_action` | `key_chest`, `glass_walk`; efekt `start_with_helper {class}`; minus = `helper_upkeep_mult_executioner` ×3 (`characters.clockmaker_upkeep_mult`, D158) |
| `character_select(id)` jako akcja `GameAPI` (§10 przed M11), `ScreenPactChoice` „tylko przy ≥ 2 Paktach” jako warunek pominięcia 0 Paktów (kamień M11 §2) | `begin_life {character}` / `play_as {character}`; ekran Paktu pomijany przy 0 i 1 wyrytym Pakcie (D13c) |
| `scripts/autoload/audio.gd`, `data/audio/audio_map.tres`, `tools/audio/` (generator dźwięku), dźwięki starego konceptu (`trap_*`, `gunshot`, `dice_roll`, `drum_*`, `wheel_tick`, `gamble.ogg`, `tension.ogg`) | `AudioHub` (`scripts/main/audio.gd`, węzeł `Main/Audio`), `data/audio.json`, `art/audio/gen_sfx.py` (D166, D167) |
| `TutorialStepDef`, `tut.*`, `tutorial_step_*` (szkic `mechaniki/14` §2.3/§5), `scripts/ui/screen_fx.gd` (kamień M12 §5), `[{text_key, image}]` w `intro.json` | `data/tutorial.json` + `tutorial_*` (§23), `scripts/main/screen_fx.gd` (`ScreenFX`), `{slides: [{id, text_key, art_id, reduced}]}` (D169) |

## 12. Kanon nazw statów (rozjazdy ujednolicone 29.10)

| Obowiązuje | Nie używać |
| --- | --- |
| `trial_survive_add`, `trial_survive_cap`, `trial_survive_floor` | `trial_survival_add/_cap/_max_override` |
| `choir_slots`, `choir_slots_add` | `choir_seats*` |
| `start_sand` (sekundy) | `start_sand_s` |
| `build_sand_mult` (koszt budowy Maszyn w piasku; Warsztat 0.85 – D14b, Palec 1.25) | `build_cost_sand_mult`, `machine_cost_mult` dla piasku |
| `schematic_sand_mult` (mnożnik piasku w cenie schematu; owner `schematic`; Warsztat 0.85 – D88; Palec nie działa; klucz danych `backroom.workshop_schematic_sand_mult`) | `schematic_cost_mult`, `workshop_schematic_discount` |
| Łaska: Ciepły Chór / WARM CHOIR; Kajdany: Zimny Chór / COLD CHOIR, Zamknięta Rzeźnia / SLAUGHTERHOUSE SHUT; Kajdany „Zatwardziałe Serca”/„Twarde Serca” usunięte (D31) | Ciepła Ława, Zimne Ławy, Zatwardziałe Serca, Twarde Serca, HARD HEARTS, SHUTTERED ABATTOIR |
| `verdict` (rodzina Wyrok), `schematic`, `ScreenSchematics` | `judgment`, `blueprint`, `ScreenDraftingTable` |
| `ransom_cap`, `kill_bonus_cap_s_per_min` – **wyjątek od konwencji `*_cap`** (= twardy limit nigdy zmieniany efektem): od M9 to zwykłe staty modyfikowalne (`ransom_cap` 0–0,30, `kill_bonus_cap_s_per_min` 0–30; Kajdany w dół, węzły M10 w górę – D145, D148). Twardy limit w kodzie = `*_cap` z min = max (`DB.is_hard_cap`: `trial_survive_cap`, `survivor_chance_cap`) | rename (UI czyta `counter.ransom_cap`) |
| `helper_upkeep_mult_executioner`, `helper_upkeep_mult_confessor` (mult, 1,0, zakres 0,5–3) | `helper_cost_mult`, `helpers_disabled` jako efekt Buntu |

## 13. Pojęcia i identyfikatory z M2 (kanon = kod + `mechaniki/API.md`)

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| Maszyna tier I (id logiki) | `key_chest`, `sand_cage`, `glass_walk` | wg §2.1; kamień M2 §5 miał `key_box`/`glass_path` – nieaktualne (Q-042 h) |
| EN na ekranie | `KEY CHEST`, `SAND CAGE`, `GLASS PATH` | system designu (Grafik) ma `GLASS PATH`; §2.1 `GLASS WALK` – obowiązuje ekran |
| Id grafiki Maszyny | `MachineDef.art_id` (`machine_key_box`, `machine_sand_cage`, `machine_glass_path`), `icon_id` | id logiki ≠ id assetu; spina je pole `art_id`. `VictimDef.art_id` = `victim_<Ciężar>`; aliasy `victim_contrite`/`victim_hardened` (placeholdery) |
| Grzech (pole definicji) | `MachineDef.sin_id` (nie `sin`) | `sin` zasłania funkcję wbudowaną GDScript |
| Posadzka (stan) | `Run.floor_sys` (nie `Run.floor`), `FloorSystem`, `snapshot.floor.cells[i].x/y` | `floor` zasłania funkcję wbudowaną; siatka 5×3, `floor.origin_px` [400, 340] |
| Komórka siatki | `cell` | jedno z 15 miejsc; Maszyna rozmiaru 2/4 zajmuje sąsiednie / 2×2 (kamień M2; `mechaniki/03` §2.6 poprawione) |
| Cykl Maszyny | `cycle`, `machine_cycle_finished`, stat `machine_cycle_mult[_verdict|_penance|_trial]` | mnożnik czasu (< 1 = szybciej); `machine_cycle_finished` = moment wyniku = `hit_frame` |
| Podgląd akcji | `preview` (w `available_actions()`) | `place_victim.preview = {family, blood?, souls?, p_survive?, sin_match…}`; UI i boty nie liczą łupu same |
| Pierścień | `ring`, `snapshot.chute.rings`, `chute.ring_prices` [40, 80, 160, 320] | mocowania pierścieni disabled do M7 (D28) |
| Rynna | `gutter` (`chute.gutter_cap`), `chute_full`, `chute_drained {waited_s}` | bufor ofiar przy pełnej posadzce; nic nie przepada; nogi w rynnie; `chute_full_s` = Σ `waited_s` |
| Fala | `wave_fell {n, victims, start, rings_free}` | `chute.wave_interval_s` (12 – D66, ROBOCZE), `wave_size`; pasek `NEXT WAVE`/`FALLING +n`; `chute.wave_timer_stops_when_full` |
| Przeliczenie wycen | `victims_revalued {progress_mult, step}` | ×1,25 co 5 min życia |
| Passa | `StreakSystem`, `streak_changed {level, prev, mult, reason}`, `streak.window_s` 8 (D66), `step` 0,05, `max_level` 20 | liczona przed podniesieniem stopnia (ROBOCZE); zabójstwo przy złej walucie **nie** podnosi (D64) |
| Waga / nastrój | `RunProfile`, `scales_changed {scales, prev, mood, blood_share}`, `DemonSystem.mood()` | `bloody`/`soulful`/`even`; `HUNGRY`/`INTRIGUED`/`neutral`; próg `profile.scales_threshold` |
| Zła waluta | `⊘`, `wrong_currency`, `why_disabled` `WHY_*` | Zatwardziały w Pokucie / Skruszony w Wyroku: `+0` z przekreśloną ikoną, zabójstwo/oszczędzenie nadal się liczy |
| Waluty (zdarzenie) | `currency_changed {currency, delta, total, source, machine?}` | każdy przychód `Run.earn` i wydatek `Run.spend` |
| Ekrany | `screen_opened {id, machine}`, `screen_closed`, akcje `open_build`, `close_screen`, `build_machine`, `dismantle` | bez pauzy piasku (D237; dawne `PAUSING_SCREENS` usunięte) |
| Bezczynność | `machine_idle_long {machine, def, idle_s}`, `IdlePulse`, `machines.idle_pulse_after_s` 15 | puls Maszyny; napis `PULL!` (moment – Q18) |
| Próba (zdarzenie) | `trial_resolved {…, p_survive, survived, sin_match}`, strumień `Rng` `trials` | wynik = jeden rzut; łup z `loot` |
| Strumienie Rng M2 | `trials`, `loot`, `victims` | nie mieszać (test determinizmu) |
| Chór (zaślepka) | `SurvivorSystem` | limit 3, pełny = Ocalony przepada do M6 |
| Profil biegu (klasa) | `RunProfile` | |
| Wyświetlenie ofiary | `look` ∈ {`plain`, `mask`, `sack`} w `victim_arrived` | UI nie zmienia sprite'a (wygląd = Ciężar) |
| Boty M2 | `scripts/sim/bots/bot_krwawy.gd`, `bot_duszny.gd`, `bot_pol_na_pol.gd`, `bot_proba.gd` | Analityk (D50); parametry `sim/boty/<profil>.json` |
| Staty M2 (kanon) | `slots_start`, `rings_start`, `machine_cycle_mult*`, `souls_mult_penance`, `trial_survive_add`, `build_sand_mult`, `salvage_return_pct`, `valuation_mult_masked` | rozjazdy z kamienia M2 §5 → §12 i `perki/00` §4 (Q-042 i, Q-046) |

## 14. Pojęcia i identyfikatory z M3 (kanon = kod + `mechaniki/API.md`)

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| Akcje meta (M3) | `begin_life`, `buy_perk {perk}`, `reset_tree`, `open_scar_tree`, `close_scar_tree`, `debug_add_scars` | `kind: meta`; w `available_actions()` jedna `buy_perk` na każdą definicję (także wyłączoną – tooltip `why_disabled`) |
| Stany sesji | `in_life` / `between_lives` | między życiami działa podsumowanie → Drzewo → `begin_life` |
| Zdarzenia M3 | `life_settled {summary}`, `perk_carved`, `tree_reset`, `scars_changed`, `scar_found`, `borrowed_minute_used`, `effect_triggered`, `kill_bonus_capped {source, requested_s, …}` | `kill_bonus_capped` – piasek z perków za zabójstwo ucięty limitem (D70) |
| Klasy M3 | `PerkDef`, `ScarTreeSystem` (statyczny, stan w `Meta`), `LifeSystem` (rozliczenie: `before_death`, `settle`) | `PerkDef`: `id`, `name_key`/`desc_key`, `branch`, `tier`, `base_cost`, `requires`, `requires_any`, `effects`, `price_effects`, `icon_id`, `pos: Vector2`, `shape`, `status`, `effect_milestone`, `note` |
| Stany węzła | `carved` / `open` / `poor` / `locked` | wyryty / kupowalny / za mało Blizn / zablokowany |
| Status perka | `implemented` / `waiting_for_effect` / `placeholder` | `waiting_for_effect` = plakietka `NOT YET IN GAME`, kupowalny; `placeholder` niekupowalny; 18 / 16 / 0 po M3 |
| Typy efektów M3 (`implemented`) | `stat_mod`, `add_sand_instant` (param `kill_capped?`), `stop_sand_timed`, `flag_set`, `event_hook {event, effect, where?, first_per?}`, `extra_life_minute_once`, `add_blood`, `add_souls`, `add_scrap` | `planned`: `add_crystal_start` (M4), `schematic_goal_met` (M5), `start_with_helper` (M6) |
| Piasek za zabójstwo z perków | `Hourglass.add_kill_sand`, `balance.json → hourglass.kill_capped_events` (`["victim_died"]`), `hourglass.kill_bonus_cap_s_per_min` 15 | D70; wspólny limit z `kill_bonus` |
| Strumienie `Rng` M3 | `scars`, `flavor` | kwestie demona z `flavor` |
| Zapis | `Meta.schema` 2, `perks_owned`, `perks_paid`, `Meta.PERK_ALIASES` | migracja 1→2; alias `quick_conversion` → `quick_recruit` przy każdym wczytaniu |
| Nowe perki (D17b) | `chalk_outline` (Chalk Outline / Kredowy Obrys), `ripe_sinners` (Ripe Sinners / Dojrzali Grzesznicy), `prayer_bones` (Prayer Bones / Modlitewne Kości), `turned_glass` (Turned Glass / Odwrócona Klepsydra) | zastąpiły wolne węzły `draftsman_1`, `victims_2`, `junction_helpers_gamble`, `junction_gamble_hourglass` (nazwy robocze – nie używać) |
| Zmiana nazw perków (D75) | `quick_recruit` – EN QUICK RECRUIT, PL Szybka Rekrutacja (d. `quick_conversion`, Quick Conversion, „Szybkie Nawrócenie” – zakazane); `longer_queue` – PL Dłuższy Zsyp (d. „Dłuższa Kolejka”) | ikona `icon_perk_quick_recruit` |
| Klucze tekstów | `PERK_<ID>_NAME`, `PERK_<ID>_DESC` | `strings.csv`, EN + PL |
| Wiersz podsumowania | `scar_rows`: `minutes`, `years` (M9), `bonus`, `found`; `SCARS_MINUTES_FMT` | `Found in the cellar` = suma `scar_found`; `NEW BEST` w nagłówku (D67) |
| Staty M3 (dodane) | `recruit_cost_mult`, `helper_speed_mult`, `helper_slots_start`, `envelope_price_blood_mult`, `envelope_reroll_uses`, `hand_slots`, `schematic_cost_currency_mult`, `schematic_goal_tier2_progress_add`, `backroom_upgrade_price_mult`, `last_chance_uses`, `survivor_chance_mult`, `scrap_start`, `valuation_mult`, `valuation_mult_masked`, `streak_window_s` | rozjazdy kamienia M3 §6 → rejestr (`slots_total`→`slots_start`, `rings_bonus`→`rings_start`, `loot_mult_masked`→`valuation_mult_masked`, `machine_speed_mult`→`machine_cycle_mult`, `add_scrap_start`→`scrap_start`, `envelope_blood_cost_mult`→`envelope_price_blood_mult`, `helper_slots`→`helper_slots_start`, `last_chance_per_life`→`last_chance_uses`, `schematic_cost_mult`→`schematic_cost_currency_mult`, `room_build_cost_mult`→`backroom_upgrade_price_mult`); `counter_grace_cost_mult` i `trial_extra_loot_pts` nie powstały |
| Flagi (`flag_set`) | `black_first_safe`, `room_chapel_open_at_start` (martwa flaga po D249), `room_scrapyard_built_at_start`, `helper_carryover` | nazwy `first_black_safe` itd. z kamienia – nieaktualne |
| Pole `PerkDef` (nazwy z `perki/00` §6.1) | `pos` (nie `tree_pos`), `icon_id` (nie `icon`), `note` (nie `design_note`), statusy `implemented`/`waiting_for_effect`/`placeholder` (nie `draft`/`ready`/`retired`) | kod wygrywa |
| Demon (wygląd) | ~~wariant B (kozi demon)~~ zastąpiony demonem v7 „Zawoalowany” (D202–D203) | `demon_portrait`, `demon_avatar_talk`, demon za Ladą; D73 |

## 15. Pojęcia i identyfikatory z M4 (kanon = kod + `mechaniki/API.md`)

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| Lada Demona (ekran) | `ScreenDemonCounter`, `counter_screen`, akcja `open_counter`, `CounterSystem`, `data/counter_items.json` | bez pauzy piasku (D237; `GameAPI.PAUSING_SCREENS` i `ScreenRouter.PAUSING_SCREENS` usunięte) |
| Pozycje Lady (id) | `discount` (Upust / DISCOUNT), `tribute` (Danina), `frenzy` (Szał / FRENZY), `quartz`, `hire_executioner`, `ransom` (Okup / RANSOM), `grace` (Łaska / GRACE), `garnet`, `hire_confessor`, `seal`, `break_shackle`, `last_chance` | sekcje `time`, `years`, `crystals`, `boost`, `hire`; `seal`/`break_shackle`/`last_chance` i najem = `NOT YET` (M6/M9) |
| Upust | `discount`, `counter.discount_step_pp` 0,20 (D78, ROBOCZE), `counter.discount_sand_s` 15 | cena = % posiadanej Krwi (min 25), drożeje o krok za zakup |
| Okup | `ransom`, `ransom_level`, `counter.ransom_prices` [25, 50, 100], stat `ransom_cap` | −5%/poziom piasku, twardo max −15% (C6); Oko Kaplicy = połowa efektu |
| Szał | `frenzy`, `buy_counter {item: frenzy, machine}`, `boost_started/ended`, `machine_boost_timed` | 30 s przyspieszenia wybranej Maszyny; wybór Maszyny w karcie towaru (D82); żeton `chip_frenzy` |
| Łaska | `grace`, żeton `chip_grace`, `timed_stat_mod` (`trial_points_add`) | +20 pkt w popupie Próby przez 30 s, cap 95% |
| Oferta Lady / restock | `counter_restocked`, `UI_RESTOCK_FMT` (`2/2 · RESTOCK 4:59`) | 2 szt. kryształów (2 Kwarc + 2 Granat w puli – kamień M4) |
| Zakup / zdarzenia | akcja `buy_counter {item, machine?}`, zdarzenie `counter_bought {item, currency, price, uses, machine, ransom_level}`, `sand_added {source}` (`counter:discount`, `sacrifice`, `crystal:quartz`) | `why_disabled`: `no_currency`, `limit`, `not_yet`, `sold_out` |
| Zaplecze | `ScreenBackroom`, `backroom_screen`, `BackroomSystem`, `RoomDef`, `data/rooms/*.tres`, akcje `open_backroom`, `open_room {room}`, `build_room {room}`, zdarzenia `room_built`, `room_opened`, `room_produced` | bez pauzy; `not_yet` → `room_stub` |
| Pomieszczenia (id) | `choir` (Chór), `alembic` (Alembik), **`hooks`** (Hakownia – nie `hook_room`), `furnace` (Piec), `scrapyard` (Złomowisko), `workshop` (Warsztat), `pawnshop` (Lombard Ciała; `chapel` usunięta – D249) | `RoomDef.map_pos`, `art_work` (`map_chapel_candles`, `map_furnace_burn`); działają w M4: scrapyard, workshop, chapel |
| Złomowisko | `scrapyard`, `balance.json → backroom.scrapyard_cost` (60 Krwi / 15 s), produkcja +5 Złomu/min, `backroom.rooms[].produce.next_s` | jedyne źródło Złomu w życiu 1 poza kartami/perkami; w M4 Złom bez ujścia (od M5) |
| Warsztat | `workshop`, `backroom.workshop_build_sand_mult` 0,85, `backroom.workshop_schematic_sand_mult` 0,85 (D88), żeton `chip_workshop` (`permanent`) | −15% piasku budowy i schematów do końca życia; z Palcem budowa × (0,85 × 1,25), schematy bez Palca |
| Klucz (zasób) | `keys`, akcja `use_key {target}` (`workshop`, `slot`, `year` od M9; `chapel` usunięte – D249), `key_used`, `KeyChoicePopup`, `UI_KEY_*`, F8 `debug_add_key` | D1; `slot` = `+1 SLOT` ponad limit perków, wyszarzony przy 15 zajętych |
| Lombard Ciała / ofiara części ciała (D249; dawniej Kaplica `chapel`, `ScreenChapel`, `chapel_screen`) | `pawnshop`, akcja `sacrifice {part}`, `body_part_sacrificed`, `data/sacrifices.json`, `balance.json → backroom.sacrifice.<part>` | każda część raz na życie, dowolna kolejność (D249, zastępuje Z5); karta „przed > po” z `backroom.sacrifices[].now/preview`; rozbryzg pod ikoną (D82) |
| Części ciała (id) | `finger` (Palec), `ear` (Ucho), `eye` (Oko), `hand` (Dłoń), `leg` (Noga), `head` (Głowa) – liczby i zestaw wg D249 (poniżej stare wartości M4 – nieaktualne) | piasek 36/45/63/90 s (ROBOCZE); kary: Palec `build_sand_mult` ×1,25 (tylko piasek – D77), Ucho `streak_window_s` ×0,75 (8 > 6 s, D74), Oko `souls_to_sand_mult` ×0,5, Dłoń −1 miejsce pomocnika (od M6) |
| Część (Złom) | `PartDef`, `data/parts/scrap.tres`, `Run.scrap`, `part_scrap_32` | jedyna część (D14/D14c); zakaz „Mechanizm” (§11) |
| Kryształy (klasa, id grafik) | `CrystalDef`, `data/crystals/{quartz,garnet,onyx,opal}.tres`, `crystal_<id>_32`, `crystal_<id>_16`, taśma `glint_<id>`, strumień `Rng` `crystals` | liczby w `balance.json → crystals` (jedno źródło + `--override`); w M4 slot w tier I tylko przez `floor.debug_crystal_tier1` (wyłączyć w M5) |
| Akcje kryształów | `insert_crystal {machine, crystal}`, `debug_add_crystals` (F9), zdarzenia `crystal_gained {source}`, `crystal_inserted`, `crystal_destroyed` | rozbiórka ostrzega i niszczy kryształ (`UI_DESTROYS_CRYSTAL`) |
| Staty M4 (dodane) | `souls_to_sand_mult`, `quiet_sand_pct`, `ransom_cap`, `build_sand_mult` (Palec/Warsztat jako `layer`) | rejestr `data/stats.json` |
| Typy efektów M4 | `timed_stat_mod`, `machine_boost_timed`, `ransom_step`, `counter_item_unlock`, `add_crystal`, `room_prebuilt`, `room_open_start` | `effects_catalog.json` |
| Żetony efektów | `EffectChip`, `PenaltyBadge`, `run.chips` (`kind` good/bad, `machine`, `permanent`) | pod klepsydrą; Szał z celem (`machine` ≥ 0) |
| Perki M4 | `quartz_seed`, `masters_workshop`, `chapel_key` | `implemented`; Chapel Key – ponowny pomiar w M6 (D79) |
| Boty M4 | `bot_cautious.gd` / profil `ostrozny` (tylko Okup i Upust, bez kryształów), `BotBase.economy_step()`, `DEFAULT_ECONOMY` (`bloody`/`soulful`) | Analityk; regresja `regresja/m4_lada`, punkt `m4-lada` |

## 16. Pojęcia i identyfikatory z M5 (kanon = kod + `mechaniki/API.md`)

Stany węzła schematu, `series_wait`, `special_rule:*`, `TextFmt`/`desc_args` – w §5 (wiersze M5). Poniżej reszta.

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| Id Maszyn tier III/Seria (kod = §2.1; kamień M5 §2/§6 ma stare id) | kamień `rack` → kod `great_wheel`, `gibbet` → `cage_of_shame`, `tesla_coil` → `coil_of_fate`; taśmy i grafiki przez `art_id` (`machine_rack`, `machine_gibbet`, `machine_tesla_coil`) | D90 (a); w kodzie zawsze id z §2.1 |
| Reguły specjalne Maszyn | `wheel_streak`, `cage_slow`, `breath_survivor`, `coil_fixed`, `jar_backfire` | `effects_catalog.json`, `MachineDef.special_rule` |
| Stół / oferta (akcje) | `open_drafting`, `buy_schematic {schematic, crystals?}`, `open_offer`, `pick_offer`, `decline_offer`, `reroll_offer` (zawsze `not_yet` do M9), `choose_perk_option {perk, option}`, `debug_buy_schematics` | `API.md` §2 |
| Zdarzenia M5 | `schematic_bought` (`free`, `cost`, `sand_saved_s`), `schematic_goal_met`, `schematic_offer_shown/picked/declined/expired/skipped`, `crystal_spent`, `machine_backfired`, `perk_option_chosen`, `machine_cycle_started` (`series_size`, `filled`, `full`, `waited_s`) | `API.md` §3 |
| Stat Warsztatu | `schematic_sand_mult` | §12; D88 |
| Dane / Meta | `perk_choices`, `last_life_top_family` (Torn Corner), `Meta` schema 3; strumień `Rng` `offers` | `API.md` §4.2 |
| Klucze tekstów celu | `SCHEM_GOAL_FAMILY_FMT` (`{family}`, `{n}`, `{max}`), `SCHEM_GOAL_LOOT_VERDICT_FMT` / `_PENANCE_FMT` / `_TRIAL_FMT` | cele tier III tematyczne (D90 g); `docs/perki/schematy.md` |
| Teksty UI cen (M5) | `UI_PRICE_FREE` (`FREE`), `UI_WORKSHOP_DISCOUNT` (`WORKSHOP -{pct}% SAND`, żeton), `UI_WORKSHOP_DISCOUNT_SHORT` (`-{pct}% SAND`, plakietka mapy i wiersz ROOMS), `UI_SCHEM_BUY_FMT` | D89; piasek 0 → brak „0:00”; `{pct}` z `backroom.workshop_build_sand_mult` przez `TextFmt` |
| Perki Kreślarza (implemented od M5) | `torn_corner`, `remembered_drawing`, `cheaper_ink` | `docs/perki/schematy.md` |
| Boty / metryki M5 | `BotBase.schematic_step()`, `DEFAULT_SCHEMATICS` (`buy`, `build`, `offer`, `make_room`, `crystals`, `buy_reserve_sand_s`), `scrap_wait_share`, `workshop_sand_saved_s`, `series_fill_rate`; regresja `regresja/m5_schematy`, punkt `m5-po-d83` | Analityk; `symulacja.md` §9 |

## 17. Pojęcia i identyfikatory z M6 (kanon = kod + `mechaniki/API.md` §2.1, §3 „M6”, §4.1)

Stany Ocalonego, rodzaje, kocioł, stany i powody pomocnika – w §4 (wiersze M6). Poniżej reszta.

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| Stany Ocalonego (kod M6) | `SurvivorInst.state`: `card` / `threshold` / `choir` / `alembic` / `recruited` (+ `gone`); `kind`: `common` / `innocent` / `special`; trasa karty `route` ∈ {`choir`, `alembic`, `threshold`} | `run.survivors.cards[]`, `threshold[]` (Q-128) |
| Wynik Alembiku | `souls_x3`, `quartz`, `garnet`, `onyx`, `opal`; tabela `data/alembic_table.json` (rodzaje `common`/`special`/`innocent`); strumień `Rng.stream(&"alembic")`; los na końcu sączenia (D98) | `run.alembic.tables`, `souls_mult`; `ALEMBIC_RESULT_*` |
| Pomocnik – stany i powody | `unassigned` / `idle` / `fetching` / `waiting`; powody `no_match` / `unpaid`; pochodzenie `origin` ∈ {`recruit`, `hire`, `perk`, `carry`} | `helper_state_changed`, `helper_added` |
| Dane M6 | `data/helpers/*.tres` (`HelperDef`: `families`, `weights`, `upkeep`, `trial_points`, `desc_key`, `desc_args`), `data/alembic_table.json`, `data/choir_specials.json` (efekty Szczególnych w Chórze, M7), `balance.json` → `survivors.*` (`decide_s`, `choir_every_s`, `choir_seat_costs`, `alembic_cauldron_costs`, `alembic_souls_mult`, `alembic_weights`), `helpers.*` (`recruit_cost_s`, `fetch_s`, `upkeep_every_s`, `trial_points`, `executioner_blood_mult`, `confessor_upkeep_sand_s`, `hire_counter_shared`, `unpaid_blocks_work`, `auto_assign_single`, `flock_class_by_family`) | liczby ROBOCZE (D98) |
| Staty M6 | `alembic_time_mult`, `choir_slots_add`, `choir_income_mult`, `helper_speed_mult`, `recruit_cost_mult`, `helper_slots_start`, `survivor_chance_mult` | §12; `stats.json` |
| Akcje M6 (`GameAPI.decide`) | `survivor_choir {survivor}`, `survivor_alembic {survivor}`, `survivor_recruit {survivor, class[, machine]}`, `choir_recruit {member, class[, machine]}`, `choir_buy_seat`, `alembic_buy_cauldron`, `alembic_collect {cauldron}`, `helper_assign {helper, machine}`, `helper_unassign {helper}`, `helper_dismiss {helper}`, `carry_helper {class}` (`kind: meta`), `open_room {choir/alembic}` aktywne; `buy_counter` z `hire_executioner`/`hire_confessor` | karta i Próg używają tych samych `survivor_*` (`preview.where` = `card`/`threshold`); `why_disabled`: `choir_full`, `special_seat_full`, `no_cauldron`, `cant_recruit`, `helpers_full`, `max_seats`, `max_cauldrons`, `empty`, `not_ready`, `wrong_family`, `machine_taken`, `same_machine`, `unassigned` |
| Zdarzenia M6 | `survivor_appeared` (`to: card`), `survivor_decided`, `survivor_auto_routed`, `survivor_to_threshold`, `choir_joined`, `choir_left`, `choir_income`, `choir_seat_bought`, `alembic_started`, `alembic_ready`, `alembic_collected`, `cauldron_bought`, `helper_added`, `helper_recruited`, `helper_hired`, `helper_assigned`, `helper_unassigned`, `helper_state_changed`, `helper_waiting`, `helper_fetching`, `helper_fetch_failed`, `helper_upkeep`, `helper_dismissed`, `helper_carried`; `victim_placed {by: player/helper}`; `trial_resolved` + `helper_pts`, `helper_class` | `API.md` §3 |
| Odczyty snapshotu | `run.survivors`, `run.choir` (`members[].income`, `income_per_member`, `income_per_innocent`, `seats`, `special_seats`, `next_seat_cost`), `run.alembic`, `run.helpers` (`list`, `slots`, `hire`, `hires`, **`classes {families, hire_item}`** – Q-129), `machines[].helper/helper_class/helper_pts`; `Meta.carried_helper` (schemat 4) | boty czytają pomocników tylko ze snapshotu |
| Klasy / sceny UI | `SurvivorCard` (`survivor_card.gd`), `SurvivorBits`, `ChoirScreen`, `AlembicScreen`, `HelperView`; taśmy `helper_executioner_*`, `helper_confessor_*`, `alembic_work_anim`, `alembic_ready`, `choir_sing` (+ `_reduced`) | Grafik/Animator; źródła `art/anim/helper_*` (D99) |
| Teksty UI (M6) | `UI_SURVIVOR_CHOIR`, `UI_PRICE_FREE` przy darmowej rekrutacji, `ALEMBIC_RESULT_*`, `ALEMBIC_TABLE_ROW_FMT`, `ALEMBIC_TABLE_SEP`, `PERK_PACT_OF_THE_FLOCK_OPTION_FMT`, `CHOIR_SPECIAL_<ID>_DESC`, `HELPER_<KLASA>_NAME/DESC`, `TUT_FIRST_*` (Ocalony, Chór, Alembik, rekrutacja, `HELPER_WAITING`, `UNPAID`, Próg, najem) | `locale/strings.csv` |
| Perki Pomocników (implemented od M6) | `quick_recruit`, `steady_hand`, `third_hand`, `one_stays` (16 Blizn – D93), `pact_of_the_flock` | `perki/pomocnicy.md` |
| Boty / metryki M6 | bot `automation` (`sim/boty/automation.json`), `BotBase.helper_step()`, `DEFAULT_HELPERS`, `survivor_choice_share`, `choir_income_total`, `alembic_*_dist`, `helpers_count_avg`, `helper_waiting_share`, `automation_share`, `upkeep_*`, `unpaid_s`, `trial_points_helper_avg`; regresja `regresja/m6_ocaleni`, punkt `m6-ocaleni` | Analityk |

## 18. Pojęcia i identyfikatory z M7 (kanon = kod + `mechaniki/API.md` §2.2, §3 „M7”, §4.1)

Id Trofeów, Hak, taca – w §4. Poniżej reszta; rozjazdy nazw z kamienia M7 rozstrzygnięte w Q-136 (zamknięte, D105).

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| Rodzaje Trofeów (`kind`) i nazwy | `common` – KEEPSAKE / PAMIĄTKA; `clock` – THE WATCH / ZEGAR; `hammer` – THE HAMMER / MŁOT; `purse` – THE PURSE / SAKIEWKA; `deck` – THE DECK / TALIA; `rosary` – THE ROSARY / RÓŻANIEC; `marked_hourglass` – MARKED GLASS / KLEPSYDRA NAZNACZONEGO | `TROPHY_<KIND>_NAME`; dane `data/trophies.json` (`kinds.<kind>.burn` – efekty z liczbami = ścieżki `balance.json → trophies.*`); EN w kamieniu `marked_glass` = **przestarzałe** (§11) |
| Systemy | `TrophySystem` (`Run.trophies`), `YearsSystem` (`Run.years_sys`, `Run.years`, minimalny – Próg w M9), `Run.free_envelopes` (licznik Talii; użycie w M8) | RefCounted, bez węzłów |
| Akcje M7 (`GameAPI.decide`) | `trophy_hang {trophy}`, `trophy_burn {trophy}`, `trophy_unhang_burn {trophy}`, `buy_hook`, `buy_crowd`, `buy_sieve`, `rosary_pick {member, class}`; `open_room` z `hooks` / `furnace` (Piec = ekran Hakowni) | kinds `trophy` / `chute`; powody: `cant_hang`, `no_hook`, `max_hooks`, `no_blood`, `max`, `no_souls`, `helpers_full`. Kamień pisał `upgrade_chute` – obowiązują `buy_crowd` / `buy_sieve` |
| Zdarzenia M7 | `trophy_added`, `trophy_dropped` (+`kind`, `family`, `tier`), `trophy_hung`, `trophy_burnt` (+`unhung`, `from_special`, `sand_s`, `sand_requested_s`, `sand_capped`), `trophy_auto_burnt`, `hook_bought`, `trophy_special_unseen`, `rosary_offered`, `rosary_used`, `years_changed`, `years_stream_started`, `years_stream_ended`, `marked_resolved`, `chute_upgraded`, `kill_bonus_capped {source}` (Piec, Zegar, Kwarc) | `API.md` §3 „M7” |
| Pola snapshotu | `run.trophies` (`tray`, `hung`, `hooks`, `hooks_bonus`, `kill_cap_s`, `kill_cap_left_s`, `burn_kill_capped`, `rosary_pending`, `unseen*`), `trophy` (`can_hang`, `burn`, `burn_preview {sand_s, sand_requested_s, sand_capped, sand_capped_s}`), `run.years`, `years_streams`, `years_pending`, `run.free_envelopes`, `chute` (+`crowd_level`, `sieve_level`, `value_mult`, `rare_pct`, `light_pct`, `marked_pct`, `marked_since`, `shares`), victim (+`rare_kind`, `marked_years`) | `API.md` §4.1; `preview` akcji `trophy_burn` = piasek **po limicie C3** (F9, D101) |
| Staty M7 | `hook_bonus_each` (`trophies.hook_bonus`), `tray_max`, `rare_pct_add`, `marked_pct_add`, `wave_size`, `wave_interval_mult`, `valuation_mult`, `backroom_upgrade_price_mult` | `stats.json`; kamień M7 §2 używał `hook_blood_add` – obowiązuje `hook_bonus_each` |
| Efekty `implemented` (M7) | `add_years`, `years_stream`, `souls_interest`, `free_envelope`, `choir_to_helper_free`, `trophy_burn:<kind>` ×7, `choir_special:<id>` (`clockmaker`, `smith`, `usurer`, `gambler`, `priest`) | `effects_catalog.json` |
| Dane / parametry (ROBOCZE) | `data/trophies.json`, `data/chute_upgrades.json` (Tłum `crowd`, Sito `sieve`), `data/choir_specials.json`; `balance.json`: `trophies.{tray_max, burn_sand_s 10, hook_bonus 0.05, hooks_start, hook_costs, hooks_max, burn_kill_capped true, unhang_burn_mult 1.0, special.clock_sand_s 15}`, `crystals.quartz_penance_capped true`, `victims.{rare_pct_base, marked_base_pct 2, marked_pity_pp 1, marked_kill_years, marked_spare_count}`, `resolve.bonus_model` (`additive`/`multiplicative`), `life.scar_sources` (`trophy_burnt` z `where {from_special: true}`) | D100–D103; nadpisania `--override` (Q-139, Q-142) |
| Strumienie `Rng` | `marked` (osobny – nie przesuwa `victims`) | |
| Klasy / sceny UI | `HooksScreen` (Hakownia + Piec), `TrophyPop` (iskry `+1 TROPHY` przy Maszynie), `ChuteTip` (tooltip Zsypu `CROWD n/4 · SIEVE n/4`, `RARE`, `MARKED`), `RosaryPanel` (wybór członka Chóru po spaleniu Różańca), `ParchmentBurn` (nakładka przed `ScreenLifeSummary`), `RoomDemon` (demon na ekranach Zaplecza, W2); taśmy `furnace_burn`, `furnace_flare`, `trophy_pop` (+`_special`), `hooks_sway_<8>` (+4 `_reduced`), `victim_<rzadki>_glow`, `marked_hourglass_badge`, `schematics_parchment_burn` | Grafik/Animator; wszystkie nowe grafiki = placeholdery (Q-146) |
| Teksty UI (M7) | `UI_BURN_CAP` (CAP / LIMIT), `UI_KILL_LIMIT_LINE_FMT`, `UI_TRAY_FMT`, `UI_TRAY_FULL_MSG`, `UI_TRAY_TITLE_FMT`, `UI_TRAY_SPECIAL`, `UI_HOOKS_*`, `UI_YEARS_FMT`, `UI_CROWD_LEVEL_FMT`, `UI_SIEVE_LEVEL_FMT`, `UI_ROSARY_*`, `TROPHY_<KIND>_NAME/EFFECT`, `TUT_FIRST_*` (`FIRST_TROPHY`, `FIRST_HOOK`, `FIRST_TRAY_FULL`, `FIRST_CROWD`, `FIRST_SPECIAL_VICTIM`, `FIRST_YEARS`) | `strings.csv` |
| Odczyty UI / napisy (kod ekranu) | `TRAY 3/4 !` (ROOMS), `BURN +0:10 · CAP`, `KILL LIMIT n LEFT`, `MARKED n%`, `RING n` (mocowania), `SIN MATCH` w `Pal.ALARM` **(oba usuwane: D207, D206)** | F9: liczba na ekranie = liczba w kodzie |
| Metryki / boty M7 | `trophy_hung` vs `trophy_burnt {auto}`, `hooks_bonus_pct`, `rare_kind`, `marked_resolved.outcome`, `years_by_source`; `BotBase.trophy_step`, `params.trophies {hang, hook_mult, crowd_mult, crowd_min_helpers, sieve_mult, rosary_class}`, `DEFAULT_TROPHIES`; regresja `m7_trofea`, punkt `m7-trofea-final` | `sim/KATALOG.md`; wyniki tylko podsumowania (D76) |

## 19. Pojęcia i identyfikatory z M8 (kanon = kod + `mechaniki/API.md` §2.3, §3 „M8”, §4.6)

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| Systemy i klasy danych | `EnvelopeSystem` (`Run.envelopes`), `HandSystem` (`Run.hand`), `DemonSystem` pełny (dolny pasek, `run.demon`), `EnvelopeDef` (`data/envelopes/*.tres` ×5), `FateCardDef` (`data/fate_cards/*.tres` ×**74** – D107) | RefCounted bez węzłów; katalog kart: `docs/perki/koperty_i_karty.md` |
| Pola `EnvelopeDef` / `FateCardDef` | `pool_tags`, `clause_cards`, `clause_chance`, `seal_rarities`, `outcomes` (Czarna), `fallback_card` (karta zastępcza, gdy efekt nie zadziała), `cap_stat` (limit sztuk Łaski), `charges` / `on` / `where` (ładunki: zużycie `consume`), `chip_icon`, `art_id`, `icon_id`, `price_time_s`, `price_round`, `price_growth_mult` / `_add` | `rolled` = wylosowana rzadkość kubełka przed zejściem do sąsiedniego (tylko dziennik) |
| Stany sesji stołu | `envelopes.session.state` ∈ {`reveal`, `pick`, `ready`, `sign`, `hand_full`}; `phase` ∈ {`torn`, `hand_full`} (słownik Grafika); brak sesji = `{}` | zakryta karta = `{revealed: false, seals, index}` (E2/D106); pełna zawartość tylko w dzienniku `envelope_torn.cards` |
| Tryby Koperty (`pick`) | `all` (Szara, Czerwona), `one_of` (Popielata), `blind` (Czarna), `all_or_nothing` (Drobny Druk) | UI: `UI_ENV_MODE_*`; wiersz sklepu: `UI_ENV_ROW_*` (`3 CARDS` / `PICK 1 OF 3` / `1 CARD` – D119) |
| Akcje M8 (`GameAPI.decide`) | `buy_envelope {envelope[, free]}`, `reveal_card {index}`, `reveal_all`, `pick_card {index}`, `reroll_envelope`, `take_envelope`, `discard_for_hand {index}`, `sign_fine_print`, `refuse_fine_print`, `play_card {index}` (zwraca kartę i `why`, `reason: card_failed` – Q-163), `open_hand` / `close_hand`, `open_offer` (Drobny Druk albo oferta schematu); `use_key` (M4; `target: year` `not_yet` do M9) | kinds `envelope` / `hand`; `why_disabled`: `disabled_by_shackle`, `envelope_open`, `no_free`, `no_currency`, `no_sand`, `not_shop`, `not_ready`, `no_session`, `no_reroll`, `taken`, `picked`, `no_offer`, `card_not_ready`, `hand_open`, `hand_closed`; powody odrzucenia w UI: `WHY_CARD_NOT_READY`, `WHY_CARD_FAILED` |
| Zdarzenia M8 | `envelope_bought`, `envelope_torn`, `card_revealed`, `card_picked`, `card_burned {reason: not_picked/hand_full}`, `envelope_rerolled {reroll_context: before_reveal/after_reveal}`, `envelope_taken`, `envelope_closed`, `card_applied {via: take/hand/clause/fallback}`, `card_fallback`, `card_shielded`, `card_to_hand`, `hand_full`, `card_played`, `fine_print_offered/signed/refused/expired`, `demon_offer_shown/expired`, `demon_comment`, `charge_used`, `machine_stalled`, `machine_doomed`, `victim_summoned`, `rings_shuffled`; rozszerzone: `machine_dismantled` (+`cause`), `choir_left` (+`reason: snuffed`), `crystal_destroyed` (`cause: brittle`), `effect_added` / `boost_started` (+`charges`), `effect_removed {reason: spent}`, `effect_triggered {event: delayed}`, `victim_arrived` (+`summoned`), `years_changed` (`delta < 0`) | `API.md` §3 „M8”; kamień/`mechaniki/10` §5 używały innych nazw (stara tabela sygnałów) |
| Pola snapshotu | `run.envelopes` (`shop[]`, `free`, `reroll_left`, `session`, `fine_print`, `fine_print_next_s`, `disabled`, `blessings`, `shield`), `run.hand` (`cards`, `slots`, `max_slots` 3, `open`), `run.demon` (`offer {type, left_s, ttl_s}`, `mood`, `comments`), `run.chips[]` (+`charges`, `debt_s`, `remaining_s`, `kind: blessing`, `permanent`, `icon_id`, `label_key`), `machines[].stalled_s` / `doomed`, `run.chute.summons`, `summary` (`envelopes_bought`, `cards_applied`, `fine_print {…}`, `hand_played`, `hand_burnt`…) | `API.md` §4.6; **żadnych szans ani zawartości Koperty** (D106) |
| Staty M8 (`stats.json`) | `hand_slots` (2, max 3), `envelope_price_blood_mult`, `envelope_reroll_uses`, `price_mult_all`, `envelope_price_mult`, `extra_bad_per_envelope` (hook pod Kajdany M9), `envelopes_disabled` (flaga, hook M9), `bad_card_shield`, `card_loot_mult`, `crystal_brittle` | nazwy wg D111 |
| Efekty `implemented` (M8) | `sand_rate_mult_timed`, `machine_speed_timed`, `verdict_speed_timed`, `next_n_loot_mult`, `next_n_verdict_kills_blood_mult`, `next_trial_points`, `streak_freeze_timed`, `streak_reset`, `machine_stall_timed`, `summon_next_victim`, `shuffle_rings`, `delayed`, `set`, `add_key`, `choir_remove_random`, `dismantle_weakest`, `shield_bad_card` (Lak, D109) | `effects_catalog.json`; `planned` zostają 4 (M9): `once_per_life`, `seal_shackle`, `break_shackle`, `last_chance_arm` |
| Dane / parametry (ROBOCZE) | `balance.json → envelopes.*` (`fine_print_ttl_s` 20, `seals3_base` 0,33, `seals3_unrest_pp`, `sand_margin_s`, `recent_exclusion`, `free_envelope_choices`, `clause_mult`, `fine_print_say_lines`), `cards.*` (86 kluczy, w tym 35 nowych – D118), `demon.comment_*`; strumienie `Rng` `envelopes` (losowanie kart i pieczęci) i `flavor` (dymki) | `--override=cards.*` działa; Czerwona `price_time_s` 5 (D112) |
| ROBOCZE M8 (Q-156 a, bez awansu do decyzji) | zaokrąglenie wzrostu ceny „połówki do parzystej” (Szara 25/30/40/50/60, Czerwona 60/75/95/120/150); modyfikatory zaokrąglane w górę od połówki (Cheap Envelopes na Szarej 25 → 25); darmowa Koperta nie podnosi ceny; zakup wymaga piasku > czas w cenie + 5 s; Lichwa i `price_mult_all` działają też na piasek Czarnej; pieczęcie `seals3_base` 0,33 (kamień) vs „20%” w `mechaniki/10`; klauzula tylko gdy Łaska zmieści 2 sztuki; Lak nie chroni przed klauzulą; Zacięcie bez pracującej Maszyny = nic (karta zastępcza); Przetasuj – ofiary na koniec rynny; Rozbiórka w cyklu – po końcu cyklu; Ręka – boty grają od razu; Drobny Druk +0:30 przy kolizji z ofertą schematu; Demon Pamięta – Koperty, Lada, budowa, schematy (bez Haków, miejsc Chóru, Tłumu/Sita) | do pomiaru/strojenia (Analityk) |
| Klasy / sceny UI | `FateCard` (`fate_card.gd`, shader holo), `EnvelopeRow` (`envelope_row.gd`), `EnvelopeOpenScreen` (stół, pauza `envelope`), `EnvelopesTab`, `HandButton`, `HandSlot` (`hand_slot.gd`), `HandWindow` (`hand_window.gd`, okno Ręki bez pauzy), `FinePrintButton` (`fine_print_button.gd`, `FINE PRINT 0:20`), `EffectChips` (ładunki, dług, Łaska stała), `CardBits` (klauzula, fallback), `KeyChoicePopup` (M4); taśmy `card_reveal_r1..r7`, `card_reveal_bad`, `card_hesitate` (rz. 5–6) / `card_hesitate_r7`, `card_flip`, `card_seal_break_1..3`, `card_burn`, `card_art_<id>_loop`, `env_<typ>_open`, `env_black_idle` (+`_reduced`) | Grafik/Animator; wszystkie nowe grafiki = placeholdery |
| Teksty UI (M8) | `ENV_<ID>_SHORT/NAME/DESC`, `ENV_SAY_<ID>`, `CARD_<ID>_NAME/DESC` ×74, `CARD_<ID>_CLAUSE` (klauzula z liczbami), `CARD_KIND_<KIND>` ×11, `UI_CARD_CLAUSE_FMT`, `UI_CARD_FALLBACK_FMT` (`IF NONE: …`), `UI_ENV_*`, `UI_HAND_*`, `WHY_CARD_NOT_READY`, `WHY_CARD_FAILED`, `TUT_FIRST_*` (Koperta, Popielata, Czarna, zła karta, rz. 7, Klucz, Łaska, Ręka, `FIRST_FINE_PRINT`) | `strings.csv`; liczby tylko `{x}` + `desc_args` (Q-111) |
| Boty / metryki M8 | bot `hazardzista` (`scripts/sim/bots/bot_gambler.gd`, `sim/boty/hazardzista.json`), `BotBase.envelope_step()`, `params.envelopes {buy, free, fine_print_max_seals, play_hand, reroll: after_bad/before, black_reserve_s}`, `DEFAULT_ENVELOPES`, 50 metryk (`envelopes_bought_by_kind`, `rarity_dist_by_envelope`, `bad_rate_by_envelope`, `fine_print_sign_rate`, `card_play_rate`, `rerolls_n`, `reroll_bad_avoided`, `curse_death`, `gamble_death`…); regresja `m8_koperty`, punkt `m8-koperty-final` | Analityk; wyniki tylko podsumowania (D76) |

Id kart: `card.<snake_case_en>` (74; pełny katalog i pule w `docs/perki/koperty_i_karty.md`). Nowe w M8 (D107 + Lak), EN / PL:

| id | EN | PL | id | EN | PL |
| --- | --- | --- | --- | --- | --- |
| `blood_drops` | A FEW DROPS | KILKA KROPEL | `stray_soul` | STRAY SOUL | ZBŁĄKANA DUSZA |
| `alms` | ALMS | JAŁMUŻNA | `steady_candles` | STEADY CANDLES | RÓWNE ŚWIECE |
| `censer_smoke` | CENSER SMOKE | DYM KADZIDŁA | `crimson_vow` | CRIMSON VOW | KRWAWE ŚLUBY |
| `gentle_hands` | GENTLE HANDS | ŁAGODNE DŁONIE | `held_breath` | HELD BREATH | WSTRZYMANY ODDECH |
| `blood_tide` | BLOOD TIDE | KRWAWY PRZYPŁYW | `soul_tide` | SOUL TIDE | PRZYPŁYW DUSZ |
| `stolen_evening` | STOLEN EVENING | SKRADZIONY WIECZÓR | `crystal_hoard` | CRYSTAL HOARD | SKARBIEC KRYSZTAŁÓW |
| `nicked_blade` | NICKED BLADE | SZCZERBATE OSTRZE | `damp_wicks` | DAMP WICKS | WILGOTNE KNOTY |
| `dry_chute` | DRY CHUTE | SUCHY ZSYP | `rust` | RUST | RDZA |
| `shaking_hands` | SHAKING HANDS | DRŻĄCE RĘCE | `leaking_glass` | LEAKING GLASS | CIEKNĄCE SZKŁO |
| `clogged_chute` | CLOGGED CHUTE | ZAPCHANY ZSYP | `pale_sinners` | PALE SINNERS | BLADZI GRZESZNICY |
| `locked_blades` | LOCKED BLADES | ZABLOKOWANE OSTRZA | `choked_censers` | CHOKED CENSERS | ZDŁAWIONE KADZIDŁA |
| `cracked_glass` | CRACKED GLASS | PĘKNIĘTE SZKŁO | `seized_gears` | SEIZED GEARS | ZATARTE TRYBY |
| `bled_dry` | BLED DRY | WYKRWAWIENIE | `wax` (Lak, `shield_bad_card` – D109) | WAX | LAK |

Rodzaj `parts` na karcie = `SCRAP` / `ZŁOM`. Żeton Laku: `chip_wax`.

## 20. Pojęcia i identyfikatory z M9 (kanon = kod + `mechaniki/API.md` §2.4, §3.x „M9”, §4.7)

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| System lat | `YearsSystem` (`scripts/systems/years_system.gd`, `Run.years_sys`), `Run.years`, `years_peak`, `years_state` (obiekt widoku w snapshocie) | Kajdany, Pieczęć, Scena, wygrana – wszystko w jednym systemie; strumień `Rng` `shackles` |
| Niepokój | `unrest_stage` (int 0–4), etykiety `calm/watchful/uneasy/wrathful/furious` (EN: CALM / WATCHFUL / UNEASY / WRATHFUL / FURIOUS); zdarzenie `unrest_stage` | progi 25/50/75/90% `years_peak` (Krąg II+: 20/45/70/85) |
| Nakładka | `overlay` ∈ {`shackles`, `demon_scene`, `game_end`, `""`}; ekrany `shackle_pick`, `demon_scene`, `game_end`; stan `game_won`; powód pauzy `game_end` (`Hourglass.PAUSE_REASONS`), pauzy `shackles`, `demon_scene` | `available_actions` = tylko akcje nakładki |
| Akcje M9 | `pick_shackle {shackle}`, `seal_pick {shackle}`, `continue_scene`, `continue_end`, `use_last_chance`, `buy_counter {item: tribute / seal / break_shackle / last_chance}`, `reroll_offer`, `use_key {target: year}`, `debug_add_years {n}`, `debug_set_circle {circle}` | `GameAPI.decide` |
| Zdarzenia M9 | `years_changed {source, delta, over_cap}`, `years_spent`, `unrest_stage`, `shackle_offer`, `shackle_picked`, `shackle_skipped`, `seal_armed`, `stage_sealed`, `shackle_broken`, `demon_scene_started/step/ended`, `game_won`, `bloody_hour`, `last_chance_armed`, `last_chance_used`, `schematic_offer_rerolled`, `circle_changed`, `screen_opened/closed` (`shackle_pick`, `demon_scene`, `game_end`) | źródła lat: `time`, `marked_kill`, `marked_spare`, `marked_penance` (P-062 A), `counter:tribute`, `bloody_hour` (zdarzenie) / `blood_hour` (wartość `source` w danych), `chapel`, `key`, `card:<id>`, `demon_scene` |
| Kręgi | `data/circles.json` ×7, `DB.circle(n)`, `DB.circle_rule_args(n)` (`rule_args`), `Run.circle`, `Meta.circle_unlocked`, `Meta.wins`, `Meta.best_years`; `--circle=0` = `Meta.circle_unlocked` (D133) | Meta schemat 5; teksty `CIRCLE_<n>_RULE` |
| Id Kajdan (12) | `heavy_sand`, `short_fuse`, `usury`, `year_thief`, `dry_veins`, `dull_blades`, `cold_choir`, `forged_envelopes`, `crooked_die`, `rusted_gears`, `deaf_executioner`, `blind_confessor` | EN: HEAVY SAND, SHORT FUSE, USURY, YEAR THIEF, DRY VEINS, DULL BLADES, COLD CHOIR, FORGED ENVELOPES, CROOKED DIE, RUSTED GEARS, DEAF EXECUTIONER, BLIND CONFESSOR; PL: Ciężki Piasek, Krótszy Lont, Lichwa, Złodziej Lat, Wyschnięte Żyły, Tępe Ostrza, Zimny Chór, Fałszywe Koperty, Krzywa Kość, Zardzewiałe Tryby, Głuchy Kat, Ślepy Spowiednik |
| Id Ostatnich (6) | `cracked_hourglass` (= `years.final_default`), `slaughterhouse_shut` (kill), `deaf_sinners` (spare), `demon_folds` (gamble), `mutiny` (automation), `dry_well` (time) | EN: CRACKED HOURGLASS (nie CRACKED GLASS – zła karta M8), SLAUGHTERHOUSE SHUT, DEAF SINNERS, THE DEMON FOLDS, MUTINY, DRY WELL; PL: Pęknięta Klepsydra, Zamknięta Rzeźnia, Głusi Grzesznicy, Demon nie gra, Bunt, Wyschnięte Źródło |
| Ikony | `icon_shackle_<nazwa_en>` ×12, `icon_final_<nazwa_en>` ×6 (id ikon zostają ze starych nazw: `icon_final_cracked_glass`, `icon_final_house_closed`, `icon_final_dry_spring`), `icon_unrest_<etap>` ×4 | wszystkie placeholdery do końca MVP |
| Staty M9 (`stats.json`) | `years_time_mult`, `last_chance_uses`, `last_chance_sand_s`, `helper_upkeep_mult_executioner/_confessor`, `kill_bonus_cap_s_per_min`, `ransom_cap`, `trial_loot_mult` (min 0,5), `machine_cycle_mult_verdict`, `extra_bad_per_envelope`, `alarm_threshold_s`, `trial_survive_floor` (= górny limit Próby; P-066) | flagi: `verdict_disabled`, `envelopes_disabled`, `helpers_disabled` (bez użycia w danych), `marked_disabled` |
| Efekty M9 (`implemented`) | `periodic {every_s, effect}`, `once_per_life`, `seal_shackle`, `break_shackle {shackle}`, `last_chance_arm`, `machine_stall_timed {stream?}` | `effects_catalog.json` |
| Naznaczeni (M9) | `victims.marked_*` (D140, D146): `marked_base_pct` 1, `marked_pity_pp` 0,25, `marked_kill_years` 1, `marked_trial_death_years` 1, `marked_spare_count` 3, `marked_penance_spare` true (źródło lat `marked_penance`) | ROBOCZE |
| Klasy / sceny UI | `ShackleCard` (`shackle_card.gd`), `ShackleIcon`, `YearsBar` (`years_bar.gd`), `LastChanceButton`, `shackle_pick_screen.gd`, `demon_scene_screen.gd`, `game_end_screen.gd`; `scenes/screens/shackles/`, `demon_scene/`, `game_end/` | D132 |
| Teksty | `SHACKLE_<ID>_NAME/_DESC`, `SHACKLE_SAY_1..4`, `DEMON_SCENE_1..3`, `DEMON_END_1..2`, `CIRCLE_1..7_RULE`, `TUT_FIRST_UNREST/_SHACKLE_PICKED/_SEAL/_BREAK/_TRIBUTE/_BLOOD_HOUR/_LAST_CHANCE` | `desc_args` (TextFmt) – liczby z danych |
| Boty / metryki M9 | bot `chciwy` (EN `greedy`, `scripts/sim/bots/bot_greedy.gd`, `sim/boty/chciwy.json`), `BotBase.years_step()` / `years_policy()` (`last_chance`, `tribute_mult`, `seal_from_stage`, `break_tags`, `break_ids`, `years_reserve`, `prefer_tags`, `seal_first`, `reroll_offer_max`, `key_year`), 50 metryk M9, regresja `regresja/m9_lata.yaml`, punkt `m9-lata` | `tools/sim/bots.md`, `sim/KATALOG.md` |
| Dźwignie `--override` | `years.time_rates`, `years.style_min_share`, `years.blood_hour_*`, `years.chapel_years_each`, `circles.<n>.<pole>` (`final_shackles` 0 = Scena bez Ostatnich), `shackles.<id>.*`, `profile.weights.<klucz>.w`, `victims.marked_*`, `life.scars_per_minute/_year` | |
| Kolizja nazw (**rozstrzygnięta**, Q-186) | Kajdany USURY / LICHWA (`usury`, źródło `shackle:usury`) i karta M8 `usury` (źródło `card:usury`, klucze `CARD_USURY_*`) | id zostają; nazwa karty na ekranie PRICE GOUGE / ZDZIERSTWO |

## 21. Pojęcia i identyfikatory z M10 (kanon = kod + `mechaniki/API.md` §2.5, §3.y, §4.8 + `perki/02`)

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| Drzewko Maszyny | `UpgradeTreeSystem` (`Run.upgrades`), `MachineNodeDef`, `data/upgrade_nodes/*.tres` (71: 70 + `hub`), generator `tools/data/gen_upgrade_nodes.py` (`--check`, `--print-table`) | tabela węzłów (format A) w `perki/02` §4.3; reset co życie (U1); ekran `ScreenUpgradeTree` (`scenes/screens/upgrade_tree/`, `GearNode`, `NodeCard`), przycisk `THE MACHINE · M` |
| Hub | `hub` — EN THE DRIVE, PL NAPĘD (`NODE_HUB_NAME`) | zawsze `installed` |
| Id węzła | `<gałąź>_<kod>_<k>` (np. `drive_sp_3`), `<gałąź>_notable`, `<gałąź>_keystone`; gałęzie `drive`, `spring`, `hook`, `floor` | kind `hub / normal / notable / keystone`; stany `installed / available / poor / locked` |
| Kody torów (`def.code`, `STAT_<KOD>_NAME/_DESC`) | `hs` HELPER SPEED, `sp` SPEED, `dc` DOUBLE, `bc` BUILD, `bl` BLOOD, `tt` TRIAL TIME, `rg` RINGS, `wv` WAVES, `so` SOULS, `tr` TROPHY, `sv` SURVIVOR, `at` ALEMBIC TIME, `cf` CRYSTAL FIND, `dragnet`; **`kc` KILL CAP** (limit zabójstw C3, stat `kill_bonus_cap_s_per_min`; tylko jako `extra` ŁAŃCUCHA), **`rc` RANSOM CAP** (limit Okupu C6, stat `ransom_cap`) | D145, D150 |
| Węzły D145 | `hook_rc_3` RANSOM CHAIN / ŁAŃCUCH OKUPU (`ransom_cap` +0,25, `extra` `kill_bonus_cap_s_per_min` +15, 40 s), `spring_bc_6` LEVER VII / DŹWIGNIA VII (BUILD −5 s) | D150; opis `NODE_HOOK_RC_3_DESC` (`{v}`, `{x0}`) |
| `extra` / `extra_totals` | `MachineNodeDef.extra [{stat, op, value}]`; `total_preview.extra_totals`, `upgrade_installed.extra_totals` | drugi wiersz TOTAL w NodeCard (`UI_UT_SHORT_*`) |
| `stat:<id>` w `TextFmt` | argument opisu = bieżąca wartość statu (np. `COUNTER_RANSOM_DESC` `{cap}` = `stat:ransom_cap`) | Q-196 |
| Źródło efektu | `node:<id>` (nie `upgrade:`) | typ `upgrade_stat_mod` → `stat_mod` |
| Akcje / zdarzenia M10 | `open_upgrade_tree`, `buy_upgrade {node}` (kind `upgrade`), `close_screen`; `upgrade_installed`, `upgrade_tree_reset`, `cycle_doubled`, `rings_changed`; `wave_fell` + `dragnet: bool`, `wave: int` | źródło waluty `double`; strumień `Rng` `upgrade` (DOUBLE); pauza `upgrade_tree` |
| Staty M10 | `double_cycle_chance_pct`, `build_cost_sand_add_s`, `machine_cycle_mult_trial`, `alembic_time_mult`, `crystal_find_mult`, `wave_size_every_nth`, `rings_start`; `machine_cycle_mult` min 0,25; `ransom_cap` max 0,40 (D151) | `stats.json` |
| Efekty M10 | `upgrade_stat_mod`, `cycle_double` | `effects_catalog.json` |
| Teksty | `NODE_<ID>_NAME` ×71, `STAT_<KOD>_NAME/_DESC`, `UI_UT_SHORT_*`, `ACTION_OPEN_UPGRADE_TREE`, `ACTION_BUY_UPGRADE` (INSTALL), `TUT_FIRST_UPGRADE_TREE/_INSTALLED/_KEYSTONE` | |
| Ikony i taśmy | `icon_cog_<ikona toru>` (21 + `icon_cog_tally` zapas), `cog_gear_{normal,notable,keystone}_spin[_rev]`, `cog_hub_spin`, `cog_install_flash[_notable/_keystone]`; rura `sand_flow.gdshader`, `mono_locked.gdshader` | placeholdery do końca MVP (D155) |
| Czcionka cyfr | `BTBodyDigits.ttf` (cyfry Silkscreen w `hd-body`) | D154 |
| Boty / metryki M10 | `BotBase.DEFAULT_UPGRADES`, `upgrade_policy` (`nodes`, `branches`, `reserve_s`, `spend_pct`); w toku Q-199: `rings_gate`, `path_whole`; metryki `upgrade_*`, `dragnet_waves_n`, `kill_cap_final`, `lever7_bought`, `sand_net_rate_{60,180}s_active`, `ring_max_used`, `chute_full_n` | `sim/KATALOG.md` „Drzewko Maszyny” |
| Dźwignie `--override` | `upgrade_tree.cost_base`, `cost_growth`, `keystone_requires`, `notable_cost`, `keystone_cost`, `price_mode`, `upgrade_nodes/<id>.value`, `chute.dragnet_wave_mult`, `counter.ransom_prices` | |
| ROBOCZE M10 (D156) | `price_mult_all` nie podnosi cen węzłów; status węzłów `ready` | |

## 22. Pojęcia i identyfikatory z M11 (kanon = kod + `mechaniki/API.md` §2.6, §3.z, §4.9 + `mechaniki/12_postacie.md`, `16_wybor_paktu.md`, `perki/postacie.md`)

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| Postacie (PL / EN / id) | Skazaniec / THE CONDEMNED `condemned`; Rzeźnik / THE BUTCHER `butcher`; Pokutnik / THE PENITENT `penitent`; Hazardzista / THE GAMBLER `gambler`; Zegarmistrz / THE CLOCKMAKER `clockmaker` | `CharacterDef` (`data/characters/*.tres`, `_validate()`: niestartowa = dokładnie 1 `boon` i 1 `bane`), `CharacterSystem` (`RefCounted`, bez stanu); efekty ze źródłem `character:<id>`; liczby w `balance.json → characters.*` |
| Maszyny startowe | Skazaniec, Hazardzista, Zegarmistrz `key_chest`; Rzeźnik `sand_cage`; Pokutnik `glass_walk` | schemat startowy = Maszyna postaci (D162); `CharacterSystem.start_machine(id)`, `SchematicSystem.start_machine_id()` |
| Plusy / minusy (BOON / BANE) | Rzeźnik: Maszyny Wyroku −15% kosztu budowy / Pokuty +15%; Pokutnik: Pokuta −15% / Wyrok +15% (budowa sztuk, nie schematy); Hazardzista: plus `survivor_chance_add` (+pkt szansy na Ocalonego) / minus `sand_rate_mult` 1,05 (piasek szybciej); Zegarmistrz: Kat na start (`start_with_helper`) / `helper_upkeep_mult_executioner` ×3 (D158) | `balance.json → characters` (`butcher_verdict_cost`, `penitent_penance_cost`, `penitent_verdict_cost`, `clockmaker_upkeep_mult`, …); dokładne liczby: `perki/postacie.md` |
| Stat | `helper_upkeep_mult_executioner` (owner `helper`, max 3,0 – razem z Kajdanami „Głuchy Kat” clamp 3); `manual_action_time_mult` (0,5–2,0, **nieużywany**, zawsze 1,0 – dźwignia po D158) | `stats.json`; stary minus ×1,2 wycofany |
| Pomocnik z postaci | `HelperSystem.ORIGIN_CHARACTER` (`origin: character`) | Kat Zegarmistrza; `helper_added.origin = character` |
| Odblokowanie | `unlock {mode: any|all, goals[]}`; rodzaje celów `lives_played`, `recruited_total`, `best_life_s`, `best_years`; `characters.unlock.*` (m.in. `penitent_lives` 6, `clockmaker_lives` 12) | `ANY ONE OF` przy `any` z 2 celami; „nawróceni” = `helper_recruited` (D161 c) |
| Meta | `Meta.characters_unlocked`, `Meta.last_character`, `Meta.pact_circle`, `Meta.character_goals {recruited_total, lives_by_character}`, `Meta.best_life_s`, `Meta.active_pact` | Meta schemat 5 → 6 (migracja) |
| Akcje `GameAPI` | `next_life` (BEGIN LIFE z przepływem: Pakt / wybór postaci / od razu życie), `begin_life {character}`, `continue_unlock`, `play_as {character}`, `pact_choose {pact}` (`""` = `NO PACT`) | stany `GameAPI.between_screen` ∈ `character_unlock`, `life_summary`, `scar_tree`, `pact_choice`, `character_select`; wybór postaci/Paktu tylko przez `decide` |
| Zdarzenia | `character_unlocked {character, life, mode, goals, unlocked}`, `character_selected {character, source, locked}`, `pact_chosen {pact, circle, carved, auto}`; `life_started.character` / `.character_effects` / `.start_machine` / `.pacts`; `summary.character` | `machine_cycle_started.manual_mult` (zawsze 1,0) |
| Snapshot | `snapshot.start_flow {selected, carved_pacts, circle, unlocks_pending}`, `snapshot.characters[]` (teksty, `boon_args`, `goals`, `mode`, `new`, `unlocked`, `order`, `portrait_id`, `silhouette_id`, `background_id`, `thumb_id`, `boon_icon`, `bane_icon`), `snapshot.run.schematics.nodes[].start` | `API.md` §4.9, §4.1 |
| Ekrany | `character_select` (`ScreenCharacterSelect`), `character_unlock` (`ScreenCharacterUnlock`), `pact_choice` (`ScreenPactChoice`); komponenty `BoonCard` (BOON / BANE), `UnlockGoalRow`, `PactCard` | `scenes/screens/character_select/`, `character_unlock/`, `pact_choice/`; przepływ `FLOW_SCREENS` w `main.gd` |
| Assety | `char_<id>`, `char_<id>_reduced`, `char_<id>_locked`, `bg_char_<id>`, `thumb_char_<id>(_locked)` (40×40 ×1), `icon_boon_<id>`, `icon_bane_<id>` (+ `icon_bane_clockmaker_reduced`), `pact_seal_<id>`, `icon_pact_seal_mark` | szkice: `sketch: true`, status `placeholder` (Q-207 – harness nie zna `sketch`) |
| Animacje | `char_<id>_unlock_enter[_reduced]` ×5 (7 kl. · 12 fps, hit 6), `pact_seal_<id>_stamp[_reduced]` ×3 (6 kl. · 12 fps, hit 2) | hook `PactCard.play_stamp()`; `UiAssets.blood_variant` |
| Teksty | `CHAR_<ID>_NAME/MOTTO/STYLE/BOON/BANE/LOCKED_HINT`, `PACT_SAY_PACT_OF_HOURS/_OF_FLESH/_OF_THE_FLOCK`, `PACT_SAY_NONE`, `UI_ANY_ONE_OF`, `GOAL_LIVES_FMT`, `FIRST_CHARACTER_SELECT` (tekst w pasku, bez demona), `PERK_PACT_*_GIVES/_PRICE` (Q-206 otwarte) | liczby w tekstach tylko przez `boon_args` / `bane_args` (F9) |
| Boty / metryki M11 | runner `--character=<id> --allow-locked`, `--circle=n`; `params.pact` (`none`/`first`/`<id>`); `BotBase.between_step()`; `use_start_machine` w `bot_strategy.gd`; metryki `unlock_life_index`, `character_pick_share`, `clockmaker_helper_share`, `blood_zero_life`, `first_schematic_buy` | `params.character_patch` → M13 (Q-213, D165) |
| Dźwignie `--override` | `characters.*` (`butcher_verdict_cost`, `penitent_penance_cost`, `penitent_verdict_cost`, `clockmaker_upkeep_mult`, `unlock.*`), `schematics.cost.tier1.currency` | |
| ROBOCZE M11 | D157…D165 (Skrzynia 0, minus ×3, `any` 6/12, D161 b–j) | `balans/LOG.md` |

## 23. Pojęcia i identyfikatory z M12 (kanon = kod + `mechaniki/API.md` §2.7, §3.m12, §4.10 + `mechaniki/ustawienia_i_zapis.md`, `14_samouczki.md` §10, `grafika/dzwiek.md`, `grafika/ekrany/menu.md`)

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| Stan menu | `GameAPI` stan `&"menu"` (`snapshot().menu`, pauza `menu` przez `Hourglass.push_pause`) | `open_menu` w życiu, `main_menu` zapisuje i wraca do menu głównego |
| Akcje menu (`kind: menu`) | `open_menu`, `resume`, `main_menu` (`why_disabled decision_open`), `quit`, `continue_run` (`preview` nagłówek zapisu), `select_circle {circle}`, `skip_tutorial`, `reset_tutorial` | pomijane przez `BotBase.legal()`; teksty `ACTION_*`, `WHY_NO_RUN`, `WHY_RUN_IN_PROGRESS`, `WHY_DECISION_OPEN`, `WHY_TUTORIAL_OFF`; `next_life` = BEGIN (przy zapisanym życiu okno ABANDON) |
| Zdarzenia samouczka | `tutorial_shown {life, seen, priority, skippable}`, `tutorial_hint {flag, target, ttl_s}`, `tutorial_queued`, `tutorial_dropped {reason}`, `tutorial_reset` | priorytety 20/15/10, kolejka `tutorial.queue_max` 3 / `queue_ttl_s` 30; `snapshot.run.tutorial`; cele podświetleń w grupach `hint_<id>`; `TutorialHint` (Overlay `main.tscn`), `hint_pulse` w kodzie (D171) |
| Zdarzenia zapisu i menu | `run_saved`, `run_loaded`, `run_cleared {abandoned}`, `run_suspended`, `menu_opened`, `menu_closed`, `circle_selected {circle, unlocked}`, `quit_requested`, `screen_changed` (emituje `ScreenRouter`), `settings_changed {key, value}` | po `run_loaded` NIE pada `life_started`; Piwnica odświeża się ze `snapshot()` |
| Zapis życia w toku | `user://run.json` (obok `user://save.json`), klasa `SaveCodec`, `Save.run_to_dict()`, `Save.has_run()`, `Save.clear_run()`, `Save.run_path`, `GameAPI.suspend()` / `resume_from_save(d)` | D29; `balance.json → save` (`autosave_every_s` 60, `resume_greeting`); testy izolowane od `user://` (`tests/run.gd`, `test_user_isolation`) |
| Klucze `Settings` M12 | `tutorial_skip`, `content_warning_seen`, `intro_seen`, `window_size` (`1280x720`/`1600x900`/`1920x1080`), `vsync`, `volume_voice`, `circle` | wcześniej: `reduce_motion`, `screen_shake`, `locale`, `fullscreen`, `scale_mode`, `volume_master/music/sfx`; zmiana tylko przez `Settings.set_value` |
| Klasy M12 | `SaveCodec` (kodek zapisu), `GameMenu` (logika menu/pauzy), `AudioHub` (węzeł `Main/Audio`), `ScreenFX` (węzeł `Main/ScreenFX`; wstrząs ≤ 2 px, hit-stop wizualny), `MenuBits`, `TutorialHint`, `CreditsScreen` | `AudioHub`/`ScreenFX` to węzły, nie autoloady (D167); `ScreenFX.instance.target`, grupa `hit_stop` |
| Ekrany menu | `content_warning`, `intro`, `main_menu`, `pause_menu`, `settings`, `credits` (`scenes/screens/menu/*.tscn`, `main.gd → MENU_SCREENS`) | brak sceny = krok pomijany; ustawienia GAME / VIDEO / AUDIO / CONTROLS |
| Dźwięk | `data/audio.json` (60 id: `tick`, `alarm_enter`, `alarm_loop`, `machine_<id>_work` ×12, `card_r4`–`card_r7`, `demon_blip_low/mid/high`, `ui_click/hover/back`…; `loop_triggers`), `assets/sfx/<id>.wav`, pętle `assets/music/{menu,cellar,backroom,summary}_loop.ogg`, szyny `Master/Music/SFX/Voice` | status `placeholder` → `ok` po odsłuchu autora; `balance.json → audio` (`pool_size` 16, `throttle_ms` 50); `AudioHub.play_sound(id)`, `play_music(id)`, `music_for(screen)`; tylko prezentacja, logika gry tego nie czyta |
| Intro | `data/intro.json` → `DB.intro`, `INTRO_PACT/_HOURGLASS/_CELLAR/_YEARS/_SCARS`, `intro_*` (+ `intro_cellar_reduced`) | D169; `intro_seen`; NEXT / SKIP |
| Credits | `data/credits.json` (**nie istnieje**, Q-236), `CreditsScreen` | fonty dopisuje skrypt (licencje OFL `assets/fonts/OFL_*.txt`) |
| Font PL | **BT Silkscreen PL** (`assets/fonts/BTSilkscreenPL.ttf`, generator `art/fonts/gen_silkscreen_pl.py`) | D170; wygląd niedokończony (Q-230) |
| Animacje menu | `menu_bulb_flicker` (6 żarówek razem), `menu_hourglass_idle` | `assets/anim/menu/menu.tres`; D171 |
| Dane M12 w `balance.json` | `tutorial.queue_max`, `queue_ttl_s`, `immediate_priority`, `blip_chars_per_s` 33; `save.*`; `audio.*`; `ui.shake_max_px` 2, `shake_frames` 6, `fx_triggers` | ROBOCZE (D172) |
| Boty / metryki M12 | `tutorial_flags_seen` (tools/sim/metrics.py); `tutorial_lost_share` proponowana (Q-225); bot `nowicjusz` **niewykonany** (Q-134, D174 → M13) | `sim/KATALOG.md` bez zmian w M12 |
| ROBOCZE M12 | D166…D172 | tabela w `STAN.md` |

## 24. Pojęcia i identyfikatory z wdrożenia v3 (kanon = kod + `mechaniki/API.md` §2.3, §2.4, §4.6, §4.7, §4.11)

| Pojęcie | Identyfikator | Uwagi |
| --- | --- | --- |
| Rozerwij Kopertę | akcja `tear_envelope`, klucz `ACTION_TEAR_ENVELOPE`, stan sesji `closed` (`phase: closed`) | D179, Q-240; potem `reveal`; `balance.json → envelopes.open_sealed` (false = przebieg M8) |
| Koperta położona | zdarzenie `envelope_placed {envelope, pick, count, free}` | przy zakupie; `envelope_torn` przy `tear_envelope` |
| Faza demona | `run.demon_phase` (1–3), `balance.json → demon.phase_by_stage`, `demon.phase_threshold` | z etapu Niepokoju; taśmy `_p2`, `_p3` |
| Panel Piwnicy | `run.cellar_panel` (BUILD/SCHEMATICS/HELPERS/DEMON/ENVELOPES/PERK TREE, `BACKROOM n`, `NEXT WAVE`), klasa `CellarPanel` | Piwnica J4 |
| Koniec gry v3 | `run.years_state.end` (`stage_reached`, `stage_pcts_next`, `worn_cards`, `final_cards`), akcja `continue_end`; ekran THE CIRCLE IS CLOSED | D196: planszę Kręgu pilnuje UI (`API.md` §4.7) |
| Wybór Kręgu | `menu.circles`, akcja `select_circle`, START = `next_life` | |
| Przejścia v3 | `TransitionLayer` (`scripts/ui/transition_layer.gd`), animacje `sand`/`ink`/`veil`/`hourglass`, `hit_frame` | Animator A4 |
| Oferta schematu | `run.schematics.offer.ttl_s` | pasek = `left_s / ttl_s` |
| Grafika v3 | manifest `data/assets.json` (`filter: "linear"`, `display_scale`), `UiAssets`, generatory `art/v3/gen_*.py`, `tools/art/anim_v3.py` | D175, D176 |

## 25. Pojęcia z przeglądu 13.11.2026 (kanon = `docs/DECYZJE.md` D204–D217; id w kodzie ROBOCZE do potwierdzenia przez wykonawcę w `mechaniki/API.md`)

| PL | EN | W kodzie | Uwagi |
| --- | --- | --- | --- |
| **Danina** (żądanie demona) | TRIBUTE | ROBOCZE: `demon_tribute` (pozycja Lady `counter.tribute` usunięta – D223; wykonawca może zmienić na `tribute`) | D214: cyklicznie demon żąda Krwi albo Dusz; zapowiedź `TRIBUTE IN 0:10`, przyciski `PAY · n` (Krew / Dusze), pasek odliczania `alarm`; spłata → Lata + nastrój w górę, brak → utrata piasku + nastrój w dół; liczby zatwierdzone przez autora, nadal ROBOCZE (D225): co 90 s (−5 s/10 lat, min 60 s), 10 s zapowiedzi + 15 s decyzji, kwota 30 s dochodu (min 25 Krwi / 15 Dusz), Dusze 0,6×, spłata +2 lata, brak −0:20 / −0:40 |
| Straceni | LOST `−N` | `chute.lost`, `wave_lost` (ROBOCZE) | zob. §3 |
| Kucie pierścienia | FORGE A RING (ROBOCZE napis) | ROBOCZE: `forge_ring` (akcja Lady), efekt `ring_forged` w Piwnicy (iskry) | D207; zastępuje `RING n` na ścianie |
| Widok szczegółów Maszyny | MACHINE DETAIL | ROBOCZE: `machine_detail` (ekran/panel), akcja otwarcia po podwójnym kliku | D208; zastępuje `MachinePopup` (D187); układ – Q40 |
| Przytrzymanie (zakup perka) | HOLD TO ENGRAVE (ROBOCZE) | ROBOCZE: `hold_ms` 600 w `balance.json`; akcja `buy_perk` bez zmian | D209; krótki klik nic nie kupuje |
| Korytarz krwi | BLOOD CORRIDOR | ROBOCZE: `scar_corridor` (UI, `ScarLine` do zastąpienia) | D210; czerwony (odblokowany) / srebrny (nie) |
| Tabliczka (przycisk) | IRON PLAQUE BUTTON | ROBOCZE: komponent `PlaqueButton` (nie mylić z `Plaque` / `PlaqueJ4` – tablica nad polem) | Z15; stany zwykły / najechany / wciśnięty / nieaktywny |
| `NEW LIFE`, `CONTINUE`, `SCAR TREE` (D233: przycisk wejścia na Drzewo Blizn z menu; tekst wyśrodkowany w tabliczce – D234) | NEW LIFE, CONTINUE, SCAR TREE | akcje menu: `begin_life` / `continue` (bez zmian), napisy `MENU_NEW_LIFE`, `MENU_CONTINUE` (ROBOCZE) | D211; stan zapisu w drugiej linii: `LIFE n · <postać> · m:ss · n YEARS` |
| Zegar (suwak) | CLOCK | ROBOCZE: `Settings.volume_clock` | Z18; tykanie tylko w ostatnich 30 s piasku |
| Pozycja Lady `+1 SLOT` | +1 SLOT | ROBOCZE: `counter.slot` / `counter_slot` (ikona) | D243; miejsce na Maszynę za Krew, cena rosnąca, do 15 miejsc |
| Pomocnicy bez limitu | – | ROBOCZE: `helper_slots_start` przestaje być limitem | D242; hamulec: cena najmu + utrzymanie |
| Środkowy tor drzewka (wymaga obu bocznych) | – | ROBOCZE: `MachineNodeDef.requires_all` | D241; rury jednokierunkowe bok → środek |
| Perki specjalne (propozycja 14.11) | APPRENTICE / UCZEŃ, SMALL BELL / DZWONEK, RUNAWAY WHEEL / ZERWANE KOŁO, STOLEN HOUR / UKRADZIONA GODZINA, NEW SEAT / NOWE STANOWISKO, FIRST CAST / PIERWSZY ODLEW, BLOOD TITHE WAVE / KRWAWA DZIESIĘCINA, LEAKING VEIN / SĄCZĄCA SIĘ ŻYŁA, DEAD WEIGHT / MARTWY CIĘŻAR, WIDE LAMP / SZEROKA LAMPA, RED LAMP / CZERWONA LAMPA, PALE LAMP / BLADA LAMPA, HANGMAN'S CLOCK / ZEGAR WISIELCA, SPARE HOOK / DODATKOWY HAK, EXTRA PEW / DODATKOWA ŁAWA, HOOK RACK / WIESZAK; NOTABLE: BLOOD PRESS / PRASA KRWI (`spring_notable`), TEMPERING ANVIL / KOWADŁO (`drive_notable`) | węzły `data/upgrade_nodes/` (id bez zmian, treść nowa); **EXTRA STOOL / STOŁEK wypada (D240)**; Blizny: BLOOD HOURGLASS, RED CROWD, FIRST HIRE FREE, HEAVY HAND, CHALK RITE, RED FIRST, SALVAGE RIGHT | teksty `NODE_*` / `PERK_*` – Projektant; pełna tabela: `perki/propozycja_2026-11-14_perki_specjalne.md` |
| Pozycje Lady z propozycji | BLOOD PRESS (`press`), BLOODLETTING / UPUST (`bloodletting`), TEMPER / HARTOWANIE (`temper`), SOUL LANTERN / LATARNIA (`lantern`) | ROBOCZE: `data/counter_items.json`; `press` i `temper` odblokowane węzłami NOTABLE | D240; **`spare_stool` i `blood_for_years` odrzucone** |

## 26. Pojęcia z samouczka modalnego (D250; kanon = `mechaniki/API.md` §2.7, §3.m12, `14_samouczki.md` §11)

| PL | EN | W kodzie | Uwagi |
| --- | --- | --- | --- |
| Samouczek modalny (okno demona) | MODAL TUTORIAL | klasa `TutorialModal` (`scripts/ui/tutorial_modal.gd`, `Main/TutorialModal`), `TutorialSystem.modal_enabled` | D250; teksty tylko PL (ten sam w `en` i `pl`) – wyjątek od „na ekranie po angielsku” |
| Krok samouczka | TUTORIAL STEP | pole `steps: [{key, hint_target}]` w `data/tutorial.json`; sygnał `tutorial_step`, `tutorial_closed` | DALEJ / ROZUMIEM (ostatni krok); Enter/Spacja |
| Dalej | NEXT | akcja `tutorial_next` (kind `tutorial`) | jedyne przejście między krokami |
| Pauza samouczka | – | pauza `tutorial_modal` (`Hourglass.push_pause`), `why tutorial_modal` | piasek stoi; flaga przy zamknięciu |
| Odczyt aktywnego okna | – | `GameAPI.tutorial_active()` | |
| Flaga INTRO | – | `INTRO` (zastępuje `FIRST_SAND`) | 14 kroków na starcie pierwszego życia |
| Flagi pomieszczeń / kart / innych | – | `FIRST_ROOM_*` (build, choir, alembic, hooks, scrapyard, envelope, hand, shackles, demon_scene), `FIRST_CARD_*` (time, parts, crystal, currency, boon, years, summon, pact), `FIRST_TRIBUTE`, `FIRST_CHARACTER_UNLOCK` | raz na grę |
| Tryb samouczka w runnerze | – | `--tutorial=skip\|modal\|legacy` (domyślnie `skip`) | Q-303 |
| Lata w HUD | YEARS | wyświetlane `lata/Próg` (np. 10/100) | D250 |

## 27. Pojęcia z serii „waluta 15.11” (D255–D258; id w kodzie ROBOCZE do potwierdzenia przez Mechanika w `mechaniki/API.md`, Q-315)

| PL | EN | W kodzie | Uwagi |
| --- | --- | --- | --- |
| Cena węzła w Krwi / Duszach | PRICE BLOOD / SOULS | `MachineNodeDef.cost_blood`, `cost_souls`; `upgrade_tree.price_mode = currency` | D255; piasek tylko `cost_sand_s` (dopłata NOTABLE 15 s, KEYSTONE 45 s) |
| Waluta gałęzi | – | `upgrade_tree.currency_by_branch` (`drive`/`floor` → `blood`, `spring`/`hook` → `souls`) | D255 |
| Powody odrzucenia zakupu węzła | – | `need_blood`, `need_souls`, `need_sand` | `GameAPI.decide` |
| Fiolka Godziny (T1) | HOUR VIAL | pozycja Lady `hour_vial` | 100 Krwi ×1,5, +0:30, 6×; ikona `icon_item_hour_vial` |
| Knot Duszy (T2) | SOUL WICK | pozycja Lady `soul_wick` | 60 Dusz ×1,5, +0:30, 6×; ikona `icon_item_soul_wick` |
| Nadpłata Daniny (T3) | OVERPAY (`PAY ×2`) | `pay_tribute {overpay: true}`, `TributeSystem.pay(overpay)` | 2× kwota, +0:10, 6× |
| Godzina na Kredyt (T4) | HOUR ON CREDIT | pozycja Lady `credit_hour`; stat `tribute_amount_mult` | +1:00, następne 2 Daniny +50%, 2× |
| Hymn Chóru (T5) | CHOIR HYMN | `extra` węzła SURVIVOR k=3 (FLOOR); zdarzenie `survivor_to_choir`; `charges` | +0:15 za Ocalonego w Chórze, 10× |
| Długa Noc (T6) | LONG NIGHT | karta `pact` Czerwonej Koperty; ikona `icon_card_long_night` | +3:00, kara 2 Daniny +50%, 1× na życie |
| Klepsydra z Popiołu (T7) | ASH HOURGLASS | perk Drzewa Blizn (gałąź `victims`); zdarzenie `trophy_burned` | +0:10 za spalone Trofeum, 5×; 35. perk Blizn |
| Dług Daniny | – | pasek w HUD (Kredyt, Długa Noc) | „następne 2 Daniny +50%” |
| Teksty cen drzewka | – | `UPG_PRICE_BLOOD`, `UPG_PRICE_SOULS`, `UPG_PRICE_SAND` | Projektant |

## 28. Pojęcia z drzewka w runie v2 (D269; id w kodzie ROBOCZE do potwierdzenia przez Mechanika, Q-329)

| PL | EN | W kodzie | Uwagi |
| --- | --- | --- | --- |
| Węzeł płaski / warunkowy / z wadą | FLAT / CONDITIONAL / FLAWED NODE | pole `style` = `flat` / `cond` / `flaw` | koło / sześciokąt / kwadrat z pęknięciem; NOTABLE i KEYSTONE osobno |
| Węzeł warunkowy | CONDITIONAL NODE | efekt `cond_stat_mod` `{stat, op, value, cond}`; zdarzenie `node_condition_changed {node, active}`; `run.upgrades.nodes[].active`/`.counter` | warunki: `rings_waiting_min`, `rings_free_min`, `streak_min`, `choir_min`, `choir_not_full`, `sand_below_s`, `hooks_occupied_min`; żeton stanu w Piwnicy |
| Tor drzewka | LANE | id `<gałąź>_<kod toru>_<k>`; kody `bs` `tm` `hp` `wv` `sz` `dr` `bl` `so` `pr` `ch` `hk` `sc` | BUDOWA I GNIAZDA, TEMPO, POMOCNICY, FALE, LICZBA OFIAR, LOSOWANIE, KREW, DUSZE I OCALENIE, PRÓBA, ALEMBIK I CHÓR, HAKI I PIEC, ZŁOMOWISKO I WARSZTAT |
| Waluta węzła | NODE CURRENCY | kolumna `cur` (zastępuje `upgrade_tree.currency_by_branch`) | kolor ramki płytki = waluta |
| Zator | THE JAM | `hook_keystone` | KEYSTONE HOOK; fale 50% rzadziej, +1 Potępionego; zastępuje Niewód |
| Zmiana Nocna | NIGHT SHIFT | `drive_keystone` | KEYSTONE DRIVE; poniżej 1:00 pomocnicy ×1,5, Maszyny −10% cyklu, utrzymanie ×1,25; zastępuje Żelazne Serce |
| Prasa Krwi (węzeł) | BLOOD PRESS | `spring_so_3` (NOTABLE) | odblokowuje Prasę w Ladzie (Krew → Dusze) +5% Dusz; jedyny NOTABLE (600 Krwi + 0:15) |
| Ciężka / Lekka Ręka | HEAVY / LIGHT HAND | `hook_dr_1`, `hook_dr_4`; staty `victim_weight_mult_<id>` | lustrzane węzły z wadą (miks ofiar) |
| Rytm Kata | EXECUTIONER'S RHYTHM | `drive_tm_2`; `helper_streak_speed_mult`, `helper_streak_n` | licznik zabójstw bez Ocalenia na Maszynie z Katem |

Nowe nazwy zakazane (SLOWNIK §11) bez zmian; numerowane węzły „X I–VI” (OLIWIARKA I–VI itd.) i Niewód / Żelazne Serce (jako KEYSTONE) nie obowiązują od D269.
