# Drzewo Blizn – 35 perków globalnych (34 + Ash Hourglass, D256 T7) (na zawsze, za Blizny; po D2/D17 **4 węzły do wypełnienia – projektant perków zapisuje od razu do danych, D17b**)

> Kanon: `../DECYZJE.md` 2.10 (B1–B6), sekcja 3 (zamienniki), 2.16 (D1, D2, D6, D13, D13b, D17, D17b, D18, D19, D20). Źródło treści: `../zrodla/Perki_Drzewo_Blizn.md` (27.10, decyzje 25–27 z 28.10). **Efekty poniżej są przemapowane na aktualne mechaniki** (Zsyp zamiast kolejki, Chór zamiast Celi, Próby bez zakładów, rekrutacja zamiast Nawrócenia, Zaplecze zamiast Warsztatu-schematu). Treść perków robocza (Perki dec. 6, 22). Zasady składania efektów i rejestr statów: `00_zasady_projektowania_perkow.md`.

---

## 1. Zasady drzewa (B2–B3, Perki §1)

| Zasada | Ustalenie | W kodzie |
| --- | --- | --- |
| Waluta | Tylko Blizny; wydawane tylko między życiami | `Meta.scars` |
| Trwałość | Wyryty perk działa w każdym kolejnym życiu | `Meta.perks_owned` |
| Cena | **`(base_cost + n) × 1,03^n`**, n = liczba wyrytych perków, zaokrąglenie do 1 (D226, 14.11; zastępuje `base_cost + n` z M3 B3 i `base_cost × 1,15^n` z D215) – np. perk 16 przy 10 wyrytych: (16 + 10) × 1,344 = **35**. `base_cost` w danych bez zmian; wzór liczy kod (`ScarTreeSystem.price()`, parametry `scar_tree.*` w `balance.json` – Mechanik, Q-278). Cena **tylko w tooltipie** (D209) – ROBOCZE | `ScarTree.price_of(id)` |
| Reset | Całe drzewo naraz, **zawsze darmowy**, pełny zwrot | `ScarTree.reset_all()` |
| Kierunek | Gałąź = ścieżka I→II→III→IV; gałęzie można rozwijać równolegle | `requires` |
| Zbieg (6) | Między sąsiednimi gałęziami; wymaga III obu | `requires` (2 id) |
| Pakt (3) | Wymaga IV trzech sąsiednich gałęzi; ma **cenę** działającą zawsze | `price_effects` |
| Krąg V+ | Na początku gry (osobny ekran `ScreenPactChoice`, po menu, przed wyborem postaci – D13, D13b; `../mechaniki/16_wybor_paktu.md`) gracz wybiera **jeden aktywny Pakt** albo `NO PACT`; wybór obowiązuje **całą grę na tym Kręgu** (nie co życie); pozostałe Pakty (i ich ceny) nie działają, `NO PACT` zeruje wszystkie. Ekran pokazuje tylko wyryte Pakty (do 3) jako karty `PactCard`; przy 0 wyrytych jest pomijany. Poniżej Kręgu V działają wszystkie wyryte | `Meta.active_pact` (`&""` = brak), akcja `pact_choose(id\|null)`, sygnał `pact_chosen(id)` (L5, D13, D13b) |
| Druga Szansa | Szczyt: wymaga dowolnych 2 Paktów (`requires_any = 2`) | `last_chance_uses = 2` |
| Blizny w życiu | **Bardzo rzadko** (D6): losowo (nie zawsze, szansa 50% ROBOCZE – D6b) ze spalenia specjalnego Trofeum, czasem z Alembiku (wynik Onyks/Opal → +1 z szansą 50%, D6b). Tylko krótkie `+1` przy zdarzeniu, bez licznika w HUD; suma jako „Found in the cellar” (B4). Wzór Blizn za życie dobiera Analityk po M3 | `scar_found(amount, source)` |

Krąg gałęzi (sąsiedztwo, zgodnie z ruchem wskazówek od góry): **Klepsydra → Maszyny → Kreślarz → Ofiary → Pomocnicy → Hazard → (Klepsydra)**.

---

## 2. Katalog – 24 perki w gałęziach

Kolumny: Poz. (I–IV; III = mocny, ośmiokąt), nazwa EN (w grze), efekt (po przemapowaniu), cena bazowa w Bliznach, stat z rejestru, id (`perk.<id>`), tag ikony (`icon_perk_<id>`). „Wymaga” = poprzedni węzeł gałęzi (I nie wymaga nic – korzeń „Pierwsza Blizna” jest darmowy i wyryty od startu).

