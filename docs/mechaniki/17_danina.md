# 17 · Danina (demon żąda Krwi albo Dusz)

**Stan na:** 2026-11-14 · **Kanon:** `../DECYZJE.md` D214 (Danina istnieje), D225 (liczby), D227 (Lata z Daniny zamiast z czasu), D228 (przyciski zapłaty nad panelami bez pauzy), D223 (pozycja Lady „Danina” usunięta), D212 (dymek demona), D213 (czas leci)
**Źródła:** plan przeglądu `docs/przeglad_13_11/plan/borrowed-time-plan-zmian.md` §8 Z24, §9; raport Analityka Z26 (`sim/wyniki/2026-11-14-z26-bilans-czasu/`); SLOWNIK §25 (`demon_tribute`).
**Liczby robocze** – `data/balance.json → tribute.*` (zatwierdzone przez autora 14.11.2026, robocze do M13), `ui.demon_type_cps`, `ui.demon_hold_s`.
**Kamień:** przegląd 13.11 (Z24 – zaimplementowane: logika `TributeSystem`; dymek i przyciski – Grafik) · status: zaimplementowana (logika)

---

## 1. Idea w jednym akapicie

Co półtorej minuty demon przychodzi po swoje: zapowiada się 30 s wcześniej („TRIBUTE IN 0:30”; feedback autora 14.11.2026 – było 10 s), a licznik do następnej Daniny jest widoczny cały czas, potem żąda **Krwi albo Dusz** – kwoty, która odpowiada ok. 30 s twojego bieżącego dochodu. Masz 15 s, gra nie stoi. Zapłacisz – dostajesz **+2 lata** (od D227 to główne źródło Lat, bo czas już ich nie daje) i demon jest zadowolony. Nie zapłacisz – zabiera **piasek** (0:20, a za drugim razem z rzędu 0:40) i jest zły. Im więcej lat, tym częściej przychodzi (−5 s co 10 lat, nie częściej niż co 60 s). Decyzja gracza: **czym zapłacić (Krew = teraz, Dusze = później – F8) i czy w ogóle płacić**, bo kwota ucieka z budżetu na Maszyny i Ladę, a brak zapłaty kosztuje czas.

## 2. Zasady szczegółowe

### 2.1 Parametry bazowe

| Parametr | W kodzie | Wartość | Gdzie w danych | Źródło |
| --- | --- | --- | --- | --- |
| Rytm | `every_s` | 90 s | `tribute.every_s` | D225 |
| Przyspieszenie | `every_step_s` / `every_step_years` | −5 s co 10 lat (`Run.years_peak`) | `tribute.*` | D225 |
| Najczęściej | `every_min_s` | 60 s | `tribute.every_min_s` | D225 |
| Zapowiedź | `announce_s` | 30 s przed żądaniem (było 10 s – decyzja autora 14.11.2026 (feedback), ROBOCZE) | `tribute.announce_s` | D225 |
| Okno decyzji | `decide_s` | 15 s, gra nie stoi | `tribute.decide_s` | D225 |
| Kwota | `income_s` × dochód/s | 30 s dochodu | `tribute.income_s` | D225 |
| Okno dochodu | `income_window_s` | 60 s (na starcie: czas, który minął) | `tribute.income_window_s` | D225 |
| Przelicznik Dusz | `souls_ratio` | 0,6 (dochód: Dusze / 0,6; cena w Duszach = 0,6 × Krew) | `tribute.souls_ratio` | D225 |
| Minimum | `min_blood` / `min_souls` | 25 Krwi / 15 Dusz | `tribute.*` | D225 |
| Spłata | `paid_years` | +2 lata | `tribute.paid_years` | D225, D227 |
| Kara | `miss_penalty_s()` | (20 s + 5 s × (n − 1)) × 2 od drugiej z rzędu, max 120 s; n = numer Daniny w życiu | `tribute.miss_base_s` 20, `miss_step_s` 5, `miss_streak_mult` 2, `miss_max_s` 120 | D248 (zastępuje 20/40 z D225) |
| Próg kary | `miss_floor_s` | kara nie schodzi poniżej 0:05 | `tribute.miss_floor_s` | **ROBOCZE (Mechanik)** – jak `curse_floor_s`, D83 |
| Nastrój | `mood_paid` / `mood_missed` | +1 / −1 | `tribute.*` | D225 (kierunek); licznik – ROBOCZE |
| Wyłącznik | `enabled` | true | `tribute.enabled` | ROBOCZE (testy, sweepy) |

