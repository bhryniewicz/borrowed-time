---
dokument: Borrowed Time – założenia i plan zmian po przeglądzie
data: 2026-11-10
aktualizacja: 2026-11-13 (Danina, skalowanie, analiza czasu)
status: kanon (nadpisuje starsze ustalenia wymienione w sekcji 6)
źródło: przegląd autora z 10.11.2026, decyzje autora z 10.11 i 13.11.2026
---

# Borrowed Time – założenia i plan zmian (10.11.2026)

## 0. Jak używać tego pliku (instrukcja dla agenta / LLM)

Ten plik opisuje **przyjęte decyzje** z przeglądu gry z 10.11.2026, uzupełnienia z 13.11.2026 (Danina, ekonomia późnej gry) i **plan 26 zadań** (Z01–Z26), które je wdrażają. Sekcja 10 to analiza czasu z punktami **do decyzji autora** – nie wdrażaj ich bez jego decyzji.

Zasady pracy:

1. **Ten plik jest kanonem.** Jeśli coś w `decyzje.md`, mechanikach, balansie albo grafice mówi inaczej, obowiązuje ten plik. Lista nadpisanych ustaleń jest w sekcji 6.
2. **Przed pierwszym zadaniem** popraw kanon według sekcji 6 (`decyzje.md` i wskazane pliki).
3. **Kolejność:** najpierw P0, potem P1, P2, P3. Nie zaczynaj zadania, dopóki nie są gotowe zadania z pola „Zależy od”.
4. **Punkty STOP:** zadanie oznaczone `STOP` wymaga pytania do autora **zanim** cokolwiek zmienisz. Bez odpowiedzi nie ruszaj danych, których dotyczy.
5. **Rzeczy nieopisane:** jeśli zadanie wymaga decyzji, której tu nie ma (np. liczby, wygląd, zachowanie), nie zgaduj. Zapytaj autora i zapisz odpowiedź w `decyzje.md`.
6. **Zakres:** rób tylko to, co opisuje zadanie. Nie dodawaj funkcji ani elementów UI, których tu nie ma.
7. **Zakończenie zadania:** zadanie jest gotowe, gdy spełnia warunek „Gotowe, gdy”. Zaktualizuj dokumentację, której zadanie dotyczy (mechaniki, grafika, system designu).

Teksty widoczne w grze są po angielsku (np. `NEW LIFE`, `CONTINUE`). Opisy w tym pliku są po polsku.

## 1. Słownik

| Termin | Znaczenie |
| --- | --- |
| Piwnica (Cellar) | Główny ekran rozgrywki: Zsyp, pierścienie z ofiarami, Maszyny, pomocnicy |
| Zsyp | Otwór w ścianie Piwnicy, przez który falami spadają ofiary |
| Fala | Grupa ofiar spadająca przez Zsyp co określony czas |
| Pierścień | Miejsce w ścianie, przy którym stoi jedna ofiara. Liczba pierścieni = ile ofiar może czekać |
| Maszyna | Pułapka, do której wkłada się ofiarę. Po czasie pracy daje Krew i Dusze |
| Pomocnik | Postać (np. Kat, Spowiednik), która sama wkłada ofiary do Maszyny |
| Zwykła / rzadka ofiara | Rzadkie to Niewinni i Szczególni (czerwona poświata). Pomocnicy ich nie biorą |
| Krew, Dusze | Dwie główne waluty z ofiar |
| Piasek | Czas życia (zegar). Gdy się skończy, życie się kończy |
| Złom, Blizny i inne | Pozostałe waluty. Blizny to waluta trwała do Drzewa Blizn |
| Drzewo Blizn | Globalne drzewko perków kupowanych za Blizny między życiami. Makieta: `ScreenScarTree` |
| Pakt | Specjalny węzeł Drzewa Blizn z efektem i ceną |
| Ręka | Karty Losu gracza (max 3), pokazywane jako rewersy |
| Lada Demona | Sklep demona: ulepszenia Zsypu (Tłum / Sito) i inne zakupy |
| Zaplecze (Backroom) | Drugie pomieszczenie z obiektami dla Ocalonych i Trofeów |
| Strefa Wagi | Faza życia zmieniająca zasady (np. `HUNGRY BLOOD`, `LAST GRAINS`) |
| Danina (Tribute) | Cykliczne żądanie demona: gracz płaci Krwią albo Duszami, inaczej traci piasek (sekcja 9) |
| Lata | Miara postępu w życiu; zbierane w trakcie życia |

## 2. Założenia – ekran startowy

**Układ**
- Na ekranie są tylko tytuł i przyciski. Wszystko inne znika.
- Przyciski na środku ekranu, jeden pod drugim.
- Kolejność: `CONTINUE` (tylko gdy jest zapis), `NEW LIFE`, `SETTINGS`, `QUIT`. Bez zapisu pierwszy i wyróżniony jest `NEW LIFE`.
- `BEGIN` zmienia nazwę na `NEW LIFE`.

**Przycisk (wspólny komponent dla całej gry)**
- Żelazna tabliczka z nitami w rogach i czerwonym woskiem po lewej.
- Najechanie: tabliczka unosi się o 2 px, nity świecą, z woskowej pieczęci kapie kropla.
- Kliknięcie: tabliczka wciska się o 2 px, błysk ramki, krótki dźwięk zamka.
- Ten sam komponent trafia do Ustawień, Drzewa Blizn i Lady Demona.

**Przycisk `CONTINUE`**
- Dwie linie: na górze `CONTINUE`, pod spodem małą czcionką stan zapisu.
- Stan zapisu: które życie, postać, czas i lata. Przykład: `LIFE 7 · Watchmaker · 12:40 · 34 YEARS`.
- Bez portretu postaci. Czas bez słowa „piasek”. Lata razem ze słowem „lat” / `YEARS`.

