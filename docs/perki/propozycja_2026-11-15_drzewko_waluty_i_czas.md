# Propozycja 2026-11-15 · Drzewko Maszyny za waluty + więcej sposobów na czas + cele długości

Status: **zatwierdzona w całości → D255–D258 (autor 15.11.2026: „wariant A jest ok i możemy zaczynać”; przebudowa drzewka jako całości odłożona – Q-319)**. Numery P- nie nadano (propozycja wykonana jako D255–D258); stan danych: bez zmian w `data/` do wykonania Q-315/Q-316. Autor: Projektant perków. Numery P- nada Kustosz po akceptacji. Wszystkie liczby ROBOCZE (stroi Analityk).
Źródła: uwagi autora 15.11.2026; D228, D237, D238, D241; P-095, P-097, P-098; `sim/wyniki/2026-11-15-style-drzewko-{ceny,efekty,darmo}/`, `2026-11-14-z26-bilans-czasu/`; `data/balance.json` (`upgrade_tree`, `hourglass`, `counter`, `tribute`, `years`).

## 0. Diagnoza (3 zdania)

1. Drzewko w piasku to pułapka (P-097): boty wydają 420–530 s z 600 s na starcie, a to samo życie bez drzewka jest 1,6–4,2× dłuższe; cena ×0,5/×2 niczego nie zmienia – problem to waluta, nie liczba.
2. Krew leży niewydana (49–87%), a czas jest jedyną rzeczą, której gracz chce więcej – Krew nie ma dziś dobrego kursu na piasek.
3. Rachunek długości: `T = start / (odpływ − dochód)`. Dla 600 s i T = 60 min potrzeba **średniego netto-drenażu ≈ 0,17 s/s** (≈ 10 s/min). Baza to 0,60 s/s (tempo 0,85 − zabójstwa max 0,25) → ≈ 17 min bez inwestycji. Dźwignia to **krzywa drenażu w czasie życia** (0,60 na starcie → ~0,15 po 20. minucie), którą gracz sam obniża zakupami.

Typowe dochody z symulacji (życia 3–12 min, konta nowe/średnie; Krew/min | Dusze/min): krwawy ~190–450 | 60–200; duszny ~30–60 | 500–800; pol-na-pol ~110–200 | 150–400 (przy długich życiach ×3–5). Dusze ≈ 0,6 × dochód głównej waluty (zgodnie z `tribute.souls_ratio`).

## 1. Drzewko Maszyny płatne walutami

### 1.1 Rekomendacja (1–2 zdania)

Cena w **Krwi albo Duszach zależnie od gałęzi**, piasek tylko jako mała dopłata na NOTABLE i KEYSTONE; Drzewo Blizn bez zmian. Start życia z 0 walut daje naturalną blokadę – pierwszy węzeł dostępny po kilku pierwszych ofiarach, nie od startu.

### 1.2 Waluta per gałąź (obie ścieżki, F8)

| Gałąź (węzły) | Waluta | Uzasadnienie |
| --- | --- | --- |
| DRIVE (22) – tempo, DOUBLE, HELPER SPEED | **Krew** („teraz”) | napęd = natychmiastowa praca Maszyn |
| FLOOR (13) – Trofea, Ocalony, Alembik | **Krew** | Haki i Piec to „teraz”; razem 35 węzłów |
| SPRING (22) – BUILD, **BLOOD**, TRIAL | **Dusze** („później”) | premia do Krwi kupowana Duszami = napięcie „później kupuje teraz”; dobra ścieżka dla duszny/pol-na-pol |
| HOOK (13) – RARE, WAVES, SOULS, Okup | **Dusze** | Okup i Dusze to już ekonomia Dusz; razem 35 węzłów |

Podział 35 / 35. Ryzyko: krwawy ma tylko 60–200 Dusz/min, więc SPRING/HOOK będą dla niego wolne (to świadomie wymusza styl; Analityk mierzy czas do pierwszego NOTABLE per styl). Wariant B (odrzucony jako rekomendacja): wybór waluty przy zakupie – psuje czytelność i F8.

### 1.3 Krzywa cen (wyprowadzona z dochodów)

Zasada: **1 s dawnej ceny w piasku ≈ 2 Krwi ≈ 1,2 Dusz** (Dusze = 0,6 × Krew). Przy ~5 Krew/s głównego dochodu pierścień 0 to ~4–6 s dochodu, a ścieżka do NOTABLE (10 węzłów, dawne 270 s) ≈ 540 Krwi ≈ 2 min pełnego dochodu, czyli realnie minuta 6–10 życia (część Krwi idzie na Maszyny i Upust).

