# Koperty i Karty Losu

Robocze założenia, wersja 2 (28.10.2026). Uzupełnia Koncept v2 (sekcja 8), Maszyny v3, Krew i Dusze, Lata i Perki. Liczby są robocze – trzymamy je w danych i ustalamy w symulatorze. Wygląd (Koperty, karty, ilustracje, animacje, HUD) jest w systemie designu, w grupie **Koperty i karty** i w sekcji **Ekrany · Koperty**.

## 1. Idea w jednym akapicie

Demon nie sprzedaje talii, tylko **zapieczętowane Koperty**, jak liściki z „Piły”. W środku są **Karty Losu**. Każdy rodzaj Koperty obiecuje co innego: Szara daje drobiazgi, Czerwona karmi zabijanie, Popielata kupuje trwałą łaskę za Dusze, Czarna to rzut o kawał życia, a Drobny Druk to umowa, którą demon podsuwa sam. W prawie każdej może trafić się coś złego. **Gracz nie zna szans i nie wie, co jest w środku, dopóki karty nie odsłoni.** Złe karty bolą krótko: są jednorazowe albo trwają chwilę, nigdy do końca życia.

---

## 2. Zasady ogólne

| Zasada | Ustalenie |
| --- | --- |
| Gdzie | Zakładka **ENVELOPES** w prawym panelu Piwnicy. Drobny Druk przychodzi od demona (sekcja 4.6). |
| Zakup | Klik w Kopertę = zakup. Widać tylko cenę. **Szans ani zawartości nie pokazujemy.** |
| Cena | Czas + jedna waluta (Czarna: sam czas). Wszystkie ceny to pełne liczby kończące się na 0 albo 5. Kolejna Koperta tego samego rodzaju w tym życiu jest droższa (sekcja 4). Reset co życie. |
| Otwieranie | Pauza decyzyjna, jak Lada Demona. Wszystkie karty mają ten sam rewers i odwracają się tak samo. **Rzadkość widać dopiero po odsłonięciu.** |
| Kiedy działa karta | **Natychmiast** – po zamknięciu ekranu. **Ręka** – gracz zagrywa, kiedy chce. **Do końca życia** – tylko dobre karty (Łaski i Klucz). |
| Złe karty | Tylko jednorazowe albo na chwilę (do 1:00). Nic złego z Koperty nie trwa do końca życia. |
| Ręka | **2 sloty** na start, perki dokładają (sekcja 7). |
| Waluta z kart | Krew i Dusze z kart po prostu wpadają do puli. Bez limitu i bez wpływu na Wagę. |
| Przekleństwo nie zabija | Jeśli strata czasu sprowadziłaby piasek do zera, zostaje 0:05. |
| Kajdany | Osobny system demona (Lata). Koperty nigdy ich nie dają. |
| Bez gwarancji | Nie ma licznika pecha ani gwarantowanych rzadkich kart. |

### 2.1 Wzmocnienia i przekleństwa na czas – jak działają

Dotyczy wszystkich kart, które działają „przez chwilę” albo „na następne N razy”.

- Po zagraniu pod klepsydrą pojawia się **ikona efektu** z licznikiem: czas (`0:20`) albo liczba użyć (`3×`). Dobre efekty mają ramkę `bone`, złe `alarm`.
- **Ta sama karta drugi raz nie sumuje się** – odświeża licznik do pełna.
- **Różne efekty działają razem.** Mnożniki się dodają (+20% i +25% = +45%), nie mnożą.
- Licznik czasu płynie z czasem gry: w pauzie decyzyjnej stoi.
- „Następne N” liczy tylko pasujące zdarzenia, np. Rzeźnicki Hak liczy tylko zabójstwa w Wyrokach.

---

## 3. Rodzaje Kopert – przegląd

| Koperta | Kod | Skąd | Cena (pierwsza) | Wzrost ceny | Karty | Jak się otwiera | Złe karty |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Szara** | `grey` | Sklep | 25 Krwi + 0:05 | ×1,25 | 3 | wszystkie trzy dla gracza | 10% na kartę, lekkie |
| **Czerwona** | `red` | Sklep | 60 Krwi + 0:10 | ×1,25 | 3 | wszystkie trzy | 20% na kartę, maks. 1 |
| **Popielata** | `ash` | Sklep | 120 Dusz + 0:10 | ×1,5 | 3 | gracz bierze 1 z 3 | jawne klauzule |
| **Czarna** | `black` | Sklep | 2:00 piasku | +0:30 | 1 | w ciemno | 45% |
| **Drobny Druk** | `fine_print` | Demon, 5:00 i co 10:00 | darmowa | – | 2 | obie albo żadna | zawsze 1, zakryta |

