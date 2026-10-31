# Analityk – agent od balansu i symulacji całej gry

Plan roboczy, wersja 3 (28.10.2026). Agent powstaje teraz jako założenia, a narzędzie do symulacji (`tools/sim/`) zostanie napisane dopiero po MVP gry.

## 1. Rola w jednym akapicie

Analityk gra w grę setki razy bez ekranu, na prawdziwej logice gry z Godota. Sam wymyśla scenariusze („co jeśli Słój Krwi da 20% więcej?”, „czy Rzeźnik dochodzi do finału szybciej niż Pokutnik?”), uruchamia do 10 sesji naraz różnymi botami i konfiguracjami, a każdy bot dostosowuje taktykę do konfiguracji, żeby szukać najlepszej gry, a nie grać naiwnie. Wyniki pokazuje w konsoli. Pełny raport z wykresami robi tylko na prośbę. Każdą swoją propozycję zmiany sprawdza drugą symulacją, zanim ją zgłosi.

## 2. Miejsce w projekcie

**Analityk działa sam, poza orkiestracją i harnessem.** Uruchamiasz go ręcznie, kiedy chcesz:

```
claude --agent analityk
```

- Nie jest krokiem w `/orkiestracja` i Reżyser go nie wywołuje.
- Nie uruchamia się po każdej zmianie. Symulacje są wtedy, gdy o nie poprosisz.
- Obecny `balance_sim.py` w harnessie zostaje bez zmian jako szybki test Mechanika. Analityk to osobne narzędzie.

### Czym różni się od innych agentów

| Agent | Co robi | Analityk zamiast tego |
| --- | --- | --- |
| **Projektant perków** | Tworzy zawartość: perki, karty, pakty jako dane | Nic nie tworzy. Mierzy, jak zawartość działa w grze, i wskazuje martwe albo za mocne elementy |
| **Mechanik** | Pisze zasady i kod, prowadzi `balance.json` i szybki `balance_sim.py` | Nie zmienia zasad ani danych. Używa kodu gry jako silnika i testuje go na skalę |
| **Recenzent** | Sprawdza jakość pracy (kod, kontrakty) | Sprawdza, czy gra jest dobrze zbalansowana, a nie czy kod jest poprawny |
| **Badacz** | Patrzy, jak robią to inne gry | Patrzy, jak to wychodzi w naszej grze, w liczbach |

## 3. Zakres

**Analityk zna całą grę:** Klepsydrę, Maszyny, Krew i Dusze, Próby (w tym Słój Krwi i Cewka Losu), drzewo Schematów, drzewo Blizn, Lata i finał, postacie, Koperty, Pakty i Nastrój demona. Bez dodatkowych wskazówek sam wybiera, co sprawdzić.

**Możesz zawęzić temat w poleceniu**, a wtedy skupia się tylko na nim:

```
sprawdź, czy Hazardzista nie jest za mocny na wczesnych życiach
skup się na kosztach drzewa Schematów, reszty nie ruszaj
```

## 4. Co mówi aktualny stan

### Co już mamy

- **`data/balance.json`**, czyli wartości ekonomii i robocze cele (długość życia 1/5/10, skok mocy ≤ 1,8×, maks. 2 życia bez zakupu).
- **Rejestr statów i katalog efektów**: wiadomo, jakie liczby w ogóle da się zmieniać.
- **Autoload `Rng`** w planie szkieletu Godota, czyli podstawa pod powtarzalne symulacje z seedem.
- **Dokumenty z liczbami roboczymi**, które wszystkie mówią „do ustalenia w balansie”: Maszyny v3 (cel: żaden styl nie wygrywa w ponad 60% symulacji), Schematy, drzewo Blizn (Perki), Lata, Postacie.

### Czego brakuje

| System | Stan (wg rozmów, potwierdzić w `docs/STAN.md`) |
| --- | --- |
| Klepsydra, czas, pauza decyzyjna | Zaprojektowane, kod w toku |
| Maszyny (12 sztuk, rodziny, kryształy, części) | Dokument v3, plan T1–T6 |
| Krew / Dusze, Waga Grzechu, wymiana | Koncept 6b |
| Próba, Ocaleni, pomocnicy (Ruletka i zakłady – wycofane, D49 / POZA_MVP) | Zaprojektowane |
| Drzewo Schematów | Dokument + makieta |
| Drzewo Blizn (perki globalne) | Dokument + makieta |
| Lata i finał | Dokument v3 |
| Postacie (5) | Dokument |
| Koperty, Karty Losu, Pakty, Nastrój demona | Częściowo zaprojektowane |