### 2.2 Reguły dla kodu (`TributeSystem`, `scripts/systems/tribute_system.gd`, `Run.tribute`)

1. **Zegar = zegar piasku.** System nie tickuje w pauzie `Hourglass` (`runs_in_pause = false`) – licznik Daniny stoi, gdy stoi piasek (ekrany decyzji). Zatrzymana Klepsydra z karty (`stop_for_ticks`) **nie** jest pauzą – Danina leci (ROBOCZE).
2. **Kolejność ticku:** `… → envelopes → schematics → tribute → demon → tutorial → life`.
3. **Rytm:** po starcie życia i po każdym rozstrzygnięciu `left_ticks = s_to_ticks(interval_s())`, `interval_s = max(every_min_s, every_s − every_step_s × floor(years_peak / every_step_years))`.
4. **Stany:** `idle` → (`left ≤ announce_s`) `announced` → (`left ≤ 0`) `demanded` → spłata albo czas minął → `idle`.
5. **Zapowiedź:** `tribute_announced {n, in_s, interval_s, years}`; dymek `DemonSystem.say(KIND_TRIBUTE, DEMON_TRIBUTE_SOON, type_s + ui.demon_hold_s, {s})` – zwykły czas kwestii (feedback 14.11.2026); odliczanie do żądania pokazuje plakietka Daniny w UI (`run.tribute.next_s`).
6. **Żądanie:** kwota z `quote()` – dochód/s = (Σ Krew + Σ Dusze / `souls_ratio`) z kubełków 1 s z ostatnich `income_window_s` (okno = min(60, czas na zegarze Daniny), liczą się tylko przychody `currency_changed.delta > 0`), Krew = max(`min_blood`, zaokr. do 5(dochód/s × `income_s`)), Dusze = max(`min_souls`, zaokr. do 5(`souls_ratio` × Krew)). Bez wzrostu za kolejną (D225). `tribute_demanded {n, blood, souls, deadline_s, income_per_s, miss_streak, can_blood, can_souls}`; dymek `DEMON_TRIBUTE_DEMAND {blood, souls}` z `ttl` = okno.
7. **Spłata:** akcja `pay_tribute {currency}` (tylko w stanie `demanded`) → `Run.spend`, `YearsSystem.add_years(paid_years, tribute)` (`years_changed {source: tribute}`), seria braków = 0, `mood += mood_paid`, `tribute_paid {n, currency, amount, years, mood_delta, mood, left_s, paid}`; dymek zdjęty, kwestia `DEMON_TRIBUTE_PAID` (rodzaj `event`, `cause: tribute`).
8. **Brak spłaty:** po `decide_s` → seria +1, `Hourglass.remove_sand(miss_penalty_s(), tribute, floor miss_floor_s)` (D248), `mood += mood_missed`, `tribute_missed {n, blood, souls, sand_lost, sand_requested_s, streak, mood_delta, mood, missed}`; kwestia `DEMON_TRIBUTE_MISSED`.
9. **Dymek:** rodzaj `tribute` – jak oferta: wypiera bieżący dialog (wraca na początek kolejki), stoi w pauzie, poza limitem `demon.speech_gap_s`, `ttl` bez czasu pisania; nie przechodzi na kolejne życie (`carry_over`).
10. **Koniec życia** w oknie: nic (Danina przepada bez kary).
11. **Dług (D256, decyzja autora 15.11.2026 (D255+)).** `debt: Array[float]` – mnożniki kwoty kolejnych żądań. Efekt `tribute_debt {count, mult}` albo `sand_on_credit {value, count, mult}` (Godzina na Kredyt z Lady, karta Długa Noc) dopisuje `mult` na pozycjach 0…count−1 (istniejąca pozycja: `+= mult − 1` – dwa długi +50% = +100%) → `tribute_debt_added {source, count, mult, debt, debt_left}`. Przy każdym żądaniu zdejmowana jest pozycja 0 (`tribute_demanded.debt_mult`) – **także gdy Danina nie zostanie zapłacona** (dług „spłaca się samoistnie”, ROBOCZE, Mechanik). Kwota żądania = `quote(debt_mult)` × stat `tribute_amount_mult` (mult 1,0, 0,5–3; perki/Kajdany). Danina wyłączona (`tribute.enabled` false) → efekty długu zwracają false (Kredyt `no_tribute`, karta → `fallback_card`).
12. **Nadpłata (D256 T3).** `pay_tribute {currency, overpay: true}` – kwota × `tribute.overpay_mult` (2; jedna waluta), zwykła spłata (lata, nastrój, seria) **i** `Hourglass.add_sand(overpay_sand_s 0:10, tribute_overpay)` – poza limitem zabójstw; najwyżej `overpay_limit` (6) na życie (`why limit`). Mieszanie walut (P-094) – poza tym zakresem.

