# GDD – Gra o kartach kolekcjonerskich (robocza nazwa)

Stan na 19.10.2026 · eksport z dokumentu w Claude

## 1. Wizja i filary

Inkrementalna gra o kartach kolekcjonerskich w stylu Topps i Panini: otwierasz boostery, kompletujesz album i zarabiasz na rynku, na którym ceny zależą od hype’u. Karty są czysto kolekcjonerskie (sport, kreskówki, e-sport), nie gra się nimi; hazard otwierania jest sercem gry.

**Pitch w jednym zdaniu:** „Scritchy Scratchy spotyka karty kolekcjonerskie – zamiast zdrapek boostery, zamiast samej kasy album, hype i rynek.”

**Cztery filary:**

1. **Dreszcz otwierania** – każda paczka to mały hazard: odkrywanie kart jedna po drugiej, dźwięk i błysk przy rzadkiej karcie.
2. **Kolekcja z celem** – karty nie są tylko pieniędzmi; dają punkty, bonusy z kompletnych setów i otwierają zlecenia.
3. **Rynek napędzany hype’em** – ceny kart rosną i spadają razem z popularnością zawodników i postaci; do tego wymiany, odkupy, dropy dodatków i stan kart.
4. **Od ręcznej roboty do imperium** – najpierw drzesz folię sam, potem zatrudniasz ludzi i kupujesz sprzęt, aż wszystko kręci się samo.

**Klimat:** lekki humor ze świata kolekcjonerów (spekulanci, „to jest warte fortunę, przysięgam”, podróbki), pixel art, satysfakcjonujące dźwięki.

## 2. Główny problem: po co zbierać karty

Rozwiązanie: każda karta ma kilka możliwych zastosowań naraz, a gracz decyduje, co z nią zrobić. W Booster Pack Heroes karta walczy; u nas karta jest **aktywem** – buduje album, daje punkty, zarabia, przyciąga klientów albo spełnia zlecenie.

**Pięć zastosowań karty:**

| Zastosowanie | Co daje | Dlaczego to działa |
| --- | --- | --- |
| Album (kolekcja) | Pierwsza kopia karty wpada do albumu na stałe; pełny set = stały bonus | Daje cel „zbierz wszystko” i nie znika przy prestiżu |
| Punkty Kolekcjonera | Rzadka karta zdobyta pierwszy raz daje punkty do drzewka umiejętności | Łączy hazard z trwałym rozwojem; duplikaty nie dają punktów, więc nie da się tego farmić |
| Sprzedaż / rynek | Duplikaty i karty spoza albumu to towar; cena zależy od rzadkości, stanu i trendu | Główne źródło pieniędzy; decyzja „sprzedać teraz czy czekać na wzrost” |
| Gablota | Wystawione karty przyciągają klientów do sklepu i odpalają eventy (oferty wymiany, odkupu) | Rzadka karta „pracuje”, zamiast leżeć w albumie |
| Zlecenia | Kolekcjonerzy szukają konkretnych kart i płacą premię, reputację albo unikalne nagrody | Daje krótkie cele i powód, żeby szukać konkretnej karty |

**Kluczowa decyzja gracza:** mam drugą kopię rzadkiej karty – sprzedaję ją od razu, wystawię w gablocie, zatrzymam pod zlecenie czy poczekam, aż cena wzrośnie? To napięcie zastępuje walkę z Booster Pack Heroes i odróżnia naszą grę.

**Reguła albumu:** do albumu trafia tylko pierwsza kopia karty, a stan karty w albumie można później poprawić lepszym egzemplarzem (daje dodatkowy bonus). Dzięki temu duplikaty też bywają cenne.

## 3. Pętla rozgrywki i waluty

Główna pętla to: kup paczkę, otwórz ją, zdecyduj, co zrobić z każdą kartą, i zainwestuj nagrody w szybsze otwieranie. Gra ma cztery waluty, każda z inną rolą.

```mermaid
flowchart LR
  A[Kup paczkę] --> B[Otwórz paczkę] --> C{Karta: co z nią?}
  C --> D[Album] & E[Sprzedaj] & F[Gablota] & G[Zlecenie]
  D & E & F & G --> H[Nagrody: $, Punkty Kolekcjonera, Reputacja]
  H --> I[Inwestuj: ludzie, sprzęt, paczki] -->|reinwestycja| A
```

Gracz zaczyna od ręcznego kupowania i otwierania; z czasem ludzie i sprzęt przejmują kolejne kroki tej pętli.

| Waluta | Skąd | Na co | Po prestiżu |
| --- | --- | --- | --- |
| Gotówka ($) | Cele albumowe, sprzedaż kart, zlecenia, sklep | Paczki, personel, ulepszenia w bieżącym sezonie | Znika |
| Reputacja | Zlecenia, uczciwe wymiany, gablota, konwenty | Odblokowuje marki, lepszych traderów, eventy, dostęp do dropów | Zostaje poziom reputacji, reszta znika |
| Punkty Kolekcjonera (PK) | Pierwsza kopia rzadkiej karty, ukończone sety | Drzewko umiejętności | Zostają (drzewko jest stałe) |
| Pył | Rozbijanie zbędnych pospolitych duplikatów | Paczki ulepszeń, kosmetyka | Znika |
| Renoma (waluta prestiżu) | Zamknięcie sezonu, zależy od wartości kolekcji | Stałe mnożniki i nowe ery gry | Zostaje |

