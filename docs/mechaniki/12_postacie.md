# 12 · Postacie

**Stan na:** 08.11.2026 · **Kanon:** `../DECYZJE.md` H1–H4, M9, B6, L5, Q12, D13, D13b, D13c, D22, D22b, D151, sekcja 3 („Nazwy 12 Maszyn”)
**Źródła:** Postacie (26.10) §1–§7; Maszyny v3 §7 + decyzja seria B; Krew i Dusze v3; Lata v3 §8; Perki dec. 12, 19; Kolejka v3 §6 (rekrutacja → „nawróceni”).
**Liczby robocze** – `data/balance.json → characters` (plusy/minusy, progi odblokowania), `data/characters/*.tres` (`CharacterDef`), `data/stats.json` (`build_cost_mult_*`, `survivor_chance_add`, `sand_rate_mult`, `helper_upkeep_mult_executioner`; `manual_action_time_mult` – od P-073 nieużywany przez postacie).
**Kamień:** M11 (zaimplementowane: M11 – logika, akcje, zdarzenia, testy; ekrany – Grafik · status: zaimplementowana)

---

## 1. Idea w jednym akapicie

Gracz gra **postacią** (`character`). Pierwszy start gry jest **bez ekranu wyboru** – automatycznie **Skazaniec** (THE CONDEMNED), bez plusa i minusa, z Maszyną startową **Skrzynia Kluczy**; nic w interfejsie nie zapowiada innych postaci. Ekran wyboru pojawia się dopiero od startu po **pierwszym odblokowaniu**. W MVP jest **5 postaci**, każda z **jednym plusem i jednym minusem** oraz własną Maszyną startową (seria B): Rzeźnik (Klatka z Piaskiem), Pokutnik (Szklana Ścieżka), Hazardzista (Skrzynia Kluczy), Zegarmistrz (Skrzynia Kluczy + Kat przy niej od startu – D22, D22b). Odblokowanie sprawdza się na `life_settled` (po liczbie żyć i/lub po wymaganiu, `unlock.mode` any/all) i ogłasza pełnoekranową planszą przed Drzewem Blizn. Postać nie zmienia zasad Maszyn, Kopert ani drzewek – tylko modyfikatory. Balans: średnia długość życia każdej postaci ±10% od Skazańca.

---

## 2. Zasady szczegółowe

### 2.1 Postacie MVP (H2)

| Postać | EN | id | Styl | Maszyna startowa (seria B) | Plus | Minus | W kodzie |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Skazaniec | THE CONDEMNED | `condemned` | czysty los | **Skrzynia Kluczy** `key_chest` | – | – | – |
| Rzeźnik | THE BUTCHER | `butcher` | Wyroki | **Klatka z Piaskiem** `sand_cage` | Wyroki −15% ceny | Pokuta +15% ceny | `stat_mod build_cost_mult_verdict ×0.85`, `build_cost_mult_penance ×1.15` |
| Pokutnik | THE PENITENT | `penitent` | Pokuta | **Szklana Ścieżka** `glass_walk` | Pokuta −15% ceny | Wyroki +15% ceny | `stat_mod build_cost_mult_penance ×0.85`, `build_cost_mult_verdict ×1.15` |
| Hazardzista | THE GAMBLER | `gambler` | szczęście | **Skrzynia Kluczy** `key_chest` | +5 pkt szansy na Ocalonego | Klepsydra 5% szybciej | `stat_mod survivor_chance_add +5`, `sand_rate_mult ×1.05` |
| Zegarmistrz | THE CLOCKMAKER | `clockmaker` | automatyzacja | **Skrzynia Kluczy** `key_chest` (D22b) | startuje z **Katem** przypisanym do Maszyny startowej („Dyby z Katem”) | utrzymanie jego Kata ×3 (5 → 15 Krwi co 30 s; P-073 A, D83 – zastąpiło „ręczne akcje 20% wolniej”) | `start_with_helper {class: executioner}` (alias kamienia: `start_helper`), `stat_mod helper_upkeep_mult_executioner ×characters.clockmaker_upkeep_mult` (3,0) |

