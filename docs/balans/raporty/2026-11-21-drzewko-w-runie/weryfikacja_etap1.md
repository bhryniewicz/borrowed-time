# Drzewko w runie v2 – weryfikacja etapu 1 (Analityk, Q-332, 22.11.2026)

**Werdykt:**

- Ceny i struktura D269 dotrzymują limitów czasu: wlewy, czas stały, cykl i Gniazda mają duży zapas, więc w etapie 1 drzewko nie grozi nieskończonym życiem.
- Pierwszy zakup przesunął się na 1–1,5 min, zakupów jest o połowę mniej, a duszny przestał tracić na drzewku.
- Krwawy i 50/50 nadal tracą ok. 12% życia. U krwawego to wyłącznie wydatek Dusz, które powinny iść na czas: z rezerwą Dusz u bota wychodzi ≥ 1,0.
- 50/50 przekracza limit Krwi (+37…+79%).
- ŁAŃCUCH OKUPU jest zablokowany dla dusznego przez DZIESIĘCINĘ KRWI.
- KEYSTONE są martwe i nie da się ich ożywić ceną.

`[sim]`. Gra: HEAD `ebe9815` plus niezacommitowany etap 1 D269 (kopia zamrożona; `data/` i `scripts/` w kopii były identyczne z repo w chwili startu). Etap 1 to 64 węzły: 40 kupowalnych, 24 `planned`.

Przebiegi:

- `sim/wyniki/2026-11-22-macierz-perki-drzewko/` – 450 żyć. Siatka: 3 konta (`perki-0`, `perki-cheapest-16`, `perki-cheapest-31`) × 5 polityk drzewka × 3 boty (krwawy, duszny, 50/50) × 10 seedów (8000–17000).
- `sim/wyniki/2026-11-22-d269-stare-drzewko/` – 120 żyć, ten sam kod HEAD ze starym drzewkiem (70 węzłów, D255). Konta 0 i 16 perków, polityki `brak` i `profil`, te same seedy. Życia bez drzewka są identyczne co do sekundy w obu kopiach, więc różnica między wersjami pochodzi tylko z drzewka.
- `drzewko/d269_wady` (A-T2) i `drzewko/d269_weryfikacja_*` (propozycje) – sekcje 4 i 5.

Polityki drzewka:

| Polityka | Co kupuje bot |
| --- | --- |
| `brak` | nic |
| `profil` | gałęzie z `sim/boty`: krwawy SPRING+DRIVE, duszny HOOK+FLOOR, 50/50 DRIVE+SPRING+HOOK |
| `wszystko` | dowolną gałąź |
| `krew` | tylko węzły za Krew |
| `dusze` | tylko węzły za Dusze |

Bot kupuje najtańszy dostępny węzeł i wydaje 50% nadwyżki. Liczby zakupów i obowiązkowości to więc dolna granica rozsądnej gry, nie gra człowieka. Ilorazy liczone są parami (ten sam seed i to samo konto, wariant / `brak`). Podaję medianę [q25–q75] z 30 par (20 par przy porównaniu ze starym drzewkiem).

Czego symulacja nie pokazuje: czytelności typów płytek, frajdy z wyboru, czasu namysłu człowieka (bot nie robi pauz).

## 1. Wyniki vs cele

