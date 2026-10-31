# Części (materiały do pułapek): czy nie za dużo i skąd je brać

_Badacz · 2026-10-24 · dla: autor (Barti), Projektant perków, Mechanik, Grafik_
_Zakłada P-001 (Klepsydra-hybryda). Liczby z naszych danych są ROBOCZE. Fakty mają źródło, moje interpretacje oznaczam „Wniosek:”._

## Najkrócej

- **Werdykt: ZA DUŻO w obecnym kształcie.** Problemem nie jest siedem nazw, tylko to, że wszystkie siedem działa tak samo (zapas zużywany przy budowie), pojawiają się naraz, mają 4–5 źródeł o różnych rytmach, a do tego dochodzą zużycie, naprawa i rozbiórka. W grach z rdzenia gatunku (Balatro, Luck be a Landlord, CloverPit, Ballionaire, Brotato) w trakcie runu jest **jedna waluta i najwyżej 0–3 żetony, a każdy z nich ma jedno zastosowanie**.
- **Rekomendacja:** 1 materiał masowy („paliwo”) + 2–3 komponenty (każdy przypisany do typu pułapki, wracają przy rozbiórce) + 1 relikwia od demona. Nowy rodzaj wchodzi razem z pierwszą pułapką, która go potrzebuje. Serce maszyny zastąpić Duszą związaną w schemacie. Po Warsztacie materiał masowy przestaje być limitem.
- **Naprawa:** jedno kliknięcie, płacona piaskiem (czasem), a nie częściami.
- **Kanały:** paliwo z rdzenia gry (szczątki ofiar, zużycie, zsyp), komponenty z decyzji (ocalenie, Koperty, wymiana), relikwie od demona (Pakt, zlecenie, Lakowa Koperta). Każda rzadka część ma też drogę bez hazardu. Katalog 20 kanałów w §8, w tym 4 warianty „zmechanizowanego demona”.

## Co to znaczy dla M4 (w toku, brief `docs/briefy/2026-10-24-m4.md`)

- **Q2 z briefu M4 (zsyp dopiero w M6):** rekomendacja A jest w porządku pod jednym warunkiem: potrzebny jest **bezpiecznik przed martwym punktem** (§2, punkt 2). Bez pułapek nie ma zabitych, bez zabitych nie ma Krwi, a bez Krwi nie ma Kopert ani części. Najtańsze bezpieczniki: Łańcuch za piasek u demona (K8, `DemonShop` już istnieje) albo gwarantowany 1 Łańcuch w każdej Szarej Kopercie.
- **Q7 z briefu M4 (karta ponad limit ręki przepada):** zamiast przepadania warto rozważyć zamianę w paliwo (K7), co odpowiada temu, jak Loop Hero i Brotato traktują nadmiar.
- **Karty Części (Projektant, 2–3 karty):** zamiast „2× Łańcuch” lepiej komponenty albo większe paczki w rzadszych Kopertach (P6) i żadnych części do schematów, których gracz jeszcze nie zna (P2).
- **Wariant A albo B (§6) trzeba rozstrzygnąć teraz,** zanim Projektant zapisze Karty Części w `.tres` i `strings.csv`.

---

## 1. Pytanie i dlaczego jest ważne teraz

Autor pyta: czy Części (7 rodzajów, rzadkość 1–5, 4–5 źródeł, zużycie po ~5 użyciach, naprawa częściami, rozbiórka z 50% zwrotu, Warsztat) nie są za ciężkie dla gry inkrementalnej, w której piasek ciągle spada? Ile rodzajów materiału mają udane gry tego typu i jak je wprowadzają? Jakimi kanałami dają materiały? Ile rodzajów na start, w środku i na końcu?

To jest pilne, bo:
- **M4** utrwali części w Kartach Części (`AddParts`, karta „2× CHAIN” na planszy 05) i w wagach Kopert,
- **M6** zbuduje na częściach automatyzację (Mechanik, Warsztat, Konstruktor),
- Projektant perków ma na podstawie tego raportu wymyślać nowe kanały pozyskiwania części.

## 2. Nasz stan (fakty z dokumentów)

| Element | Stan | Źródło |
| --- | --- | --- |
| Rodzaje (koncept) | 7: Zardzewiała sprężyna, Łańcuch (pospolite), Kolczasty drut (niepospolita), Mechanizm zegarowy, Fiolka z trucizną (rzadkie), Serce maszyny (epicka), Trybik demona (legendarna) | `docs/KONCEPT.md` §7 |
| Rodzaje (dane) | 3: `chain` (rzadkość 1), `rusty_spring` (1), `wire` (2); start życia: 4 Łańcuchy, 1 Sprężyna, 2 Druty | `data/parts/`, `data/balance.tres` |
| Przepisy | Wahadło I: 2 Łańcuchy + 1 Sprężyna + 0:20 · Zapadnia I: 3 Łańcuchy + 0:15 · Waga I: 2 Łańcuchy + 1 Drut + 0:25 | `data/schematics/` |
| Źródła | Koperty (Karty Części), zsyp demona „co kilka minut”, rozbiórka zepsutej pułapki, Ocaleni („przynoszą to, co mieli przy sobie”); później Warsztat (części z Krwi i złomu) | KONCEPT §7, §8 |
| Zużycie | Wahadło 5, Zapadnia 4, Waga 5 użyć; potem naprawa częściami albo rozbiórka (naprawa jeszcze niezaprojektowana) | `data/traps/`, KONCEPT §7, `docs/mechaniki/trap_verdict.md` |
| Rozbiórka | zwrot `ceil(ilość × 0,5)` każdej części | D-012 |
| Rzadkość | części 1–5 (`PartDef`), karty 1–7 (`FateCardDef`); na planszy 05 Karta Części ma rzadkość 2, ale brief M4 ustala, że rzadkość w danych jest niezależna od typu (ramka z planszy to przykład) | `scripts/resources/part_def.gd`, `docs/STYL_GRAFICZNY.md` §7, brief M4 |
| HUD | liczniki Dusz, Krwi i Blizn; części widać tylko na ekranie Budowy i w zakładce PUŁAPKI | STYL §8 „06”, `docs/grafika/ekrany/` |
| Tempo | 1 ofiara co 20 s, kolejka 1 | `data/balance.tres` |

### Wnioski z naszych liczb (moje rachunki na wartościach ROBOCZYCH)

1. **Wniosek: system już ma dwie role, tylko o tym nie mówi.** Przy `ceil` część użyta w ilości 1 wraca zawsze w całości (ceil(0,5) = 1). Sprężyna i Drut są więc dziś wielorazowymi „kluczami”, a jedynym prawdziwym paliwem jest Łańcuch (2 → wraca 1, 3 → wraca 2, czyli strata 1 na budowę). Gracz tego nie widzi i może oszczędzać Drut, choć nie musi.
2. **Wniosek: martwy punkt bez nowych źródeł.** W M2/M3 każda budowa traci netto ok. 1 Łańcuch. Ze startowych 4 po kilku cyklach zostaje 1 Łańcuch i nic się nie da zbudować (najtańszy przepis wymaga 2). Zsyp musi więc działać jak bezpiecznik, a nie tylko jako „bonus co kilka minut”. Przy życiu 3–4 min (cel PLAN M9 dla życia 1) zsyp co kilka minut daje 0–1 zrzutu, więc na starcie ten kanał jest prawie niewidoczny.
3. **Wniosek: w M4 Koperty zaleją grę częściami pospolitymi.** Cykl Wahadła (5 ofiar) daje 20 Krwi, czyli 2,5 Szarej Koperty (8 Krwi wg briefu M4), czyli ok. 7,5 karty. Przy wadze ok. 25% dla Kart Części (szkic z paczki agentów, `docs/perki/2026-10-21-szkic-z-paczki-agentow.md`; brief M4: Szara „głównie rzadkość 1–2”) to ok. 2 Karty Części, a przy „2× Łańcuch” ok. 4 Łańcuchy, wobec straty ~1 Łańcucha na cykl. Pospolite przestaną być decyzją zaraz po M4, a część kart w Szarej Kopercie będzie „pustakami”.
4. **Wniosek: dwie skale rzadkości.** Części mają skalę 1–5 (Common…Legendary), karty 1–7, a te same nazwy znaczą co innego: ramka części Legendary to ALARM na SCAB, a karta Legendary (6) to na planszy Pakt. Karta Części z Trybikiem demona miałaby więc dwie różne „legendarności” na jednym obrazku. To ryzyko dla czytelności.
5. **Wniosek: Serce maszyny dubluje Duszę.** „Ulepszone pułapki” z Serca maszyny pokrywają się z Duszą wiązaną w pułapce jako „duszek” dający bonus (KONCEPT §6). Dwa zasoby na jedną funkcję.
6. **Wniosek: liczników w życiu jest już dużo.** Piasek, Dusze, Krew, Ocaleni z paskami nawrócenia, ręka 3 kart, nastrój demona. Siedem części dokłada kolejne siedem liczników, czyli razem ponad 10 rzeczy do śledzenia pod spadającym piaskiem.

