# Schematy – drzewko schematów

Koncept po decyzjach z 25–28.10.2026. Opiera się na „Maszynach v3” (rodziny Wyrok / Pokuta / Próba, katalog MVP 12 Maszyn, Złom, kryształy, Alembik).

> **Zasada dokumentacji:** ustaleń mechanicznych (koszty, cele, odkrywanie, decyzje) nie wpisujemy do systemu designu. System designu dostaje tylko grafiki, animacje i makiety ekranów. Ten plik jest miejscem na mechanikę schematów.

## 1. Dlaczego drzewko, a nie Koperty

- **Koperty to los.** Gracz, który chce iść w Wyroki, może nie wylosować kolejnego Wyroku i utknąć. Przy 12 Maszynach każda brakująca to 8% gry.
- **Drzewko to plan.** Gracz widzi, ile Maszyn jest w każdej gałęzi i co musi zrobić, żeby iść dalej. Losowość zostaje tam, gdzie jest zabawą (Próby, Koperty, oferta demona), a w postępie jest jej mniej.
- **Każde odblokowanie coś zabiera:** walutę z tego życia, piasek (czas życia), Złom, a lepsze Maszyny także kryształ.

## 2. Zasady w skrócie (MVP)

| Zasada | Ustalenie |
| --- | --- |
| Gdzie | **Stół kreślarski** w Piwnicy, przycisk w HUD. |
| Pauza | Na podstawowym poziomie trudności otwarcie Stołu **zatrzymuje piasek** (punkt 2.1). |
| Na jak długo | Drzewko **resetuje się co życie**. Na start życia odblokowana jest tylko Maszyna startowa (Waga). |
| Ścieżka w MVP | **Cel → zakup.** Spełniasz cel schematu, potem płacisz i możesz budować. Nie ma osobnego kroku „odkrycia” (wraca może po MVP, punkt 10). |
| Skrót | **Oferta demona** w 5. minucie, potem co 10 minut: schemat bez spełniania celu (punkt 5). |
| Czym się płaci | Waluta rodziny (Krew / Dusze) + **piasek** + Złom. Lepsze Maszyny także **kryształ**. Bez czasu kreślenia: po zapłacie Maszyna jest gotowa od razu. |
| Kryształ = Mechanizm | W MVP to **jedna i ta sama rzecz** (jedna pula rzadkich). Rozdzielimy później. |
| Kolejność | W każdej rodzinie: tier I → 2 × tier II → tier III (wystarczy jeden z tier II). |
| Cele | Ma je każdy schemat od tier II w górę i pokoje Warsztatu. Liczą się **tylko w bieżącym życiu**. |
| Legendarne | **Poza MVP** (punkt 10). |
| Warsztat | Czwarta gałąź: budowle i pokoje (Złomowisko, Kuźnia, Kostnica, Alembik). |
| Koperty | Nie dają schematów. |

### 2.1. Pauza przy Stole

| Poziom trudności | Piasek przy Stole |
| --- | --- |
| **Podstawowy (MVP)** | **Stoi** – pauza decyzyjna |
| Wyższy (później) | Leci dalej – każda sekunda przy Stole to koszt |

Jeśli w testach pauza okaże się za łatwa, wracamy do tej decyzji przy balansie. Później warto ustalić, czy wyższy poziom trudności zdejmuje pauzę także z innych ekranów (Budowa, Próba).

## 3. Układ drzewka

```
              GILOTYNA              LABIRYNT LUSTER      BRAMA ODKUPIENIA      ← tier III (cel + kryształ)
              ┌───┴───┐               ┌───┴───┐              ┌───┴───┐
          WAHADŁO   PRASA         KLUCZ   TRZY FIOLKI    PIĘTNO   STUDNIA      ← tier II (cel)
              └───┬───┘               └───┬───┘              └───┬───┘
              ZAPADNIA                  WAGA                   DYBY            ← tier I (sam zakup)
                  └──────────────────┬────┴──────────────────────┘
  KOSTNICA ── ZŁOMOWISKO ── STÓŁ KREŚLARSKI ── KUŹNIA ── ALEMBIK              ← Warsztat
```

