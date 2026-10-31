# Słownik: nazwa w grze ↔ identyfikator w kodzie

Właściciel: Kustosz. Nowe pojęcie najpierw trafia tutaj, potem do kodu i danych. Recenzent sprawdza, czy w kodzie nie ma nazw spoza słownika. Nazwy klas i autoloadów: `docs/PLAN_IMPLEMENTACJI.md` §1.

## Zasoby i waluty

| W grze (PL) | W kodzie | Uwagi |
| --- | --- | --- |
| Klepsydra | `Hourglass` (autoload), `hourglass` | Upływ piasku, pauzy, alarm |
| Piasek | `sand` | Sekundy życia i waluta jednocześnie |
| Dusza / Dusze | `soul` / `souls` | Z zabitej ofiary |
| Krew | `blood` | Z zabitej ofiary, głównie na Koperty |
| Blizny | `scars` | Waluta meta (ROBOCZE, P-002) |
| Lata | `years` | Licznik misji 0/100 (ROBOCZE, P-004) |
| Balans / staty | `Balance` (`data/balance.tres`) | Rejestr statów modyfikowanych perkami |

## Pułapki i ofiary

| W grze (PL) | W kodzie | Uwagi |
| --- | --- | --- |
| Pułapka | `trap`, `TrapDef` | |
| Gniazdo | `nest` | Miejsce na pułapkę (`nest_id`) |
| Wyrok | `VERDICT` (`TrapDef.Kind`) | Zawsze śmierć |
| Próba | `TRIAL` | Szansa przetrwania |
| Ruletka | `ROULETTE` | Hazard |
| Odbicie | `backfire` | Ruletka zabiera piasek gracza; sygnał `Events.backfire(amount)` |
| Schemat | `schematic`, `SchematicDef` | Przepis na pułapkę, trwały, poziomy 1–3 |
| Część | `part`, `PartDef` | Zużywa się przy budowie, rzadkość 1–5 |
| Trwałość | `durability` | Liczba użyć pułapki |
| Ofiara / Potępiony | `victim`, `VictimDef` | Twarz / maska / worek |
| Kolejka przy drzwiach | `queue` | DOOR QUEUE |
| Grzech | `sin`, `SinDef` | `greed`, `wrath`, `sloth`, `pride`, `envy`, `gluttony`, `lust` |
| Dopasowanie grzechu | `sin_match` | SIN MATCH |
| Ocalały | `survivor` | Ofiara, która przeżyła Próbę (`Run.survivors`) |
| Nawrócenie | `conversion` | Pasek do zostania pomocnikiem |
| Pomocnik | `helper`, `HelperDef` | |
| Kat | `EXECUTIONER`, `executioner` | |
| Spowiednik | `CONFESSOR`, `confessor` | |
| Mechanik (pomocnik / etap 4) | `MECHANIC`, `STAGE_REPAIR` | Naprawia pułapki (M6); perk odblokowujący: Rdzawy Mechanik |
| Nastrój Demona | `demon_mood` | `HUNGRY` ↔ `INTRIGUED`; `Run.demon_mood` (−1…+1), sygnał `demon_mood_changed`, klucz tekstu `DemonShop.mood_key` |
| Próba (ekran 08) | `trial`, `ResolveSystem.open_trial` / `close_trial` | Szansa: `trial_chance(nest_id)`; sygnały `trial_opened/closed`; pauza `&"trial"` |
| POMÓŻ / POGRĄŻ | `HELP` / `HINDER`, `trial_help` / `trial_hinder` | HELP za piasek (+szansa), HINDER za Krew (−szansa); napisy PL „POMÓŻ/POGRĄŻ” – D-020 |
| DOPASOWANIE (SIN MATCH) | `sin_match`, `is_sin_match`, `would_sin_match`, `Balance.sin_match_blood/_survival` | PL „DOPASOWANIE” – D-020 |
| Miejsca pomocników | `helper_slots` (`Balance`), `ConversionSystem.helper_capacity()` | „HELPERS x / n” |
| Wybór klasy | `class_choice`, `ConversionSystem.open_choice` / `choose_class` | Pauza `&"convert"`; sygnały `class_choice_opened/closed` |
| Plama krwi | `stain`, warstwa `Decals` | Zostaje do końca życia |
| SELL A SOUL / Sprzedaj duszę | `DemonShop.sell_soul()` | Dusza → piasek (`Balance.soul_price`); sygnał `soul_sold` |
| Zepsuta (pułapka) | `NestState.broken` | Trwałość 0; sygnał `trap_broken`; można rozebrać |
| Zwrot przy rozbiórce | `Balance.refund_ratio` | `TrapSystem.dismantle_refund()`; zaokrąglenie: P-020 |
| Gniazdo (id) | `nest_id` | Indeks gniazda w `Run.nest(nest_id)` |
| Nowe życie | `LifeSystem.start_new_life()` | Reset życia, emituje `Events.life_started` |

