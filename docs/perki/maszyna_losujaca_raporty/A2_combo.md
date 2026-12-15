# A2 – Matematyka combo i buildów w runie „Bęben Zsypu” · [model]

Koncepcja niezatwierdzona (14.12), mechaniki nie ma w Godocie → **model zasad w Pythonie** (wyjątek od zasady „bez modelu”), wynik `[model]`, repo nietknięte.
Skrypty i wyniki: `scratchpad/slot/A2/` – `combo2.py` (silnik + 8 botów), `ab.py` (A/B dźwigni), `fixes.py` (poprawki relikwii), `kontrola.py` (kontrola „darmowa waluta”, ta sesja); konfiguracje `v1.json`, `v2.json`; wyniki `w2_*.json`, `ab_*.json`, notatki `t_*.txt`. `A2b/combo_v0.py` = kopia pierwszej wersji.
Próba: **2000 runów na bota i wariant** (seedy 100000–101999), kontrola i powtórka v2: **3000** (seedy 500000–502999). Błąd przeżywalności przy n = 2000 ≈ ±2,2 pp (95%). Powtórka v2 na nowych seedach różni się od pierwszej o ≤ 2,5 pp u każdego bota. Czas: 1 ms na run.

## 0. Werdykt w 8 liniach

1. **Wersja z briefu (v0) jest binarna i wybucha:** każdy sensowny build przeżywa 50–56%, losowy 14%. Run, w którym build „odpali” do rundy 3–4, przeżywa w 89–98%, run bez odpalenia w 0%. Po odpaleniu mnożniki rosną do ×24–51 na spin (p99), a nadwyżka na koniec to 55–784 kwoty finałowej. Napięcia w drugiej połowie runu nie ma.
2. **Winne są 3 zasady, a nie liczby:** mnożniki globalne się mnożą (Passa × Kamień × Trójca), Passa nie resetuje się między rundami, a worek da się odchudzić do 5 symboli. Trzy łatki (v1: mnożniki się sumują, Passa od zera co rundę, minimum 9 symboli w worku) obcinają mnożnik p99 z 51 do 6,5 i nadwyżkę z 784 do ≤ 19 kwot. Przeżywalność zmienia się przy tym o ≤ 5 pp.
3. **Po poprawkach (v2) żaden build nie dominuje:** przeżywa 41–53% (rozrzut między buildami 13 pp, próg alarmu > 60%), losowy 8%. Build odpala w rundzie 5–6 (mediana), runy giną w rundach 7–9, a eksplozji (runda ≥ 10× kwoty) jest 20–41% zamiast 30–56%.
4. **Najsilniejszy efekt w grze to nie combo, tylko śnieżka z rund 1–3:** +15 Krwi za darmo po rundzie 1 daje **+9…+14 pp** przeżycia, +30 Krwi daje **+17…+27 pp**. Trzecia część runów z najgorszym startem (rundy 1–2) przeżywa 21–36%, a trzecia z najlepszym 61–86%.
5. **Dominujące elementy w v1:** Echo i Kamień (+26…+41 pp za darmo, czyli ~3× wartość ceny w gotówce). Po poprawce (v2: Echo raz na rundę, Kamień +0,25 do ×2) zostało +14…+22 pp, czyli 1,0–1,5× ceny.
6. **Martwe combo (wartość < 0,5× ceny):** Topór (poza buildem Kata 0 pp), Kostka (0…+7 pp), Dzwon (poza Pokutą 0 pp), Piętno i Łza bez dosypywania symboli (≈ 0 pp). Gdy dosypują 1 symbol, Piętno i Łza robią się za mocne (+25…+43 pp): cała ich wartość siedzi w darmowym symbolu, nie w samym efekcie.
7. **Dżokery są za tanie:** 1 Kat dosypany w rundzie 2 daje +10…+50 pp, a 1 Niewinny +12…+38 pp (u Długu −14). To 3–4× więcej niż ta sama cena w Krwi. W worku 9–15 symboli jeden symbol to 7–11% pól.
8. **Stawka ×3 jest obowiązkowa, a nie jest decyzją:** stawka od rundy 1 daje 54–65% przeżyć, od rundy 3 – 36–45%, od rundy 5 – 22–26%, a bez stawki 5–11%. Piasek nie jest ograniczeniem, więc ×3 to darmowe ×3 dochodu.

## 1. Model (co jest, czego nie ma)