| Kryterium | Cel | Nowe drzewko (etap 1) | Stare drzewko (19.11 → 10 seedów) | Światło |
| --- | --- | --- | --- | --- |
| Życie z drzewkiem / bez (`profil`, 20 par) | ≥ 1,0 | krwawy **0,88** [0,70–1,10] · duszny **1,06** [0,91–1,10] · 50/50 **0,88** [0,67–1,19] | 0,88 · 0,91 · 0,77 | żółte |
| To samo, 3 konta, 30 par | ≥ 1,0 | 0,88 · 1,01 · 0,85; `krew`: 1,04 · 1,03 · 0,93; `dusze`: 0,84 · 0,92 · 0,93 | – | żółte |
| Pierwszy zakup (mediana) | ≥ 45 s | 59 s · 87 s · 75 s; < 45 s w 33% / 3% / 7% żyć | 14 · 22 · 31 s (100% / 90% / 100% < 45 s) | zielone (krwawy żółte) |
| Zakupy na 10 min życia (`profil`) | 10–15 | 15 · 8 · 19 | 26–27 · 18 · 38–45 | żółte (50/50 za dużo, duszny mało) |
| Wydatek na drzewko (A-T4, Krew + Dusze) | 20–35% | `profil` 16% · 12% · 16%; `wszystko` 22% · 21% · 18% | 26% · 14% · 34% | żółte |
| Podaż (ofiary przy pierścieniach na minutę) | ≤ ×1,3 | ×0,99 · ×1,07 · **×1,32** (q90 ×1,4 · ×1,1 · ×3,3) | ×0,98 · ×1,11 · ×1,27 | żółte (50/50) |
| Dochód Krwi | ≤ +40% | ×1,00 · ×1,02 · **×1,37**; `wszystko` ×1,21 · ×1,29 · **×1,71**; `krew` 50/50 **×1,79** | ×1,03 · ×1,00 · ×1,03 | czerwone (50/50) |
| Dochód Dusz | ≤ +40% | ×1,17 · ×1,08 · ×1,24; maks. ×1,36 | ×1,08 · ×1,04 · ×1,19 | zielone |
| Złom zdobyty / min | ≤ +50% | mediana ×0,95–1,19, q90 ×1,6 (`wszystko`) | ×0,87–1,01 | zielone (etap 1) |
| Wlewy skończone z drzewka | ≤ 3:00 | maks. **2:00** (Hymn Chóru; DYWIDENDA STRACHU jest `planned`) | 1:45 | zielone |
| Czas stały z drzewka | ≤ 0,07 s/s | maks. **0,009 s/s** (UKRADZIONA GODZINA) | 0,009 | zielone |
| Cykl Maszyn (A-T6) | ≥ −25%, min 0,25 | maks. −17% (OLIWIARKA −5% + PRZECIĄŻENIE −12%) | −43% | zielone |
| Gniazda z drzewka | ≤ +2 | maks. +2 | +1 | zielone |
| Okup / Ocalenie / rzadcy / Trofeum / Alembik | 0,40 / +15 / +5 / +30 / −30% | 0,40 / +9 / +3 / +10 / −10% | – | zielone |
| Netto-drenaż piasku (D258) | 0,60 na starcie → ≤ 0,25 do 20. min | 0–5 min **0,6–1,4 s/s**, 5–10 min **0,5–1,3**; `profil` ≈ `brak` | to samo | czerwone (ale nie przez drzewko) |
| Życie bez drzewka, konto nowe (D258) | p10 ≥ 540 s | krwawy 492 · duszny 471 · 50/50 504 | to samo | czerwone (nie drzewko) |
| Odrzucone akcje / kupione `planned` | 0 / 0 | 0 / 0 | 0 | zielone |
| `hook_bonus_each` (DOJRZAŁE HAKI „+5% do +8%”) | baza 0,05 + 0,03 | baza 0,05 (`trophies.hook_bonus`, żaden perk nie rusza), węzeł +0,03 = 0,08 | – | zielone |

Wygrane: 8 na 450 żyć, wszystkie 50/50 na kontach 16 i 31 perków (32–37 min), w tym 1 bez drzewka. Krwawy i duszny: 0.

## 2. Co działa

- **Ceny D269 zrobiły swoje.** Pierwszy zakup przesunął się z 14–31 s na 59–100 s. Zakupów jest o połowę mniej (krwawy 27 → 12 w życiu), a wydatek mieści się w 12–22% walut. Wybór zaczął mieć znaczenie.
- **Duszny przestał tracić na drzewku:** 0,91 → 1,06 (konta 0/16) i 1,01 na 3 kontach. 50/50 traci mniej: 0,77 → 0,88.
- **Limity czasu są bezpieczne** z dużym zapasem: wlewy 2:00, czas stały 0,009 s/s, cykl −17%, Gniazda +2. W etapie 1 nie ma ryzyka nieskończonego życia od drzewka.
- **Złom:** przy węzłach etapu 1 przepływ w limicie.
- **Kontrakt `planned`:** 0 zakupów i 0 odrzuceń. Planowane węzły przelotowe nie blokują torów.

## 3. Co nie działa

1. **Drzewko nadal skraca życie krwawego i 50/50 (0,85–0,88).** W 60–70% par życie jest krótsze niż bez drzewka.
   - Polityka „tylko Krew” daje ≥ 1,0 u krwawego (1,04) i dusznego (1,03).
   - Polityka „tylko Dusze” daje 0,84 u krwawego, 0,92 u dusznego i 0,93 u 50/50.
   - Wniosek: **Dusze wydane na drzewko to Dusze zabrane czasowi** (Okup, spłata Daniny). Krew ma więcej ujść, więc wydatek boli mniej. Weryfikacja: sekcja 5.