**Tytuł**
- Na środku, wygięty w łuk wypukły do góry (pół elipsy), jak napis nad bramą.
- Czcionka gotycka / blackletter z rodziny nagłówków systemu designu, grubsza.
- Tytuł lekko „oddycha” (jasność ±5%).
- Logo w środku łuku tytułu. Projekt logo powstanie później (zadanie Z23), obecnych propozycji nie używamy.

**Tło**
- Piwnica rozmyta i przyciemniona, z czerwonym fadem od dołu.
- Kilka klepsydr powoli opada w głębi, 3 warstwy paralaksy.
- Zielone światło: poświata Dusz z Zsypu, pulsuje co ok. 4 s.

**Usunięte**
- Informacja o PEGI.
- Numer buildu (zostaje tylko na dole Ustawień).
- Przycisk Credits w menu głównym.

**Ustawienia i Credits**
- Nowy styl: te same tabliczki, suwaki jako łańcuch z ciężarkiem, przełączniki jako dźwignia.
- Zakładki: Dźwięk, Obraz, Sterowanie, Credits.
- Credits pokazują się też jako napisy końcowe po scence „NEW CIRCLE UNLOCKED”.

**Dźwięk**
- Koniec z trzeszczącym, pikselartowym dźwiękiem. Zwykłe, czyste dźwięki.
- Mniej dźwięków końca rozgrywki.
- Tykanie zegara tylko w ostatnich 30 s piasku.
- W Ustawieniach osobny suwak „Zegar” obok Muzyki i Efektów.

## 3. Założenia – Drzewo Blizn

**Układ i nawigacja**
- Drzewo jest większe niż ekran. Zostaje przeciąganie myszką, strzałki i `C` (powrót do środka).
- Minimapa znika.
- Na ekranie zostają tylko: licznik Blizn, przycisk do menu, reset drzewka.
- Znikają: tytuł i opis u góry, przyciski i podpowiedzi pomocy, licznik `PERKS n / 34`, legenda na dole.

**Wygląd i tło**
- Bazą jest makieta `ScreenScarTree`: układ promienisty od korzenia, 6 gałęzi, przerywane kręgi poziomów w tle, sektory gałęzi z rzadkim ditherem w kolorze gałęzi, Pakty na zewnętrznym kręgu.
- Tło się rusza. Przy opcji „ogranicz ruch” tło stoi.

**Połączenia – korytarze krwi**
- Zamiast przerywanych linii i szwów: korytarze. Czerwone z krwią przy odblokowanych perkach, srebrne przy nieodblokowanych.
- Po zakupie krew płynie raz (ok. 0,8 s) od kupionego perka do sąsiadów, które właśnie stały się dostępne. Potem korytarz stoi pełny z lekkim połyskiem.
- Srebrny korytarz do perka, który już można kupić, ma słabe czerwone tętno od strony kupionego perka.

**Perk**
- Okrągła ramka 2–3 px. Ikona zajmuje ok. 80% średnicy.
- Ramki perków czerwone, ramki Paktów zielone.
- Stany:
  - niedostępny: srebrna ramka, ikona przyciemniona do 40%;
  - dostępny: srebrna ramka z czerwonym tętnem;
  - kupiony: pełna czerwona ramka, ikona w pełnym kolorze (Pakt: zielona ramka).
- Pod perkiem nie ma ceny.

**Kupowanie**
- Przytrzymanie perka przez 0,6 s. W tym czasie okrągła ramka wypełnia się krwią dookoła.
- Po pełnym obrocie perk jest kupiony i krew rusza korytarzami.
- Puszczenie wcześniej anuluje zakup. Krótkie kliknięcie nic nie kupuje.
- Za mało Blizn: ramka się nie wypełnia, perk się trzęsie, licznik Blizn miga.

**Tooltip**
- Nazwa, efekt, cena w Bliznach.
- Przy niedostępnym perku: czego brakuje, np. „Najpierw: Deeper Pockets”.

## 4. Założenia – Piwnica

**Układ**
- Lewa część sięga do samego dołu ekranu.
- Szary pasek na dole znika.
- Ręka (3 rewersy) zostaje po lewej stronie, tak jak dziś.
- Dialog demona pojawia się na środku dołu ekranu, z małą ikoną demona obok dymka. Popiersia demona nie ma.
- Górna ściana: niższa, ciemniejsza cegła, bez jasnej listwy. Pierścienie wiszą w niej na łańcuchach. Jedyne światło (zielono-czerwone) jest nad Zsypem.
- Lewa i prawa część są połączone wizualnie (sekcja 5).

**Napisy i timer**
- Ikona na planszy Piwnicy z napisem typu `LEVEL 2 · 20 YEARS` znika cała: napis i grafika.
- Napis strefy na środku u góry (np. `HUNGRY BLOOD`, `LAST GRAINS`) na razie znika.
- Nad Zsypem jest sam timer do następnej fali, bez napisu `NEXT WAVE`. Wyśrodkowany nad Zsypem, czerwony.

**Fale**
- Fale się nie kumulują. Ofiary, które nie znajdą wolnego pierścienia, przepadają od razu.
- Nad Zsypem pojawia się szary licznik straconych ofiar, np. `−2`.

**Pierścienie**
- Kucie pierścieni przenosimy z Piwnicy do Lady Demona, obok ulepszeń Zsypu (Tłum / Sito).
- W Piwnicy zostaje tylko efekt: pierścień wbija się w ścianę z iskrami.
- Maszyny **nie** dodają pierścieni.