**Ceny po kolejnych zakupach** (zaokrąglone do 5, Dusze do 10):

| Koperta | 1. | 2. | 3. | 4. | 5. |
| --- | --- | --- | --- | --- | --- |
| Szara | 25 | 30 | 40 | 50 | 60 |
| Czerwona | 60 | 75 | 95 | 120 | 150 |
| Popielata | 120 | 180 | 270 | 400 | 600 |
| Czarna | 2:00 | 2:30 | 3:00 | 3:30 | 4:00 |

Czas dokładany do ceny (0:05 / 0:10) się nie zmienia.

---

## 4. Rodzaje Kopert – szczegóły

### 4.1 Szara – „Zsyp”

Tania, bezpieczna, na początek życia. Główne źródło Złomu z Kopert.

- **Rzadkość (ukryta):** 1: 60% · 2: 30% · 3: 9% · 4: 1%.
- **Złe karty:** 10% na kartę, tylko rzadkość 1–3 (Sypki Piasek, Zacięcie, Lichwa).
- **Pula:** Czas, Części, wzmocnienia ogólne, Przetasuj Kolejkę, rzadko Kwarc.

**Wzmocnienia ogólne** to krótkie efekty na całą Piwnicę, bez względu na rodzinę Maszyn:

| Karta | Działanie | Szczegóły |
| --- | --- | --- |
| Naoliwione Tryby | Wszystkie Maszyny pracują 20% szybciej przez 0:20 | Skraca cykl, czyli więcej ofiar na minutę. Nie przyspiesza Klepsydry. |
| Pełna Garść | Następne 5 łupów +25% | Łup = Krew albo Dusze z dowolnej Maszyny. Liczy się każda ofiara, która coś dała. |
| Łut Szczęścia | Następna Próba +20 pkt szansy przeżycia | Działa na najbliższą Próbę, ręczną albo automatyczną. Nie łączy się z zakładem, zakład widzi już nową szansę. |

**Przetasuj Kolejkę** (karta na Rękę):

- Gracz zagrywa ją, przeciągając na drzwi albo klikając.
- Wszyscy Potępieni czekający w kolejce (do 3, ci z wyceną nad głową) odchodzą. Demon od razu przysyła tylu samo nowych, wylosowanych z tej samej puli co zawsze (Przechył tego życia).
- Ofiar, które już są w Maszynach, karta nie rusza.
- Po co: kolejka nie pasuje do Maszyn (zły grzech, sami Lekcy, brak Niewinnego), a gracz chce spróbować jeszcze raz.

### 4.2 Czerwona – „Rzeźnicka”

Koperta ścieżki Krwi. Wzmocnienia są umiarkowane, a cena szybko rośnie, żeby nie dało się jej kupować bez końca.

- **Rzadkość (ukryta):** 1: 20% · 2: 35% · 3: 30% · 4: 12% · 5: 3%.
- **Złe karty:** 20% na kartę, maksymalnie 1 w Kopercie. **Uderzają w ocalanie:** Zatwardziałość, Zgaszona Świeca, Pośpiech, Zacięcie.
- **Pula:** wzmocnienia Wyroku, Krwawy Zastrzyk, Wezwij Ciężkiego, krwawe Pakty, Mechanizm, Skrzynia Mechanika, rzadko Granat.

**Wzmocnienia Wyroku** działają tylko na Maszyny rodziny Wyrok:

| Karta | Działanie | Szczegóły |
| --- | --- | --- |
| Rzeźnicki Hak | Następne 5 zabójstw w Wyrokach +50% Krwi | Licznik `5×` pod klepsydrą. Dodaje się do Passy i dopasowania grzechu. |
| Ostrzałka | Wyroki pracują 25% szybciej przez 0:30 | Jak Naoliwione Tryby, ale tylko Wyroki i mocniej. |
| Gorąca Passa | Przez 0:30 Passa nie wygasa | Normalnie Passa rośnie o +5% za zabójstwo w ciągu 4 s i spada, gdy przerwa jest dłuższa. Z tą kartą przerwa nie ma znaczenia, a Passa dalej rośnie do ×2. |