2. **ŁAŃCUCH OKUPU (`hook_dr_3`) stoi za DZIESIĘCINĄ KRWI (`hook_dr_2`).**
   - Jedyny sąsiad `hook_dr_3` po stronie huba to `hook_dr_2` (Krew, „czoło fali = Zatwardziały”). To węzeł przeciw Pokucie, a CIĘŻKA RĘKA `hook_dr_1` jest `planned`.
   - Duszny kupuje ŁAŃCUCH w 27% żyć (`profil`), przy polityce „tylko Dusze” w 0%. A to najważniejszy węzeł D258 dla dusznego.
3. **50/50 bierze z drzewka najwięcej:**
   - Krew ×1,37–1,79, ponad limit +40%;
   - podaż ×1,32, pośrednio przez większy Tłum z Lady;
   - 19 zakupów na 10 min;
   - jedyne wygrane.
   
   To kłóci się z decyzją autora z 20.11 („50/50 trudniejszy”).
4. **Martwe węzły (< 5% żyć z zakupem, wszystkie polityki):**

   | Węzeł | Udział żyć |
   | --- | --- |
   | TYGIEL `floor_keystone` | 1,4% |
   | ŻELAZNE SZCZĘKI `spring_keystone` | 2,2% |
   | PRASA KRWI `spring_so_3` | 3,9% |
   | OSTATNIE NAMASZCZENIE `spring_so_4` (za PRASĄ) | 3,9% |

   KEYSTONE za 1 500 Krwi / 900 Dusz + 0:45 jest poza zasięgiem w życiu 8–15 min. Bot zostawia 120 s rezerwy, a dopłata 0:45 też go hamuje.
5. **Obowiązkowe (A-T3):**
   - u każdego bota ≥ 90% żyć to pierścienie 0–1 jego gałęzi;
   - pierwszy zakup to KOCIOŁ `floor_ch_0` (48%) i MOCNA DŹWIGNIA `drive_bs_0` (25%).
   
   To artefakt reguły „najtańszy”, a nie dowód obowiązkowości. Rozstrzygnie zestrojony bot (M13).
6. **D258 (drenaż 0,6–1,4 s/s do 10. minuty, p10 życia < 540 s)** jest czerwony niezależnie od drzewka. Drzewko nie jest dźwignią czasu i tak ma zostać (limity §5). Cel D258 trzeba domknąć poza drzewkiem.

## 4. Węzły z wadą (A-T2)

Metoda: `drzewko/d269_wady*`. Polityka to „ścieżka + węzeł” i porównuję ją z samą ścieżką, parami po seedach, licząc tylko życia, w których węzeł kupiono.

Na koncie nowym bot nie dochodzi do pierścieni 2–4 w ogóle (0 zakupów w 10/10 życiach), dlatego pomiar zrobiłem na koncie 31 perków.

| Węzeł (wada) | Styl | Kupiony | Krew/min | Dusze/min | Życie | EV |
| --- | --- | --- | --- | --- | --- | --- |
| PRZECIĄŻENIE WYROKU `drive_tm_3` | krwawy | 1/10 | ×0,98 | ×0,96 | ×1,03 | brak danych |
| CIASNA PIWNICA `drive_bs_3` | krwawy | 5/10 | ×0,99 | ×0,99 | ×1,00 | ≈ 0 |
| OBCIĄŻONA SAKIEWKA `spring_pr_2` | krwawy | 8/10 | ×0,99 [0,91–1,02] | ×1,00 | ×0,99 | ≈ 0 |
| PRZECIĄŻENIE POKUTY `drive_tm_4` | 50/50 | 10/10 | ×0,98 [0,84–1,15] | ×1,02 [0,86–1,09] | ×1,00 [0,86–1,09] | ≈ 0 |
| OSTATNIE NAMASZCZENIE `spring_so_4` | 50/50 | 7/10 | ×0,98 | ×0,92 [0,86–0,97] | ×0,99 | < 0 |

Światło: **żółte**. Żaden węzeł z wadą nie ma wyraźnego EV > 0 – ani premia, ani wada nie ruszają dochodu o więcej niż ±3%. Duszny do węzłów z wadą za Krew w DRIVE nie dochodzi wcale (0% żyć), więc „EV < 0 dla przeciwnego stylu” jest spełnione tylko trywialnie.

Pełne rozstrzygnięcie wymaga zestrojonego bota, który celuje w węzeł (M13). Do tego czasu A-T2 uznaję za niedowiedzione.