| Element | W modelu |
| --- | --- |
| Plansza i linie | 3×3, losowanie **ze zwracaniem** z worka (A1 losuje bez zwracania – patrz §8). Linie kupowane po kolei: środek, góra, dół, 2 skosy (koszt 20/40/70 Krwi). Start: Wyrok (środek) + Pokuta (góra) |
| Wyrok | 3 te same grzechy (albo 2 + Naznaczony/Niewinny jako dżoker) → 15 × wartość grzechu × poziom × stawka Krwi; Niewinny w trafionym Wyroku = +5 Lat |
| Pokuta | wszystkie grzechy w linii różne → 5 × stawka Dusz; Niewinny ×2 |
| Próba | para (2 te same) → 2 × wartość × poziom, potem 50% ×2 / 50% → 0 (Kostka: ×3) |
| Grzechy | 7, wartości 1/1/1/2/2/3/3; worek startowy 12 (4 grzechy × 3) |
| Kat | zjada najcięższego sąsiada: 3 × wartość × stawka Krwi; linia z Katem nie płaci |
| Naznaczony | dżoker linii; w trafionej linii +3 Lata; ucieka po 3 spinach |
| Run | 12 rund × 6 spinów; **kwota q1 × wzrost^(r−1)**, Runda Demona (4/8/12) ×1,5; płaci Krew + Dusze (założenie jak w A1); niedobór → 40 Lat × (niedobór/kwota), portfel zerowany; śmierć: Lata ≥ 100 albo brak piasku |
| Piasek | start 120, +15/rundę, spin 3 × stawka, dokup 15 s za 10 Krwi |
| Sklep | 3 symbole + 2 relikwie (tier 70/25/5), reroll 4+2k Krwi, usunięcie 5+2k (2 na sklep), poziom linii +0,5 za Dusze (12 × 1,6^k), 5 slotów relikwii |
| Boty (6 + losowy) | **thinning** (monokultura pod Wyrok), **pokuta** (różnorodność + Niewinni), **kat** (Kat + ciężkie grzechy), **proba_x3** (linie Próby, stawka ×3, dokup piasku), **dlug** (Naznaczeni + Piętno + Kamień), **zbalansowany**, **losowy** |
| **Brak** | zatrzymanie bębna, Ułaskawienie, pomocnicy-przyciski, postacie, „oddaj rundę za Lata”, Demon jako symbol, Kajdany jako moc, tier Demoniczny, Chór/Alembik |

**Definicje metryk:** *odpalenie* = pierwsza runda, w której dochód ≥ kwota i ≥ 50% dochodu pochodzi z combo (relikwie + Kat + premie Niewinnego). *Eksplozja* = runda z dochodem ≥ 10× kwoty. *gm99* = 99. percentyl największego mnożnika globalnego spinu. *Nadwyżka* = portfel na koniec / kwota rundy 12 (tylko żywi). *Wartość relikwii* = Δ przeżycia, gdy relikwia jest dana za darmo w rundzie 2.

## 2. Wersja z briefu (v0: q1 = 20, wzrost ×1,35, mnożniki mnożą się, Passa bez resetu)

| Build | przeżywa | odpalił | runda odpalenia p25/med/p75 | przeżycie z odpaleniem / bez | eksplozja | gm99 | max spin / kwota p99 | nadwyżka (med) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| thinning (Rzeźnia) | 0,52 | 0,53 | 3 / 4 / 5 | 0,98 / 0,00 | 0,51 | 42,8 | 184 | **784** |
| pokuta (Spowiedź) | 0,55 | 0,57 | 3 / 3 / 4 | 0,96 / 0,00 | 0,55 | **51,0** | **382** | 279 |
| kat (Czystka) | 0,50 | 0,57 | 2 / 3 / 4 | 0,89 / 0,00 | 0,30 | 3,2 | 33 | 0,9 |
| proba_x3 (Hazard) | 0,56 | 0,58 | 3 / 3 / 4 | 0,96 / 0,00 | 0,56 | 33,0 | 203 | 147 |
| dlug (Dług) | 0,50 | 0,55 | 3 / 3 / 4 | 0,91 / 0,00 | 0,48 | 27,8 | 59 | 219 |
| zbalansowany | 0,55 | 0,59 | 3 / 3 / 4 | 0,92 / 0,00 | 0,48 | 24,0 | 52 | 56 |
| losowy | 0,14 | 0,23 | 3 / 5 / 6 | 0,59 / 0,01 | 0,03 | 7,5 | 9 | 0 |

