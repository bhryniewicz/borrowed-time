# Klucze, pomieszczenia i Pokój Ofiary (`rooms`)
Status: zaimplementowana (logika; UI po stronie Grafika)
Zakłada: D-084 (Pokój Ofiary minimalny, pomieszczenia = zakładka/panele), D-040 (Sala Prób inną drogą niż perk), D-050/D-057 (klucz Warsztatu przejmuje etap 5), D-068 (skalowanie do `start_sand`). Rozstrzygnięcia autora do planu M8 (2026-10-27): Pokój dostępny zawsze po kluczu, kary z tabeli (ROBOCZE), `requires_perk`, `KEY_OWNED`, bez nowych autoloadów.
Źródło: KONCEPT §10 · PLAN M8 (AC: każdy klucz coś realnie odblokowuje; Pokój Ofiary respektuje „krew ograniczona”)

## Decyzja gracza
Gracz wybiera, czy oddać część ciała za piasek teraz, bo kara zostaje do końca życia (droższa budowa, nawracanie, mniej piasku z Dusz albo szybszy piasek). Klucze: na co wydać Blizny (perk KEYS), skoro ten sam klucz może wypaść z Koperty.

## Jak działa (dla gracza)
Klucze otwierają cztery pomieszczenia na zakładce POMIESZCZENIA. Warsztat sam wyrabia części. Archiwum to Kronika kart. Sala Prób pokazuje, jak każdy grzech wypada w każdej Próbie. Kaplica to Pokój Ofiary: każdą z czterech części (palec, ucho, oko, dłoń) oddajesz najwyżej raz na życie. Dostajesz piasek od razu, a kara trwa do śmierci. Przed decyzją widzisz, ile piasku dostaniesz i jak zmieni się stat. Klucz zostaje na zawsze.

## Reguły (dla kodu)
1. Id pomieszczenia = id klucza: `workshop`, `chapel`, `trial_room`, `archive` (`Rooms.ROOMS`). Otwarte ⇔ `Meta.has_key(id)`; klucz jest trwały (zapis, nowe życie).
2. Źródła klucza: perk `PerkDef.grants_keys` (przy `buy_perk`; `apply_perks` dopełnia brakujące klucze posiadanych perków – migracja starych zapisów) i karta `UnlockKey(key_id)`. Oba wołają `Meta.add_key` (idempotentne).
3. Perk, który daje **tylko** klucze i wszystkie są już w `Meta.keys` → `PerkState.KEY_OWNED`: niekupowalny, a dla kolejności tierów liczy się jak posiadany.
4. Funkcje:
   - `workshop` → etap 5 automatyzacji: `AutomationSystem.is_stage_unlocked(STAGE_WORKSHOP)` = `Meta.has_key(&"workshop")`. Stat `automation_workshop` usunięty (M8); stare zapisy z `workshop_key` dostają klucz w `apply_perks`.
   - `chapel` → `SacrificeSystem` (reguły 5–10).
   - `trial_room` → `Rooms.trial_room_rows()` i `queue_trial_preview()`; bez klucza `[]`. Szansa z `ResolveSystem.base_trial_chance*` – te same składniki co `trial_chance` (bez HELP/HINDER). Tylko wiedza, bez bonusu.
   - `archive` → `Rooms.is_unlocked(&"archive")`; UI otwiera Kronikę tylko wtedy. `Meta.record_card` działa zawsze (nic nie przepada).
5. Części: `SacrificeDef` w `data/sacrifice/`. Każda najwyżej raz na życie (`Run.sacrificed`).
6. Oddanie: piasek `Hourglass.add_sand(sand_for(id), &"sacrifice")`, kara `Run.add_modifier(&"sacrifice:<id>", penalty_stat, penalty_add, penalty_mult)`. `Run.reset_life` zdejmuje karę (źródło bez prefiksu `perk:`).
7. Blokady (`block_reason`): `unknown`, `locked` (brak klucza), `life_over`, `taken`, `busy` (pauza `&"gamble"` – hazard, w tym Ostatnia Szansa).
8. Okno Pokoju: `open_room()` → `Hourglass.push_pause(&"sacrifice")` (jedna na raz), `close_room()` → `pop_pause`. Oddawać można też bez okna (intencja nie wymaga pauzy).
9. Pokój nie dotyka `Run.last_chance` – „raz na życie” Ostatniej Szansy bez zmian; dostępny zawsze (bez warunku alarmu).
10. Logika nie czyta `Settings.blood_full`. Tryb krwi zmienia tylko ikonę (`SacrificeDef.icon` / `icon_reduced`, `icon_for(blood_full)`) i efekty UI.
11. Odnogi drzewka: `PerkDef.requires_perk` ≠ `&""` = perk spoza siatki 8×3 (np. „Okaleczony zysk” po `chapel_key`). Kupno wymaga perka-rodzica (albo `KEY_OWNED` rodzica). `DB.perks_in_branch` ich nie zwraca, a `LifeSystem.perk_extras(parent)` – tak.