**Wniosek:** silnik symulacji powstaje dopiero po MVP. Do tego czasu Analityk może robić tylko **analizę papierową**, czyli liczyć wprost z dokumentów i danych (np. suma kosztów drzewa Blizn względem dochodu Blizn na życie, ile żyć do zbiegu gałęzi, czy Próg Lat jest osiągalny w rozsądnym czasie).

## 5. Pętla pracy

```
(regresja, jeśli gra się zmieniła) → hipoteza → scenariusz → symulacja (do 10 sesji naraz)
   → analiza → propozycja → symulacja weryfikująca → wynik w konsoli
                                                     → raport HTML tylko na prośbę
```

1. **Regresja na start.** Analityk sprawdza, czy od ostatniej regresji zmienił się kod lub dane gry (porównuje commit i sumy kontrolne plików w `data/`). Jeśli tak, sam uruchamia zestaw regresji w szybkim trybie (punkt 7) i dopiero potem zajmuje się Twoim poleceniem. Jeśli nic się nie zmieniło, pomija ten krok.
2. **Hipoteza.** Z Twojego polecenia albo z listy kontrolnej (punkt 8), gdy nie podałeś tematu.
3. **Scenariusz.** Agent sam pisze plik scenariusza (punkt 7).
4. **Symulacja.** Do 10 sesji naraz, każda z własnym seedem.
5. **Analiza.** Porównanie z celami i poprzednimi wynikami, szukanie dominujących strategii, martwych elementów i zastojów.
6. **Propozycja.** Konkretna liczba, np. „Słój Krwi: rozkład 40/45/15 → 45/45/10”, a nie „osłabić Słój Krwi”.
7. **Weryfikacja.** Ten sam scenariusz z proponowaną zmianą. Propozycja zostaje tylko wtedy, gdy wynik się poprawia.
8. **Wynik.** Podsumowanie w konsoli, surowe dane zapisane na dysku. Prośby do innych agentów trafiają do `docs/KOLEJKA.md`, a decyzję podejmujesz Ty.

**Zasada nadrzędna:** Analityk nigdy nie zmienia danych ani kodu gry. Scenariusze nadpisują wartości tylko w pamięci symulatora.

## 6. Silnik symulacji (na później, po MVP)

### Prawdziwa logika gry w Godocie bez ekranu

Symulator uruchamia `godot --headless` z tymi samymi systemami, z których korzysta gra, tylko bez grafiki. Osobnego modelu zasad w Pythonie nie budujemy.

Dlaczego: zasady gry będą się jeszcze często zmieniać, a dane będą bardzo różne. Osobny model trzeba by przepisywać przy każdej zmianie i zawsze byłby trochę inny niż gra. Tu każda zmiana w grze od razu jest w symulacji.

### Wymagania wobec kodu gry („gotowość do symulacji”)

Silnik działa tylko wtedy, gdy gra jest od początku pisana tak:

1. **Logika oddzielona od ekranu.** Systemy (`SandClock`, `MachineSystem`, ekonomia, Lata) działają bez scen i węzłów UI. UI tylko słucha sygnałów.
2. **Stały krok czasu.** Logika liczy się w tickach niezależnych od klatek, więc symulator może przewinąć całe życie w ułamku sekundy.
3. **Powtarzalność.** Cała losowość idzie przez `Rng` z seedem, osobny strumień na system (ofiary, Próby, Alembik, Koperty). Ten sam seed daje tę samą grę.
4. **Interfejs decyzji.** Każdy wybór gracza (kup Maszynę, zabij/ocal, Próba pomóc/przeszkodzić, wybór perka, wejście w finał) to jedno wywołanie typu `GameAPI.decide(...)`. Gracz klika przez UI, bot woła to samo bezpośrednio.
5. **Lista dostępnych akcji.** `GameAPI.available_actions()` zwraca, co gracz może teraz zrobić i za ile, więc bot nie może oszukiwać.
6. **Dziennik zdarzeń.** `EventBus` może zapisywać każde zdarzenie (ofiara, zakup, śmierć, Lata, Blizny) z czasem do pliku. Z tego powstają wszystkie metryki.
7. **Nadpisywanie wartości.** Każda liczba z `balance.json`, statów i danych może być nadpisana przy starcie bez edycji plików.
8. **Stan meta z wejścia.** Postęp między życiami (Blizny, perki, odblokowane postacie) da się podać na starcie, żeby symulować np. „konto po 20 życiach” bez grania 20 żyć.

