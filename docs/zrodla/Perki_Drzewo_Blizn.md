# Perki globalne – Drzewo Blizn

Perki kupowane za **Blizny**. Stan: **koncept po decyzjach z 27.10.2026** (tabela na końcu). Są dwa ekrany, oba w grupie **Ekrany**, w HD 1920×1080 i z napisami po angielsku:

- `ScreenLifeSummary` – koniec życia: skąd przyszły Blizny,
- `ScreenScarTree` – Drzewo Blizn: wydawanie Blizn. Ekran otwiera się z podsumowania albo z menu.

Opiera się na „Maszynach v3” (rodziny Wyrok / Pokuta / Próba, Złom i Mechanizm, 4 kryształy, 4 Gniazda na start) i na sekcji **Schematy** (gałąź Kreślarz daje start drzewka schematów).

## 1. Zasady w skrócie

| Zasada | Ustalenie |
| --- | --- |
| Waluta | **Tylko Blizny.** Między życiami nie wydaje się niczego innego. |
| Trwałość | Wyryty perk zostaje **na zawsze**: działa w każdej kolejnej grze, nie tylko w następnej. |
| Reset | **Reset całego drzewa** (nie pojedynczej gałęzi): wszystkie Blizny wydane na perki wracają, a gracz układa drzewo od nowa. Reset jest **zawsze darmowy** – gracz po prostu zmienia założenie, z jakim będzie grał. |
| Rosnąca cena | Każdy wyryty perk podnosi cenę kolejnych o **+1 Bliznę**. Tooltip pokazuje rozbicie: „16 base + 10 carved”. Reset zeruje dopłatę. |
| Kierunek | Gałąź to ścieżka: następny węzeł otwiera się po wyryciu poprzedniego. **Nie trzeba kończyć jednej gałęzi przed następną** – można rozwijać dwie (i więcej) naraz, np. żeby dojść do zbiegu, który wymaga perka z obu. |
| Zbieg | Węzeł między dwiema sąsiednimi gałęziami. Wymaga mocnego perka (III) obu. Jest ich 6 (gałęzie tworzą krąg). |
| Pakt | Wymaga końca (IV) **trzech** sąsiednich gałęzi. Ma stałą **cenę** (wadę), która działa zawsze. Są 3 Pakty. |
| Trudność | Od **5. poziomu trudności** przed każdym życiem wybiera się **jeden aktywny Pakt**. Pozostałe nie działają, ich ceny też nie. Poniżej działają wszystkie wyryte Pakty. |
| Druga Szansa | Najdalszy węzeł drzewa: Ostatnia Szansa 2 razy na grę zamiast 1. Wymaga **dowolnych 2 Paktów**. |
| Odczyt | Po najechaniu na węzeł pojawia się tooltip: efekt, cena Paktu, wymagania do odhaczenia, koszt z rozbiciem, saldo i stan. Klik wyrywa perk. Wszystkie liczby są widoczne przed zakupem. |
| Blizny w grze | Blizny zdobywa się też w trakcie życia. Gra pokazuje je wtedy tylko krótkim „+1” przy zdarzeniu – **bez licznika w HUD**. Pełne rozliczenie jest na ekranie podsumowania. |

## 2. Ekran podsumowania (`ScreenLifeSummary`)

- **Tło:** czerwone (`blood`), z brzegami przyciemnionymi ditherem `scab` i `ink`. Przez ekran **lecą w górę i koziołkują klepsydry** w trzech warstwach:
  - daleko: sylwetki `scab`;
  - środek: czarne;
  - blisko: kolorowe, w skali ×2.

  Między nimi unoszą się ziarna piasku (`flesh`, `bone-shade`). Animacja ma 12 klatek na sekundę i obraca klepsydry skokami o 90° (bez obracania bitmapy). Przy „ogranicz ruch” tło stoi.
