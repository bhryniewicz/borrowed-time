# Propozycja 21.11.2026 – duszny run skaluje się do późnej gry; Alembik tylko dla dusznego; Jubiler

Status: **propozycja do pomiaru Analityka, `data/` bez zmian.** Wszystkie liczby ROBOCZE. Buduje na `propozycja_2026-11-20_perki_przezycia.md` (nakładać na jej overrides).
Zlecenie autora (21.11): duszny „im dalej w las, tym więcej”; Alembik dobalansowany tylko dla dusznego; nowa ofiara **Jubiler** – kryształy tylko po zabiciu. Ramy: krwawy = duszny co do trudności (wygrana 30–60 min), 50/50 ma być **trudniejszy**, wygrane dopiero po rozwinięciu Drzewa Blizn.
Plik pomocniczy: `propozycja_2026-11-21_duszny_skalowanie.overrides.json`. Badacz (`docs/research/tematy/duszny-skalowanie-alembik-jubiler.md`) – w chwili pisania nie istniał, nie uwzględniony.

## 1. Diagnoza (z pomiaru 20.11 + danych)

- Dusze skalują się (×3–×10), ale **nie mają ujścia**. Istniejące konwertery Dusze → czas/Lata są wąskie i się nasycają:
  - Okup: 8 stopni, `ransom_cap` max 0,40 – po kilku minutach kupiony do końca, potem Dusze leżą.
  - Hymn Chóru (`choir_join_sand_s` ≤ 60 × `_uses` ≤ 20): ograniczony liczbą Ocalonych.
  - Danina: Lata +2 co 90 s (potem coraz krócej, min 60 s) – to jest dziś **cały** stały dopływ Lat (`years.time_rates` = 0, D227), stąd ~2 Lata/min niezależnie od bogactwa.
  - Alembik: Dusze ×3 (45%) albo kryształy – żadne nie daje czasu ani Lat.
- `years_time_mult` jest **martwy** (mnoży 0). Nie używam go.
- Wygrana ≈ 110 Lat; przy ~2/min potrzeba ~55 min, a duszny żyje 15–23 min. Samo wydłużenie życia nie wystarczy – potrzebne źródło Lat powiązane z Duszami.

## 2. A. Pakiet na istniejących statach/kluczach (do pomiaru od razu)

Klucze (wszystkie istnieją dziś): `survivors.choir_network_pct`, `survivors.alembic_souls_mult`, `survivors.alembic_time_s`, `survivors.choir_slots_max` + `survivors.choir_seat_costs`, `tribute.souls_ratio`, perki `mercy_ledger`, `turned_glass`, `wax_seal` (tablice `effects`).

| klucz | baza | słaby | średni | mocny | co robi i dlaczego rośnie z czasem |
| --- | --- | --- | --- | --- | --- |
| `survivors.choir_network_pct` | 0 | 0,05 | 0,08 | 0,12 | dochód Chóru × (1 + x × liczba głów) – **kwadratowy** względem liczby Ocalonych, więc rośnie, im dłużej żyjesz i im więcej głów |
| `survivors.alembic_souls_mult` | 3 | 4 | 5 | 6 | Dusze ze „Dusze ×3” liczone od wyceny z chwili ocalenia (rośnie ×1,25 co 5 min) |
| `survivors.alembic_time_s` | 180 | 150 | 120 | 90 | więcej wyników z kotłów w jednym życiu |
| `survivors.choir_slots_max` / `choir_seat_costs` | 7 / 50-100-150-200 | – | 8 / +300 | 9 / +300, 400 | stały ujście Dusz w środku życia, siła sieci rośnie z głowami |
| `tribute.souls_ratio` | 0,6 | 0,5 | 0,45 | 0,4 | Danina w Duszach tańsza → duszny płaci każdą (stały +2 Lata co ≤ 90 s) |
| `mercy_ledger` Hymn | +15 s ×10 | +20 | +20 | +25 | Hymn: razem z `turned_glass` 40 / 45 / 55 s × 20 |
| `turned_glass` Hymn | +20 s ×10 | +20 | +25 | +30 | |
| `wax_seal` `choir_income_mult` | ×1,15 | – | ×1,25 | ×1,35 | (max statu 1,5) |