**Krwawy Zastrzyk:** +40 Krwi od razu.

**Wezwij Ciężkiego** (Ręka): pierwszy w kolejce Potępiony zamienia się w Ciężkiego grzesznika (wycena ×1,5 w obu walutach, grzech zostaje ten sam). Zagrywa się na kolejkę.

**Krwawe Pakty** – karty na Rękę, zagrywa się je, przeciągając na demona. Pakt **najpierw daje**, potem zabiera. Koszt jest zawsze krótki albo jednorazowy.

| Pakt | Co dostajesz od razu | Co płacisz | Uwagi |
| --- | --- | --- | --- |
| Dwie Strony Monety | Następne 3 Próby: przeżycie daje ×2 Dusz, śmierć ×2 Krwi | Szansa przeżycia tych 3 Prób jest zawsze dokładnie 50% (pomoc, przeszkoda i kryształy nie działają) | Dobre, gdy szanse są niskie; złe, gdy były wysokie. |
| Ostatnia Próba | Następna Próba daje ×3 Krwi | Ta Próba kończy się śmiercią, bez szansy na Ocalałego | Zamienia Próbę w bardzo drogi Wyrok. |
| Krwawy Weksel | +120 Krwi od razu | Przez 0:45 wszystkie Maszyny Pokuty stoją | Pokuta stoi, czyli ofiary do niej nie wchodzą. |

### 4.3 Popielata – „Pokutna”

Koperta ścieżki Dusz. Daje **jedną** Łaskę do końca życia, więc jest najdroższa i najszybciej drożeje.

- **Jak działa:** 3 karty leżą zakryte. Gracz odsłania wszystkie (jedną po drugiej) i **wybiera jedną**. Pozostałe płoną.
- **Rzadkość (ukryta):** 3: 50% · 4: 40% · 5: 10%.
- **Pula:** Łaski (niżej), Dziesięcina, Wezwij Niewinnego, Kwarc, Granat.
- **Limit:** każdą Łaskę można mieć najwyżej **2 razy** w jednym życiu. Łaski, których gracz ma już 2, nie wypadają.
- **Dlaczego nie jest za mocna:** cena 120 Dusz to tyle, co jeden Okup (RANSOM, −5% piasku). Pojedyncza Łaska jest słabsza niż Okup, ale gracz ma wybór z trzech. Druga Popielata kosztuje już 180, trzecia 270.

**Łaski – każda po kolei:**

| Łaska | Rz. | Efekt do końca życia | Szczegóły |
| --- | --- | --- | --- |
| Cichy Piasek | 3 | Klepsydra płynie 2% wolniej | Dolicza się do tego samego limitu co Okup: łącznie najwyżej −15%. Gdy limit jest pełny, karta nie wypada. |
| Szczerość | 3 | Pasek Nawrócenia Ocalonego krótszy o 20% | Ocaleni szybciej zostają pomocnikami. Działa też na tych, którzy już się nawracają. |
| Ciepła Cela | 4 | +1 miejsce w Celi | Darmowe miejsce, nie podnosi ceny kolejnych miejsc u demona. Cela daje dalej +15 Dusz co 20 s za każdego Ocalonego. |
| Łaska Prób | 4 | Wszystkie Próby +5 pkt szansy przeżycia | Dodaje się do kryształów i pomocy. Szansa nigdy nie przekracza 95%. |
| Żałobny Welon | 4 | Dusze z Maszyn Pokuty +10% | Tylko Pokuta; Dusze z Prób i z Celi bez zmian. |
| Odkupienie | 5 | Każdy Ocalały oddaje +0:03 piasku | Działa w chwili ocalenia, także z Prób. |

**Inne karty Popielatej:**

- **Dziesięcina** – +60 Dusz od razu.
- **Wezwij Niewinnego** (Ręka) – pierwszy w kolejce staje się Niewinnym (wysoka wycena Dusz, Alembik daje z niego Onyks albo Opal).
- **Kwarc, Granat** – kryształ trafia do zapasu, jak kupiony u demona.

**Klauzule (zło jawne):**