## 3. Porównanie gier

| Gra | Rozwiązanie (materiały) | Co działa | Co nie działa | Źródło |
| --- | --- | --- | --- | --- |
| **Dome Keeper** (2022) | 3 surowce, każdy z innym zastosowaniem: żelazo na ulepszenia, woda na doładowanie gadżetów i ulepszenia, kobalt na naprawę i odporność kopuły. Kopie się je fizycznie w przerwie między falami, a noszenie spowalnia. Gadżety produkujące i zbierające (Condenser powoli robi wodę, Iron Worms wyciągają więcej ze złóż, Droneyard i Lift przenoszą surowce) oraz Resource Converter (np. 12 żelaza → 1 kobalt). W komorze gadżetu wybierasz jeden z dwóch gadżetów **albo 2 kobalt**. Sloty na gadżety są ograniczone. | Mało rodzajów, jasne role; czas (licznik fali) jest kosztem zdobycia; generatory zajmują ograniczony slot | Recenzje: po kilku przejściach przewidywalna; Eurogamer: kopanie i obrona konkurują o uwagę | [Minerals](https://domekeeper.wiki.gg/wiki/Minerals), [Resource Converter](https://domekeeper.wiki.gg/wiki/Resource_Converter), [Gadgets](https://domekeeper.wiki.gg/wiki/Gadgets), [Wikipedia](https://en.wikipedia.org/wiki/Dome_Keeper) |
| **Loop Hero** (2021) | Ok. 10 rodzajów „odłamków” sklejanych w całe surowce (np. 12 gałązek → drewno, 13 kawałków złomu → metal) plus kule z wrogów zależnie od ich typu. Źródłem jest rdzeń gry: stawianie kafli, przechodzenie po nich, walka, a także przepełnienie ręki i ekwipunku. Wydaje się je tylko w obozie, między wyprawami. Przy odwrocie z ogniska zostaje 100%, przy odwrocie gdzie indziej 60%, przy śmierci 30%. | Zbieranie bez dodatkowych kliknięć; ryzyko utraty podane wprost w procentach | Nintendo Life (8/10): po kilku godzinach ulepszenia obozu zamieniają się w grind; gracze polecają auto-clicker do konwersji (alchemii) | [SteelSeries](https://steelseries.com/blog/how-farm-all-resource-items-loop-hero-materials-476), [magicgameworld](https://www.magicgameworld.com/loop-hero-resources-and-generation-guide/), [Nintendo Life](https://nintendolife.com/reviews/switch-eshop/loop-hero), [Steam](https://steamcommunity.com/app/1282730/discussions/0/4679778856503851282) |
| **Universal Paperclips** (2017) | Drut jest jedynym materiałem pierwszego etapu. Najpierw kupujesz go ręcznie, potem WireBuyer (projekt za 7000 ops, dostępny po kupieniu 15 000 cali) kupuje sam. Improved Wire Extrusion daje +50% drutu ze szpuli. W drugim etapie drut produkują drony z materii. | Materiał, który był limitem, znika z uwagi dzięki automatyzacji, a pojawia się nowy limit | brak danych o odbiorze tej mechaniki | [WireBuyer](https://universalpaperclips.fandom.com/wiki/WireBuyer), [Wire Drones](https://universalpaperclips.fandom.com/wiki/Wire_Drones), [IF50](https://if50.substack.com/p/2017-universal-paperclips) |
| **Brotato** (2023) | Jeden materiał, który jest jednocześnie XP i złotem. Źródła: zabici wrogowie, Harvesting (dochód na koniec fali, rośnie o 5% na falę), recykling przedmiotów (25% wartości, z Recycling Machine 60%). Niezebrane materiały trafiają do „worka” i wracają w kolejnych falach. Fale trwają 20–90 s. | Jedna liczba, wiele źródeł; nic nie przepada; działa pod presją czasu | W trybie Endless twórca musiał wyhamować procent składany: Harvesting spada o 20% na falę | [Materials](https://brotato.wiki.spellsandguns.com/Materials), [Harvesting](https://brotato.wiki.spellsandguns.com/Harvesting), [Recycling Machine](https://brotato.wiki.spellsandguns.com/Recycling_Machine) |
| **Cookie Clicker** | Kostki cukru odblokowują się po upieczeniu miliarda ciastek. Jedna kostka rośnie ok. 24 h: po 20 h jest dojrzała (zbiór wtedy kończy się porażką w 50%), po kolejnych 3 h zbiór jest pewny, a po godzinie spada sama. Rodzaje kostek mają jawne szanse (np. rozdwojona: po 50% na 1 albo 2). Wydaje się je na poziomy budynków (+1% produkcji za poziom) i odblokowanie minigier. | Wolny, osobny materiał wprowadzony późno; ryzyko wcześniejszego zbioru jest jawne; nie trzeba klikać, bo kostka spada sama | — | [Sugar Lumps](https://cookieclicker.wiki.gg/wiki/Sugar_Lumps) |
| **Hades / Hades II** | Hades: siedem walut meta; Broker zamienia tylko „w górę” po słabym kursie (np. 10 klejnotów → 1 klucz), a po każdym biegu daje jedną ofertę z lepszym kursem albo z wymianą odwrotną. Hades II (wczesny dostęp, 2024): wiele odczynników zbieranych narzędziem wybieranym na cały bieg. | Broker działa jak zawór bezpieczeństwa i nie psuje ekonomii | Gracze we wczesnym dostępie: za dużo rodzajów, ciągła zmiana narzędzi „rozwadnia” zabawę. W patchu 2 Supergiant dodał zbieranie przez przytrzymanie przycisku i zwiększył dostępność drewna, Popiołu i Psyche. | [Broker](https://hades.wiki.fextralife.com/Wretched+Broker), [Steam](https://steamcommunity.com/app/1145350/discussions/0/4358998952355622097), [patch 2](https://shacknews.com/article/140086/hades-2-patch-2-notes-early-access) |
| **Darkest Dungeon** | Cztery rodzaje pamiątek, każdy na ulepszenia innych budynków. W lochu obowiązują limity stosów (3–12). W mieście wymiana po stałych kursach ze stratą (np. 3 herby → 1 popiersie), która kumuluje się przy wymianie w kółko. | Każdy rodzaj ma swoje ujście; strata zniechęca do wymiany bez potrzeby | Limity stosów zmuszają do zostawiania łupu | [Heirlooms](https://darkestdungeon.wiki.gg/wiki/Heirlooms) |
| **Rdzeń gatunku:** Balatro, Luck be a Landlord, CloverPit, Ballionaire | Balatro: tylko pieniądze ($1 odsetek za każde $5, maks. $5 na rundę; reroll kosztuje $5 i drożeje o $1 w tym samym sklepie). LBAL: monety + 3 żetony (przelosowanie, usuwanie, esencja), każdy z jednym zastosowaniem; esencje odblokowują się po 7 grach albo wygranej na piętrze 6. CloverPit: monety + bilety (po rundach spinów) na amulety. Ballionaire: pieniądze kontra rosnące progi (niepotwierdzone, §13). | Jedna waluta w runie, najwyżej kilka żetonów, każdy z jednym zastosowaniem | — | [Balatro Money](https://balatrowiki.org/w/Money), [reroll](https://pixeltwelve.com/guides/balatro-shop-prices-slots-rerolls), [Gamezebo](https://www.gamezebo.com/walkthroughs/luck-be-a-landlord-essences/), [CloverPit](https://indiegames.substack.com/p/hell-in-a-cell-cloverpit) |
| **Cult of the Lamb** | Wyznawcy przypisani do stanowisk produkują drewno i kamień (kopalnia: 1 kamień co 1/10 dnia, 50 do wyczerpania). Rafineria zamienia 3 surowce na 1 przetworzony. Przy posągu ofiar wyznawcy zostawiają losowe przedmioty. Misjonarz ma szansę powodzenia pokazaną na ekranie, a porażka oznacza śmierć wyznawcy. | Ludzie jako producenci materiałów, co jest bardzo bliskie naszym Ocalonym | Gracze opisują, że szanse 85–95% „kłamią” (to anegdoty, bez danych) | wiki: [Stone Mine](https://cult-of-the-lamb.fandom.com/wiki/Stone_Mine), [Offering Statue](https://cult-of-the-lamb.fandom.com/wiki/Offering_Statue), [Missionary](https://cult-of-the-lamb.fandom.com/wiki/Missionary); [Steam](https://steamcommunity.com/app/1313140/discussions/0/5267542371387916914) |
| **Endless Dungeon** (devlog twórców, 2023) | Losowe Blueprints zastąpiono walutą Cells, którą gracz wydaje, na co chce. Materiał Scraps dostał wyraźny wpływ na kolejny bieg, a część odblokowań przesunięto na później. | Kontrola gracza daje więcej niż losowe odblokowania | Stary system: losowość odblokowań, materiał bez wpływu, odblokowania za wcześnie | [Amplitude](https://community.amplitude-studios.com/amplitude-studios/endless-dungeon/blogs/887-decrypting-the-station-meta-progression) |

### Ile rodzajów i jak wprowadzane (pytanie 2)

| Gra | W trakcie runu (pod presją) | Poza runem / meta | Jak wprowadza |
| --- | --- | --- | --- |
| Balatro | 1 | odblokowania | od startu |
| Luck be a Landlord | 1 + 3 żetony | — | esencje po 7 grach / wygranej na piętrze 6 |
| CloverPit | 2 (monety, bilety) | — | od startu |
| Brotato | 1 | — | od startu |
| Dome Keeper | 3 | — | od startu; kobalt rzadki, konwersja przez gadżet |
| Loop Hero | żadnych nie wydaje się w trakcie (zbiera się ok. 10 rodzajów odłamków) | ponad 10 w obozie | nowe kafle i wrogowie z postępem; w pierwszych aktach limity zasobów (hotfix v1.010 zniósł limit w rozdziale 4) |
| Universal Paperclips | 1–3 na etap | — | każdy etap zmienia limit, a stary limit zostaje zautomatyzowany |
| Cookie Clicker | 1 (ciastka) | + kostki cukru (po miliardzie ciastek) | późno i osobno |
| Hades II | zbierane odczynniki | wiele odczynników | narzędzia odblokowywane stopniowo; krytyka we wczesnym dostępie |
| Darkest Dungeon | złoto + 4 pamiątki (tylko się je nosi) | wydawane w mieście | od startu |
| Orcs Must Die! (budowanie pułapek) | 1 (monety) | czaszki na ulepszenia | — |
| **Nasza gra (koncept)** | **Piasek, Dusze, Krew + 7 części + Ocaleni + ręka** | Blizny, Lata, Schematy, Klucze, Kronika | 3 części od startu, reszta niezdefiniowana |

Źródła wiersza Orcs Must Die!: [Wikipedia](https://en.wikipedia.org/wiki/Orcs_Must_Die!) (pułapki za monety w trakcie poziomu, czaszki na ulepszenia między poziomami). Loop Hero, limit: [GOG release notes](https://www.gogdb.org/product/1896497767/releasenotes).

## 4. Wzorce

**Co powtarza się w udanych grach:**

- **W1. Jeden materiał masowy i kilka rzadkich „kluczy”.** Dome Keeper (żelazo do wszystkiego, kobalt do naprawy), Brotato (jeden materiał), Paperclips (drut jako jedyny materiał etapu), Darkest Dungeon (złoto plus pamiątki do budynków).
- **W2. Każdy materiał ma własne zastosowanie, a nie tylko inny przepis.** Dome Keeper: ulepszanie, doładowanie, naprawa. LBAL: przelosowanie, usuwanie, esencja. Darkest Dungeon: każda pamiątka do innych budynków. U nas wszystkie części służą do jednego (budowa).
- **W3. Źródłem jest rdzeń gry, a nie osobna czynność.** Loop Hero (kafle i walka), Brotato (zabijanie), Inscryption (każda śmierć własnej karty daje Kość, [wiki](https://inscryption.fandom.com/wiki/Bones)), Dome Keeper (kopanie jest grą).
- **W4. Nowe materiały wchodzą późno i stopniowo.** Cookie Clicker (kostki po miliardzie ciastek), LBAL (esencje po 7 grach), Endless Dungeon (odblokowania przesunięte później), Paperclips (nowe zasoby na nowych etapach).
- **W5. Wcześniejszy limit znika dzięki automatyzacji i pojawia się nowy.** Paperclips (WireBuyer, potem drony), Dome Keeper (konwerter jako praktycznie nieograniczone źródło), automaty w Slots & Diapers (seniorzy klikają za gracza, [Fanatical](https://www.fanatical.com/en/game/slots-and-diapers)) i Scritchy Scratchy (Scratch Bot, [Steam](https://store.steampowered.com/app/3948120/Scritchy_Scratchy/)).
- **W6. Konwersja zawsze ze stratą, „w górę”, z rzadką lepszą ofertą.** Broker w Hades, wymiana pamiątek w Darkest Dungeon, konwerter w Dome Keeper (warianty szybkie są mniej wydajne), Rafineria w Cult of the Lamb (3 → 1).
- **W7. Zamiast kary za stratę jest jej zapobieganie.** Worek w Brotato (nic nie przepada), przepełnienie zamienia się w surowiec w Loop Hero, Lift w Dome Keeper (złożone surowce nie spadają).
- **W8. Ryzyko jest jawne.** Loop Hero (100/60/30%), Cookie Clicker (dojrzała kostka: 50%), Cult of the Lamb (szansa misji na ekranie).
- **Uzupełnienie: gry o budowaniu pułapek płacą za budowę jedną walutą.** Orcs Must Die! (monety w trakcie poziomu, czaszki między poziomami); w Dungeon Keeperze pułapki wytwarza praca stworów w Warsztacie, a gracz nie wybiera, co powstaje ([wiki](https://dungeonkeeper.fandom.com/wiki/Workshop)).

**Czego unikają albo na czym się wywracają:**

- wielu rodzajów, z których każdy farmi się osobno (późny Loop Hero, Hades II we wczesnym dostępie),
- uzależnienia rodzaju materiału od wyboru narzędzia na bieg (Hades II),
- ręcznej konwersji w kółko (Loop Hero: gracze używają auto-clickerów),
- losowych odblokowań bez kontroli gracza (Endless Dungeon to zmienił),
- wrażenia, że pokazana szansa kłamie (Cult of the Lamb).

## 5. Werdykt: za dużo / ok / za mało

**ZA DUŻO (w obecnym kształcie).** Uzasadnienie:

1. **Porównanie z gatunkiem.** W rdzeniu gatunku run ma jedną walutę i najwyżej 0–3 żetony o jednym zastosowaniu. My mamy w życiu trzy waluty (Piasek, Dusze, Krew) plus Ocalonych i rękę kart, a części dokładają siedem liczników.
2. **Brak ról.** Wszystkie siedem części działa tak samo (zapas zużywany przy budowie). Udane gry z wieloma materiałami dają każdemu inne zastosowanie (W2).
3. **Wszystko naraz.** Siedem rodzajów, 4–5 źródeł, zużycie, naprawa i rozbiórka to pięć rzeczy, których gracz uczy się w jednej pętli. Gry z rdzenia wprowadzają drugą warstwę dopiero po kilku runach (W4).
4. **Obsługa zużycia.** Przy 1 ofierze na 20 s i trwałości 4–5 coś psuje się co ok. 80–100 s czasu gry. W życiu 10–15 min (cel PLAN M9 dla życia 10) to 6–11 cykli „rozbierz → otwórz Budowę → wybierz → buduj”, a przy perkach przyspieszających ofiary jeszcze więcej.
5. **Pospolite i tak przestaną być decyzją** po M4 (rachunek z §2, punkt 3), więc ich liczba rodzajów nic nie wnosi.
6. **Reguła `ceil` już dzieli części na dwie role**, ale gracz tego nie widzi (§2, punkt 1).

Siedem nazw jako **kolekcja i klimat** nie jest problemem (Kronika, złom w brudnej piwnicy). Za mało jest za to **ról**: części mają tylko jedno zastosowanie.

### Gdzie grozi mikrozarządzanie (ekran budowy jako „księgowość”)

1. **Planowanie „na zapas”.** HUD nie pokazuje części. Żeby sprawdzić, czy starczy na drugą Wagę, trzeba otworzyć Budowę. Pauza chroni piasek, ale nie uwagę i tempo.
2. **Cykl zużycia** (punkt 4 werdyktu): stały rytm obsługi, który rośnie z tempem ofiar.
3. **Naprawa częściami obok rozbiórki.** Dwie drogi o podobnym skutku i różnym koszcie oznaczają rachunek przy każdej awarii.
4. **Źródła o różnych rytmach** (na żądanie, co kilka minut, po awarii, po Próbie, ciągle): trudno ocenić, skąd wziąć brakującą część. Loop Hero dostał za niejasne źródła uwagę w recenzjach.
5. **Konstruktor (M6) stanie na jednej brakującej części.** To cicha awaria automatyzacji, którą gracz musi sam zdiagnozować.

## 6. Ile rodzajów: start / środek / koniec

**Zasada:** nigdy więcej niż 4 rodzaje istotne dla decyzji jednocześnie i zawsze tylko jeden materiał masowy.

### Wariant B (zachowawczy, zgodny z danymi M2/M3)

| Etap | Widoczne rodzaje | Role |
| --- | --- | --- |
| Start (życia 1–5, M2–M5) | Łańcuch, Sprężyna, Kolczasty drut | 1 paliwo (Łańcuch) + 2 komponenty (Sprężyna do Wyroku, Drut do Próby). Tak jest już dziś w danych. |
| Środek (Ruletka M7, Schematy II) | + Mechanizm zegarowy, + Fiolka z trucizną | 1 paliwo + 4 komponenty; każdy nowy wchodzi razem z typem pułapki |
| Koniec (pułapki legendarne, Konstruktor) | + Trybik demona | relikwia: 1 sztuka = 1 pułapka legendarna, tylko od demona. Łańcuch produkuje Warsztat, więc decyzją są komponenty i Trybik. |
| Usunąć | Serce maszyny → Dusza związana w schemacie (P8) | 7 nazw → 6, w tym 1 relikwia |

### Wariant A (mocniejszy)

Łańcuch i Sprężyna łączą się w jeden materiał masowy **„Złom”** (ikona może łączyć oba obecne sprite'y). Komponenty: Drut, Mechanizm, Fiolka. Relikwia: Trybik. Serce maszyny zastępuje Dusza. **7 nazw → 5.**
- Zysk: łatwiej projektować kanały (szczątki, zepsute pułapki i Warsztat dają „złom”, a nie „łańcuch”) i w HUD wystarcza jedna liczba.
- Koszt: przeróbka danych M2/M3 (`start_parts`, 3 schematy, testy rozbiórki), nowa ikona.

**Rekomendacja:** wariant B od razu (zero przeróbek), a decyzja A albo B **teraz, w trakcie M4**, zanim Karty Części utrwalą nazwy w kartach i plikach `.tres`.

**Pospolite w późnej grze:** tak, powinny przestać być limitem (W5: Paperclips, Dome Keeper). Po Warsztacie paliwo pokazujemy jako tempo („+6/min”), a nie zapas. Konstruktor buduje najlepszy schemat, na który go stać, zamiast stawać. Limitem zostają komponenty, Dusze, Gniazda i czas.

## 7. Dla naszej gry: propozycje

**P1. Role części: paliwo, komponent, relikwia.**
- Co: `PartDef` dostaje rolę (nazwy pól ustala Mechanik). Paliwo zużywa się przy budowie (zostaje `ceil` z D-012). Komponent wraca w 100% przy rozbiórce, czyli to, co dziś dzieje się przypadkiem przy ilości 1, staje się regułą. Relikwia zużywa się raz i nie wraca. Ekran Budowy pokazuje rolę (np. komponent ze znakiem „wraca”). Części nie używają nazw rzadkości kart; ramka mówi o roli.
- Skąd: Dome Keeper, żetony LBAL, pamiątki w Darkest Dungeon (W2); nasz rachunek `ceil`.
- Kto: Mechanik (pole, reguła zwrotu, testy), Projektant (schematy), Grafik (oznaczenie roli na ekranie 07, ramki `Pal.PART_FRAME`).
- Ryzyko: zmiana ramek rzadkości z planszy 02 wymaga zgody autora.
- **Wpływ: wysoki · Koszt: niski–średni.**

**P2. Nowy rodzaj wchodzi z typem pułapki; nieznanych nie widać.**
- Co: część pojawia się dopiero razem z pierwszym schematem, który jej wymaga (Drut z Wagą, Fiolka z Ruletką, Mechanizm z Próbą II albo Ruletką, Trybik z pierwszą pułapką legendarną). Do tego czasu nie ma jej w Kopertach, w zsypie ani na ekranie, a w Kronice jest „???”.
- Skąd: Cookie Clicker, LBAL, Endless Dungeon (W4).
- Kto: Projektant (zawartość Kopert z warunkiem), Mechanik (flaga „poznana część” w `Meta`), Grafik.
- Ryzyko: Koperta nie może dawać części do nieznanego schematu (pustak).
- **Wpływ: średni–wysoki · Koszt: niski.**

**P3. Naprawa jednym kliknięciem, płacona piaskiem.**
- Co: na zepsutej pułapce przycisk NAPRAW. Koszt w piasku (np. ułamek `sand_cost` schematu), bez części, ewentualnie plus 1 paliwa. Rozbiórka zostaje do zmiany schematu. Mechanik (pomocnik, M6) robi to samo automatycznie.
- Skąd: Valheim (naprawa przy stanowisku bez materiałów, [PC Gamer](https://pcgamer.com/how-to-valheim-repair-tools-items-axe)), Dome Keeper (naprawa jednym dedykowanym surowcem).
- Kto: Mechanik (`repair`, stat np. `repair_cost_s`), Grafik (przycisk na gnieździe), Projektant (perki na koszt naprawy).
- Ryzyko: ubywa jedno ujście części, więc potrzebne są inne (poziomy schematów, komponenty).
- **Wpływ: wysoki · Koszt: niski.**

**P4. Zsyp jako bezpiecznik, który dojrzewa z jawną szansą.**
- Co: zsyp demona dojrzewa na widoku (licznik), pierwszy zrzut przychodzi wcześnie (np. po 0:45) i gwarantuje minimum paliwa na najtańszy schemat. „Szarpnij teraz” przed czasem to rzut z pokazaną szansą. Po czasie zrzut spada sam, bez obowiązkowego klikania.
- Skąd: Cookie Clicker (zbiór przed czasem 50%, kostka spada sama), Dome Keeper (Condenser).
- Kto: Mechanik (system zsypu, staty), Grafik (zsyp w piwnicy), Projektant (perki zsypu).
- Ryzyko: jeśli zsyp wymaga klikania co minutę, staje się obowiązkiem.
- **Wpływ: wysoki (usuwa martwy punkt) · Koszt: średni.**

**P5. Źródła podpięte pod oś moralną.**
- Co: zabicie zostawia szczątki, czyli paliwo zależne od wyglądu ofiary (maska = metal, worek = sznur, twarz = nic, ale więcej Krwi). Ocalenie daje Ocalałego, który oddaje komponent zależny od grzechu, pokazany przed Próbą („PRZY SOBIE: drut”).
- Skąd: Loop Hero (typ wroga → konkretny surowiec), Inscryption (każda śmierć → Kość), KONCEPT §7 (Ocaleni przynoszą).
- Kto: Mechanik (pola łupu w `VictimDef`/`SinDef`, efekt przy `victim_died`/`victim_survived`), Projektant (tabela łupów), Grafik (ikonka łupu na tabliczce).
- Ryzyko: z Katem (M6) dochód paliwa rośnie razem z automatyzacją; ogranicza go tempo ofiar.
- **Wpływ: wysoki · Koszt: niski–średni.**

**P6. Karty Części dają komponenty, nie paliwo.**
- Co: w M4 Karta Części daje komponent (albo dużą paczkę paliwa w rzadszych Kopertach). Paliwo płynie z rdzenia (P4, P5). To rozwiązuje problem pustaków i zalewu pospolitych.
- Skąd: W3; komora gadżetu w Dome Keeper (2 kobalt jako alternatywa); nasz rachunek dla M4.
- Kto: Projektant (karty i wagi); u Mechanika bez zmian (`AddParts`).
- Ryzyko: niskie; zależy od P1 i P2.
- **Wpływ: średni · Koszt: niski.**

**P7. Wymiana u demona: kurs w górę i jedna lepsza oferta na życie.**
- Co: w zakładce DEMON paliwo → komponent po słabym kursie (np. 4:1), Dusza → paliwo. Raz na życie demon proponuje okazję (lepszy kurs albo wymianę w dół), ważną do końca życia. Każdy cykl wymiany traci co najmniej 25% (sprawdza symulator).
- Skąd: Broker w Hades, Darkest Dungeon, konwerter w Dome Keeper, Rafineria w Cult of the Lamb (W6).
- Kto: Mechanik (`DemonShop`), Projektant (kursy, perki), Grafik (oferta w zakładce).
- Ryzyko: pętle z zyskiem (wiki Hades opisuje sposób na nieskończoną krew tytana), więc test w symulatorze.
- **Wpływ: średni · Koszt: niski.**

**P8. Dusza zamiast Serca maszyny.**
- Co: poziomy Schematu II i III wymagają związania Duszy (Dusza znika, pułapka dostaje „duszka”) zamiast epickiej części. Wybór „sprzedać Duszę za +40 s czy związać ją w Wahadle II” to czysta decyzja: czas teraz albo moc później.
- Skąd: KONCEPT §6 (wiązanie Dusz); Vampire Survivors (ewolucja z tego, co już się ma: broń na maksymalnym poziomie i pasujący przedmiot, [wiki](https://vampire-survivors.fandom.com/wiki/Evolution)); Inscryption.
- Kto: Mechanik (koszt Duszy w `SchematicDef`), Projektant (poziomy schematów).
- Ryzyko: Dusze już mają ujście (sprzedaż za piasek), więc presja na piasek rośnie; do symulacji.
- **Wpływ: średni · Koszt: niski.**

## 8. Kanały pozyskiwania części – katalog dla Projektanta perków

**Zasady katalogu (z wzorców W1–W8):**
1. **Paliwo z rdzenia gry** (zabijanie, zużycie, zsyp), a nie z osobnej czynności.
2. **Komponenty z decyzji** (ocalenie, Koperty, wymiana, nagrody).
3. **Relikwie od demona** (Pakt, zlecenie, Lakowa Koperta, hazard) i zawsze z co najmniej jedną drogą bez hazardu.
4. **Każdy kanał automatyczny ma ogranicznik** (zajmuje Gniazdo, ma tempo albo utrzymanie w piasku). Brotato musiał hamować procent składany.
5. **Nic nie przepada:** nadmiar zamienia się w paliwo, a niezebrane czeka w zsypie.

Nośniki: perk za Blizny · Karta Losu · Koperta · poziom Schematu · pomocnik · budynek (pomieszczenie za Klucz) · zdarzenie demona · Pakt · Pokój Ofiary · reguła systemu. Kolumna „Od Mechanika” mówi, czego Projektant nie zrobi sam (nazwy statów i efektów są propozycją, decyduje Mechanik).

| # | Kanał | Inspiracja | Jak u nas | Nośnik | Ryzyko dla ekonomii | Od Mechanika |
| --- | --- | --- | --- | --- | --- | --- |
| K1 | Zsyp dojrzewający | Cookie Clicker (kostki), Dome Keeper (Condenser) | licznik dojrzewania widoczny; „szarpnij wcześniej” = rzut z pokazaną szansą; po czasie zrzut spada sam; pierwszy zrzut wcześnie i z gwarancją paliwa | reguła systemu + perki (Klepsydra, Pułapki): szybszy zsyp, lepsza zawartość | niskie; zagrożenie: obowiązek klikania, dlatego zrzut spada sam | staty `chute_interval_s`, `chute_amount`; rzut z `Rng` |
| K2 | Szczątki zabitej ofiary | Loop Hero, Inscryption, Brotato | paliwo zależne od wyglądu (maska = metal, worek = sznur); perk „Przeszukaj szczątki” (+1 z masek); Karta Ofiary „kowal w żelaznej masce” | dane `VictimDef` + perk (Ofiary) + Karta Ofiary | średnie: rośnie razem z Katem | pole łupu w `VictimDef`, efekt przy `victim_died` |
| K3 | Dar Ocalałego | KONCEPT §7, Cult of the Lamb (posąg) | komponent zależny od grzechu, widoczny przed Próbą | dane `SinDef` + perk (Pomocnicy: „Ocaleni lepszej jakości”) | niskie | efekt przy `victim_survived` |
| K4 | Wyprawa Ocalałego | Cult of the Lamb (misjonarz) | nienawrócony Ocalały idzie „na górę” po części na X s; szansa powrotu pokazana na ekranie; porażka = ucieka albo wraca jako sabotażysta (KONCEPT §6) | akcja w panelu Ocalałych (M6) + perk szansy | średnie: gracze nie ufają szansom, więc pokazać historię rzutów | staty `errand_*`, rzut z `Rng` |
| K5 | Zużycie zostawia złom | W3, W7; przepełnienie w Loop Hero | zepsuta pułapka zostawia przy rozbiórce +1 paliwa („złom z krwią”, przy krwi ograniczonej czysty złom) | reguła + perk (Pułapki) | niskie | zmiana `dismantle_refund` |
| K6 | Lepszy recykling | Brotato (25% → 60% → 85%) | perk podnosi `refund_ratio` paliwa z 0,5 do 0,75, nigdy do 1,0 | perk za Blizny (Pułapki T1/T2) | średnie: przy 1,0 budowa jest darmowa | `refund_ratio` jest; twardy limit poniżej 1 |
| K7 | Nadmiar zamienia się w paliwo | Loop Hero (przepełniony ekwipunek → złom, ręka → odłamki pamięci), worek w Brotato | karta, która nie mieści się w ręce, duplikat Karty Schematu albo część do nieznanego schematu zamienia się w paliwo lub komponent zamiast przepadać | reguła systemu (M4) + perk (Koperty) | niskie; usuwa frustrację pełnej ręki | efekt przy pełnej ręce i duplikacie |
| K8 | Zakup za piasek z rosnącą ceną | Paperclips (drut za pieniądze), Balatro (reroll $5 i +$1) | demon sprzedaje paliwo za piasek, każda kolejna sztuka w tym życiu drożeje | usługa DEMON + perk rabatu | niskie: koszt to wprost życie, bardzo czytelne | staty `part_price_s`, `part_price_step_s` |
| K9 | Wymiana u demona | Broker w Hades, Darkest Dungeon, konwerter Dome Keepera | jak P7: kurs w górę ze stratą, raz na życie okazja | usługa DEMON + perk kursu + Karta Losu z jednorazową ofertą | średnie: pętle z zyskiem | `DemonShop.exchange`, stat `exchange_rate_mult`, test w symulatorze |
| K10 | Warsztat | Rafineria w Cult of the Lamb, Warsztat w Dungeon Keeperze, Paperclips (materia → drut) | pomieszczenie za Klucz; gracz wybiera, co powstaje (inaczej niż w Dungeon Keeperze); płaci Krwią; paliwo jako tempo „+n/min” | Klucz (M8) + perki | wysokie: Krew staje się walutą uniwersalną i może zjeść Koperty, więc potrzebny limit tempa albo utrzymanie | staty `workshop_rate`, `workshop_blood_cost` |
| K11 | **Zmechanizowany demon** (pomysł autora) | Dome Keeper (Drillbert, Iron Worms, Furnace, sloty gadżetów), Scritchy Scratchy (Scratch Bot) | 4 warianty poniżej | schemat w Gnieździe / pomocnik / budynek / usługa | średnie | zależnie od wariantu |
| K12 | Hazard: łup z Ruletki i z Gry z Demonem | Slots & Diapers (Mega Jackpot daje RAM), CloverPit (bilety po rundach) | wyniki Bębna albo Koła mogą dać komponent, przy najwyższym ryzyku relikwię; w Grze z Demonem stawką bywa część | tabela wyników (M7) + zdarzenie (M8) | średnie–wysokie: presja na hazard, więc zawsze druga droga | wyniki w danych, szanse w UI |
| K13 | Część zamiast nagrody | Dome Keeper (gadżet A, gadżet B albo 2 kobalt) | przy nagrodzie za Próbę, zdarzeniu albo Lakowej Kopercie opcja „weź komponent zamiast” | nagroda zdarzenia / Koperta | niskie; zawór bezpieczeństwa | wybór w UI nagrody |
| K14 | Zlecenia demona | Darkest Dungeon (zadania z gwarantowaną pamiątką) | demon w dymku: „daj mi 3 Chciwych w Zapadni”; nagroda: relikwia albo komponent; cel i termin jawne | zdarzenie demona (M8) / Karta Losu | niskie; droga do relikwii bez hazardu | licznik celu, sygnał ukończenia |
| K15 | Oszczędność materiału | Paperclips (+50% drutu ze szpuli), Orcs Must Die! (ulepszenia obniżające koszt) | perk „−1 paliwa na budowę (min. 1)”; poziom Schematu II tańszy w paliwie, ale wymaga komponentu albo Duszy | perk za Blizny (Pułapki) / poziom Schematu | niskie | stat np. `build_parts_mult` (z listy paczki: `build_cost_mult`) |
| K16 | Dochód rosnący w trakcie życia | Brotato (Harvesting +5% na falę, w Endless −20%) | „Skrzynia złomiarza”: paliwo co minutę, kwota rośnie z długością życia, reset przy śmierci | Karta Losu (na rękę) / perk T3 | średnie: procent składany, więc twardy limit | staty `scrap_income_*` |
| K17 | Skrytka między życiami | Loop Hero (zatrzymujesz 100/60/30%) | perk: do N sztuk paliwa lub komponentów przechodzi na następne życie | perk za Blizny (Pułapki T2/T3) | średnie: łagodzi start życia (kula śnieżna), więc mały limit | pole w `Meta` |
| K18 | Ciało gracza | nasza fikcja (Pokój Ofiary) | oddajesz palec, dostajesz Mechanizm zegarowy; minus do końca życia (np. wolniejsza ręczna dźwignia) | Pokój Ofiary (M8, P-010) / Karta Paktu | średnie; fabularnie mocne, decyzja autora (P-010); musi działać przy krwi ograniczonej | efekt Paktu, `Settings.blood_full` |
| K19 | Zaliczka u demona | CloverPit (rosnący dług z terminem), Balatro (karta Credit Card: dług do −$20) | Pakt: relikwia teraz, spłata X s piasku za Y min albo −Z% Blizn przy śmierci; pełne warunki na karcie | Karta Paktu | średnie; uczciwe tylko z jawnymi warunkami | efekt odroczonej spłaty |
| K20 | Kronika części | KONCEPT §8 (Kronika) | komplet poznanych części daje stały bonus (np. +1 paliwa na start) | Kronika (M4) | niskie | licznik w `Meta` |

Źródła do K12, K19: [Fanatical (Slots & Diapers)](https://www.fanatical.com/en/game/slots-and-diapers), [CloverPit](https://indiegames.substack.com/p/hell-in-a-cell-cloverpit), [Balatro Money](https://balatrowiki.org/w/Money). K14: [Heirlooms](https://darkestdungeon.wiki.gg/wiki/Heirlooms).

### Zmechanizowany demon: cztery warianty (K11)

Robocza nazwa: **Mechaniczny Bies** (nazwę ustala Projektant). Wspólna inspiracja: maszyny i stwory, które produkują albo zbierają zasoby same (Dome Keeper: Drillbert drąży sam, czasem zasypia i trzeba go obudzić; Iron Worms z czasem wyciągają więcej ze złóż; Droneyard przenosi surowce; Scritchy Scratchy: Scratch Bot zdrapuje losy za gracza).

- **A. Bies w Gnieździe (schemat-generator).** Budujesz go jak pułapkę. Zajmuje Gniazdo, nie przyjmuje ofiar, co N s wypluwa paliwo; na poziomie II także komponent, na III ma szansę na relikwię. Koszt jest widoczny: to Gniazdo nie daje Dusz. Inspiracja: Resource Converter w Dome Keeperze zajmuje jeden z dwóch slotów piwnicy kopuły. Nośnik: Karta Schematu albo odkrycie za Blizny. Ryzyko: średnie, generator powinien się zużywać jak pułapka (spójność z resztą). Od Mechanika: nowy `TrapDef.kind` albo pułapka bez ofiary.
- **B. Bies-zbieracz (pomocnik bez duszy).** Krąży po piwnicy i zbiera odpryski z zepsutych pułapek i plam, które zamieniają się w paliwo. Czasem się zacina i można go kopnąć jednym kliknięciem; bez kopnięcia pracuje wolniej, ale nie staje. Inspiracja: Drillbert, Droneyard. Nośnik: perk za Blizny (Pomocnicy) albo trzecia klasa pomocnika. Ryzyko: zacinanie nie może stać się obowiązkiem; rola częściowo pokrywa się z Mechanikiem (pomocnikiem). Od Mechanika: nowy typ w `HelperSystem`.
- **C. Bies na Twój czas (silnik czasu).** Maszyna w rogu piwnicy, którą nakręcasz piaskiem. Dopóki pracuje, klepsydra leci szybciej (np. ×1,05), a maszyna wypluwa części. Gracz włącza i wyłącza ją sam, więc to ciągła decyzja „czas za materiał”. Inspiracja: odwrotność Furnace z Dome Keepera (tam spala się żelazo, żeby opóźnić falę) i nasza zasada „czas = waluta”. Nośnik: pomieszczenie za Klucz (Warsztat) albo Karta Paktu. Ryzyko: średnie; mnożnik czasu ma już limit (`time_mult_max`). Od Mechanika: modyfikator czasu przez `Hourglass` + produkcja.
- **D. Bies głodny dusz (przerabiarka).** Karmisz go Duszami albo Krwią, a po czasie wypluwa komponent; odebranie przed czasem to jawny rzut. Inspiracja: dojrzewanie kostek w Cookie Clickerze, Rafineria i posąg w Cult of the Lamb. Nośnik: usługa DEMON albo budynek. Ryzyko: stała wymiana Dusz na części konkuruje ze sprzedażą Dusz, więc kursy trzeba sprawdzić w symulatorze.

**Rekomendacja Badacza:** wariant **A** (najczytelniejszy koszt: zajęte Gniazdo) albo **C** (najbardziej „nasz”: czas jako paliwo). B tylko wtedy, gdy tej roli nie zajmie pomocnik Mechanik.

## 9. Co możemy zrobić inaczej

1. **Czas jako cena każdego materiału.** W innych grach materiał kosztuje uwagę albo drogę (Dome Keeper: noszenie spowalnia) albo walutę. U nas każdy kanał może mieć cenę w piasku: zakup (K8), naprawa (P3), Bies na Twój czas (K11 C), nieobecność Ocalałego na wyprawie (K4). Gracz zawsze widzi, ile życia kosztuje część. Luka u innych: w grach z licznikiem (Dome Keeper, Brotato) czas jest tylko presją, nie walutą wymiany.
2. **Materiał wyraża moralny wybór.** W Loop Hero o surowcu decyduje typ wroga, w Inscryption każda śmierć. U nas o rodzaju łupu decyduje gracz: zabić to paliwo i Krew, ocalić to komponent i człowiek (P5). Ekonomia części staje się drugą stroną paska Nastroju Demona.
3. **Zużycie zasila piwnicę.** Zepsuta pułapka (sprite `*Used`) nie jest tylko kosztem: zostawia złom z krwią, który Bies-zbieracz sprząta. Piwnica „trawi” własne maszyny, co pasuje do gore i brudnej piwnicy (przy krwi ograniczonej: czysty złom).
4. **Demon jako handlarz i wierzyciel.** Tam, gdzie inne gry mają neutralnego kupca (Broker, wymiana w mieście), u nas handluje strona umowy. Kurs może zależeć od Nastroju Demona (Głodny lepiej płaci za Dusze, Zaintrygowany za komponenty od Ocalonych), pod warunkiem że kurs jest pokazany wprost. Zaliczka (K19) to jawna umowa z odsetkami w czasie.
5. **Ciało jako ostatnia rezerwa.** Relikwia z własnego ciała w Pokoju Ofiary to droga dla gracza w alarmie, zgodna z KONCEPT §2 (desperackie opcje przy alarmie). W badanych grach nie znalazłem materiału za trwały minus własnej postaci w trakcie runu (nie twierdzę, że nigdzie go nie ma).
6. **Dusza zamiast „epickiej części”.** Rzadki materiał to coś, co już ma cenę w czasie (+40 s), więc każda decyzja o ulepszeniu jest decyzją o życiu (P8).

## 10. Czego nie kopiować

- Uzależniania rodzaju materiału od jednego narzędzia na bieg (Hades II: gracze opisują ciągłe zmiany narzędzi i „rozwodnienie” zabawy).
- Ręcznej konwersji w kółko (Loop Hero: gracze polecają auto-clicker). Wymiana ma być rzadką decyzją albo automatem.
- Wielu rodzajów, z których każdy farmi się osobno (późny Loop Hero, Hades II). W życiu trwającym 3–15 min nie ma miejsca na farmienie.
- Losowych odblokowań bez kontroli (Endless Dungeon z nich zrezygnował). Dotyczy to Kart Schematu: przyda się wybór albo ochrona przed duplikatami (K7).
- Naprawy jako obowiązku: dwie drogi naprawy, wędrówka po materiały.
- Limitów stosów, które zmuszają do wyrzucania (Darkest Dungeon). Pod spadającym piaskiem to czysta księgowość.
- Rzadkich części tylko z hazardu i fałszywych „prawie wygranych” (np. Trybik mignie i zamieni się w Łańcuch). To dark pattern.
- Ukrytych szans na łup (Cult of the Lamb: gracze nie ufają nawet pokazanym szansom, więc ukrywanie ich byłoby jeszcze gorsze).
- Pętli wymiany z zyskiem (Hades: opisany sposób na nieskończoną krew tytana).
- Producenta, który sam wybiera, co robi (Dungeon Keeper: gracz nie decyduje, co powstaje w Warsztacie). U nas Warsztat i Bies robią to, co wskaże gracz.

## 11. Uczciwość hazardu przy częściach

- Koperta pokazuje szanse na każdy rodzaj karty, a w przypadku Karty Części także na każdy komponent (zasada z KONCEPT §9).
- Szarpnięcie zsypu przed czasem (K1) i wyprawa (K4) pokazują szansę, a wynik liczy ta sama funkcja, która karmi UI (jak w AC M3: 10 000 rzutów, ±1%).
- Każda relikwia ma co najmniej jedną drogę bez hazardu (K14 zlecenie, K9 okazja).
- Zaliczka (K19): pełne warunki na karcie, żadnych ukrytych odsetek i żadnego podsuwania jej w pętli zaraz po przegranej.
- Żadnych prawdziwych pieniędzy (CLAUDE.md).
- Oceny wiekowe a hazard: `docs/research/tematy/hazard-oceny.md` (sprawa Balatro: PEGI 18, po odwołaniu PEGI 12).

## 12. Do decyzji autora

1. **Wariant:** A (Złom, 7 → 5 nazw), B (role bez scalania, 7 → 6) czy bez zmian? *Rekomendacja: B od razu, wybór A albo B teraz (M4 w toku), zanim powstaną Karty Części.*
1a. **Bezpiecznik przed martwym punktem w M4** (jeśli zsyp wchodzi dopiero w M6, Q2 briefu M4): Łańcuch za piasek u demona (K8) czy gwarantowany Łańcuch w Szarej Kopercie? *Rekomendacja: K8 (już jest `DemonShop`, a cena w piasku jest czytelna).*
2. **Naprawa:** częściami (koncept), piaskiem jednym kliknięciem (P3) czy wyłącznie rozbiórka i budowa? *Rekomendacja: piasek.*
3. **Serce maszyny → Dusza związana w schemacie (P8)?** *Rekomendacja: tak.*
4. **Rzadkość części:** zostaje skala 1–5 z ramkami (STYL §7, plansza 02) czy role zamiast rzadkości (P1)? To zmiana zatwierdzonej planszy stylu.
5. **Zmechanizowany demon:** wariant A (Gniazdo), B (pomocnik), C (silnik czasu) czy D (przerabiarka)? *Rekomendacja: A albo C.*
6. **Fikcja:** czy części mogą pochodzić z ciała gracza (K18) i z kredytu u demona (K19)? Łączy się z P-010.
7. **Czy paliwo po Warsztacie przestaje być limitem** (tempo zamiast zapasu)? *Rekomendacja: tak.*

Prośba na test autora #2 (M5): zwrócić uwagę, czy pamiętałeś stan części bez otwierania Budowy i ile razy otwierałeś Budowę tylko po to, żeby sprawdzić zapas.

## 13. Niepotwierdzone / do sprawdzenia

- **Universal Paperclips:** czy cena drutu waha się w czasie. Pamiętam to, ale nie znalazłem źródła.
- **Loop Hero:** limity zasobów w aktach 1–3 i kurs alchemii znam tylko z poradników i wątków graczy. Pewne jest jedynie zniesienie limitu w rozdziale 4 (hotfix v1.010). Zasady 100/60/30% pochodzą z poradnika SteelSeries.
- **Luck be a Landlord:** „co drugi czynsz e-mail z 2 żetonami każdego rodzaju, mniej od piętra 4” to fragment poradnika Twinfinite widoczny w wyszukiwarce; pełny tekst był niedostępny (403).
- **Ballionaire:** szczegóły progów (trybutów) pochodzą ze streszczeń recenzji w wyszukiwarce; recenzja PC Gamer się nie wczytała.
- **Hades:** do czego służy każda z siedmiu walut, nie sprawdzałem w źródłach tego raportu.
- **Cult of the Lamb:** dane o kopalni i posągu pochodzą z niepełnych stron wiki; „kłamiące” szanse misjonarza to anegdoty.
- **Dome Keeper:** wzór spowolnienia przy noszeniu pochodzi z fan wiki ([Engineer](https://domekeeper.wiki.gg/wiki/Engineer)), a wyciąg był częściowo zniekształcony.
- **Hades II:** czy w wersji 1.0 (2025) zmieniono liczbę odczynników albo zasady narzędzi, nie sprawdzałem.
- **Paperclips:** WireBuyer i Wire Drones znam z fragmentów wiki fandom w wyszukiwarce (strona blokuje bezpośredni odczyt).

## Źródła

Nasze dokumenty: `docs/KONCEPT.md` §5–§9, `docs/DECYZJE.md` (D-012), `docs/STYL_GRAFICZNY.md` §7–§8, `docs/PLAN_IMPLEMENTACJI.md` §2, `docs/mechaniki/trap_verdict.md`, `docs/mechaniki/STATY.md`, `docs/perki/2026-10-21-szkic-z-paczki-agentow.md`, `data/parts/`, `data/schematics/`, `data/traps/`, `data/balance.tres`, `scripts/resources/part_def.gd`.

Gry:
- Dome Keeper: [Minerals](https://domekeeper.wiki.gg/wiki/Minerals), [Resource Converter](https://domekeeper.wiki.gg/wiki/Resource_Converter), [Gadgets](https://domekeeper.wiki.gg/wiki/Gadgets), [Engineer](https://domekeeper.wiki.gg/wiki/Engineer), [Wikipedia](https://en.wikipedia.org/wiki/Dome_Keeper), [Steam](https://store.steampowered.com/app/1637320/Dome_Keeper/)
- Loop Hero: [Steam](https://store.steampowered.com/app/1282730/Loop_Hero/), [SteelSeries](https://steelseries.com/blog/how-farm-all-resource-items-loop-hero-materials-476), [magicgameworld](https://www.magicgameworld.com/loop-hero-resources-and-generation-guide/), [GOG release notes](https://www.gogdb.org/product/1896497767/releasenotes), [Cosmocover – pierwsza duża aktualizacja](https://www.cosmocover.com/newsroom/loop-hero-serves-up-new-tiles-enemies-in-first-update/), [Nintendo Life](https://nintendolife.com/reviews/switch-eshop/loop-hero), [Steam – alchemia 1](https://steamcommunity.com/app/1282730/discussions/0/3093389895547006445), [Steam – alchemia 2](https://steamcommunity.com/app/1282730/discussions/0/4679778856503851282)
- Universal Paperclips: [Wikipedia](https://en.wikipedia.org/wiki/Universal_Paperclips), [IF50](https://if50.substack.com/p/2017-universal-paperclips), [WireBuyer](https://universalpaperclips.fandom.com/wiki/WireBuyer), [Wire Drones](https://universalpaperclips.fandom.com/wiki/Wire_Drones)
- Brotato: [Steam](https://store.steampowered.com/app/1942280/Brotato/), [Materials](https://brotato.wiki.spellsandguns.com/Materials), [Harvesting](https://brotato.wiki.spellsandguns.com/Harvesting), [Recycling Machine](https://brotato.wiki.spellsandguns.com/Recycling_Machine)
- Cookie Clicker: [Sugar Lumps](https://cookieclicker.wiki.gg/wiki/Sugar_Lumps)
- Hades / Hades II: [Wretched Broker](https://hades.wiki.fextralife.com/Wretched+Broker), [Steam – wątek o zasobach](https://steamcommunity.com/app/1145350/discussions/0/4358998952355622097), [Vaporlens](https://vaporlens.app/app/1145350/hades_ii.md), [Shacknews – patch 2](https://shacknews.com/article/140086/hades-2-patch-2-notes-early-access)
- Darkest Dungeon: [Heirlooms](https://darkestdungeon.wiki.gg/wiki/Heirlooms)
- Balatro: [Money](https://balatrowiki.org/w/Money), [Pixel Twelve – reroll](https://pixeltwelve.com/guides/balatro-shop-prices-slots-rerolls)
- Luck be a Landlord: [Steam](https://store.steampowered.com/app/1404850/Luck_be_a_Landlord/), [Gamezebo – esencje](https://www.gamezebo.com/walkthroughs/luck-be-a-landlord-essences/), [Twinfinite (fragment)](https://twinfinite.net/guides/how-remove-symbols-luck-be-a-landlord/)
- CloverPit: [Wikipedia](https://en.wikipedia.org/wiki/CloverPit), [Indie Games substack](https://indiegames.substack.com/p/hell-in-a-cell-cloverpit)
- Ballionaire: [PC Gamer](https://pcgamer.com/games/roguelike/ballionaire-review) (niewczytana; streszczenie z wyszukiwarki), [Steam](https://store.steampowered.com/app/2667120/_)
- Slots & Diapers: [Fanatical](https://www.fanatical.com/en/game/slots-and-diapers)
- Scritchy Scratchy: [Steam](https://store.steampowered.com/app/3948120/Scritchy_Scratchy/), [Notebookcheck](https://www.notebookcheck.net/Steam-surprise-hit-This-quirky-scratch-off-idle-game-is-delighting-thousands.1258716.0.html), [itch.io](https://funday-games.itch.io/scritchy-scratchy)
- Cult of the Lamb: [Stone Mine](https://cult-of-the-lamb.fandom.com/wiki/Stone_Mine), [Offering Statue](https://cult-of-the-lamb.fandom.com/wiki/Offering_Statue), [Missionary](https://cult-of-the-lamb.fandom.com/wiki/Missionary), [Steam – szanse misjonarza](https://steamcommunity.com/app/1313140/discussions/0/5267542371387916914)
- Endless Dungeon: [Amplitude – meta-progression](https://community.amplitude-studios.com/amplitude-studios/endless-dungeon/blogs/887-decrypting-the-station-meta-progression)
- Orcs Must Die!: [Wikipedia](https://en.wikipedia.org/wiki/Orcs_Must_Die!)
- Dungeon Keeper: [Workshop](https://dungeonkeeper.fandom.com/wiki/Workshop)
- Inscryption: [Bones](https://inscryption.fandom.com/wiki/Bones)
- Vampire Survivors: [Evolution](https://vampire-survivors.fandom.com/wiki/Evolution)
- Valheim: [PC Gamer – naprawa](https://pcgamer.com/how-to-valheim-repair-tools-items-axe)

_Historia: 2026-10-24 – pierwsza wersja (badanie 2026-10-23/24); tego samego dnia poprawki po briefie M4 (Szara Koperta 8 Krwi, rzadkość w danych niezależna od typu, sekcja „Co to znaczy dla M4”)._