- **Karta na środku** (1424×880, `void-2`, podwójna ramka `scab`/`ink`), układ w siatce:
  - **góra:** `LIFE n · ENDED`, tytuł „THE SAND RAN OUT” (64 px, `alarm` z cieniem `scab`), po prawej tablica `TIME SURVIVED 12:40`;
  - **lewa kolumna:** demon i jego kwestia;
  - **środkowa kolumna:** „Where the scars came from”, czyli lista źródeł Blizn z ikoną, opisem wyliczenia i wartością. Źródła to: przeżyte minuty, premie, wygrane Próby, podjęte ryzyko i **Blizny znalezione w piwnicy** (suma krótkich „+1” z całego życia). Na dole suma w `alarm`;
  - **prawa kolumna:** duży wynik `+86` i saldo `SCARS 34 > 120` w ramce `scab`, pod nim 4 kafelki: zabici (`blood`), ocaleni (`grace`), Ocalali (`grace-dark`), Maszyny (`ash-light`);
  - **dół:** przyciski `SCAR TREE · 120 to spend` (drugorzędny) i `BEGIN LIFE n` (główny).
- **Usunięte z tego ekranu:** pasek Lat i Ostatnia Szansa. Lata są na pasku wyboru postaci.
- **Liczby:** za jedno życie może być **dużo więcej Blizn** niż wcześniej (na makiecie +86). Dobry run ma pozwolić kupić kilka perków naraz.

## 3. Ekran Drzewa Blizn (`ScreenScarTree`)

- **Pełny ekran, mapa do przeciągania.** Drzewo jest większe niż ekran (świat 720×700 pikseli grafiki, ×3 = 2160×2100), ale węzły leżą bliżej siebie niż w pierwszej wersji. Gracz porusza się po nim:
  - przeciągając myszą,
  - strzałkami,
  - klawiszem `C` (powrót do środka),
  - klikając w minimapę.
- **Układ promienisty, jak drzewka w grach:** w środku korzeń (Pierwsza Blizna), 6 gałęzi rozchodzi się na wszystkie strony. Linie biegną **ukośnie i po łukach**, a węzły leżą lekko poza osią gałęzi, więc drzewo nie wygląda jak siatka. W tle są przerywane kręgi poziomów, a na zewnątrz tarcza zegara (60 kresek, co piąta dłuższa) w `wall-seam`/`panel`; za nią skóra ciemnieje ditherem do `ink`.
- **Bez legendy i bez nazw gałęzi.** Gracz poznaje kierunek po samej mapie:
  - pod każdą gałęzią leży duży, wyblakły znak narysowany przerywaną linią w ciemnym odcieniu koloru gałęzi: klepsydra (Klepsydra, góra), zębatka (Maszyny), pióro i kałamarz (Kreślarz), maska (Ofiary, dół), kaptur z aureolą (Pomocnicy), kość do gry (Hazard);
  - szwy wyrytych ran mają kolor gałęzi;
  - ikony perków mówią, czego dotyczą.

  Nazwy pokazuje tylko tooltip. Na mapie zostały jedynie ceny pod otwartymi węzłami oraz nazwy 3 Paktów i Drugiej Szansy (cele widoczne z daleka).
