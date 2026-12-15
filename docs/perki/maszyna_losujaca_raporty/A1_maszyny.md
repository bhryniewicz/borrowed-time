# A1 – profile wypłat Maszyn „Bęben Zsypu” · [model]

Koncepcja niezatwierdzona (14.12), mechaniki nie ma w Godocie. Wynik pochodzi z **modelu zasad w Pythonie**, nie z prawdziwej logiki gry, i obowiązuje tylko dla założeń niżej. Repo nietknięte.
Skrypty: `scratchpad/slot/A1/` – `maszyny.py` (plansza, worek, oceny, DP; po poprzednim agencie), `profile.py` (główny przebieg), `parity.py` (siatka parytetu), `survive.py` (czyste przetrwanie), `shape.py` (kara mieszana), `sweep.py` (stary przebieg, kontrola). Wyniki: `profile.txt` / `profile.json`, `sweep.txt`.
Próba: **30 000 spinów na wariant** (parytet: 2 seedy × 40 000), seedy stałe: 20261215 (+101·i na worek), 11/12, 777, 4242. Błąd standardowy EV: Wyrok ±0,7%, Pokuta ±1,3%, Spowiedź ±3%. Między seedami 11 i 12 EV różni się o ≤ 0,01 jednostki.

## 1. Założenia

| Element | Model |
| --- | --- |
| Worek startowy (20) | 7 grzechów × 2, Niewinny 2, Naznaczony 1, Kat 1, Demon 2 |
| Losowanie | 9 symboli z worka **bez zwracania** na planszę 3×3 |
| Jednostka | 1 Krew = 1 Dusza = 1 s piasku; koszt spinu = **4**; „EV/k” = EV wypłaty / koszt |
| Demon | martwe pole: linia z Demonem nie płaci (ani Wyrok, ani Pokuta) |
| Kat | dzika karta w Wyroku (sam nie tworzy linii); w Pokucie blokuje |
| Niewinny | Wyrok: wygrana linia z Niewinnym = **+1 Lata**; Pokuta: liczy się jako osobny typ, w X → **×2 Dusze** |
| Naznaczony | tylko zajmuje pole (licznik ucieczki i Lata nie są modelowane) |
| Kwota demona | runda = 6 spinów; Q podawane jako krotność 6 × EV Wyroku (≈ 22 jednostki na starcie); obie waluty spłacają kwotę (**założenie** – koncepcja tego nie mówi) |
| Kara za niespłatę | `U = nadwyżka (zostaje w portfelu) − μ·niedobór − A·[nie spłacono]`; „liniowa” μ=1, A=0 = „kredyt w Latach 1:1” z koncepcji |
| Decyzja | optymalna polityka (DP po stanie „spiny do końca × reszta kwoty”) – górna granica gracza |

Poza modelem: stawka ×1/×2/×3 (skaluje wypłatę i sd liniowo, nie zmienia profilu), zatrzymanie bębna, Relikwie, sklep, postacie, kaskada.

## 2. Najważniejsze: dosłowne zasady z koncepcji dają odwrotne profile

| Zasada z koncepcji (8 linii: 3 wiersze, 3 kolumny, 2 przekątne) | hit | EV/k | cv | runda 6 spinów bez wygranej |
| --- | --- | --- | --- | --- |
| Wyrok = „3 te same grzechy” | **0,000** | 0 | – | 100% |
| Pokuta = „3 różne grzechy” | **0,869** (≈ 2 linie na spin) | 0,49 przy 1/linię | 0,71 | 0% |

Przy 2 kopiach każdego grzechu trójka **nie może wypaść** (losowanie bez zwracania). Pojawia się dopiero po zagęszczeniu: Gniew 3/4/5/6 kopii → 0,5% / 2,1% / 4,3% / 7,5% spinów; z Katem jako dziką kartą 4,7–14,8%.
Dosłownie więc **Wyrok to zmienna Maszyna pod build, a Pokuta – stabilna**, czyli odwrotnie niż w briefie. Żeby było jak w briefie (Krew „teraz” = stabilna, Dusze „później” = zmienne), trzeba zmienić warunki linii – to jest propozycja w §5.

## 3. Profile na worku startowym (liczby proponowane, §5)