## Karty, hazard, meta

| W grze (PL) | W kodzie | Uwagi |
| --- | --- | --- |
| Koperta | `envelope`, `EnvelopeDef` | `grey`, `red`, `black`, `wax` (Lakowa, cena EVENT - bez zakupu) |
| System kopert | `EnvelopeSystem` (autoload, D-026) | Kupno, losowanie wg wag, ręka, `use_card`; pauza `&"envelope"` |
| Karta Losu | `fate_card`, `FateCardDef` | Typy: `TIME`, `PARTS`, `SCHEMATIC`, `VICTIM`, `CURSE`, `PACT`, `KEY`; rzadkość 1–7 |
| Efekt karty | `CardEffect` + podklasy | Katalog: `docs/mechaniki/EFEKTY.md` |
| Ręka | `Run.hand`, `hand_size` (`Balance`) | 3 sloty; nadmiar przepada do Kroniki |
| Kronika | `Meta.chronicle` | Rejestr kart, trwały (zapis w M5, D-024) |
| Pakt | `pact`, `Run.forced_trial_kills` | Efekt `NextTrialForceKill`: najbliższe Próby kończą się śmiercią |
| Lakowa Koperta | `wax` | Tylko zdarzenia; `EnvelopeDef` bez ekranu zakupu |
| Klątwa / Przekleństwo | `curse` | |
| Zakład o Próbę | `trial_bet` | `trial_bet_odds`, `place_trial_bet`, `Balance.trial_bet_edge` |
| Czarna Koperta | `black_envelope` | |
| Ostatnia Szansa | `last_chance` | Raz na życie przy alarmie; `Run.last_chance`, pole `last_chance_used` w `last_settlement`, przycisk `last_chance_button` |
| Gra z Demonem | `demon_game` | Oferta ~co 45 s, 15 s na decyzję, bez pauzy; dane `data/gamble/demon_game.tres` |
| Kość Demona | `demon_game` (tabela k6) | Wynik Gry z Demonem: PRZEKLEŃSTWO / ODBICIE / WYGRANA / LAKOWA |
| Bęben / Trzy Fiolki / Koło Demona | `drum` / `vials` / `wheel` (`data/traps/`, schematy `drum_1`, `vials_1`, `wheel_1`) | Pułapki `ROULETTE`; sprite `board/drum.png`, `trap_vials*.png`, `trap_wheel*.png` (placeholdery) |
| Przelosowanie (Czarna Koperta) | `black_redraws` (`Balance`), `Run.black_redraws_used`, `redraw_card()` | Perk `second_draw` +2 na życie (D-082) |
| Dane hazardu | `data/gamble/` (`wheel.tres`, `demon_game.tres`) | Własność Mechanika (tabele reguł) |
| System hazardu | `GambleSystem` (M7, PLAN §1) | Zakład, Czarna Koperta, Gra z Demonem, Ostatnia Szansa; szansa w UI = szansa w kodzie |
| Mechanizm zegarowy / Fiolka z trucizną | `clockwork` / `vial` (części, M7, D-068) | `data/parts/`; sprite `board/clockwork.png`, `board/vial.png` |
| Pokój Ofiary | `SacrificeSystem` (klasa statyczna, `scripts/systems/`), `data/sacrifice/*.tres` (`SacrificeDef`) | M8, D-084/D-085; w Kaplicy; `open_room()`/`close_room()`, pauza `&"sacrifice"`; sygnały `part_sacrificed`, `sacrifice_changed` |
| Części ciała (Pokój Ofiary) | `finger` (palec), `ear` (ucho), `eye` (oko), `hand` (dłoń) | `SacrificeDef`; kara = modyfikator `sacrifice:<id>` w `Run`, znika w nowym życiu |
| Okaleczony zysk | `maimed_profit` | Perk-odnoga pod `chapel_key` (D-086) |
| Odnoga perka | `PerkDef.requires_perk`, `LifeSystem.perk_extras(parent_id)` | Perk poza siatką 8×3 |
| Klucz z perka | `PerkDef.grants_keys` | `Meta.add_key` idempotentne; klucz też z karty `UnlockKey` |
| MASZ KLUCZ | `LifeSystem.PerkState.KEY_OWNED` | Kafelek perka klucza, gdy klucz jest z karty |
| Pomieszczenia (system) | `Rooms` (klasa statyczna), `Rooms.ROOMS`, `Rooms.is_unlocked(key_id)` | Zakładka POMIESZCZENIA; zdarzenie `Events.key_unlocked` |
| Między życiami | `between_lives` | Ekran po śmierci, sklep perków |
| Perk | `perk`, `PerkDef` | Gałęzie: `HOURGLASS`, `TRAPS`, `VICTIMS`, `HELPERS`, `ENVELOPES`, `GAMBLE`, `KEYS`, `AUTOMATION`; tier 1–3 |
| Klucz | `key` | Otwiera pomieszczenie |
| Życie | `life` | Jedna rozgrywka do wyczerpania piasku |
| Alarm | `alarm` | Poniżej `alarm_threshold` (30 s) |
| Pauza | `push_pause(reason)` / `pop_pause(reason)` | Stos powodów w `Hourglass` |
| Krew pełna / ograniczona | `Settings.blood_full` | |