### 2.1 Klepsydra (`hourglass`) – czas · kolor `flesh`

| Poz. | Nazwa EN | Efekt | Blizny | Stat / efekt | id | Ikona |
| --- | --- | --- | --- | --- | --- | --- |
| I | **Sand Reserve** | Każde życie zaczyna się z +0:30 piasku | 8 | `add start_sand +30` | `sand_reserve` | `icon_perk_sand_reserve` |
| II | **Blood Hourglass** (D240) | Co 100 zdobytej Krwi dokłada 3 s piasku (limit zabójstw 0:15/min) | 12 | `add blood_to_sand_s 3` | `slow_grains` | `icon_perk_slow_grains` |
| III ★ | **Borrowed Minute** | Raz na życie: gdy piasek dojdzie do 0:00, dostajesz jeszcze 1:00 | 16 | `extra_life_minute_once` 60 (P M3; hak `LifeSystem.before_death`) | `borrowed_minute` | `icon_perk_borrowed_minute` |
| IV | **Deep Reserve** | +1:00 piasku na start (sumuje się z Sand Reserve: razem 4:30) | 24 | `add start_sand +60` | `deep_reserve` | `icon_perk_deep_reserve` |

Uwagi: Slow Grains **nie** liczy się do limitu Okupu/Cichego Piasku (`sand_slow_cap_pct` 15% dotyczy tylko zakupów w życiu). Borrowed Minute odpala się **przed** przyciskiem Ostatniej Szansy (za 12 lat) – najpierw darmowa minuta, dopiero przy drugim zerze Ostatnia Szansa.

### 2.2 Maszyny (`machines`) – budowa · kolor `ash-light`

| Poz. | Nazwa EN | Efekt | Blizny | Stat / efekt | id | Ikona |
| --- | --- | --- | --- | --- | --- | --- |
| I | **Fifth Slot** | 5 Gniazd na start zamiast 4 | 10 | `add slots_start +1` | `fifth_slot` | `icon_perk_fifth_slot` |
| II | **Scrap Stash** | 6 Złomu na start | 14 | `grant_on_life_start scrap 6` | `scrap_stash` | `icon_perk_scrap_stash` |
| III ★ | **Quartz Seed** | 1 Kwarc na start; tylko do Maszyn, nigdy do schematów | 16 | `grant_on_life_start crystal_quartz 1 [machines_only]` | `quartz_seed` | `icon_perk_quartz_seed` |
| IV | **Salvage Right** (D240) | Rozbiórka zwraca 50% zapłaconej Krwi i Dusz oraz +2 Złomu | 24 | `add salvage_currency_pct 0.5`; `add salvage_scrap 2` | `careful_hands` | `icon_perk_careful_hands` |

Uwagi: Kwarc z tagiem `machines_only` jest widoczny w zakładce `CRYSTALS` z pieczęcią i **nie pojawia się** na Stole kreślarskim jako płatność (S4). Careful Hands nie zwraca waluty ani kryształu (M5).

### 2.3 Kreślarz (`draftsman`) – schematy · kolor `bone-shade`

Zasada S5: perk nie odblokowuje schematu – skraca drogę do **zakupu** (cel → zakup).

| Poz. | Nazwa EN | Efekt (przemapowany) | Blizny | Stat / efekt | id | Ikona |
| --- | --- | --- | --- | --- | --- | --- |
| I | **Chalk Rite** (D240) | Pierwsza budowa Maszyny w życiu bez piasku | 10 | `add free_build_first 1` | `chalk_outline` | `icon_perk_chalk_outline` |
| II | **Torn Corner** | Cel tier II rodziny, którą grałeś najdłużej w poprzednim życiu, zaczyna z postępem 10/30 (D5b – cel tier II = 30; proporcja 1/3 zachowana, ROBOCZE); wymaga `chalk_outline` | 14 | `add schematic_goal_tier2_progress_add +10` (rodzina z `Meta.last_life_top_family`) | `torn_corner` | `icon_perk_torn_corner` |
| III ★ | **Remembered Drawing** | Cel tier II wybranej rodziny jest spełniony na start; zapłacić trzeba samemu | 16 | `set schematic_goal_tier2_met_family <family>` | `remembered_drawing` | `icon_perk_remembered_drawing` |
| IV | **Cheaper Ink** | −15% Krwi i Dusz przy zakupie schematów | 22 | `mult schematic_cost_currency_mult 0.85` | `cheaper_ink` | `icon_perk_cheaper_ink` |