Szacunek (hipoteza, nie wynik): A sama daje duszny ~+25–40% życia i ~+0,3–0,5 Lat/min (Danina w Duszach). **Nie domyka** Dusze → czas, bo ujścia nasycają się; domykają je B i Lada (sekcje 3 i 5).

**Czemu nie wzmacniam 50/50 i krwawego:**
- `years.time_rates`, `tribute.paid_years`, `tribute.every_*`, `tribute.overpay_*`, `years_time_mult`: neutralne stylowo – dostałby je też 50/50 (4,3–4,5 Lat/min, 6/6 wygranych) i krwawy. Pominięte; potrzebne wersje „tylko Dusze” → sekcja Mechanik (`paid_years_souls`).
- `souls_mult`, `souls_mult_penance`, `choir_income_mult` ponad podane: więcej Dusz bez ujścia = nic (duszny umiera bogaty).
- Perki Klepsydry i kill-sand: krwawe, już w pakiecie 20.11.
- Ryzyko: Chór/Alembik/Danina dotykają też 50/50 (ma Ocalonych z Prób). **Sprawdzić:** gdy po pakiecie 50/50 wygrywa > 50% żyć, dołożyć blok `hamulec_5050_opcjonalny` (`resolve.trial_mult` 1,15 → 1,10). Alembik z sekcji 3 rozdziela tabele wg pochodzenia (Pokuta / Próba), więc nowe wyniki (Lata, piasek) dostaje tylko duszny.

## 3. B. Alembik dusznego

Dziś wyniki: Dusze ×3 / Kwarc / Granat / Onyks / Opal (kryształy też z Lady, Kopert i `quartz_seed`). Po zmianie kryształy **wychodzą z Alembiku** (będą z Jubilera, Lady, Kopert) – Alembik daje zasoby dusznego.

Nowa tabela (`tables_by_origin`; podgląd w `.overrides.json` → `alembik_tabela_po_wdrozeniu_B`):

| pochodzenie | kto | wyniki (%) |
| --- | --- | --- |
| **Pokuta** (duszny) | zwykły | Dusze ×3 35, **piasek** 35, **Lata** 25, **Blizna** 5 |
| | Szczególny | piasek 30, **Lata duże** 50, Blizna 20 |
| | Niewinny | **Lata duże** 50, Blizna 50 |
| **Próba** (50/50) | zwykły | Dusze ×3 95, Blizna 5 |
| | Szczególny | Dusze ×3 90, Blizna 10 |
| | Niewinny | Dusze ×3 70, Blizna 30 |

Wartości wyników (balance `survivors.*`):
- **piasek** = `round5(souls_value × alembic_sand_per_soul)` zaciśnięte do [`alembic_sand_min_s` 15, `alembic_sand_max_s` 120]; `souls_value` rośnie ×1,25 co 300 s ⇒ ten sam Ocalony daje w 30. min ok. 4× więcej niż na starcie (**skaluje się z czasem**, tak jak chce autor). Liczy się poza limitem zabójstw (wlew skończony, jak Hymn) – do potwierdzenia przez Mechanika.
- **Lata** `alembic_years` 3, **Lata duże** `alembic_years_big` 6.
- **Blizna** `alembic_scar` 1 (zastępuje 50% Blizny z Onyksu/Opalu, D6b; bez zmiany łącznej liczby Blizn z Alembiku: dziś ~(7+1)% × 50% = 4% zwykłych – tu 5%).
- Zysk: kocioł 90–120 s (mocny/średni), 3 kotły ⇒ do 1,5–2 wyników/min; Lata: 25% × 3 ≈ +0,75 Lat/wynik ⇒ ok. **+0,6–1,0 Lat/min** (hipoteza). Razem z Daniną w Duszach (+3 Lata, sekcja 5) duszny celuje w ~3–3,5 Lat/min (110 Lat w ~33–37 min).
- Tabela Próby (50/50): nic nie zyskuje, traci kryształy – zgodnie z celem „50/50 trudniejszy”.

## 4. C. Jubiler (`jeweler`)

Nowa **Szczególna ofiara** (6. po Zegarmistrzu, Kowalu, Lichwiarzu, Hazardziście, Kapłanie) – `VictimDef`, `is_rare = true`, `special_id = &"jeweler"`, `art_id = victim_jeweler` (nowe id `missing` → prośba do Grafika).

