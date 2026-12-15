# B4 – Interakcje symboli na planszy i zdarzenia w rundzie → symbole i zdarzenia dla Bębna Zsypu

Badacz, 2026-12-15. Materiał do koncepcji roboczej „Bęben Zsypu” (`KONCEPCJA.md`, niezatwierdzona). Nie dubluję B1 (combo, kolejność liczenia, 22 combo) ani B3 (postacie) – odwołuję się do nich numerami. Liczby z innych gier to punkt odniesienia (stroi Analityk). Fakty mają źródło w §8; „Wniosek:” = moja interpretacja. Czego nie potwierdziłem, piszę wprost.

Zakres źródeł (12 stron WebFetch, 2 nieudane – Steam 429): LBAL (gamepretty – przybliżone wartości; poradnik Steam 2404409704 nie wczytał się), Backpack Hero (wiki Armor + devlog Balance Update), CloverPit (wiki: The_Telephone, Slot_Machine), Balatro (wiki: Tags, Blinds), Slot & Dungeons (Steam), Wikipedia Slot_machine, Harrigan 2008 (abstrakt), prawdziwe sloty Hold & Win (fragmenty pokernews/olbg/ccn). Z pamięci wcześniejszych badań: Spinny Dungeon, Slotbound, Runeborn, badanie juice 08.12.

---

## 0. Pytanie i dlaczego to ważne

Koncepcja ma bęben 3×3, worek bez zwracania, linie = Maszyny, hold/Ułaskawienie/Próbę i cztery symbole specjalne (Niewinny, Naznaczony, Kat, Demon). B1 dał combo, B3 postacie. Brakuje trzeciej warstwy, która w LBAL i CloverPit robi „co się stanie na tej planszy?”: **symbole, które działają na sąsiadów i żyją między spinami**, oraz **zdarzenia w rundzie**, które przerywają rytm „stawka–spin–wypłata”. Bez tego 6 spinów rundy to sześć identycznych losowań; z tym każdy spin zostawia ślad na następnym (licznik, zaraza, ucieczka, boss z HP). Drugie pytanie: jak to pokazać, żeby nie złamać F9 (szanse liczbą), nie wpaść w „zatłoczony bęben” (skarga na Slots & Daggers, B1 §6) i nie zrobić fałszywych prawie‑trafień.

---

## 1. Jak robią to inne gry (fakty)