Pył to „nagroda pocieszenia” (pomysł z Gamblers Table): nawet pusta paczka coś daje, więc pech nie frustruje.

## 4. Marki, serie i produkty

Gra ma dwie fikcyjne marki wzorowane na Topps i Panini. Każda ma dwie serie, a każda seria składa się z głównego setu i trzech mniejszych dodatków. Karty są czysto kolekcjonerskie: nie gra się nimi, tylko się je otwiera, zbiera i sprzedaje. Wszystkie nazwy i liczby są robocze.

### Marki i serie

| Marka | Styl marki | Seria | Motyw serii |
| --- | --- | --- | --- |
| TOPLINE (jak Topps) | Amerykański: chrom, refraktory, autografy | Klatka Chaosu | Fikcyjna liga MMA (zamiast UFC) |
| TOPLINE (jak Topps) | Amerykański: chrom, refraktory, autografy | Bąbelkowo | Absurdalna podwodna kreskówka (zamiast SpongeBoba) |
| FIGURINI (jak Panini) | Europejski: albumy, kolekcje drużyn, limitki | Złota Liga | Fikcyjna liga piłkarska |
| FIGURINI (jak Panini) | Europejski: albumy, kolekcje drużyn, limitki | Legendy Areny | Fikcyjna gra e-sportowa typu MOBA (zamiast LoL) |

Nie używamy prawdziwych marek, lig, zawodników ani postaci, bo wymagają licencji.

### Skład serii: główny set + 3 dodatki

| Seria | Główny set | Dodatek 1 | Dodatek 2 | Dodatek 3 |
| --- | --- | --- | --- | --- |
| Klatka Chaosu | Sezon 1 | Pasy Mistrzowskie | Debiutanci | Nokauty Roku |
| Bąbelkowo | Pierwszy Sezon | Złote Bąbelki | Bohaterowie Drugoplanowi | Wielki Film |
| Złota Liga | Sezon 2026/27 | Okno Transferowe | Młode Talenty | Legendy Ligi |
| Legendy Areny | Sezon Areny | Skórki Limitowane | Mistrzostwa Świata | Pro Gracze |

- **Główny set** (ok. 100 kart, w MVP 30): normalnie dostępny w sklepie.
- **Dodatki** (20–40 kart): lepsze szanse i najcenniejsze karty, ale zdobywa się je głównie w dropach. To dodatki wyznaczają, jak trudno zdobyć najlepsze karty.

### Produkty

| Produkt | Zawartość | Szanse na lepsze karty | Gdzie kupić |
| --- | --- | --- | --- |
| Booster | 5 kart | Bazowe | Sklep, od startu |
| Pack | 6 boosterów | Bazowe, ale taniej za booster | Sklep, po pierwszych celach albumowych |
| Pack Premium | 6 boosterów + gwarantowana karta Rzadka lub lepsza w packu | Wyższe szanse awansu | Sklep po odblokowaniu; wersje dodatków w dropach |
| Pack Kolekcjonerski | 4 boostery + gwarantowana karta Epicka lub numerowana | Najwyższe szanse awansu | Prawie wyłącznie dropy |

### Budowa boostera (5 kart)

- Karty 1–4 są bazowo Pospolite, a karta 5 jest zawsze co najmniej Niepospolita (jeden poziom wyżej).
- Potem każda karta ma **rzuty awansu**: jeśli awansuje, rzuca jeszcze raz o kolejny poziom (łańcuch). Dzięki temu w jednym boosterze może trafić się kilka lepszych kart naraz.
- Packi Premium i Kolekcjonerskie oraz ulepszenia podnoszą szanse w łańcuchu.

| Krok awansu | Szansa (zwykły booster) |
| --- | --- |
| Pospolita → Niepospolita (karty 1–4) | 12% |
| Niepospolita → Rzadka | 20% |
| Rzadka → Epicka | 20% |
| Epicka → Legendarna | 15% |
| Legendarna → Mityczna | 10% |

W efekcie karta 5 w zwykłym boosterze to: Niepospolita 80%, Rzadka 16%, Epicka 3,4%, Legendarna 0,54%, Mityczna 0,06%.

| Rzadkość | Punkty Kolekcjonera za pierwszą kopię |
| --- | --- |
| Pospolita, Niepospolita | 0 |
| Rzadka | 1 |
| Epicka | 3 |
| Legendarna | 10 |
| Mityczna | 30 |

### Warianty (mnożniki ceny)

- **Chrom / Holo** – cena ×3.
- **Refraktor kolorowy** – kilka kolorów, od ×2 do ×8.
- **Numerowana** – np. /99, /10 albo 1/1; im mniej egzemplarzy, tym droższa.
- **Autograf** – zawodnicy, piłkarze i pro gracze; bardzo rzadka.
- **Memorabilia** – karta z kawałkiem koszulki lub rękawicy (serie sportowe).
- **Błąd druku** – bardzo rzadki, cena ×10, osobne miejsce w albumie.