Uwagi: Kept Sketch usunięty (D17 – łamał S5); gałąź Kreślarz ma 3 perki do czasu zamiennika (projektant perków wpisuje go od razu do danych – D17b). Rodzinę dla Remembered Drawing gracz wybiera w tooltipie przy wyryciu (3 przyciski `VERDICT · PENANCE · TRIAL`), zmiana możliwa przed każdym życiem w Drzewie Blizn (pas `FREE SPACE` na ekranie postaci nie jest już miejscem wyboru – D13). Perk działa też przy Maszynie startowej postaci (tooltip ostrzega, gdy nic nie daje). Cheaper Ink nie obniża piasku, Złomu ani kryształu.

### 2.4 Ofiary (`victims`) – kto spada Zsypem · kolor `blood`

| Poz. | Nazwa EN | Efekt (przemapowany) | Blizny | Stat / efekt | id | Ikona |
| --- | --- | --- | --- | --- | --- | --- |
| I | **Longer Queue** (PL: Dłuższy Zsyp) | +1 pierścień w ścianie (5 na start) – D17 | 8 | `add rings_start +1` | `longer_queue` | `icon_perk_longer_queue` |
| II | **Red Crowd** (D240) | Pierwszy skazaniec każdej fali jest Zatwardziały (Krew-only) | 14 | `add wave_lead_hardened 1` | `ripe_sinners` | `icon_perk_ripe_sinners` |
| III ★ | **Richer Damned** | Ofiary w masce i w worku dają +20% łupu | 16 | `mult valuation_mult_masked 1.2` | `richer_damned` | `icon_perk_richer_damned` |
| IV | **Pale Crowd** (D240) | Fale 15% szybsze i Skruszeni (Dusze-only) 2× częściej | 24 | `mult wave_interval_mult 0.85`; `mult victim_weight_mult_contrite 2` | `open_door` | `icon_perk_open_door` |
| III (bok) | **Ash Hourglass** (PL: Klepsydra z Popiołu; D256 T7, 15.11) | Każde Trofeum spalone w Piecu dolewa +0:10 piasku, 5 razy w życiu (≤ 0:50; poza capem zabójstw, D228). Wymaga Red Crowd, nie bramkuje Paktu | 16 | `add trophy_burn_bonus_sand_s 10`; `add trophy_burn_bonus_uses 5` | `ash_hourglass` | `icon_perk_turned_glass` (placeholder; docelowo `icon_perk_ash_hourglass`) |

Uwagi: Longer Queue nie zmienia ceny kolejnych pierścieni z Tłumu (pierścień = poziom Tłumu, cena następnego poziomu 40/80/160/320, liczy od liczby **dokupionych** – D28); od 14.11 pierścienie kuje się **tylko w Ladzie Demona** (D207/D220, napis `RING n` na ścianie znika) – Longer Queue to pierścień startowy, nie zakup, więc zostaje bez zmian. Sin Revealed usunięty (D17), zamiennik Ripe Sinners (D17b); od 14.11 grzechy usunięte z gry całkowicie (D206/D218) – żaden perk ich nie używał, nazwa Ripe Sinners („grzesznicy” = Potępieni) zostaje. Richer Damned: warianty `plain / mask / sack` (O7) muszą być w danych ofiary (`Damned.variant`), nie tylko w grafice; rozkład 40/30/30 `# ROBOCZE`. Open Door mnoży się z Tłumem/Sitem (O2).

### 2.5 Pomocnicy (`helpers`) – Kat i Spowiednik · kolor `grace`

| Poz. | Nazwa EN | Efekt (przemapowany) | Blizny | Stat / efekt | id | Ikona |
| --- | --- | --- | --- | --- | --- | --- |
| I | **First Hire Free** (D240) | Pierwszy najem pomocnika w życiu za 0 | 10 | `add hire_free_first 1` | `quick_recruit` | `icon_perk_quick_recruit` |
| II | **Heavy Hand** (D240) | Premie klasowe pomocników +60% | 14 | `mult helper_bonus_mult 1.6` | `steady_hand` | `icon_perk_steady_hand` |
| III ★ | **One Stays** | Jeden wybrany pomocnik przechodzi z tobą do następnego życia | 16 | `flag helper_carryover` → `Meta.carried_helper {class}` | `one_stays` | `icon_perk_one_stays` |
| IV | **Third Hand** (D242) | Każde życie zaczyna się ze Spowiednikiem przy pracy | 26 | `start_with_helper confessor` | `third_hand` | `icon_perk_third_hand` |