| Maszyna | Warunek | hit | EV/k | sd | cv | top 10% spinów daje | runda 6× bez wygranej | najdłuższa seria bez wygranej | serie ≥ 5 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **W Wyrok** (stabilna, Krew) | 5 linii (3 wiersze + 2 przekątne): para 3, trójka 20; Kat = dzika karta | **0,663** | 0,91 | 4,45 | 1,23 | 37% EV | **0,1%** | 7 | 0,5% |
| **P2 Pokuta stopniowana** (zmienna, Dusze) | X (4 rogi + środek): 4 różne = 4, 5 różnych = 15; Niewinny w X ×2 | **0,259** | 0,93 | 8,26 | 2,22 | 70% EV | **17%** | 33 | 22% |
| P Pokuta ostra (wariant) | X: tylko 5 różnych = 20, ×2 z Niewinnym | 0,119 | 0,96 | 11,0 | 2,86 | 90% EV | 47,5% | 71 | 52% |
| **S Spowiedź** (jackpot) | 7 różnych grzechów na planszy = 115 | **0,031** | 0,90 | 20,0 | 5,58 | 100% EV | 83% | 277 | 86% |
| T Próba na Wyroku | wygrana Wyroku: 50% ×2, 50% → 0 | 0,334 | 0,92 | 7,39 | 2,00 | 54% EV | 8,5% | 25 | 13,5% |

- Hazard (Próba): EV jak Wyrok (0,92 vs 0,91 – uczciwe 50/50), sd ×1,7. Szansa w UI = 50% (kod modelu = 50%).
- Wyrok niesie ukryty koszt **0,18 Lat na spin** (Niewinny w wygranej linii), w buildzie Rzeźni 0,32. Na 72 spiny runu (6 × 4 × 3) to **13–23 Lat** – ma to wejść do porównania z Progiem Lat.
- Korelacja na tej samej planszy: W–P2 −0,14, W–S −0,07. Maszyny lekko się wykluczają (walczą o te same pola), więc obie aktywne naraz wygładzają łup: hit 0,75, cv 1,20, runda bez wygranej 0%.
- Ostra Pokuta (P) jest „rzadka i duża”, ale **co druga runda (47,5%) kończy się bez Dusz**, a seria bez wygranej sięga 71 spinów. Stopniowana P2 trzyma ten sam profil (70% EV z 10% spinów), a pustych rund jest 17%. Rekomendacja: P2.

## 4. Worek: zagęszczanie i dodawanie symboli (EV/koszt, zmiana względem startu)

| Zmiana worka | rozmiar | W | P2 | S | Lata/spin W |
| --- | --- | --- | --- | --- | --- |
| start | 20 | 0,91 | 0,93 | 0,90 | 0,18 |
| −1 Demon | 19 | 1,07 (+18%) | 1,24 (+33%) | 1,25 (+40%) | 0,22 |
| −2 Demon | 18 | 1,28 (+41%) | 1,69 (+81%) | 1,96 (+118%) | 0,26 |
| −2 Niewinni | 18 | 1,08 (+19%) | 0,42 (**−55%**) | 1,89 (+111%) | 0 |
| −1 kopia 3 grzechów | 17 | 0,87 (−4%) | 0,70 (−24%) | 0,55 (−39%) | 0,22 |
| Rzeźnik: −1 typ grzechu | 18 | 0,98 (+8%) | 0,71 (−23%) | **0 (−100%)** | 0,22 |
| Rzeźnik: −2 typy | 16 | 1,05 (+16%) | 0,50 (−47%) | **0** | 0,27 |
| +1 / +2 / +4 Gniew | 21–24 | +9 / +22 / **+65%** | +1 / −2 / −11% | −6 / −12 / −45% | 0,19 |
| +1 każdego grzechu | 27 | 1,12 (+24%) | 1,08 (+16%) | 1,10 (+23%) | 0,14 |
| +1 Kat | 21 | 1,54 (**+70%**) | 0,71 (−24%) | 0,60 (−33%) | 0,26 |
| +2 Kat | 22 | 2,20 (+142%) | 0,54 (−42%) | 0,50 (−44%) | 0,31 |
| +2 Niewinni | 22 | 0,79 (−13%) | 1,03 (+11%) | 0,45 (−50%) | 0,28 |
| +2 Demon | 22 | 0,68 (−26%) | 0,55 (−41%) | 0,47 (−47%) | 0,13 |
| +2 Naznaczony | 22 | 0,78 (−14%) | 0,54 (−43%) | 0,47 (−47%) | 0,14 |
| **Build Rzeźnia** (+3 Gniew, +1 Kat, −2 Demon; 6 zmian) | 22 | **2,41 (+165%)** | 1,13 | 0,90 | 0,32 |
| **Build Spowiedź** (+2 Niewinni, −2 Demon, −1 Kat; 5 zmian) | 19 | 0,46 (−50%) | **2,32 (+149%)** | 1,31 | 0,14 |