### Stan karty

Każda karta ma stan od 1 do 10 (10 = idealna, „mint”). Stan losuje się przy otwarciu, a pogarsza go nieostrożne otwieranie. Można wysłać kartę do **gradingu** (opłata + czas oczekiwania): certyfikat podnosi cenę, a ocena 10 mnoży ją wielokrotnie.

```latex
\text{Cena karty} = \text{cena bazowa (rzadkość, seria)} \times \text{wariant} \times \text{stan} \times \text{hype}
```

## 5. Otwieranie i start gry

Na starcie gracz otwiera każdy booster sam i odkrywa karty jedna po drugiej, bez żadnej automatyzacji. Pierwsze pieniądze dają cele albumowe, a nie sprzedaż kart.

### Ręczne otwieranie

1. Zrywasz folię przeciągnięciem.
2. Pięć kart leży zakrytych; klikasz każdą po kolei, a karta 5 jest zawsze na końcu.
3. Przed odkryciem lepszej karty jest zapowiedź: drganie i poświata w kolorze rzadkości.
4. Nowa karta wpada z animacją do albumu, duplikat ląduje na stosie.

Jeden booster na starcie to ok. 10–15 sekund. Ulepszenia skracają ten czas, a automatyzacja przychodzi dopiero później (sekcja 11).

### Zarabianie na start: cele albumowe

Gracz zaczyna z małą kwotą (np. $20) i kilkoma darmowymi boosterami jednej serii. Każda strona albumu ma cele; wykonany cel daje trochę pieniędzy i odblokowuje perk.

| Cel albumowy | Nagroda | Perk |
| --- | --- | --- |
| Zbierz 5 różnych kart serii | $10 | Szybsze zrywanie folii |
| Zdobądź pierwszą kartę Rzadką | $15 | Poświata rzadkości widoczna wcześniej |
| Uzupełnij pierwszą stronę albumu (9 kart) | $25 | Skup duplikatów |
| Zbierz całą drużynę lub kategorię wagową | $50 | Pack (6 boosterów) w sklepie |
| Ukończ 25% głównego setu | $100 | Rynek z hype’em i druga seria marki |
| Ukończ główny set | $500 | Dostęp do dropów dodatków + stały bonus |

- Duplikaty w skupie dają grosze: pomagają, ale nie są głównym źródłem pieniędzy na start.
- Rynek odblokowuje się dopiero po kilku celach, więc gracz najpierw uczy się otwierania i albumu.

## 6. Paczki ulepszeń (wybierz 1 z 3)

Ulepszenia też losujesz z paczek: paczka pokazuje 3 karty ulepszeń, a gracz bierze jedną. Tak każdy sezon buduje się trochę inaczej, a wybór jest decyzją, nie tylko zakupem.

**Zasady:**

- Ulepszenia z paczek działają do końca sezonu i znikają przy prestiżu (stały rozwój daje drzewko).
- Ulepszenia mają poziomy: ta sama karta wylosowana drugi raz podnosi poziom zamiast się dublować.
- Za Pył można przelosować trzy karty (rosnący koszt).

| Paczka ulepszeń | Cena | Zwykłe | Rzadkie | Epickie | Legendarne |
| --- | --- | --- | --- | --- | --- |
| Brązowa | niska | 80% | 18% | 2% | 0% |
| Srebrna | średnia | 55% | 35% | 9% | 1% |
| Złota | wysoka | 25% | 45% | 25% | 5% |
| Diamentowa (z eventów) | tylko z eventów | 0% | 40% | 45% | 15% |

**Przykładowe ulepszenia** (kategorie: Otwieranie, Szczęście, Handel, Personel, Dropy):

| Ulepszenie | Rzadkość | Efekt |
| --- | --- | --- |
| Szybkie palce | Zwykłe | Otwieranie paczki 20% szybciej |
| Folia na zgięcie | Zwykłe | +1 do stanu kart otwieranych ręcznie |
| Szczęśliwa koszulka | Rzadkie | +5% szansy na Holo |
| Gadane | Rzadkie | +10% do ceny przy sprzedaży klientom |
| Hurtowy rabat | Rzadkie | Co 10. paczka z hurtowni gratis |
| Druga kolejka | Epickie | +1 los w każdym dropie |
| Oko spekulanta | Epickie | Pokazuje kierunek trendu ceny każdej karty |
| Złoty slot | Legendarne | Slot rzadki ma 2× większą szansę na Epicką+ |
| Kolekcjoner obsesyjny | Legendarne | Każdy ukończony set daje podwójny bonus w tym sezonie |

## 7. Zdobywanie produktów i kart

Są cztery źródła: hurtownia (pewna, z limitem zapasu), dropy (loteria na nowości), rynek kart (celowany zakup brakujących kart) i szemrany bazar (okazje, ale dużo podróbek). Produkty z dropów i bazaru można otworzyć albo trzymać zapieczętowane i sprzedać.

