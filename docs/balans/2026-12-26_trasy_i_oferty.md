# Losowe trasy i oferty obcych firm – pomiar [sim], 26.12.2026

Prawdziwa logika gry bez ekranu, 990 rozegranych żyć, 30 tych samych ziaren (1000–1029) w każdym wariancie, 0 błędów skryptów. Gra = kopia drzewa roboczego z ok. 10:03 UTC (HEAD 4c179f1 + zmiany niezacommitowane innych agentów). Danych i kodu gry nie zmieniałem; zmiany liczb tylko w pamięci symulacji. „Monety” = Krew.


> **Stan po rundzie 26.12 (2) – czytaj najpierw.** Wszystko poniżej to pomiar na liczbach **sprzed zmian**
> (kopia gry z ok. 10:03 UTC 26.12.2026). Po pomiarze autor zatwierdził propozycje 1–7 i są one wdrożone w danych
> (lista: `docs/decyzje_gameplay.md`, sekcja „Runda 26.12 (2): otwarte pytania”). Słowa „dziś” i „koszt dziś”
> w tym raporcie znaczą więc „przed zmianami”. **Sprawdzenie po zmianach jest w sekcji „Po zmianach” na końcu**;
> liczby nadal robocze. Propozycja 8 (kapanie) i obie „otwarte sprawy do Mechanika” czekają.
> Kopia raportu Analityka z `scratchpad/decyzje12/analityk/RAPORT.md`; uwagi o stanie dopisane przy kontroli.

Boty: **zrównoważony** (buduje i kręci po równo, schodzi przy pierwszej okazji), **budowniczy** (do 8 pułapek, gra całe piętra), **nowicjusz** (dwa razy wolniejszy, nie naprawia), **hazardzista** (2 pułapki, wszystko w automat). Do 3 pięter na życie.

## Odpowiedź w skrócie (stan przed zmianami)

- **Trasy są równe.** Liczba stworów między ziarnami różni się o ok. ±5% (10 000 wylosowanych tras: 377–412 na życie dla 90% przypadków, skrajnie 356–434). Nie znalazłem trasy niegrywalnej: budowniczy i zrównoważony wygrali 60/60. O wyniku decyduje styl gry i losowy czas piętra (600–900 s), nie układ sal.
- **NIMB był pułapką.** „Zawsze NIMB” jest gorsze niż „nigdy nic” (27/30 zamiast 30/30; przy krótszym zegarze 28/30 zamiast 30/30).
- **Siarka jest lepsza od NIMB** i nie gorsza niż brak ofert u zwykłego gracza. Haczyki czasowe prawie nic nie kosztują.
- **Oczywisty wybór: Zaliczka** (advance). +300 Krwi za darmo.
- **Kontrola kosztuje prawie nic.**

## Tabela wariantów

| Wariant | Bot | Wygrane | Piętra (śr.) | Życie (mediana) | Sale | Monety zarobione | Zegar przed bossem |
| --- | --- | --- | --- | --- | --- | --- | --- |
| nigdy nic | zrównoważony | 30/30 | 3,0 | 1117 s | 17,4 | 1759 | 107 s |
| zawsze NIMB | zrównoważony | **27/30** | 3,0 | 1115 s | 17,3 | 1725 | 109 s |
| zawsze Siarka | zrównoważony | 30/30 | 3,0 | 1109 s | 17,4 | 1908 | 103 s |
| bierze wszystko | zrównoważony | 29/30 | 3,0 | 1119 s | 17,4 | 1794 | 104 s |
| nigdy nic | budowniczy | 30/30 | 3,0 | 968 s | 22,4 | 1865 | 414 s |
| zawsze NIMB | budowniczy | 30/30 | 3,0 | 963 s | 22,4 | 1865 | 414 s |
| zawsze Siarka | budowniczy | 30/30 | 3,0 | 961 s | 22,4 | 2033 | 393 s |
| bierze wszystko | budowniczy | 30/30 | 3,0 | 963 s | 22,4 | 1935 | 399 s |
| nigdy nic | nowicjusz | 24/30 | 2,9 | 1488 s | 16,3 | 1558 | 70 s |
| zawsze NIMB | nowicjusz | 24/30 | 3,0 | 1493 s | 16,7 | 1583 | 70 s |
| zawsze Siarka | nowicjusz | 24/30 | 2,9 | 1458 s | 16,0 | 1654 | 69 s |
| nigdy nic | hazardzista | 0/30 | 2,8 | 1032 s | 10,3 | 1007 | nie dochodzi |
| krótki zegar 450–600 s: nigdy / NIMB / Siarka | zrównoważony | 30 / 28 / 29 z 30 | 3,0 | 967 / 968 / 951 s | 17,4 | 1680 / 1658 / 1820 | 75 / 75 / 73 s |
| stały plan (bez losowania) | zrównoważony | 30/30 | 3,0 | 1047 s | 15,0 | 1632 | 153 s |
| stały plan | budowniczy | 30/30 | 3,0 | 918 s | 21,0 | 1791 | 424 s |

