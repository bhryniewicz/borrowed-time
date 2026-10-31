# Kolejka ofiar i automatyzacja

Oct 28, 2026 · @Barti

Ofiary spadają falami przez Zsyp na posadzkę Piwnicy. Gracz albo pomocnik kładzie ofiarę na pułapce, pułapka sama robi resztę i wypłaca nagrodę. Krwawy run gra masą słabszych ofiar, duszny gra mniejszą liczbą lepszych.

Wersja 3 po uwagach autora (28.10.2026, wieczór). Zmiany względem wersji 2:

- **Zsyp ma dwie ścieżki:** Krew kupuje ilość (więcej miejsc i fal, ale słabsze ofiary), Dusze kupują jakość (mniej ofiar, ale lepsze i częściej rzadkie).
- **Ocalony decyduje się przy pułapce,** a nie na Zapleczu. Jeśli gracz nic nie kliknie, Ocalony sam idzie do Chóru.
- **Nie ma Celi ani Wypuszczenia.** Ocalony idzie do **Chóru** (pasywne Dusze), do Alembiku albo zostaje zrekrutowany na pomocnika.
- **Pomocnika** można zrekrutować z Ocalonego (gracz wybiera klasę) albo wynająć na Ladzie Demona.
- **Pomocnik bierze tylko pasujące ofiary.** Gdy na posadzce są tylko niepasujące, czeka.
- **Haki: +5% zamiast +10%.** Na tacy mieści się najwyżej 4 Trofea, nadmiar spala się sam. Trofea mają znacznik `+1` nad pułapką, a zabici Szczególni zostawiają specjalne Trofea.
- **Klucz** jest uniwersalny. Gdy wszystko jest otwarte, karta klucza daje +1 rok.
- **Odprawienie odrzucone.**

Wszystkie liczby są robocze.

## 1. Pętla ofiary

Droga ofiary ma pięć kroków i żadnych miejsc pośrednich.

1. **Zsyp:** co pewien czas spada fala ofiar.
2. **Posadzka:** ofiara staje przy wolnym pierścieniu w ścianie, z wyceną i plakietką grzechu nad głową.
3. **Gracz albo pomocnik** kładzie ją na wolnej pułapce.
4. **Pułapka** rusza sama: animacja pracy i timer (Wyrok 6 s, Pokuta 7 s, Próba 10 s).
5. **Nagroda:** łup leci do licznika. Jeśli wypadł dodatkowy łup, widać go nad pułapką:
   - **Ocalony** staje przy pułapce z trzema przyciskami (sekcja 5);
   - **Trofeum** pokazuje się jako `+1 TROPHY` i trafia na tacę w Hakowni (sekcja 7).

Piasek płynie cały czas. Staje tylko na ekranach decyzji (budowa, Próba od tier II, Lada Demona).

## 2. Zsyp: Krew na ilość, Dusze na jakość

Zsyp to rynna w ścianie Piwnicy, przez którą spadają ofiary. Ma dwie niezależne ścieżki ulepszeń: **Tłum** za Krew daje więcej ofiar, ale słabszych, a **Sito** za Dusze daje mniej ofiar, ale lepszych. Krwawy run walczy o miejsce na posadzce, duszny o jakość.

**Start każdego życia:** spadają 2 ofiary, potem co 15 s fala 2 ofiar. Na posadzce są 4 pierścienie. Wycena ×1,0, rzadkich (Niewinni i Szczególni) 5%.

- **Pełna posadzka:** spada tyle, ile się mieści, reszta czeka w rynnie. Nic nie przepada i nie ma kary.
- **Kolejność brania:** dowolna.
- **Ofiary stoją przy swoich pierścieniach**, więc przy dużej liczbie nie robi się bałagan.

### Tłum (Krew): ilość

Każdy poziom dokłada pierścień i przyspiesza fale, ale obniża wycenę wszystkich ofiar. Przy pełnym Tłumie Zsyp daje ok. 4× więcej ofiar, każda warta 70%, czyli razem ok. 3× więcej łupu. Dobrze łączy się z Passą (zabójstwo co 4 s) i z Katami.

| Poziom | Cena (Krew) | Pierścienie | Fala | Wycena |
| --- | --- | --- | --- | --- |
| 0 | – | 4 | 2 co 15 s | ×1,0 |
| 1 | 40 | 5 | 3 co 13 s | ×0,9 |
| 2 | 80 | 6 | 3 co 11 s | ×0,8 |
| 3 | 160 | 7 | 4 co 9 s | ×0,75 |
| 4 | 320 | 8 | 4 co 7 s | ×0,7 |