## Automatyzacja i pomocnicy (M6)

| W grze (PL) | W kodzie | Uwagi |
| --- | --- | --- |
| Etapy automatyzacji 1-7 | `AutomationSystem.STAGE_MANUAL/_EXECUTIONER/_CONFESSOR/_REPAIR/_WORKSHOP/_BUILD/_QUEUE`, `is_stage_unlocked(stage)` | 1 Ręcznie, 2 Kat, 3 Spowiednik, 4 Mechanik, 5 Warsztat, 6 Konstruktor, 7 Kolejka; zdarzenie `automation_unlocked(stage)` |
| Konstruktor (etap 6) | `STAGE_BUILD`, flaga `automation_build`, cel w `Meta.auto_build` | Sam stawia wybrany schemat w pustym Gnieździe. **Nie mylić** z perkiem Kościany Murarz |
| Kościany Murarz (perk) | `bone_constructor` (`PerkDef`, AUTOMATION T2) | Perk, który odblokowuje etap Konstruktor. Id zostaje `bone_constructor` |
| Kolejka (etap 7) | `STAGE_QUEUE`, flaga `automation_queue` | Ofiary same do pasujących pułapek. **Nie mylić** z perkiem Szereg Skutych (`chain_queue`) ani z „Kolejką przy drzwiach” (`queue`) |
| Szereg Skutych (perk) | `chain_queue` (`PerkDef`, AUTOMATION T3) | Odblokowuje etap Kolejka |
| Rdzawy Mechanik (perk) | `rusted_mechanic` (AUTOMATION T1) | Odblokowuje etap 4 (`automation_repair`) |
| Gałąź AUTOMATYZACJA | `PerkDef.Branch.AUTOMATION` (= 7) | 8. gałąź drzewka (D-056) |
| Warsztat (etap 5) | `STAGE_WORKSHOP`, `automation_workshop`, `craft_part`, `time_to_craft()` | Części z Krwi; odblokowuje perk `workshop_key` (M8: klucz `workshop`) |
| Przełącznik Warsztatu | `set_workshop_enabled` / `is_workshop_enabled`, `Meta.workshop_enabled`, `Events.workshop_toggled` | D-060 |
| Zsyp demona | `chute_interval_s`, `chute_parts`, `PartDef.chute_weight`, `time_to_chute()`, `chute_chance(id)`, `Events.chute_dropped` | Nie etap; co 450 s część (ROBOCZE, D-052) |
| Naprawa | `TrapSystem.repair` / `repair_cost` / `can_repair`, `Events.trap_repaired` | Przycisk NAPRAW |
| Uderzenie pułapki | `Events.trap_hit(nest_id)` | Pod animacje (M9) |
| Nierównowaga | `HelperSystem.imbalance()`, `imbalance_threshold`, `Events.imbalance_changed` | Stany `bored` (znudzony: Dusze −25%) i `angry` (zły: Przekleństwa ×1,5); nie zmienia `demon_mood` (D-062) |
| Utrzymanie | `HelperDef.upkeep_type` / `upkeep_per_min`, `HelperSystem.total_upkeep()` | Kat 2 Krwi/min, Spowiednik 6 s piasku/min |
| Pomocnik stoi | stan `idle` (`helper_state_changed`) | Brak Krwi/piasku; `working` ⇄ `idle` (D-053) |
| Prowadzi Próbę | `NestState.led_by`, `ResolveSystem.is_trial_led(nest_id)` | Spowiednik prowadzi; piasek leci (D-051); napis „PIASEK LECI” |
| Akcja pomocnika | `Events.helper_acted(helper_id, action, nest_id)` | Podskok pomocnika na podłodze |
| Cel Konstruktora | `set_auto_build` / `auto_build_target` / `auto_build_changed` | Schemat per Gniazdo, zapis w `Meta` |