Mapowanie Maszyn startowych ze starych nazw: Waga→Skrzynia Kluczy, Zapadnia→Klatka z Piaskiem, Dyby→Szklana Ścieżka (sekcja 3 DECYZJE.md).

Uwagi:
- „Ceny” u Rzeźnika/Pokutnika = koszt **budowy sztuk Maszyn** (piasek tier I, Krew/Dusze tier II–III; Złom i kryształ bez zmian), **nie schematów** – ROBOCZE (kamień M11 §2, rekomendacja Reżysera; dawniej tu „schematu i budowy”). `MachineSystem.build_cost`: piasek × `build_cost_mult_<rodzina>`, waluty × rodzina (zaokrąglone do 5). Klatka z Piaskiem u Rzeźnika: 15 × 0,85 = 12,75 s (UI `0:13`).
- „Szansa na Ocalonego +5%” = +5 **pkt** do `survivor_chance` (30→35% w Próbie I; ROBOCZE: pkt, nie mnożnik).
- **Zegarmistrz (D22):** „Samoczynne” Maszyny jako osobny wariant nie istnieją – wszystkie Maszyny serii B są samoczynne (pracują same po położeniu ofiary), ale musi przy nich stać osoba: gracz albo pomocnik. Plus Zegarmistrza = start życia z **Katem** już przypisanym do Maszyny startowej (zajmuje 1 z 2 miejsc pomocników, utrzymanie × `characters.clockmaker_upkeep_mult` = 15 Krwi / 30 s – minus postaci, P-073; przy braku Krwi `UNPAID` jak każdy Kat). Kat obsługuje Wyrok/Próbę, więc Maszyna startowa Zegarmistrza = **Skrzynia Kluczy** (Próba), nie Szklana Ścieżka – potwierdzone (D22b).
- **Minus Zegarmistrza (P-073 A, D83 Reżysera 2026-11-08):** utrzymanie Kata × `characters.clockmaker_upkeep_mult` 3,0 (stat `helper_upkeep_mult_executioner`, owner `helper`, max 3,0 – razem z Kajdanami „Głuchy Kat” ×2 wartość obcięta do 3,0; wzór `perki/00` §5.3: 1 + 2 + 1 = 4 → clamp 3). Dotyczy każdego Kata w tym życiu (stat jest per klasa, nie per pomocnik) – także zatrudnionego/zrekrutowanego później. ROBOCZE (Analityk H4: D7 +4,7…+7,5%, życie 1 +2,1…+4,2%). Tekst: `CHAR_CLOCKMAKER_BANE` z `bane_args {mult, blood, every}` (→ „×3: 15 Blood every 0:30”).
- **Dawny minus „ręczne akcje 20% wolniej”** (`manual_action_time_mult ×1,2` na czas pracy cyklu uruchomionego przez gracza) – zastąpiony przez P-073 (martwy: Maszyny czekają na ofiary, czas cyklu nie jest wąskim gardłem). Stat `manual_action_time_mult` (owner `machine`, 0,5–2,0, default 1,0) i jego odczyt w `MachineSystem.work_ticks(manual)` oraz pole `machine_cycle_started.manual_mult` **zostają** jako dźwignia (`--override`, przyszła zawartość) – dziś żadna postać ani perk go nie zmienia (zawsze 1,0). Ścieżka `characters.clockmaker_manual_action` usunięta z `balance.json`.
- Q12: Hazardzista z tańszą Czarną – nie w MVP.

### 2.2 Odblokowanie (H3)

| Postać | Po liczbie żyć (`lives_played`) | Wymaganie | `unlock.mode` |
| --- | --- | --- | --- |
| Skazaniec | od startu | – | – |
| Rzeźnik | **po 2 życiach** | – | – |
| Pokutnik | **po 6 życiach** (P-074 A) | **5 nawróconych łącznie** = 5 rekrutacji Ocalonych (`recruited_total` = Σ `summary.recruits` – przy Maszynie, z Progu, z Chóru, Różaniec; najem nie liczy się – ROBOCZE) | `any` |
| Hazardzista | **po 4 życiach** | **przetrwać 8:00 w jednym życiu** (`best_life_s ≥ 480`, czas życia bez pauz) | `any` |
| Zegarmistrz | **po 12 życiach** (P-074 A) | **odzyskać 25 Lat** (`best_years ≥ 25` = `years_peak` w jednym życiu – ROBOCZE: w jednym życiu, bo Lata resetują się; alternatywa: łącznie – zgłoszone) | `any` |