> **Do zrobienia: zaktualizować Mechanika.** Te 8 wymagań trzeba dopisać do definicji agenta `mechanik` (`.claude/agents/mechanik.md`) i do specyfikacji w `docs/mechaniki/`, zanim Mechanik zacznie pisać systemy MVP. Inaczej po MVP część gry trzeba będzie przepisać, żeby dało się ją symulować. Ten plik niczego u Mechanika nie zmienia, to tylko przypomnienie.

### Szybkość

Cel: **typowe polecenie daje wynik w kilka minut**, a nie po pół godzinie.

Skąd prędkość:
- **Bez grafiki i bez czekania na klatki.** Logika liczy kolejne ticki tak szybko, jak pozwala procesor. Kilkunastominutowe życie powinno się liczyć w ułamku sekundy do kilku sekund, zależnie od tego, jak ciężka będzie logika. Dokładne liczby zmierzymy po MVP.
- **Jeden proces Godota gra wiele sesji po kolei.** Start Godota trwa chwilę, więc nie uruchamiamy go osobno dla każdej sesji.
- **Do 10 procesów naraz.** Na komputerze z mniejszą liczbą rdzeni runner bierze tyle, ile jest rdzeni minus jeden, bo więcej procesów niż rdzeni nie przyspiesza.
- **Skróty meta.** Stan „konto po 20 życiach” podany na wejściu zamiast grania 20 żyć od zera.

Jak Analityk pilnuje czasu:
- **Przed startem szacuje czas** na podstawie pomiaru z kilku pierwszych sesji. Jeśli wychodzi ponad 10 minut, zmniejsza liczbę sesji albo pyta Cię, czy czekać.
- **Dwa tryby.** *Szybki* (domyślny, ok. 30–50 sesji na wariant, wystarcza do wykrycia dużych problemów) i *dokładny* (ok. 200+ sesji, gdy różnice są małe albo chodzi o hazard z dużym rozrzutem). Tryb dokładny tylko na prośbę.
- **Wyniki spływają na bieżąco.** Pierwsze liczby widać w konsoli, zanim skończą się wszystkie sesje.
- **Najdłuższe są kampanie** (cała gra od pierwszego życia do finału Lat). Tu Analityk zawsze podaje szacunek czasu przed startem.

## 7. Scenariusze

Plik w `sim/scenariusze/<nazwa>.yaml`. Agent pisze je sam, Ty też możesz.

```yaml
nazwa: sloj-krwi-sweep
hipoteza: "Słój Krwi przy obecnym rozkładzie jest lepszy niż Obroża z Zegarem dla każdego bota"
typ: sweep                  # sweep | ab | macierz | kampania | stres | regresja | eksploracja
nadpisania:
  machines/<id>.<pole>: [ ... ]   # id i pola z data/ i SLOWNIK.md
postacie: [skazaniec, hazardzista]
boty: [krwawy, duszny, hazardzista, optymalizator]
meta: { profil: konto-srednie }   # nowe | konto-srednie | konto-pozne | z-pliku
trudnosc: podstawowa
tryb: szybki                # szybki | dokladny
seedy: auto
zycia_na_sesje: 1           # kampania: do finału Lat albo max N żyć
metryki: [dlugosc_zycia, udzial_maszyn, lata_na_minute, wariancja_krwi]
cele: [life_5_s, max_style_share]
```

### Typy scenariuszy

| Typ | Pytanie | Przykład |
| --- | --- | --- |
| **sweep** | Jak zmienia się gra, gdy jedna liczba rośnie? | Koszt Granatu od 1 do 5 kryształów |
| **ab** | Czy zmiana pomaga? | Stary vs nowy koszt perka One More Chance |
| **macierz** | Czy wszystkie kombinacje są grywalne? | 5 postaci × 5 botów × 3 trudności |
| **kampania** | Jak wygląda cała gra od pierwszego życia do finału? | Nowe konto, gra aż do pokonania Lat |
| **stres** | Czy da się grę zepsuć? | Same Próby, sama Czarna Koperta, 0 ocaleń (wymiana walut – poza MVP, K5) |
| **regresja** | Czy coś się popsuło od ostatniego razu? | Stały zestaw scenariuszy uruchamiany samodzielnie, gdy gra się zmieniła |
| **eksploracja** | Czego nie przewidzieliśmy? | Agent losuje wartości w zakresach i szuka dziwnych wyników |