- Krzywa dochód/kwota (mediana, thinning): 2,3 · 2,2 · 1,4 · 0,9 · 1,5 · 3,6 · **31 · 77 · 258 · 375 · 428** · 287. Od rundy 7 nie da się przegrać.
- Udział w dochodzie: **Passa 51–66% + Trójca 25–37%** u 5 z 6 buildów. Każdy build to w praktyce „Passa + Trójca” z innym kolorem.
- Śmierć: prawie zawsze przez Lata (kredyt) w rundach 5–8. Kto przeżył rundę 8, wygrywa.

## 3. Dźwignie (A/B, każda zmiana osobno względem v0)

| Zmiana | przeżywa (6 buildów) | gm99 | nadwyżka thinning / pokuta | Wniosek |
| --- | --- | --- | --- | --- |
| v0 | 0,50–0,56 | 51 | 784 / 279 | – |
| **Passa reset co rundę** | 0,49–0,54 | **9** | 222 / 54 | główna przyczyna eksplozji; przeżycie −0…−3 pp |
| **Mnożniki sumują się** (1 + Σ(m−1)) | 0,50–0,56 | **19** | 358 / 132 | druga przyczyna; przeżycie bez zmian |
| Trójca ×1,5 zamiast ×3 | 0,50–0,56 | 25,5 | 395 / 150 | słabsza od dwóch wyżej |
| Kamień cap ×2 | 0,48–0,56 | 51 | 784 / 279 | sam nic nie daje (mnoży się z Passą) |
| **Minimum 9 symboli w worku** | 0,48–0,56 | 51 | **29** / 279 | zabija monokulturę 5 symboli (thinning 784 → 29) |
| Kat po wypłacie linii | 0,50–0,56 | 51 | bez zmian | bez efektu |
| Kredyt zostawia 50% portfela | +1…+2 pp | – | – | bez znaczenia |
| Wyrok 15 → 10, Pokuta 5 → 8 | pokuta **0,86**, reszta 0,59–0,75 | 51 | – | **Pokuta przejmuje dominację** – bazowa Pokuta jest bardzo czuła |
| Worek startowy 4 grzechy × 3 → **3 grzechy × 4** | thinning 0,78, pokuta 0,61 | – | – | skład worka startowego przesuwa buildy o ±25 pp |
| Worek startowy 5 grzechów × 3 | thinning **0,28**, pokuta 0,62 | – | – | dźwignia dla postaci (jak w A3) |

**Krzywa kwoty** (po łatkach Passa/suma/worek 9, stawka od r3; losowy w nawiasie):

| q1 \ wzrost | 1,40 | 1,45 | 1,50 | 1,55 |
| --- | --- | --- | --- | --- |
| 8 | 0,67–0,83 (0,43) | 0,61–0,76 (0,29) | 0,57–0,70 (0,22) | 0,51–0,64 (0,14) |
| **10** | 0,57–0,69 (0,28) | 0,52–0,62 (0,19) | **0,47–0,56 (0,12)** = v1 | 0,41–0,49 (0,07) |

Każde +0,05 wzrostu zabiera ok. 6 pp przeżycia, a q1 8 → 10 zabiera ok. 10 pp. v1 = q1 10, ×1,5, bo daje sensownym buildom ~50%, a losowemu ≤ 12%.

**Stawka** (q1 10, ×1,6): dostępna od r1 → 0,54–0,65 · od r3 → 0,36–0,45 · od r5 → 0,22–0,26 · nigdy → **0,05–0,11**. Bot gra ×3 zawsze, gdy piasek pozwala (`proba_x3_max` z ×3 bez rezerwy: 0,55, ale 98% jego śmierci to brak piasku w rundzie 5).

## 4. v1 → v2: poprawki relikwii (Δ pp przeżycia, gdy relikwia dana w rundzie 2; 6 buildów)

v1 = `passa_reset_round, gm_mode=add, bag_min 9, stake od r3, q1 10, ×1,5`.