## Pomieszczenia

| W grze (PL) | W kodzie |
| --- | --- |
| Piwnica | `cellar` |
| Warsztat | `workshop` (klucz; etap 5 przez `Meta.has_key`, stat `automation_workshop` usunięty) |
| Kaplica | `chapel` (Pokój Ofiary) |
| Sala Prób | `trial_room` (klucz i pomieszczenie; wcześniej `trial_hall`) |
| Archiwum | `archive` (Kronika za kluczem) |

## Dźwięk, menu i samouczki (M9)

| W grze / w pracy (PL) | W kodzie / pliku | Uwagi |
| --- | --- | --- |
| Dźwięk i muzyka | `Audio` (autoload, `scripts/autoload/audio.gd`) | Mapa sygnał → SFX, stan → muzyka; `docs/mechaniki/audio.md` |
| Szyny audio | `AudioBuses` (`Master` / `Music` / `SFX`) | Tworzone w kodzie (D-097) |
| Mapa dźwięków | `AudioMap` (`data/audio/audio_map.tres`) | Id → plik, pętle, `gore_sfx` |
| Narzędzia audio | `tools/audio/` | Synth, SFX, muzyka; źródła JSON w `tools/audio/src/` |
| Przepływ gry | `GameFlow` (autoload) | Stany `menu`, `intro`, `life`, `between_lives`; `Events.flow_state_changed` |
| Menu pauzy | `GameFlow.open_pause_menu()` / `close_pause_menu()`, `Events.pause_menu_toggled` | Pauza `&"menu"`; Q-065 |
| Porzucenie życia | `LifeSystem.abandon_life()`, `Events.life_abandoned` | Wyjście do menu = życie przepada bez Blizn (D-092) |
| Samouczki | `TutorialSystem` (autoload), `TutorialDef` (`data/tutorials/`) | `docs/mechaniki/tutorial.md` |
| Dymek samouczka | `Events.tutorial_shown` / `tutorial_closed` | Pauza `&"tutorial"` (D-096) |
| Obejrzane samouczki | `Meta.tutorials_seen` | NOWA GRA zeruje (D-093) |
| Pomiń samouczki | `Meta.tutorials_skipped` | Ustawienie, przeżywa NOWĄ GRĘ |