### Zestaw regresji

`sim/scenariusze/regresja/`: kilkanaście małych scenariuszy pokrywających całą grę (każda postać, każdy styl, wczesne i późne konto, jedna krótka kampania). Zawsze w trybie szybkim, cały zestaw w kilka minut. Wynik porównywany z poprzednią regresją. W konsoli pokazują się tylko różnice i nowe ostrzeżenia. Gdy dojdzie nowy system albo nowa postać, Analityk dopisuje do zestawu scenariusz, który go obejmuje.

## 8. Boty i dostosowywanie taktyki

### Profile graczy

| Bot | Jak gra |
| --- | --- |
| **krwawy** | Zabija, buduje pod Krew, Ołtarz i Rzeźnia |
| **duszny** | Ocala, buduje pod Dusze, Cele i Konfesjonał |
| **pół na pół** | Trzyma Wagę Grzechu w środku |
| **hazardzista** | Próby, Słój Krwi, Cewka Losu, Czarna Koperta, Drobny Druk – gra pod wariancję (Ruletka i zakłady wycofane, D49) |
| **chciwy** | Odkłada wejście do finału, wydaje Lata na ryzykowne rzeczy |
| **ostrożny** | Kupuje tylko to, co bezpiecznie wydłuża życie |
| **nowicjusz** | Gra sensownie, ale z błędami i opóźnieniami decyzji. Pokazuje, jak gra wygląda dla nowego gracza |
| **losowy** | Losowe legalne decyzje. Dolna granica |
| **optymalizator** | Szuka najlepszej gry dla danej konfiguracji (niżej) |

Każdy bot ma parametry (np. próg Krwi, przy którym kupuje drugą Maszynę, minimalna szansa Próby, kiedy wejść w finał).

### Jak bot dostosowuje taktykę

Dla każdej konfiguracji (postać + nadpisania + profil meta) Analityk najpierw **stroi parametry bota**: kilka rund krótkich symulacji, zachowuje najlepsze ustawienia, zmienia je lekko i powtarza (prosty algorytm ewolucyjny). Dopiero zestrojony bot gra właściwy scenariusz. Strojenie też mieści się w limicie 10 sesji naraz i w szacunku czasu.

Po co: zwykły bot pokazuje, jak grę odbierze przeciętny gracz, a zestrojony, co znajdzie gracz, który ją rozpracuje. Strategia, która po zestrojeniu wyraźnie bije resztę, to sygnał, że gracze ją znajdą i będą grać tylko nią.

### Lista kontrolna (gdy nie podasz tematu)

- **Dominująca strategia:** czy któryś styl wygrywa w ponad 60% (cel z Maszyn v3)?
- **Martwe elementy:** Maszyny, perki, schematy i postacie, których zestrojony bot nigdy nie wybiera.
- **Obowiązkowe elementy:** coś, co każdy dobry bot kupuje zawsze i najpierw.
- **Skoki mocy:** jeden zakup wydłuża życie więcej niż 1,8×.
- **Zastoje:** okresy bez żadnej sensownej decyzji, życia bez zakupu.
- **Nieskończone życie:** dochód piasku ≥ odpływ.
- **Hazard:** czy oczekiwana wartość Prób, Słoja Krwi, Cewki Losu, Czarnej Koperty i Drobnego Druku jest uczciwa i czy rozrzut nie zabija runów zbyt często.
- **Postacie:** czy każda ma swój styl, w którym jest najlepsza, i czy żadna nie jest lepsza we wszystkim.
- **Lata i finał:** ile żyć do finału, jak często bot wchodzi i wygrywa, czy debuffy demona są odczuwalne, ale nie blokują.
- **Drzewa:** po ilu życiach otwiera się mocny perk ze zbiegu gałęzi, czy schemat legendarny jest osiągalny.
- **Kryształy i części:** czy wybór „kryształ na schemat albo do Maszyny” jest prawdziwym wyborem, czy zawsze jedna odpowiedź jest oczywista.

