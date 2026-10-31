# Grzechy, Próba i Ocaleni (`trap_trial`)
Status: zaimplementowana (M3 – logika; UI po stronie Grafika)
Zakłada: D-015 (Waga od startu, `starter` w `scale_1`), D-016 (tabliczka grzechu zawsze widoczna), D-017 (autoload `ConversionSystem`) · brief M3 Q3–Q11 wg rekomendacji · Reżyser: `can_pull` bez zmian (tylko Wyrok), Próba przez `can_pull_trial` (wersja B)
Źródło: KONCEPT §5 (Próba, grzechy), §6 (Ocalały, Nawrócenie, klasy, Nastrój Demona) · PLAN §1, §2 M3 (AC: szansa w UI = szansa w kodzie, 10 000 rzutów ±1%; SIN MATCH +50% Krwi / +20% przeżycia wg danych)

## Decyzja gracza
Gracz wybiera, **czy ofiarę w Próbie ratować (HELP za piasek), pogrążyć (HINDER za Krew) czy zostawić losowi**, bo śmierć daje Duszę i dużo Krwi teraz, a przeżycie daje Ocalałego, który po nawróceniu zostaje pomocnikiem. Druga decyzja: **którą ofiarę do której pułapki** (SIN MATCH). Trzecia: **Kat czy Spowiednik** po nawróceniu.

## Jak działa (dla gracza)
Każdy potępiony ma grzech na tabliczce. Każda pułapka jest skuteczniejsza na jeden grzech: wprowadzenie pasującej ofiary daje SIN MATCH (+50% Krwi albo +20% szansy przeżycia, zależnie od pułapki). Waga to Próba: kliknięcie dźwigni otwiera ekran Próby i czas staje. Widzisz szansę przeżycia, możesz ją podnieść za piasek albo obniżyć za Krew, a potem pociągasz dźwignię. Ofiara ginie (Dusza + Krew) albo przeżywa i zostaje Ocalałym. Rozmowami (za piasek) napełniasz jego pasek nawrócenia; pełny pasek – wybierasz, czy zostanie Katem, czy Spowiednikiem. Demon to obserwuje: zabijanie go nasyca (HUNGRY), ocalanie intryguje (INTRIGUED).

## Reguły (dla kodu)
1. **Ofiara** (`VictimSystem.make_victim`): `{"id", "look", "def", "sin"}`. `def` = `VictimDef` losowany `Rng.pick_weighted` wg `spawn_weight` z `data/victims/`, `look` = `VictimDef.look`; `sin` = `SinDef` wg `spawn_weight` z `data/sins/`. Bez danych: `look` 0..2 losowo, `sin` = `&""`.
2. **SIN MATCH**: grzech ofiary = `TrapDef.sin_bonus.id`. Typ premii z `TrapDef.sin_match_kind`: `BLOOD` → Krew × (1 + `sin_match_blood`); `SURVIVAL` → szansa + `sin_match_survival` (tylko Próba; Wyrok z SURVIVAL = błąd danych).
3. **Nagroda za śmierć** (Wyrok i Próba, `verdict_yield`): `souls = round(soul_yield × yield_mult × soul_mult)`, `blood = round(blood_yield × yield_mult × blood_mult × premia)`, `sand = sand_yield × yield_mult`.
4. **Szansa** (`trial_chance`) – jedyna funkcja dla UI i rzutu, wzór niżej. HELP/HINDER liczą się per ofiara (`NestState.trial_help/hinder`), zerowane po rzucie.
5. **HELP**: Próba z ofiarą, sprawna, szansa < max, `sand > trial_help_cost_s` (pomoc nie może zakończyć życia – jak Budowa, Q11 M2) → `spend_sand(&"trial_help")`, `trial_changed`. **HINDER**: szansa > min, `blood ≥ trial_hinder_cost_blood` → Krew −, `trial_changed`. Obie klikalne wielokrotnie, także gdy okno zamknięte (automatyzacja).
6. **Okno Próby**: `open_trial(nest)` (Próba z ofiarą, jedno okno) = `push_pause(&"trial")` + `trial_opened`. Po rzucie okno zostaje z wynikiem; `close_trial()` = `pop_pause` + `trial_closed`. `life_ended` i `ResolveSystem.reset()` zamykają okno.
7. **Rzut** (`pull_lever` gdy `can_pull_trial`): `survived = Rng.roll(trial_chance)`. Śmierć: nagroda (3), `victim_died`, nastrój −`mood_step`, dymek SIN_MATCH/KILL. Przeżycie: `Run.add_survivor(victim)` (`survivor_added`), `victim_survived(victim_id, nest_id)`, nastrój +`mood_step`, dymek SPARE. Potem `trial_resolved(nest, victim, survived, chance)` i `TrapSystem.wear` (każdy PULL zużywa 1, Q7).
8. **Wyrok** (`can_pull` bez zmian): jak M2 + reguła 3; nastrój −`mood_step`; dymek tylko przy SIN MATCH.
9. **Nawrócenie** (`ConversionSystem`): `required = max(conversion_steps + VictimDef.convert_extra_steps, 1)` – jedna funkcja `required_steps_for(victim)` dla podglądu przed rzutem i dla Ocalałego (`required_steps`). `convert_step` = `spend_sand(conversion_step_cost_s, &"conversion")` (wymaga `sand > koszt`), `progress +1`, `conversion_progressed`. Pełny pasek → okno wyboru `open_choice(survivor)` (pauza `&"convert"`, `class_choice_opened`; zamyka `close_choice`/`choose_class`/`life_ended`/nowe życie → `class_choice_closed`) → `choose_class(survivor, helper)` (klasa z `data/helpers/`, wolne miejsce `helper_slots`) → `Run.helpers`, `helper_joined`, dymek CONVERT. Podpowiedź: `SinDef.helper_class`. Ucieczka/sabotaż i działanie pomocników – M6.
10. **Nastrój** `Run.demon_mood` −1…+1 (clamp), zero na starcie życia. W M3 bez skutków (P-007).
11. **Dymek**: `demon_spoke(line_key)`, klucze `DEMON_<ZDARZENIE>_<n>` z `strings.csv` (liczba kwestii liczona z tłumaczeń), wybór `Rng`.