| Źródło | Co kupujesz | Pewność | Główne ryzyko | Co je rozwija |
| --- | --- | --- | --- | --- |
| Hurtownia | Boostery i packi głównych setów | Pewne, póki jest zapas | Wyprzedany zapas | Ulepszenia hurtowni |
| Dropy | Nowe serie i dodatki, packi Premium i Kolekcjonerskie | Loteria | Brak losu | Łowcy dropów, urządzenia, lojalność |
| Rynek kart | Pojedyncze karty | Pewne | Wysoka cena przy dużym hype’ie | Trader, Analityk |
| Szemrany bazar | Wycofane i trudno dostępne produkty | Niepewne | Podróbki | Ekspert, sprzęt, kontakty |

### Hurtownia

- Co jakiś czas (np. co 10 minut gry) przychodzi dostawa boosterów i packów odblokowanych serii.
- Zapas jest ograniczony; gdy się wyczerpie, czekasz na kolejną dostawę. Serie z dużym hype’em wyprzedają się szybciej.
- Ulepszenia: większe i częstsze dostawy, rezerwacja części dostawy, rabat ilościowy.

### Dropy

- Raz na jakiś czas pojawia się ogłoszenie z odliczaniem: drop boosterów albo packów nowej serii lub dodatku.
- Na start szansa na wejście do zakupu jest mała (np. 5%).
- Szansę podnoszą: **Łowcy dropów** (personel; każdy to dodatkowe losy), urządzenia, węzły drzewka i **lojalność** (+2% za każdy nieudany drop danej serii; wygrana zeruje bonus).
- Wygrana daje prawo kupić ograniczoną liczbę sztuk (np. 2 na osobę). Więcej Łowców i ulepszeń podnosi ten limit.
- Na wyższych poziomach trudności jest więcej rywali, a boty kolejkowe ryzykują bana na kilka dropów.

### Rynek kart (zakup celowany)

- Kupujesz konkretne karty: brakujące do strony albumu, do celu albumowego albo po prostu rzadkie.
- Kupione karty liczą się do celów albumowych i bonusów setów, ale nie dają Punktów Kolekcjonera (te są tylko za własne trafienia).
- Ceny zależą od hype’u, więc kupując w złym momencie przepłacasz.
- Tu wystawiasz też własne karty na sprzedaż.

### Szemrany bazar

- Ogłoszenia podejrzanych sprzedawców: zapieczętowane boostery i packi, których normalnie nie ma (wycofane serie, minione dodatki z dropów, zagraniczne edycje). Ceny są różne: czasem okazja, czasem drożej niż gdziekolwiek.
- Duża szansa na podróbkę (na start np. 30–40%). Bez ulepszeń nie da się tego sprawdzić przed otwarciem.
- Podróbka wychodzi przy otwarciu: krzywy druk, literówki, zero wartości. Takie karty trafiają do strony albumu „Galeria podróbek” z drobnym bonusem za komplet, żeby pech nie był zupełnie pusty.
- Sposoby wykrywania przed zakupem: **Waga** (zła waga = podejrzane), **Lampa UV** (brak hologramu), **Ekspert** (personel, % szansy na wykrycie), **Kontakty** – zaufani sprzedawcy, którzy pojawiają się z reputacją na bazarze.
- Sprzedawcy mają oceny: oszust traci ocenę po zgłoszeniu, uczciwi wracają z lepszymi ofertami.

### Produkty zapieczętowane

- Booster albo pack z dropu lub bazaru możesz otworzyć albo zostawić zapieczętowany.
- Zapieczętowany produkt ma własną cenę rynkową: rośnie z hype’em serii i z czasem (po zakończeniu setu staje się „vintage”).
- Z jednego dropu możesz kupić kilka sztuk: część otworzyć, część od razu wystawić, a część trzymać jako inwestycję.
- Decyzja gracza: otworzyć (szansa na hit i karty do albumu) czy sprzedać zapieczętowane (pewny zysk przy dużym hype’ie).

## 8. Rynek i ceny

Ceny kart żyją: każda karta ma cenę bazową, a trend rynku przesuwa ją w górę lub w dół. Gracz zarabia na tym, że sprzedaje w dobrym momencie, a nie tylko na samym losowaniu.

**Hype:** każdy zawodnik, piłkarz, postać i drużyna ma poziom hype’u. Rośnie po wydarzeniach (wygrana walka o pas, gol w finale, transfer, nowy odcinek, wygrany turniej e-sportowy), a spada z czasem i po porażkach. Cena karty = cena bazowa × hype, więc ta sama karta raz jest tania, a raz bardzo droga.

**Jak działa cena:**

- **Trend** każdej marki i każdej rzadkiej karty zmienia się co jakiś czas (np. co dzień w grze) w małych krokach.
- **Podaż:** im więcej danej karty gracz sprzeda naraz, tym bardziej spada jej cena (nie da się zalać rynku bez straty).
- **Spread:** kupno na rynku jest zawsze droższe niż sprzedaż; trader i ulepszenia zmniejszają różnicę.
- **Wiadomości rynkowe** (eventy) wywołują duże skoki, opisane w sekcji 9.

**Kanały sprzedaży:**