## 9. Rozwój silnika razem z grą

Silnik nie powstaje od razu dla całej gry i gra niczego pod niego wcześniej nie buduje. **Rośnie razem z grą:** gdy w grze pojawia się nowy element, Analityk sam dopisuje do swojego silnika, jak go sprawdzać.

### Skąd wie, że coś doszło

Na starcie każdej sesji, razem z regresją, porównuje grę z zapisem w `sim/stan_silnika.json`:
- nowe lub zmienione pliki w `data/` (Maszyny, perki, schematy, postacie, karty, pakty),
- wpisy w `data/effects_catalog.json`, które zmieniły status z `planned` na `implemented`,
- nowe akcje w `GameAPI.available_actions()` i nowe zdarzenia w `EventBus`,
- nowe punkty w sekcji „Zrobione” w `docs/STAN.md`.

### Co robi z nowym elementem

1. **Czyta specyfikację** elementu (`docs/mechaniki/` i dokument projektu, np. Maszyny v3).
2. **Dopisuje wpis do Katalogu kontroli** (`sim/KATALOG.md`): co sprawdzać, którą metryką, jakim scenariuszem i przy jakim progu podnieść alarm. Punkt wyjścia to katalog niżej.
3. **Metryki:** jeśli potrzebna jest nowa, dopisuje ją do liczenia z dziennika zdarzeń. Jeśli gra nie wysyła potrzebnego zdarzenia, zgłasza to Mechanikowi w `docs/KOLEJKA.md`, a element dostaje status „nie do zmierzenia” do czasu poprawki.
4. **Boty:** nową akcję widzą same przez `available_actions()`, ale Analityk dopisuje, jak każdy profil ma z niej korzystać (np. kiedy bot krwawy kupuje nową Maszynę), i dodaje jej parametry do strojenia.
5. **Pierwszy pomiar:** sweep głównej liczby elementu i A/B z najbliższym odpowiednikiem (np. nowa Maszyna kontra Maszyna z tej samej rodziny). Wynik zapisuje jako punkt odniesienia.
6. **Regresja:** dodaje mały scenariusz z nowym elementem do `sim/scenariusze/regresja/`.
7. **Zapis:** aktualizuje `sim/stan_silnika.json` i dopisuje linijkę do `docs/balans/LOG.md`.

Elementy, które są tylko w dokumentach (status `planned`), dostają wpis w katalogu ze statusem „czeka”, bez kodu. Gdy zasady elementu się zmienią, Analityk oznacza jego kontrole jako nieaktualne i robi pierwszy pomiar od nowa, ale nie kasuje starych wyników.

Przy rozbudowie zmienia tylko `tools/sim/` i `sim/`. Gdy potrzebuje czegoś w kodzie gry, zgłasza to do kolejki.

### Katalog kontroli – wersja startowa

Progi są robocze, do potwierdzenia razem z celami balansu (decyzja 12).