## 5. Weryfikacja propozycji

Wszystkie warianty to pary z `profil` macierzy na tych samych seedach i kontach (0 i 16 perków, 20 par). Determinizm sprawdzony: m10 216/216. Jedna zmiana na wariant, dane gry nietknięte – nadpisania tylko w pamięci.

| Wariant (nadpisanie) | Bot | Życie / `profil` | Inne | Werdykt |
| --- | --- | --- | --- | --- |
| Bot oszczędza Dusze (`reserve_souls` 300, zachowanie bota) | krwawy | **×1,18** [1,03–1,30], 80% par > 1 → ≈ ×1,03 vs bez drzewka | Dusze/min ×0,85, Krew ×1,07 | drzewko krwawego przestaje skracać życie, gdy Dusze idą na Okup i Daninę |
| j.w. | duszny | ×0,95 [0,88–1,17] | Dusze ×0,82 | u dusznego nie pomaga (Dusze to jego waluta drzewka) |
| ŁAŃCUCH OKUPU bez DZIESIĘCINY (`upgrade_nodes/hook_dr_3.neighbors` + `hook_dr_1`) | duszny | ×1,00 [0,99–1,01] | ŁAŃCUCH 40% → **85%** żyć, stopnie Okupu 3 → 5 | dostęp naprawiony, życie bez zmian (w życiu 11 min Okup 4–8 nie zdąży się zwrócić) |
| DZIESIĘCINA bez efektu (`upgrade_nodes/hook_dr_2.value` 0 – górna granica cięcia) | 50/50 | ×1,00 | Krew / bez drzewka ×1,84 → **×1,64** (konta 0/16) | ¼ nadwyżki Krwi 50/50; nadal > +40% |
| j.w. | krwawy / duszny | ×1,00 | bez zmian | DZIESIĘCINY prawie nie kupują |
| KEYSTONE ×0,6 (`keystone_cost_blood` 900, `_souls` 540) | wszyscy | ×1,00 | udział KEYSTONE bez zmian (0 / 0 / 15%) | **cena nie jest dźwignią** – blokuje zasięg (koniec toru; pierścień 4 w 9 z 12 torów `planned`) |
| Pierścień 0 Dusz 35 → 50 (`ring_cost_souls[0]`) | krwawy | ×1,00 | pierwszy zakup < 45 s: 35% → 20%, mediana 58 → 117 s | nie osiąga ≤ 10%; duszny dostaje pierwszy zakup 100 → 181 s – **nie rekomenduję** |
| j.w. | duszny / 50/50 | ×0,98 / ×1,01 | – | – |

## 6. Nie do zmierzenia w etapie 1

Te kontrole czekają na etap 2 (Q-333):

- A-T1 – węzły warunkowe aktywne ≥ 30% u stylu docelowego;
- podaż przy czterech warunkach „+1” (oczekiwane ×1,31–1,45);
- ZATOR (`wave_lost_share` ≤ 15% – metryka gotowa);
- ZMIANA NOCNA (pętla w alarmie);
- NADGODZINY i ZŁOM Z KOŚCI (Złom > +50%);
- DYWIDENDA STRACHU (wlewy 3:00).

Węzły warunkowe, które da się kupić już w etapie 1 (`floor_hk_2`, `spring_bl_3`, `spring_pr_3`), to hooki zdarzeń bez stanu `active`.

## 7. Regresja

`sim/scenariusze/regresja/m10_drzewko` (9 botów × 4 warianty × 3 seedy × 2 życia, determinizm) → `sim/wyniki/2026-11-22-m10-drzewko/`: **PRZECHODZI**.

- 216/216 żyć bez odrzuceń.
- Reset drzewka działa w 216/216.
- `bez` = 0 zakupów.
- Bot z polityką kupuje 1–40 węzłów; 0 kupionych `planned`.
- Piasek drzewka ≤ 10% piasku życia (same dopłaty).
- DRAGNET = 0; DOUBLE: częstość − szansa = +0,58 pp (próg ± 1 pp).

Nowy punkt odniesienia (konto nowe, seedy 1–3, życie 1, drzewko / bez):

| Bot | Drzewko | Bez | Zakupów |
| --- | --- | --- | --- |
| krwawy | 426 s | 584 s | 10 |
| duszny | 422 s | 503 s | 7 |
| 50/50 | 583 s | 599 s | 16 |
| chciwy | 427 s | 511 s | 12 |