| Kanał | Szybkość | Cena | Uwagi |
| --- | --- | --- | --- |
| Skup hurtowy | Natychmiast | 40–60% wartości | Dla śmieci i pospolitych |
| Sklep (lada) | Kilka minut na kartę | 90–110% | Wymaga sprzedawcy i klientów |
| Rynek internetowy | Losowy czas na kupca | 100% minus prowizja | Dla rzadkich kart |
| Aukcja | Kilka godzin w grze | Może przebić wartość | Tylko Legendarne i Mityczne, ryzyko niskiej ceny |

**Analityk rynku** (personel) pokazuje trendy, przewiduje wzrosty i wysyła alerty typu „cena tej karty skoczy po turnieju”. Bez niego gracz widzi tylko obecną cenę.

## 9. Eventy

Eventy dzieją się w dwóch miejscach: przy ladzie (ludzie przychodzą z ofertami) i na rynku (wiadomości zmieniają ceny). Każdy event wymaga szybkiej decyzji: przyjąć, odrzucić albo negocjować.

### Eventy przy ladzie i gablocie

| Event | Co się dzieje | Decyzja gracza |
| --- | --- | --- |
| Propozycja wymiany | Klient widzi kartę w gablocie i proponuje swoją (czasem z dopłatą) | Przyjąć, odrzucić, negocjować |
| Oferta odkupu | Kolekcjoner chce odkupić wystawioną kartę powyżej ceny rynkowej | Sprzedać teraz albo trzymać dla albumu |
| Klient sprzedaje kolekcję | Ktoś przynosi pudło kart „po wujku” za stałą cenę, w środku niespodzianki | Kupić w ciemno albo zapłacić ekspertowi za wycenę |
| Podróbka | Oferta wygląda świetnie, ale karta może być fałszywa | Zaryzykować albo sprawdzić (ekspert, lupa) |
| Zlecenie kolekcjonera | „Szukam karty X w stanie 8+”, z terminem | Przyjąć i zdobyć kartę na czas |
| Dzieciak z kieszonkowym | Chce jedną pospolitą kartę za grosze | Oddać taniej = reputacja, sprzedać drogo = kasa |

### Eventy większe

- **Konwent / targi** – raz na jakiś czas; wystawiasz najlepsze karty, przychodzi tłum ofert, można zdobyć autograf na żywo i Diamentową paczkę ulepszeń.
- **Wielka gala / finał / mistrzostwa** – „weekend hype’u” w jednej serii: ceny jej kart rosną, a dropy jej dodatków są trudniejsze.

### Wiadomości rynkowe

| Wiadomość | Efekt na ceny |
| --- | --- |
| Zawodnik Klatki Chaosu zdobywa pas | Jego karty drożeją kilkukrotnie na pewien czas |
| Gwiazda Złotej Ligi zmienia klub | Karty w starych barwach tanieją, dodatek Okno Transferowe drożeje |
| Drużyna wygrywa Mistrzostwa Świata w Legendach Areny | Karty drużyny i skórki z tego sezonu drożeją |
| Bąbelkowo dostaje nowy odcinek albo film | Hype całej serii rośnie |
| Dodruk setu | Ceny setu spadają |
| Bańka spekulacyjna pęka | Wszystkie ceny serii nagle spadają |
| Wydawca kończy set | Set staje się „vintage”, ceny powoli rosną |

## 10. Personel i postacie specjalne

Personel przejmuje kolejne kroki pętli: otwieranie, sprzedaż, handel, analizę i dropy. Ludzi rekrutuje się z **paczek rekrutacyjnych** – zwykle trafia się ktoś zwykły, czasem ktoś lepszy, a rzadko postać specjalna.

### Role

| Rola | Co robi | Statystyki |
| --- | --- | --- |
| Otwieracz | Automatycznie otwiera paczki | Szybkość, Ostrożność (stan kart), Szczęście |
| Sprzedawca | Obsługuje ladę i sprzedaje klientom | Marża, Tempo obsługi, Urok (więcej klientów) |
| Trader | Handluje na rynku, prowadzi wymiany i negocjacje | Negocjacje, Spread, Wykrywanie podróbek |
| Analityk rynku | Pokazuje trendy i daje alerty | Trafność prognoz, Zasięg (ile marek śledzi) |
| Łowca dropów | Bierze udział w dropach, obsługuje urządzenia i boty | Liczba losów, Dyskrecja (ryzyko bana) |
| Ekspert / grader | Ocenia stan, waży paczki, wykrywa fałszywki | Precyzja, Szybkość |

### Poziomy postaci

| Poziom | Szansa w paczce rekrutacyjnej | Co ma |
| --- | --- | --- |
| Zwykły | 75% | Podstawowe statystyki |
| Doświadczony | 20% | Lepsze statystyki + 1 cecha |
| Mistrz | 4,5% | Wysokie statystyki + 2 cechy |
| Legenda (postać specjalna) | 0,5% | Unikalny perk, imię i historia |

**Cechy** (losowe, dobre i złe): Ostrożny (+stan kart), Niezdara (–stan kart, ale szybki), Gaduła (+klienci, –tempo), Nos do okazji (więcej eventów z ofertami), Uczciwy (+reputacja), Kombinator (lepsze ceny, ryzyko afery).