| Element | Co sprawdzać | Jak | Alarm, gdy |
| --- | --- | --- | --- |
| **Klepsydra** | Długość życia, czy życie się kończy | Czas życia na kolejnych życiach, dochód piasku vs odpływ | Poza celami `life_1/5/10_s`; dochód ≥ odpływ przez ponad 60 s |
| **Każda Maszyna** | Czy jest kupowana i czy się opłaca | Udział w zakupach zestrojonego bota, przychód na Gniazdo na minutę, czas zwrotu kosztu | Udział < 5% (martwa) albo zawsze pierwszy zakup |
| **Rodziny (Wyrok, Pokuta, Próba)** | Czy żadna nie dominuje | Macierz bot × postać, udział rodziny w wygranych | Ponad 60% wygranych |
| **Kryształy (Kwarc, Granat, Onyks, Opal)** | Czy „kryształ na schemat albo do Maszyny” jest wyborem | Wartość obu opcji u zestrojonego bota | Jedna opcja wybierana w ponad 80% przypadków |
| **Części (Złom, Mechanizm)** | Czy nie blokują gry | Czas czekania na części | Bot czeka na części ponad 25% życia |
| **Krew, Dusze, wymiana** | Czy style się różnią i czy wymiana ich nie zastępuje | Proporcja walut na styl, udział wymienionych walut | Run duszny wygrywa bez ocaleń |
| **Waga Grzechu** | Czy strony mają znaczenie | Rozkład Wagi na styl, wpływ na pokoje drugiego poziomu | Wynik nie zależy od strony |
| **Próba** | Uczciwość i wartość decyzji | Szansa w UI vs w kodzie (10 000 rzutów), wartość „pomóc” vs „przeszkodzić” | Różnica szansy > 1%; jedna decyzja zawsze lepsza |
| **Hazard (Próby, Słój Krwi, Cewka Losu, Czarna Koperta, Drobny Druk; Ruletka i zakłady wycofane – D49)** | Oczekiwana wartość i ryzyko | Średni zysk, rozrzut, odsetek życia zakończonych przez hazard | Lepsza od bezpiecznej opcji w każdej konfiguracji; hazard kończy ponad 30% runów hazardzisty |
| **Szczególni Potępieni, pomocnicy** | Zabić czy ocalić | Wynik runu po każdej decyzji | Jedna decyzja lepsza w ponad 80% przypadków |
| **Drzewo Schematów** | Tempo i osiągalność | Życie lub minuta otwarcia tier II/III, osiągalność schematu legendarnego w kampanii | Legendarny nieosiągalny; zawsze ta sama gałąź |
| **Drzewo Blizn** | Krzywa progresji | Koszty vs dochód Blizn, zakupy na życie, życie otwarcia zbiegu gałęzi | Ponad 2 życia bez zakupu; skok > 1,8× |
| **Lata i finał** | Długość całej gry i ryzyko finału | Życia do finału, odsetek wejść i wygranych, wpływ debuffów demona | Do ustalenia (cele finału są otwarte) |
| **Postacie** | Czy każda ma swój styl | Macierz postać × bot | Jedna postać najlepsza we wszystkich stylach; postać bez stylu, w którym jest najlepsza |
| **Koperty i Karty Losu** | Rozkład i wartość | Rozkład rzadkości vs wagi w danych, wartość Koperty na wydaną walutę | Rozkład odbiega od wag; jedna Koperta zawsze najlepsza |
| **Pakty, Nastrój demona** | Siła wpływu | A/B z Paktem i bez, z różnym Nastrojem | Pakt bez wpływu albo obowiązkowy |
| **Poziomy trudności** | Czy trudność rośnie | Ten sam bot na każdym poziomie | Wyższy poziom nie jest trudniejszy |

## 10. Wyniki

### Zawsze: konsola i dane

- Pasek postępu dla każdego działającego scenariusza (sesje gotowe / wszystkie, szacowany czas do końca).
- Po każdym wariancie krótka tabela: mediana i rozrzut kluczowych metryk, kolorowe ostrzeżenia.
- Na końcu podsumowanie: co działa, co nie, czego dać więcej lub mniej, z liczbami po weryfikacji.
- Surowe wyniki zapisane w `sim/wyniki/<data>-<nazwa>/` (`scenariusz.yaml`, `dane.csv`, `zdarzenia.jsonl`, `podsumowanie.md`). Raport można z nich zrobić później bez ponownego liczenia.

### Tylko na prośbę: raport

Raport powstaje wyłącznie wtedy, gdy dopiszesz do polecenia **„+ stwórz raport”** (albo poprosisz o raport z wcześniejszych wyników). To uruchamia skill `raport`.

```
sprawdź koszty drzewa Schematów + stwórz raport
zrób raport z wczorajszej symulacji Słoja Krwi
```

Raport to jeden plik HTML działający bez internetu, z wykresami wbudowanymi w plik: `docs/balans/raporty/<data>-<nazwa>/raport.html`.

**Układ raportu:**
1. **Werdykt na górze:** światła przy każdym systemie (zielone – działa, żółte – do obserwacji, czerwone – do zmiany) i 3–5 zdań, co najważniejsze.
2. **Co działa dobrze.**
3. **Co działa źle,** z dowodem (wykres, liczba, seed do odtworzenia).
4. **Czego dać więcej, czego mniej:** tabela „element / teraz / propozycja / wynik po zmianie (zweryfikowany)”.
5. **Wykresy:**
   - długość życia i krzywa progresji między życiami (linie z pasmem rozrzutu),
   - Krew, Dusze, piasek i Lata w trakcie życia,
   - udział Maszyn, perków i schematów w zakupach (słupki),
   - wygrane i czas do finału według postaci × bota (mapa cieplna),
   - wyniki sweepu: metryka w zależności od wartości parametru, z zaznaczonym celem,
   - rozkład wyników hazardu (histogram).