- Sprawdzane przy rozliczeniu (`GameAPI._settle` → `CharacterSystem.settle`, przed `life_settled`); cel spełniony w trakcie życia niczego nie odblokowuje. Postęp łączny w `Meta` (`lives_played`, `best_life_s`, `best_years`, `character_goals.recruited_total`), nie przepada.
- Progi: `balance.json → characters.unlock.*` (`butcher_lives` 2, `penitent_recruited` 5, `penitent_lives` 6, `gambler_lives` 4, `gambler_best_life_s` 480, `clockmaker_best_years` 25, `clockmaker_lives` 12 – ROBOCZE, `--override`).
- **P-074 A (D83 Reżysera 2026-11-08):** Pokutnik i Zegarmistrz w trybie `any` z drugim celem „liczba żyć” (`lives_played` = rozegrane życia łącznie, każdą postacią) – bez tego u stylów bez rekrutacji / bez 25 Lat postać nie padała w 25 życiach. Kolejka odblokowań w kampanii [sim]: Rzeźnik 2 → Pokutnik 3–6 → Hazardzista 4 → Zegarmistrz 11–12. Ekran: `UI_ANY_ONE_OF` + wiersze `GOAL_LIVES_FMT` / `GOAL_RECRUITED_FMT` / `GOAL_YEARS_FMT` (bez nowych kluczy); kolejność wierszy = kolejność `unlock.goals` (wymaganie stylu pierwsze, liczba żyć druga).
- Kilka odblokowań naraz = kilka plansz po kolei.
- Zablokowana na ekranie wyboru: czarna sylwetka, `???`, warunki z paskiem postępu.

### 2.3 Przepływ startu (H1)

```
start gry / BEGIN LIFE (next_life) → [Krąg ≥ V i ≥ 2 Pakty bez wyboru: ScreenPactChoice] → odblokowana > 1?
      → NIE: Piwnica jako Skazaniec (bez ekranu)      → TAK: ScreenCharacterSelect → BEGIN (begin_life {character})
koniec życia → rozliczenie → [ScreenCharacterUnlock × n] → ScreenLifeSummary → (ScreenScarTree) → BEGIN LIFE → jw.
```

Kolejność plansz: **przed** podsumowaniem (AC kamienia M11 §13, kamień §7 p. 6, H3 „przed Między życiami”; dawny zapis „po podsumowaniu” – nieaktualny). Ostatnio wybrana postać zapamiętana (`Meta.last_character`). `PLAY AS <NAME>` z planszy odblokowania → zapisuje postać; po podsumowaniu ekran wyboru z tą postacią zaznaczoną (ROBOCZE – makieta).

### 2.4 Ekran wyboru (H1, Postacie §4) – 1920×1080

| Element | Opis |
| --- | --- |
| Tło | tło wybranej postaci (640×360 ×3), przyciemnione ditherem; zmienia się bez mignięcia |
| Górny pasek | `CHOOSE YOUR CHARACTER`, po prawej `LIFE n`, `SCARS n`, `CIRCLE I` (Lata z poprzedniego życia – ROBOCZE: pokazujemy najlepszy wynik `BEST 47 YEARS`) |
| Okno postaci (1260×884) | wycinek tła, postać na podeście ×3 (384×600), `CHARACTER 3 / 5`, plakietka `NEW`, strzałki (klik, ← →, Q/E), przewijanie w kółko |
| Pas pod postacią | **usunięty** – wybór aktywnego Paktu od Kręgu V to osobny ekran `ScreenPactChoice` na początku gry, przed wyborem postaci (D13, D13b; `16_wybor_paktu.md`); okno postaci bez pasa (grafik skraca okno albo zostawia pustą przestrzeń pod podestem) |
| Prawy panel (520 px), odblokowana | nazwa, motto, tagi stylu i Maszyny startowej, karta plusa, karta minusa (z ikoną), `BEGIN` |
| Prawy panel, zablokowana | `???`, krótka linijka, warunki (`AFTER LIVES 2/4`, `REQUIREMENT 5:12 / 8:00`) z kwadratem i paskiem; przy dwóch: `ANY ONE OF`; `LOCKED` nieaktywny |
| Pod oknem | miniatury głów 60×60 (zablokowane czarne), podpowiedzi klawiszy |
| Demon | nieobecny |
| Pad | ← → / LB RB, A = BEGIN |