### Sito (Dusze): jakość

Każdy poziom podnosi wycenę i udział rzadkich, ale fale przychodzą rzadziej. Pierścieni nie dokłada. Dodatkowo przesuwa Ciężar w stronę Lekkich, czyli Dusz.

| Poziom | Cena (Dusze) | Wycena | Rzadcy | Lekcy | Fala |
| --- | --- | --- | --- | --- | --- |
| 0 | – | ×1,0 | 5% | 30% | co 15 s |
| 1 | 50 | ×1,2 | 8% | 35% | co 16 s |
| 2 | 100 | ×1,4 | 11% | 40% | co 17 s |
| 3 | 200 | ×1,6 | 14% | 45% | co 18 s |
| 4 | 400 | ×1,8 | 18%, Niewinni 2× częściej | 50% | co 19 s |

- Obie ścieżki można mieszać. Mnożniki wyceny się mnożą (Tłum 2 i Sito 2: ×0,8 · ×1,4 = ×1,12).
- **Karta Losu „Pierścień w Ścianie”:** +1 pierścień do końca życia, tak jak klucz do Gniazd.
- **Automatyzacja:** masa ofiar w krwawym runie jest pomyślana pod pomocników (sekcja 6). Gracz bez pomocników nie nadąży za Tłumem 4, i to jest zamierzone.

## 3. Gra ręczna

Gracz klika ofiarę, potem pułapkę. Pułapka ma jedno miejsce i przyjmuje ofiarę tylko wtedy, gdy jest pusta.

1. **Klik ofiary:** strzałka wyboru, wycena nad głową się rozjaśnia.
2. **Pułapki odpowiadają:** wolne dostają jasną ramkę, nad pasującymi grzechem wisi `SIN MATCH +50%`.
3. **Klik pułapki:** ofiara przechodzi do pułapki, pułapka rusza.
4. **Anulowanie:** klik w pustą posadzkę, prawy klik albo Esc.

- **Przeciąganie:** w MVP działa obok klikania. Po playteście zostaje lepsze.
- **Bezczynna pułapka:** po 15 s bez ofiary jej płyta lekko pulsuje.

## 4. Ofiary i rzadcy

Zwykli są do siebie podobni, a rzadcy mają własny wygląd, czerwoną poświatę i bierze ich tylko gracz.

| Ofiara | Sprite | W Piwnicy (×2) | Znak |
| --- | --- | --- | --- |
| Lekki, Średni, Ciężki | 20×32 | 40×64 | Twarz / maska / worek |
| Niewinny | 32×48 HD, jak Kat | 64×96 | Opaska, biała koszula, związane dłonie |
| Zegarmistrz | 32×48 HD | 64×96 | Gogle, lupa, zegarek |
| Kowal | 32×48 HD | 64×96 | Fartuch, młot |
| Lichwiarz | 32×48 HD | 64×96 | Cylinder, monokl, sakiewka |
| Hazardzista | 32×48 HD | 64×96 | Melonik, karty |
| Kapłan | 32×48 HD | 64×96 | Sutanna, różaniec |

**Poświata rzadkich:** obrys 1 px `alarm` i 1 px ditheru `scab`, dwie klatki pulsu. Wycena nad rzadkim ma ramkę `alarm`, a ich spadnięcie z Zsypu ma własny dźwięk.

**Decyzja:** zwykli zostają mniejsi (20×32) niż rzadcy (32×48), żeby rzadcy wyróżniali się na posadzce.

## 5. Ocaleni: decyzja przy pułapce

Ocalony nie znika na Zapleczu, tylko staje obok pułapki, z której wyszedł. Ma trzy przyciski. Jeśli gracz nic nie kliknie, po 15 s zwykły Ocalony sam idzie do Chóru, więc nic nie przepada i nie trzeba go szukać.

**Skąd:** wygrana Próba (30 / 40 / 60% na tier I / II / III), Pokuta tier II / III (5 / 10%), Opal.

### Karta przy pułapce

| Przycisk | Co robi |
| --- | --- |
| **CHÓR** | Dołącza do Chóru: +5 Dusz co 20 s do końca życia |
| **ALEMBIK** | Idzie do wolnego kotła. Po ok. 3:00 kryształ albo Dusze ×3 (szanse na przycisku) |
| **REKRUTUJ** | Zostaje pomocnikiem. Gracz od razu wybiera: Kat albo Spowiednik (sekcja 6) |