6. **Porównanie z poprzednim raportem** na ten sam temat.
7. **Metodologia:** boty, liczba sesji, seedy i czego symulacja nie pokazuje (np. czy gra jest zabawna).

## 11. Fazy wdrożenia

| Faza | Kiedy | Co powstaje | Co Analityk już umie |
| --- | --- | --- | --- |
| **0. Teraz** | od razu | Tylko paczka agenta: definicja, skill `symulacja` (pętla pracy i rozwój silnika), skill `raport`, format scenariusza, szablon raportu, Katalog kontroli. Gra niczego pod niego nie buduje | Analiza papierowa z dokumentów i danych |
| **1. Silnik** | po MVP | Runner Godota bez ekranu na `GameAPI`, do 10 procesów naraz, dziennik zdarzeń, zestaw regresji. Potem silnik rośnie sam z każdym nowym elementem gry (punkt 9) | Scenariusze, boty, regresja, konsola, raport |
| **2. Optymalizacja** | po MVP, gdy silnik działa | Strojenie botów, kampanie do finału, scenariusze eksploracyjne | Szuka dominujących strategii i sam generuje hipotezy |
| **3. Kalibracja z ludźmi** | po pierwszych playtestach | Dziennik zdarzeń z Twojej gry porównany z botami | Wie, który bot gra jak prawdziwy gracz, i waży wyniki pod niego |

## 12. Pliki i własność

| Ścieżka | Właściciel |
| --- | --- |
| `.claude/agents/analityk.md`, `.claude/skills/symulacja/`, `.claude/skills/raport/` | Reżyser (za Twoją zgodą) |
| `tools/sim/` (uruchamianie scenariuszy, metryki, generator raportów), boty strategii `scripts/sim/bots/bot_*.gd` od M2 (D50) | Analityk |
| `scripts/sim/headless_runner.gd`, `sim_session.gd`, `bot_base.gd`, `bot_random.gd` (D50) | Mechanik |
| `sim/scenariusze/`, `sim/profile_meta/`, `sim/wyniki/` | Analityk |
| `docs/balans/raporty/`, `docs/balans/LOG.md` (wpisy z symulacji) | Analityk |
| `data/balance.json`, staty, `GameAPI`, `balance_sim.py` | Mechanik (Analityk tylko czyta i zgłasza) |
| Dane perków, schematów, Maszyn | Projektant perków / Mechanik (Analityk tylko czyta i zgłasza) |

**Model:** Opus z wysokim `effort`, bo praca to głównie wnioskowanie z danych. Sama symulacja to kod gry i nie zużywa tokenów. Agent czyta tylko podsumowania, nie surowe dzienniki.

## 13. Decyzje

| # | Temat | Decyzja |
| --- | --- | --- |
| 1 | Nazwa | Analityk |
| 2 | Uruchamianie | Osobno (`claude --agent analityk`), poza orkiestracją i harnessem, tylko na Twoje polecenie |
| 3 | Symulacje po zmianach | Nie po każdej zmianie. Tylko regresja, którą Analityk sam uruchamia na starcie sesji, gdy gra się zmieniła |
| 4 | Silnik | Prawdziwa logika Godota bez ekranu. Bez osobnego modelu w Pythonie |
| 5 | Kiedy budujemy silnik | Po MVP |
| 6 | Równoległość | Maks. 10 sesji naraz |
| 7 | Szybkość | Wynik w kilka minut, tryb szybki domyślnie, szacunek czasu przed dłuższymi przebiegami |
| 8 | Zakres | Cała gra. Temat można zawęzić w poleceniu |
| 9 | Raport | Tylko na prośbę: „+ stwórz raport” uruchamia skill `raport`. Domyślnie konsola i dane |
| 10 | Mechanik | Wymagania „gotowości do symulacji” trzeba dopisać do Mechanika (osobno, punkt 6) |
| 11 | Rozwój silnika | Analityk sam dopisuje kontrole, metryki, zachowanie botów i regresję dla każdego nowego elementu gry (punkt 9) |
| 12 | Cele balansu dla nowych mechanik | Otwarte: długość życia przy Maszynach, liczba żyć do finału, maks. udział jednego stylu (60%?), szansa wygrania finału |