| pole | wartość | uwagi |
| --- | --- | --- |
| `weight_share` | **0,02** (5 × Szczególny 0,004) | cel: 1 Jubiler na ~6–8 min życia; sweep 0,01 / 0,02 / 0,04. **Mechanik potwierdza**, czy waga rzadkich jest względna w grupie `rare_pct_base` |
| `blood` / `souls` | 45 / 10 | wycena jak Ciężki; Krew dominuje (krwawe) |
| `work_time_mult` | 1,5 | dłużej na Maszynie – Jubiler „broni się”, kamienie leżą w głębi |
| `trial_points_add` | −10 | trudniej przeżyć Próbę (Szczególni mają ujemne punkty) |
| `trophy_special` | brak | zwykłe Trofeum po zabiciu |

Łup kryształów (**tylko zabicie na Wyrok**; `victims.jeweler_drop_on = verdict_kill`):
- 1 kryształ, `victims.jeweler_drop_weights`: Kwarc 50 / Granat 30 / Onyks 15 / Opal 5; 10% szans (`jeweler_extra_pct`) na drugi.
- Przesunięcie `crystal_find_mult` (CRUCIBLE) działa tak samo jak dziś: punkty z Kwarcu przechodzą na Granat/Onyks (**skala w głąb drzewka**).
- Onyks/Opal z Jubilera dają 50% Blizny (D6b; źródło przeniesione z Alembiku).
- **Ocalenie (Pokuta/Próba): nic.** Jubiler ocalony = zwykły Ocalony (Chór +5/20 s), bez kryształu i bez miejsca Szczególnego. **Śmierć w Próbie: nic** („kamienie poszły z nim”) – żeby 50/50 nie zyskał.
- Pokuta dusznego: Jubiler jest dla niego „stratą” – kryształy są krwawe; duszny może przenieść go na Wyrok (kosztem Dusz) – celowy dylemat.

Interakcje:
- **Passa / Krwawa Godzina:** zabicie liczy się normalnie.
- **Koryto:** wypełnia jak Ciężki (zabójstwo + wycena).
- **Szał:** ×1,5 Krwi, nie kryształów (kryształy „po zabiciu”, bez mnożników).
- **Garnet / Opal w Wyroku:** działają na Krew Jubilera jak zwykle.
- **Karty/Koperty:** bez interakcji; `crystal_brittle` (Kruchy Kryształ) działa przy wkładaniu, nie przy dropie.
- **Pomocnik Kat:** zabija Jubilera i łup trafia do magazynu (przy braku miejsca – jak kryształy z Lady, do potwierdzenia).
- **Lichwiarz/Kowal itd.:** bez zmian.

Teksty (do późniejszego `locale/strings.csv`):

| klucz | EN | PL |
| --- | --- | --- |
| `VICTIM_JEWELER_NAME` | JEWELER | JUBILER |
| `VICTIM_JEWELER_DESC` | Carries gems. Only a kill pries them loose. | Nosi kamienie. Wydrzeć je można tylko zabijając. |
| `VICTIM_JEWELER_SAY` | "Spare me, and I'll keep my stones." | „Oszczędź mnie, a zatrzymam kamienie.” |
| `ALEMBIC_RESULT_SAND` | Sand (+{s}) | Piasek (+{s}) |
| `ALEMBIC_RESULT_YEARS` | Years (+{n}) | Lata (+{n}) |
| `ALEMBIC_RESULT_YEARS_BIG` | Years (+{n}) | Lata (+{n}) |
| `ALEMBIC_RESULT_SCAR` | Scar (+1) | Blizna (+1) |

## 5. D. Potrzebne od Mechanika (nowe typy, pola, reguły)