**Ofiary**
- Nad ofiarą tylko Krew i Dusze.
- Pozostałe cechy ofiary (Ciężar, grzech, szanse) zostaną usunięte z gry. **Zakres usunięcia ustalamy z autorem przed zadaniem Z09 (STOP).**
- Wycena większa o ok. 50%, na ciemnym tle. Przy zabiciu liczby wylatują do liczników w prawym panelu.
- Szczególni mają tę samą ramkę wyceny co zwykli. Czerwona poświata wokół samej ofiary zostaje.
- Nowa ikona Dusz: biały płomyk w kształcie łzy z zielonym rdzeniem i małym ogonkiem. Ikona Krwi zostaje jako kropla.
- `SIN MATCH` znika z gry całkowicie: z ofiar, z Maszyn i z wyliczeń.

**Dialogi demona**
- Dymek na środku dołu ekranu, z małą ikoną demona obok.
- Poza dialogiem na ekranie nie ma ani dymka, ani ikony.
- Demon mówi przy zdarzeniach: nowa strefa Wagi, rzadka ofiara, ostatnia minuta piasku, karta Losu. Poza nimi najwyżej raz na ok. 45 s.
- Tekst pojawia się litera po literze, 30–40 znaków na sekundę. Klik kończy tekst od razu. Dymek znika po 4 s.
- Napis `CLICK HIM` i licznik kliknięć znikają.

**Ręka**
- Ręka zostaje po lewej stronie ekranu.
- Przy pustej Ręce widać 3 rewersy z napisem `HAND 0`.
- Pustej Ręki nie da się otworzyć. Kliknięcie tylko potrząsa rewersami.

**Pomocnicy**
- Pomocnik stoi przy swojej Maszynie.
- Gdy Maszyna skończy pracę, pomocnik od razu bierze kolejną ofiarę i Maszyna rusza ponownie, bez przestoju.
- Bierze dowolną ofiarę, byle nie rzadką. Nie wybiera najlepszej.

**Maszyny**
- Paski pracy nad Maszynami niższe.
- Klik na Maszynę, potem klik na ofiarę: ofiara trafia do Maszyny.
- Podwójny klik na Maszynę otwiera nowy widok szczegółów: rozmontowanie Maszyny, montaż kryształu i statystyki, które dziś są na planszy. Statystyki znikają z planszy.

**Animacje**
- Przywrócić animacje ofiar, pomocników i Maszyn w trakcie pracy (dziś żadna nie działa).

**Kat**
- Ta sama sylwetka co ofiary, wyższy o ok. 20%.
- Skórzany fartuch i kaptur z tej samej tkaniny co worek Ciężkiego.
- Bez jaskrawych kolorów, jedyny akcent to czerwone ostrze.

**Wejście na Zaplecze**
- Drzwi w prawej ścianie Piwnicy, na wysokości posadzki, z licznikiem Ocalonych na drzwiach.
- Najechanie uchyla drzwi. Klawisz `Tab` przełącza Piwnica / Zaplecze.

## 5. Założenia – prawy panel i layout gry

**Prawy panel**
- Ta sama ceglana ściana co Piwnica. Od lewej części oddziela go tylko gruby drewniany słup z łańcuchem, bez ramki w ramce.
- Krew i Dusze na górze, duże. Pozostałe waluty niżej, w jednym rzędzie małych ikon.
- Tooltip przy każdej walucie poza Krwią i Duszami, w tym przy Piasku. Tooltip pokazuje **tylko nazwę** waluty.

**Ucięty dół ekranu (błąd w całej grze)**
- Dół ekranu jest ucięty w całej grze i psuje układ wszystkich ekranów.
- Rozdzielczości testowe: 1920×1080, 2560×1440, 1280×720, Steam Deck 1280×800; w oknie i na pełnym ekranie.

## 6. Zmiany w kanonie (zrób przed zadaniami)

| Było | Jest (10.11) | Pliki do poprawy |
| --- | --- | --- |
| Pełna posadzka: nadwyżka czeka w rynnie, nic nie przepada | Nadwyżka z fali przepada od razu, licznik `−N` nad Zsypem | mechaniki (kolejka ofiar, Zsyp), balans |
| Kat i Spowiednik biorą najlepiej pasującą zwykłą ofiarę | Pomocnik stoi przy swojej Maszynie i od razu bierze dowolną zwykłą ofiarę | mechaniki (automatyzacja) |
| `SIN MATCH +50%` przy dopasowaniu grzechu | Dopasowanie grzechu usunięte z gry | mechaniki, balans, słownik, grafika (komponenty) |
| Kucie pierścieni w Piwnicy | Kucie w Ladzie Demona | mechaniki (Zsyp, Lada), balans |
| Klik ofiary, potem klik Maszyny | Klik Maszyny, potem klik ofiary; podwójny klik = widok szczegółów Maszyny | mechaniki (gra ręczna), grafika (ekrany) |
| Drzewo Blizn: cena pod perkiem, klik = kup, minimapa, licznik `PERKS n / 34`, legenda | Cena tylko w tooltipie, przytrzymanie 0,6 s = kup, bez minimapy, licznika i legendy | perki, grafika (`ScreenScarTree`) |
| Linie w Drzewie Blizn jako blizny i szwy | Korytarze krwi: czerwone (odblokowane) / srebrne (nie) | grafika (`ScreenScarTree`) |
| Menu: `BEGIN`, PEGI, numer buildu | `NEW LIFE` / `CONTINUE` ze stanem zapisu, bez PEGI, build w Ustawieniach | grafika (ekran startowy) |
| Demon jako popiersie w Piwnicy, dymek widoczny stale | Dymek na środku dołu z małą ikoną, tylko gdy demon mówi | grafika (ekran Piwnicy) |