### Przykładowe postacie specjalne

- **Pani Halina z bazaru** (sprzedawca) – klienci nie potrafią jej odmówić; pospolite karty sprzedaje po cenie niepospolitych.
- **„Waga” Wiesiek** (ekspert) – waży paczki z dokładnością do miligrama; ciężkie paczki oznacza z pewnością.
- **Profesor Trend** (analityk) – przewiduje wiadomości rynkowe dzień wcześniej.
- **Kuba Bot** (dropy) – ma 40 telefonów i żadnych skrupułów; wielkie szanse w dropach, ale większe ryzyko bana.
- **Mistrz Rewers** (otwieracz) – nigdy nie uszkadza kart; każda otwarta przez niego ma stan min. 8.

Postacie mogą mieć też małe potrzeby (np. przerwa na kawę), które gracz rozwiązuje kliknięciem – jak budzenie seniorów w Slots & Diapers.

## 11. Automatyzacja i specjalny sprzęt

Otwieranie przechodzi od ręcznego darcia folii do pełnej linii z filtrami, a sprzęt pozwala „oszukiwać los”, np. ważąc paczki przed otwarciem. Ważne: klikanie ma być przyjemne na początku i szybko przestawać być obowiązkiem (lekcja z recenzji Slots & Diapers).

### Etapy automatyzacji

1. **Ręcznie** – przeciągasz, żeby zerwać folię, i odkrywasz karty po kolei (satysfakcja, dźwięk, błysk).
2. **Szybkie otwieranie** – jedno kliknięcie odkrywa całą paczkę; rzadkie karty nadal pokazują animację.
3. **Otwieracze** – personel otwiera paczki sam; gracz zbiera tylko „hity”.
4. **Sortownica** – automatycznie wrzuca nowe karty do albumu, a pospolite duplikaty do skupu albo na Pył.
5. **Linia z regułami** – gracz ustawia filtry: „sprzedaj wszystko poniżej $5”, „Holo do gabloty”, „karty ze zleceń odkładaj”.

### Co się dzieje z kartami od otwieracza

Otwieracz nie daje pieniędzy, tylko karty, więc każda karta przechodzi przez sortownię z regułami gracza. Pieniądze powstają dopiero na końcu tej drogi: z celów albumowych, skupu, rynku i zleceń.

```mermaid
flowchart TD
  O[Otwieracz – otwiera paczki] --> S{Sortownia – reguły gracza}
  S --> N[Nowa karta → album: cele, PK]
  S --> T[Tani duplikat → lot do skupu]
  S --> V[Cenny duplikat → rynek przez sprzedawcę]
  S --> Z[Karta pod cel → zlecenie lub gablota]
  N & T & V & Z --> R[Pieniądze, perki i Punkty Kolekcjonera]
```

- **Wczesna gra (bez sortowni):** karty lądują w Pudle o ograniczonej pojemności (np. 200 kart). Gdy pudło jest pełne, otwieracz staje. To naturalny powód, żeby sprzedać ręcznie albo kupić sortownię i zatrudnić sprzedawcę.
- **Reguły sortowni** ustawia gracz, np. „pospolite duplikaty do lotu”, „Rzadka lub lepsza na rynek, gdy hype jest wysoki”, „karty zawodnika X trzymaj”.
- **Loty:** pospolite duplikaty pakuje się po 50 sztuk i sprzedaje hurtem do skupu. Mało za kartę, ale masowo i od ręki.
- **Sprzedawca** sprzedaje wystawione karty w tle, a Analityk może wstrzymać sprzedaż, gdy hype jest niski.
- **Balans:** na początku wartość kart z paczki jest niższa niż jej cena, więc główny zysk dają cele albumowe. Z regułami, hype’em i lepszymi produktami automat zaczyna zarabiać sam.

### Sprzęt

| Sprzęt | Efekt |
| --- | --- |
| Waga | Pokazuje wagę paczek w hurtowni; cięższe częściej mają Holo lub rzadką kartę. Lepsza waga = dokładniejszy odczyt |
| Lampa | Podświetla paczkę; mała szansa, że zdradzi wariant w środku |
| Lupa | Pokazuje stan karty przed zakupem na rynku i wykrywa część podróbek |
| Rękawiczki | +1 do stanu przy otwieraniu |
| Koszulki ochronne | Karty w gablocie i albumie nie tracą stanu |
| Skaner | Automatycznie wycenia karty i podpowiada najlepszy kanał sprzedaży |
| Urządzenia do dropów | Każde = dodatkowy los w dropie |

**Wyścig zbrojeń z ważeniem:** późniejsze sety mają „obciążniki”, które wyrównują wagę paczek. Wtedy potrzebna jest lepsza waga albo ekspert (np. „Waga” Wiesiek). Dzięki temu ulepszenie nie przestaje mieć znaczenia w późnej grze.

## 12. Drzewko umiejętności

Drzewko jest stałe (nie znika przy prestiżu) i kupuje się je Punktami Kolekcjonera z rzadkich kart i ukończonych setów. Ma sześć gałęzi; w każdej trzeba kupić poprzedni węzeł, żeby odblokować następny.