## Stany gniazda Próby
| Stan | Warunek | Przejścia |
| --- | --- | --- |
| GOTOWE | Próba, bez ofiary, sprawna | `admit` → Z OFIARĄ |
| Z OFIARĄ | `has_victim()` | `open_trial` → OKNO; `trial_help/hinder` (też bez okna) |
| OKNO | `trial_nest == id` (pauza `&"trial"`) | `pull_lever` → WYNIK |
| WYNIK | okno otwarte, gniazdo puste (odnowienie albo ZEPSUTE) | `close_trial` → GOTOWE/ZEPSUTE |

## Wzory
- szansa = `clamp(base_survival + [SIN MATCH ∧ SURVIVAL]·sin_match_survival + help·trial_help_bonus − hinder·trial_hinder_bonus, trial_chance_min, trial_chance_max)`
- Krew za śmierć = `round(blood_yield × yield_mult × VictimDef.blood_mult × (1 + [SIN MATCH ∧ BLOOD]·sin_match_blood))` – Waga: 18 → 27 przy Obżarstwie
- wynik = `Rng.randf() < szansa`

## Parametry
| Parametr | Wartość | Gdzie | Perki? |
| --- | --- | --- | --- |
| base_survival (Waga) | 0.4 | `TrapDef` `data/traps/scale.tres` | nie |
| blood_yield / soul_yield (Waga) | 18 / 1 | `TrapDef` | nie |
| sin_bonus / sin_match_kind | Waga: gluttony/BLOOD; Wahadło: wrath/BLOOD; Zapadnia: greed/BLOOD (ROBOCZE) | `TrapDef` | nie |
| sin_match_blood / sin_match_survival | 0.5 / 0.2 | `Balance` | tak |
| trial_help_bonus / trial_help_cost_s | 0.15 / 20 s | `Balance` | tak |
| trial_hinder_bonus / trial_hinder_cost_blood | 0.15 / 5 | `Balance` | tak |
| trial_chance_min / max | 0.05 / 0.95 | `Balance` | nie |
| conversion_steps / conversion_step_cost_s | 3 / 15 s | `Balance` | tak |
| helper_slots | 2 | `Balance` | tak |
| mood_step | 0.1 | `Balance` | nie |
| helper_class grzechu | wrath, greed, pride → executioner; sloth, envy, gluttony, lust → confessor (KONCEPT: tylko wrath/sloth, reszta ROBOCZE) | `SinDef` | nie |
| VictimDef blood_mult / soul_mult / convert_extra_steps / spawn_weight | 1 / 1 / 0 / 1 (ROBOCZE) | `data/victims/` | nie |
| start_parts wire | 2 | `Balance.start_parts` | nie |

## Zdarzenia i sygnały
Szczegóły w `API.md`: `trial_opened/closed/changed/resolved`, `victim_survived(victim_id, nest_id)`, `survivor_added`, `conversion_progressed`, `helper_joined`, `demon_mood_changed`, `demon_spoke`.