- Około 30% kart w Popielatej ma **klauzulę** wypisaną na dole karty.
- Karta z klauzulą daje **podwójny efekt** (np. Ciepła Cela +2 miejsca, Cichy Piasek −4%).
- Klauzula to **jednorazowa albo krótka kara**, płacona od razu po wyborze karty: Pośpiech (Klepsydra 2× szybciej przez 0:15), Zatwardziałość (następne 3 Próby −20 pkt), Zgaszona Świeca (jeden Ocalały ucieka z Celi) albo Krzepnięcie (Passa spada do ×1).
- Klauzula liczy się do limitu 2 sztuk tak jak zwykła karta, a podwójny efekt liczy się do limitu Okupu.
- Ryzyko jest w wyborze, a nie w losie: gracz widzi karę, zanim weźmie kartę.

### 4.4 Czarna – „Rzut o życie”

Czysty hazard. Płacisz czasem, czyli kawałkiem życia.

- **1 karta odkrywana w ciemno.**
- **Wynik (ukryty):** 45% zła karta (rzadkość 5–6), 45% mocna karta (rzadkość 5–6), 10% Demoniczna (7).
- **Tylko tutaj:** Klucz, karty Lat, Onyks, Opal, Pożyczona Godzina, Zatrzymana Klepsydra, Pożyczka u Demona.
- **Perk Woskowa Pieczęć:** pierwsza Czarna w życiu nie może dać złej karty.

**Dobre karty Czarnej:**

| Karta | Rz. | Działanie |
| --- | --- | --- |
| Pożyczona Godzina | 5 | +3:00 od razu |
| Odzyskany Rok | 5 | +2 Lata |
| Onyks | 5 | +1 Onyks |
| Krwawy Weksel | 5 | Pakt (jak w Czerwonej) |
| Pożyczka u Demona | 5 | Pakt: +2:00 teraz, po 3:00 demon zabiera 2:30. Licznik spłaty wisi pod klepsydrą. Spłata nie zabija (zostaje 0:05). |
| Zatrzymana Klepsydra | 6 | Piasek stoi przez 0:45. Maszyny pracują dalej. |
| Opal | 6 | +1 Opal |
| **Klucz** | 7 | +1 Gniazdo do końca życia (niżej) |
| Zwrócona Dekada | 7 | +10 Lat |

**Klucz – dokładnie:**

- Po odsłonięciu licznik Gniazd w panelu rośnie o 1 (np. `SLOTS 11/12` → `11/13`). Dodatkowe Gniazdo ma pieczęć demona, żeby było widać, skąd jest.
- Działa jak każde inne Gniazdo: można na nim postawić część Maszyny na 2 albo 4 Gniazda.
- Może przekroczyć limit Gniazd z perków. Nie może przekroczyć liczby miejsc na podłodze (15 Maszyn).
- Znika po śmierci. Żadna zła karta go nie zabiera.
- Kilka Kluczy w jednym życiu sumuje się.

**Karty Lat:** Lata z kart podnoszą też szczyt Lat, więc przybliżają Kajdany demona (jak każde lata). Utracony Rok obniża stan Lat, ale nie szczyt.

**Złe karty Czarnej:**

| Karta | Rz. | Działanie |
| --- | --- | --- |
| Głód Demona | 5 | −1:00 piasku |
| Utracony Rok | 5 | −3 Lata |
| Kruchy Kryształ | 5 | Następny kryształ włożony do Maszyny pęka (nie działa, przepada). Jeśli gracz nie ma kryształów, pęka pierwszy kupiony. |
| Rozbiórka | 6 | Losowa Maszyna tier II+ zostaje rozebrana: zero zwrotu, kryształ w niej przepada. Gniazda się zwalniają, schemat zostaje, można ją postawić od nowa. Bez Maszyn tier II+ zamienia się w Głód Demona. |
| Demon Pamięta | 6 | Wszystkie ceny (Lada, Koperty, Maszyny) +25% przez 1:00 |

### 4.5 Ręczne przeliczenie ryzyka Czarnej

2:00 piasku to dużo, ale nie śmiertelnie. Najgorszy wynik (−1:00 i 2:00 ceny) zabiera 3:00. Najlepszy zwykły (+3:00) zwraca cenę z nawiązką. Rozbiórka i Klucz to wyniki, które zmieniają resztę życia.

### 4.6 Drobny Druk – „Umowa z demonem”