| Relikwia (cena, tier) | v1 | Poprawka | Po poprawce | Wybrana do v2 |
| --- | --- | --- | --- | --- |
| **Echo** (30 P) – najlepsza linia płaci 2× | **+33…+39** | ½ wypłaty / raz na rundę / 2× na rundę | +22…+29 / **+17…+22** / +28…+35 | raz na rundę |
| **Kamień** (15 G) – +0,5 za pusty spin | **+26…+41** | cap ×2 / krok 0,25 / reset co rundę / krok 0,25 + cap ×2 | +19…+28 / +16…+24 / +16…+28 / **+13…+21** | krok 0,25 + cap ×2 |
| Trójca (55 X) – ≥ 3 linie → ×3 | 0…+5 | +0,5 za każdą linię ponad 1 / próg 2 linie | **+5…+9** / +11…+16 | +0,5 za linię |
| Łza (30 P) – Niewinny ×3 | 0…+4 (martwa) | Niewinny addytywnie / +2 Niewinnych do worka | bez zmian / +18…+49, Dług **−51** | addytywnie (linia p99 47 → 12) |
| Piętno (15 G) – Naznaczony → Krew | −2…+6 (martwa) | 0,3 × kwoty / licznik tylko na bębnie / +2 Naznaczonych co rundę | bez zmian / bez zmian / **+30…+50** | bez zmiany (martwa) |
| Topór (30 P) – Kat zjada 2 | 0 (kat +6) | Kat po wypłacie / Kat × mnożnik spinu / +0,25 na stałe za zjedzenie | bez zmian / bez zmian / kat +7 | +0,25 (nadal martwa poza Katem) |

v2 = v1 + `echo_per_round 1, kamien_step 0,25, kamien_cap 2, trojca_mode per_line, inn_additive, topor_grow 0,25`.

## 5. v2 – wynik i wartość relikwii względem gotówki

| Build | przeżywa (seedy 100k / 500k) | runda odpalenia p25/med/p75 | eksplozja | gm99 | nadwyżka | najgorszy / najlepszy start (⅓) | śmierć (szczyt) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| thinning | 0,44 / 0,44 | 5 / 6 / 7 | 0,29 | 3,8 | 5,5 | 0,24 / 0,67 | r7–8 |
| pokuta | **0,53 / 0,55** | 4 / 5 / 6 | 0,30 | 4,2 (linia 12,2) | 7,8 | 0,29 / 0,84 | r7–9 |
| kat | 0,51 / 0,50 | 3 / 5 / 6 | 0,30 | 2,2 | 3,8 | 0,30 / 0,73 | r7–8 |
| proba_x3 | 0,48 / 0,48 | 5 / 5 / 6 | 0,41 | 3,8 | 7,4 | 0,31 / 0,70 | r7–8 |
| dlug | **0,41 / 0,38** | 5 / 6 / 7 | 0,22 | 3,8 | 3,7 | 0,21 / 0,65 | r7–9 |
| zbalansowany | 0,43 / 0,42 | 4 / 5 / 6 | 0,20 | 3,2 | 1,8 | 0,24 / 0,64 | r7–8 |
| losowy | 0,08 / 0,08 | 4 / 5 / 7 | 0,01 | 2,8 | 0 | 0,02 / 0,19 | r7–9 |

- Krzywa dochód/kwota (pokuta): 1,5 · 1,1 · 2,7 · 2,5 · 2,4 · 2,0 · 2,5 · 2,3 · 4,6 · 5,2 · 4,9 · 3,0 – zapas 2–5× zamiast 30–400×. Udział rund 7–12 „na styk” (1–3× kwoty) u żywych to 0,17–0,33 (v0: ~0).
- Odpalenie dalej rozstrzyga run: z odpaleniem przeżywa 85–96%, bez – 0–1%.
- Struktura dochodu jest zdrowsza: Trójca 11–34%, Passa 14–22%, poziomy linii 7–26%. Wyjątek: **Kat = Topór 60%** – cały build wisi na jednej relikwii.

**Kontrola (nowa, n = 3000, seedy 500000+):** darmowa Krew po rundzie 1, bez relikwii.

| Dar | thinning | pokuta | kat | proba_x3 | dlug | zbalansowany | losowy |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | 0,44 | 0,55 | 0,50 | 0,48 | 0,38 | 0,42 | 0,08 |
| +15 Krwi (= cena tieru G) | +14 | +13 | +12 | +9 | +11 | +11 | +6 |
| +30 Krwi (= cena tieru P) | +23 | +27 | +24 | +17 | +23 | +22 | +12 |

**Indeks wartości = Δ relikwii / Δ gotówki tej samej ceny** (v2; Łza i Piętno z 1 dosypanym symbolem, `w2_v2_wartosc.json`):