| Gałąź | k=0 | 1 | 2 | 3 | 4 | 5 | 6 | NOTABLE | KEYSTONE |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Krew, 7 pierścieni (DRIVE) | 20 | 30 | 50 | 80 | 130 | 210 | 335 | 240 | 600 |
| Krew, 4 pierścienie (FLOOR) | 20 | 30 | 50 | 80 | – | – | – | – | 600 |
| Dusze, 7 pierścieni (SPRING) | 10 | 20 | 30 | 50 | 80 | 125 | 200 | 145 | 360 |
| Dusze, 4 pierścienie (HOOK) | 10 | 20 | 30 | 50 | – | – | – | – | 360 |
| Dopłata piasku (s) | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **15** | **45** |

Wzór: Krew = `round5(20 × 1,6^k)`, Dusze = `round5(12 × 1,6^k)`. Sumy: Krew ≈ 4 550, Dusze ≈ 2 750, piasek 210 s (2 NOTABLE × 15 + 4 KEYSTONE × 45) – cała mapa to ~15 min pełnego dochodu głównej waluty, więc ma zająć większość wygranego runu (cel 60 min). Ceny nie drożeją z zakupem (jak dziś, `prices_grow` false).

**Dopłata piasku tylko na NOTABLE/KEYSTONE:** to jedyne węzły-decyzje (D3), tam „trochę czasu” ma sens jako wybór („czy stać mnie na 0:45 teraz”); 45 s = 7,5% startu, 15 s = 2,5%. Pierścienie 0–6 bez piasku – inaczej wraca pułapka P-097.

### 1.4 Gating startu

- Start z **0 Krwi i 0 Dusz** = naturalna blokada; pierwszy węzeł (20 Krwi / 10 Dusz) po kilku pierwszych ofiarach (~60 s życia – metryka dla Analityka, cel ≥ 45 s).
- Dodatkowy warunek **nie rekomenduję** (kolejna reguła do tłumaczenia). Wyjątek do rozważenia, tylko jeśli Analityk zobaczy zakup w pierwszych 30 s: pierścień 0 wymaga „co najmniej 1 przerobiona ofiara” (flaga z `victims_processed`).
- Uwaga: perki Blizn typu `grant_on_life_start` na Krew/Dusze dałyby start – dziś ich w danych nie ma; Projektant pilnuje, by żaden nie przekroczył ceny pierścienia 0 (20 Krwi).

### 1.5 Co z Drzewem Blizn

**Bez zmian.** Blizny (D226) to osobna waluta między życiami, cena `round((base + n) × 1,03^n)`. Nie mieszamy walut życia z Bliznami (F8). Opcjonalnie później perk „tańsze drzewko” (−10% cen) – nie teraz.

### 1.6 Wpływ na reguły i kod

Dla Mechanika:
1. `MachineNodeDef`: nowe pola `cost_blood: int`, `cost_souls: int` (jedno z nich > 0), `cost_sand_s` zostaje jako dopłata (0 dla zwykłych).
2. `balance.json → upgrade_tree`: `price_mode` nowa wartość `currency` (obok `formula`/`node`); `currency_by_branch {drive: blood, floor: blood, spring: souls, hook: souls}`; `cost_blood_base` 20, `cost_souls_base` 12, `cost_growth` 1,6 (bez zmian), `notable_cost_blood` 240 / `notable_cost_souls` 145, `keystone_cost_blood` 600 / `keystone_cost_souls` 360, `notable_sand_s` 15, `keystone_sand_s` 45. Aktualizacja walidatora (`cost_7` podgląd × waluta).
3. `UpgradeTreeSystem.buy()`: płatność przez `Run.spend` (Krew/Dusze) + piasek; powody odrzucenia w `GameAPI.decide` (`need_blood`, `need_souls`, `need_sand`); snapshot z trójką cen do UI i botów. Tryb `formula` zostaje do A/B Analityka.
4. `tools/data/gen_upgrade_nodes.py` – generuje pola walutowe (Reżyser tworzy, Projektant uruchamia) – wpis w KOLEJKA.
5. Boty (Analityk): reguła „kup węzeł, gdy stać po rezerwie Krwi na Maszyny” zamiast „wydaj piasek nad 120 s”.