- **Pasek pod kartą:** `TO THE CHOIR IN 0:12`. Gdy dojdzie do końca, Ocalony idzie do Chóru sam.
- **Chór pełny:** idzie do wolnego kotła Alembiku. Gdy i ten jest zajęty, czeka na Progu na Zapleczu, a przycisk Zaplecza pokazuje licznik.
- **Rzadcy nie idą automatem.** Niewinny i Szczególni czekają przy pułapce 30 s z czerwonym pulsem, potem przechodzą na Próg. Decyzja o nich jest zawsze gracza.
- **Karta nie blokuje pułapki.** Pułapka może od razu dostać następną ofiarę.
- **Pomocnik przy pułapce** nie decyduje za gracza. Automat robi tylko domyślny krok, czyli Chór.

### Chór

Chór zastępuje Celę. To nie jest pomieszczenie z kratami, tylko zespół Ocalonych, którzy śpiewają dla demona i pasywnie dają Dusze. Na Zapleczu ma własny ekran, na którym widać każdego członka i można go zrekrutować.

|  | Liczba |
| --- | --- |
| Zwykły Ocalony | +5 Dusz / 20 s |
| Niewinny | +15 Dusz / 20 s |
| Miejsca | Start 3. Kolejne za Dusze: 50, 100, 150, 200 (maks. 7) |
| Miejsca Szczególnych | Osobne, start 1, więcej z perków |

**Szczególni w Chórze** dają własny efekt zamiast Dusz:

| Szczególny | Efekt w Chórze |
| --- | --- |
| Zegarmistrz | +0:05 piasku co minutę |
| Kowal | 5 Złomu co 2 min |
| Lichwiarz | Odsetki: 5% posiadanych Dusz co minutę (maks. 25) |
| Hazardzista | +5 pkt szansy we wszystkich Próbach |
| Kapłan | Rekrutacja jest darmowa (bez kosztu piasku) |

### Alembik

Bez zmian: kocioł sączy Ocalonego ok. 3:00. Kto w środku, taki wynik.

| Kto | Dusze ×3 | Kwarc | Granat | Onyks | Opal |
| --- | --- | --- | --- | --- | --- |
| Zwykły Ocalony | 45% | 30% | 17% | 7% | 1% |
| Szczególny | – | – | 60% | 30% | 10% |
| Niewinny | – | – | – | 70% | 30% |

Start: 1 kocioł. Drugi za 150 Dusz, trzeci za 300.

## 6. Pomocnicy

Pomocnika można mieć na dwa sposoby: zrekrutować Ocalonego albo wynająć na Ladzie Demona. Klasę zawsze wybiera gracz, nic nie jest losowe. Pomocnik przy pułapce sam bierze z posadzki pasującą ofiarę, a gdy pasującej nie ma, czeka.

### Skąd pomocnik

| Sposób | Koszt | Kiedy się opłaca |
| --- | --- | --- |
| **Rekrutacja** Ocalonego (przy pułapce albo w Chórze) | 0:15 piasku i Ocalony, który przestaje dawać Dusze. Z Kapłanem w Chórze bez piasku | Tanio, ale trzeba mieć Ocalonych, czyli raczej w dusznym albo środkowym runie |
| **Najem** na Ladzie Demona | Kat: 100 Krwi, Spowiednik: 100 Dusz. Każdy kolejny najem ×1,5 (150, 225…) | Pewnie i od razu. Krwawy run, który ma mało Ocalonych, wynajmuje Katów za Krew |

- Obie drogi zajmują te same **miejsca pomocników** (`HELPERS 2 / 2` na start, więcej z perków).
- **Szczególnych nie da się zrekrutować.** Ich wartość to efekt w Chórze albo wsad do Alembiku.

### Co bierze pomocnik

| Pomocnik | Pułapki | Pasujące ofiary | Premia | Utrzymanie |
| --- | --- | --- | --- | --- |
| Kat | Wyrok, Próba | Ciężcy i Średni | +15% Krwi w swojej pułapce, +10 pkt szansy na Trofeum w Próbie | 5 Krwi co 30 s |
| Spowiednik | Pokuta, Próba | Lekcy i Średni | +10 pkt szansy przeżycia w Próbie | Piasek |

