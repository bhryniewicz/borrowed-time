# A3 – Balans postaci „Bęben Zsypu” [model] (Analityk, 15.12.2026)

**Źródło:** model zasad w Pythonie (`slot/A3/model2.py`, `run2.py`, `diag2.py`) – gry slotowej nie ma w Godocie, więc to wyjątek od zasady „bez modelu w Pythonie”. Wynik oznaczam **[model]**. Repo nietknięte.
**Próba:** 1500–3000 runów na wariant × 2 boty; seedy 1000–3999 i drugi zestaw 50000–52999 (weryfikacja). Błąd przeżywalności przy n = 3000 ≈ ±1,6 pp (95%).
**Wejście:** `KONCEPCJA.md` (wersja v1 = brief) + `B3_postacie.md` §3.1 (wersja v2 = Badacz). Trzech nowych postaci z B3 §3.2 (Lichwiarz, Mistrz Ceremonii, Kartomanta) i ewolucji E0–E2 **nie mierzyłem**.

## 0. Werdykt w 6 liniach

1. **Da się zmieścić całą piątkę w ±10 pp przeżywalności od Skazańca** – u obu botów, na dwóch zestawach seedów i przy trudności ±2 pp wzrostu kwoty (§5). Potrzeba 1 łatki zasad na postać i nowych liczb.
2. **Wersje z briefu i B3 „tak jak są” są niezbalansowane:** Skazaniec B3 umiera (13%, bo bez kupna czasu), Pokutnik B3 jest zepsuty (100%, Ślub w rzędzie Pokuty jest bez ryzyka, a Niewinny pod Ślubem daje stałe ×2), Rzeźnik dominuje (91–98%, nadwyżka 4–6× wyższa), Hazardzista z 50% jest martwy (rozsądny używa 2–4%) i jest pułapką dla chciwego (12–19%).
3. **Cel ≥ 4 decyzji/min ze zdolności spełniają tylko Pokutnik (5,4), Zegarmistrz (6,7) i Hazardzista (4,1–6,5).** Skazaniec (0,3) i Rzeźnik (1,0–1,5) nie dojdą do 4 bez zmiany reguły – ich decyzje to strategia, nie spin po spinie.
4. **Hazardzista: przy +EV PODWÓJ wciskany jest w 98–99% przypadków (to automat, a nie decyzja), a przy −EV nikt go nie używa.** Prawdziwa decyzja pojawia się tylko w łańcuchu (drugie podwojenie). Ten jednak rujnuje chciwego (49% przeżyć). To problem projektu, nie liczb (§6).
5. **Style faktycznie się różnią:** wariancja na spin (CV) od 0,74 (Zegarmistrz) do 1,50 (Hazardzista), udział Krwi od 48% do 70%, Lata 38–61, nadwyżka 160–430.
6. **Oś Lat w modelu nie zabija nikogo** (śmierć z Lat ≤ 2%, prawie zawsze kończy się piasek). Lata różnicują postacie tylko poziomem Kajdan, a ten w modelu kosztuje tylko +1 piasku na spin.

## 1. Model (co jest, czego nie ma)

| Element | W modelu |
| --- | --- |
| Plansza | 3×3, bębny = kolumny. Rząd 0 = **Pokuta** (3 różne → 4 Dusze; z Niewinnym ×2). Rzędy 1–2 = **Wyrok** (3 te same, Niewinny = dżoker → 12 Krwi + 8 piasku; każdy Niewinny w trafionym Wyroku = +2 Lata) |
| Worek | 5 grzechów × 3 + 2 Niewinnych = 17; **9 losowań bez zwracania na spin** (podłoga worka 9). Szanse bazowe: Pokuta 66% (z Niewinnym 27%), Wyrok 7,4% na rząd |
| Run | 12 rund × 6 spinów, spin 4 piasku × stawka (+1 za każde Kajdany 25/50/75 Lat); kwota demona 16 × 1,15^r płatna Krwią/Duszami, niespłacone → 0,5 Roku/pkt; śmierć: piasek 0 albo Lata 100 |
| Akcje bazowe (wszyscy) | stawka ×1/×2/×3, HOLD bębna na 1 spin za **1** piasku, sklep: piasek 30 za 10 Krwi, +1 kopia grzechu (Krew 10+4k), +0,2 mnożnika linii (Dusze 15+8k), Okup 1 Roku za 3 Dusze |
| Boty | **rozsądny** (stawka ×2 tylko gdy w tyle za kwotą i piasek ≥ 60%; zdolność wg EV; rezerwa 30% kwoty), **chciwy** (stawka ×2/×3 przy 45%/70% piasku, zdolność zawsze/maks., bez rezerwy) |
| Czas | 10 s/spin → 6 spinów/min; run = 72 spiny ≈ 12 min samego kręcenia (bez sklepu i animacji) |
| **Brak** | linia Próby, symbole Kat/Naznaczony/Demon, Relikwie, Ułaskawienie, Runda Demona ×2, akty i „oddaj rundę”, ewolucje, meta |