- **Zewnętrzny krąg:** 3 Pakty leżą na przedłużeniu gałęzi Maszyny, Ofiary i Hazard. Łączy je łuk blizny, a na szczycie, nad Klepsydrą, leży **Druga Szansa**.
- **Górny pasek:** `< MENU`, tytuł i opis, licznik `PERKS n / 34`, saldo Blizn (ramka `scab`) i `RESET TREE`.
- **Reset:** okno w ekranie (bez okna przeglądarki) z liczbą perków i zwrotem, np. `10 perks · refund +114`. Przyciski: `KEEP` i `RESET ALL`.
- **Na dole:** podpowiedzi (przeciągnij, klik, `C`) i minimapa z ramką aktualnego widoku. Legendy nie ma.
- **Łączenie ścieżek:** gdy dwie gałęzie dojdą do zbiegu, obie rany wchodzą w romb z dwóch stron, a wyryty romb ma pierścień w dwóch kolorach (lewa połowa – jedna gałąź, prawa – druga). Pakt łączy w ten sam sposób trzy rany. Na makiecie od startu wyryty jest zbieg Clockwork Heart (Klepsydra + Maszyny).
- **Wyrycie na żywo:** po kliknięciu rana dorasta od poprzedniego węzła do nowego (ok. 0,5 s), węzeł błyska obwódką `bone` i jego ikona nabiera pełnego koloru. Przy „ogranicz ruch” zmienia się tylko stan.
- **Tooltip (520 px), dla każdego węzła – także zablokowanego:**
  - **pasek u góry** w kolorach gałęzi węzła (zbieg 2 kolory, Pakt 3);
  - **ikona** ×3;
  - **nazwa** 32 px;
  - **rodzaj i poziom** (np. `tier III · strong`, `junction · two paths meet`) – bez nazwy gałęzi;
  - **efekt** jasnym `bone` (22 px, interlinia 30);
  - **cena Paktu** w ramce `scab` oraz informacja o jednym aktywnym Pakcie od 5. poziomu trudności;
  - **wymagania** z kwadracikami do odhaczenia;
  - **koszt** 32 px z rozbiciem i saldem;
  - **pełnoszerokościowy pasek akcji:** `CLICK TO CARVE`, `NEED n MORE SCARS`, `CARVED · YOURS FOREVER` albo informacja, czego brakuje.

  Tooltip zawsze mieści się w ekranie, znika po zjechaniu z węzła i przy przeciąganiu.

## 4. Gałęzie i perki (robocze)

Treść zostaje robocza – dopracujemy ją przy balansie. Koszt w tabelach to **cena bazowa**; w grze dochodzi +1 za każdy wyryty perk.

### Klepsydra (Hourglass) – czas · kolor `flesh`

| Poz. | Perk | Efekt | Blizny |
| --- | --- | --- | --- |
| I | Sand Reserve | Każde życie zaczyna się z +0:30 piasku | 4 |
| II | Slow Grains | Piasek sypie się 5% wolniej | 8 |
| III ★ | Borrowed Minute | Raz na życie: gdy piasek dojdzie do 0:00, dostajesz jeszcze minutę | 16 |
| IV | Deep Reserve | +1:00 piasku na start (sumuje się z Sand Reserve) | 24 |

### Maszyny (Machines) – budowa · kolor `ash-light`

| Poz. | Perk | Efekt | Blizny |
| --- | --- | --- | --- |
| I | Fifth Slot | 5 Gniazd na start zamiast 4 | 5 |
| II | Scrap Stash | 6 Złomu na start | 9 |
| III ★ | Quartz Seed | 1 Kwarc na start. Tylko do Maszyn, nigdy do schematów | 16 |
| IV | Careful Hands | Rozbiórka zwraca 75% części zamiast 50% | 24 |

### Kreślarz (Draftsman) – schematy · kolor `bone-shade`

| Poz. | Perk | Efekt | Blizny |
| --- | --- | --- | --- |
| I | Kept Sketch | 1 schemat tier I wybranej rodziny jest wykreślony na start | 5 |
| II | Torn Corner | 1 strzęp schematu rodziny, którą grałeś najdłużej w poprzednim życiu | 9 |
| III ★ | Remembered Drawing | Tier II wybranej rodziny odkryty na start (wykreślić trzeba samemu) | 16 |
| IV | Cheaper Ink | −15% Krwi i Dusz przy wykreślaniu | 22 |

### Ofiary (Victims) – kto wchodzi do piwnicy · kolor `blood`

| Poz. | Perk | Efekt | Blizny |
| --- | --- | --- | --- |
| I | Longer Queue | +1 ofiara czeka pod drzwiami | 4 |
| II | Sin Revealed | Widzisz grzech ofiary, zanim wybierzesz Maszynę | 9 |
| III ★ | Richer Damned | Ofiary w masce i w worku dają +20% łupu | 16 |
| IV | Open Door | Ofiary przychodzą 15% szybciej | 24 |

### Pomocnicy (Helpers) – Kat i Spowiednik · kolor `grace`

| Poz. | Perk | Efekt | Blizny |
| --- | --- | --- | --- |
| I | Quick Conversion | Nawrócenie Ocalałego kosztuje 20% mniej piasku | 5 |
| II | Steady Hand | Kat i Spowiednik pracują 10% szybciej | 9 |
| III ★ | One Stays | Jeden wybrany pomocnik przechodzi z tobą do następnego życia | 38 |
| IV | Third Hand | +1 pomocnik naraz | 26 |