### 2.5 Plansza odblokowania (H3, Postacie §5)

- Pełny ekran między rozliczeniem a Drzewem Blizn / Między życiami.
- Tło postaci odbite w poziomie (postać po lewej), dither, snop światła; postać ×4 (512×800) wjeżdża z ciemności (sylwetka → kolor, 7 klatek).
- Okno po prawej: `NEW CHARACTER UNLOCKED`, nazwa 96 px, motto, `GOALS MET` z odhaczonymi celami, Maszyna startowa i styl, karty plusa i minusa, `NOW AVAILABLE IN CHARACTER SELECT`.
- Przyciski: `PLAY AS <NAME>`, `CONTINUE`.
- Plansza nie daje nagrody.

### 2.6 Ekran wyboru Paktu (D13, D13b) – od Kręgu V

- `ScreenPactChoice`: osobny ekran **na samym początku gry** (po menu, przed `ScreenCharacterSelect`), tylko gdy Krąg następnego życia ≥ V (`circles.json one_active_pact`) i gracz ma **≥ 2** wyryte Pakty bez wyboru na tym Kręgu (`Meta.pact_circle`). Przy 0 Paktach pomijany, przy 1 – pomijany, a ten Pakt działa sam (D13c).
- Pokazuje do 3 wyrytych Paktów jako duże karty (`PactCard`: nazwa, 3 gałęzie, efekt, cena w ramce `scab`, pieczęć) i przycisk `NO PACT`; `SEAL THE PACT` potwierdza; demon komentuje jedną kwestią.
- Wybór zapisuje `Meta.active_pact` **na całą grę na tym Kręgu** (nie co życie); pozostałe Pakty i ich ceny nie działają (`11` 2.10). Pełny opis: **`16_wybor_paktu.md`**; makieta `grafika/makiety_html/ScreenPactChoice.html`, układ w `grafika/03` §19.

### 2.7 Balans (H4)

- Średni czas życia każdej postaci **±10%** od Skazańca (ten sam bot, ten sam profil meta).
- Każda postać ma styl, w którym jest najlepsza; żadna nie jest najlepsza we wszystkim.
- Po MVP: postacie „różne” (inna zasada), nie pod styl runu; więcej plusów/minusów raczej dokładamy niż zabieramy.

### 2.8 Reguły dla kodu (M11)

1. `CharacterDef` (`scripts/resources/character_def.gd`): `id`, `order`, klucze `name/motto/style/locked_hint/boon/bane_key`, `boon_args`/`bane_args` (TextFmt), `start_machine`, `boon`/`bane: Array[Dictionary]` (efekty z katalogu; liczby = ścieżki `characters.*`), `unlock` (`{}` = startowa; inaczej `{mode: any|all, goals: [{kind, target}]}`, `kind` ∈ `lives_played`, `recruited_total`, `best_life_s`, `best_years`), id grafik (`portrait_id`, `silhouette_id`, `background_id`, `thumb_id`, `boon_icon`, `bane_icon` – `data/assets.json`, Grafik). `_validate()`: niestartowa = dokładnie 1 plus i 1 minus, znany `mode` i `kind`, `start_machine` niepusty.
2. `start_life(opts)`: `Run.start` (nowy `EffectSystem`) → `CharacterSystem.apply(effects, character)` (źródło `character:<id>`) → `apply_life_start()` (perki, Pakty + ceny) → piasek startowy → `Run.start_floor()` z `CharacterSystem.start_machine(character)` (darmowa) → `HelperSystem.start_life` (efekty `start_with_helper` w kolejności nałożenia – pomocnik postaci pierwszy, `origin character`, przypisany do Maszyny startowej, gdy pasuje rodzina).
3. Żadnego `if character == …` w systemach – postać różni się wyłącznie danymi.
4. `begin_life {character}` waliduje odblokowanie (`locked`; `--allow-locked` w symulacji), zapisuje `Meta.last_character` (tylko odblokowana), emituje `character_selected`.
5. Rozliczenie: `LifeSystem.settle` (lives_played, best_life_s, best_years) → `CharacterSystem.settle` (recruited_total, lives_by_character, `check_unlocks` → `character_unlocked` per postać, `summary.unlocks`) → `Save` → `life_settled`. `GameAPI.pending_unlocks` = kolejka plansz; `between_screen = character_unlock`, dopóki niepusta.
6. Plansza nie daje nagrody; `continue_unlock` / `play_as` zdejmują ją (`screen_closed`), następna – `screen_opened`.
7. Stary zapis (schemat ≤ 5): `characters_unlocked = [condemned]`, `last_character = condemned`, `character_goals = {}`; Skazaniec zawsze na liście.