Uwagi: Quick Recruit składa się ze Szczerością (0.8 × 0.8 → wg wzoru 5.3: 1 − 0.2 − 0.2 = 0.6 → 0:09) i z Kapłanem w Chórze (0). One Stays: wybór na `ScreenLifeSummary` (lista pomocników z życia, przycisk `KEEP`); przeniesiony pomocnik stoi na starcie przy Maszynie startowej, nie zajmuje Ocalonego; nie można przenieść Szczególnego (P5). Najem na Ladzie (`hire_cost_mult`) perk **nie** obniża.

### 2.6 Hazard (`gamble`) – Koperty i Próby · kolor `bone`

| Poz. | Nazwa EN | Efekt (przemapowany) | Blizny | Stat / efekt | id | Ikona |
| --- | --- | --- | --- | --- | --- | --- |
| I | **Red First** (D240) | Pierwsza Koperta w życiu za darmo (zawartość ukryta) | 8 | `free_envelope 1` | `cheap_envelopes` | `icon_perk_cheap_envelopes` |
| II | **Deeper Pockets** (zastępuje Loaded Help – D18) | +1 slot Ręki (2 → 3) | 14 | `add hand_slots +1` | `deeper_pockets` | `icon_perk_deeper_pockets` |
| III ★ | **Free Reroll** | 1 darmowe przelosowanie Koperty na życie (przycisk `REROLL` na stole) | 16 | `add envelope_reroll_uses +1` | `free_reroll` | `icon_perk_free_reroll` |
| IV | **Wax Seal** | Pierwsza Czarna Koperta w życiu nie może przekląć | 24 | `flag black_first_safe` | `wax_seal` | `icon_perk_wax_seal` |

Uwagi: Cheap Envelopes nie dotyka Popielatej (Dusze) ani Czarnej (piasek) – E7. Loaded Help (pomoc w Próbie −25%) odwoływał się do wycofanych zakładów – **poza MVP** (D2, `POZA_MVP.md` P1); jego węzeł zajmuje Deeper Pockets (D18): Ręka 2 sloty domyślnie, max 3.

---

## 3. Zbiegi (6) – dwie sąsiednie gałęzie, wymagają III obu