Nie da się jej kupić. Demon sam ją podsuwa.

- **Kiedy:** pierwszy raz w **5:00** życia, potem **co 10:00** (15:00, 25:00…). Liczy się czas od początku życia, a nie stan Klepsydry.
- **Gdzie na HUD:** demon wysuwa Kopertę spod portretu. Pod dymkiem pojawia się plakietka `FINE PRINT` z Kopertą i paskiem 0:20, a demon mówi kwestię. Klik w plakietkę otwiera ofertę (pauza).
- **Ile czasu:** 0:20 czasu gry. Jeśli gracz nie kliknie, demon chowa Kopertę i oferta przepada do następnej.
- **Zawartość:** 2 karty. **Dobra jest odkryta** (rzadkość 3–5). **Zła jest zakryta**, ale na rewersie widać jej siłę: 1, 2 albo 3 pieczęcie.
- **Decyzja:** `SIGN` (obie) albo `REFUSE` (żadna). Nie da się wziąć samej dobrej.
- **Pieczęcie:** 1 = rzadkość 2–3 (np. Zacięcie, Sypki Piasek), 2 = rzadkość 4 (np. Zgaszona Świeca, Krzepnięcie), 3 = rzadkość 5 (np. Głód Demona, Kruchy Kryształ).
- **Demon robi się podły:** im bliżej Progu Lat, tym częściej zła karta ma 3 pieczęcie (etap Niepokoju demona podnosi szansę o 15 pkt na etap).

---

## 5. Rodzaje Kart Losu

Rzadkość (1–7) to **siła** karty i obowiązuje każdy rodzaj. U złych kart oznacza dotkliwość.

| Rodzaj | Kod | Kiedy działa | Co robi |
| --- | --- | --- | --- |
| Czas | `time` | Natychmiast | +piasek, zatrzymanie Klepsydry |
| Części | `parts` | Natychmiast | Złom, Mechanizm |
| Kryształ | `crystal` | Natychmiast | Kwarc, Granat, Onyks, Opal |
| Waluta | `currency` | Natychmiast | +Krew albo +Dusze |
| Wzmocnienie | `boon` | Natychmiast, na chwilę | krótki efekt (sekcja 2.1) |
| Łaska | `blessing` | Do końca życia | trwały plus na to życie (tylko Popielata) |
| Ofiara | `summon` | Ręka | zmiana kolejki |
| Pakt | `pact` | Ręka | najpierw daje, potem krótko zabiera |
| Klucz | `key` | Do końca życia | +1 Gniazdo |
| Lata | `years` | Natychmiast | +Lata albo −Lata |
| Przekleństwo | `curse` | Natychmiast albo na chwilę | strata czasu, waluty, zacięcie, kara |

Ze starego konceptu wypadają: Karta Schematu (schematy są w drzewku), Klucz do pokoju (zastąpiony Gniazdem), Brzemię (złe karty nie trwają do końca życia) i Kronika.

---

## 6. Katalog kart (MVP)

Skróty: Sz = Szara, Cz = Czerwona, Po = Popielata, Ca = Czarna, DD = Drobny Druk. Nazwa EN to tekst na karcie w grze.

### 6.1 Dobre karty