Dla Grafika: chip ceny na zębatce i w tooltipie (ikona kropli / duszy + liczba, osobny mały chip piasku tylko na NOTABLE/KEYSTONE); kolor pierścienia/ramki wg waluty gałęzi (Krew / Dusze – tokeny z `Pal`); brak walutowej niewystarczalności = liczba na czerwono (jak Lada); legenda „RED = BLOOD, WHITE = SOULS” na ekranie THE MACHINE. Teksty: `UPG_PRICE_BLOOD/_SOULS/_SAND` (Projektant dopisuje po decyzji).

## 2. Nowe sposoby kupowania czasu (7)

Zasada limitów: **każde źródło ma twardy limit zakupów na życie** i rosnącą cenę, więc nie ma nieskończonego życia (D228 – patrz §2.2). Wszystkie jednorazowe wlewy (`add_sand_instant`); żaden nie zmienia `sand_rate_mult` ani nie obchodzi capów Próby/Ocalonego.

### 2.1 Katalog

| # | Nazwa EN / PL | Gdzie | Koszt | Efekt | Limit / życie | Kod |
| --- | --- | --- | --- | --- | --- | --- |
| T1 | **Hour Vial / Fiolka Godziny** | Lada | 100 Krwi, ×1,5 za zakup (100, 150, 225, 340, 510, 765) | +0:30 piasku | 6 (≤ 3:00) | `counter_items.json` nowy wpis `hour_vial`, efekt `add_sand_instant`; **zamówienie** |
| T2 | **Soul Wick / Knot Duszy** | Lada | 60 Dusz, ×1,5 (60, 90, 135, 205, 305, 455) | +0:30 piasku | 6 (≤ 3:00) | j.w., `soul_wick` |
| T3 | **Overpay / Nadpłata** | przyciski Daniny (`PAY ×2`) | 2 × kwota Daniny, jedną walutą lub mieszanie (P-094) | zwykła spłata (+2 lata) **i** +0:10 piasku | 6 (≤ 1:00); tylko w oknie spłaty | `GameAPI.decide pay_tribute {overpay:true}`; `TributeSystem.pay(overpay)`; **zamówienie** |
| T4 | **Hour on Credit / Godzina na Kredyt** | Lada | 0 | +1:00 piasku teraz; **następne 2 Daniny kosztują +50%** (dług jawny w HUD, spłacany samoistnie) | 2 (≤ 2:00), nie gdy trwa dług | nowy stat `tribute_amount_mult` (mult, 1,0) + `delayed`/`timed` z katalogu; **zamówienie** |
| T5 | **Choir Hymn / Hymn Chóru** | drzewko, FLOOR, `extra` węzła SURVIVOR k=3 (bez nowego węzła) | w cenie węzła | każdy Ocalony wchodzący do Chóru **+0:15** piasku | 10 (≤ 2:30) | `event_hook` na `survivor_to_choir` + `add_sand_instant`; licznik `once_per_life`-owy ładunki (`charges`); **zamówienie** statu `choir_hymn_charges` albo `charges` z katalogu |
| T6 | **Long Night / Długa Noc** (karta `pact`, Czerwona Koperta, rzadkość 4) | karta Losu | cena Koperty | +3:00 piasku; **kara:** następne 2 Daniny +50% (jak T4) | 1 na życie (talia 1 sztuka) | `FateCardDef kind=pact`, efekty j.w.; bez Kajdan (E2); zawartość Koperty ukryta (E2) |
| T7 | **Ash Hourglass / Klepsydra z Popiołu** | perk Blizn (gałąź `victims`, III wolne – decyzja autora, bo to nowa pozycja) lub Łaska | cena perka wg D226 | spalenie Trofeum w Piecu: **+0:10** piasku | 5 (≤ 0:50) | `event_hook` na `trophy_burned` + `add_sand_instant`; **zamówienie** zdarzenia |

Obie ścieżki: Krew (T1, T3 częściowo), Dusze (T2, T5), neutralne (T4, T6, T7). Czytelny koszt alternatywny: Fiolka vs Maszyna/węzeł, Nadpłata vs rezerwa na następną Daninę, Kredyt vs droższe Daniny.

### 2.2 D228 – dochód nie przekracza odpływu