---

## 3. Przypadki brzegowe i interakcje

- **Rzeźnik a Próby:** bez zmian cen.
- **Rzeźnik a Skrzynia Kluczy:** nie jest startowa – tier I Próby do kupienia za 10+10.
- **Schemat startowy = Maszyna startowa postaci (Q-211, D83 Reżysera 2026-11-08, zgodnie z kamieniem M11 §7 p. 3, S1):** `SchematicSystem.start_life()` daje `bought = [CharacterSystem.start_machine(Run.character)]` (`schematic_bought {source: start}`) – Skazaniec/Hazardzista/Zegarmistrz: Skrzynia Kluczy, Rzeźnik: Klatka z Piaskiem, Pokutnik: Szklana Ścieżka. Pozostałe tier I (w tym Skrzynia u Rzeźnika i Pokutnika) – `available` za cenę schematu tier I. Rodzina domyślna perków z wyborem bez wyboru gracza (`perk_family_choice`: Remembered Drawing, Torn Corner) = rodzina Maszyny startowej postaci (poza życiem – postać `Run.character` ostatniego życia). Skutek dla balansu: Pokutnik startuje bez źródła Krwi (Szklana Ścieżka = Dusze), Krew dopiero po kupnie schematu Klatki/Skrzyni – do pomiaru Analityka (P-072). Test: `test_character_system.gd::test_start_schematic_follows_character`, `test_butcher_and_penitent_start_schematics`.
- **Pokutnik a Szczerość/Quick Recruit:** niezależne (Pokutnik nie ma bonusu do rekrutacji).
- **Hazardzista 5% szybciej a Okup:** mnożniki `sand_rate_mult` składają się wzorem `perki/00` §5.3 (odchylenia od 1 dodawane): 1 + 0,05 − 0,15 = 0,90 (dawny zapis 1,05 × 0,85 = 0,8925 – nieaktualny). Hazardzista **przyspiesza** piasek – kierunek bezpieczny dla kontroli mocy D151 (żadna postać nie zwalnia piasku ani nie podnosi dochodu piasku ≥ 5%).
- **Hazardzista +5 pkt a Opal w Próbie ×2:** (60+5)×2 = cap 95%.
- **Zegarmistrz: startowy Kat a Pact of the Flock / One Stays:** jeśli perk też daje pomocnika na start, oba działają – przy 2 miejscach Zegarmistrz startuje z pełną obsadą (ROBOCZE).
- **Zegarmistrz: zwolnienie startowego Kata:** możliwe (`DISMISS`), bez zwrotu; plus przepada na to życie.
- **Zegarmistrz: rzadcy:** Kat ich nie bierze; gracz kładzie ręcznie (od P-073 bez mnożnika czasu).
- **Zegarmistrz: kolejny Kat (najem/rekrutacja):** też × `clockmaker_upkeep_mult` (stat per klasa); Spowiednik bez zmian.
- **One Stays (perk) a zmiana postaci:** pomocnik przechodzi niezależnie od postaci.
- **Odblokowanie w życiu, w którym gracz wygrał grę:** jak zawsze – koniec gry (`continue_end` → rozliczenie) → plansze → `ScreenLifeSummary` (M11: jedna kolejność dla wszystkich żyć; od v3 `NEW CIRCLE UNLOCKED` = plansza Kręgu na ekranie Końca gry przed `continue_end`, D189/D196 – `API.md` §4.7).
- **Restart życia (`restarted`):** też rozliczany – liczy się do celów i może odblokować.
- **Meta wczytana po rozliczeniu (`--meta`, testy):** kolejka plansz przycinana do postaci w `characters_unlocked`.
- **Zegarmistrz 25 Lat a Scena Demona:** `years_peak` liczy przed cięciem.
- **Pokutnik „5 nawróconych” a Różaniec:** darmowa rekrutacja liczy się.
- **Stary zapis bez postaci:** Skazaniec domyślny, `characters_unlocked = [condemned]`.
- **Perki postaci** – odrzucone (B6); postać nie wpływa na Drzewo Blizn.
- **Krąg V: wybór Paktu** – na `ScreenPactChoice` przed wyborem postaci (`16`); przy 0 wyrytych Paktach ekran pomijany; ekran wyboru postaci nie ma pasa Paktu (D13b).