| # | Karta | EN | Rodzaj | Rz. | Efekt | Koperty |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Ziarenka | A FEW GRAINS | Czas | 1 | +0:10 | Sz |
| 2 | Garść Piasku | HANDFUL OF SAND | Czas | 2 | +0:30 | Sz, Cz, DD |
| 3 | Pożyczona Godzina | BORROWED HOUR | Czas | 5 | +3:00 | Ca |
| 4 | Zatrzymana Klepsydra | STILLED GLASS | Czas | 6 | Piasek stoi 0:45 | Ca |
| 5 | Złom | SCRAP | Części | 1 | +3 Złomu | Sz |
| 6 | Kupka Złomu | SCRAP HEAP | Części | 2 | +6 Złomu | Sz, DD |
| 7 | Mechanizm | MECHANISM | Części | 3 | +1 Mechanizm | Sz, Cz, DD |
| 8 | Skrzynia Mechanika | TINKER'S CRATE | Części | 4 | +2 Mechanizmy, +5 Złomu | Cz |
| 9 | Kwarc | QUARTZ | Kryształ | 3 | +1 Kwarc | Sz (rzadko), Po |
| 10 | Granat | GARNET | Kryształ | 4 | +1 Granat | Cz, Po, DD |
| 11 | Onyks | ONYX | Kryształ | 5 | +1 Onyks | Ca |
| 12 | Opal | OPAL | Kryształ | 6 | +1 Opal | Ca |
| 13 | Krwawy Zastrzyk | BLOOD RUSH | Waluta | 2 | +40 Krwi | Cz |
| 14 | Dziesięcina | TITHE | Waluta | 3 | +60 Dusz | Po, DD |
| 15 | Naoliwione Tryby | OILED GEARS | Wzmocnienie | 2 | Maszyny +20% szybciej, 0:20 | Sz |
| 16 | Pełna Garść | FULL HANDS | Wzmocnienie | 2 | Następne 5 łupów +25% | Sz |
| 17 | Łut Szczęścia | STROKE OF LUCK | Wzmocnienie | 3 | Następna Próba +20 pkt | Sz, DD |
| 18 | Rzeźnicki Hak | BUTCHER'S HOOK | Wzmocnienie | 3 | Następne 5 zabójstw w Wyrokach +50% Krwi | Cz, DD |
| 19 | Ostrzałka | WHETSTONE | Wzmocnienie | 3 | Wyroki +25% szybciej, 0:30 | Cz |
| 20 | Gorąca Passa | HOT STREAK | Wzmocnienie | 4 | Passa nie wygasa, 0:30 | Cz |
| 21 | Cichy Piasek | QUIET SAND | Łaska | 3 | Klepsydra −2% | Po |
| 22 | Szczerość | CANDOUR | Łaska | 3 | Nawrócenie −20% | Po |
| 23 | Ciepła Cela | WARM CELL | Łaska | 4 | +1 miejsce w Celi | Po |
| 24 | Łaska Prób | MERCY OF TRIALS | Łaska | 4 | Próby +5 pkt | Po |
| 25 | Żałobny Welon | MOURNING VEIL | Łaska | 4 | Dusze z Pokuty +10% | Po |
| 26 | Odkupienie | ATONEMENT | Łaska | 5 | Ocalały +0:03 | Po |
| 27 | Przetasuj Kolejkę | SHUFFLE THE LINE | Ofiara | 2 | Nowa kolejka | Sz |
| 28 | Wezwij Ciężkiego | CALL THE WICKED | Ofiara | 3 | Pierwszy w kolejce Ciężki | Cz |
| 29 | Wezwij Niewinnego | CALL THE INNOCENT | Ofiara | 4 | Pierwszy w kolejce Niewinny | Po |
| 30 | Dwie Strony Monety | TWO-FACED COIN | Pakt | 4 | 3 Próby po 50%, łup ×2 | Cz |
| 31 | Ostatnia Próba | LAST TRIAL | Pakt | 5 | Próba = śmierć, ×3 Krwi | Cz |
| 32 | Krwawy Weksel | BLOOD BOND | Pakt | 5 | +120 Krwi, Pokuta stoi 0:45 | Cz, Ca |
| 33 | Pożyczka u Demona | DEMON'S LOAN | Pakt | 5 | +2:00, po 3:00 −2:30 | Ca |
| 34 | Klucz | THE KEY | Klucz | 7 | +1 Gniazdo | Ca |
| 35 | Odzyskany Rok | YEAR RECLAIMED | Lata | 5 | +2 Lata | Ca |
| 36 | Zwrócona Dekada | DECADE RETURNED | Lata | 7 | +10 Lat | Ca |

### 6.2 Złe karty

