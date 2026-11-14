# Ocaleni, Chór, Alembik, pomocnicy – zawartość (M6)

Zasady: `../mechaniki/06_ocaleni_chor_alembik.md`, `../mechaniki/07_pomocnicy.md`. Liczby: `data/balance.json → survivors`, `helpers`, `counter.hire_*`; `data/alembic_table.json`, `data/choir_specials.json`. **Wszystkie liczby ROBOCZE** (strojenie: Analityk, Q-118, Q-122). Teksty: `locale/strings.csv` (EN na ekranie, PL tłumaczenie). Demon oszukuje w słowach, nigdy w liczbach.

## 1. Perki gałęzi Pomocnicy i Pact of the Flock (M6 → `implemented`)

| id | EN / PL | Poz. | Blizny | Efekt | Czytelnik (M6) |
| --- | --- | --- | --- | --- | --- |
| `quick_recruit` | QUICK RECRUIT / SZYBKA REKRUTACJA | I | 10 (było 5 – P-080) | `recruit_cost_mult ×0.8` (0:15 → 0:12) | `HelperSystem.recruit_cost_s()` |
| `steady_hand` | STEADY HAND / PEWNA RĘKA | II | 14 (było 9 – P-080) | `helper_machine_speed_mult ×1.1` – Maszyna z pomocnikiem pracuje 10% szybciej (D224; było `helper_speed_mult`, przyprowadzenie 2 s → 1,8 s) `# ROBOCZE` | `MachineSystem.speed` |
| `one_stays` | ONE STAYS / JEDEN ZOSTAJE | III ★ | 16 (P-037 A, było 38) | `flag helper_carryover` → `Meta.carried_helper` | `HelperSystem.start_life`, `carry_helper` |
| `third_hand` | THIRD HAND / TRZECIA RĘKA | IV | 26 | `helper_slots_start +1` (2 → 3) | `HelperSystem.slots()` |
| `pact_of_the_flock` | PACT OF THE FLOCK / PAKT TRZODY | Pakt | 60 | start z 1 pomocnikiem (`choice` → `choose_perk_option` `executioner`/`confessor`), `survivor_chance_mult ×1.5`; cena: `envelope_price_blood_mult ×1.25` (czytelnik M8), `rings_start −1` | `HelperSystem.start_life`, `ResolveSystem`, Zsyp |

Opisy: bez liczb pochodzących z `balance.json` (usunięte „0:12 zamiast 0:15”, „HELPERS 0/3” – zmieniały się razem z `helpers.*`). Zostaje tylko własna wartość perka (20%, 10%, +1, ×1,5, 25%) – `PerkDef` nie ma jeszcze `desc_args` (Q-111, M8). Opcja Paktu na Drzewie: `PERK_PACT_OF_THE_FLOCK_OPTION_FMT` = `HELPER · {class}` (`{class}` = `HELPER_<CLASS>_NAME`) – do podpięcia w tooltipie (Grafik, Q-120).

Obie ścieżki: Kat (Krew – Wyrok, utrzymanie Krwią, najem za Krew) i Spowiednik (Dusze – Pokuta, najem za Dusze, utrzymanie piaskiem); perki gałęzi działają na obie klasy jednakowo.

## 2. Pomocnicy – teksty

| Klucz | EN |
| --- | --- |
| `HELPER_EXECUTIONER_DESC` | Drags heavy sinners to Verdicts and Trials: more Blood, worse odds, paid in Blood. |
| `HELPER_CONFESSOR_DESC` | Leads light sinners to Penance and Trials: better odds, paid in sand. |

Bez liczb (`HelperDef` nie ma `desc_args`; konkretne ±10 pkt, +15% Krwi i utrzymanie pokazuje UI z `snapshot`).

## 3. Kwestie demona (`TUT_FIRST_*`, M6)

Bez liczb w tekście (licznik karty i czas sączenia pokazuje UI): `SURVIVOR`, `AUTO_CHOIR`, `CHOIR`, `ALEMBIC`, `ALEMBIC_READY`, `RECRUIT`, `HELPER_WAITING`, `UNPAID`, `THRESHOLD`, `HIRE`. Wcześniejsze „Fifteen seconds” / „Three minutes” usunięte – zmiana `survivors.decide_s` / `alembic_time_s` nie wymaga już poprawki tekstu.

## 4. Alembik – tabela i tooltip (`data/alembic_table.json`, P3)

| Rodzaj | Dusze ×3 | Kwarc | Granat | Onyks | Opal |
| --- | --- | --- | --- | --- | --- |
| zwykły (`common`) | 45 | 30 | 17 | 7 | 1 |
| Szczególny (`special`) | – | – | 60 | 30 | 10 |
| Niewinny (`innocent`) | – | – | – | 70 | 30 |