Wnioski:
1. **Worek rozdziela Maszyny – działa.** Gniew i Kat budują Wyrok i osłabiają Pokutę. Niewinni (i brak Kata) budują Pokutę i osłabiają Wyrok, który przy tym zbiera więcej Lat. Oba buildy dochodzą do ≈ 2,3–2,4 EV/k przy 5–6 zmianach, więc między nimi jest parytet.
2. **Usunięcie Demona to najlepszy ruch dla każdego** (+18–118% dla wszystkich Maszyn naraz). To kandydat na zakup obowiązkowy: drogi albo niemożliwy (Demona może ułaskawić tylko demon).
3. **Kat jako dzika karta jest najmocniejszym pojedynczym dodaniem** (+70% Wyroku za 1 symbol, Gniew daje +9%), czyli w praktyce dodanie ≈ 8 grzechów naraz.
4. **Spowiedź „7 różnych” psuje się przy Rzeźniku**: po usunięciu typu grzechu S = 0 na zawsze, a jackpot staje się martwą Maszyną. Warunek trzeba wiązać z workiem, nie ze stałą 7.
5. Bez Niewinnych Pokuta traci 55% (Niewinny to piąty typ, którego brakuje w X), a powyżej 2 Niewinnych zysk jest płaski (+11% za +2). Niewinny to naturalny „symbol Pokuty”, a Kat – „symbol Wyroku”.
6. Naznaczony to dziś tylko pustak (−14 do −47%). Jeśli ma zostać w worku, potrzebuje wartości, bo inaczej każdy gracz go wyrzuci.

## 5. Dwie Maszyny naraz

### 5a. Wybór Maszyny przed spinem (6 spinów, worek startowy, optymalna polityka)

Udział decyzji = odsetek spinów, w których optymalny gracz wybiera daną Maszynę, liczony tylko dla spinów, gdy kwota jest jeszcze otwarta.

| Kwota (× 6·EV_W) | kara liniowa (μ=1) | Lata drożej (μ=2) | próg (μ=1, A=0,5Q) | **mieszana (μ=1,5, A=0,5Q)** |
| --- | --- | --- | --- | --- |
| 0,5 (Q 11) | P2 100% | W 93% | W 97% | W 98% |
| 0,75 (Q 16) | P2 100% | W 99% | W 69% | W 95% |
| 1,0 (Q 22) | P2 100% | W 100% | P2 81% | **W 64 / P2 36%** |
| 1,25 (Q 27) | P2 100% | W 99% | P2 91% | P2 87% |
| 1,5 (Q 33) | P2 100% | W 98% | P2 91% | P2 88% |
| 2,0 (Q 44) | P2 100% | W 57% | P2 91% | P2 91% |

- **Przy karze liniowej (dosłowne „kredyt w Latach” 1:1) rozrzut nie ma znaczenia** i wygrywa wyższe EV: P2 ma +2% EV i dostaje 100% decyzji. W pierwszym przebiegu (Wyrok 3/15) ostra Pokuta miała +10% EV i też brała 100%. W takiej ekonomii o dominacji decyduje 2% EV, a wybór jest pozorny.
- Gdy Lata są droższe niż waluta (μ=2), wygrywa zawsze Wyrok (awersja do ryzyka).
- Z karą progową (stała część kary za niespłatę) każda Maszyna ma swoją sytuację: **Wyrok, gdy kwota łatwa (≤ 0,75×), Pokuta, gdy gracz jest z tyłu (≥ 1,25×)**. Przy kwocie ≈ 1× wybór jest naprawdę 64/36.
- Mapa polityki (próg A=0,5Q, Q=22): Pokuta jest lepsza, gdy brakuje ≥ 7 przy 1 spinie do końca, ≥ 10 przy 2 i ≥ 13 przy 3, czyli mniej więcej gdy **reszta kwoty > EV_W × spiny + 3**. Taką zasadę gracz może sam wyczuć.
- Zysk z wyboru jest mały: 0,2–2,3 jednostki na rundę (1–7% kwoty). Decyzja jest prawdziwa, ale o niskiej stawce.