| Nazwa EN | Gałęzie (wymaga) | Efekt (przemapowany) | Blizny | Stat / efekt | id | Ikona |
| --- | --- | --- | --- | --- | --- | --- |
| **Clockwork Heart** | Klepsydra + Maszyny (`borrowed_minute`, `quartz_seed`) | Każda zbudowana Maszyna oddaje 0:10 piasku | 28 | `trigger machine_built → instant sand +10` | `clockwork_heart` | `icon_perk_clockwork_heart` |
| **Master's Workshop** | Maszyny + Kreślarz (`quartz_seed`, `remembered_drawing`) | Złomowisko stoi zbudowane od startu; ulepszenia Zaplecza (miejsca Chóru, kotły, Haki) −30% `# ROBOCZE` (druga część) | 28 | `flag room_scrapyard_built_at_start`; `mult backroom_upgrade_price_mult 0.7` | `masters_workshop` | `icon_perk_masters_workshop` |
| **Chapel Key** (PL/EN: Pawn Ticket / Lombardowy Kwit; id bez zmian, D249) | Kreślarz + Ofiary (`remembered_drawing`, `richer_damned`) | Pierwsza część sprzedana w Lombardzie Ciała w życiu daje +50% piasku | 30 | `stat_mod sacrifice_first_sand_mult ×1,5` | `chapel_key` | `icon_perk_chapel_key` |
| **Mercy Ledger** | Ofiary + Pomocnicy (`richer_damned`, `one_stays`) | +10 pkt szansy na Ocalonego (Próby i Pokuta II+) | 28 | `add survivor_chance_add +10` | `mercy_ledger` | `icon_perk_mercy_ledger` |
| **Prayer Bones** (zamiennik Demon's Wager – D17b, M3) | Pomocnicy + Hazard (`one_stays`, `free_reroll`) | Próby: +10 pkt szansy na przeżycie (cap 95% nietykalny, bez zakładu) | 28 | `add trial_survive_add +10` | `prayer_bones` | `icon_perk_prayer_bones` |
| **Turned Glass** (zamiennik Double or Nothing – D17b, M3) | Hazard + Klepsydra (`free_reroll`, `borrowed_minute`) | Każda śmierć w Próbie daje 0:05 piasku, w limicie piasku za zabójstwa 0:15/min (P-026; zła waluta nie liczy się) | 28 | `trigger victim_died {trial, reason=""} → instant sand +5` | `turned_glass` | `icon_perk_turned_glass` |

Uwagi: Clockwork Heart liczy też Maszynę startową? **Nie** – tylko `machine_built` z Budowy (Maszyna startowa jest `placed_at_start`). Master's Workshop: Warsztat w nowym modelu to pomieszczenie za kluczem, nie budowla, więc stara „budowle Warsztatu −30%” nie ma czego obniżać; Złomowisko = `BUILD` 60 Krwi + 15 Dusz (Z3), perk oszczędza tyle. Chapel Key: perk siedzi w zbiegu Kreślarz+Ofiary, podczas gdy Kolejka v3 §8 mówi „Kaplica w gałęzi Klepsydry” – **obowiązuje drzewo** (D19), wzmianka w Kolejce nie obowiązuje („dokładne miejsca do ustalenia”). Chapel Key nie zużywa klucza; karta `KEY` przy wszystkim otwartym daje do wyboru +1 Gniazdo albo +1 rok (D1 – Klucz to wybór pomieszczenie / Gniazdo / rok). Demon's Wager i Double or Nothing – poza MVP (D2): w MVP nie ma żadnego zakładu. Zbieg wyryty od startu na makiecie (Clockwork Heart) to tylko podgląd.

---

## 4. Pakty (3) – trzy gałęzie, wymagają IV wszystkich; cena działa zawsze (od Kręgu V: tylko aktywny Pakt wybrany na `ScreenPactChoice` – D13b)

| Nazwa EN | Gałęzie (wymaga) | Efekt | Cena (zawsze) | Blizny | Stat / efekt | id | Ikona |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Pact of Hours** | Klepsydra + Maszyny + Kreślarz (`deep_reserve`, `careful_hands`, `cheaper_ink`) | Pierwsze zabójstwo każdej Maszyny zatrzymuje piasek na 15 s; cykle Maszyn −15% | Każde życie zaczyna się z 1:00 piasku mniej | 60 | `event_hook victim_killed{first_for_machine} → stop_sand_timed 15` (zatrzymanie, nie pauza – D54); `mult machine_cycle_mult 0.85`; cena: `add start_sand −60` | `pact_of_hours` | `icon_perk_pact_of_hours` |
| **Pact of Flesh** | Kreślarz + Ofiary + Pomocnicy (`cheaper_ink`, `open_door`, `third_hand`) | Każde zabójstwo daje też **+5 Dusz**, każde ocalenie **+5 Krwi** (D20, wielokrotności 5); fale 20% szybciej | Piasek sypie się 10% szybciej | 60 | `trigger victim_killed → instant souls +5`; `trigger victim_spared → instant blood +5`; `mult wave_interval_mult 0.8`; cena: `mult sand_rate_mult 1.10` | `pact_of_flesh` | `icon_perk_pact_of_flesh` |
| **Pact of the Flock** | Pomocnicy + Hazard + Klepsydra (`third_hand`, `wax_seal`, `deep_reserve`) | Każde życie zaczyna się z pomocnikiem (Kat albo Spowiednik, wybór przed życiem); szansa na Ocalonego ×1,5 | Koperty za Krew +25%; 1 pierścień mniej | 60 | `set start_helper_class`; `mult survivor_chance_mult 1.5`; cena: `mult envelope_price_blood_mult 1.25`, `add rings_start −1` | `pact_of_the_flock` | `icon_perk_pact_of_the_flock` |

Teksty (M12, Q-206): efekt i cena Paktu to osobne klucze – `PERK_PACT_<ID>_GIVES` (`desc_key`) i `PERK_PACT_<ID>_PRICE` (te same `desc_args`); `_DESC` nie istnieje. `PactCard` i `PerkTooltip` pokazują cenę w osobnej ramce `PRICE`.

Uwagi: źródło mówi „ofiary przychodzą 25% szybciej” dla Pact of Flesh – przemapowane na `wave_interval_mult 0.8` (25% więcej fal na minutę = odstęp ×0.8). Pact of Hours: pauza 15 s **nie** zatrzymuje Maszyn ani Chóru (tylko klepsydra, jak Zatrzymana Klepsydra), nie liczy się do Lat z czasu (Lata 3.1: pauza zatrzymuje też lata; od D227 Lata z upływu czasu znikają – uwaga historyczna). Pact of the Flock + One Stays = 2 pomocnicy na start (jeśli `helper_slots_start` ≥ 2). Pact of the Flock z Longer Queue = 4 pierścienie netto. Ceny Paktów są **stałe** (`base_cost` 60), ale wzór D226 obowiązuje: `(60 + n) × 1,03^n` (np. przy 25 wyrytych: 85 × 2,094 = 178).

---

## 5. Szczyt

| Nazwa EN | Wymaga | Efekt | Blizny | Stat | id | Ikona |
| --- | --- | --- | --- | --- | --- | --- |
| **One More Chance** | dowolne 2 Pakty (`requires_any = 2`) | Ostatnia Szansa (12 lat) 2 razy na życie zamiast 1 | 80 | `set last_chance_uses 2` | `one_more_chance` | `icon_perk_one_more_chance` |

---

## 6. Dane w Godocie

- `data/perks/<id>.tres` → `PerkDef` (pola w `00_…` §6.1). `branch` dla zbiegów: `junction`, Paktów: `pact`, szczytu: `capstone`; `tier` 0.
- `Meta.perks_owned: Array[StringName]`, `Meta.perks_paid: Dictionary` – w `user://save.json`. Wyrycie: `cost = round((def.base_cost + n) × 1,03^n)`, `n = perks_owned.size()` (D226; do 14.11: `def.base_cost + perks_owned.size()`); `scars -= cost`; `perks_paid[id] = cost`; `perks_owned.append(id)`; sygnał `perk_carved(id, cost)`.
- Reset: `scars += perks_paid.values().reduce(sum)`; `perks_owned.clear()`; `perks_paid.clear()`; `active_pact = &""` (po resecie na Kręgu V+ `ScreenPactChoice` pojawi się znowu przy następnym starcie gry, gdy gracz wyryje ≥ 1 Pakt); sygnał `tree_reset(refund)`. Okno w ekranie: `10 perks · refund +114` → `KEEP` / `RESET ALL`.
- Dostępność: `is_open(id) = requires.all(owned)` albo (gdy `requires_any > 0`) `requires.count(owned) >= requires_any`.
- Nakładanie na życie: `PerkSystem.apply(Meta.perks_owned)` na `life_started`, **przed** `CharacterSystem` (postać nadpisuje bazę, perki dodają) i przed `grant_on_life_start`. Pakty: `price_effects` nakładane tylko gdy `Meta.circle < 5` lub `id == Meta.active_pact`.
- Wybór rodziny (Remembered Drawing) i klasy (Pact of the Flock), oraz pomocnika (One Stays): `Meta.perk_choices: Dictionary[StringName, StringName]`.
- Blizny za życie (ROBOCZE – wzór dobiera Analityk po M3, D6): `scars = round(years × 0.5 + minutes × 1.0 + bonuses)`; `bonuses`: pierwszy Ocalony +2, pierwsze Trofeum +2, każda wygrana Próba tier III +1, `found_in_cellar` (suma `scar_found`). Źródła `scar_found` w życiu (D6, bardzo rzadko): spalenie specjalnego Trofeum +1 (`08`), wynik Alembiku Onyks/Opal +1 (`06`) – liczby ROBOCZE.

---

## 7. Ekrany (skrót; pełny opis u grafika: `../grafika/03_ekrany.md` §12–13)

- **`ScreenLifeSummary`** – czerwone tło (`blood`, dither `scab`/`ink`), lecące klepsydry w 3 warstwach (12 fps, obroty skokami 90°, stoją przy „ogranicz ruch”). Karta 1424×880: `LIFE n · ENDED`, „THE SAND RAN OUT”, `TIME SURVIVED 12:40`; kolumny: demon / „Where the scars came from” (minuty, premie, Próby, ryzyko, found in the cellar, suma `alarm`) / wynik `+86` i `SCARS 34 > 120` + 4 kafle (zabici `blood`, ocaleni `grace`, Ocaleni `grace-dark`, Maszyny `ash-light`). Przyciski `SCAR TREE · 120 to spend`, `BEGIN LIFE n`. Bez paska Lat i Ostatniej Szansy. Tu też wybór pomocnika dla One Stays.
- **Od 14.11 (D209, D210, Z04, Z13, Z19):** perk kupuje się **przytrzymaniem 0,6 s** (ramka wypełnia się krwią; krótkie kliknięcie nic nie kupuje, puszczenie anuluje; za mało Blizn – perk się trzęsie, licznik miga). **Cena tylko w tooltipie** (nazwa `PERK_<ID>_NAME`, efekt `PERK_<ID>_DESC` / Pakty `_GIVES` + `_PRICE`, cena; przy niedostępnym „Najpierw: …” z nazwami perków z `requires`). Znika: minimapa, tytuł i opis ekranu, `PERKS n / 34`, legenda, przyciski pomocy, cena pod perkiem. Zostaje: licznik Blizn, `< MENU`, `RESET TREE`, przeciąganie / strzałki / `C`. Korytarze krwi zamiast ran i szwów (D210). Opis niżej – stan sprzed 14.11, w częściach sprzecznych obowiązuje ten akapit.
- **`ScreenScarTree`** – pełnoekranowa mapa 2160×2100 (świat 720×700 ×3), przeciąganie / strzałki / `C` / ~~minimapa~~ (D209); układ promienisty, korzeń w środku, 6 gałęzi, linie ukośne i łuki; bez legendy i nazw gałęzi (znaki w tle: klepsydra, zębatka, pióro, maska, kaptur z aureolą, kość). Górny pasek `< MENU`, `PERKS n / 34`, saldo, `RESET TREE`. Kształty: koło (perk), ośmiokąt (III), romb (zbieg, obwódka 2 kolory), ośmiokąt z 8 kolcami (Pakt), mniejszy z kolcami (Druga Szansa). Przezroczystość ikon 100/60/28/50% (B5, jedyny wyjątek). Tooltip 520 px dla każdego węzła: pasek koloru, ikona ×3, nazwa 32 px, rodzaj i poziom, efekt, cena Paktu, wymagania z kwadracikami, koszt z rozbiciem, pasek akcji (`CLICK TO CARVE` / `NEED n MORE SCARS` / `CARVED · YOURS FOREVER`). Wyrycie: rana dorasta 0,5 s, błysk `bone`. Krew ograniczona: szew na `scab` bez `blood`.
- 41 ikon 24×24 (34 perki + korzeń + 6 znaków); na mapie ×2, w tooltipie ×3; źródło `ICON24`.

---

## 8. Suma, tempo, pytania

**Stan po M6 (04.11.2026):** Quick Recruit, Steady Hand, One Stays, Third Hand, Pact of the Flock → `status = implemented` (czytelnik `HelperSystem`; cena Kopert w Pakcie działa od M8). Opisy bez liczb z `balance.json` (bez „0:12 zamiast 0:15”, „HELPERS 0/3”). Cena One Stays 38 → 16 (jak inne III ★) – P-037 opcja A (D83, 04.11.2026), szczegóły `pomocnicy.md` §6.

**Stan po M4 (03.11.2026; Chapel Key przerobiony w D249 – flaga `room_chapel_open_at_start` martwa, perk = `sacrifice_first_sand_mult` ×1,5):** Quartz Seed, Master's Workshop, Chapel Key → `status = implemented` (typy `add_crystal_start`, flagi `room_scrapyard_built_at_start` / `room_chapel_open_at_start` i `backroom_upgrade_price_mult` czyta `BackroomSystem`; Q-085). `waiting_for_effect` zostaje 13 perków: M5 – Cheaper Ink, Torn Corner, Remembered Drawing; M6 – Steady Hand, Quick Recruit, Third Hand, One Stays, Pact of the Flock; M8 – Cheap Envelopes, Free Reroll, Deeper Pockets, Wax Seal; M9 – One More Chance. Master's Workshop ×0,7 nie ma w M4 czego obniżać (jedyne `BUILD` = Złomowisko, które perk już stawia) – `# ROBOCZE`.

**Stan po M3 (02.11.2026):** 4 wolne węzły wypełnione (D17b) – Chalk Outline, Ripe Sinners, Prayer Bones, Turned Glass; dane w `data/perks/*.tres`, odrzuceni kandydaci: `2026-11-02-wolne-wezly.md`. **Stan po 29.10:** drzewo ma nadal **34 węzły**, ale **4 z nich są wolne**: Kept Sketch (Kreślarz I) i Sin Revealed (Ofiary II) – usunięte (D17); zbiegi Demon's Wager i Double or Nothing – poza MVP (D2). **Decyzja autora (D17b): projektant perków zapisuje od razu 4 najlepsze zamienniki do danych** (`data/perks/*.tres` + wiersze w tabelach wyżej), bez pokazywania kandydatów autorowi; zadanie w M3. Deeper Pockets zajął węzeł Loaded Help (D18). Ceny wolnych węzłów (5, 9, 28, 28) zostają jako robocze; od P-080 (09.11.2026): 10, 14, 28, 28.

**Ceny bazowe (po P-080, 09.11.2026 – poziom I ×2, II ×1,5; III+ bez zmian):** gałęzie 60 + 64 + 62 + 62 + 66 + 62 = **376** (było 320); zbiegi 28+28+30+28+28+28 = **170**; Pakty **180**; szczyt **80** → **806 Blizn** (było 750 przed P-080, 772 przed P-037) (w tym 80 na 4 dawniej wolnych węzłach). ~~Dopłata +1 za każdy wyryty perk: 0+1+…+33 = 561 → pełne drzewo 1367~~ – **od 14.11 (D226): cena `(base_cost + n) × 1,03^n` → pełne drzewo ≈ **2 725 Blizn** (zakupy od najtańszych; od najdroższych ≈ 2 267), ×2,0 dawnej sumy. Przy 80–90 Bliznach za dobre życie: ok. **30 dobrych żyć** na całość (D6 „15–17 żyć” świadomie porzucone – D226); przy wzorze roboczym (lata × 0,5 + minuty) życie 10 (ok. 12 min, 40 lat) daje ~32 + premie – **rozbieżność z „80–90” rozstrzyga Analityk po M3** (D6).

**Kolejność zakupów bota (do symulacji, ceny wg D226 `(base_cost + n) × 1,03^n`; w nawiasie dawne z dopłatą +1):** 1. Sand Reserve 8 (8) → 2. Longer Queue 9 (9) → 3. Cheap Envelopes 11 (10) → 4. Fifth Slot 14 (13) → 5. Quick Recruit 16 (14) → 6. Deeper Pockets 22 (19) … – życie 1 daje 7,5–9 Blizn (pomiar P-080), więc pierwszy perk po życiu 1 albo 2 (0,5–1 perku po życiu 1).

**Rozstrzygnięte 29.10:** D2 (Loaded Help, Demon's Wager, Double or Nothing poza MVP – `POZA_MVP.md` P1), D17 (Kept Sketch i Sin Revealed usunięte; Longer Queue +1 pierścień, Open Door fale 15% szybciej), D17b (4 wolne węzły: projektant perków wpisuje zamienniki od razu do danych), D18 (Deeper Pockets zamiast Loaded Help, Ręka 2 → max 3), D19 (Chapel Key w zbiegu), D20 (Pact of Flesh +5/+5), D13b (`ScreenPactChoice` – ekran wyboru Paktu, `../mechaniki/16_wybor_paktu.md`).

**Do zrobienia (projektant perków, M3):**
- Zamienniki 4 wolnych węzłów (Kreślarz I, Ofiary II, zbieg Pomocnicy+Hazard, zbieg Hazard+Klepsydra) – **od razu do danych** (D17b), bez kandydatów do wyboru; warunki: bez zakładów (D2), bez schematów na start (S5), lista kontrolna z `00` §3; po zapisaniu kustosz aktualizuje tabele tego pliku i `SLOWNIK.md`.

**Otwarte (przez `KOLEJKA.md`):**
- Master's Workshop (druga część) – `# ROBOCZE`.
- Heavy Hearts, Penitent Queue, Second Look (Krew i Dusze §10) – poza MVP, bez węzła.

---

## 9. Co sprawdza Analityk

- Każdy z 34 perków zmienia dokładnie jeden mierzalny wynik w symulacji (długość życia, Krew/min, Dusze/min, Ocaleni/życie); perk z 0% wpływu → raport dlaczego.
- Żaden perk poziomu I–II nie wydłuża życia > 60%; żaden Pakt netto (efekt − cena) nie jest ujemny dla stylu, pod który jest zaprojektowany, ani dodatni dla wszystkich stylów naraz.
- Tempo (P-080, 09.11.2026): **10 min gry: 1–2 perki, po 5 życiach ≥ 2–3, po 10 ≥ 5–6** (≥ 7 po 10 życiach wraca, gdy krzywa życia dojdzie do D7 – M13); całe drzewo ~~w 15–17 dobrych życiach~~ – od 14.11 (D226) w ok. **30 dobrych (80–90 Blizn) życiach** (≈ 2 725 Blizn; ryzyko świadomie przyjęte przez autora) – przy wzorze roboczym Blizn. Za szybki początek drzewa łata cena poziomów I–II (P-080: I ×2, II ×1,5), koniec drzewa – mnożniki wzoru Blizn (Analityk, D6).
- Kolejność nakładania (perki → postać → `grant_on_life_start` → Pakty) daje te same wartości w `GameAPI.available_actions()` co w tooltipie (F9: liczba w UI = liczba w kodzie).
- Open Door × Pact of Flesh × Tłum IV: `wave_interval_s` ≥ 7,5; Longer Queue + Tłum IV: `rings` ≤ 9 (mieszczą się na ścianie 180 px? – pytanie do grafika).