## Interakcje
Klepsydra (`push_pause(&"trial")`, `spend_sand`), Krew (HINDER), `TrapSystem.wear`, Nastrój Demona (M6/M7 skutki), Kat/Spowiednik (M6 działanie i bonusy), automatyzacja (M8: te same intencje bez okna), Koperty (M4: Karta Schematu Wagi zamiast `starter`). Krew ograniczona: `sprite_used` Wagi i plamy po śmierci w Próbie – po stronie UI (jak Wyrok).

## Przypadki brzegowe
- HELP/rozmowa przy `sand ≤ koszt` – zablokowane (nie kończą życia). Koniec życia w oknie (np. F2) zamyka okno.
- HELP przy szansie na max / HINDER na min – zablokowane; HELP, który przekroczyłby max, jest dozwolony, ale szansa przycięta.
- Pułapka psuje się na rzucie – wynik normalnie, `trap_broken` po `trial_resolved`, okno do zamknięcia.
- Pełne miejsca pomocników – Ocalały z pełnym paskiem czeka w `Run.survivors`.
- Nowe życie – Ocaleni, pomocnicy i nastrój znikają (zachowanie części Ocalałych = perk, M5).

## Potrzeby UI (dla Grafika)
Ekran 08: szansa `trial_chance_percent`, pasek DIES/SURVIVES, HELP/HINDER z cenami (`trial_help_cost`, `trial_hinder_cost`) i wyszarzaniem (`can_trial_*`), PULL (`pull_lever`), OUTCOMES (`trial_outcomes`), opis `tr(trap().task_key)`, tabliczka + SIN MATCH (`is_sin_match`), wynik z `trial_resolved`, zamknięcie `close_trial`. Piwnica: klik dźwigni w gnieździe Próby → `open_trial` (gdy `can_open_trial`), tabliczka pod każdą ofiarą (kolejka i gniazdo), podświetlenie `would_sin_match`, pasek nastroju (`demon_mood_changed`, `mood_key`), dymek (`demon_spoke`), panel Ocalałych (`Run.survivors`, `progress`/`required_steps`, `convert_step`), wybór klasy (`open_choice` przy otwarciu okna, `suggested_class`, `choose_class`, `close_choice` przy anulowaniu), OUTCOMES „nawrócenie 0 / n” z `required_steps_for(victim)`, HELPERS `Run.helpers.size()` / `helper_capacity()`.

## Testy
- [x] AC1: 10 000 rzutów przy 0.40 / 0.55 (HELP) / 0.25 (HINDER) / 0.60 (SIN MATCH SURVIVAL) – odsetek przeżyć ±1% od `trial_chance` (`test_trial_chance.gd`)
- [x] AC2: Wyrok i Waga z dopasowaniem → Krew × (1 + `sin_match_blood`); Próba SURVIVAL → + `sin_match_survival`; modyfikator statu zmienia wynik (`test_sin_match.gd`)
- [x] HELP/HINDER: koszt, blokady na granicach, bez ofiary, pomoc nie kończy życia
- [x] okno: pauza, jedno okno, zamknięcie przy końcu życia i resecie; wynik zostaje po rzucie (`test_trial_resolve.gd`)
- [x] śmierć/przeżycie: nagrody, Ocalały, zużycie, sygnały, nastrój
- [x] nawrócenie: kroki, koszt, pełny pasek, podpowiedź z grzechu, limit miejsc (`test_conversion.gd`)
- [x] `required_steps_for` = `required_steps` dla każdego `VictimDef` i ofiary bez def; okno wyboru: pauza `&"convert"` tylko przy pełnym pasku, piasek stoi, `choose_class`/`close_choice`/`life_ended`/`reset` zdejmują pauzę (`test_conversion.gd`, Q-022)
- [x] nastrój: clamp, reset, kwestie dymka, determinizm (`test_demon_mood.gd`)
- [x] ofiary: `def` i `sin` z danych, determinizm, rozkład grzechów wg wag (`test_victims.gd`)

## Otwarte pytania
- Rozdział `helper_class` dla Chciwości, Pychy, Zazdrości, Obżarstwa, Rozpusty – ROBOCZY.
- `sin_bonus` Wahadła (Gniew) i Zapadni (Chciwość) – ROBOCZE (Q3).
- Czy dymek ma reagować na każdy Wyrok (dziś tylko SIN MATCH, żeby nie zasypywać gracza)?

## M7
Zakład o Próbę (panel PLACE A BET): kurs z końcowego `trial_chance`, zakład zamraża HELP/HINDER i blokuje Pakt, przy Pakcie zakład zablokowany, rozliczenie w `close_trial` – `gamble.md` reguły 12–14. HINDER płaci przez `Run.spend_blood` (Q-044).