| # | Karta | EN | Rz. | Efekt | Koperty |
| --- | --- | --- | --- | --- | --- |
| 37 | Sypki Piasek | LOOSE SAND | 1 | −0:10 | Sz, DD |
| 38 | Zacięcie | JAMMED | 2 | Losowa pracująca Maszyna stoi 0:20 | Sz, Cz, DD |
| 39 | Lichwa | USURY | 3 | Następna Koperta +50% ceny | Sz, DD |
| 40 | Pośpiech | HASTE | 3 | Klepsydra 2× szybciej, 0:15 | Cz, Po (klauzula), DD |
| 41 | Zatwardziałość | HARDENED HEARTS | 3 | Następne 3 Próby −20 pkt | Cz, Po (klauzula) |
| 42 | Zgaszona Świeca | SNUFFED CANDLE | 4 | Jeden Ocalały ucieka z Celi | Cz, Po (klauzula), DD |
| 43 | Krzepnięcie | CLOTTING | 4 | Passa spada do ×1 | Po (klauzula), DD |
| 44 | Kruchy Kryształ | BRITTLE CRYSTAL | 5 | Następny kryształ pęka | Ca, DD |
| 45 | Głód Demona | DEMON'S HUNGER | 5 | −1:00 | Ca, DD |
| 46 | Utracony Rok | LOST YEAR | 5 | −3 Lata | Ca |
| 47 | Rozbiórka | TORN DOWN | 6 | Maszyna tier II+ rozebrana | Ca |
| 48 | Demon Pamięta | DEMON REMEMBERS | 6 | Ceny +25%, 1:00 | Ca |

---

## 7. Ręka

- **2 sloty** na start. Perk **Głębsze Kieszenie** (propozycja do Drzewa Blizn, gałąź Hazard) dodaje 1 slot, drugi poziom kolejny – najwyżej 4.
- Na Rękę trafiają tylko Ofiary i Pakty. Reszta działa od razu.
- Gdy Ręka jest pełna, a z Koperty wypada karta na Rękę: gracz wybiera, którą kartę wyrzucić (nową albo starą), bez zwrotu.
- Zagranie: klik w kartę, potem cel (Ofiary – kolejka, Pakty – demon). Albo przeciągnięcie.
- Przycisk `HAND 1/2` w lewym dolnym rogu ramy Piwnicy otwiera Rękę.
- Ręka znika po śmierci.

---

## 8. Otwieranie – przebieg

1. **Zakup:** klik w Kopertę w zakładce ENVELOPES. Pobiera cenę, bez okna potwierdzenia i bez tabeli szans.
2. **Stół:** nakładka nad Piwnicą, piasek stoi (`TIME PAUSED`). Koperta leży na środku, demon komentuje rodzaj.
3. **Rozerwanie:** klik w Kopertę – pieczęć pęka, klapa się otwiera, karty wysuwają się rewersem do góry i rozkładają w rzędzie.
4. **Odsłanianie:** klik w kartę albo `REVEAL ALL`. Każda karta odwraca się tak samo. Dopiero po odwróceniu karta pokazuje rzadkość:
   - 1–3: zwykłe odwrócenie;
   - 4: krótki błysk ramki;
   - 5: rozbłysk `blood` i drobne iskry;
   - 6: pulsująca ramka `alarm`, iskry i wstrząs 2 px;
   - 7: holo przechodzi po karcie i zostaje na niej;
   - zła karta: ramka `alarm`, karta drga, zgrzyt.
5. **Popielata:** po odsłonięciu trzech kart gracz klika jedną, dwie pozostałe płoną.
6. **Drobny Druk:** dobra karta leży odkryta od początku, zła zakryta z pieczęciami; przyciski `SIGN` i `REFUSE`.
7. **Drugie Losowanie (perk):** raz na życie, przed zamknięciem, przycisk `REROLL` losuje całą zawartość tej Koperty od nowa.
8. **Zamknięcie:** `TAKE`. Karty natychmiastowe działają, karty na Rękę lecą do przycisku `HAND`, Łaski i Klucz trafiają pod klepsydrę jako ikony.

---

## 9. Balans – co sprawdzić w symulatorze

- **Szara** ma zwracać nieco więcej, niż kosztuje, z małym rozrzutem.
- **Czerwona** ma się opłacać krwawemu buildowi bardziej niż innym, ale nie bardziej niż Upust przy tej samej ilości Krwi.
- **Popielata** kupiona wcześnie ma wygrywać z Okupem, kupiona późno przegrywać (jak Okup).
- **Czarna** ma średnio wychodzić na zero; sprawdzić, czy przy dużym zapasie piasku nie opłaca się jej kupować w pętli (wzrost +0:30).
- **Drobny Druk** ma być lekko na plus dla gracza, który umie czytać pieczęcie.

---

## 10. Dane i słownik

**`EnvelopeDef`:** `id`, `source` (`shop` / `demon_offer`), `price` (`blood`, `souls`, `sand`), `price_growth` (`mult` albo `add_sand`), `price_round` (5 / 10), `card_count`, `pick` (`all` / `one_of` / `blind` / `all_or_nothing`), `rarity_weights`, `bad_chance`, `max_bad`, `pool_tags[]`.