| Rodzina | Tier I | Tier II | Tier II | Tier III |
| --- | --- | --- | --- | --- |
| Wyrok (Krew) | Zapadnia | Wahadło | Prasa | Gilotyna |
| Próba (los) | Waga (start) | Klucz w Szkle | Trzy Fiolki | Labirynt Luster |
| Pokuta (Dusze) | Dyby | Piętno | Studnia Oczyszczenia | Brama Odkupienia |

## 4. Koszt odblokowania

Liczby są robocze, do symulatora balansu.

| Tier | Waluta rodziny | Druga waluta | Piasek | Złom | Kryształ | Cel |
| --- | --- | --- | --- | --- | --- | --- |
| I | 15 | – | 0:30 | 2 | – | – |
| II | 50–60 | ok. 20% | 1:00–1:30 | 3 | 1 (tylko z Serią) | prosty |
| III | 150 | ok. 20% | 3:00 | 4 | 2 | trudniejszy |
| Warsztat | 10–80 | czasem | 1:00–2:00 | czasem | – | pokoje: tak |

Próba płaci Krwią i Duszami po połowie.

**Kryształ: nowość czy ekonomia.** Kryształ zużyty na schemat nie trafi już do Maszyny. To celowy wybór gracza: nowa Maszyna w drzewku albo mocniejsza ekonomia teraz.

## 5. Cel albo oferta demona

### Co widzi gracz

- Tier I każdej rodziny (Zapadnia, Waga, Dyby) jest od razu do kupienia.
- **Maszyny od tier II w górę** mają na start każdego życia **zakryty rysunek i widoczny cel**. Gracz wie, co ma zrobić, ale nie wie jeszcze, co dostanie.
  - Jeśli nigdy wcześniej nie miał tej Maszyny: „???” z celem.
  - Jeśli miał ją w którymś wcześniejszym życiu: **czarna sylwetka z opisem** i celem. Wiedza zostaje, postęp nie.
- Po spełnieniu celu rysunek się odsłania, a schemat jest do kupienia.

### Cele w MVP

- **Tier II – prosty cel**, w praktyce licznik rodziny, np. „przetwórz 6 ofiar Maszynami Wyroku”. Wystarczy grać daną rodziną, więc nikt nie utknie na początku.
- **Tier III i pokoje – trudniejszy cel** (treść ustalimy później).
- Cel liczy się **tylko w bieżącym życiu**: po śmierci licznik wraca do zera. Musi więc być osiągalny w jednym życiu – liczby dobierzemy przy balansie.

### Oferta demona (skrót)

- **Pierwsza w 5. minucie życia, potem co 10 minut.**
- Demon kładzie na stole **3 schematy** (losowo, z różnych rodzin, maksymalnie do tier III). Pokazuje tylko te, które da się kupić od razu, czyli takie, których poprzednik w gałęzi jest już odblokowany.
- Wybrany schemat **pomija cel** i od razu jest do kupienia. Przykład: gracz grający Wyrokami bierze Piętno i może zacząć budować Pokutę bez zbierania ofiar w Dybach.
- Do ustalenia przy balansie: czy schemat z oferty trzeba jeszcze opłacić, czy demon daje go za darmo (np. za darmo tylko tier II).
- Przy życiu ok. 20 minut gracz zobaczy 2 oferty, przy 10 minutach – jedną. Rytm sprawdzimy w symulatorze.

## 6. Przykładowe życie (MVP)

Gracz idzie w Wyroki. Czasy robocze.