| Gałąź | Poziom 1 (1 PK) | Poziom 2 (3 PK) | Poziom 3 (8 PK) | Finał (25 PK) |
| --- | --- | --- | --- | --- |
| Szczęście | +5% szansy na Rzadką+ | +10% szansy na Holo | Slot rzadki: +1 szansa na Epicką | „Złota ręka”: raz na 100 paczek gwarantowana Legendarna |
| Handel | –5% spreadu na rynku | Aukcje dostępne wcześniej | Sprzedaż dużych ilości mniej zbija cenę | „Rekin”: 10% szansy, że kupiec zapłaci podwójnie |
| Kolekcja | Bonusy z setów +25% | Karta kupiona na rynku daje połowę PK | Album zachowuje stan najlepszego egzemplarza | „Kurator”: każdy pełny set daje stały mnożnik dochodu |
| Personel | +1 miejsce dla pracownika | Lepsze szanse w paczkach rekrutacyjnych | Pracownicy zostają po prestiżu (1 osoba) | „Rodzina”: wszyscy pracownicy +1 cecha pozytywna |
| Dropy | +1 los w każdym dropie | Lojalność rośnie 2× szybciej | Mniejsze ryzyko bana za boty | „VIP”: zaproszenia do dropów zamkniętych |
| Automatyzacja | Szybkie otwieranie od startu | Sortownica od startu sezonu | Filtry linii zostają po prestiżu | „Fabryka”: linia otwiera 2 paczki naraz |

**Blueprinty** (pomysł z Slots & Diapers): osobne węzły, które zachowują wybrane rzeczy przy prestiżu, np. ulepszenia hurtowni albo sprzęt. To one sprawiają, że kolejne sezony startują szybciej.

## 13. Prestiż: nowy sezon

Prestiż (**Nowy sezon**) jest dobrowolny: gra nigdy go nie wymusza, ale im dłużej trwa sezon, tym wolniej się rozwijasz, a pasek Renomy kusi coraz większą nagrodą. Perki z prestiżu wybiera się dopiero na ekranie startu nowego sezonu.

### Jak ładuje się Renoma

Renoma rośnie z tego, co gracz zbudował w sezonie, a nie z samej gotówki (żeby nie dało się jej „wyfarmić” sprzedażą).

| Źródło punktów sezonu | Przykład |
| --- | --- |
| Wartość kolekcji w albumie | Suma cen rynkowych kart w albumie |
| Ukończone strony albumu | +500 pkt za stronę |
| Ukończone sety i dodatki | +5000 pkt za set, więcej za dodatek |
| Rzadkie trafienia sezonu | Pierwsze Legendarne i Mityczne z własnych paczek |
| Wykonane cele albumowe i zlecenia | Stała pula za każdy |

```latex
\text{Renoma} = \left\lfloor \sqrt{\frac{\text{punkty sezonu}}{1000}} \right\rfloor
```

- Pierwiastek sprawia, że każda kolejna jednostka Renomy kosztuje coraz więcej: opłaca się robić sezony krótsze, ale nie za krótkie.
- **Próg:** zamknięcie sezonu odblokowuje się dopiero przy 1 Renomie, co wymaga mniej więcej ukończenia głównego setu jednej serii (pierwszy raz ok. 45–60 minut gry).
- **Podgląd:** na ekranie zawsze widać „jeśli zamkniesz sezon teraz, dostaniesz X Renomy” oraz ile brakuje do następnej jednostki.

### Dlaczego gracz chce, ale nie musi

- **Nie musi:** sezon może trwać bez końca; nadal można otwierać, handlować i uzupełniać album.
- **Spowolnienie:** późno w sezonie hype jego serii gaśnie, dostawy w hurtowni drożeją, a brakujące karty są coraz trudniejsze do trafienia. Postęp zwalnia sam, bez sztucznej blokady.
- **Pokusa:** nowy sezon przynosi nowy set, nowe dodatki w dropach, wyższą Renomę i kolejną stronę notatek dziadka (fabuła w sekcji 15).

### Ekran nowego sezonu (tu dostajesz perki)

Perki z prestiżu działają od początku nowej rozgrywki i wybiera się je na osobnym ekranie, w dwóch krokach:

1. **Stałe ulepszenia za Renomę** – sklep z trwałymi bonusami, np. +10% do nagród z celów albumowych, większe pudło, 1 pracownik zostaje, blueprinty sprzętu. Zostają na zawsze.
2. **Pakiet startowy (wybierz 1 z 3)** – losowe pakiety tylko na ten sezon, np. „otwieracz od pierwszej minuty”, „10 boosterów nowej serii”, „+50% szansy w pierwszym dropie”. Dzięki temu każdy sezon zaczyna się trochę inaczej.

Drzewko umiejętności za Punkty Kolekcjonera (sekcja 12) działa niezależnie: kupuje się je w trakcie sezonu i też zostaje.

### Co znika, a co zostaje