Kalibracja bazy (bez zdolności): rozsądny 68,6%, chciwy 86,7%. Dwie zmiany względem szkicu poprzedniego agenta: **HOLD 3 → 1 piasku**, bo przy 3 HOLD był pułapką (bez HOLD 83% przeżyć, z HOLD 62%), oraz **piasek za zabójstwo 8** (wcześniej 10).

## 2. Wersje z briefu (v1) i B3 (v2) bez zmian liczb – n = 2000, seedy 1000–2999

Przeżywalność rozsądny / chciwy. „dp/min” = momenty, w których zdolność jest realną opcją; „użycie” = ile z nich bot wziął.

| Postać | Wersja | Przeżywalność | Nadwyżka med. (rozs.) | Zdoln. dp/min (rozs.) | Użycie (rozs.) | Diagnoza |
| --- | --- | --- | --- | --- | --- | --- |
| (bez zdolności) | – | 68,7 / 86,1 | 109 | 0 | – | punkt zerowy |
| Skazaniec | v1 (×2 pod 10%) | 77,6 / 90,1 | 126 | 0 | – | pasywny, zero decyzji |
| Skazaniec | v2 B3 (PRZECHYL, **bez kupna czasu**) | **13,3 / 16,2** | 225 | 0,38 | 34% | zakaz kupna piasku = śmierć (87% z piasku) |
| Rzeźnik | v1 (Ubój 8 Krwi) | **93,0 / 98,4** | 479 (chciwy 2196) | 0,87 | 92% | dominuje: worek 2 typów = Wyrok co spin |
| Rzeźnik | v2 B3 (+4/użycie, Niewinny +2 Lata, Trofeum +2%) | **91,4 / 97,7** | 537 (chciwy 2753) | 0,89 | 89% | B3 nie hamuje, Trofea dokładają |
| Pokutnik | v1 (cały rząd zostaje, stos 3/spin, pęknięcie 15%) | 68,7 / **22,1** | 109 | 3,03 | **0%** | martwy: wolny rząd Pokuty daje 3,7/spin > stos 2,55 |
| Pokutnik | v2 B3 (Ślub, +1/spin, ×3 na Pokucie) | **100 / 100** | 1038 | 6,00 | 26% | zepsuty (patrz niżej) |
| Hazardzista | v1 (50%, kara 8 piasku) | 66,0 / **19,3** | 112 | 4,29 | **2%** | martwy dla rozsądnego, pułapka dla chciwego |
| Hazardzista | v2 B3 (50% −10 pp/krok, kara = stawka, bez HOLD) | 67,6 / **12,2** | 38 | 4,25 | **4%** | jw. |
| Zegarmistrz | v1 (HOLD jak wszyscy + COFNIJ za 5 Lat) | 68,0 / 93,3 | 191 | 1,52 | 34% | rozrzut botów 25 pp |
| Zegarmistrz | v2 B3 (Sprężyna, COFNIJ za 1 Rok, stawka ×1) | 79,1 / 84,7 | 439 | 6,66 | 16% | **najlepiej skrojony już w B3** |

**Dlaczego Pokutnik B3 ma 100%:** (a) w układzie „rząd 0 = Pokuta” Ślubu nie zrywa nic, bo Wyrok jest tylko w rzędach 1–2. Bot ślubuje komórkę z rzędu 0 i ma zero ryzyka; rozsądny wypłaca w 14–26% przypadków, więc to nie jest decyzja. (b) **Niewinny pod Ślubem w rzędzie Pokuty = stałe ×2 Dusz z każdej Pokuty.** Sam ten efekt przy zerowym zysku z Cierpienia daje 84,6% (bez niego 45,3%).

## 3. Sweepy (n = 1500 na wariant, seedy 1000–2499)

**Skazaniec** (rozs. / chciwy; PRZECHYL = wysyp do kreski, stawka = wysypane / 4 piasku, maks. ×4)