- Wlewy skończone: max **ok. 15:00 piasku na życie**, gdyby wszystko kupić do limitu (T1 3:00 + T2 3:00 + T3 1:00 + T4 2:00 + T5 2:30 + T6 3:00 + T7 0:50 = 15:20); realnie ~⅓ tego. Przy runie 60 min to ≤ 0,25 s/s średnio, w praktyce ~0,08.
- Ceny rosną ×1,5, więc przy 5–8 Krew/s główne źródła (T1, T2) kończą się opłacalnością po 4.–5. zakupie; niewydana Krew zostaje ujściem Maszyn/drzewka.
- **Konflikt do rozwiązania razem z P-095:** dziś węzeł `hook_rc_3` (cap zabójstw 30 + Okup −40%) daje netto-drenaż 0,10 i ogon > 900 s. Wlewy T1–T7 **zastępują** tę dźwignię: rekomendacja **P-095 wariant A** – cap zabójstw zostaje 15 s/min (`hook_rc_3` extra 0, węzeł dalej daje limit Okupu), a czas kupuje się Krwią/Duszami. Wtedy drenaż w pełnej inwestycji ≈ 0,60 − (Okup 0,25–0,40 × 0,85 …) ≈ 0,15–0,25 s/s – dokładnie okno z §0.
- Nowe wlewy **nie liczą się** do `kill_bonus_cap_s_per_min` (to nie zabójstwa); ich sufit to limity zakupów. Jeśli Analityk zobaczy saldo > 0 w stosie, pierwsza dźwignia to ×1,5 → ×1,7 albo limit 6 → 4, nie osłabianie wszystkiego.

## 3. Cele długości

| Cel | Dźwignie (kolejność) | Co mierzy Analityk |
| --- | --- | --- |
| **Każde życie ≥ 10 min** (nowe konto, bez drzewka) | start 600 s (jest); drenaż bazowy 0,60 → 600 / 0,60 = 17 min – gdy bot nie przepala piasku. Dźwignie gdyby < 10 min: `tribute.miss` kara, `kill_bonus_s` 1 → 1,5; tempo bazowe nie tykać. | mediana i p10 `life_length_s` na kontach nowe/średnie × 3 style; udział żyć < 10 min (cel p10 ≥ 540 s) |
| **Wygrany run ≈ 60 min** (Scena Demona; dziś ok. 30 min w długich życiach) | (1) krzywa drenażu 0,60 → ~0,17 zakupami (T1–T7 + Okup + drzewko); (2) tempo Lat – `years.time_rates` jest dziś `[[0, 0.0]]` (Lata tylko ze źródeł), więc długość runu = Próg 100 / (Daniny co 90 → 60 s × +2 lata ≈ 1,6–2 lat/min) ≈ 50–60 min – sprawdzić, czy ten rytm nie jest wąskim gardłem; dźwignie: `tribute.paid_years`, `every_s`, `circles[1].threshold`; (3) rampa cen drzewka tak, by pełna mapa (≈ 15 min dochodu) kończyła się w 40.–50. minucie | `life_length_s`, `net_drain_s_per_s` w oknach 5 min (cel 0,60 → ≤ 0,25 do min 20), źródła piasku (udział T1–T7 / zabójstwa / Okup), `years_per_min`, czas do pierwszego NOTABLE per styl (cel 6–10 min), `krew_niewydana` i `dusze_niewydane` przy śmierci (cel < 30%), `time_to_win_s`, odsetek runów wygranych na koncie późnym, brak `infinite_life` (saldo piasku < 0 w 100% przebiegów) |
| Krwawy i duszny w podobnym czasie do Progu | ceny Dusz × 0,6 (jak wyżej); jeśli duszny wolniejszy o > 20% – ×0,5 lub SPRING na Krew | `time_to_threshold_s` per styl (cel D7 35–45 min) |

Scenariusze do zamówienia u Analityka: (a) `upgrade_tree.price_mode=currency` vs piasek (po wdrożeniu); (b) sweep `cost_growth` 1,4/1,6/1,8 i mnożnik cen ×0,7/×1/×1,4; (c) każde T1–T7 osobno + stos, na kontach nowe/średnie/późne, 3 style, 8 seedów, nadpisanie `hook_rc_3.extra[0].value=0`; (d) pomiar P-098 po zmianie walut (Prasa/Hartowanie osiągalne w życiu 5–7 min?); (e) wynik: życie +X% i saldo piasku.

## 4. Tabela źródeł czasu (po zmianie)