---

## 4. Na ekranie

- `ScreenCharacterSelect` i `ScreenCharacterUnlock` – jak 2.4–2.5; komponenty: `CharacterPortrait` (128×200 ×3/×4), `CharacterSilhouette` (`void` + krawędź `panel`), `HeadThumb` 60×60 (42 px w pasku), `BoonCard` / `BaneCard` (ikona + 1 linia), `UnlockGoalRow` (rodzaj, kwadrat, pasek postępu), `BackgroundDither`.
- Tła (640×360, podłoga od y=292): Skazaniec – cela; Rzeźnik – rzeźnia; Pokutnik – kaplica z witrażem; Hazardzista – jaskinia hazardu; Zegarmistrz – warsztat z tarczą zegara; `bg-locked.png`.
- Pliki: `char-<id>.png`, `char-<id>-locked.png`, `bg-<id>.png`. Tylko paleta, bez przezroczystości, światło z góry-lewej, obrys 1 px `void`.
- Rozmiary z makiety zostają; docelowe grafiki o wiele dokładniejsze.
- W Piwnicy postać nie jest widoczna (gracz = ręka/kursor); HUD: `LIFE n` i w tooltipie klepsydry `THE BUTCHER`.

---

## 5. Dane i kod

| Element | Nazwa | Opis |
| --- | --- | --- |
| Klasa | `CharacterDef` (`scripts/resources/character_def.gd`) | pola §2.8 p. 1, `is_starter()`, `mode()`, `goals()`, `effects()`, `_validate()` |
| Dane | `data/characters/{condemned,butcher,penitent,gambler,clockmaker}.tres` | placeholdery Mechanika (M11) – teksty, motto, styl, ikony i finalne liczby: Projektant |
| System | `CharacterSystem` (`scripts/systems/character_system.gd`) | statyczny (stan w `Meta`), bez ticku: `apply`, `start_machine`, `progress`, `goals_met`, `check_unlocks`, `settle`, `character_json`, `to_json` |
| `balance.json` | `characters.{butcher_verdict_cost 0.85, butcher_penance_cost 1.15, penitent_penance_cost 0.85, penitent_verdict_cost 1.15, gambler_survivor_pts 5, gambler_sand_rate 1.05, clockmaker_upkeep_mult 3.0, unlock.{butcher_lives 2, penitent_recruited 5, penitent_lives 6, gambler_lives 4, gambler_best_life_s 480, clockmaker_best_years 25, clockmaker_lives 12}, balance_target_pct 0.10}` | ROBOCZE; Analityk: sweep `characters.butcher_verdict_cost` itd. przez `--override` |
| Staty | `build_cost_mult_verdict/penance/trial` (M5), `survivor_chance_add`, `sand_rate_mult`, `helper_upkeep_mult_executioner` (M9; minus Zegarmistrza od P-073), **`manual_action_time_mult`** (M11: 1.0, 0.5–2.0, mult, owner `machine` – od P-073 nieużywany przez postacie, zostaje jako dźwignia) | stat `start_helper` **nie powstał** – plus Zegarmistrza to efekt `start_with_helper {class}` (jedna nazwa, Q z M3) |
| Efekty | `stat_mod`, `start_with_helper` (oba `implemented`) | źródło `character:<id>` |
| Stan meta | `Meta.characters_unlocked`, `last_character`, `character_goals {recruited_total, lives_by_character}`, `lives_played`, `best_life_s`, `best_years` (schemat 6) | |
| Stan życia | `Run.character`; `GameAPI.between_screen` (`character_unlock`, `character_select`), `GameAPI.pending_unlocks`, `GameAPI.allow_locked` | |
| Akcje | `begin_life {character}` / `{}`, `next_life`, `continue_unlock`, `play_as {character}` | `API.md` §2.6 |
| Zdarzenia | `character_unlocked {character, life, mode, goals, unlocked}`, `character_selected {character, source, locked}`; `life_started.character_effects/start_machine`, `helper_added.origin = character`, `machine_cycle_started.manual_mult`, `life_settled.unlocks/character_goals` | `API.md` §3.z |
| Snapshot | `characters[]`, `start_flow`, `meta.last_character`, `run.character` | `API.md` §4.9 |
| Headless | `--character=<id>`, `--allow-locked` | `symulacja.md` |
| Słownik | `character`, `boon`, `bane`, `unlock_goal`, `last_character`, `next_life`, `continue_unlock`, `play_as`, `character_unlock` | prośba do Kustosza (KOLEJKA M11) |

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwszy ekran wyboru postaci (po pierwszym odblokowaniu) | `FIRST_CHARACTER_SELECT` (`data/tutorial.json`, `target character_select`; `next_life` zwraca `tutorial_key`) | (bez demona na ekranie – tekst w górnym pasku, ROBOCZE) EN: *„Oh. You've made friends. Pick one. They all end the same.”* (`TUT_FIRST_CHARACTER_SELECT`, kamień M11 §5; wcześniejsza wersja: „Others want a turn…”) |
| Pierwsza plansza odblokowania | `tutorial_seen.character_unlock` | – (plansza sama tłumaczy: `NEW CHARACTER UNLOCKED · NOW AVAILABLE IN CHARACTER SELECT`) |
| Pierwsze życie Zegarmistrza | `tutorial_seen.clockmaker_start` | „You brought your own hands. Slow ones – but the big man by the chest doesn't tire.” / „Przyniosłeś własne ręce. Wolne – ale ten duży przy skrzyni się nie męczy.” (D22, D22b) |
| Pierwsze życie Hazardzisty | `tutorial_seen.gambler_sand` | „Your sand runs a little faster. Luck costs.” / „Twój piasek leci trochę szybciej. Szczęście kosztuje.” |