| Gra / mechanika | Rozwiązanie | Co działa | Co nie działa | Źródło |
|---|---|---|---|---|
| **Luck be a Landlord** – sąsiedztwo bez kontroli pozycji | Plansza 4×5, symbole losowane na pola; efekty „adjacent”: Sun (3) ×flowers, Moon (3) wzmacnia Wolf/Owl/Rabbit, Bee/Beastmaster/Chef/Witch (1–2 na siebie + mnożnik sąsiadom), Wildcard = najwyższy sąsiad, Void Creature płaci za puste pola sąsiednie, Bronze/Silver Arrow celują w ~1,33 symbolu średnio (Silver ×3), Mrs. Fruit (3) zjada sąsiednie owoce i rośnie; Clear Sky robi z Sun/Moon efekt „cała plansza”; Protractor podbija synergie | Symbol = mały opis, który „rozmawia” z 1–2 rodzinami; zjadanie sąsiada = widoczna zmiana puli | Gracz nie ustawia symboli → sąsiedztwo to loteria; tier listy nagradzają właśnie przedmioty, które sąsiedztwo **kasują** (Clear Sky „all symbols on the board”) | gamepretty symbol guide; B1 §1 T1/T4 |
| **LBAL** – symbole żyjące między spinami | Zegary: Spirit (znika po 4 spinach), Golem (po 5 → 5 Ore), Coal → Diamond (5) po długim czasie (Time Machine przyspiesza), Matryoshka 0 → 2 → 3 → 4; wzrost: Egg 10 % → Chick 10 % → Chicken (2, znosi jajka), Owl +1 co 3 spiny (~1,3/spin), Pear rośnie na stałe; cykle: Snail 5 co 4 spiny, Turtle/Sloth ~1,3–1,5/spin, Crow/Magpie ujemne co turę z wypłatą co 4; akumulator: Thief −1/spin, przy zniszczeniu oddaje wielokrotność (poradnik: ×4); losowe: Hex of Thievery (~3 średnio, „może zakończyć run po trzech −3 z rzędu”), Beehive/Tomb/Oyster dosypują Bee/Spirit/Pearl | Każdy taki symbol ma **licznik na sobie** (spiny do końca, ile zebrał) – gracz wie, kiedy go usunąć albo zniszczyć; „zły symbol jako inwestycja” (Thief) to najlepszy wzorzec | Hexy: 30 % losowy efekt co spin bez kontroli = irytacja; wartości średnie „~1,3/spin” nie są widoczne w grze – gracze liczą je w poradnikach | gamepretty; wyszukiwarka (Thief ×4, Egg/Chick 10 %); dokładne teksty niepotwierdzone (Steam 429) |
| **Backpack Hero** – sąsiedztwo z pełną kontrolą | Gracz układa przedmioty w siatce plecaka; efekty: „Adjacent/Diagonal Armor +1/+2 Block” (Knight's Shield, Tunic, Bronze Breastplate), kierunkowe: „Armor **to the left** gets +2 Block” (Tower Shield), „item adjacent to the left gets Ghostly” (Ghost Glove); warunkowe: „+2 Block for each **diagonal empty** space” (Banshee Buckler), „when an adjacent item is Destroyed: +2 Block” (Chainmail); asymetryczne: Archangel Armor (+1 hełmy, −1 buty); Ghostly = traktowany jak puste pole; Conductive = sieć many przechodzi | Geometria jest decyzją gracza, więc każdy opis „adjacent” to łamigłówka, nie loteria; proste słowa (adjacent / diagonal / left / empty) | Devlog: łańcuchy aktywacji robiły pętle nieskończone → zasada „przedmiot może odpalić wiele razy na ruch, ale **inne przedmioty aktywuje tylko raz na ruch**”; procenty zamiast płaskich bonusów „żeby wyjaśnić matematykę”; ~17 łat w jednej aktualizacji – sąsiedztwo jest drogie w utrzymaniu | backpackhero.wiki.gg Armor; devlog Balance Update (itch, ok. 2022) |
| **CloverPit** – „boss na bębnie” = 666 | Od terminu 3 każdy spin ma **domyślnie 1,5 %** na 666 (niezależnie od Luck i rzadkości), sprawdzane po wszystkim innym; terminy 3–6: zabiera zarobek rundy, 7+: całą gotówkę; dodatkowo 66 (6 %) i 6 (7,5 %) – przy 1,5 % łącznie 14,4 %; cap 666 = 30 %; 666 dodaje kawałek zwłok do szuflady i wymusza Czerwony Telefon; przy szybkiej animacji 666 **widać chwilę wcześniej**, bo symbole dłużej się kręcą | Szansa jest liczbą; zły symbol ma konsekwencję poza bębnem (telefon, szuflada); 666/66/6 tworzą „drabinę strachu” | Kara „cała gotówka” to ból długi, nie krótki; Luck ukryta: +N Luck gwarantuje N kopii jednego symbolu, **typ nie jest ujawniany**, tylko iskry i dźwięk; Pity Spins (+5 po 4 pudłach, rosnąco) – licznik pecha udający „szczęśliwy spin” („it may look like an ILS/OLS, but it isn't”) | cloverpit.wiki.gg Slot_Machine |
| **CloverPit** – zdarzenie: Telefon | Dzwoni na starcie każdego terminu po pierwszym; **3 opcje do wyboru** (Dear Diary +1); reroll za bilety: koszt = (termin − 1), min 1, +1 za każdy reroll, reset co termin; „be right back” odkłada rozmowę; nieodebrany do końca terminu = przepada (telefon drga); typy: Normal („słabsze, zawsze pozytywne”), **Red** („silniejsze, często z efektem ubocznym” – zawsze na terminie 3 i 7 oraz po 666; wybór Red zamyka Sacred na run), **Sacred** („silne pozytywne” – tylko po 666/999 w ostatniej rundzie przed odebraniem); zabawkowy telefon na automacie pokazuje wybrane rozmowy | Rytm: stały moment, 1 z 3, odłóż na później, drożejący reroll; zły wynik na bębnie (666) **zmienia jakość oferty**, nie tylko zabiera; historia wyborów widoczna | Wyzwalacz Sacred jest ukryty (trzeba wiedzieć o 666/999 „w ostatniej rundzie”) – gracz nie planuje, odkrywa | cloverpit.wiki.gg The_Telephone |
| **Balatro** – bossowie jako zmiana zasad | 23 Boss Blindów + 5 Showdown (Ante 8): jeden kanał na bossa – kolor (Club/Goad/Window/Head: kolor „debuffed”), figury (Plant, Mark: figury zakryte), informacja (House: pierwsza ręka zakryta; Wheel: 1 z 7 kart zakryta; Fish: dobierane zakryte), zasoby (Water: 0 discardów; Needle: 1 ręka; Manacle: −1 ręka), typ ręki (Eye: bez powtórek; Mouth: jeden typ; Arm: −1 poziom), ekonomia (Tooth: −1 $/kartę; Ox: 0 $), skala (Wall ×4, Flint ×0,5, Violet Vessel ×6); Showdown rusza w Jokery (Amber Acorn tasuje, Crimson Heart wyłącza jednego co rękę, Verdant Leaf „wszystko debuffed do sprzedania Jokera”); pula: do rozgrywki trafiają tylko **najrzadziej widziani** – boss nie wraca, póki nie pojawią się wszyscy; Ante 1 ma 8 możliwych; nagroda $5/$8; Boss Tag przerzuca bossa | Każdy boss = jedno zdanie, jeden kanał, jawna nazwa; brak powtórek = „pamięć runu”; zakryte karty to **jawnie nazwana** utrata informacji | Strona nie potwierdza, czy boss widoczny z góry (z pamięci 30.11: widać na ekranie wyboru blindów) | balatrowiki Blinds |
| **Balatro** – Tags (nagroda za pominięcie) | 24 Tagi za pominięcie Small/Big Blind; stakują się, odpalają od najstarszego; 15 dostępnych od Ante 1, 9 od Ante 2; np. Juggle +3 ręka w następnej rundzie, Economy ×2 pieniędzy (max +$40), Orbital +3 poziomy układu, Boss = reroll bossa, Coupon = darmowy sklep, D6 = rerolle od $0, Speed $5 za każde pominięcie, Handy/Garbage $1 za rękę/niewykorzystany discard, Double = kopia następnego Tagu, Top‑up 2 Jokery Common, darmowe paczki/edycje | „Oddaj rundę za nagrodę” = jedna ikona z jednym zdaniem; część Tagów skaluje z zachowaniem (Speed, Handy) | Wiki odradza częste pominięcia – nagroda musi być mniejsza niż runda | balatrowiki Tags |
| **Prawdziwe sloty** – sticky / walking / Hold & Win / kaskady | Sticky wild zostaje na polu przez kolejne spiny; expanding wild wypełnia bęben; walking wild przesuwa się o bęben co spin (niższe maks. mnożniki, częstsze średnie trafienia); **Hold & Win**: symbole kwalifikujące blokują się, reszta kręci się ponownie, licznik **3 respinów**, każdy nowy symbol **resetuje licznik do 3**, koniec przy 0 albo pełnej planszy; kaskady: wygrane symbole znikają, nowe spadają (B1 T2) | Licznik 3 → 2 → 1 → reset to najczystsze „napięcie na liczbie” w gatunku; walking wild = aktor z trajektorią, którą widać | Wirtualne bębny (Telnaes 1984, patent US 4448419: „important to make a machine that is perceived to present greater chances of payoff than it actually has”) – 64 wirtualne stopy, top 1/262 144; to, co widać na bębnie, **nie** odpowiada szansom | fragmenty pokernews/olbg/ccn; Wikipedia Slot_machine |
| **Near miss – regulacja** | Harrigan 2008: w sprawie z 1988 r. Nevada Gaming Commission uznała (1989) algorytmy producenta tworzące „near misses” na linii za **niedopuszczalne**, podczas gdy near missy wynikające z mapowania wirtualnych bębnów zostały dopuszczone; producent w abstrakcie nienazwany (forum: Universal – anegdota) | Precedens: „wtórna decyzja” o pokazaniu prawie‑trafienia po rozstrzygnięciu wyniku = oszustwo; sam wynik z puli – nie | Nawet dozwolone near missy są krytykowane (Harrigan, Dixon LDW) | springermedicine / core.ac.uk (Harrigan); Wikipedia (Dixon) |
| **Slot & Dungeons** (82 %/320, EA 30.10.2025 → 27.07.2026) | Spin rozstawia na siatce podłogi trzy typy symboli: Spells (odpalają po losowaniu), Items (aktywują się, gdy gracz podejdzie/podniesie), Enemies (wrogowie, których trzeba rozgryźć); symbole do puli trafiają przez pola i efekty podłogi | „Wróg jako symbol z puli” – boss to kolejny symbol, którego się boisz | Strona nie opisuje sąsiedztwa ani szans | Steam 3160090 |
| **Spinny Dungeon**, **Slotbound**, **Runeborn** (z pamięci) | SD: każdy spin przybliża potwory, bohater „wysadza własne symbole”; Slotbound: jednostki **wchłaniają** inne i awansują (LV 5/12) – symbol rośnie między spinami; Runeborn: lock do 8 run, reszta kręci się (hold jako główna decyzja) | Wzrost symbolu widoczny jako poziom; hold wielu pól | Slotbound: autobattler (B1 §6 – nie kopiować) | pamięć badań 14.12 / 22.11 |

**Wniosek:** gatunek ma trzy sprawdzone klasy „życia na planszy” – (a) **sąsiedztwo** (działa tylko z kontrolą pozycji: Backpack Hero tak, LBAL nie), (b) **zegar na symbolu** (Spirit 4, Hold & Win 3, Naznaczony 3 – zawsze liczba na symbolu), (c) **zły symbol jako inwestycja** (Thief oddaje przy zniszczeniu; 666 zmienia ofertę telefonu). Zdarzenia w rundzie mają dwa udane formaty: **1 z 3 w stałym momencie z odłożeniem** (Telefon) i **jedno zdanie zmieniające jeden kanał** (Boss Blind). Nasza przewaga: worek bez zwracania + hold/Ślub/Sprężyna/Spowiednik dają **kontrolę pozycji**, której LBAL nie ma, więc sąsiedztwo u nas może być decyzją, nie loterią.

---

## 2. Wzorce (co powtarza się w udanych grach, czego unikają)

1. **Sąsiedztwo = 4 kierunki + proste słowa.** Backpack Hero używa pięciu słów (adjacent, diagonal, left, empty, destroyed); LBAL jednego (adjacent). Gry nie mieszają „rząd/kolumna/przekątna” z „sąsiad” w jednym symbolu.
2. **Licznik na symbolu, nie w tabeli.** Każdy symbol z zegarem/akumulatorem nosi liczbę (LBAL, Balatro Jokery „Currently”). Hold & Win pokazuje licznik 3 → 2 → 1 nad planszą.
3. **Zły symbol musi coś dawać.** Thief oddaje przy zniszczeniu; 666 wymusza Czerwony Telefon (moc z haczykiem); Hexy – czysta kara losowa – są najgorzej oceniane. Zły symbol bez „wyjścia” = frustracja.
4. **Łańcuchy z limitem.** Backpack Hero: aktywuj innych tylko raz na ruch; Balatro retrigger z liczbą; kaskady z drabiną i capem (B1 T2). Nikt nie zostawia łańcucha bez sufitu dwa razy.
5. **Zdarzenie = stały moment + 1 z 3 + odłożenie + drożejący reroll.** Telefon CloverPit, Tagi Balatro (nagroda za pominięcie), LBAL „1 z 3 po spinie”. Zdarzenia losowe „w środku spinu” nie występują – rytm jest przewidywalny, treść losowa.
6. **Boss = jedno zdanie, jeden kanał, jawna nazwa, bez powtórek.** Balatro celuje w kolor/figury/informację/zasoby/ekonomię/skalę – nigdy w dwa naraz. Zakrycie informacji (face down) jest **nazwaną** mechaniką bossa, nie domyślnym stanem.
7. **To, co widać, to to, co jest.** Nevada 1989: algorytm near‑miss „unacceptable”. CloverPit łamie zasadę w drobiazgach: Luck ukrywa typ symbolu, Pity Spins udają szczęśliwy spin, 666 „widać wcześniej” przy szybkiej animacji – trzy rzeczy, których nie wolno nam powtórzyć (F9/E2).
8. **Złe wyniki zmieniają ofertę, nie tylko stan konta.** 666 → Red Call; wyjątkowo dobry wynik (666/999 w ostatniej rundzie) → Sacred. Wynik na bębnie ma konsekwencję w następnym zdarzeniu – to tani sposób na „pamięć runu”.

---

## 3. Dla naszej gry

Ocena: **W** = wpływ na „jeszcze jeden spin” i czytelność (1–5), **K** = koszt (1 = dane, 5 = nowa mechanika + grafika + animacja). Status wobec kanonu: cała koncepcja „Bęben Zsypu” jest niezatwierdzona, więc wszystko poniżej to **nowa decyzja**; dodatkowo zaznaczam F9/E2 (szanse liczbą, bez licznika pecha) i D270 (bez plam/rozbryzgu – nie proponuję „śladów krwi” na polach). Liczby (3 spiny, 25 %, ×1,5) są ilustracją – stroi Analityk.

### 3.1 Trzy zasady planszy (zanim pojawi się jakikolwiek symbol)

- **Z1 „Płać za to, co widać, potem plansza żyje.”** Po zatrzymaniu bębnów najpierw liczą się linie i Relikwie z tego, co stoi (kolejność z B1 §2). Dopiero potem **Epilog** (≤ 1,5 s, pomijalny klikiem): aktorzy działają w kolejności czytania (lewo → prawo, góra → dół): zjedzenia, zarazy, liczniki −1, ucieczki, wzrost. Stan po Epilogu jest widoczny **przed** ustaleniem stawki następnego spinu – gracz decyduje, patrząc na planszę, która już „przeżyła”. LBAL miesza wypłatę z transformacjami w jednym przebiegu (kolejność nieudokumentowana nawet w poradnikach) – my ją rozdzielamy i wypisujemy w Warsztacie. W5 K2 (Mechanik: dwie fazy w `GameAPI`; Animator: Epilog jako osobna sekwencja).
- **Z2 Sąsiedztwo = 4 kierunki (bez przekątnych), środek = hub (4 sąsiadów), rogi = 2.** Jedno słowo „sąsiad” w całej grze. Przekątne tylko jako linie Wyroku/Pokuty, nigdy jako sąsiedztwo. Rogi stają się „bezpieczne” (mniej sąsiadów – mniej zjedzeń/zaraz), środek „gorący” – to samo napięcie, co CloverPit EYE/ABOVE i B1 #12 Kat na środku. W4 K1.
- **Z3 Jeden znacznik na symbol, ≤ 4 typy aktorów w worku.** Symbol może mieć jedno Piętno **albo** jedną Zarazę **albo** Kajdany. Worek pokazuje „AKTORZY 3/4” – sklep nie sprzeda piątego typu z zachowaniem między spinami (Niewinny/Naznaczony/Kat/Demon liczą się jako aktorzy; zwykłe grzechy nie). To bezpośrednia odpowiedź na „zatłoczony bęben” (S&Daggers) i Backpack Hero (17 łat na sąsiedztwo). W4 K1 (zasada w danych; Analityk sprawdza, czy 4 wystarcza na archetypy B1).

### 3.2 Katalog symboli (19) – zachowanie wobec sąsiadów i między spinami

Model: **7 grzechów = wartość + jedno opcjonalne Piętno** (modyfikator typu kupowany w sklepie, jak Golden/Chain/Repetition w CloverPit: na start grzech to tylko wartość i kolor, Piętno dokłada zachowanie całej rodzinie); **12 symboli specjalnych** zawsze z zachowaniem. Każda pozycja: na linii · sąsiadom · między spinami · co widać liczbą · skąd · W/K.

**A. Grzechy z Piętnami (7) – Projektant perków, dane; Mechanik: efekty `adjacent`, `tick`, `on_eaten`**

| # | Grzech → Piętno | Na linii | Sąsiadom | Między spinami (Epilog) | Liczba na symbolu | Skąd | W | K |
|---|---|---|---|---|---|---|---|---|
| 1 | **Pycha → „Wywyższenie”** | Wyrok: +1 Krwi za każdą inną Pychę na planszy | – | – | „+N” | LBAL Diamond/Cultist (klaster), B1 T3 | 3 | 1 |
| 2 | **Chciwość → „Skąpiec”** | Wyrok: oddaje wszystko, co ukradł, ×2 | – | każdy spin na planszy kradnie 1 ziarno piasku (z Klepsydry!) i dopisuje do licznika | „SKRADŁ: 7” | LBAL Thief (−1/spin, zwrot przy zniszczeniu) – u nas kradnie **czas** | 5 | 2 |
| 3 | **Nieczystość → „Zepsucie”** | – | po wypłacie zmienia 1 losowego sąsiada‑grzech w Nieczystość (szansa jawna, np. 50 %; sąsiad specjalny odporny) | zarażony sąsiad wraca do worka już jako Nieczystość (worek: liczba rośnie, % Wyroku rośnie) | „50 %” + strzałka do celu | CloverPit Halo/Copy, LBAL Card Shark; B1 T4 | 5 | 2 |
| 4 | **Zazdrość → „Zawiść”** | Wyrok: liczy się jako kopia **najwyższego sąsiada**; Pokuta: liczy się jako kopia sąsiada → psuje „3 różne” | – | – | ikona „= sąsiad” | LBAL Wildcard, Balatro Blueprint | 4 | 2 |
| 5 | **Obżarstwo → „Tucz”** | wartość = baza + licznik | – | +1 do wartości za każdy spin, w którym stoi na planszy; przy 5 „pęka”: znika z worka, Krew = licznik ×2 | „3/5” | LBAL Pear/Rabbit (rośnie) + Spirit (znika) | 4 | 2 |
| 6 | **Gniew → „Szał”** | Wyrok: ×1,5 | po wypłacie Wyroku Gniewem **usuwa z worka** 1 losowego sąsiada nie‑Gniewnego (jawne 1 z k) | – | „×1,5 / −1 sąsiad” | LBAL Midas Bomb, Balatro Madness; B1 archetyp C | 4 | 2 |
| 7 | **Lenistwo → „Ociężałość”** | ×0,5 | – | **lepki**: zostaje na polu przez 1 dodatkowy spin bez kosztu holdu (pole nie losuje z worka) | „ZOSTAJE 1” | sticky wild (prawdziwe sloty), Runeborn lock | 4 | 2 |

Wniosek z B1 §3: Piętna są „enablerem w tierze Grzesznym” – każdy archetyp ma jedno: A Rzeźnia → Wywyższenie/Zepsucie, B Spowiedź → brak Piętna (czysta różnorodność) + Zawiść jako wróg, C Czystka → Szał, D Dług → Skąpiec, E Hazard → Tucz (push‑your‑luck w jednym symbolu).

**B. Symbole specjalne (12)**

| # | Symbol | Na linii | Sąsiadom | Między spinami (Epilog) | Liczba na symbolu | Skąd | W | K |
|---|---|---|---|---|---|---|---|---|
| 8 | **Niewinny** (w koncepcji) | Pokuta: wild + ×2 Dusz; Wyrok: +Lata | **chroni sąsiadów**: Kat nie zje symbolu obok Niewinnego, Szał go nie usunie | po 3 spinach na planszy bez Wyroku → **Ocalony** → idzie do Chóru (wychodzi z worka, +Dusze/spin) | „3” → „2” → „1” | LBAL Dove (chroni przed zniszczeniem), nasz Chór; B1 #7, #10 | 5 | 2 |
| 9 | **Naznaczony** (w koncepcji) | Pokuta: zmazuje niesione Lata; Wyrok: Lata ×3 jako Krew tylko przez Kata (B1 #13) | – | licznik ucieczki 3 → 0; przy 0 wychodzi z worka, Lata zostają długiem; hold/Ślub/Sprężyna zatrzymują licznik (B3) | „UCIEKA ZA 2 · 4 LATA” | Hold & Win licznik 3 z resetem; LBAL Spirit | 5 | 2 |
| 10 | **Kat** (w koncepcji) | – | po wypłacie zjada 1 sąsiada (priorytet: najwyższa wartość; remis → losowo, jawne 1 z k): Krew = wartość, symbol **znika z worka**, Trofeum na Hak | Kat zostaje w worku; każdy zjedzony = worek chudnie → % linii rośnie (liczba na worku) | strzałka do ofiary przed Epilogiem | LBAL Mrs. Fruit/Geologist; B1 #11, #12 | 5 | 2 |
| 11 | **Demon** (w koncepcji) → **„Demon spaceruje”** | wild z haczykiem (B1 #15): dopełnia linię, +X Lat | – | **walking wild**: po każdym spinie przesuwa się o 1 kolumnę w lewo (zostaje na planszy, nie wraca do worka); każdy spin z Demonem na planszy = +1 Rok; wychodzi lewą krawędzią | „WYJDZIE ZA 2 · +1 ROK/SPIN” | walking wild (sloty), CloverPit 666 (jawna szansa) | 5 | 3 |
| 12 | **Worek** (Potępiony w worku – lore „maski i worki”) | 0 sam; **wszystkie Worki na planszy odsłaniają się jako ten sam grzech** losowany z worka (jawne %), po czym liczą się normalnie | – | – | „?” → grzech | mystery symbol (sloty: odsłaniają się jako ten sam symbol) | 4 | 2 |
| 13 | **Zarażony** (znacznik, nie symbol – „Zaraza”) | Pokuta ×2 Dusz (cierpi), Wyrok ×0,5 (nie ma czego brać) | po wypłacie zaraża 1 sąsiada‑grzech (jawne %, np. 33 %) | umiera po 3 spinach na planszy → znika z worka (Chór nie przyjmuje) | „33 % · ŻYJE 2” | LBAL Hex (ale z kontrolą: Ułaskawienie leczy za Dusze), Spinny Dungeon | 5 | 3 |
| 14 | **Szczur** | 1; 3 Szczury na Wyroku ×0,5 | – | każdy spin na planszy: 25 % (jawne) dodaje Szczura do worka (worek puchnie, % grzechów spada); Kat zjada go chętnie (Trofeum = 0) | „25 %” + liczba Szczurów w worku | LBAL Chicken (znosi jajka), Hex of Hoarding; Slots & Daggers „więcej symboli = gorsze szanse” | 4 | 2 |
| 15 | **Trumna** | 0; immunitet na Kata i Szał | – | licznik 3 → 0; przy 0 otwiera się: 1 z {Niewinny, Naznaczony, Widmo} (jawne 1/3 każdy) na tym polu, Trumna znika z worka | „OTWORZY SIĘ ZA 2” | LBAL Tomb/Matryoshka, Present (12 spinów) | 4 | 2 |
| 16 | **Widmo** | wartość ×3 bazy dowolnego grzechu (wild dla Wyroku) | – | zegar **na worku**, nie na planszy: znika z worka po 4 spinach od pojawienia się (widać na pasku worka) | „ZNIKA ZA 3” | LBAL Spirit (4 spiny) | 3 | 2 |
| 17 | **Ziarno (Klepsydra)** | w dowolnej linii: +piasek (jedyne źródło czasu z bębna); samo: nic | – | – | „+8 s” | nasz czas = waluta; CloverPit nie ma czasu na bębnie | 4 | 1 |
| 18 | **Kajdany** (symbol wkładany przez demona przy 25/50/75/90 %) | 0; **blokuje linię** (linia przez Kajdany nie płaci) | – | nie wraca do worka sam – siedzi w worku do końca runu; Ułaskawienie usuwa, ale za Lata (jawne), nie za Dusze | „KAJDANY ×2” na worku | Balatro „debuffed cards” (The Pillar), LBAL Dud; nasze Kajdany | 5 | 2 |
| 19 | **Kolos (Nadzorca)** – boss na bębnie | zajmuje 2 pola w pionie (stacked); HP 2: każda linia Wyroku przez Kolosa odejmuje 1; przy 0 → Krew ×5 bazy + Trofeum‑Głowa; Pokuta przez Kolosa nie liczy się | po każdym spinie, w którym przeżył, **zjada 1 sąsiada** (jak Kat, ale Krew idzie do demona) | zostaje na planszy (sticky), schodzi o 1 pole co spin; po 3 spinach wychodzi dołem z 1 Trofeum z Haków | „HP 2 · ZJE: →” | Balatro Boss (jedno zdanie), Slot & Dungeons (wróg jako symbol), stacked symbols | 5 | 4 |

Trzy pary, które się „kłócą” (jak JACKPOT vs EYE): **Niewinny chroni vs Kat zjada**, **Zepsucie zaraża Wyrok vs Zaraza daje Dusze**, **Szczur zapycha worek vs Szał/Kat chudzą**. Projektant perków dostaje z tego trzy osie Relikwii bez nowych mechanik.

### 3.3 Zdarzenia w rundzie (9)

| # | Zdarzenie | Kiedy (stały moment) | Co dokładnie | Skąd | Kogo dotyczy | W | K |
|---|---|---|---|---|---|---|---|
| E1 | **Szept z Lady** | start każdej rundy od 2. | 1 z 3 ofert; **Szara** (mała, zawsze dodatnia), **Czarna** (silna z haczykiem w Latach; zawsze w 1. rundzie aktu 2 i 3 oraz po każdym spinie z Demonem na linii; wybór Czarnej zamyka Łaskę do końca aktu), **Łaska** (silna, bez haczyka; tylko po E7); „WRÓCĘ” odkłada do końca rundy; reroll za Dusze: cena = numer rundy − 1 (min 1), +1 za każdy reroll | CloverPit Telefon 1:1 | Mechanik (akcja), Projektant (pule 3 × ~12), Grafik (3 ramki) | 5 | 3 |
| E2 | **Fala ze Zsypu** | po 3. spinie z 6 | Zsyp wyrzuca 3 Potępionych (widoczni), **jeden wpada do worka**, gracza wybiera którego; „odmów” kosztuje piasek (jawnie); od razu nowe % linii | LBAL „1 z 3 po spinie” przeniesione do środka rundy; Slot & Dungeons (symbole z pól) | Mechanik, Grafik (okno 1 z 3 z B‑kart Kopert?) | 4 | 2 |
| E3 | **Nadzorca schodzi** | zapowiedź na starcie rundy („w tej rundzie zejdzie Kolos”), wejście w spinie 2 | Kolos (#19) wchodzi na planszę; zabity w ≤ 3 spiny → Krew ×5 + Trofeum; ucieka → zabiera 1 Trofeum z Haków | Balatro Boss Blind (jeden na rundę, z puli bez powtórek), CloverPit 666 (konsekwencja poza bębnem) | Mechanik, Animator (wejście/zejście) | 5 | 4 |
| E4 | **Ostatnia szansa Naznaczonego** | gdy licznik Naznaczonego spada do 0 | jednoklikowa oferta demona: „zatrzymam go jeszcze 1 spin za N piasku” (cena rośnie ×1,5 za każde użycie w rundzie – B1 #18) | Hold & Win reset licznika, ale płatny | Mechanik | 4 | 1 |
| E5 | **Kaprys rundy** | na starcie rundy, widoczny przez całą rundę | jedno zdanie zmieniające jeden kanał, pula 12 bez powtórek w akcie: „Pokuta ×0 w tej rundzie”, „pole środkowe zakryte do zatrzymania bębnów”, „Wyrok liczy się tylko w górnym rzędzie”, „Ułaskawienie ×2 ceny”, „bębny stają od prawej”, „pierwszy spin bez stawki ×2/×3”, „Trofea nie dają % w tej rundzie”, „Demon +2 w worku”, „Szczur +1 w worku”, „hold darmowy, ale Próba zamknięta”, „Ziarno płaci podwójnie”, „Kat śpi” | Balatro 23 Boss Blindów (jeden kanał na bossa, najrzadziej widziani) | Projektant (dane), Mechanik (flagi rundy) | 5 | 2 |
| E6 | **Pieczęć za oddaną rundę** | gdy gracz oddaje rundę 2/3 aktu (już w koncepcji, za Lata) | nagroda z puli 8 Pieczęci (1 losowa, widoczna przed decyzją): „+3 ręka: Relikwia Przeklęta za darmo”, „worek −3 dowolne (Ułaskawienie gratis)”, „następna runda: Wyroki ×2”, „Czarna oferta zamiast Szarej”, „+1 slot Relikwii do końca aktu”, „Kolos w następnej rundzie z HP 1”, „reroll Lady od 0”, „kopia następnej Pieczęci” | Balatro Tags (24, Double Tag) | Projektant | 3 | 2 |
| E7 | **Łaska** | koniec rundy, w której Niewinny stał na planszy cały czas bez Wyroku (= Ocalony) albo Naznaczony zmazał Lata | następna Lada ma ofertę Łaski (E1); zasada jawna w opisie Niewinnego („ocal go, a demon ustąpi”) – nie ukryty wyzwalacz jak Sacred Mode | CloverPit Sacred Mode (odwrócony: jawny) | Projektant, Kustosz (Łaska już jest w kanonie) | 4 | 1 |
| E8 | **Respin Zsypu** (Hold & Win) | gdy na planszy staną ≥ 3 Worki (#12) | Worki blokują się, pozostałe pola kręcą się ponownie; licznik 3, każdy nowy Worek resetuje do 3; koniec przy 0 albo 9/9; wtedy wszystkie Worki odsłaniają ten sam grzech → Wyroki liczone normalnie (6/9 = 2 linie, 9/9 = Pełna chata B1 #3); respin bez stawki, ale piasek spada normalnie (czas = jedyna cena) | Hold & Win (sloty) 1:1 | Mechanik (tryb), Animator, Analityk (EV) | 5 | 4 |
| E9 | **Kajdany na bębnie** | w chwili założenia Kajdan (25/50/75/90 %) – telegraf o rundę wcześniej | demon wkłada do worka 1 symbol Kajdan (#18) i mówi, ile ich jest; każda kolejna para dokłada 1; Scena Demona (100 %) = plansza 3×3 cała w Kajdanach przez 1 spin (bez wypłaty) | Balatro debuff (Pillar/Verdant Leaf), nasz kanon Kajdan | Mechanik, Grafik | 4 | 2 |

Rytm rundy (6 spinów): start = E5 Kaprys + E1 Szept (jeśli runda ≥ 2) → spiny 1–2 → E3 wejście Kolosa (w rundzie z zapowiedzią) → E2 Fala po 3. spinie → spiny 4–6 (E4/E8 gdy wystąpią) → koniec = E7 Łaska → sklep. Zdarzenia losowe treścią, **nigdy momentem** (wzorzec 5).

### 3.4 Zasady czytelności (10)

| # | Zasada | Dlaczego / skąd | Kogo dotyczy |
|---|---|---|---|
| C1 | **Wynik ustalony w chwili SPIN, animacja tylko go odsłania.** Trzy bębny stają w stałych odstępach (np. 0,25 s), ostatni nie jest spowalniany ani „podkręcany”; brak wtórnego losowania „co pokazać” | Nevada 1989 (Harrigan): algorytm near‑miss niedopuszczalny; CloverPit „666 widać wcześniej przy szybkiej animacji” – nie kopiować | Mechanik (losowanie całej planszy z worka przed animacją), Animator |
| C2 | **Panel „NASTĘPNY SPIN” z liczbami z worka**: % każdej linii Wyrok/Pokuta, % Demona, % Worka, liczba aktorów; po każdej zmianie worka (zjedzenie, zaraza, Szczur, Fala) liczby przeliczają się z 0,3 s animacją | F9; LBAL/CloverPit ukrywają (Luck „typ nie ujawniany”, rare chance) – to nasz USP (B1 §5.1) | Grafik, Mechanik (`bag.odds()`) |
| C3 | **Każdy aktor nosi swoją liczbę**: licznik spinów, HP, „skradł”, % zarażenia; bez liczby = nie ma zachowania między spinami | LBAL liczniki, Balatro „Currently”, Hold & Win 3 → 2 → 1 | Grafik (pastylka 16 px Silkscreen na symbolu) |
| C4 | **Epilog osobno, po wypłacie, ≤ 1,5 s, pomijalny**; każdy krok = strzałka od aktora do celu + jeden dźwięk (zjedzenie – mokry, zaraza – syk, licznik – tyk, ucieczka – łańcuch); „Ogranicz ruch” = Epilog jako lista tekstowa | Z1; juice 08.12 (pitch = informacja, ceremonie z sufitem) | Animator, Grafik |
| C5 | **Kolejność liczenia wypisana w Warsztacie** (B1 §2: Wyrok → Pokuta → Relikwie + → × → Próba → Demon/Lata; potem Epilog w kolejności czytania) i identyczna co spin | Backpack Hero devlog: niejasna kolejność = pętle i łaty; LBAL kolejność nieudokumentowana | Mechanik (API.md), Kustosz |
| C6 | **Sąsiedztwo podświetlane na hover i po zatrzymaniu**: najechanie na aktora pokazuje jego 4 pola i cel (jak Bronze Arrow w LBAL pokazuje kierunek) | wzorzec 1 | Grafik |
| C7 | **Jedno słowo = jedna rzecz**: „sąsiad” (4 kierunki), „linia”, „worek”, „plansza”; Piętno/Zaraza/Kajdany to trzy znaczniki o trzech kształtach, nigdy dwa na jednym symbolu (Z3) | Backpack Hero (5 słów), S&Daggers (skarga) | Projektant (teksty), Grafik |
| C8 | **Zły wynik boli krótko i zostawia ofertę**: Demon dopisuje Lata (nie zabiera Krwi), Kolos zabiera 1 Trofeum (nie wszystkie), Zaraza zabija po 3 spinach (można uleczyć); po złym spinie demon „oszukuje w słowach” (tekst), nigdy nie zmienia szans | E2 (bez licznika pecha); CloverPit 666 „cała gotówka” – nie kopiować; Pity Spins – nie kopiować | Mechanik, Projektant (teksty demona) |
| C9 | **Zdarzenie zawsze telegrafowane o 1 jednostkę wcześniej**: Kaprys na starcie rundy, Kolos zapowiedziany rundę wcześniej, Kajdany rundę wcześniej, Fala w stałym spinie | Balatro boss widoczny przy wyborze (pamięć 30.11); CloverPit Sacred ukryty – nie kopiować | Mechanik, Grafik (pasek rundy z ikonami zdarzeń) |
| C10 | **Bez świętowania strat**: wypłata < stawka pokazana jako strata (czerwony, bez fanfar); Epilog po pustym spinie krótszy, nie dłuższy | Dixon LDW (Wikipedia), juice 08.12 | Animator, Grafik |

---

## 4. Co możemy zrobić inaczej (luki gatunku, które nasze pojęcia zamykają)

1. **Sąsiedztwo zmienia liczby, nie tylko wypłatę.** W LBAL zjedzenie owocu to +1 na stałe; u nas zjedzenie/zaraza/Szczur zmieniają **worek bez zwracania**, więc panel „NASTĘPNY SPIN” pokazuje, że Zepsucie podniosło % Wyroku z 11 do 14 %. Żadna gra z §1 nie pokazuje skutku sąsiedztwa jako zmiany szans.
2. **Złe symbole kradną czas, nie pieniądze.** Thief kradnie monety, 666 gotówkę. Skąpiec (#2) kradnie ziarna z Klepsydry, Demon‑spacerowicz (#11) dopisuje Lata za każdy spin obecności – ból w jedynej walucie, której nie da się kupić bez długu, a zwrot (Skąpiec na Wyroku ×2) jest w Krwi. To „teraz/później” w jednym symbolu.
3. **Demon jako aktor, nie kara.** 666 to koniec rundy; nasz Demon chodzi po planszy 3 spiny, dopełnia linie i liczy Lata – gracz może go **wykorzystać** (wild), **przeczekać** (rogi) albo **zatrzymać holdem** (Zegarmistrz, B3) kosztem Lat. Kajdany jako symbole w worku (#18) robią z długu rzecz widoczną na bębnie, nie pasek w rogu.
4. **Boss z HP na slocie.** Balatro boss to zasada, CloverPit 666 to symbol‑kara, Slot & Dungeons wróg to symbol do „rozgryzienia”. Kolos łączy trzy: zajmuje 2 pola (geometria), ma HP (cel na kilka spinów), zjada (presja) i ucieka z Trofeum (konsekwencja poza bębnem). Gore‑wersja Hold & Win: zamiast „zbierz monety” – „dobij go, zanim zejdzie”.
5. **Łaska jako lustro Czarnej oferty, jawnie.** Sacred Mode CloverPit ma ukryty wyzwalacz; u nas opis Niewinnego mówi wprost: „ocal go 3 spiny, a demon ustąpi” – miłosierdzie jest strategią z liczbą, nie sekretem. Pasuje do dwóch walut: Kat (Krew, teraz) vs Ocalony (Chór, później).
6. **Czas jako cena kontroli pozycji.** Backpack Hero daje kontrolę za darmo (plecak), LBAL nie daje wcale. U nas hold kosztuje piasek, Ślub Pokutnika jest darmowy, ale ryzykowny (B3), Sprężyna Zegarmistrza drożeje – sąsiedztwo staje się decyzją tylko dla tego, kto zapłaci czasem.

---

## 5. Czego nie kopiować

- **Luck ukrywająca typ symbolu i Pity Spins udające szczęście** (CloverPit) – łamią F9/E2; u nas każda gwarancja ma nazwę i liczbę (Worek #12: „odsłoni grzech wg worka”).
- **666 = cała gotówka** – ból długi; nasz Demon bierze Lata, Kolos 1 Trofeum.
- **Hexy LBAL** (30 % losowo co spin, bez wyjścia) – Zaraza ma leczenie (Ułaskawienie) i zegar śmierci (3 spiny).
- **Wirtualne bębny / near‑miss algorytm** (Telnaes, Nevada 1989) – wynik z worka, bez wtórnej decyzji o pokazaniu; ostatni bęben bez spowolnienia.
- **Przekątne, rzędy i kolumny jako sąsiedztwo** (Backpack Hero ma 5 słów i 17 łat) – u nas jedno słowo.
- **Łańcuchy bez limitu** – Epilog odpala każdego aktora raz na spin (jak Backpack Hero „aktywuje innych raz na ruch”); zaraza nie zaraża zarażonego przez tego samego sąsiada w tym samym Epilogu.
- **Ukryte wyzwalacze zdarzeń** (Sacred po 666/999 „w ostatniej rundzie”) – wszystko w opisie symbolu.
- **Więcej niż jeden aktor nowego typu na rundę** – sklep ogranicza (Z3), Fala ze Zsypu dorzuca grzechy, nie aktorów (poza aktem 3).

---

## 6. Do decyzji autora

1. **Z1 Epilog po wypłacie** (plansza „żyje” dopiero po zapłacie) – czy przyjąć jako zasadę kanonu dla całego slotu? Alternatywa: aktorzy działają przed liniami (LBAL) – mniej czytelna, odradzam.
2. **Piętna jako modyfikatory kupowane** (grzech bazowy = tylko wartość) czy grzechy mają zachowanie od startu? Rekomendacja: Piętna w sklepie (tier Grzeszny/Przeklęty), pierwsze życie bez aktorów poza Niewinnym i Katem.
3. **Demon spaceruje (#11)** – walking wild z +1 Rok/spin zamiast „symbol na jeden spin”; zmienia odczucie Demona z kary w obecność. Tak/nie?
4. **Kolos (#19, E3)** – K4, pierwszy symbol 2‑polowy; MVP czy po pierwszym playteście?
5. **Respin Zsypu (E8)** – Hold & Win to najbardziej „kasynowy” rytm; czy chcemy go w grze PEGI 18 z symulowanym hazardem (ocena: `hazard-oceny.md` – mechanika nie zmienia ratingu, ale zmienia odbiór „to jest slot”)?
6. **Skąpiec kradnie piasek (#2)** – pierwszy symbol, który sięga do Klepsydry; czy bęben może zabierać czas bez stawki?
7. **Limit aktorów 4 (Z3)** – liczba do sprawdzenia symulacją (Analityk: czy archetypy A–E z B1 mieszczą się w 4).
8. **Zrzuty do sprawdzenia przez autora** (brak źródeł): LBAL – jak pokazuje licznik Spirit/Thief na symbolu i strzałkę Bronze Arrow; CloverPit – ekran Telefonu (3 karty, „be right back”); Balatro – ekran wyboru blindów (czy boss widoczny z góry) i wygląd karty „debuffed”/face down; Backpack Hero – czy sąsiedztwo jest podświetlane przy przeciąganiu.

**Niepotwierdzone w tej sesji:** dokładne teksty symboli LBAL (poradnik Steam 429 – wartości z gamepretty są średnimi, Thief ×4 i Egg/Chick 10 % z fragmentów wyszukiwarki; Spirit 4 / Golem 5 / Midas ×7 z B1), nazwa producenta w sprawie Nevada 1989 (abstrakt Harrigana nie nazywa; „Universal” tylko z forum), czy boss Balatro widoczny przed wyborem (strona wiki milczy; z pamięci 30.11), data devlogu Backpack Hero („4 years ago”), szczegóły Red Button w CloverPit (wiki: tylko „trigger dla charmów z ładunkami”), Ballionaire – żadnego źródła o triggerach sąsiedztwa.

---

## 7. Zbiorczo – wpływ × koszt (TOP)

| Pozycja | W | K | W×K‑priorytet |
|---|---|---|---|
| Z1 Epilog po wypłacie | 5 | 2 | 1 |
| C1 + C2 wynik z worka + panel NASTĘPNY SPIN | 5 | 2 | 1 |
| E5 Kaprys rundy (pula 12) | 5 | 2 | 2 |
| #8 Niewinny chroni/Ocalony, #10 Kat, #9 Naznaczony (już w koncepcji – doprecyzowane) | 5 | 2 | 2 |
| #3 Zepsucie, #2 Skąpiec, #13 Zaraza | 5 | 2–3 | 3 |
| E1 Szept z Lady (Szara/Czarna/Łaska) + E7 Łaska | 5 | 3 | 3 |
| #11 Demon spaceruje | 5 | 3 | 4 |
| #18 Kajdany na bębnie + E9 | 5 | 2 | 4 |
| #19 Kolos + E3 | 5 | 4 | 5 (po playteście) |
| E8 Respin Zsypu | 5 | 4 | 5 (decyzja 5) |
| #12 Worek, #15 Trumna, #14 Szczur, #5 Tucz, #7 Ociężałość | 4 | 2 | 6 |
| E2 Fala, E4 Ostatnia szansa, E6 Pieczęcie, #17 Ziarno, #1/#4/#6 Piętna | 3–4 | 1–2 | 7 |

---

## 8. Źródła

- LBAL: https://gamepretty.com/luck-be-a-landlord-symbol-item-guide/ (wartości średnie); fragmenty wyszukiwarki: https://gamepretty.com/luck-be-a-landlord-tier-list-early-access/ , https://www.magicgameworld.com/?p=125789 ; poradnik Steam https://steamcommunity.com/sharedfiles/filedetails/?id=2404409704 (429 – nie wczytany); Wikipedia https://en.wikipedia.org/wiki/Luck_Be_a_Landlord (fragment: „cats drinking milk, bees pollinating flowers”)
- Backpack Hero: https://backpackhero.wiki.gg/wiki/Armor ; devlog https://thejaspel.itch.io/backpack-hero/devlog/364237/backpack-hero-balance-update ; Steam https://store.steampowered.com/app/1970580
- CloverPit: https://cloverpit.wiki.gg/wiki/The_Telephone ; https://cloverpit.wiki.gg/wiki/Slot_Machine
- Balatro: https://balatrowiki.org/w/Tags ; https://balatrowiki.org/w/Blinds
- Prawdziwe sloty: https://www.pokernews.com/casino/casino-terms/hold-and-win.htm ; https://www.olbg.com/slots/articles/hold-and-spin-slots ; https://www.ccn.com/education/gambling/wild-symbols/ ; https://win.gg/how-slots-with-wilds-work/ (fragmenty); https://en.wikipedia.org/wiki/Slot_machine (Telnaes US 4448419, wirtualne bębny, Dixon LDW, skill stop, OLG etykiety)
- Near miss: Harrigan 2008 „Slot machine structural characteristics: creating near misses using high award symbol ratios” – https://www.springermedicine.com/slot-machine-structural-characteristics-creating-near-misses-usi/21783820 , https://core.ac.uk/download/357299698.pdf ; przegląd 2019 https://pubmed.ncbi.nlm.nih.gov/31522339/
- Slot & Dungeons: https://store.steampowered.com/app/3160090
- Z pamięci badań: Spinny Dungeon (Steam 2837790), Slotbound (wikily.gg/slotbound), Runeborn (Steam 3073990), Balatro boss na ekranie wyboru (dotesports, 30.11), juice 08.12 (`research_juice.md`), B1 §1–§6, B3 §3.