| Znika | Zostaje |
| --- | --- |
| Gotówka, Pył | Album (cała kolekcja) |
| Paczki ulepszeń z sezonu | Drzewko umiejętności i Punkty Kolekcjonera |
| Personel (poza wyjątkami kupionymi za Renomę) | Poziom reputacji |
| Sprzęt (poza blueprintami) | Postacie Legendy (wracają w paczkach rekrutacyjnych z wyższą szansą) |
| Karty i produkty w magazynie poza albumem | Renoma i stałe ulepszenia |

## 14. Poziomy trudności

Trudność zmienia szczęście i rynek, a nie zasady: ten sam świat, ale inne szanse i twardsi ludzie przy ladzie.

| Ustawienie | Łatwy | Normalny | Trudny | Spekulant (hardcore) |
| --- | --- | --- | --- | --- |
| Szansa na rzadkie karty | ×1,5 | ×1 | ×0,8 | ×0,6 |
| Ceny paczek | ×0,75 | ×1 | ×1,25 | ×1,5 |
| Spread na rynku | mały | normalny | duży | bardzo duży |
| Wymiany i negocjacje | klienci ustępliwi | normalne | twardzi negocjatorzy | większość próbuje cię naciągnąć |
| Podróbki | rzadkie | czasem | częste | częste i trudne do wykrycia |
| Rywale w dropach | mało | normalnie | dużo | dużo + szybkie bany za boty |
| Bańki i krachy | łagodne | normalne | ostre | ostre i częste |

Na wzór Slots & Diapers można dodać też osobny suwak „tempo ekonomii”, niezależny od trudności, dla osób, które chcą krótszego grindu.

## 15. Cel gry: propozycje

Rekomendacja: połączyć propozycje A i B. Fabuła sklepu daje start i klimat, a Karta Zero daje finał w stylu „All In” z Slots & Diapers.

| Propozycja | Na czym polega | Finał | Plusy | Minusy |
| --- | --- | --- | --- | --- |
| A. Sklep po dziadku | Dziedziczysz zakurzony sklep z kartami i długi; dziadek zostawił notatki o tajemniczej karcie | Spłata długów i odkrycie, co dziadek ukrył | Daje fabułę i emocje od pierwszej minuty | Wymaga napisania historii |
| B. Karta Zero | Krążą plotki o jedynym egzemplarzu karty-prototypu marki Prototyp Zero | Ostatni drop albo aukcja „wszystko albo nic” o Kartę Zero | Mocny, hazardowy finał, jasny cel | Sam w sobie słabo tłumaczy początek gry |
| C. Wielki Album | Ukończenie wszystkich setów wszystkich marek | Pełny album i tytuł kolekcjonera stulecia | Naturalny cel dla kolekcjonerów | Może być bardzo grindowe |
| D. Własna marka | Z handlarza stajesz się wydawcą i projektujesz własny set | Premiera twojego setu na wielkim konwencie | Ciekawa zmiana gry w końcuówce | Dużo dodatkowej pracy |

**Szkic połączenia A + B:** w notatkach dziadka są wskazówki o Karcie Zero. Kolejne sezony odblokowują następne strony notatek (np. za ukończone sety i reputację). Na końcu pojawia się ostatni drop albo aukcja, gdzie stawiasz wszystko. Wielki Album (C) może zostać celem dodatkowym dla osób grających na 100%.

## 16. MVP, ryzyka i otwarte pytania

Pierwszy grywalny prototyp powinien sprawdzić jedno: czy otwieranie paczek i decyzja „co z tą kartą” są fajne przez 30 minut. Resztę dokładamy dopiero potem.

### Zakres MVP

- 1 marka i 1 seria: główny set (ok. 30 kart) + 1 dodatek z dropów
- Ręczne otwieranie boosterów karta po karcie i cele albumowe jako pierwsze źródło pieniędzy
- Album z bonusem za pełny set i Punkty Kolekcjonera
- Skup hurtowy i prosty rynek z trendem
- Paczka ulepszeń „wybierz 1 z 3” (ok. 10 ulepszeń)
- Jedna rola personelu: otwieracz
- 3–4 eventy przy ladzie
- Małe drzewko (2 gałęzie) i jeden prestiż

### Ryzyka

- **Konkurencja:** Booster Pack Heroes (wydawca Funday Games) ma premierę 10 listopada 2026. Nasz wyróżnik to ekonomia, rynek i handel zamiast walki.
- **Hazard:** gra symuluje hazard bez prawdziwych pieniędzy; nie dodajemy mikropłatności za paczki, żeby uniknąć problemów z oceną wiekową i krytyki. Marki, ligi, zawodnicy i postacie są fikcyjne, bo prawdziwe wymagają licencji.
- **Zakres:** dużo systemów naraz; trzeba wprowadzać je stopniowo, żeby gracz nie był przytłoczony.
- **Zmęczenie klikaniem:** automatyzacja musi przyjść wcześnie.

### Otwarte pytania

- [ ] Który cel gry wybieramy (A+B czy inny)?
- [ ] Ostateczne nazwy marek, serii i dodatków (robocze w sekcji 4)
- [ ] Robocza nazwa gry
- [ ] Ile kart ma główny set i każdy dodatek?
- [ ] Jak długa ma być cała gra (5, 10, 20 godzin)?
- [ ] Widok gry: sklep z boku, z góry, czy sam stół z interfejsem?