### 2.3 Stany

| Stan | Wejście | Wyjście | Zdarzenie |
| --- | --- | --- | --- |
| `idle` | start życia / po rozstrzygnięciu | `left ≤ announce_s` | – |
| `announced` | zapowiedź | `left ≤ 0` | `tribute_announced` |
| `demanded` | żądanie | `pay_tribute` / `left ≤ 0` | `tribute_demanded`, potem `tribute_paid` / `tribute_missed` |

## 3. Przypadki brzegowe i interakcje

- **Pauza** (Budowa, Lada, Koperta, Kajdany…): Danina stoi razem z piaskiem; dymek Daniny też.
- **Brak waluty:** akcja `pay_tribute` z `why_disabled: no_currency` dla waluty, której brakuje; jeśli brakuje obu – nie da się zapłacić, kara po czasie.
- **0 piasku:** kara zatrzymuje się na `miss_floor_s` (0:05) – Danina sama nie zabija (ROBOCZE).
- **Start życia:** pierwsza Danina po pełnym interwale (90 s); kwota z dochodu od początku życia, minima 25/15.
- **Lata a próg Kajdan:** +2 lata mogą przekroczyć próg Niepokoju – kolejność jak przy każdym `add_years`.
- **Oferta demona (schematy, Drobny Druk) w trakcie:** Danina czeka w kolejce za ofertą; przyciski zapłaty działają z `run.tribute` niezależnie od dymka (D228).
- **Zapis życia:** stan `TributeSystem` w zapisie (generyczny `SaveCodec`).
- **Pozycja Lady „Danina”** – usunięta (D223).
- **Dług a brak spłaty (D256):** pozycja długu przepada razem z żądaniem; kara piaskiem liczona normalnie (bez mnożnika długu). Kredyt niedostępny, dopóki kolejka długu niepusta.
- **Nadpłata przy 0 piasku:** nie dotyczy – zapłata w oknie żądania, piasek dodawany od razu.

## 4. Na ekranie

- Licznik stały (feedback 14.11.2026): `run.tribute.next_in_s` (do następnego żądania; 0 w trakcie), `cycle_s`, `progress` (0–1), `announce_s`, `announced`, `demanded` – UI pokazuje odliczanie przez cały cykl (Grafik).
- Dymek demona na środku dołu (D212): zapowiedź `TRIBUTE IN 0:30` (`DEMON_TRIBUTE_SOON`), potem żądanie z dwoma przyciskami `PAY · N` (Krew) i `PAY · N` (Dusze) i paskiem odliczania 15 s (`alarm`).
- Przyciski zapłaty dostępne **nad każdym panelem, który nie pauzuje** (D228) – czytają `run.tribute`, wołają `GameAPI.decide({id: pay_tribute, params: {currency}})`.
- D256: przycisk `PAY ×2` (`ACTION_PAY_TRIBUTE_OVERPAY`) – `run.tribute.overpay_blood/_souls`, `can_overpay_blood/_souls`, `overpaid`/`overpay_limit`, `overpay_sand_s`; pasek długu w HUD – `run.tribute.debt_left`, `debt_next_mult` („następne N Danin +X%”).
- Szczegóły odczytów: `API.md` §4.12, §4.14.

## 5. Dane i kod