## 7. Plan zadań – przegląd

| ID | Zadanie | Priorytet | Zależy od |
| --- | --- | --- | --- |
| Z01 | Naprawa uciętego dołu ekranu | P0 | – |
| Z02 | Przywrócenie animacji ofiar, pomocników i Maszyn | P0 | – |
| Z03 | Pomocnik bez przestojów | P0 | – |
| Z04 | Kupowanie perków przytrzymaniem | P0 | – |
| Z05 | Nowy układ Piwnicy | P1 | Z01 |
| Z06 | Napisy Piwnicy i timer fal | P1 | Z05 |
| Z07 | Fale bez kumulacji | P1 | – |
| Z08 | Pierścienie: kucie w Ladzie Demona | P1 | Z07 |
| Z09 | Ofiary: tylko Krew i Dusze, usunięcie `SIN MATCH` i cech ofiar (STOP) | P1 | – |
| Z10 | Ręka przy 0 kartach | P1 | Z05 |
| Z11 | Dialogi demona | P1 | Z05 |
| Z12 | Klikanie Maszyn i widok szczegółów | P1 | – |
| Z13 | Drzewo Blizn: układ bez minimapy | P1 | Z04 |
| Z14 | Wejście na Zaplecze (drzwi + `Tab`) | P1 | Z05 |
| Z15 | Komponent przycisku-tabliczki | P2 | – |
| Z16 | Ekran startowy | P2 | Z15 |
| Z17 | Ustawienia i Credits | P2 | Z15 |
| Z18 | Dźwięk | P2 | Z17 |
| Z19 | Drzewo Blizn: korytarze krwi, ramki, ruchome tło | P2 | Z13 |
| Z20 | Nowa ikona Dusz | P2 | Z09 |
| Z21 | Nowy wygląd Kata | P2 | Z02 |
| Z22 | Prawy panel i tooltipy walut | P2 | Z05 |
| Z23 | Logo przy tytule | P3 | Z16 |
| Z24 | Danina | P1 | Z11, Z26 |
| Z25 | Skalowanie kosztów i liczby ofiar | P1 | Z07, Z26 |
| Z26 | Bilans czasu na liczbach | P1 | – |

## 8. Zadania – szczegóły

### P0 – błędy

#### Z01 · Naprawa uciętego dołu ekranu
- **Priorytet:** P0 · **Zależy od:** –
- **Decyzja:** dół ekranu jest ucięty w całej grze i to psuje układ wszystkich ekranów (sekcja 5).
- **Kroki:**
  - [ ] Sprawdzić rozdzielczość bazową i tryb skalowania w ustawieniach projektu.
  - [ ] Sprawdzić, czy pasek zadań albo belka okna nie zjadają wysokości w trybie okienkowym.
  - [ ] Zamienić stałą wysokość kontenera głównego na kotwice do całego ekranu.
  - [ ] Przetestować 1920×1080, 2560×1440, 1280×720, 1280×800 w oknie i na pełnym ekranie.
  - [ ] Po naprawie sprawdzić ponownie układ Piwnicy.
- **Gotowe, gdy:** w każdej z 4 rozdzielczości widać dolną krawędź każdego ekranu gry.

#### Z02 · Przywrócenie animacji
- **Priorytet:** P0 · **Zależy od:** –
- **Decyzja:** żadna animacja nie działa: ofiar, pomocników i Maszyn w trakcie pracy.
- **Kroki:**
  - [ ] Sprawdzić, czy klatki nie giną przy imporcie (ścieżki w `assets.json`).
  - [ ] Sprawdzić przełączanie stanów animacji (bezczynny, chodzi, niesie, pracuje).
  - [ ] Zrobić scenę testową z każdym sprite’em w każdym stanie.
- **Gotowe, gdy:** w scenie testowej i w Piwnicy każdy sprite animuje się w każdym stanie.

#### Z03 · Pomocnik bez przestojów
- **Priorytet:** P0 · **Zależy od:** –
- **Decyzja:** pomocnik stoi przy swojej Maszynie. Gdy Maszyna skończy, od razu bierze kolejną dowolną ofiarę, byle nie rzadką, i Maszyna rusza ponownie.
- **Kroki:**
  - [ ] Znaleźć, gdzie pomocnik się zacina (stan, który się nie kończy, albo cel, który zniknął).
  - [ ] Podłączyć koniec pracy Maszyny bezpośrednio pod wybór następnej ofiary.
  - [ ] Usunąć wybieranie najlepiej pasującej ofiary, zostawić tylko filtr „nie rzadka”.
  - [ ] Poprawić opis w mechanikach automatyzacji.
- **Gotowe, gdy:** przez 10 minut testu Maszyna z pomocnikiem nie stoi pusta, gdy na pierścieniach jest zwykła ofiara.

#### Z04 · Kupowanie perków przytrzymaniem
- **Priorytet:** P0 · **Zależy od:** –
- **Decyzja:** dziś nie da się kupić perka w drzewie. Kupuje się przytrzymaniem 0,6 s, cena tylko w tooltipie (sekcja 3).
- **Kroki:**
  - [ ] Naprawić obsługę wejścia na perku w drzewie.
  - [ ] Dodać przytrzymanie 0,6 s z wypełnianiem okrągłej ramki i anulowaniem po puszczeniu.
  - [ ] Za mało Blizn: trzęsienie perka i miganie licznika.
  - [ ] Usunąć cenę spod perka, dodać ją do tooltipa.