NIMB: 5 porażek, których nie było bez ofert, 0 w drugą stronę (z 60 par, p ≈ 0,06 – mocna poszlaka, nie pewnik). Wszystkie na bossie głównym, zepsute pułapki: Krew poszła na druki zamiast na automat bitewny (1077 zamiast 1213).

## Pojedyncze druki (tylko ten druk, podpisany przy pierwszej okazji; różnica wobec „nigdy”, te same ziarna)

| Druk | Koszt w pomiarze (przed zmianami) | Co zmierzyłem | Ocena |
| --- | --- | --- | --- |
| Zaliczka (Siarka) | -45 s po 3 min | Krew +302, zegar przed bossem -3 s (szum) | **oczywisty wybór** |
| Kwarc (NIMB) | 40 Dusz | życie -6 s, mniej obrażeń w pułapki (-22) | dobry, jedyny dobry z NIMB |
| Nadciśnienie (Siarka) | -10 s co 90 s | życie -11 s, obrażenia -113, przed bossem -10 s | dobry |
| Druga zmiana (Siarka) | -20% na bossa | życie -7 s, obrażenia -78 | dobry |
| Zawory (Siarka) | ceny +15% | +8 Zaworów, które i tak zostają niewydane | obojętny |
| Onyks (Siarka) | -40 s | brak mierzalnej różnicy | obojętny |
| Stawka kadrowa (NIMB) | 50 Dusz | brak mierzalnej różnicy | obojętny |
| Gwarancja (NIMB) | 100 Krwi | brak zysku (naprawa za Zawory i tak starcza) | słaby |
| Umowa z centralą (Siarka) | -10% pułapek | obrażenia +50, życie +7 s, 29/30 | lekko na minus |
| Procedura (NIMB) | 8 Zaworów | brak zysku, mniej napraw (5,7 zamiast 7,8), 29/30 | **pułapka** |
| Premia za wyniki (NIMB) | 120 Krwi | +32 Dusze (a zostaje ich ok. 170), 29/30 | **pułapka** |
| Dodatkowe biurko (NIMB) | 250 Krwi | **nic nie robi** – limit Gniazd jest wyłączony (`floor.slots_block` false) | **pusta, najdroższa** |

Druki unieważnialne (Stawka, Premia, Procedura, Nadciśnienie, Druga zmiana, Umowa) przy jednym podpisie przepadały w ok. 40–60% żyć, więc ich zmierzone skutki są rozcieńczone.

## Kontrola (Podejrzenie)

Szansa kontrolera na jedno kręcenie: 1,24% bez umów, 1,42% po NIMB (+15%), 1,60% po Siarce (+30%) [rachunek]. W grze: ok. 1,0 wizyty na życie bez umów, +0,1–0,2 z ofertami. Nawet przy +100% za każdy podpis tylko +0,4 wizyty i 29/30 wygranych. Gracz, który mało kręci (budowniczy, 21 kręceń), praktycznie nigdy nie ma kontroli.

## Trasy: szczegóły

- Gdzie kończy się życie: budowniczy i zrównoważony zawsze wygrywają; nowicjusz 2× na 2. piętrze (zegar), 4× na 3. (pułapki); hazardzista 6× na 2., 24× na 3. piętrze, zwykle już w 2. sali. To kwestia 1–2 pułapek, nie układu sal.
- Obie porażki nowicjusza z zegara: piętro z czasem 605 i 649 s (u wygranych mediana 778 s).
- Piętro 1 nie może zabić pułapek: 0 obrażeń w 649 salach (plan bez ataku).
- Szablony (czas sali na 2. / 3. piętrze): rój 15 / 23 s, standard 28 / 38 s, elita 22 / 31 s, kapanie **48 / 65 s** – o ok. 70% dłużej przy podobnym zagrożeniu. Elita nie jest wyraźnie trudniejsza od standardowej; rój na 3. piętrze psuje pułapki najczęściej (0,19 na salę, standard 0,09).
- Losowa trasa ma więcej sal niż stały plan: życie +73 s, Krew +128, zegar przed bossem 153 → 107 s.
- Liczba sal (losowa) ustawia dochód: Krew za fale u zrównoważonego 1250–1550, korelacja sal z zarobkiem 0,77 (budowniczy 0,91).
- Przystanki: 20% pierwszych pięter nie ma oferty; na całe życie 0–6 ofert, średnio 3,3.