| Element | Nazwa | Opis |
| --- | --- | --- |
| System | `TributeSystem` (`scripts/systems/tribute_system.gd`, `Run.tribute`) | `tick()` poza pauzą, `start_life()`, `interval_s()`, `income_per_s()`, `quote()`, `can_pay(cur)`, `price(cur)`, `pay(cur)`, `to_json()`, `settle(summary)` |
| `balance.json` | `tribute.*` | §2.1 |
| Akcja | `pay_tribute {currency: blood|souls}` (kind `tribute`) | koszt `{blood|souls: N}`, `why_disabled` `no_currency`; poza oknem akcji nie ma (`decide` → `not_available`); `preview {years, deadline_s}` |
| Zdarzenia | `tribute_announced`, `tribute_demanded`, `tribute_paid`, `tribute_missed`, `tribute_debt_added` (D256) | §2.2 |
| D256 | `pay_tribute {currency, overpay: true}`; efekty `tribute_debt`, `sand_on_credit`; stat `tribute_amount_mult`; `tribute.overpay_mult/overpay_sand_s/overpay_limit` | §2.2 p. 11–12, `API.md` §4.14 |
| Snapshot | `run.tribute` | `{enabled, state, left_s, total_s, next_s, deadline_s, blood, souls, quote, income_per_s, interval_s, n, paid, missed, miss_streak, mood, can_blood, can_souls}` |
| Podsumowanie | `summary` | `tribute_demanded`, `tribute_paid`, `tribute_missed`, `tribute_paid_blood`, `tribute_paid_souls`, `tribute_sand_lost_s` |
| Teksty | `ACTION_PAY_TRIBUTE`, `DEMON_TRIBUTE_SOON/DEMAND/PAID/MISSED` | `locale/strings.csv` |

## 6. Samouczek

Brak osobnej flagi (ROBOCZE) – zapowiedź Daniny sama tłumaczy. Kandydat: `FIRST_TRIBUTE` przy pierwszym `tribute_demanded` (do decyzji, Q-251).

## 7. Co sprawdza Analityk

| Metryka | Jak | Alarm, gdy |
| --- | --- | --- |
| Udział spłaconych | `tribute_paid` / `tribute_demanded` | < 50% u zestrojonego bota (kwota za wysoka) |
| Kwota vs dochód | `tribute_demanded.blood` / (`income_per_s` × 60) | > 0,6 dochodu na minutę |
| Waluta spłaty | `tribute_paid.currency` | jedna waluta > 80% (F8) |
| Lata z Daniny | Σ `years_changed{source: tribute}` / Próg | inne niż raport Z26 (×0,95–1,2) |
| Piasek stracony | Σ `tribute_missed.sand_lost` | > 10% długości życia |
| D256: Nadpłaty i dług | `tribute_paid {overpay}`, `summary.tribute_overpaid`, `tribute_overpay_sand_s`; `tribute_debt_added`, `tribute_demanded.debt_mult` | saldo piasku z wlewów T1–T7 > 0 w stosie (D228) |

## 8. Poza MVP / odrzucone

„45 s dochodu i +15% za każdą kolejną” (sekcja 9 planu) – zastąpione przez D225. Pozycja Lady „Danina” (`counter.tribute`) – usunięta (D223).

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Danina istnieje | D214 |
| Liczby | D225 |
| Lata z Daniny | D227 |
| Przyciski nad panelami bez pauzy | D228 |
| Jedna Danina | D223 |

## 10. Testy

- [x] rytm 90 s, zapowiedź 30 s przed (feedback 14.11; było 10 s) (stan `announced`, dymek `tribute`), żądanie z oknem 15 s (`test_tribute_system.gd`)
- [x] interwał −5 s co 10 lat, min 60 s
- [x] kwota: minima 25/15; (120 Krwi + 60 Dusz) / 60 s × 30 s; Dusze = 0,6 × Krew; tylko przychody
- [x] `pay_tribute blood` → koszt, +2 lata (`source: tribute`), `mood_delta` +1, stan `idle`, brak akcji po zapłacie
- [x] `pay_tribute souls`, `no_currency`, `not_available` poza oknem
- [x] brak spłaty −20 s, drugi z rzędu −40 s, seria
- [x] pauza zatrzymuje zegar Daniny; D227 – lata nie rosną z czasem; snapshot `run.tribute`
- [x] D256 (`test_time_for_currency.gd`): Kredyt → dług [1,5, 1,5], `debt_active`, dwa żądania +50%, pozycja zdjęta także bez spłaty, limit 2; Długa Noc (ścieżki `cards.*`) i sumowanie długów; `tribute_amount_mult`; Nadpłata 2× + 0:10 poza limitem zabójstw, `{currency}` = zwykła spłata, `limit`