- **Gotowe, gdy:** przytrzymanie kupuje perk, krótkie kliknięcie nic nie kupuje.

### P1 – układ i zasady

#### Z05 · Nowy układ Piwnicy
- **Priorytet:** P1 · **Zależy od:** Z01
- **Decyzja:** pełna wysokość, bez szarego paska, Ręka po lewej, dialog demona na środku dołu z ikoną, nowa górna ściana (sekcja 4).
- **Makieta:** `project/views/ScreenCellar-v4.html` w systemie designu Borrowed Time (sekcja Ekrany) – propozycja z 13.11: pole do dołu, prawy panel jako ta sama ściana ze słupem i łańcuchem, Danina w dymku demona. Obejmuje też Z06, Z10, Z11, Z22 i Z24.
- **Kroki:**
  - [ ] Lewa część do samego dołu ekranu.
  - [ ] Usunąć szary pasek. Ręka zostaje po lewej, miejsce na dialog demona na środku dołu.
  - [ ] Usunąć popiersie demona.
  - [ ] Nowa górna ściana: niższa, ciemna cegła, pierścienie na łańcuchach, światło tylko nad Zsypem.
- **Gotowe, gdy:** Piwnica wygląda jak opis w sekcji 4 we wszystkich rozdzielczościach z Z01.

#### Z06 · Napisy Piwnicy i timer fal
- **Priorytet:** P1 · **Zależy od:** Z05
- **Decyzja:** znika ikona na planszy Piwnicy z napisem typu `LEVEL 2 · 20 YEARS` (napis i grafika) oraz napis strefy u góry. Nad Zsypem zostaje sam czerwony timer bez `NEXT WAVE`.
- **Kroki:**
  - [ ] Usunąć ikonę z napisem `LEVEL · YEARS` z planszy Piwnicy, razem z grafiką.
  - [ ] Usunąć napis strefy (`HUNGRY BLOOD`, `LAST GRAINS`).
  - [ ] Timer wyśrodkowany nad Zsypem, czerwony, bez napisu.
- **Gotowe, gdy:** na planszy Piwnicy nie ma ikony z poziomem i latami, a u góry nie ma napisu strefy.

#### Z07 · Fale bez kumulacji
- **Priorytet:** P1 · **Zależy od:** –
- **Decyzja:** ofiary, które nie znajdą wolnego pierścienia, przepadają od razu. Nad Zsypem licznik `−N`.
- **Kroki:**
  - [ ] Usunąć czekanie nadwyżki w rynnie.
  - [ ] Dodać szary licznik `−N` nad Zsypem.
  - [ ] Poprawić mechaniki Zsypu i balans (sekcja 6).
- **Gotowe, gdy:** przy pełnych pierścieniach nowa fala nie zostawia nikogo w kolejce, a licznik pokazuje stratę.

#### Z08 · Pierścienie: kucie w Ladzie Demona
- **Priorytet:** P1 · **Zależy od:** Z07
- **Decyzja:** kucie przenosimy do Lady Demona obok Tłumu i Sita. Maszyny nie dodają pierścieni.
- **Kroki:**
  - [ ] Usunąć kucie pierścieni z Piwnicy.
  - [ ] Dodać kucie w Ladzie Demona, obok Tłumu i Sita.
  - [ ] Efekt w Piwnicy: pierścień wbija się w ścianę z iskrami.
  - [ ] Sprawdzić balans pierścieni po zmianie z Z07.
- **Gotowe, gdy:** pierścienie da się kupić tylko w Ladzie Demona, a w Piwnicy zostaje sam efekt wbicia.

#### Z09 · Ofiary: tylko Krew i Dusze, usunięcie `SIN MATCH` i cech ofiar
- **Priorytet:** P1 · **Zależy od:** –
- **Decyzja:** nad ofiarą tylko Krew i Dusze, większa wycena, Szczególni z taką samą ramką. Dopasowanie grzechu usunięte z gry. Pozostałe cechy ofiary (Ciężar, grzech, szanse) też zostaną usunięte z gry.
- > **STOP przed startem:** zanim zaczniesz usuwać cechy ofiar, zapytaj autora, co dokładnie usuwamy i co zastępuje te mechaniki. Bez odpowiedzi nie ruszaj danych ofiar.
- **Kroki:**
  - [ ] Zapytać autora o zakres usunięcia cech ofiar (STOP).
  - [ ] Usunąć z wyceny wszystko poza Krwią i Duszami.
  - [ ] Wycena większa o ok. 50%, na ciemnym tle.
  - [ ] Liczby wylatują do liczników w prawym panelu przy zabiciu.
  - [ ] Szczególni: ta sama ramka wyceny, czerwona poświata wokół ofiary zostaje.
  - [ ] Usunąć `SIN MATCH` z danych, wyliczeń, Maszyn, słownika i komponentów.
  - [ ] Usunąć pozostałe cechy ofiar w zakresie ustalonym z autorem.
- **Gotowe, gdy:** w grze nie ma śladu dopasowania grzechu, a ofiara pokazuje tylko dwie liczby.

#### Z10 · Ręka przy 0 kartach
- **Priorytet:** P1 · **Zależy od:** Z05
- **Decyzja:** Ręka zostaje po lewej. 3 rewersy z `HAND 0`, pustej Ręki nie da się otworzyć, klik potrząsa rewersami.
- **Kroki:**
  - [ ] Zawsze 3 rewersy po lewej stronie ekranu.
  - [ ] Blokada otwarcia przy 0 kartach.
  - [ ] Animacja potrząśnięcia.
- **Gotowe, gdy:** klik w pustą Rękę tylko nią potrząsa.