| Wariant | Przeż. | Uwaga |
| --- | --- | --- |
| bez kupna (B3) | 13 / 16 | ✗ |
| bez kupna + piasek za zabójstwo pod kreską ×2 / ×3 | 29 / 39 · 38 / 48 | ✗ nie ratuje |
| kupno dozwolone, cena ×1 | 82,0 / 93,5 | trochę za mocny |
| **kupno ×1,5 ceny** | **74,9 / 88,1** | ✓ wybrane |
| kupno ×2 | 69,8 / 83,4 | ✓ słabszy wariant |
| kreska 15% / 20% / 30% (kupno ×1) | 83 / 96 · 94 / 99 · 99 / 100 | ✗ za mocny; dp/min rośnie tylko do 0,87 |
| ta sama wersja bez PRZECHYL | 68,5 / 85,9 | PRZECHYL daje +6 pp przy ~1 użyciu na run |

**Rzeźnik** (v2 B3 + koszt / reguła typów)

| Wariant | Przeż. | Nadwyżka chciwego | dp/min rozs./chciwy |
| --- | --- | --- | --- |
| koszt 12 | 81,0 / 95,9 | 2041 | 0,94 / 2,57 |
| koszt 16 | 59,0 / 91,5 | 1386 | 0,78 / 2,14 |
| koszt 20 | 43,6 / 83,9 | 757 | 0,62 / 1,65 |
| podłoga worka 12 + koszt 12 | 78,5 / 94,2 | 1990 | 0,64 / 2,21 |
| **min. 4 typy grzechu (reguła) + koszt 12** | **76,7 / 94,7** | **653** | 0,94 / 1,50 |
| min. 3 typy + koszt 12 | 81,0 / 95,9 | 919 | 0,94 / 1,91 |
| min. 4 typy + koszt 6, +6/użycie | 92,1 / 97,1 | 863 | 1,30 / 1,74 |

Wniosek: dźwignią jest **liczba typów w worku**, nie cena. Cena głównie przerzuca rozsądnego ze śmierci na śmierć z piasku (Krew idzie na Ubój zamiast na czas).

**Pokutnik** (Ślub + łatka „para zrywa Ślub”: ślubowany grzech drugi raz w swoim rzędzie → Cierpienie przepada, +1 Rok)

| Wariant | Przeż. | Użycie rozs. |
| --- | --- | --- |
| v2b, +1/spin, ×3 | 98,6 / 99,0 | 47% |
| v2b bez ×2 Niewinnego pod Ślubem, +1/spin, ×3 | 97,6 / 97,5 | 47% |
| jw., +0,5/spin, ×3 | 87,3 / 93,4 | 46% |
| **jw., +0,5/spin, ×2** | **80,0 / 92,1** | 46% |
| jw., +0,5/spin, ×1,5 | 74,5 / 89,8 | 46% |
| jw., bez Cierpienia (sam Ślub) | 45,3 / 75,8 | – |

**Hazardzista** (v2: kara = stawka spinu w piasku, bez HOLD)

| Wariant | Przeż. | Użycie rozs. | Uwaga |
| --- | --- | --- | --- |
| 55% −10 pp/krok | 57,3 / 27,9 | 49% | |
| 60% −10 pp/krok (łańcuch) | 71,5 / 49,0 | 62% | decyzja tylko na 2. kroku; chciwy w ruinie |
| 65% −10 pp/krok | 72,9 / 72,1 | 82% | |
| 60%, kara w Latach zamiast piasku (+1 Rok) | 78,3 / 54,3 | 62% | ewolucja „Kości demona” z B3 |
| **60%, jedno PODWÓJ na wygraną** | 71,2 / 77,6 | **98%** | automat |
| 60%, jedno PODWÓJ, **HOLD dozwolony** | **72,1 / 80,6** | 99% | ✓ w oknie |
| 65%, jedno PODWÓJ | 84,5 / 88,1 | 99% | rozsądny +10 pp |
| 65%, jedno, kara 2× stawka | 71,2 / 77,6 | 98% | |

Brak HOLD (słabość z B3) prawie nie zmienia przeżywalności (71,2 → 72,1), ale tnie nadwyżkę o połowę (178 → 322 z HOLD). Jako słabość jest więc niewyczuwalna w tym, co mierzy przeżycie.

**Zegarmistrz** (v2 B3)

| Wariant | Przeż. |
| --- | --- |
| **B3: 1 darmowy HOLD, +1 piasku/bęben/spin, stawka ×1 z HOLD, COFNIJ 1/rundę za 1 Rok** | **79,1 / 84,7** |
| 0 darmowych / 2 darmowe | 70,7 / 77,8 · 86,5 / 87,7 |
| podatek 0 / 2 piasku za bęben | 86,7 / 88,9 · 67,9 / 75,2 |
| COFNIJ za 3 Lata / bez COFNIJ | 65,5 / 79,4 · 57,9 / 64,9 |
| bez ograniczenia stawki ×1 | 78,3 / 90,8 (nadwyżka chciwego 584 → 876) |