| Relikwia | Δ pp (6 buildów) | Indeks | Ocena |
| --- | --- | --- | --- |
| Piętno (G 15) + 1 Naznaczony/rundę | +25…+39 | **~2,8** | za mocna (darmowy dżoker co rundę) |
| Kamień (G 15) | +14…+22 | ~1,5 | mocna, ale w normie przy G |
| Łza (P 30) + 1 Niewinny | +12…+43 | ~1,3 (Pokuta/Próba 1,5–2,5) | za mocna dla Pokuty, słaba dla Wyroku |
| Echo (P 30) | +17…+22 | ~0,9 | OK |
| Passa (G 15) | +6…+12 | ~0,7 | OK / lekko słaba |
| Tłusty grzech (G 15) | +3…+8 | ~0,5 | słaba |
| Dzwon (P 30) | pokuta +13, reszta 0 | 0,5 / 0 | niszowa |
| Kostka (P 30) | proba/zbal +7, reszta 0 | 0,3 | **martwa** |
| Topór (P 30) | kat +7, reszta 0 | 0,3 / 0 | **martwa** (choć daje 60% dochodu Kata) |
| Trójca (X 55) | +6…+9 | ~0,2 jako dar w r2 | skaluje późno – test w r2 ją zaniża |

**Dżokery (1 symbol dany w rundzie 2, v2):**

| Symbol (cena w sklepie) | thinning | pokuta | kat | proba_x3 | dlug | zbalansowany |
| --- | --- | --- | --- | --- | --- | --- |
| Kat (10) | +10 | +39 | **+48 (0,99)** | **+50 (0,98)** | +45 | +49 |
| Niewinny (8) | +12 | +38 | +28 | +37 | **−14** | +32 |
| Naznaczony bez ucieczki (2) | +9 | **−52** | +13 | **−46** | +44 | **−40** |
| Grzech ciężki (4) | +17 | +5 | +10 | +12 | +11 | +11 |

Naznaczony to symbol „wszystko albo nic”: bez Piętna dorzuca Lata i zabija, z Piętnem jest najlepszym symbolem w grze.

## 6. Dominacja, martwe combo, eksplozje – podsumowanie

| Kontrola | Próg | v0 | v2 |
| --- | --- | --- | --- |
| Build > 60% przeżyć / rozrzut buildów | > 0,60 | 0,56 / 6 pp | 0,55 / **13 pp** (Dług najsłabszy) |
| Jedna relikwia > 50% dochodu buildu | – | Passa 51–66% u 5/6 | tylko Topór u Kata (60%) |
| Martwe relikwie (indeks < 0,5) | – | Łza, Piętno, Topór, Kostka, Dzwon | Topór, Kostka, (Tłusty, Dzwon na granicy) |
| Za mocne (indeks > 2) | – | Echo, Kamień | Piętno+symbol, Kat jako symbol, Niewinny jako symbol |
| gm99 (mnożnik spinu) | ≤ ×5 | **×24–51** | ×2,2–4,2 |
| Eksplozja (runda ≥ 10× kwoty) | ≤ 25% | 30–56% | 20–41% |
| Nadwyżka (med) | ≤ 10× | 1–784× | 2–8× |
| Run rozstrzygnięty startem (⅓ najgorszych vs ⅓ najlepszych) | różnica ≤ 30 pp | – | **36–55 pp** |
| Stawka ×3 jako wybór | używana < 80% | ~100% | ~100% |

## 7. Rekomendacje (liczby robocze; zweryfikowane tylko w tym modelu)

**Zasady (najważniejsze, zweryfikowane w §3–4):**
1. **Mnożniki globalne się sumują**, nie mnożą: `1 + Σ(m − 1)`. Na ekranie jedna suma „×2,25”. gm99 51 → 19.
2. **Passa zeruje się na początku rundy.** gm99 → 9; razem z 1. → 6,5.
3. **Minimum 9 symboli w worku** (usuwanie nieaktywne poniżej). Nadwyżka monokultury 784 → 29.
4. **Retriggery raz na rundę** (Echo i każda przyszła relikwia „zagraj jeszcze raz”). B1 #9 („pierwszy spin rundy”) robi dokładnie to.
5. **Liczniki pecha z capem:** Kamień +0,25 za pusty spin, cap ×2. To zgodne z B1: „nagradzaj ryzyko, nie licznik pecha”.
6. **Niewinny addytywnie:** każdy Niewinny w Pokucie +1× (nie ×2^n). Mnożnik linii p99 47 → 12.

**Liczby:**