### Hazard (Gamble) – Koperty i Próby · kolor `bone`

| Poz. | Perk | Efekt | Blizny |
| --- | --- | --- | --- |
| I | Cheap Envelopes | Koperty kosztują 10% mniej Krwi | 4 |
| II | Loaded Help | Pomoc w Próbie kosztuje 25% mniej piasku | 9 |
| III ★ | Free Reroll | 1 darmowe przelosowanie Koperty na życie | 16 |
| IV | Wax Seal | Pierwsza Czarna Koperta w życiu nie może przekląć | 24 |

### Zbiegi – dwie sąsiednie gałęzie (wymagają III obu)

| Zbieg | Gałęzie | Efekt | Blizny |
| --- | --- | --- | --- |
| Clockwork Heart | Klepsydra + Maszyny | Każda zbudowana Maszyna oddaje 0:10 piasku | 28 |
| Master's Workshop | Maszyny + Kreślarz | Złomowisko wykreślone od startu; budowle Warsztatu −30% | 28 |
| Chapel Key | Kreślarz + Ofiary | Otwiera Pokój Ofiary: część siebie za piasek, rana zostaje do śmierci | 30 |
| Mercy Ledger | Ofiary + Pomocnicy | Ocaleni: +10 pkt szansy na Ocalałego | 28 |
| Demon's Wager | Pomocnicy + Hazard | Zakłady „zabić czy ocalić” płacą ×1,5 | 28 |
| **Double or Nothing** (nowy) | Hazard + Klepsydra | Raz na życie postaw do 1:00 piasku na Próbę: wygrana podwaja, przegrana zabiera | 28 |

### Pakty – trzy gałęzie (wymagają IV wszystkich trzech)

| Pakt | Gałęzie | Efekt | Cena (zawsze) | Blizny |
| --- | --- | --- | --- | --- |
| **Pact of Hours** | Klepsydra + Maszyny + Kreślarz | Pierwsze zabójstwo każdej Maszyny zatrzymuje piasek na 15 s. Cykle Maszyn −15% | Każde życie zaczyna się z 1:00 piasku mniej | 60 |
| **Pact of Flesh** (nowy) | Kreślarz + Ofiary + Pomocnicy | Każde zabójstwo daje też 1 Duszę, każde ocalenie 1 Krew. Ofiary przychodzą 25% szybciej | Piasek sypie się 10% szybciej | 60 |
| **Pact of the Flock** | Pomocnicy + Hazard + Klepsydra | Każde życie zaczyna się z nawróconym pomocnikiem (Kat albo Spowiednik). Szansa na Ocalałego ×1,5 | Koperty +25% Krwi, 1 ofiara mniej w kolejce | 60 |

Gałęzie tworzą krąg, więc każdy Pakt bierze 3 sąsiednie. Klepsydra, Kreślarz i Pomocnicy liczą się do dwóch Paktów, a Maszyny, Ofiary i Hazard – do jednego.

### Szczyt drzewa

| Perk | Wymaga | Efekt | Blizny |
| --- | --- | --- | --- |
| **One More Chance** | Dowolne 2 Pakty | Ostatnia Szansa 2 razy na grę zamiast 1 | 80 |

### Suma

- 34 perki: 24 w gałęziach, 6 zbiegów, 3 Pakty, Druga Szansa.
- Ceny bazowe: 342 + 170 + 180 + 80 = **772 Blizny**. Z dopłatą +1 za każdy perk: +561, razem **ok. 1333**.
- Przy ok. 80–90 Bliznach za dobre życie to ok. 15–17 żyć. Tempo ustalimy przy balansie.

## 5. Kolory – cała paleta

Ekran Drzewa Blizn używa wszystkich tokenów, także zieleni łaski. Zieleń dalej znaczy jedno: **łaska / Spowiednik / ocalenie**.