1. **0:00 – start.** W Piwnicy stoi Waga. Na pergaminie Zapadnia i Dyby są do kupienia, reszta zakryta, z widocznymi celami. Perk dał 1 kryształ.
2. **ok. 0:30 – pierwszy zakup.** Gracz otwiera Stół (piasek stoi) i kupuje **Zapadnię** za 15 Krwi, 0:30 piasku i 2 Złomu. Buduje ją w Piwnicy.
3. **ok. 2:00–3:00 – pierwszy cel.** Po 6 ofiarach w Wyrokach cel Wahadła i Prasy jest spełniony, rysunki się odsłaniają. Gracz kupuje **Wahadło** (bez kryształu) i je buduje. W tle kupuje **Złomowisko** i **Kuźnię**, żeby mieć Złom i kryształy.
4. **5:00 – pierwsza oferta demona.** Do wyboru: Prasa, Piętno, Klucz w Szkle. Gracz bierze **Piętno**, żeby mieć trochę Dusz bez inwestowania w Dyby.
5. **Decyzja o krysztale.** Prasa wymaga kryształu. Gracz ma jeden: wydać go na Prasę (nowa Maszyna) czy włożyć do Wahadła (lepsza ekonomia)? Wybiera Prasę.
6. **ok. 8:00–12:00 – tier III.** Gracz spełnia trudniejszy cel Gilotyny w tym życiu, zbiera Krew i 2 kryształy (Kuźnia, Alembik). Kupuje **Gilotynę**.
7. **15:00 – druga oferta demona.** Może to być Labirynt Luster (jeśli gracz ma któryś tier II Próby) albo Brama Odkupienia (bo ma Piętno).
8. **Koniec życia.** Piasek się kończy, pergamin płonie. Zakupy i postęp celów przepadają.
9. **Następne życie.** Znowu tylko Waga. Wahadło, Prasa, Piętno i Gilotyna są zakryte, ale jako **czarne sylwetki z opisem**. Gracz wie, do czego dąży, i może od początku planować pod Gilotynę albo spróbować innej gałęzi.

W skrócie: **graj rodziną → spełnij cel (albo weź schemat z oferty demona) → zapłać → buduj.** Wszystko co życie od nowa, wiedza o Maszynach zostaje.

## 7. Warsztat: budowle i pokoje

Wszystkie trzy źródła kryształów wchodzą do MVP: Kuźnia, Alembik i perk na start (punkt 8).

| Schemat | Rodzaj | Co robi | Wymaga |
| --- | --- | --- | --- |
| Złomowisko | Budowla | Co 60 s jeden Złom | – |
| Kostnica | Pokój | Ciała z Wyroków zamienia w Złom i odrobinę Krwi | Złomowisko + cel |
| Kuźnia | Budowla | Z Złomu robi kryształ (np. 8 Złomu → 1 kryształ co 2 min) – wczesne źródło kryształów | – |
| Alembik | Pokój | Ocalały sączy się ok. 3 min, potem losowanie kryształu (tabela z v3) | Kuźnia + cel |

Kostnica może być za słaba – wracamy do tego przy balansie.

## 8. Reset co życie i perki globalne

Drzewko resetuje się co życie. Perki za Blizny mogą pomóc na starcie, ale bez rozpędzania gry.

- **Perki nigdy nie odblokowują schematów na start.** Odblokowanie to zawsze zakup w danym życiu.
- **Perki mogą dawać kryształy na start** – coś za samo granie. W MVP kryształ to też Mechanizm, więc gracz sam wybiera, czy włoży go do Maszyny, czy wyda na schemat.

Wszystkie trzy perki wchodzą do MVP, bo perków globalnych jest na razie mało.

| Perk | Efekt |
| --- | --- |
| Kryształ na start I–III | 1 / 2 / 3 kryształy na początku życia |
| Pamięć rysunku | Cel wybranego tier II jednej rodziny jest spełniony na start (nadal trzeba za niego zapłacić) |
| Tańszy tusz | −15% waluty przy odblokowaniu |

**Lata** omawiamy w osobnym kontekście. Do tego czasu schematy nie są z nimi powiązane, a kary „−X Lat” z wcześniejszej wersji są zawieszone.

## 9. Co zmienia się w istniejących rzeczach

- **Koperty:** nie dają schematów. Karta Losu `blueprint` w MVP znika albo zmienia się w coś innego. Na razie zostaje tak w założeniach; najwyżej zmienimy później.
- **Ekran Maszyna** (ulepszenia na to życie, zębatki) zostaje osobno. Maszyna = ulepszenia mechanizmów, Schematy = jakie Maszyny w ogóle możesz budować.

## 10. Na przyszłość (poza MVP)

### Trzy kroki zamiast dwóch

Po MVP możemy wrócić do pełnej ścieżki: **odkrycie → cel → zakup**. Odkrycie byłoby osobnym krokiem przed celem (licznik albo strzępy), a cel – dodatkowym warunkiem dopiero przy zakupie. Zdecydujemy po testach, czy dwa kroki nie są za krótkie, a trzy – za długie.

### Legendarne Maszyny