## Grafika, animacje, promocja

| W grze / w pracy (PL) | W kodzie / pliku | Uwagi |
| --- | --- | --- |
| Wahadło HD | `trap_pendulum_hd` (`assets/sprites/traps/trap_pendulum_hd.png`, źródło `art/src/trap_pendulum_hd.json`) | 33×48, pivot 16,9, placeholder; P-015 |
| Wahadło – wersje gore | `trap_pendulum_hd_gore`, `trap_pendulum_hd_gore_reduced` | Do narysowania (Q-014) |
| Animacja wahadła | `pendulum_swing`, `pendulum_strike`, `pendulum_strike_reduced` | `assets/anim/pendulum/pendulum.tres`; `_reduced` = krew ograniczona |
| Kat HD | `char_executioner_hd` (`assets/sprites/characters/char_executioner_hd.png`, źródło `art/src/char_executioner_hd.json`) | 32×48, placeholder; D-009; system designu `executioner-hd.svg` |
| Spowiednik HD | `char_confessor_hd` (`assets/sprites/characters/char_confessor_hd.png`, źródło `art/src/char_confessor_hd.json`) | 32×48, księga czarno-czerwona (D-010), ognik `grace`; placeholder; `confessor-hd.svg` |
| Animacje Kata HD | `executioner_hd_idle`, `executioner_hd_execute` (hit_frame 5), `executioner_hd_execute_reduced` | `assets/anim/executioner_hd/executioner_hd.tres`; kadr 53×74; stare `executioner_*` zostają |
| Animacje Spowiednika HD | `confessor_hd_idle`, `confessor_hd_spare` (hit_frame 4) | `assets/anim/confessor_hd/confessor_hd.tres`; kadr 26×64 |
| Taśma animacji | `art/anim/<nazwa>/` | Klatki + opis (fps, pętla, `hit_frame`) |
| Klatka uderzenia | `hit_frame` | Q-009 |
| Zasób klatek | `SpriteFrames` | Wynik narzędzia `tools/art/anim.py` |
| System designu | `docs/grafika/DESIGN_SYSTEM.md`, `docs/grafika/ds_snapshot.json`, `tools/art/ds_sync.py` | Artefakt na claude.ai; Grafik (poza Animacjami) i Animator (Animacje) |
| Klip promo (draft) | `promo/clips/<data>_<slug>/` | Pion + poziom + 2 okładki + `opis.md`; narzędzie `tools/promo/promo.py`, resztę usuwa `clean`; nic nie jest publikowane |

## Paleta: nazwy gra ↔ system designu (D-008)

13 kolorów. W kodzie `Pal` (snake_case, `scripts/autoload/pal.gd`); w systemie designu myślniki i inne nazwy.

| W grze (`Pal`) | W systemie designu | Hex |
| --- | --- | --- |
| `void` | `void` | `#1b1a1d` |
| `void_2` | `void-2` | `#24232a` |
| `ash` | `panel` | `#353441` |
| `ash_light` | `ash-light` (potwierdzone przez Grafika 2026-10-23) | `#4b4a5a` |
| `bone` | `bone` | `#f3d8d8` |
| `bone_shade` | `bone-shade` | `#d8b5b5` |
| `sand` | `flesh` | `#b18b8b` |
| `flesh_dark` | `flesh-dark` | `#8a6a6c` |
| `alarm` | `alarm` | `#ef1a1a` |
| `blood` | `blood` | `#ac1717` |
| `scab` | `scab` | `#6e1719` |
| `grace` | `grace` | `#9ad37f` (tylko światło Spowiednika, litera G) |
| `grace_dark` | `grace-dark` | `#4f8a4c` (litera g) |

Tokeny tylko-systemowe, nie kolory sprite'ów: `wall-seam`, `pause-stripe`, `bulb-glow` (tło/UI systemu), `ink` (czarny twardy cień Theme, `#000`, już dozwolony).
Dokładne mapowanie pozostałych nazw potwierdza Grafik (`docs/grafika/DESIGN_SYSTEM.md`).