| Token | Gdzie |
| --- | --- |
| `void`, `void-2`, `pause-stripe` | Skóra tła i jej ziarno, wnętrza węzłów, panele |
| `wall-seam` | Kręgi poziomów, tarcza zegara, stare zagojone blizny, wnętrza znaków kierunku |
| `panel` | Obrysy zablokowanych węzłów, linie zablokowane (kreski), minimapa, kreski tarczy zegara, znak Hazardu |
| `ash-light` | Gałąź Maszyny, znak Maszyn w tle |
| `bone` | Gałąź Hazard, obrys otwartego węzła, narożniki wybranego, tekst |
| `bone-shade` | Gałąź Kreślarz, tekst drugorzędny |
| `flesh` / `flesh-dark` | Gałąź Klepsydra (piasek) / szew otwartej linii, sektor Klepsydry |
| `blood` / `scab` | Gałąź Ofiary; wyryta linia (rana `scab` z rdzeniem `blood`), pierścień wyrytego węzła |
| `alarm` | Pakty i Druga Szansa (kolce, ikony), brak Blizn na cenie, tytuł podsumowania |
| `grace` / `grace-dark` | Gałąź Pomocnicy: szwy, pierścień, ikony (płomyk, aureola), sektor tła; kafelek „ocaleni” |
| `ink` | Krawędzie i twarde cienie |
| `bulb-glow` | Poświata pod węzłem, na który najechano |
| przezroczystość ikon | Ikony niewyrytych perków (60% / 28%) – wyjątek od zasady |

## 6. Wygląd węzłów i linii

- **Kształt mówi, czym jest węzeł:**
  - koło – perk,
  - ośmiokąt – mocny perk (III),
  - romb – zbieg (z kropkowaną obwódką w kolorach obu gałęzi),
  - duży ośmiokąt z 8 kolcami i kropkowaną obwódką `scab` – Pakt,
  - mniejszy ośmiokąt z kolcami – Druga Szansa.
- **Stany:**
  - wyryty – pierścień `blood` + pierścień w kolorze gałęzi, wnętrze `void-2`;
  - otwarty – obrys `bone`, kropki w kolorze gałęzi, pod nazwą pigułka z ceną;
  - za mało Blizn – obrys `flesh-dark`, cena `alarm`;
  - zablokowany – obrys `panel`.

  **Ikony niewyrytych perków są przygaszone przezroczystością:** wyryty 100%, otwarty i za mało Blizn 60%, zablokowany 28%, zablokowany Pakt i Druga Szansa 50%. To wyjątek od zasady „bez przezroczystości” (decyzja z 28.10.2026). Tooltip działa dla każdego węzła.
- **Linie = blizny:**
  - wyryta – rana `scab` z rdzeniem `blood`, blikiem `alarm` i obrysem `ink`, zszyta krzyżykami w **kolorze gałęzi** (np. zielone szwy u Pomocników);
  - otwarta – szew `flesh-dark` z poprzecznymi szwami;
  - zablokowana – kreski `panel`.
- **Ikony (wersja 2):** 41 ikon **24×24** w palecie systemu: 34 perki, korzeń i 6 znaków kierunku (te ostatnie tylko jako tło mapy).
  - Rysowane kształtami (elipsy, wielokąty, łuki) z automatycznym światłem z lewej-góry i cieniem z prawej-dołu według ramp palety (np. `flesh` → blik `bone-shade`, cień `flesh-dark`).
  - Obrys 1 px `void` jest dokładany automatycznie.
  - Na drzewie ikony mają gęstszy piksel niż świat: ×2 (52 px), w tooltipie ×3.
  - Źródło to `ICON24` w makiecie. Docelowe ikony może dopracować grafik.
- **Animacje:**
  - wyrycie – rana dorasta do węzła i węzeł błyska (jest w makiecie); w grze dojdzie ostrze prowadzące cięcie;
  - reset (do zrobienia) – szwy pękają, a Blizny wracają do licznika.

  Przy „ogranicz ruch” zmienia się tylko stan.
- **Krew ograniczona:** wyryta linia bez `blood` – sam szew na `scab`. Kształty zostają.

## 7. Dane w grze (Godot)