Pozostałe regresje (m0–m9, m11, m12, v3) nie były powtarzane. Logika poza drzewkiem się nie zmieniła: życia `brak` są identyczne co do sekundy z HEAD `ebe9815`, a `scripts/systems` i `scripts/sim` w kopii są równe repo z 22.11.

Wymagana jest za to jedna zmiana w ich scenariuszach. Izolacja od drzewka (`nadpisania_stale`) dostała `upgrade_tree.price_mode: formula`, bo od D255 bot losowy kupował w nich węzły. Pierwsze uruchomienie po tej poprawce zmieni punkty bota losowego.

## 8. Silnik

- `tools/sim/metrics.py`: ŁAŃCUCH OKUPU → `hook_dr_3`, PIERWSZY ODLEW → `drive_bs_1`, nowe metryki `first_cast_bought`, `tree_spent_blood/_souls`, `tree_spend_share(_blood/_souls)`, `upgrade_planned_bought`, `upgrades_purchasable_n`, `victims_arrived_per_min`, `wave_lost_n/_share`, `scrap_gained_by_source/_per_min`, `tree_infusion_s`, `stolen_hour_sand_s/_rate`, `sand_drain_by_phase`. `spent_*` w `upgrade_installed` jest narastające – suma liczona z `cost_*`.
- `sim/boty/chciwy.json`: `nodes: [drive_bs_0, drive_bs_1]`. Pozostałe profile mają tylko gałęzie i działają bez zmian.
- Scenariusze:
  - `macierz/macierz_perki_drzewko` (przepisany pod D269);
  - `drzewko/d269_stare_drzewko`, `d269_wady`, `d269_weryfikacja_{krwawy,duszny}`;
  - `regresja/m10_drzewko`: `bez` = ceny 10^6, kontrola `planned`, DRAGNET = 0, próg piasku 10%.
- **Izolacja od drzewka w regresjach m2–m9 i v3 nie działała od D255.** Samo `cost_base` nie zatrzymuje trybu `currency`, przez co bot losowy kupował węzły. Poprawione na `price_mode: formula` + `cost_base`.

## 9. Propozycje (do `DECYZJE.md` §7 → P-105; dane zmienia Projektant po decyzji autora)

1. **ŁAŃCUCH OKUPU osiągalny bez DZIESIĘCINY KRWI.**
   - Zmiana: `data/upgrade_nodes/hook_dr_3` `neighbors` `[hook_dr_2, hook_dr_4]` → `[hook_dr_1, hook_dr_2, hook_dr_4]`, albo zamiana miejscami `hook_dr_2` ↔ `hook_dr_3` w torze LOSOWANIE (tabela `perki/02` §4.3).
   - Zweryfikowane:
     - duszny kupuje ŁAŃCUCH w 85% żyć zamiast 40%;
     - Okup ma 5 stopni zamiast 3;
     - życie ×1,00, 0 alarmów.
   - Po co: spójność stylu – klucz D258 dusznego nie stoi za węzłem przeciw Pokucie. Wpływ na życie widać dopiero w życiach > 15 min.
2. **DZIESIĘCINA KRWI: czoło fali co 2. falę** (kandydat do cięcia z propozycji §5; wymaga nowego efektu – Mechanik, grupa N).
   - Górna granica (efekt 0) obniża Krew 50/50 z ×1,84 do ×1,64 bez drzewka, życie ×1,00.
   - Sama nie domknie limitu +40%. Następny kandydat: ZERWANE KOŁO `spring_bl_2` `value` 12 → 16 (co 16. cykl) – **niezweryfikowane**, do następnego pomiaru razem z hamulcem 50/50 (P-103 pkt 4).
3. **Nie ruszać cen D269.**
   - Sprawdzone bez poprawy: KEYSTONE ×0,6 (udział bez zmian) i pierścień 0 Dusz 35 → 50 (pierwszy zakup krwawego < 45 s: 35% → 20%, a duszny traci 80 s).
   - Martwe KEYSTONE to sprawa zasięgu, nie ceny: pierścień 4 w 9 z 12 torów jest `planned`.
   - Powtórzyć pomiar po etapie 2 (N1–N3), gdy końce torów da się kupić.

Dla bota (moja domena, bez zmian w grze): profil krwawego z `reserve_souls` ok. 300 lepiej oddaje rozsądnego gracza. Drzewko krwawego daje wtedy ×1,03 życia zamiast ×0,88. Zmiana profilu po decyzji, bo przestawi punkty odniesienia regresji.