#### Z11 · Dialogi demona
- **Priorytet:** P1 · **Zależy od:** Z05
- **Decyzja:** dymek na środku dołu ekranu z małą ikoną demona obok, bez popiersia. Pojawia się tylko przy zdarzeniach i najwyżej raz na ok. 45 s poza nimi, tekst litera po literze, bez `CLICK HIM`.
- **Kroki:**
  - [ ] Dymek na środku dołu z małą ikoną demona.
  - [ ] Usunąć popiersie demona.
  - [ ] Zdarzenia: nowa strefa Wagi, rzadka ofiara, ostatnia minuta piasku, karta Losu.
  - [ ] Tekst 30–40 znaków/s, klik kończy tekst, dymek znika po 4 s.
  - [ ] Usunąć `CLICK HIM` i licznik.
- **Gotowe, gdy:** dymek i ikona są na ekranie tylko wtedy, gdy demon mówi.

#### Z12 · Klikanie Maszyn i widok szczegółów
- **Priorytet:** P1 · **Zależy od:** –
- **Decyzja:** niższe paski pracy. Klik Maszyny, potem klik ofiary. Podwójny klik otwiera nowy widok: rozmontowanie, montaż kryształu, statystyki.
- **Kroki:**
  - [ ] Niższe paski pracy.
  - [ ] Klik Maszyny zaznacza ją, klik ofiary wkłada ofiarę.
  - [ ] Podwójny klik otwiera widok szczegółów.
  - [ ] W widoku: rozmontowanie, gniazdo kryształu, statystyki przeniesione z planszy.
  - [ ] Usunąć statystyki z planszy.
- **Uwaga:** układ widoku, działanie kryształu, zwrot przy rozmontowaniu i pauza w widoku nie są ustalone. Zapytaj autora przed implementacją tych części.
- **Gotowe, gdy:** na planszy nie ma statystyk Maszyn, a podwójny klik pokazuje je w widoku szczegółów.

#### Z13 · Drzewo Blizn: układ bez minimapy
- **Priorytet:** P1 · **Zależy od:** Z04
- **Decyzja:** drzewo większe niż ekran, przeciąganie zostaje, minimapa i zbędne napisy znikają (sekcja 3).
- **Kroki:**
  - [ ] Usunąć minimapę, legendę, podpowiedzi, tytuł z opisem i `PERKS n / 34`.
  - [ ] Zostawić licznik Blizn, menu i reset.
  - [ ] Zostawić przeciąganie, strzałki i `C`.
- **Gotowe, gdy:** na ekranie są tylko drzewo, licznik Blizn, menu i reset.

#### Z14 · Wejście na Zaplecze
- **Priorytet:** P1 · **Zależy od:** Z05
- **Decyzja:** drzwi w prawej ścianie Piwnicy z licznikiem Ocalonych, najechanie uchyla drzwi, `Tab` przełącza.
- **Kroki:**
  - [ ] Usunąć obecne wejście.
  - [ ] Dodać drzwi z licznikiem Ocalonych i animacją uchylenia.
  - [ ] `Tab` przełącza Piwnica / Zaplecze.
- **Gotowe, gdy:** na Zaplecze wchodzi się tylko przez drzwi albo `Tab`.

### P2 – styl

#### Z15 · Komponent przycisku-tabliczki
- **Priorytet:** P2 · **Zależy od:** –
- **Decyzja:** żelazna tabliczka z nitami i czerwonym woskiem, animacja najechania i kliknięcia (sekcja 2). Jeden komponent dla całej gry.
- **Kroki:**
  - [ ] Grafika tabliczki w stanach: zwykły, najechany, wciśnięty, nieaktywny.
  - [ ] Najechanie: +2 px w górę, nity świecą, kropla z pieczęci.
  - [ ] Klik: −2 px, błysk ramki, dźwięk zamka.
  - [ ] Dodać do systemu designu jako komponent.
- **Gotowe, gdy:** komponent jest w systemie designu i używa go menu główne.

#### Z16 · Ekran startowy
- **Priorytet:** P2 · **Zależy od:** Z15
- **Decyzja:** tytuł na łuku, przyciski na środku, `NEW LIFE` i `CONTINUE` ze stanem zapisu, tło z Piwnicą, bez PEGI i buildu (sekcja 2).
- **Kroki:**
  - [ ] Tytuł na łuku w czcionce blackletter, z „oddychaniem”.
  - [ ] Przyciski w kolejności `CONTINUE`, `NEW LIFE`, `SETTINGS`, `QUIT`.
  - [ ] `CONTINUE`: życie, postać, czas, lata, bez portretu.
  - [ ] Tło: rozmyta Piwnica, czerwony fad, opadające klepsydry w 3 warstwach, zielona poświata co 4 s.
  - [ ] Usunąć PEGI, numer buildu i resztę elementów.
- **Gotowe, gdy:** ekran zgadza się z sekcją 2, a `CONTINUE` pokazuje prawdziwy zapis.

#### Z17 · Ustawienia i Credits
- **Priorytet:** P2 · **Zależy od:** Z15
- **Decyzja:** Ustawienia w nowym stylu z zakładkami, Credits jako zakładka i napisy końcowe, numer buildu na dole Ustawień.
- **Kroki:**
  - [ ] Zakładki: Dźwięk, Obraz, Sterowanie, Credits.
  - [ ] Suwaki jako łańcuch z ciężarkiem, przełączniki jako dźwignia.
  - [ ] Numer buildu na dole.
  - [ ] Napisy końcowe po scence „NEW CIRCLE UNLOCKED”.
- **Gotowe, gdy:** Credits są w Ustawieniach i po zakończeniu gry, a w menu głównym nie ma ich przycisku.