COFNIJ za 1 Rok jest wart ok. +21 pp. To najsilniejsza pojedyncza liczba tej postaci.

## 4. Proponowane liczby (do „Propozycji”, decyduje autor)

| Postać | Zasada | Teraz (brief/B3) → proponowane |
| --- | --- | --- |
| **Skazaniec** | Krawędź 10%, pod kreską wypłaty ×2, PRZECHYL (wysyp do kreski = stawka, maks. ×4) | „demon nie sprzedaje mu czasu” → **kupuje czas po cenie ×1,5** (15 Krwi za 30 piasku) |
| **Rzeźnik** | UBÓJ po spinie, usuwa symbol na stałe; Niewinny = +2 Lata; Trofeum +2% Krwi | koszt 8 → **12 Krwi, +4 za kolejne użycie w rundzie**; nowa reguła: **w worku zostają min. 4 typy grzechu** (podłoga 9 symboli zostaje) |
| **Pokutnik** | ŚLUB jednej komórki, Cierpienie, WYPŁAĆ | +1 Cierpienia/spin ×3 na Pokucie → **+1 Cierpienia co 2 spiny (0,5/spin), ×2 na Pokucie**; nowa reguła: **ślubowany grzech drugi raz w swoim rzędzie zrywa Ślub** (+1 Rok); **Niewinny pod Ślubem nie daje ×2 Pokuty** (Cierpienie ×2 zostaje) |
| **Hazardzista** | PODWÓJ po wygranej, kara = stawka spinu | 50% → **60%, jedno PODWÓJ na wygraną**; brak HOLD → **HOLD dozwolony** (słabość = utrata piasku) |
| **Zegarmistrz** | Sprężyna + COFNIJ | **bez zmian względem B3** (COFNIJ 1 Rok; dźwignia na później: 2 Lata ≈ −7 pp) |

## 5. Weryfikacja zestawu z §4 (n = 3000, dwa zestawy seedów + trudność)

Różnica do Skazańca w pp (rozsądny / chciwy). Okno ±10 pp.

| Postać | Seedy 1000–3999 | Seedy 50000–52999 | Kwota ×1,17/rundę (trudniej) | ×1,13 (łatwiej) |
| --- | --- | --- | --- | --- |
| Skazaniec (punkt odniesienia) | **74,1 / 89,6** | **75,1 / 89,1** | **61,2 / 84,6** | **85,9 / 93,1** |
| Rzeźnik | +2,7 / +4,5 | +0,4 / +4,7 | +3,4 / +6,0 | −3,0 / +2,2 |
| Pokutnik | +4,9 / +1,6 | +2,9 / +1,2 | +5,5 / +0,5 | +0,9 / +0,3 |
| Hazardzista (jedno PODWÓJ + HOLD) | −2,0 / −9,0 ¹ | −2,1 / −6,6 | +1,8 / −7,7 | −5,7 / −6,0 |
| Zegarmistrz | +5,0 / −5,5 | +3,7 / −5,6 | +9,0 / −7,9 | −1,1 / −4,2 |

¹ pierwszy zestaw seedów dla wariantu z HOLD liczony w sweepie §3 (n = 3000, ten sam zakres seedów).

Wszystkie 32 porównania (4 postacie × 4 warunki × 2 boty) mieszczą się w ±10 pp. Najbliżej krawędzi są Zegarmistrz rozsądny przy trudniejszej kwocie (+9,0) i Hazardzista chciwy (−9,0). Alarmów nie ma.

## 6. Styl, dominacja, martwość, decyzje

**Styl (zestaw z §4, rozsądny, seedy 50000+):**

| Postać | Nadwyżka med. [IQR] | CV dochodu/spin | Krew w dochodzie | Lata med. | Zdoln. dp/min | Użycie | Charakter |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Skazaniec | 162 [86; 282] | 1,05 | 48% | 38 | 0,26 | 34% | prosty, rzadkie all-in przy kreśle |
| Rzeźnik | 185 [2; 476] | 0,86 | 61% | 46 (chciwy 60) | 0,96 | 79% | szeroki rozrzut, Krew, Wyroki z Niewinnym → Lata |
| Pokutnik | 241 [82; 459] | 0,96 | 52% | 38 | **5,36** | 46% | push-your-luck co spin, Dusze |
| Hazardzista | 315 [99; 642] | **1,50** | 57% | 38 | 4,22 | 99% | najwyższa wariancja |
| Zegarmistrz | 426 [173; 671] | **0,74** | 58% | 44 (chciwy 61) | **6,67** | 17% | kontrola: najniższa wariancja, najwyższa nadwyżka, najwięcej Lat z COFNIJ i Niewinnych |