| Co | Teraz (brief / model v0) | Proponowane | Efekt w modelu |
| --- | --- | --- | --- |
| Kwota rundy 1 | 20 | **10** | z łatkami 1–3: sensowne buildy 47–56%, losowy 12% |
| Wzrost kwoty | ×1,35 | **×1,5** (±0,05 = ∓6 pp) | śmierci w r7–9, nie w r5–6 |
| Runda Demona | ×1,5 | ×1,5 (bez zmian) | – |
| Echo | co spin | **1×/rundę** | +39 → +22 pp |
| Kamień | +0,5, bez capu | **+0,25, cap ×2** | +41 → +21 pp |
| Trójca | ≥ 3 linie → ×3 | **+0,5 za każdą linię ponad 1** (max +2 przy 5 liniach) | gm99 25 → ≤ 4; martwa → +5…+9 pp |
| Cena Kata (symbol) | 10 | **25–30** albo limit 2 w worku | dar Kata = 3–4× ceny (do zweryfikowania) |
| Cena Niewinnego | 8 | **20** | jw. |
| Piętno | 15, +12 Krwi za Naznaczonego | 15 + **1 Naznaczony na 2 rundy** albo +6 Krwi | 0 → +25…+39 pp przy 1/rundę; środek nie mierzony |
| Topór, Kostka | – | **przeprojektować** (patrz niżej) | dziś 0 pp poza własnym buildem |
| Stawka ×2/×3 | od startu, koszt piasku ×stawka | od rundy 3 **i** piasek tak ciasny, żeby ×3 starczało na ~⅓ spinów | dziś ×3 = obowiązkowe |

**Projekt (nie liczby):**
- **Topór:** zamiast „zjada 2” → B1 #11 „Hak na Kacie”: +5% Krwi za każde zjedzone Trofeum, cap 10 (+50%). Dziś Kat bez Topora nie ma buildu, a Topór poza Katem nie ma wartości.
- **Kostka:** ×3 przy Próbie nic nie zmienia, bo EV i tak jest ×1 na 50/50. Lepiej drabina B1 #19 (×2 → ×4 → ×8, cap 3 kroki) – wtedy Próba daje decyzję co spin.
- **Śnieżka startu** (najmocniejszy efekt w grze, 36–55 pp różnicy przez rundy 1–2): pierwsze 2 rundy bez kredytu w Latach albo stała „zaliczka” demona 10 Krwi w r1, oddawana w r4. **Niezmierzone** – do następnego przebiegu.
- **Naznaczony:** nie może być darmowym dżokerem wszystkich linii. Albo dżoker tylko Wyroku, albo Lata za ucieczkę zamiast za trafienie – dziś bez Piętna zabija 40–52 pp.

## 8. Ryzyka modelu i rozbieżności z A1/A3

- **Losowanie ze zwracaniem** (A1: bez zwracania). Przy 9 losowaniach z 9–12 symboli bez zwracania trójki Wyroku są dużo rzadsze, a Pokuta dużo częstsza (A1 §2). Udział Wyroku jest tu więc zawyżony, a Pokuty zaniżony. Kierunek wniosków o mnożnikach to nie zmienia, ale poziomy przeżyć buildów Wyroku/Pokuty mogą się przesunąć o ±10 pp.
- **Koszt spinu 3** (A1: 4), kwota inna niż w A3 (16 × 1,15^r). Krzywa kwoty tu ×1,5 jest strojona do tego modelu i nie przenosi się 1:1 do A3.
- **Lata zabijają u mnie (kredyt 40 Lat za całą niespłaconą kwotę), w A3 prawie nikogo** (tam 0,5 Roku/pkt, a śmierć przychodzi od piasku). Kara za kredyt rozstrzyga, czy run kończy Lata, czy piasek – do decyzji autora, przed dalszym strojeniem.
- Boty kupują wg sztywnych list. „Wartość relikwii” mierzę jako dar w rundzie 2, co faworyzuje efekty wczesne (Trójca zaniżona) i miesza wartość relikwii z wartością darmowej waluty – dlatego dodałem kontrolę gotówkową (§5).
- Brak w modelu: zatrzymanie bębna, Ułaskawienie, pomocnicy, postacie, Demon-symbol, Kajdany jako moc, „oddaj rundę”, tier Demoniczny. Każda z tych rzeczy to nowe źródło combo i może wrócić do eksplozji.
- Symulacja nie pokazuje, czy combo „czuć” na ekranie, ani czy ≥ 4 decyzje/min są ciekawe. Stawka ×3 przy 100% użycia nie jest decyzją.
- Powtarzalność: v2 na drugim zestawie seedów ±2,5 pp; różnice relikwii < 5 pp są w szumie.