#### Z18 · Dźwięk
- **Priorytet:** P2 · **Zależy od:** Z17
- **Decyzja:** zwykłe dźwięki zamiast pikselartowych, mniej dźwięków końca rozgrywki, tykanie tylko w ostatnich 30 s.
- **Kroki:**
  - [ ] Wymienić dźwięki interfejsu i Maszyn.
  - [ ] Ograniczyć dźwięki końca rozgrywki.
  - [ ] Tykanie tylko w ostatnich 30 s piasku.
  - [ ] Suwak „Zegar” w Ustawieniach.
- **Gotowe, gdy:** w grze nie ma trzeszczących dźwięków, a zegar słychać dopiero w ostatnich 30 s.

#### Z19 · Drzewo Blizn: korytarze, ramki, tło
- **Priorytet:** P2 · **Zależy od:** Z13
- **Decyzja:** korytarze krwi czerwone / srebrne z animacją przepływu, okrągłe cienkie ramki, czerwone dla perków, zielone dla Paktów, ruchome tło wg `ScreenScarTree` (sekcja 3).
- **Kroki:**
  - [ ] Korytarze zamiast szwów i przerywanych linii.
  - [ ] Przepływ krwi po zakupie (0,8 s) i tętno przy dostępnych.
  - [ ] Okrągłe ramki 2–3 px, ikona 80% średnicy, 3 stany perka.
  - [ ] Ruch tła, wyłączany przy „ogranicz ruch”.
  - [ ] Poprawić `ScreenScarTree` w systemie designu.
- **Gotowe, gdy:** drzewo w grze i makieta w systemie designu wyglądają tak samo.

#### Z20 · Nowa ikona Dusz
- **Priorytet:** P2 · **Zależy od:** Z09
- **Decyzja:** biały płomyk w kształcie łzy z zielonym rdzeniem i ogonkiem. Krew zostaje kroplą.
- **Kroki:**
  - [ ] Narysować ikonę w rozmiarach wyceny, panelu i tooltipa.
  - [ ] Podmienić we wszystkich miejscach i w systemie designu.
- **Gotowe, gdy:** stara ikona Dusz nigdzie już nie występuje.

#### Z21 · Nowy wygląd Kata
- **Priorytet:** P2 · **Zależy od:** Z02
- **Decyzja:** sylwetka ofiar, wyższy o ok. 20%, skórzany fartuch i kaptur jak worek Ciężkiego, akcent tylko na czerwonym ostrzu.
- **Kroki:**
  - [ ] Sprite we wszystkich stanach animacji z Z02.
  - [ ] Podmienić w grze i w systemie designu.
- **Gotowe, gdy:** nowy Kat animuje się w Piwnicy we wszystkich stanach.

#### Z22 · Prawy panel i tooltipy walut
- **Priorytet:** P2 · **Zależy od:** Z05
- **Decyzja:** panel jako ta sama ściana z drewnianym słupem, Krew i Dusze duże, reszta w rzędzie małych ikon. Tooltip z samą nazwą przy każdej walucie poza Krwią i Duszami, także przy Piasku.
- **Kroki:**
  - [ ] Nowe tło i słup zamiast ramki.
  - [ ] Nowy układ walut.
  - [ ] Tooltip z nazwą przy Piasku, Złomie, Bliznach i pozostałych.
- **Gotowe, gdy:** lewa i prawa część wyglądają jak jedna ściana, a każda mała waluta ma tooltip.

### P3 – później

#### Z23 · Logo przy tytule
- **Priorytet:** P3 · **Zależy od:** Z16
- **Decyzja:** logo w środku łuku tytułu. Projekt zrobimy później, od zera.
- **Kroki:**
  - [ ] Zaprojektować logo (z autorem).
  - [ ] Dodać do ekranu startowego.
  - [ ] Wersja ikony na Steam.
- **Gotowe, gdy:** logo jest na ekranie startowym i w zasobach Steam.

### P1 – dodane 13.11

#### Z24 · Danina
- **Priorytet:** P1 · **Zależy od:** Z11, Z26
- **Decyzja:** piasek leci cały czas, a co jakiś czas demon żąda Daniny w Krwi albo Duszach (sekcja 9).
- **Kroki:**
  - [ ] Rytm, zapowiedź i kwoty wg sekcji 9 (wartości z Z26).
  - [ ] Dymek demona z dwoma przyciskami zapłaty i paskiem odliczania.
  - [ ] Spłata: Lata i nastrój w górę. Brak spłaty: utrata piasku i nastrój w dół.
  - [ ] Opisać Daninę w mechanikach i dodać do słownika.
- **Gotowe, gdy:** Danina przychodzi w równych odstępach, a gracz może zapłacić Krwią, Duszami albo nie zapłacić i ponieść karę.

#### Z25 · Skalowanie kosztów i liczby ofiar
- **Priorytet:** P1 · **Zależy od:** Z07, Z26
- **Decyzja:** później w życiu więcej ofiar, droższe Maszyny i perki (sekcja 9).
- **Kroki:**
  - [ ] Liczba ofiar w fali rośnie z Latami.
  - [ ] Rosnąca cena kolejnych Maszyn tego samego tieru.
  - [ ] Wykładnicza cena perków w Drzewie Blizn.
  - [ ] Poprawić balans i ceny w danych.
- **Gotowe, gdy:** w późnej grze nie da się w kilka minut kupić wszystkich Maszyn i perków, a symulacja z Z26 to potwierdza.