## Propozycje (decyduje autor; dane zmienia Mechanik/Projektant)

Stan 26.12: 1–7 **wdrożone** (zatwierdził autor), 8 **czeka**.

1. [WDROŻONE – druk usunięty] **Usunąć „Dodatkowe biurko”** z `data/side_deals/deals.json` (albo włączyć limit Gniazd). Skutek: koniec płacenia 250 Krwi (ok. 14% zarobku) za nic.
2. [WDROŻONE: +25 Krwi za falę] **Premia za wyniki:** nagroda za falę `add_souls 5` → `add_blood 25`. Sprawdzone przy 15 Krwi: +97 Krwi za koszt 120, 30/30 (było 29/30) – jeszcze pod kreską; przy 25 wychodzi ok. +40 netto (rachunek).
3. [WDROŻONE] **Gwarancja** koszt 100 → 40 Krwi; **Procedura** 8 → 4 Zawory i +15% → +30% na bossa. Sprawdzone razem z 1 i 2 (przy 15 Krwi): „zawsze NIMB” 30/30 zamiast 27/30, Krew na automat 1221 zamiast 1077, obrażenia w pułapki 746 zamiast 825. Wkładu każdej zmiany osobno nie rozdzielałem.
4. [WDROŻONE] **Zaliczka** 300 → 150 Krwi. Przed zmianą było to 17% dochodu za darmo. Oczekiwane: nadal opłacalna, ale nie automatyczna. Nie sprawdzone symulacją (czysta arytmetyka).
5. [WDROŻONE] **Stawka kadrowa** -15% → -30% cen. W Sklepie wydaje się ok. 260 Krwi na życie, więc rabat jest niewidoczny. Oczekiwane ok. 60–80 Krwi oszczędności (rachunek).
6. [WDROŻONE] **Podejrzenie** `side_deals.risk_pct` 15/30 → 50/100. Oczekiwane: kontrola najwyżej raz na ok. 80 kręceń (tyle zmierzyłem przy +100%) zamiast 96 przed zmianą z umowami – nadal łagodnie. Jeśli ma boleć naprawdę, potrzebna inna dźwignia (np. `reels.visit.max_per_floor` 1 → 2, niezmierzone; rusza też grę bez umów).
7. [WDROŻONE] **Czas piętra** `phase.floor_time_s` 600–900 → 660–840. Sprawdzone: nowicjusz 24/30 → 26/30, porażki z zegara 2 → 0; zrównoważony dalej 30/30 (zegar przed bossem +20 s).
8. [CZEKA – niewdrożone] **Kapanie** `templates.trickle.spawn_every_s` 3 → 2. Oczekiwane: sale o ok. 1/3 krótsze, koniec nudnych 48–65 s (niesprawdzone). Opcjonalnie obok: `gen.battles` [[4,6],[5,6],[5,7]] → [[5,5],[5,6],[6,6]], żeby zarobek mniej zależał od losu.

## Czego nie dało się zbadać

- **Położenie Sklepu:** Sklep jest też dostępny w każdym przygotowaniu (`shop_only_on_route` false), a boty kupują głównie Kwarc – przystanek prawie nic nie zmienia w symulacji. Nie puszczałem osobnych wariantów.
- **Położenie oferty:** zrównoważony schodzi przy pierwszej okazji i często omija drugą połowę pięter 1–2; wpływu miejsca nie da się rozdzielić przy 30 ziarnach.
- **Mądry wybór druków:** boty biorą losowy z trzech. Gracz, który czyta, ominie puste druki, więc NIMB wyjdzie mu lepiej niż w tabeli.
- **Onyks:** bot często nie ma wolnego gniazda na kryształ, więc „brak różnicy” może zaniżać jego wartość.
- **Haczyki czasowe u wolnego gracza:** jedna porażka na 1. piętrze po Onyksie (-40 s); próbka za mała na wniosek.
- Tylko pierwsza postać i Krąg 1; czy to jest zabawne i czy teksty są czytelne – poza symulacją.