W pierwszym życiu gracz nie wie, że postacie istnieją (H1) – żadnej kwestii o postaciach.

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `life_length_by_character` vs Skazaniec | poza ±10% |
| macierz postać × bot (`krwawy/duszny/pół na pół/hazardzista/optymalizator`) | jedna postać najlepsza we wszystkich stylach; postać bez stylu, w którym jest najlepsza |
| `unlock_life_index[id]` – w którym życiu odblokowana | Pokutnik > 6 żyć / Zegarmistrz > 12 żyć (od P-074 cel „liczba żyć” – alarm = błąd odblokowania) |
| `character_pick_share` po odblokowaniu wszystkich | jedna > 60% u optymalizatora |
| `clockmaker_helper_share` – % ofiar położonych przez pomocników u Zegarmistrza | > 90% (gra sama) |
| `butcher_penance_use` | Rzeźnik buduje Pokutę równie często jak Skazaniec (minus bez znaczenia) |

Źródła w dzienniku (M11): postać – `life_started.character` / `summary.character`; `unlock_life_index` – `character_unlocked.life`; `character_pick_share` – `character_selected` (`source`, `locked`); `clockmaker_helper_share` – `summary.automation_share` (+ `helper_added.origin`); `butcher_penance_use` – `machine_built.family` per `life_started.character`; koszt minusa Zegarmistrza – `helper_upkeep_paid` / `helper_unpaid` Kata u `life_started.character = clockmaker` (`machine_cycle_started.manual_mult` od P-073 zawsze 1,0). Regresja: `--character=<id> --allow-locked` (macierz 5 × bot × seed).