#### Z26 · Bilans czasu na liczbach
- **Priorytet:** P1 · **Zależy od:** –
- **Decyzja:** przed wdrożeniem Daniny i skalowania trzeba je policzyć (sekcje 9 i 10).
- **Kroki:**
  - [ ] Rozpisać Daninę i bilans czasu dla Kręgu I przy trzech długościach życia.
  - [ ] Sprawdzić kwoty Daniny wobec dochodu Krwi i Dusz w każdej minucie.
  - [ ] Sprawdzić ceny z Z25.
  - [ ] Przedstawić autorowi decyzje z sekcji 10 z liczbami.
- > **STOP:** liczby są robocze. Autor zatwierdza je przed Z24 i Z25.
- **Gotowe, gdy:** autor zatwierdził liczby, a wynik jest w `decyzje.md` i `balans.md`.

## 9. Danina i ekonomia późnej gry (decyzje 13.11)

**Decyzje autora**
- Czas zostaje bez zmian: piasek leci cały czas.
- Danina: co jakiś czas przychodzi demon i żąda odpływu Krwi albo Dusz.
- Później w życiu ma być więcej ofiar.
- Perki i Maszyny mają być później droższe, żeby nie dało się szybko zrobić wszystkiego.

**Danina – propozycja działania (liczby robocze, zatwierdza Z26)**

| Element | Propozycja |
| --- | --- |
| Rytm | Co 90 s w Kręgu I. Odstęp skraca się o 5 s co 10 lat, najmniej 60 s |
| Zapowiedź | 10 s wcześniej dymek demona na środku dołu: `TRIBUTE IN 0:10` |
| Żądanie | Dwie opcje do wyboru: X Krwi albo Y Dusz. Dusze ok. 60% kwoty Krwi |
| Kwota | Ok. 45 s bieżącego dochodu. Każda kolejna Danina +15% |
| Czas na decyzję | 15 s, gra nie stoi, piasek leci |
| Spłata | +2 lata, nastrój demona w górę |
| Brak spłaty | Demon zabiera 0:20 piasku, nastrój w dół. Druga niespłacona z rzędu zabiera 0:40 |
| Na ekranie | Ten sam dymek co dialogi (Z11), pod nim `PAY · 60` (Krew) i `PAY · 35` (Dusze), pasek odliczania w kolorze `alarm` |

**Skalowanie późnej gry – propozycja (liczby robocze)**

| Co | Dziś | Propozycja |
| --- | --- | --- |
| Ofiary w fali | Stała liczba wg poziomu Tłumu | +1 ofiara w fali co 20 lat |
| Cena Maszyny | Stała dla tieru | Każda kolejna Maszyna tego samego tieru ×1,3 |
| Drzewo Blizn | `base_cost` + liczba wyrytych perków | `base_cost` × 1,15^n, n = liczba wyrytych perków |
| Drzewko Maszyny | 10 × 1,6^k | Bez zmian |

Więcej ofiar przy falach bez kumulacji (Z07) oznacza, że gracz bez nowych pierścieni i Maszyn traci coraz więcej ofiar.

## 10. Analiza czasu (13.11) – DO DECYZJI AUTORA

> Nie wdrażaj niczego z tej sekcji, dopóki autor nie podejmie decyzji z listy na końcu. Analiza opiera się na `balans.md` z 28–29.10.

**Wniosek:** czas jest dziś licznikiem, który da się tylko spowalniać, a nie bilansem, o który się gra.

1. **Długość runu.** Zasada „dochód piasku nigdy nie przekracza odpływu” wyklucza długie życie (w najlepszym stanie −31 s piasku na minutę). Propozycja: bilans może być dodatni w środku życia, odpływ rośnie z Latami, długość życia rośnie z metą. Cele: życia 1–3 → 3–5 min (5–10 lat); środek kampanii → 10–20 min (30–50 lat); późne → 25–35 min (70–90 lat); run „na sto lat” → 45–60 min (100+ lat). Przegrany długi run płaci Blizny proporcjonalnie do Lat.
2. **Źródła czasu.** Brakuje odnawialnego źródła budowanego przez gracza. Propozycje: limit piasku z zabójstw rosnący z tierem Maszyn (15 → 25 → 40 s/min); +0:10 za „czystą falę”; pomieszczenie na Zapleczu zamieniające nadwyżkę Krwi/Dusz w piasek; Maszyny tier I bez ceny w piasku; zwrot przy każdej cenie w piasku.
3. **Przejścia między ekranami.** Budowa to ok. 6 kliknięć i 2 przejścia po 400–700 ms. Propozycje: częste akcje jako wysuwane panele nad Piwnicą, pełny ekran tylko dla rzadkich (Stół kreślarski, Drzewo Blizn, Kajdany, Pakt); rodziny i pomieszczenia jako zakładki; klawisze 1–6 i Q/E; pełne przejście tylko przy pierwszym wejściu w życiu, potem ok. 150 ms; BUILD pamięta ostatnią rodzinę.
4. **Napięcie.** Stały odpływ to brak napięcia; piasek stoi na ekranach decyzji; po wycofaniu hazardu zniknęły skoki emocji. Główna propozycja („Raty”) = Danina z sekcji 9. Przepełnienie Zsypu kosztuje (Z07).

**Decyzje do podjęcia:**
- [ ] Czy zostaje zasada „dochód piasku nigdy nie przekracza odpływu”? (Autor 13.11: czas jest ok i leci cały czas.)
- [ ] Lista ekranów z pauzą. Propozycja: widzisz Piwnicę – piasek leci; nie widzisz – stoi.
- [ ] Czy Lata z samego upływu czasu (ok. 45% Lat) zastąpić Latami z Daniny?
- [ ] Czy częste akcje przechodzą na wysuwane panele nad Piwnicą?