## Otwarte sprawy (do Mechanika) – nadal otwarte po rundzie 26.12 (2)

- **Koszt czasu z druków przepada z piętrem.** Na piętrach 1–2 niewykorzystany zegar i tak znika przy zejściu, więc „-45 s” zwykle nie kosztuje nic. Żeby haczyk działał, trzeba go odejmować także od następnego piętra (zmiana zasad, nie liczby).
- Towar „+1 Gniazdo” w Sklepie ma ten sam problem, co miało usunięte już „Dodatkowe biurko”: nic nie daje, bo limit Gniazd jest wyłączony (z kodu, nie mierzone).
- Te 990 żyć to pomiar, nie pełna regresja; `sim/stan_silnika.json` nie był ruszany, dziennika `docs/balans/LOG.md` nie ma w repo. `sim/KATALOG.md` ma jeszcze stare wartości (alarm o `extra_desk`, Zaliczka +300) – do poprawienia przez Analityka.

## Po zmianach (sprawdzenie [sim], 26.12.2026, HEAD e3b47a0 + zmiany niezacommitowane)

540 rozegranych żyć, 0 błędów skryptów, ziarna 1000–1029 (zegar dla nowicjusza dodatkowo 1030–1059). Danych i kodu gry nie zmieniałem. Liczby z drzewa roboczego: Gwarancja 40, Premia 120 → +25 Krwi za falę, Procedura 4 Zawory / +30%, Stawka -30%, Zaliczka 150, Podejrzenie 50/100, czas piętra 660–840, bez „Dodatkowego biurka”. Inne świeże zmiany w drzewie nie ruszają tych botów: ze starym zegarem „nigdy” wyszło co do sekundy jak w poprzednim pomiarze.

### W skrócie
- **NIMB przestał szkodzić.** Zrównoważony 30/30 (było 27/30), nowicjusz 26/30 jak bez ofert. Jest teraz mniej więcej neutralny, nie mocny.
- **Zaliczka 150 nadal jest oczywista dla dobrego gracza**: +147 Krwi, 30/30, czas bez zmian. U nowicjusza nie jest darmowa (24/30 zamiast 26/30, mała próbka).
- **Kontrola przy 50/100 praktycznie nic nie kosztuje** (+0,1–0,2 wizyty na życie).
- **Czas 660–840 pomaga nowicjuszowi trochę**: 50/60 zamiast 46/60 wygranych; porażki z zegara 1 zamiast 3.

### Tabela przed / po („przed” = stare liczby ofert i zegar 600–900)

| Wariant | Bot | Wygrane przed → po | Życie (med.) przed → po | Krew zarobiona (brutto) przed → po | Obrażenia w pułapki przed → po | Zegar przed bossem przed → po |
| --- | --- | --- | --- | --- | --- | --- |
| nigdy nic | zrównoważony | 30 → 30 | 1117 → 1142 s | 1759 → 1767 | 764 → 761 | 107 → 144 s |
| zawsze NIMB | zrównoważony | **27 → 30** | 1115 → 1138 s | 1725 → 1861 | 825 → 739 | 109 → 143 s |
| zawsze Siarka | zrównoważony | 30 → 30 | 1109 → 1143 s | 1908 → 1841 | 691 → 708 | 103 → 130 s |
| bierze wszystko | zrównoważony | 29 → 30 | 1119 → 1140 s | 1794 → 1864 | 745 → 717 | 104 → 144 s |
| tylko Zaliczka | zrównoważony | 30 → 30 | 1117 → 1141 s | 2062 → 1914 | 723 → 746 | 110 → 144 s |
| nigdy nic | nowicjusz | 24 → 26 | 1488 → 1586 s | 1558 → 1632 | 764 → 815 | 70 → 72 s |
| zawsze NIMB | nowicjusz | 24 → 26 | 1493 → 1585 s | 1583 → 1723 | 802 → 774 | 70 → 70 s |
| zawsze Siarka | nowicjusz | 24 → 25 | 1458 → 1552 s | 1654 → 1649 | 691 → 734 | 69 → 65 s |
| tylko Zaliczka | nowicjusz | – → 24 | – → 1573 s | – → 1716 | – → 766 | – → 73 s |

Zrównoważony, różnica wobec „nigdy” na tych samych ziarnach i tym samym zegarze (średnia ±95%), przed → po:

| Wariant | Krew brutto | Obrażenia w pułapki | Zegar przed bossem |
| --- | --- | --- | --- |
| NIMB | -34 ±31 → +94 ±43 (z czego ok. 95 wraca na opłaty, więc netto ok. 0) | +38 ±25 → -22 ±21 | -4 ±3 → -1 ±5 s |
| Siarka | +149 ±53 → +74 ±27 (bez opłat) | -73 ±43 → -53 ±39 | -15 ±8 → -23 ±9 s |
| tylko Zaliczka | +303 ±4 → +147 ±4 | -41 ±17 → -15 ±20 | -3 ±5 → -7 ±8 s |

### Szczegóły
- **NIMB:** Premia za wyniki daje średnio 148 Krwi na podpis przy koszcie 120 (netto ok. +28, nowicjusz +34); kontroler unieważnił ją w 5 z 20 żyć zrównoważonego. Przed zmianą była pod kreską. Pozostałych druków NIMB osobno nie mierzyłem.
- **Zaliczka:** koszt -45 s po 3 min zrównoważony w praktyce gubi (przy zejściu z 1. piętra ma 187 s zapasu, z 2. ok. 230 s, a zegar następnego piętra liczy się od nowa). Nowicjusz: 2 życia przegrane tylko z Zaliczką, 0 odwrotnie.
- **Kontrola:** ten sam kod, 15/30 → 50/100: wizyty na życie NIMB 1,10 → 1,23, Siarka 1,13 → 1,33, wszystko 1,10 → 1,30 (bez umów 0,93); unieważnione druki 13 → 16, 11 → 13, 14 → 18 na 30 żyć; Krew najwyżej -10 (w granicy błędu), zegar różnica poniżej 1 s, 30/30. Wzrost szansy tnie bezpiecznik `reels.visit.max_per_floor` 1 i `min_spins_between` 15 (z kodu i danych).
- **Czas piętra, nowicjusz:** ziarna 1000–1029: 24 → 26/30 (to powtórka wcześniejszej weryfikacji, ten sam wynik); nowe ziarna 1030–1059: 22 → 24/30. Razem 46 → 50/60; 4 życia wygrane tylko z nowym zegarem, 0 odwrotnie (p ≈ 0,13 – poszlaka). 9 z 10 pozostałych porażek to zepsute pułapki, nie zegar; ten bot nie naprawia pułapek.

### Nowe propozycje (decyduje autor; wszystkie liczby robocze)
1. **Zaliczka: nie dokładać ceny w czasie ani w obrażeniach bossa.** Sprawdziłem wariant „+150 Krwi, -15% obrażeń w bossa” zamiast -45 s (`data/side_deals/deals.json` `advance.effects[1]`): zrównoważony dalej bez kosztu (30/30, +148 Krwi), nowicjusz 23/30 zamiast 26/30. Odrzucam – boli tylko słabszego. Zostawić 150 jako „dobry druk” albo zejść na 100 (niezmierzone). Żeby koszt czasu działał na dobrego gracza, musi przechodzić na następne piętro (zasada, do Mechanika).
2. **Podejrzenie: zostawić 50/100**, dalsze podnoszenie nie ma sensu. Jeśli kontrola ma boleć: mniej druków do wyboru przy aktywnej umowie albo `reels.visit.max_per_floor` 1 → 2 (oba niezmierzone; drugie rusza też grę bez umów).
3. **Czas piętra: zostawić 660–840.** Dalsza pomoc nowicjuszowi to pułapki na 3. piętrze, nie zegar – najpierw zmierzyć nowicjusza, który naprawia.

### Czego ten pomiar nie pokazuje
Zrównoważony wygrywa 30/30 w każdym wariancie, więc u niego ceny widać tylko w zapasach (zegar, obrażenia), nie w wygranych. Boty biorą losowy druk z pokazanych, nie czytają. Budowniczego i hazardzisty nie powtarzałem. Nie jest to pełna regresja. `sim/KATALOG.md` nadal ma stare wartości (alarm `extra_desk`, Zaliczka +300).

Powtórka: etap `G` w `sim/scenariusze/trasy_oferty.json` (dopisany), plany dodatkowe i tabele w `/tmp/claude-0/s/944135267093/scratchpad/pytania26/analityk/` (`plan_h.json`, `plan_i.json`, `tabele.txt`, `tabele_i.txt`).