1. **`data/alembic_table.json`**: struktura `tables_by_origin {penance|trial → common|special|innocent}`; nowe wyniki `sand`, `years`, `years_big`, `scar` (obecnie tylko `souls_x3` i id kryształu); `VictimInstance` musi pamiętać `origin_family` (Pokuta/Próba). Klucze balance: `survivors.alembic_sand_per_soul`, `alembic_sand_min_s`, `alembic_sand_max_s`, `alembic_years`, `alembic_years_big`, `alembic_scar`. Piasek: źródło `alembic` poza limitem C3; Lata: źródło `alembic` (HUD/zdarzenie `years_changed`, `source_cap_pct` – metryka over_cap); Blizna: `Meta.scars += 1`.
2. **`VictimDef` Jubilera** (`data/victims/jeweler.tres`) + `special_id jeweler`; zasada dropu: `victims.jeweler_drop_on` (`verdict_kill`), `jeweler_drop_weights`, `jeweler_drop_count`, `jeweler_extra_pct`; zdarzenie `crystal_dropped {source: jeweler}`; Blizna z Onyksu/Opalu przez `life.scar_sources`. Potrzebny wpis `planned` efektu/zdarzenia i potwierdzenie, jak liczone `weight_share` rzadkich.
3. **Danina w Duszach:** `tribute.paid_years_souls` (3; baza `paid_years` 2) – duszny dostaje więcej Lat za spłatę w Duszach, krwawy bez zmian. Opcjonalnie `tribute.overpay_souls_sand_s` osobno od Krwi (dziś `overpay_sand_s` jest wspólne).
4. **Lada – nowa pozycja `indulgence`** (Dusze → piasek, lustro Upustu): `section souls`, `price percent_of_souls` (`counter.indulgence_pct` 0,20, `_min` 150, `_step_pp` 0,10), efekt `add_sand_instant` `counter.indulgence_sand_s` 30, `counter.indulgence_uses` 8 na życie. Cena rośnie z zasobami (skaluje się z bogactwem dusznego), wynik stały; liczy się do limitu C3 jak Upust (do potwierdzenia). Teksty dopiszę po wdrożeniu (`COUNTER_INDULGENCE_*`).
5. **(opcjonalnie) `where {origin_family}`** w odczycie `choir_network_pct` / `choir_income_mult` tylko dla Ocalonych z Pokuty – hamulec 50/50 bez ruszania Prób.
6. Staty `ransom_cap` max 0,40, `choir_join_sand_s` max 60 / `_uses` max 20 – limity zostają, nic nie zmieniam.

Prośby do innych: **Grafik** – `victim_jeweler` (+ ikona `icon_victim_jeweler`, status `missing`); **Kustosz** – nazwa „Jubiler / Jeweler” do `SLOWNIK.md`, wpis do `DECYZJE.md` po akceptacji; **Analityk** – pomiar niżej.

## 6. Pomiar Analityka

Najpierw A (3 warianty × konta cheapest-24 i konto-pełne, style duszny / krwawy / 50/50; Skazaniec, pakiet P-103). Klucze do zmierzenia:
- `slaby`, `sredni`, `mocny` z `.overrides.json` (nałożone na overrides 20.11); osobno `hamulec_5050_opcjonalny`.
- Metryki: życie (med), wygrane, **Lata/min 5–10 / 20–30 / 30–45**, Dusze/min, **piasek dodany s/min 0–5 → 30–45** (cel: duszny nie spada z 52 do 17), udział Danina w Duszach w Latach, liczba głów Chóru w czasie, udział 50/50 wygranych.
Po wdrożeniu Mechanika (B/C): sweepy `alembic_years` 2/3/4, `alembic_sand_per_soul` 1,5/2/3, `victims/jeweler.weight_share` 0,01/0,02/0,04, `jeweler_drop_weights` Kwarc↔Granat, `counter.indulgence_sand_s` 20/30/45, `tribute.paid_years_souls` 3/4. Cel: duszny 30–45 min do wygranej na koncie ≥ 24 perki bez wygranych na koncie ≤ 8; 50/50 wygrywa rzadziej niż dziś (6/6).

## 7. Otwarte pytania do autora

1. Czy Alembik po Próbie (50/50) ma stracić kryształy i Lata (tylko Dusze ×3 i Blizny)?
2. Czy Jubiler może pojawiać się w Próbach, jeśli śmierć tam nic nie daje (czy ma w ogóle trafiać do Prób)?
3. Czy kryształy znikają całkowicie z Alembiku, czy zostawić rzadki Opal (np. 2%)?
4. Czy Danina w Duszach daje +3 Lata (zamiast +2) – ma to być widoczne liczbą w opisie Daniny?