### 5b. Trzy Maszyny, czyste przetrwanie (max P(spłata), nadwyżka bez wartości) – Runda Demona

| Q | tylko W | tylko P2 | tylko S | wybór | udział decyzji |
| --- | --- | --- | --- | --- | --- |
| 15 | 0,79 | 0,58 | 0,18 | 0,80 | W 95% |
| 22 | 0,38 | 0,45 | 0,18 | 0,50 | P2 81% |
| 33 | 0,16 | 0,29 | 0,18 | 0,37 | P2 87% |
| 44 | 0,05 | 0,15 | 0,18 | 0,22 | P2 48 / S 43% |
| 66–90 | 0–0,003 | 0,01–0,04 | **0,18** | 0,18 | **S 100%** |

Na worku startowym są trzy sytuacje i trzy Maszyny: kwota łatwa → Wyrok, kwota 1–1,5× → Pokuta, kwota ≥ 3× (Runda Demona ×2 i gracz z tyłu) → Spowiedź jako „ostatnia modlitwa”, która daje stałe 18%.
Po buildzie **Maszyna buildu bierze 95–100% decyzji aż do Q ≈ 3×** (Rzeźnia: Wyrok 100% do Q=44, Spowiedź: P2 100% do Q=44). Spowiedź wraca dopiero przy kwotach beznadziejnych. Zaangażowanie w build zamyka więc wybór Maszyny w środku runu. To zamierzona tożsamość buildu, ale wtedy decyzji trzeba szukać gdzie indziej (stawka, Próba, zatrzymanie bębna).
Uwaga do celu: kara „czysty próg” z nadwyżką w portfelu przenosi wybór na Spowiedź już przy Q=1× (jackpot daje ogromną nadwyżkę). Wartość nadwyżki ponad kwotę jest więc dźwignią, która może premiować jackpoty.

### 5c. „Obie w jednym spinie” vs wybór (ten sam budżet 6 jednostek kosztu)

| Q (× 6·EV_W) | wybór, 6 spinów: U / spłata | obie za 2×, 3 spiny: U / spłata | obie za 1,5×, 4 spiny: U / spłata |
| --- | --- | --- | --- |
| 0,75, próg | 2,3 / 0,68 | 1,1 / 0,54 | **10,0 / 0,73** |
| 1,0, próg | −5,6 / 0,49 | −6,6 / 0,40 | **2,8 / 0,59** |
| 1,5, próg | −21,7 / 0,35 | −23,4 / 0,25 | **−13,9 / 0,38** |
| 2,0, próg | −40,2 / 0,18 | −41,9 / 0,10 | **−32,1 / 0,21** |

- „Obie za 2× koszt” jest słabsze od wyboru we wszystkich 32 komórkach (worek startowy, +2 Gniew, oba buildy × 4 kwoty × 2 kary; strata 0,3–25 U), bo traci wartość opcji i ma o połowę mniej spinów.
- „Obie za < 2×” dominuje wszystko (+7–8 U na rundę przy 1,5×), bo to po prostu rabat na EV.
- Bez rabatu tryb „obie” jest zbędną opcją, a z rabatem – jedyną. Rekomendacja: **nie dawać „obie za dopłatą”**. Albo linie są posiadane i zawsze aktywne (stały koszt spinu, decyzja przenosi się na zakup i rozwój worka; łup wygładzony, cv 1,2), albo gracz co spin wybiera jedną Maszynę.

## 6. Liczby robocze (propozycja; jedna jednostka = 1 s piasku)