---

## 8. Poza MVP / odrzucone

- Perki postaci – odrzucone (B6).
- Postacie z plusem/minusem w latach (Lichwiarz: Kajdany od 15%; Pokutnik: lata z czasu −25%) – nie w MVP (Q12).
- Hazardzista z tańszą Czarną – nie w MVP.
- Postacie „różne” (inna zasada gry) – po MVP.
- Zmniejszenie elementów ekranu wyboru – odrzucone.
- Serce Demona (Maszyna bez osoby) – poza MVP; „Samoczynne” jako flaga Maszyny / `auto_pull` / `auto_loot_penalty` – nieaktualne (D22, D22b).
- Pas `FREE SPACE · TBD` pod postacią jako miejsce wyboru Paktu – nieaktualne (D13, D13b).

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Pierwszy start bez wyboru, Skazaniec | H1 |
| 5 postaci, plusy/minusy, Maszyny startowe seria B | H2 |
| Odblokowania, `unlock.mode`, `life_settled`, plansza | H3 |
| Balans ±10% | H4 |
| Nazwy Maszyn seria B | M9 |
| Perki postaci odrzucone | B6 |
| Pakt od Kręgu V: osobny ekran `ScreenPactChoice` na początku gry, wybór na całą grę na Kręgu | L5, D13, D13b |
| Zegarmistrz: Skrzynia Kluczy + Kat na start; minus = utrzymanie Kata ×3 (dawniej ręczne akcje 20% wolniej) | D22, D22b, P-073 (D83) |
| Odblokowanie Pokutnika i Zegarmistrza `any` + liczba żyć (6 / 12) | P-074 (D83) |
| Schemat Skrzyni Kluczy za 0 waluty | P-072 (D83) |
| Czarna u Hazardzisty, lata u postaci | Q12 |

## 10. Testy (M11)

- [x] Rzeźnik: `build_cost_mult_verdict` 0,85 / `penance` 1,15; Klatka z Piaskiem 12,75 s (0:13); Próby bez zmian (`test_character_system.gd`)
- [x] Pokutnik odwrotnie; Hazardzista `survivor_chance_add` 5, `sand_rate_mult` 1,05 (≥ 1 – D151)
- [x] Zegarmistrz: Skrzynia Kluczy, Kat `origin character` przy niej, minus `helper_upkeep_mult_executioner` 3,0 z `characters.clockmaker_upkeep_mult` → utrzymanie Kata 15 Krwi co 0:30 (`test_clockmaker_helper_and_upkeep`); z Pact of the Flock – 2 pomocników
- [x] Skazaniec bez efektów; Maszyna startowa per postać (darmowa); walidator 1 plus + 1 minus; postać przed perkami (`effect_added`); `--override characters.*` dociera do efektu
- [x] Odblokowania: Rzeźnik po 2 życiach, Pokutnik 3 + 2 rekrutacje, najem nie liczy, Hazardzista 4 życia **lub** 8:00, Pokutnik **lub** 6 żyć, Zegarmistrz 25 Lat **lub** 12 żyć (P-074, `test_penitent_any_6_lives`, `test_clockmaker_any_12_lives`); tylko na rozliczeniu; dwie naraz → dwie plansze, w stanie planszy tylko `continue_unlock`/`play_as`; `mode all` (`test_character_unlocks.gd`)
- [x] Stary zapis (schemat 5) → Skazaniec, schemat 6 po zapisie (`test_meta_migration.gd`); round-trip, `last_character` musi być odblokowana
- [x] Przepływ: świeże konto bez ekranu, wybór po odblokowaniu (`FIRST_CHARACTER_SELECT`), zablokowana `not_available` (poza `allow_locked`), `PLAY AS` zaznacza (`test_character_flow.gd`)
- [x] Headless: 5 postaci × bot krwawy × seed 1, `--allow-locked`, determinizm Zegarmistrza (`tests/sim/test_characters_matrix.gd`)
