# Koncept v2 – czas, pułapki i demon (robocza nazwa)

> **Źródło prawdy o mechanikach gry „Borrowed Time” (robocza nazwa).** Eksport dokumentu Claude Docs „Koncept v2” (https://claude.ai/artifact/DNVMWWgxFbJ4tJsKes4DJv).
> Wygląd: `docs/STYL_GRAFICZNY.md`. Kolejność budowy: `docs/PLAN_IMPLEMENTACJI.md`. Liczby w tym pliku są robocze – trzymaj je w danych (`data/*.tres`), nie w kodzie.

Oct 21, 2026 · @Barti

## 1. Wizja, misja i paleta

Inkrementalna gra 2D w pixel arcie o grze z demonem czasu: budujesz pułapki, testujesz w nich potępione dusze i decydujesz, kogo zabić, a kogo ocalić, żeby wydłużyć własne życie. Każde życie kończy się, gdy wyczerpie się czas, a z każdą śmiercią stajesz się silniejszy.

**Premisa (robocza):** sprzedałeś duszę demonowi, który handluje czasem. Zabrał Ci wszystkie lata, które miałeś przeżyć, i zostawił cię w swojej piwnicy z klepsydrą na kilka minut. Teraz to Ty jesteś tym, który testuje innych: demon przysyła potępionych, a Ty budujesz dla nich próby.

**Misja: odzyskać swoje lata.** Przez wszystkie życia zbierasz **Lata** (trwały licznik, np. 0 / 100). Każde życie dokłada ich trochę zależnie od tego, jak długo przetrwałeś. Przy 100 latach demon musi Cię wypuścić – i proponuje ostatnią grę. Inne możliwe misje są w sekcji 11.

**Klimat: gore.** Krew, rany i mechanizmy pułapek pokazane wprost, w pixel arcie (jak w brutalnych grach retro). Pułapki mają widoczne skutki: zgniecenia, przecięcia, rozpryski krwi na ścianach i podłodze, które zostają w pomieszczeniu. Nie kopiujemy znaków rozpoznawczych „Piły” – bierzemy tylko ideę próby z ceną. Konsekwencje: ocena **PEGI 18 / ESRB M** i oznaczenie treści dla dorosłych na Steamie („Frequent Violence or Gore”). Warto dodać w ustawieniach suwak natężenia krwi (pełna / ograniczona), bo to standard w gatunku i poszerza grono graczy.

**Paleta (od Ciebie):**

| Rola | Kolor |
| --- | --- |
| Akcent / zagrożenie, zegar w trybie alarmu | `#ef1a1a` |
| Krew, ciemny akcent | `#ac1717` |
| Tekst, światło żarówki | `#f3d8d8` |
| Tekst drugorzędny, rdza, kurz | `#b18b8b` |
| Panele, ściany | `#353441` |
| Tło, cień | `#1b1a1d` |

## 2. Czas: zegar czy waluta

Rekomendacja: **jedno i drugie naraz – Klepsydra.** Piasek przesypuje się cały czas (presja), ale jest też walutą, którą płacisz za budowę i zakupy, a odzyskujesz z ofiar. Przy ważnych decyzjach czas się zatrzymuje, więc jest presja, ale jest też chwila na myślenie.

| Wariant | Jak działa | Plusy | Minusy |
| --- | --- | --- | --- |
| A. Zegar tyka zawsze | Czas spada co sekundę; zakupy płacisz czymś innym | Mocna presja, prosty do zrozumienia | Brak czasu na planowanie, frustruje przy decyzjach |
| B. Czas tylko jako waluta | Czas spada wyłącznie za akcje (zakup, budowa) | Spokojna gra, dużo myślenia | Znika napięcie „Piły”, można stać w miejscu w nieskończoność |
| **C. Klepsydra (hybryda)** | Piasek leci stale **i** jest walutą; pauza przy decyzjach | Presja + taktyka; jedna waluta zamiast dwóch | Trzeba dobrze zbalansować tempo przesypywania |

**Zasady Klepsydry (wariant C):**

- Piasek (sekundy) spada w stałym tempie, np. 1 s/s na start.
- Płacisz piaskiem za budowę pułapek, Koperty z kartami i usługi demona.
- Odzyskujesz go z ofiar w pułapkach (sekcja 5–6).
- **Pauza decyzyjna:** otwieranie Koperty, wybór „zabić czy ocalić” i ekran budowy zatrzymują czas. Ulepszenia mogą skracać lub wydłużać te pauzy.
- **Alarm:** poniżej 30 s ekran czerwienieje (`#ef1a1a`), tyka głośniej, ale – jak w Pile – to właśnie wtedy pojawiają się desperackie opcje (Pokój Ofiary, hazard).
- Gdy piasek się skończy: koniec życia, ekran „Między życiami”, nagroda za przetrwany czas.

## 3. Waluta za przetrwany czas: nazwy

Rekomendacja: **Blizny** – każde życie zostawia ślad, a ślady czynią cię twardszym; brzmi jak „Piła” i dobrze wygląda jako ikona. Waluta trafia na ekran „Między życiami” i kupuje stałe perki (na starcie gracz nie ma żadnego).

| Nazwa | Pomysł | Plusy | Minusy |
| --- | --- | --- | --- |
| **Blizny** | Ślady po każdym życiu | Mocna, krótka, pasuje do motywu przetrwania | Lekko brutalna |
| Okruchy | Okruchy piasku z rozbitej klepsydry | Łączy się z Klepsydrą i czasem | Mniej „mroczna” |
| Echa | To, co zostaje po tobie, gdy umrzesz | Tajemnicza, ładna fabularnie | Kojarzy się z duchami, nie z czasem |
| Zegarki | Demon zabiera ci zegarek po każdej śmierci i oddaje go nakręconym | Fajny przedmiot do kolekcjonowania | Myli się z Klepsydrą |
| Popiół | Popiół po spalonej świecy życia | Mroczna, dobrze do ikonki | Kojarzy się ze stratą, nie z nagrodą |
| Wspomnienia | Pamiętasz, jak zginąłeś, i nie powtórzysz błędu | Uzasadnia, czemu jesteś coraz lepszy | Długie słowo w interfejsie |

**Wzór (roboczy):** Blizny = przetrwane minuty × mnożnik z ulepszeń + premie za zdarzenia (np. pierwsza nawrócona ofiara, pułapka bez porażki). Dzięki temu dłuższe życie zawsze się opłaca, ale też dobre decyzje.

## 4. Pętla gry

Jedno życie to: buduj pułapki, wprowadzaj ofiary, decyduj o ich losie i inwestuj zdobycze, dopóki piasek się nie skończy. Po śmierci Blizny kupują stałe perki, a demon wita kolejną ofiarę.

```mermaid
flowchart LR
  A[Start życia<br/>~3:00 piasku] --> B[Buduj pułapkę<br/>części + schemat + piasek]
  B --> C[Demon wysyła potępionego]
  C --> D{Pułapka}
  D -->|Wyrok| E[Śmierć: Dusze + Krew]
  D -->|Próba| F{Zabić czy ocalić?}
  D -->|Ruletka| G[Los: wygrana / śmierć / odbicie]
  F -->|zabij| E
  F -->|ocal| H[Ocalały → nawrócenie → Kat / Spowiednik]
  E --> I[Krew → Koperty → Karty Losu]
  E --> J[Dusze → piasek u demona]
  H --> K[Automatyzacja]
  I --> B
  J --> B
  K --> B
  B -.piasek = 0.-> L[Między życiami<br/>Blizny → perki, Klucze, Lata x/100]
  L --> A
```

Zabijanie zasila hazard kart (Krew → Koperty), a ocalanie zasila automatyzację (Ocaleni → pomocnicy). Obie ścieżki wydłużają życie, więc gracz sam wybiera styl.

## 5. Pułapki: 3 rodzaje

Rekomendacja: trzy rodzaje o różnym celu – **Wyrok** daje pewny, mały zysk, **Próba** daje wybór i nowych pomocników, **Ruletka** daje hazard. Każda pułapka stoi w jednym **Gnieździe** (slocie) w piwnicy; liczba Gniazd to jedno z głównych ulepszeń.

### Porównanie

|  | Wyrok | Próba | Ruletka |
| --- | --- | --- | --- |
| Cel | Pewny, stały dochód | Wybór: zabić czy ocalić | Hazard, duże wahania |
| Czy da się przeżyć | Nie | Tak, zależy od szansy | Losowo |
| Co daje | 1 Dusza + mało Krwi | Śmierć: Dusza + dużo Krwi; przeżycie: Ocalały | Od jackpota czasu po stratę własnego piasku |
| Koszt budowy | Tani (części pospolite) | Średni | Drogi (rzadkie części) |
| Czas działania | Krótki | Średni | Krótki, ale z odnowieniem |
| Rola w grze | Rdzeń ekonomii, idealny do automatyzacji | Decyzje i budowanie drużyny | Emocje i „jeszcze jeden raz” |

### Wyrok (śmiertelna)

- Ofiara wchodzi, mechanizm zamyka się, ofiara ginie, a krew zostaje na posadzce. Zawsze ten sam wynik.
- Daje **1 Duszę + odrobinę Krwi**. Zero decyzji, więc najlepiej oddawać go automatom.
- Przykłady: Wahadło, Zapadnia, Klatka z Piaskiem (ofiara zamienia się w piasek do klepsydry).

### Próba (do przetrwania)

- Ofiara dostaje zadanie z ceną, np. „oddaj klucz z własnego wnętrza”, „przejdź po szkle w 10 sekund”. Przed uruchomieniem widzisz **szansę przetrwania** (np. 40%).
- Ty decydujesz, czy pomóc (zwiększyć szansę za piasek), czy przeszkodzić (zmniejszyć szansę za Krew).
- **Ofiara ginie:** Dusza + dużo Krwi.
- **Ofiara przeżywa:** zostaje **Ocalałym** – możesz go nawrócić i przyjąć jako pomocnika (sekcja 6).
- Przykłady: Klucz w Szkle, Waga (ofiara zrzuca ciężar z siebie, żeby nie przeważyć), Zegar na Szyi.

### Ruletka (hazard)

- Ofiara ciągnie dźwignię albo bierze jedną z kilku fiolek. Wynik losowy: przeżycie, śmierć albo **odbicie** (pułapka uderza w twoją klepsydrę).
- Możesz **postawić piasek** na wynik przed uruchomieniem (sekcja 9).
- Przykłady: Bęben (6 komor, 1–5 „naboi” – więcej = większa wygrana), Trzy Fiolki, Koło Demona.

### Ofiary i ich grzechy

Potępieni mają jeden z grzechów (Chciwość, Gniew, Lenistwo, Pycha, Zazdrość, Obżarstwo, Rozpusta – nazwy robocze). Każda pułapka jest skuteczniejsza na jeden grzech: np. Waga na Obżarstwo, Klucz w Szkle na Chciwość. Dopasowanie ofiary do pułapki to główna taktyka gry i daje premie (+50% Krwi albo +20% szansy przeżycia).

To, czy ofiary to ludzie, czy stwory, zostawiamy otwarte (sekcja 11). Rekomendacja: **potępieni ludzie w maskach i workach** – w pełni ludzkie, krwawią i krzyczą, ale maski odbierają im twarze, więc moralny wybór dalej ma wagę, a każda ofiara wygląda jak element gry demona.

## 6. Ofiary: zabić czy ocalić

Rekomendacja: zabijanie daje **zasoby**, ocalanie daje **ludzi**. Oba wydłużają życie, tylko inaczej: Dusze karmią klepsydrę od razu, a Ocaleni pracują i dają czas na dłuższą metę.

### Zasoby z ofiar

| Zasób | Skąd | Na co | Po śmierci gracza |
| --- | --- | --- | --- |
| Piasek (czas) | Każda ofiara w pułapce, sprzedaż Dusz demonowi | Wszystko w bieżącym życiu | Znika |
| Dusze | Śmierć ofiary | Oddajesz demonowi za dużo piasku **albo** wiążesz w pułapce jako jej „duszek” (bonus do pułapki) | Znikają |
| Krew | Śmierć ofiary (więcej z Próby) | Koperty z kartami (sekcja 8), rytuały, utrudnianie Prób | Znika |
| Ocaleni | Przeżycie Próby | Pomocnicy (poniżej) | Część zostaje (ulepszenie) |

### Nawrócenie

Ocalały nie dołącza od razu. Ma pasek **Nawrócenia**: rozmowa, dzielenie się piaskiem albo kolejna, lżejsza próba. Pełny pasek = pomocnik. Jeśli porzucisz go zbyt długo, ucieka (albo, przy pechu, wraca jako sabotażysta).

### Dwie klasy pomocników

|  | Kat | Spowiednik |
| --- | --- | --- |
| Rola | Zabija | Ocala |
| Co robi sam | Obsługuje Wyroki, przyspiesza resety pułapek, zbiera Dusze i Krew | Prowadzi ofiary przez Próby, podnosi szansę przetrwania, nawraca Ocalałych |
| Bonusy | +Krew, +Dusze, szybsze pułapki | +szansa przeżycia, szybsze nawrócenie, Ocaleni lepszej jakości |
| Koszt | Je „Krew” (utrzymanie) | Je „Piasek” (utrzymanie) |
| Ryzyko | Zbyt wielu Katów = demon się nudzi (mniej piasku za Dusze) | Zbyt wielu Spowiedników = demon się złości (kary w zdarzeniach) |

Każdy nawrócony wybiera klasę przy dołączeniu (albo dostaje ją od grzechu: Gniew → Kat, Lenistwo → Spowiednik). Liczba miejsc na pomocników to ulepszenie.

**Równowaga:** demon ocenia, jak grasz. Pasek „Nastrój Demona” przesuwa się między „Głodny” (więcej zabijania) a „Zaintrygowany” (więcej ocalania). Każdy kraniec daje inne zdarzenia i inne zakończenie.

## 7. Części, budowa pułapek i automatyzacja

Pułapkę składa się z **Schematu** i **Części**. Schemat mówi, co budujesz; części zużywają się przy budowie, a pułapka po kilku użyciach się psuje.

### Części

| Część | Rzadkość | Typowo potrzebna do |
| --- | --- | --- |
| Zardzewiała sprzężyna | Pospolita | Wyrok |
| Łańcuch | Pospolita | Wyrok, Próba |
| Kolczasty drut | Niepospolita | Próba |
| Mechanizm zegarowy | Rzadka | Próba, Ruletka |
| Fiolka z trucizną | Rzadka | Ruletka |
| Serce maszyny | Epicka | Ulepszone pułapki |
| Trybik demona | Legendarna | Pułapki legendarne |

**Skąd części:** z Kopert z kartami (sekcja 8), ze zsypu demona co kilka minut, z rozebrania zepsutej pułapki (zwrot części), z Ocalonych (każdy przynosi to, co miał przy sobie).

**Schematy:** odkrywasz je na stale (zostają po śmierci) – z kart, z Blizn albo z nagród za Próby. Każdy schemat ma poziomy (Wahadło I → II → III).

### Cykl pułapki

1. **Budowa:** wybierasz Gniazdo i schemat, płacisz częściami i piaskiem (ekran budowy zatrzymuje czas).
2. **Ofiara:** demon wysyła potępionego do kolejki przy drzwiach; przeciągasz go do pułapki.
3. **Uruchomienie:** klikasz dźwignię (Wyrok), decydujesz (Próba) albo stawiasz (Ruletka).
4. **Zbiór:** piasek, Dusza, Krew albo Ocalały.
5. **Zużycie:** każda pułapka ma wytrzymałość (np. 5 użyć). Potem trzeba ją naprawić częściami albo rozebrać.

### Automatyzacja krok po kroku

| Etap | Co się automatyzuje | Jak to odblokować |
| --- | --- | --- |
| 1. Ręcznie | Wszystko: budowa, prowadzenie ofiar, dźwignia, zbieranie | Start |
| 2. Kat | Uruchamianie Wyroków i zbieranie łupów | Pierwszy nawrócony |
| 3. Spowiednik | Prowadzenie ofiar do Prób i nawracanie | Pierwszy nawrócony Spowiednik |
| 4. Mechanik | Naprawa zużytych pułapek | Ulepszenie za Blizny |
| 5. Warsztat | **Części wyrabiają się same** z Krwi i złomu | Klucz do Warsztatu |
| 6. Konstruktor | **Pułapki budują się same** według wybranego schematu | Ulepszenie za Blizny |
| 7. Kolejka | Ofiary same trafiają do pasującej pułapki (dopasowanie grzechu) | Ulepszenie za Blizny |

Po etapie 7 gra kręci się sama, a gracz zajmuje się decyzjami: Próbami, hazardem, Kopertami i tym, kogo ocalić.

## 8. Karty bez talii: Koperty i Karty Losu

Rekomendacja: demon nie sprzedaje talii, tylko **zapieczętowane Koperty** (jak liściki z instrukcjami w „Pile”). W każdej są **Karty Losu** – jednorazowe karty, które od razu coś robią albo czekają na użycie. Kupuje się je głównie za **Krew**, więc zabijanie zasila hazard kart, a ocalanie – ludzi.

### Koperty

| Koperta | Cena | Zawartość | Ryzyko |
| --- | --- | --- | --- |
| Szara | Krew (mało) | 3 karty, głównie części i drobny czas | Małe |
| Czerwona | Krew (dużo) | 3 karty, wyższe szanse na rzadkie | Średnie |
| Czarna | Piasek (dużo) | 1 karta, duży efekt dodatni **albo** ujemny | Duże |
| Lakowa (z pieczęcią demona) | Tylko ze zdarzeń | 5 kart, gwarantowana Legendarna | Brak, ale bardzo rzadka |

Przy otwieraniu karty odkrywa się jak dawniej: po kolei, z zapowiedzią rzadkiej karty. Zostaje też system rzadkości 1–7 i hologramy z poprzedniego konceptu, tylko na nowych grafikach.

### Rodzaje Kart Losu

| Rodzaj | Kiedy działa | Przykład |
| --- | --- | --- |
| Karta Czasu | Natychmiast | „+45 s”, rzadkie: „+10 min”; przeklęte: „−30 s” |
| Karta Części | Natychmiast | „2× Łańcuch”, „Mechanizm zegarowy” |
| Karta Schematu | Na stałe (zostaje po śmierci) | „Schemat: Waga” |
| Karta Ofiary | Na rękę, używasz kiedy chcesz | „Wezwij Chciwego Bankiera” (cenna ofiara z bonusem) |
| Karta Przekleństwa | Natychmiast, negatywna | „Klepsydra przez 20 s leci 2× szybciej”, „Jedna pułapka się psuje” |
| Karta Paktu | Na rękę, mocny efekt z ceną | „Następna Próba zawsze kończy się śmiercią, ale daje 3× Krwi” |
| Karta Klucza | Na stałe | Otwiera nowe pomieszczenie (bardzo rzadka) |

**Ręka:** karty „na rękę” trzymasz w małej ręce (np. 3 sloty, więcej z ulepszeń). To małe decyzje taktyczne: kiedy wezwać cenną ofiarę, kiedy użyć paktu.

**Kolekcja:** **Kronika** zapisuje każdą kartę, którą kiedykolwiek wylosowałeś (zostaje po śmierci). Komplet kart danego rodzaju daje stały bonus. Dzięki temu motyw kolekcjonowania zostaje, ale nikt nie musi trzymać kart w albumie zamiast ich użyć.

## 9. Hazard: gdzie gracz ryzykuje

Rekomendacja: hazard nie jest jedną mini-grą, tylko **pięcioma miejscami** w pętli. Wszędzie stawką jest czas, więc każdy zakład dosłownie skraca albo wydłuża życie.

| Gdzie | Co robisz | Stawka | Wygrana | Porażka |
| --- | --- | --- | --- | --- |
| Ruletka (pułapka) | Wybierasz liczbę „naboi” w Bębnie (1–5) | Ofiara + piasek | Więcej naboi = większy mnożnik piasku | Odbicie: pułapka zabiera **twój** piasek |
| Zakład o Próbę | Przed Próbą obstawiasz: przeżyje / zginie | Piasek | Kurs zależny od szansy (np. 40% przeżycia = ×2,5) | Tracisz stawkę |
| Czarna Koperta | Jedna karta, odkrywana w ciemno | Dużo piasku | Ogromny efekt (np. +30 min, Klucz) | Ogromna kara (np. −10 min, zepsute 2 pułapki) |
| Gra z Demonem | Zdarzenie losowe: demon proponuje grę (np. trzy zakryte fiolki, rzut kością) | Piasek albo część ciała (Pokój Ofiary) | Rzadkie nagrody, schematy | Kary, przekleństwa |
| Ostatnia Szansa | Gdy piasek się kończy (alarm): „wszystko albo nic” | Blizny z tego życia | Podwójne Blizny albo +5 min życia | Tracisz połowę Blizn z tego życia |

**Zasady uczciwości:** szanse są zawsze widoczne (jak w Scritchy Scratchy), demon nie oszukuje w liczbach – oszukuje w słowach. Ulepszenia dają „szczęście”, ale nigdy nie zamieniają hazardu w pewniak.

## 10. Ulepszenia od zera i Pokój Ofiary

Na starcie gracz nie ma żadnego perka: jedno Gniazdo, jedna ofiara naraz, zero pomocników, ok. 3 minuty piasku. Wszystko inne kupuje się za Blizny na ekranie „Między życiami”.

| Gałąź | Przykładowe ulepszenia |
| --- | --- |
| Klepsydra | +30 s piasku na start; wolniejsze przesypywanie; dłuższe pauzy decyzyjne; więcej piasku z ofiar |
| Pułapki | +1 Gniazdo (do np. 8); wytrzymałość pułapek; tańsza budowa; startowe schematy |
| Ofiary | +1 ofiara w kolejce (do np. 6); cenniejsze ofiary; widoczny grzech przed wejściem |
| Pomocnicy | +1 miejsce na pomocnika; szybsze nawracanie; 1 pomocnik zostaje po śmierci |
| Koperty | Tańsze Koperty; większa ręka; mniej Przekleństw |
| Hazard | Lepsze kursy w Zakładzie; 1 darmowe przelosowanie Czarnej Koperty na życie |
| Klucze | Otwierają pomieszczenia: Warsztat, Kaplica (Pokój Ofiary), Sala Prób, Archiwum (Kronika) |

### Pokój Ofiary (do dopracowania)

Pomieszczenie na **dodatkowy czas**: gdy piasku brakuje, możesz poświęcić coś z siebie i natychmiast dostać dużo piasku. Co dokładnie się dzieje, gdy dana część odejdzie (minusy do końca życia, wygląd, dźwięk), ustalimy później. Szkic do dyskusji:

- Każda ofiara z siebie to więcej piasku i trwały minus do końca **tego** życia (np. palec: wolniejsze ręczne akcje; oko: nie widzisz szansy w Próbach).
- Pokazywane wprost: krótka animacja, krew na ladzie, prowizoryczny opatrunek na sylwetce gracza do końca życia.
- Można dodać „build okaleczonego”: perki, które nagradzają za każdą oddaną część.

## 11. Otwarte pytania

- [ ] Czy zostajemy przy Klepsydrze (czas płynie i jest walutą), czy wolisz czysty zegar albo czystą walutę?
- [ ] Nazwa waluty meta: Blizny czy któraś z innych propozycji?
- [ ] Ofiary: potępione dusze w maskach (rekomendacja), ludzie czy stwory?
- [ ] Misja: „odzyskać 100 lat” (rekomendacja), czy inna – np. zebrać 7 kluczów do drzwi demona albo przetrwać 7 nocy z coraz trudniejszymi gośćmi?
- [ ] Czy zostawiamy system rzadkości 1–7 i hologramy z poprzedniego konceptu dla Kart Losu?
- [ ] Imię i wygląd demona (głos, który wita: „Kolejna ofiara”).
- [ ] Zakończenia: ucieczka, zajęcie miejsca demona, a może zależne od paska „Nastrój Demona”?