**Dominacja / martwość (alarmy w wersjach v1/v2):**
- Martwe (rozsądny < 5% użyć): Hazardzista v1/v2 przy 50% (2–4%), Pokutnik v1 (0%).
- Dominujące: Pokutnik v2 (100% przeżyć), Rzeźnik v1/v2 (91–98%, nadwyżka chciwego 2200–2750 przy 470 bazy).
- Automat zamiast decyzji (> 95% użyć): Rzeźnik u chciwego (100%), Hazardzista z jednym PODWÓJ (98–99%), PRZECHYL u chciwego (100%, ale rzadko dostępny).
- Pułapka: Hazardzista z łańcuchem przy 50–60% w rękach chciwego (12–49% przeżyć). Śmierci nadmiarowe względem bazy chciwego (13%) to 37–74 pp, więc alarm „hazard kończy > 30% runów hazardzisty” jest aktywny w v1, v2 i w wersji z łańcuchem. W zestawie z §4 go nie ma: 17,5% śmierci przy 13,3% bazy.

**Decyzje/min ze zdolności (cel ≥ 4):** Pokutnik 5,4 ✓ · Zegarmistrz 6,7 ✓ (ale tylko 17% to zmiany HOLD) · Hazardzista 4,2 ✓ (ale 99% to tak) · Rzeźnik 1,0–1,5 ✗ · Skazaniec 0,3 ✗. Do tego akcje bazowe (stawka + HOLD) dają każdemu 10,6/min, a Hazardziście i Zegarmistrzowi 0,3–6/min, bo ich zasady wyłączają część bazy.

**Problem projektu przy Hazardziście (nie da się go wystroić liczbą):** binarne PODWÓJ ze stałą szansą jest albo −EV (nikt nie klika), albo +EV (zawsze klika). Decyzja powstaje tylko wtedy, gdy wartość zależy od sytuacji. Propozycje do rozważenia (niezmierzone): szansa zależna od wielkości wygranej (np. Pokuta 70%, Wyrok 55%) albo kara rosnąca z piaskiem pod kreską. Kara 2× stawki dała 77% użyć (pierwsza selektywność), ale −16 pp przeżywalności.

## 7. Czego model nie pokazuje

- **Frajdy, czytelności i „prawie trafień”.** Liczby mówią, czy postać przeżywa, a nie czy ją się lubi.
- **Brak w modelu:** linii Próby, symboli Kat/Naznaczony/Demon, Relikwii, Ułaskawienia, Rundy Demona, aktów i ewolucji. Wszystkie combo z B3 §3.3 (np. Naznaczony pod Ślubem, Kat zrywa Ślub, Demon 95% u Hazardzisty) są **niezmierzone**. Ewolucje mogą rozjechać okno ±10 pp, więc trzeba je zmierzyć osobno.
- **Boty są heurystyczne, nie optymalne.** Rozsądny ma np. wyjątkowo słaby HOLD, a chciwy u Hazardzisty łańcuchuje ślepo. Przy innych botach różnice mogą przesunąć się o kilka pp.
- **Lata prawie nie zabijają** (§0.6), więc koszty w Latach (COFNIJ, Ubój Niewinnego, zerwanie Ślubu) są w tym modelu tanie. Jeśli w grze Kajdany będą bolały mocniej, Zegarmistrz i Rzeźnik osłabną jako pierwsi.
- **Liczby bazowe (kwota, ceny, wypłaty) są robocze**, a okno ±10 pp sprawdziłem tylko przy kwocie ±2 pp/rundę.

## 8. Pliki

- `slot/A3/model2.py` – model v2 (worek bez zwracania, rozdzielone waluty, akcje bazowe, 5 postaci w wersjach v1/v2/v2b/rek)
- `slot/A3/run2.py` – macierz postać × wersja × bot × wariant (`VERS` = definicje wersji); np. `python3 run2.py '{"n":3000,"keys":[["pokutnik","rek"]]}'`
- `slot/A3/diag2.py` – przebieg runu runda po rundzie (piasek, Krew, Dusze, Lata, ulepszenia)
- `slot/A3/r_base.json` (v1/v2), `r_rek.json`, `r_rek_s2.json`, `r_rek_q.json` (weryfikacja)
- `slot/A3/model.py`, `run.py`, `diag.py`, `base.json` – szkic poprzedniego agenta (losowanie ze zwracaniem, wspólna waluta), zastąpiony przez v2