- Po jednej na rodzinę (robocze: Paszcza Demona, Sąd Ostateczny, Wrota Czyśćca; v3 ma też pomysły Zegar Demona i Lustro Grzechów).
- Dostępne dopiero po **odblokowaniu wszystkich Maszyn z gałęzi** w tym życiu, do tego **własne cele**. Oferta demona nigdy nie daje Legendarnych.
- **Każda Legendarna wymaga ofiary**, bo daje bardzo duże korzyści. Propozycje: Wyrok – złożenie w ofierze Kata; Próba – rzut na karę ze znanymi szansami; Pokuta – „Dusza za duszę” (do przerobienia, gdy ustalimy Lata).
- Koszt: dużo waluty, piasek i 2 kryształy.

### Rozwinięcie odkrywania

- **Strzępy schematu:** licznik zamienia się w strzępy, które wypadają z ofiar (z gwarancją co kilka ofiar). Szczególni Potępieni zawsze zostawiają strzęp.
- **Przesłuchanie Ocalałego:** zamiast rekrutować Ocalałego, dostajesz schemat.
- **Karta Strzępu w Kopertach:** Koperty znów wiążą się ze schematami.
- Więcej losowości, jeśli zgra się z resztą gry.

### Wygląd

- Cały ekran w Full HD, z dokładniejszymi rysunkami Maszyn i ładniejszymi ikonami – razem ze zmianą całej szaty graficznej.
- **Legenda stanów znika z panelu bocznego.** Stan węzła ma być czytelny od razu na pergaminie (kształt, pieczęć, sylwetka), a szczegóły pokazuje tooltip po najechaniu.
- Animacje: rozlewający się tusz przy zakupie, pieczęć, płonący pergamin na koniec życia.

## 11. Decyzje

| # | Temat | Decyzja |
| --- | --- | --- |
| 1 | Drzewko zamiast Kopert | Tak. Schematy nie pochodzą z Kopert. |
| 2 | Zestaw Maszyn | 12 Maszyn z katalogu MVP v3. |
| 3 | Czas jako koszt | Tylko piasek, bez czasu kreślenia. |
| 4 | Rzadkie części | Kryształ = Mechanizm, jedna pula w MVP. |
| 5 | Ścieżka w MVP | Cel → zakup. Odkrycie jako osobny krok – może po MVP. |
| 6 | Cele | Od tier II w górę i dla pokoi; liczą się tylko w bieżącym życiu. |
| 7 | Oferta demona | Wariant B: 5. minuta, potem co 10 min, 3 schematy do tier III, tylko możliwe do kupienia; wybrany pomija cel. |
| 8 | Legendarne | Poza MVP. Po odblokowaniu całej gałęzi, z celami i ofiarą; nigdy z oferty demona. |
| 9 | Drzewko trwałe czy na życie | Na życie (reset). |
| 10 | Perki | Bez odblokowań na start; kryształy na start – tak; wszystkie trzy w MVP. |
| 11 | Zakryte Maszyny | Tier II+ zakryte na start życia; po pierwszym zdobyciu w dowolnym życiu widać sylwetkę i opis. |
| 12 | Pauza przy Stole | Na podstawowym poziomie trudności piasek stoi; „czas leci” później jako wyższy poziom. |
| 13 | Źródła kryształów | Wszystkie w MVP: Kuźnia, Alembik, perk na start. |
| 14 | Kryształ na schemat | Zostaje: gracz wybiera między nowością a ekonomią. |
| 15 | Karta `blueprint` | Zostaje w założeniach jak w punkcie 9, najwyżej zmienimy później. |
| 16 | Język makiet | EN. |
| 17 | Legenda w panelu | Usunąć; stany widoczne od razu + tooltipy. |
| – | Odrzucone | „Rozbiórka uczy”. |

## 12. Na później (świadomie odłożone)

- **Liczby:** cele tier II (ile ofiar), rytm oferty demona, czy schemat z oferty jest płatny, siła Kostnicy – ustalimy w grze przy balansie.
- **Treść trudniejszych celów** (tier III, pokoje) – na razie nieustalona.
- **Lata** – w osobnym kontekście.
- **Wyższy poziom trudności** (czas leci przy Stole, być może też przy innych ekranach z pauzą).
- Wszystko z punktu 10 (trzy kroki, Legendarne, strzępy, nowa szata graficzna).