Liczby bez zmian (kamień P3, ROBOCZE). Format tooltipu (karta Ocalonego `ALEMBIC`, ekran Alembiku):

- wiersz: `ALEMBIC_TABLE_ROW_FMT` = `{result} {pct}%` – `{result}` = `ALEMBIC_RESULT_<WYNIK>`, `{pct}` = waga z `preview.table` / `snapshot.alembic.tables`;
- Dusze: `ALEMBIC_RESULT_SOULS_FMT` = `SOULS ×{mult}` (`{mult}` = `snapshot.alembic.souls_mult`); `ALEMBIC_RESULT_SOULS_X3` zostaje jako krótka nazwa;
- łączenie: `ALEMBIC_TABLE_SEP` (` · `), kolejność od największej wagi; pozycje z wagą 0 pomijane.

Przykład: `SOULS ×3 45% · QUARTZ 30% · GARNET 17% · ONYX 7% · OPAL 1%`.

## 5. Szczególni w Chórze (`data/choir_specials.json`, P2 – działają od M7)

| special | EN (`CHOIR_SPECIAL_<ID>_DESC`) | Efekt |
| --- | --- | --- |
| `clockmaker` | Sings for time, not Souls: +{sand} sand every {every}. | `add_sand_instant 5` co 60 s |
| `smith` | Hammers instead of singing: +{scrap} Scrap every {every}. | `add_scrap 5` co 120 s |
| `usurer` | Counts your Souls: +{pct}% of them every {every}, at most {cap}. | `souls_interest 0.05`, cap 25, co 60 s (`planned` M7) |
| `gambler` | Whispers to the coin: +{pts} pts survival in every Trial, cap {cap}%. | `trial_survive_add +5` (cap `resolve.trial_survive_cap` nietykalny) |
| `priest` | Absolves your recruits: recruiting a Survivor costs no sand. | `recruit_cost_mult ×0` (UI `FREE`, D89) |

`desc_args` w każdym wpisie: liczby równe wartościom w `effects` (TextFmt nie czyta `@effects.0.value` – prośba do Mechanika, Q-120). Hazardzista bez słowa „zakład” (D2).

## 6. One Stays – czy 38 Blizn jest wart? (P-037 – rozstrzygnięte: opcja A, 16)

**Rozstrzygnięcie (04.11.2026, Reżyser wg D83):** opcja A – cena 38 → **16** w `data/perks/one_stays.tres`; gałąź Pomocnicy 78 → 56, drzewo 772 → 750 bazowo (1333 → 1311 z dopłatą). Pomiar Analityka (Q-120) nadal obowiązuje; przy skoku mocy > 1,8× wraca opcja B (24). Niżej uzasadnienie sprzed decyzji.

**Anomalia ceny:** wszystkie III ★ w gałęziach kosztują 16 (Borrowed Minute, Quartz Seed, Remembered Drawing, Richer Damned, Free Reroll), a One Stays 38 – drożej niż IV tej samej gałęzi (Third Hand 26). Gałąź Pomocnicy kosztuje razem 78 Blizn, pozostałe 52–53.

**Wartość:** perk daje pomocnika od 0:00 zamiast po pierwszym Ocalonym (rekrutacja 0:15 piasku + trzeba trafić Próbę / Pokutę II+) albo najmie (100 Krwi/Dusz, każdy następny ×1,5). Warunkowy: działa tylko, gdy pomocnik żył przy końcu poprzedniego życia; z Paktem Trzody = 2 pomocników na start. Rachunek „na papierze”: oszczędność ≈ 0:15 piasku albo 100 waluty + 1–3 min automatyzacji wcześniej – porównywalne z Borrowed Minute (+1:00 raz na życie, 16). 38 Blizn to prawie połowa dobrego życia (80–90) za węzeł, który na drodze do Third Hand i zbiegów (Mercy Ledger, Prayer Bones) trzeba kupić – blokuje całą gałąź automatyzacji.

**Opcje:** A) 38 → **16** (jak inne III ★; drzewo 772 → 750 bazowo) – rekomendacja; B) 38 → 24 (pomiędzy, gdy Analityk pokaże skok mocy > 1,8×); C) zostawić 38 do pomiaru. Warunek akceptacji A: Analityk – bot `automation`, życia 4–10, z/bez One Stays; „życie +X%” ≤ 60%, skok mocy ≤ 1,8× (Q-120 → Analityk). Wpis: `DECYZJE.md` §7 P-037 (rozstrzyga Reżyser wg D83).