| Źródło | Typ | Dochód / limit | Status |
| --- | --- | --- | --- |
| Start | wlew | 600 s (D238) | jest |
| Zabójstwa `kill_bonus_s` | strumień | cap 15 s/min (max 30) | jest; rekomendacja: zostaje 15 (P-095 A) |
| Krew → piasek `blood_to_sand_s` (Z10) | strumień | liczy się do capu zabójstw | jest |
| Okup (Dusze) | obniża odpływ | cap −15% … −40% | jest |
| Upust Krwi | wlew | +0:15 / zakup, cena rosnąca | jest |
| Lombard Ciała (D249) | wlew | 6 części, razem 1:52 + Głowa 5:00 | jest |
| Perki Blizn (Sand Reserve itd.) | start | `start_sand` | jest |
| Karty Losu `time` | wlew | losowe | jest |
| Danina (kara) | ujemny | −30 s dochodu | jest |
| **T1 Fiolka Godziny** | wlew (Krew) | 6 × 0:30 | nowe |
| **T2 Knot Duszy** | wlew (Dusze) | 6 × 0:30 | nowe |
| **T3 Nadpłata Daniny** | wlew (Krew+Dusze) | 6 × 0:10 | nowe |
| **T4 Godzina na Kredyt** | wlew + dług | 2 × 1:00 | nowe |
| **T5 Hymn Chóru** | strumień-ładunki | 10 × 0:15 | nowe |
| **T6 Długa Noc** | karta pact | 3:00 + dług | nowe |
| **T7 Klepsydra z Popiołu** | strumień-ładunki | 5 × 0:10 | nowe |

## 5. Zamówienia

**Mechanik (KOLEJKA):** (1) pola `cost_blood`/`cost_souls`/`cost_sand_s` w `MachineNodeDef`, `price_mode=currency`, `currency_by_branch`, nowe klucze `upgrade_tree.*` (§1.6), walidator, snapshot cen, powody `need_blood/need_souls/need_sand`; (2) pozycje Lady `hour_vial`, `soul_wick`, `credit_hour` (w `data/counter_items.json`); (3) `pay_tribute {overpay}` i stat `tribute_amount_mult` (mult 1,0, owner `tribute`); (4) zdarzenia `survivor_to_choir`, `trophy_burned` w `API.md` (jeśli ich brak) i licznik ładunków dla T5/T7 (`charges` z katalogu); (5) wpisy `planned` dla brakujących typów; (6) `tools/data/gen_upgrade_nodes.py` – pola walutowe.
**Grafik:** chipy cen (kropla / dusza / klepsydra) na zębatce i w tooltipie, kolor wg waluty, legenda THE MACHINE; trzy wiersze Lady (T1, T2, T4); przycisk `PAY ×2` Daniny; pasek długu w HUD (Kredyt/Długa Noc); ikony `icon_item_hour_vial`, `icon_item_soul_wick`, `icon_card_long_night` (`missing`, zbiorcza prośba po decyzji).
**Analityk:** scenariusze z §3; metryki `net_drain_s_per_s`, `time_to_first_notable_s`, niewydana Krew/Dusze; regresja P-095/P-098.
**Kustosz:** numery P-, wpis w `docs/perki/02` (§1, §2.1: waluta zamiast piasku, zakaz „piasek stoi” zastąpiony D237), `mechaniki/10`/`08` (Lada), `DECYZJE` po akceptacji; `balans.md` (ceny drzewka w walutach).

## 6. Pytania do autora (z rekomendacją)

1. **Podział walut:** DRIVE + FLOOR za Krew, SPRING + HOOK za Dusze (35/35)? *Rekomendacja: tak* (alternatywa: wybór waluty przy zakupie – gorsza czytelność).
2. **Dopłata piasku** tylko na NOTABLE (15 s) i KEYSTONE (45 s), reszta czysto walutowa? *Rekomendacja: tak.*
3. **Pakiet długości:** przyjąć razem (a) P-095 wariant A (cap zabójstw 15 s/min, `hook_rc_3` bez +15), (b) czas kupowany walutami T1–T7 (limity z §2), (c) cel „drenaż 0,60 → ~0,17 s/s” jako miarę długości runu 60 min? *Rekomendacja: tak – zlew Krwi i długość życia rozwiązują się jednym ruchem.*

Odrzucone w tej propozycji: odblokowanie schematów dla czasu (S5); nowy stały dochód piasku (łamie D228); sprzedaż Blizn za czas (zabiera trwały postęp); drzewko „za Blizny” (miesza warstwy).