- `data/perks/<id>.tres` zawiera:
  - `id`, `branch` (`hourglass`, `machines`, `draftsman`, `victims`, `helpers`, `gamble`, `junction`, `pact`, `capstone`),
  - `base_cost`, `requires: Array[StringName]`, `requires_any: int` (Druga Szansa = 2),
  - `effect`, `price` (Pakty), `icon`, pozycja w drzewie (kąt, promień, przesunięcie).
- `Meta.perks_owned` i `Meta.perks_paid` (ile zapłacono za każdy perk – do zwrotu przy resecie) w `user://save.json`.
- Cena = `base_cost + perks_owned.size()`. Reset: `scars += sum(perks_paid)`, oba słowniki puste.
- Blizny w trakcie życia: zdarzenie `scar_found(amount, source)` → krótki „+1” nad miejscem zdarzenia, suma trafia do rozliczenia jako „Found in the cellar”.

## 8. Decyzje (27.10.2026)

| # | Pytanie | Decyzja |
| --- | --- | --- |
| 1 | Jeden ekran czy dwa? | Dwa: podsumowanie (czerwone tło, latające klepsydry) i Drzewo Blizn na pełny ekran, dostępne także z menu. |
| 2 | Reset | Całe drzewo naraz, pełny zwrot Blizn. |
| 3 | Trwałość | Perki zostają na zawsze. |
| 4 | Rozmiar drzewa | Nie musi mieścić się na ekranie – przeciąganie mapy. Linie nie tylko poziomo i pionowo. |
| 5 | Ile Blizn za grę | Dużo więcej niż wcześniej – dobry run kupuje kilka perków. |
| 6 | Treść perków | Robocza, do balansu. |
| 7 | Wygląd | Na razie taki; dopracujemy przy lepszej szacie graficznej. |
| 8 | Blizny w trakcie gry | Tak, ale bez licznika w HUD – tylko krótki „+1”. |
| 9 | Ukryte Pakty (E) | Odrzucone – gracz musi wiedzieć, po co idzie. |
| 10 | Rosnąca cena (F) | Tak (+1 za każdy wyryty perk). |
| 11 | Jeden aktywny Pakt (A) | Od 5. poziomu trudności. |
| 12 | Perki postaci (D) | Odrzucone. |
| 13 | Gałęzie | Zostaje 6. |
| 14 | Pakty | 3. |
| 15 | Ceny Paktów | Wystarczająco bolesne. |
| 16 | Ostatnia Szansa | 1 na grę; Druga Szansa (+1) głęboko w drzewie – wymagają 2 Paktów. |
| 17 | Ikony | 41 ikon – może tak zostać. |
| 18 | Kolory | Cała paleta, także zieleń łaski (gałąź Pomocnicy). |
| 19 | Gdzie i od kiedy jeden aktywny Pakt | Od 5. poziomu trudności; wybór przed każdym życiem (miejsce w interfejsie – pas `FREE SPACE · TBD` na ekranie wyboru postaci, do zaprojektowania). |
| 20 | Koszt resetu | Nigdy nie kosztuje – gracz zmienia założenie, z jakim gra. |
| 21 | Źródła Blizn w trakcie życia | Na razie nie ustalamy. |
| 22 | Balans (ceny, tempo, treść perków) | Później. |
| 23 | Kierunek | Gałęzie można rozwijać równolegle – nie trzeba kończyć jednej, żeby zacząć drugą. |
| 24 | Ostatnia Szansa z perka | 2 razy na grę zamiast 1 (perk One More Chance, wcześniej Two More Chances ×3). |
| 25 | Mapa | Bez legendy i bez nazw gałęzi – kierunek pokazują znaki w tle, kolory szwów i ikony. Węzły bliżej siebie. |
| 26 | Ikony | Nowe, dokładniejsze ikony 24×24; niewyryte przygaszone przezroczystością, tooltip dla każdego węzła. |
| 27 | Łączenie ścieżek | Pokazane na mapie (wyryty zbieg w dwóch kolorach) i w animacji wyrycia. |

### Otwarte

- [ ] Źródła Blizn w trakcie życia – odłożone.
- [ ] Balans – odłożony.