1. Pułapka pomocnika jest pusta.
2. Pomocnik szuka na posadzce **pasującej** ofiary. Najpierw z pasującym grzechem, potem tę, która da najwięcej. Przy remisie bierze tę, która stoi najdłużej.
3. Przyprowadza ją (ok. 2 s) i kładzie na pułapce.
4. **Brak pasującej:** pomocnik czeka przy pułapce, nad głową ma `WAITING`. Nie bierze niepasującej.

- **Rzadkich nigdy nie bierze.**
- **Gracz ma pierwszeństwo:** jeśli zabierze ofiarę, po którą idzie pomocnik, pomocnik szuka innej.

## 7. Haki i Trofea

Powieszone Trofeum daje **+5% Krwi ze wszystkich zabójstw** do końca życia (było +10%). Spalone daje od razu **+0:20 piasku**. Na tacy mieszczą się najwyżej 4 Trofea. Piąte spala najstarsze automatycznie.

### Skąd Trofeum

| Pułapka | Szansa przy śmierci |
| --- | --- |
| Wyrok tier II / III | 5% / 10% |
| Próba tier I / II / III | 30% / 40% / 60% |
| Kat przy Próbie | +10 pkt |
| Zabity Szczególny | Zawsze, specjalne Trofeum |
| Zabity Naznaczony (Wyrok II+) | Zawsze, Klepsydra Naznaczonego |

- **Znacznik `+1 TROPHY`** wyskakuje nad pułapką, tak jak łup. Zwykłe ma ramkę `blood`, specjalne `alarm` i wykrzyknik.
- **Gracz sprawdza sam:** przycisk Zaplecza pokazuje licznik Trofeów, a specjalne dodają czerwony wykrzyknik, dopóki gracz ich nie obejrzy.

### Taca: maks. 4

- Nowe Trofeum trafia na tacę w Hakowni.
- Gdy taca jest pełna, najstarsze Trofeum spala się samo, a gracz dostaje jego efekt spalenia. Komunikat: `TRAY FULL · TOOTH BURNT · +0:20`.
- Specjalne Trofea też się tak spalają, z własnym efektem. Dlatego warto je sprawdzać.

### Co z nim zrobić

| Wybór | Gdzie | Efekt |
| --- | --- | --- |
| **Powieś** | Wolny Hak | +5% Krwi z każdego zabójstwa do końca życia |
| **Spal** | Piec | Zwykłe: +0:20 piasku. Specjalne: własny efekt (tabela niżej) |
| **Zdejmij i spal** | Hak, potem Piec | Efekt spalenia, tracisz +5% |

### Specjalne Trofea

Zabity Szczególny nie daje już efektu od razu, tylko zostawia specjalne Trofeum. Efekt dostajesz, gdy je spalisz. Możesz je też powiesić jak zwykłe (+5%).

| Szczególny | Trofeum | Spalenie |
| --- | --- | --- |
| Zegarmistrz | Zegar | +0:30 piasku |
| Kowal | Młot | 15 Złomu |
| Lichwiarz | Sakiewka | 100 Krwi |
| Hazardzista | Talia | Darmowa Koperta |
| Kapłan | Różaniec | Jeden Ocalony z Chóru od razu zostaje pomocnikiem, za darmo |
| Naznaczony | Klepsydra | +2 lata. Nie da się jej powiesić |

### Haki: liczby

- **Start: 2 Haki.** Kolejne za Krew: 50, 100, 150. Maks. 5 Haków, czyli +25% Krwi.
- **Premia sumuje się** z innymi premiami procentowymi do Krwi (Passa, Kat, Granat).
- **Na jedno życie.** Po śmierci Haki są puste i jest ich znowu 2.
- **W HUD:** `HOOKS 1 / 2` i licznik tacy `TRAY 3 / 4`.

## 8. Klucze i pomieszczenia

Pomieszczenia za kluczem stoją na mapie Zaplecza od początku, jako ciemne sylwetki z kłódką. Nie mają schematu i nie buduje się ich: jedyna droga do środka to klucz. Jeden klucz otwiera jedno pomieszczenie, które gracz sam wybierze, ale tylko do końca tego życia. Gdy wszystko jest już otwarte, wylosowana karta klucza daje **+1 rok**.

### Trzy rodzaje rzeczy na Zapleczu

Dzięki temu na mapie nie ma naraz zbyt wielu przycisków:

| Rodzaj | Przykłady | Jak się je dostaje |
| --- | --- | --- |
| Od startu | Chór, Alembik, Hakownia, Piec | Są od początku. Waluty kupują tylko ulepszenia (miejsca, kotły, Haki) |
| Do zbudowania | Złomowisko | Jeden przycisk `BUILD` z ceną w Krwi i Duszach. Bez schematu |
| Za kluczem | Warsztat, Kaplica | Tylko klucz. Bez schematu i bez budowy |

### Jak działa klucz

1. **Skąd:** Karta Losu `KEY` z Koperty.
2. **Klucz trafia do licznika** `KEYS 1` w prawym panelu i na mapie Zaplecza. Można go trzymać do końca życia.
3. **Użycie:** klik zamkniętego pomieszczenia na mapie, potem `USE A KEY`. Pomieszczenie otwiera się do końca tego życia.
4. **Następne życie:** pomieszczenia znowu są zamknięte.
5. **Wszystko otwarte:** karta `KEY` zamienia się przy odkryciu w `+1 YEAR`.

**Perki za Blizny** mogą otwierać pomieszczenie od startu każdego życia, a każda ścieżka drzewa otwiera co innego i w innym momencie. Na przykład Kaplica w gałęzi Klepsydry (czas za ciało), a Warsztat w gałęzi Maszyn (Mechanizm do pułapek). Dokładne miejsca w drzewie są do ustalenia.

### Pomieszczenia za kluczem

| Pomieszczenie | Co daje |
| --- | --- |
| **Warsztat** | Złom zamienia się w Mechanizm (1 co 3 min). Mechanizm jest potrzebny do Maszyn z 2 i 4 Gniazdami |
| **Kaplica** | Pokój Ofiary: część ciała za dużo piasku od razu i karę do końca życia |

Sala Prób i Archiwum na razie wypadają.

### Kaplica: Pokój Ofiary

Kaplica to awaryjne źródło czasu. Na ołtarzu leżą 4 karty części ciała. Każda pokazuje przed decyzją, ile piasku daje teraz i jaką karę nakłada do końca życia. Każdą część można oddać raz na życie.

| Część | Piasek teraz | Kara do śmierci |
| --- | --- | --- |
| Palec | +0:36 | Budowa pułapek droższa (×1,25) |
| Ucho | +0:45 | Passa spada po 3 s zamiast po 4 s |
| Oko | +1:03 | Dusze dają mniej piasku |
| Dłoń | +1:30 | Jedno miejsce pomocnika mniej |

- Oddana część zostaje w HUD jako plakietka z ikoną. Podpowiedź pokazuje karę w liczbach „przed → po”.
- **Krew ograniczona:** ikony z opatrunkiem zamiast rany, bez rozbryzgu.

## 9. Ekrany: Piwnica, Zaplecze, Lada