## Wzory
- piasek = round(`sand_ratio` × `Run.stat(start_sand)` × (`sacrifice_sand_mult` + `sacrifice_sand_per_part` × liczba części oddanych wcześniej w tym życiu))
- kara: stat = (baza + Σ add) × Π mult, przycięte do zakresu `Balance` (zwykła warstwa modyfikatorów)

## Parametry
| Parametr | Wartość | Gdzie | Perki? |
| --- | --- | --- | --- |
| sacrifice_sand_mult | 1.0 | Balance | tak |
| sacrifice_sand_per_part | 0.0 | Balance | tak („Okaleczony zysk”) |
| palec `finger` | 0.20 × start_sand (36 s) · `build_cost_mult` ×1.25 | SacrificeDef | nie |
| ucho `ear` | 0.25 (45 s) · `conversion_step_cost_s` ×1.3 | SacrificeDef | nie |
| oko `eye` | 0.35 (63 s) · `soul_sand_value` ×0.8 (szanse zostają widoczne) | SacrificeDef | nie |
| dłoń `hand` | 0.60 (108 s) · `sand_rate` ×1.15 | SacrificeDef | nie |

Wszystkie ROBOCZE (sekundy przy `start_sand` = 180).

## Zdarzenia i sygnały
| Nazwa | Ładunek | Kiedy | Kto słucha |
| --- | --- | --- | --- |
| Events.key_unlocked | key_id | nowy klucz (perk/karta) | UI: kłódki zakładki POMIESZCZENIA |
| Events.part_sacrificed | part_id, sand | po oddaniu (piasek i kara już działają) | UI: animacja / opatrunek, HUD |
| Events.sacrifice_changed | – | oddanie albo nowe życie | UI: plakietki kar w HUD |
| Events.sacrifice_room_toggled | open: bool | okno Pokoju otwarte/zamknięte | UI |

## Przypadki brzegowe
- Klucz z karty, gdy perk już kupiony → `add_key` zwraca false, nic się nie dubluje; `UnlockKey.is_redundant()` = true.
- Perk z kluczem kupiony przed M8 (stary zapis) → `apply_perks` na starcie życia nadaje klucz.
- Oddanie w pauzie okna → piasek dodany, piasek nie płynie aż do `close_room`.
- Śmierć przy otwartym oknie niemożliwa (pauza); po śmierci `open_room` = false.
- Kara dłoni (`sand_rate`) i perki tempa składają się mnożnikowo; clamp do zakresu `Balance`.

## Potrzeby UI (dla Grafika)
Zakładka POMIESZCZENIA: 4 wiersze (`Rooms.ROOMS`, `name_key`/`desc_key`), kłódka wg `is_unlocked`, „SKĄD KLUCZ” z `key_sources`. Kaplica: 4 przyciski – `sand_for`, kara z `penalty_of` (before → after) i `penalty_key`, stan ODDANE / powód blokady (`SACRIFICE_BLOCK_*`). Ikona `icon_for(Settings.blood_full)`; krew ograniczona = bez rozbryzgu. Sala Prób: tablica `trial_room_rows` + `queue_trial_preview`. Archiwum: `ChroniclePanel` tylko z kluczem. Drzewko: stan `KEY_OWNED`, odnogi `perk_extras`.

## Testy
- [x] każdy klucz: bez klucza zablokowane, po `add_key` działa, po `start_new_life` i zapisie/wczytaniu nadal (`test_rooms_keys.gd`)
- [x] etap 5 ignoruje stary stat (`test_rooms_keys.gd`)
- [x] krew pełna = ograniczona: ten sam piasek i kara (`test_sacrifice.gd`)
- [x] `sand_for` / `penalty_of` = faktyczna zmiana; raz na życie; kara znika w nowym życiu; bonus za część; pauza; `busy`/`life_over`; Ostatnia Szansa nietknięta (`test_sacrifice.gd`)
- [x] `grants_keys`, `KEY_OWNED`, migracja, `requires_perk` (`test_perk_grants_keys.gd`); siatka 8×3 bez odnóg (`test_perk_def.gd`)

## Otwarte pytania
- Stawka „część ciała” w Grze z Demonem – poza M8 (D-084, przeróbka mechanik).
- Czy Sala Prób ma pokazywać Próby bez znanego schematu (dziś: wszystkie Próby z danych).