**`FateCardDef`:** `id`, `name_en`, `kind` (sekcja 5), `rarity` 1–7, `timing` (`instant` / `hand` / `life`), `effects[]` z katalogu efektów, `duration` (s) albo `charges`, `pool_tags[]`, `is_bad`, `art` (nazwa ilustracji), `clause_ok` (czy może dostać klauzulę w Popielatej).

**Do `SLOWNIK.md`:**

| W grze (PL) | W kodzie |
| --- | --- |
| Koperta Popielata | `envelope.ash` |
| Drobny Druk | `envelope.fine_print` |
| Łaska | `blessing` |
| Wzmocnienie | `boon` |
| Klauzula | `clause` |
| Pieczęć siły | `seal_count` |
| Głębsze Kieszenie | `perk.deep_pockets` |

Usuwamy: `chronicle`, `blueprint` w kartach, `pity_counter`, `burden`.

---

## 11. Poza MVP

### 11.1 Lakowa – „Pieczęć demona”

- Nagroda, nie zakup: 5 kart, co najmniej jedna Legendarna (6), bez złych kart.
- Skąd: Szczególni Potępieni (zabicie albo ocalenie), nagrody za cele życia, rzadkie zdarzenia.
- Do rozważenia: raz na życie do kupienia za czas + Krew + Dusze.
- Do niej trafiłyby: Wezwij Szczególnego, Skrzynia Mechanika, Zwrócona Dekada, Zatrzymana Klepsydra.

### 11.2 Cudza – „Liścik ofiary”

- Wypada z ofiary (3%, z Ciężkich 6%), leży na posadzce, trzeba kliknąć.
- 1 karta zależna od grzechu ofiary, dobra albo zła (np. Chciwość: +Krew albo droższa następna Koperta; Rozpusta: +Dusze albo ucieczka Ocalonego).

### 11.3 Inne

- Kolekcja kart (dawna Kronika) – jeśli kiedyś wróci, to jako czysto kosmetyczna.
- Koperty jako stały element postaci (np. Hazardzista z tańszą Czarną).

---

## 12. Pytania do dopracowania

- [ ] Czy ceny startowe pasują do obecnej skali walut (Szara 25 Krwi, Czerwona 60 Krwi, Popielata 120 Dusz, Czarna 2:00)?
- [ ] Czy Popielata ma kosztować Dusze, czy wrócić do zasady „Koperty tylko za Krew”?
- [ ] Czy limit 2 sztuk na Łaskę wystarczy, czy lepiej 1 sztuka każdej Łaski na życie?
- [ ] Czy Cichy Piasek ma liczyć się do limitu Okupu (−15%), czy mieć własny limit?
- [ ] Czy klauzule w Popielatej zostają (podwójna Łaska za krótką karę)?
- [ ] Czy Rozbiórka w Czarnej nie jest za ciężka, skoro zabiera Maszynę na resztę życia?
- [ ] Czy Pożyczka u Demona (spłata po 3:00) mieści się w zasadzie „złe tylko na chwilę”?
- [ ] Drobny Druk: czy plakietka pod dymkiem demona to dobre miejsce na HUD?
- [ ] Drobny Druk: 5:00, potem co 10:00 – czy liczyć od startu życia, czy od ostatniej oferty?
- [ ] Czy Drobny Druk ma się nasilać razem z Niepokojem demona (więcej pieczęci bliżej Progu)?
- [ ] Czy Ręka ma przyjmować tylko Ofiary i Pakty, czy też wzmocnienia (zagrywane później)?
- [ ] Nazwa i miejsce perka dającego sloty Ręki (Głębsze Kieszenie w gałęzi Hazard?).
- [ ] Czy Gorąca Passa i Krzepnięcie dobrze rozumieją Passę (+5% za zabójstwo w ciągu 4 s, maks. ×2)?
- [ ] Czy kryształy z Kopert nie psują Lady Demona (Kwarc i Granat są tam do kupienia)?
- [ ] Czy Klucz może przekroczyć limit Gniazd z perków (proponuję: tak, do 15 miejsc na podłodze)?
- [ ] Czy po odsłonięciu karty efekt rzadkości ma mieć też dźwięk (osobny na 5, 6 i 7)?