| Co | Teraz (koncepcja) | Propozycja | Dlaczego |
| --- | --- | --- | --- |
| Warunek Wyroku | 3 te same | **para w linii = 3 Krwi, trójka = 20**; 5 linii (wiersze + przekątne) | dosłownie hit 0%; para daje hit 66% i rundy bez wygranej 0,1%; trójka 20 daje parytet EV (0,91) |
| Warunek Pokuty | 3 różne | **X: 4 różne = 4 Dusze, 5 różnych = 15; Niewinny w X ×2** | dosłownie hit 87% (stabilna); X‑5 daje 47,5% pustych rund, stopniowana 17% |
| Jackpot (opcjonalny) | – | **Spowiedź: każdy typ grzechu z worka obecny na planszy = 115** (przy 7 typach hit 3,1%) | „7 różnych” = 0 po Rzeźniku; wiązanie z workiem usuwa martwą Maszynę (**niezmierzone** – zmienia profil, gdy typów jest mniej) |
| Koszt spinu | – | 4 | przy powyższych EV/k ≈ 0,90–0,93 dla W, P2 i S (rozrzut ±2%) |
| Kara za niespłatę kwoty | kredyt w Latach (liniowy) | **niedobór × 1,5 w Latach + stała kara ≈ 0,5 × kwota** (np. stały krok Kajdan / +N Lat) | przy karze liniowej rozrzut nie ma znaczenia (wygrywa +2% EV); przy mieszanej W ≤ 0,75×, P2 ≥ 1,25×, mix przy 1× |
| Kwota rundy | rośnie co rundę | **trzymać ≈ 1 × (6 × EV najlepszej Maszyny gracza)** w rundach 1–3, Runda Demona 2× | wtedy wybór Maszyny jest prawdziwy (64/36), a Runda Demona daje rolę Pokucie i Spowiedzi |
| Ułaskawienie Demona | dowolny symbol za Dusze | **Demon nieusuwalny albo cena ≥ 3× zwykłego** | −1 Demon daje +18–40% wszystkim Maszynom – zakup obowiązkowy |
| Kat | dzika karta | **dzika karta tylko do pary** (trójka wymaga 2 grzechów) albo cena ≥ 2× grzechu | +1 Kat = +70% Wyroku (= ≈ 8 kopii grzechu) – niezmierzony wariant, do sprawdzenia |
| „Obie Maszyny w jednym spinie” | – | **nie** (albo linie zawsze aktywne, albo wybór na spin) | za 2× – zawsze gorsze od wyboru, za < 2× – dominuje |

Profil po zmianach (worek startowy): W hit 66% / cv 1,2 / 0,1% pustych rund; P2 hit 26% / cv 2,2 / 17%; S hit 3% / cv 5,6 / 83%. EV/k 0,91 / 0,93 / 0,90.

## 7. Ryzyka i czego model nie pokazuje

- **Model, nie gra.** Zasady są moim odczytem koncepcji (Demon = martwe pole, Kat = dzika karta, Niewinny = typ w X). Inna interpretacja zmienia liczby nawet o dziesiątki procent (np. Demon „jawna szansa” zamiast martwego pola).
- **Waluty są zrównane 1:1:1.** W grze Krew kupuje symbole, a Dusze ulepszenia, więc gracz potrzebuje obu. To osobny powód, by grać „słabszą” Maszyną, i może być mocniejszy niż rozrzut. Nie mierzyłem go – trzeba modelu sklepu.
- Spłata kwoty dowolną walutą to założenie. Jeśli kwota jest tylko w Krwi albo tylko w piasku, druga Maszyna wypada z rachunku kwoty.
- Lata z Wyroku (0,18–0,32 na spin) nie są wliczone do EV. Gdy 1 Lato ≈ 2 jednostki, Wyrok traci 10–18% i parytet się przesuwa (wtedy trójka 25 zamiast 20).
- DP to gracz idealny. Człowiek będzie się trzymał ulubionej Maszyny dłużej, a zysk z wyboru (1–7% kwoty) może być dla niego niewyczuwalny – to pytanie do playtestu.
- Nie modelowałem: stawki ×2/×3, zatrzymania bębna, Relikwii, kaskady, postaci, ucieczki Naznaczonego. Zatrzymanie bębna zmniejsza rozrzut Pokuty (dobiera brakujący typ) i może przesunąć jej rolę.
- „Bez fałszywych prawie‑trafień”: przy P2 „4 różne” to mała wygrana, nie prawie‑trafienie. Za to Spowiedź „6 z 7” będzie się wyświetlać w ≈ 24% spinów jako prawie‑jackpot – kwestia UI.
- Buildy zamykają wybór Maszyny w środku runu. Jeśli autor chce wyboru do końca, potrzebna jest Runda Demona, która celuje w build (jawnie), albo kwota zależna od Maszyny.