Zaplecze to mapa pomieszczeń. Klik pomieszczenia otwiera jego ekran, który pokazuje, ile tam jest i co się właśnie dzieje. Na przykład Alembik pokazuje każdy kocioł, kto się w nim sączy, ile zostało i co może wyjść. Wszystko jest w [klikalnej makiecie](https://claude.ai/artifact/KkHNUmvTGGxDQAyhmDANSD).

**Wspólne zasady:**

- Rama, demon w rogu i prawy panel zostają jak w Piwnicy, więc waluty widać przy każdej decyzji.
- Klik postaci albo przedmiotu, potem klik celu. Cel, który to przyjmie, dostaje jasną ramkę i podpowiedź z liczbą.
- Na Zapleczu czas płynie, na Ladzie stoi. Esc wraca z pomieszczenia na mapę, z mapy do Piwnicy.

| Ekran | Co widać | Co się klika |
| --- | --- | --- |
| **Piwnica** | Ocalony przy pułapce z kartą i paskiem do Chóru, znacznik `+1 TROPHY` nad pułapką | `CHOIR`, `ALEMBIC`, `RECRUIT`. Klik znacznika Trofeum otwiera Hakownię |
| **Mapa Zaplecza** | Chór, Alembik, Hakownia, Piec, Złomowisko, zamknięte Warsztat i Kaplica, Próg z czekającymi | Klik obiektu otwiera jego ekran. Klik zamkniętego: `USE A KEY` |
| **Chór** | Członkowie na dwóch ławach, dochód Dusz, miejsce Szczególnego, Próg | Ocalony z Progu → wolne miejsce. Klik członka: `RECRUIT` i wybór Kat albo Spowiednik |
| **Alembik** | Kotły, kto w środku, pozostały czas, tabela szans, zebrane kryształy, Próg | Ocalony → pusty kocioł. Gotowy kocioł: klik zbiera kryształ |
| **Hakownia z Piecem** | Belka z Hakami, suma `+X%`, Piec, taca `3 / 4` | Trofeum → Hak albo Piec. Powieszone → Piec (zdejmij i spal) |
| **Kaplica** | Ołtarz z 4 kartami części ciała | `GIVE` przy karcie: piasek od razu, kara w HUD |
| **Lada Demona** | Demon na środku. Po lewej rzeczy za Krew, po prawej za Dusze, na ladzie za Lata | Klik przedmiotu: demon patrzy i mówi, na dole karta z ceną, `BUY` |

**Lada Demona, co gdzie leży:**

| Miejsce | Przedmioty |
| --- | --- |
| Krew | Upust, Danina, Szał, Kwarc, Kat do wynajęcia |
| Dusze | Okup, Łaska, Granat, Spowiednik do wynajęcia |
| Lata (lada) | Pieczęć, Zerwanie Kajdan, Ostatnia Szansa |

## 10. Poza MVP i odrzucone

**Poza MVP:**

- **Dyby:** drugie miejsce przy pułapce na następną ofiarę. Klik ofiary, klik zajętej pułapki: ofiara czeka w Dybach i wchodzi sama, gdy pułapka skończy. Z perka albo karty.
- **Limit czekania rzadkich:** np. Niewinny odchodzi z posadzki po 60 s.

**Odrzucone (z powodem):**

| Pomysł | Dlaczego nie |
| --- | --- |
| Odprawienie ofiar | Krwawy run ma walczyć o miejsce na posadzce, duszny o jakość z Sita |
| Filtry Zsypu | Filtr na same dobre ofiary zatrzymuje pułapki |
| Cela | Ocaleni dają Dusze w Chórze, osobne pomieszczenie z kratami niczego nie dodaje |
| Wypuszczenie Ocalonego | Zastąpione Chórem, który daje Dusze pasywnie |
| Posługacz | Wystarczą Kat i Spowiednik |
| Sala Prób i Archiwum | Na razie wypadają, żeby na Zapleczu nie było za dużo naraz |

## 11. Decyzje i pytania otwarte

### Decyzje autora

### Pytania otwarte

| # | Pytanie | Decyzja |
| --- | --- | --- |
| 1 | Jak przychodzą ofiary | Kilka naraz na start, potem fale przez Zsyp |
| 2 | Kolejność brania | Dowolna |
| 3 | Miejsca w pułapce | 1 (bez Dybów w MVP) |
| 4 | Zsyp | Krew na ilość (więcej, słabsze), Dusze na jakość |
| 5 | Odprawienie | Odrzucone |
| 6 | Ocaleni | Chór (pasywne Dusze), Alembik albo Rekrutacja. Bez Celi i Wypuszczenia |
| 7 | Ocalony bez decyzji | Po 15 s sam do Chóru. Rzadcy nigdy automatem |
| 8 | Pomocnicy | Rekrutacja (0:15 piasku, klasa z wyboru) i najem (100, kolejny ×1,5) |
| 9 | Pomocnik bez pasującej ofiary | Czeka |
| 10 | Haki | +5%. Taca maks. 4, nadmiar spala się sam |
| 11 | Trofea | `+1` nad pułapką. Specjalne gracz sprawdza sam |
| 12 | Klucz | Otwiera dowolne zamknięte pomieszczenie, do końca życia. Bez schematu i budowy |
| 13 | Wszystko otwarte | Karta klucza daje +1 rok |
| 14 | Otwarcie od startu | Perki za Blizny, inne w różnych ścieżkach |
| 15 | Sala Prób i Archiwum | Na razie wypadają |
| 16 | Wysokość ofiar | Zwykli mniejsi (20×32), rzadcy 32×48 |
| 17 | Limit czekania rzadkich | Poza MVP |
| 18 | Liczby Tłumu i Sita | Jak w sekcji 2, strojenie w playteście |
| 19 | Ucho i Dłoń w Kaplicy | Ucho +0:45 (Passa spada po 3 s), Dłoń +1:30 (jedno miejsce pomocnika mniej) |
| 20 | Perki otwierające pomieszczenia | Kaplica w gałęzi Klepsydry, Warsztat w gałęzi Maszyn |
| 21 | Zabity Szczególny | Zostawia specjalne Trofeum, efekt po spaleniu (sekcja 7) |

Pytań otwartych nie ma (28.10.2026, 19:05). Liczby są robocze i stroimy je w playteście.
