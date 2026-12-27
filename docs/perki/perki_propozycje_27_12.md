# Perki – propozycje (stan gry 27.12)

**Status: PROJEKT do przeczytania i poprawienia. Nic nie jest wdrożone.** Żadne dane gry nie zostały zmienione, nie ma plików `.tres`, nie było symulacji. Wszystkie liczby są **ROBOCZE**.

**Słowniczek:** monety = w kodzie `blood`; Dusze (ektoplazma) = `souls`; Zawory = `scrap`; pułapka = w kodzie Maszyna; czas = zegar piętra (płynie w walce); Dług = odroczona strata czasu; netto = podpisy jednej firmy minus podpisy drugiej. Osobnej waluty „klucze” w danych nie ma („Klucz” to symbol na bębnie).

**Pole „Dziś”:** *tak* = typ efektu i stat istnieją w rejestrach (łączenie nie było sprawdzane w grze); *częściowo* = część działa, reszta wymaga nowego klocka; *nie* = potrzebny nowy efekt albo stat.

## Spis treści

1. Założenia: ile gracz widzi i jak duża pula
2. Wzorce z innych gier
3. Tabela zbiorcza
4. I. Combo i synergie (nr 1–28)
5. II. Automaty (nr 29–57)
6. III. Pułapki, gniazda, drogi i bossowie (nr 58–85)
7. IV. Pasywne, ekonomia i klasy (nr 86–115)
8. V. Run piekielny: Siarka i Synowie (nr 116–135)
9. VI. Run niebiański: NIMB (nr 136–153)
10. VII. Perki rozdarte (obie firmy) (nr 154–158)
11. 10 gotowych buildów
12. 20 najmocniejszych combo
13. Perki ryzykowne dla balansu
14. Nowe efekty do zamówienia u Mechanika
15. Pytania do autora
16. Odrzucone duplikaty

## Założenia: ile gracz widzi i jak duża pula

| Co | Liczba | Skąd |
| --- | --- | --- |
| Piętra w przebiegu | 5 (po odblokowaniu do 8) | `phase.floors` |
| Wybory perka | 2 hordy na piętro = do 10 (ostatnia horda kończy przebieg, więc realnie ok. 9) | `data/floors.json`, `phase.reward` |
| Obejrzane perki | 3 na wybór, razem ok. 27–30 | `phase.reward.choices` |
| Limit wziętych | dziś 10; **propozycja: 8** | dziś limit nigdy nie zmusza do wymiany |
| Pula w grze dziś | 4 perki | `phase.reward.pool` |
| Perki w tym dokumencie | **158** (po odsianiu 8 duplikatów z 166) | to materiał do wyboru |

**Proponowana wielkość puli:** 60 perków na start, do ok. 120 po odblokowaniach; po filtrach (firma, klasa, stojąca pułapka, części spustu) w jednym przebiegu najwyżej ok. 90.

| Pula losowania | Szansa zobaczyć konkretny perk (27 obejrzanych) | Szansa zobaczyć obie połówki pary |
| --- | --- | --- |
| 60 | ok. 45% | ok. 20% |
| 90 | ok. 30% | ok. 9% |
| 158 (wszystko naraz) | ok. 17% | ok. 3% |

Rachunek przybliżony (równe wagi, bez powtórek) – do sprawdzenia przez Analityka. Wniosek: combo trzeba opierać na rodzinach i stanach (tesla, spowolnienie, Podejrzenie), nie na parach dwóch konkretnych perków.

**Proponowany rozkład rzadkości:**

| Rzadkość | Udział w puli 60 | Waga w ofercie |
| --- | --- | --- |
| zwykły | 33 (55%) | 65% |
| rzadki | 21 (35%) | 30% |
| legendarny | 6 (10%) | 5% (ok. 1,5 obejrzanego na przebieg) |

Dodatkowo: na 1. piętrze bez legendarnych; po hordzie kończącej piętro jedno z 3 miejsc co najmniej rzadkie. Rozkład w tym dokumencie: zwykłych 68, rzadkich 69, legendarnych 21.

## Wzorce z innych gier

Skrót z badania Badacza (27.12; źródła to streszczenia z wyszukiwarki, stron nie otwierano, więc traktuj jako inspirację, nie fakty). Bierzemy zasady działania, nie przedmioty, nazwy ani ikony.

1. **Przedmiot zmienia zasadę, nie tylko procent** (transformator: „X działa też jako Y”).
2. **Nakładacz i wykorzystywacz stanu:** jeden perk spowalnia, drugi karze spowolnionych. Każda połówka działa też osobno.
3. **Zestaw z progiem** (premia za N z jednej rodziny) z widocznym licznikiem.
4. **Skalowanie od liczby** (liniowo, z sufitem): zabici, puste gniazda, podpisy.
5. **Tagi zamiast par:** perk łączy się przez rodzinę, stan, symbol, walutę albo firmę, nie przez nazwę innego perka.
6. **Moc z ceną znaną z góry** i wada wypisana liczbą.
7. **Mało miejsc i wymiana:** limit mniejszy niż liczba wyborów.
8. **Pula warunkowa z jawnym powodem:** perk rodziny lub firmy widać tylko, gdy ma sens; jedno miejsce może być „zaproszeniem” spoza buildu.
9. **Frakcje różnią się czasownikiem i rytmem, nie liczbami:** Siarka „bierz teraz, zapłać później” (większy rozrzut), NIMB „pilnuj i nie wydawaj” (pewność). Głębsza pula za kolejne podpisy.
10. **Nagroda za mieszanie stron** – nieliczna i mocna.
11. **Mnożniki rzadko i wysoko w rzadkości;** dwa filary (pułapki, automat) łączyć rzadko, ale głośno.

Błędy, których unikać: perk martwy bez połówki, który mimo to wypada w ofercie; perk zawsze najlepszy; combo zależne od kolejności losowych zdarzeń; ukryte korekty szczęścia; rozrost puli bez filtra.

## Tabela zbiorcza

Razem 158. Wykonalne dziś: 24 tak, 9 tak (sprawdzić), 21 częściowo, 104 nie.

| Nr | Nazwa (PL / EN) | Grupa | Rzadkość | Jedno zdanie | Dziś |
| --- | --- | --- | --- | --- | --- |
| 1 | Druk przewodzący / Conductive Form | Combo | rzadki | Stwory naznaczone Piętnem przewodzą: piorun Kondensatora Strachu przeskakuje na nie o 2 cele dalej i nie traci siły. | nie |
| 2 | Sól w ranach / Salt in the Wounds | Combo | zwykły | Pompa Solna zostawia sól: trafiony stwór jest przez 3 s spowolniony o 25%. | nie |
| 3 | Dzwonek na obiad / Dinner Bell | Combo | rzadki | Każde uderzenie Dzwonnicy liczy się też jako Piętno: stwory osłabione biorą od zaklęć o 30% więcej. | nie |
| 4 | Recykling iskier / Spark Recycling | Combo | zwykły | Każdy rzucony Piorun naprawia wszystkie pułapki o 5% życia. | nie |
| 5 | Nadgodziny płatne z góry / Prepaid Overtime | Combo | rzadki | Nadgodziny działają też jako Rozruch: poza +3 s pułapki pracują 2 razy szybciej przez 4 s. | tak |
| 6 | Utylizacja przez transport / Disposal by Relocation | Combo | legendarny | Stwór pod Klatką Rezonansu ginie jak pod Separatorem: przy 25% życia lub mniej umiera i daje 8 Dusz. | nie |
| 7 | Tarcza jako broń / Offensive Shielding | Combo | rzadki | Pułapki pod tarczą Projektora Sigili oddają 100% zablokowanych obrażeń bijącemu stworowi. | nie |
| 8 | Wrzutka do akt / Filed Under Burning | Combo | zwykły | Każde zabójstwo przez Piec Oczyszczenia liczy się podwójnie w Archiwum Grzechów. | nie |
| 9 | Waluta w obu kieszeniach / Double Pocket | Combo | rzadki | Linia Dusz na automacie przygotowawczym wypłaca też monety: 30% tej samej liczby; i odwrotnie. | nie |
| 10 | Nierzetelna księgowość / Off-the-Books Pull | Combo | legendarny | Stawka 4x automatu bitewnego działa jak 2 kręcenia: płacisz 20 Dusz, a druga para bębnów też ładuje komory z siłą x2,5. | nie |
| 11 | Akta zbiorcze / Consolidated Files | Combo | zwykły | Za każde 10 zabitych stworów na piętrze pułapki biją o 3% mocniej (do 30%). | nie |
| 12 | Pełna obsada / Fully Staffed | Combo | zwykły | Każda postawiona pułapka daje wszystkim pułapkom +4% obrażeń (do 12 gniazd). | nie |
| 13 | Zamówienie hurtowe / Bulk Order | Combo | rzadki | Każda kolejna pułapka z tej samej rodziny kosztuje o 10% mniej i bije o 5% mocniej (do 4 kopii). | częściowo |
| 14 | Zegar premiowy / Bonus Clock | Combo | rzadki | Za każde 100 monet wydanych w Sklepie zyskujesz +5 s na zegarze (do +30 s na piętro). | nie |
| 15 | Kolejka do okienka / Window Queue | Combo | zwykły | Za każdego stwora czekającego przy jednej pułapce ta pułapka bije o 8% mocniej (do 40%). | nie |
| 16 | Praca na akord / Piecework | Combo | zwykły | Każde 3 wygrane linie na automacie dają +1 Zawór. | nie |
| 17 | Specjalista na etacie / Sole Specialist | Combo | legendarny | Twoja jedyna pułapka jednego typu bije o 60% mocniej, ale każda jej kopia tego samego typu odbiera po 20%. | nie |
| 18 | Zaległe odsetki / Overdue Interest | Combo | zwykły | Spowolnione i unieruchomione stwory biorą o 25% więcej obrażeń. | nie |
| 19 | Debet służbowy / Company Overdraft | Combo | rzadki | Sklep sprzedaje na kredyt do -150 monet; dopóki jesteś na minusie, pułapki biją o 25% mocniej. | nie |
| 20 | Premia za szkodę / Walking Wounded Bonus | Combo | rzadki | Pułapka poniżej 50% życia pracuje o 30% szybciej. | nie |
| 21 | Zmiana na czarnej liście / Blacklisted Shift | Combo | rzadki | Za każde 25% Podejrzenia pułapki biją o 4% mocniej (do +24% przy 150%). | nie |
| 22 | Zysk z opóźnienia / Delay Dividend | Combo | zwykły | Każdy Tykacz, który dojdzie do pułapki, ładuje wszystkie komory automatu bitewnego o 1. | nie |
| 23 | Licencja na prąd / Live Wire License | Combo | zwykły | Pułapki Tesli kosztują o 20% mniej. Komplet Działu Spięć: piorun Kondensatora skacze o 1 raz więcej, Wyładowanie tłumu co 4 uderzenia zamiast 5. | częściowo |
| 24 | Przepięcie kontrolowane / Controlled Surge | Combo | zwykły | Pułapki Tesli pracują o 12% szybciej. Komplet: ich trafienia mają 10% szans na spowolnienie o 30% na 2 s. | tak |
| 25 | Uziemienie przez kadry / Grounded via HR | Combo | rzadki | Pioruny z automatu są silniejsze o 50%. Komplet: rzucony Piorun uruchamia też wszystkie pułapki Tesli na raz. | nie |
| 26 | Umowa zbiorowa z duchami / Collective Bargaining | Combo | zwykły | Pułapki widmowe kosztują o 20% mniej. Komplet Spółdzielni: unieruchomiony stwór po śmierci daje 5 Dusz. | częściowo |
| 27 | Łatanie ektoplazmą / Ecto Patching | Combo | zwykły | Destylator Ektoplazmy leczy o 50% więcej. Komplet: leczy też siebie i nie ma limitu zasięgu. | nie |
| 28 | Zwolnienie z pracy / Terminal Leave | Combo | legendarny | Każdy stwór ginący od pułapki widmowej ma 10% szansy wrócić jako duch i przez 6 s bić obok. Komplet: szansa 25% i duch bije 2 razy mocniej. | nie |
| 29 | Drobne z szuflady / Petty Cash Drawer | Automaty | zwykły | Kręcenie automatem przygotowawczym kosztuje 8 monet zamiast 10. | nie |
| 30 | Reklamacja uwzględniona / Claim Accepted | Automaty | zwykły | Po 3 kręceniach bez wygranej z rzędu dostajesz zwrot 20 monet. | nie |
| 31 | Premia za passę / Streak Bonus | Automaty | zwykły | Trzecia wygrana z rzędu na automacie daje 2 Zawory. | tak |
| 32 | Audyt krzyżowy / Cross Audit | Automaty | zwykły | Dwie lub więcej linii w jednym kręceniu daje dodatkowo 15 Dusz. | tak |
| 33 | Okienko numer cztery / Window No. Four | Automaty | rzadki | Linią są też cztery rogi: 4 takie same symbole w rogach płacą ×2. | nie |
| 34 | Teczka personalna / Personnel File | Automaty | rzadki | Wybierasz symbol: trafia się o 50% częściej i jego linie płacą +25%. | nie |
| 35 | Etat zlikwidowany / Symbol Retired | Automaty | rzadki | Usuwasz z bębnów jeden symbol na stałe; reszta trafia się częściej. | nie |
| 36 | Dziurkacz / Hole Punch | Automaty | rzadki | Po każdej wygranej fali przez 2 kręcenia jedno losowe pole staje się Pieczęcią. | tak |
| 37 | Druga karta zegarowa / Double Punch Card | Automaty | rzadki | Po wejściu w bonus dostajesz 2 darmowe kręcenia bonusowe zamiast 1. | nie |
| 38 | Zasiłek dla widza / Spectator Allowance | Automaty | zwykły | Dwie czaszki gdziekolwiek na siatce (bez linii) dają 15 monet. | nie |
| 39 | Premia z funduszu socjalnego / Welfare Fund Payout | Automaty | zwykły | Każde wejście w bonus daje też 25 Dusz. | tak |
| 40 | Kopia dla archiwum / Archive Copy | Automaty | legendarny | Co 10. kręcenie przygotowawcze wypłaca się dwa razy. | nie |
| 41 | Umowa o dzieło z maszyną / Machine Contractor | Automaty | legendarny | Wypłaty linii +50%, ale pułapki biją o 20% słabiej. | nie |
| 42 | Recykling ektoplazmy / Ectoplasm Recycling | Automaty | zwykły | Każde rzucone zaklęcie zwraca 2 Dusze. | tak |
| 43 | Tania kadra / Budget Staffing | Automaty | zwykły | Piorun potrzebuje 4 symboli zamiast 5. | nie |
| 44 | Stempel na piorunie / Stamped Lightning | Automaty | zwykły | Po Piorunie wszystkie stwory na sali są naznaczone przez 4 s. | tak (sprawdzić) |
| 45 | Dym po godzinach / After-Hours Fumes | Automaty | rzadki | Rozruch zostawia na sali dym na 3 s: 20 obrażeń na sekundę i stwory o 30% wolniejsze. | tak |
| 46 | Serwis w pakiecie / Bundled Maintenance | Automaty | zwykły | Czyszczenie ogólne naprawia też wszystkie pułapki. | tak |
| 47 | Kara umowna / Contract Penalty | Automaty | rzadki | Po każdym Wybuchu do końca fali za zabitego stwora dostajesz 1 Duszę. | tak (sprawdzić) |
| 48 | Podwójne etaty / Double Shifts | Automaty | rzadki | Kręcenie, które rzuca 2 zaklęcia naraz, daje też 4 Zawory. | nie |
| 49 | Zawyżone normy / Inflated Quota | Automaty | rzadki | Trzy takie same symbole w linii dają w komorze +2 dodatkowe. | nie |
| 50 | Przeniesienie budżetu / Budget Carryover | Automaty | zwykły | Symbole nad próg komory nie przepadają, gdy zaklęcie czeka na klik – do 4 sztuk. | nie |
| 51 | Trzymane na bossa / Held for Management | Automaty | rzadki | Zaklęcie odpalone ręcznie przyspiesza wszystkie pułapki ×1,4 na 5 s. | tak |
| 52 | Kurier ze spustem / Trigger Courier | Automaty | legendarny | Dostajesz od razu obie części ręcznego spustu i 30 Dusz. | tak |
| 53 | Wysoka stawka, niska pensja / High Stakes, Low Pay | Automaty | rzadki | Stawka 3 kosztuje 15 Dusz zamiast 20 i nadal przeładowuje komory. | nie |
| 54 | Krwiobieg Dusz / Soul Circulation | Automaty | legendarny | Każdy zabity stwór daje 1 Duszę, ale przy zabiciu przez pułapkę tylko co drugi. | nie |
| 55 | Wszystko na jedną kartę / All In on Automation | Automaty | legendarny | Zaklęcia obrażające biją +60% za każde puste gniazdo powyżej 6 (maks. +360%), pułapki bez zmian. | nie |
| 56 | Odsetki od bezczynności / Idle Interest | Automaty | zwykły | Na starcie każdej fali komora Piorun dostaje 2 symbole. | nie |
| 57 | Zaliczka na bitwę / Battle Advance | Automaty | zwykły | Na starcie fali dostajesz 5 Dusz (jedno kręcenie). | tak |
| 58 | Przegląd na papierze / Paper Inspection | Pułapki | zwykły | Pułapki mechaniczne uderzają o 12% częściej, ale ich budowa kosztuje 20% więcej. | tak |
| 59 | Solona posadzka / Brined Floor | Pułapki | rzadki | Pompa solna moczy trafione stwory na 4 s; pułapki tesla zadają zmoczonym o 35% więcej. | nie |
| 60 | Wycieraczka przed gabinetem / Doormat Policy | Pułapki | zwykły | Uderzenie pułapki mechanicznej cofa stwora na drodze o 40 px (bossa o 10 px). | nie |
| 61 | Transformator na akord / Piecework Transformer | Pułapki | zwykły | Pułapki tesla uderzają o 15% częściej, ale wyłączenie przez stwora trwa na nich 1,5 s dłużej. | częściowo |
| 62 | Przewód do sąsiada / Extension Cord | Pułapki | rzadki | Piorun Kondensatora strachu skacze na 2 stwory więcej, jeśli pierwszy cel jest spowolniony albo zatrzymany. | nie |
| 63 | Etat dla widma / Ghost on Payroll | Pułapki | zwykły | Pułapki widmowe działają o 15% częściej, a Kompresor mgły ma o 30% więcej życia. | częściowo |
| 64 | Wypis z celi / Release Papers | Pułapki | rzadki | Stwór wypuszczony z Klatki rezonansu przez 6 s dostaje o 30% więcej obrażeń. | nie |
| 65 | Segregator spraw zamkniętych / Closed Cases Binder | Pułapki | zwykły | Pieczęcie budujesz 30% taniej, a Archiwum grzechów może urosnąć do 70% zamiast 50%. | częściowo |
| 66 | Pieczątka z datownikiem / Date Stamp | Pułapki | zwykły | Niewrażliwość z Generatora pieczęci trwa o 2 s dłużej. | nie |
| 67 | Biurko przy wejściu / Front Desk | Pułapki | zwykły | Pułapka przy czynnym wejściu zadaje o 30% więcej, ale stwory biją ją o 25% mocniej. | nie |
| 68 | Gabinet w głębi / Back Office | Pułapki | zwykły | Pułapka z dala od czynnych wejść ma o 20% większy zasięg. | nie |
| 69 | Praca zdalna / Remote Work | Pułapki | rzadki | Pułapka, która nie ma innej pułapki w promieniu 320 px, zadaje o 45% więcej obrażeń. | nie |
| 70 | Open space / Open Plan Office | Pułapki | zwykły | Pułapka z co najmniej 2 sąsiadkami w zasięgu 320 px uderza o 15% częściej; cios w nią rani też sąsiadki za 10%. | nie |
| 71 | Komisja międzydziałowa / Interdepartmental Committee | Pułapki | rzadki | Gdy stoją pułapki z 4 różnych rodzin, wszystkie zadają o 25% więcej. | nie |
| 72 | Jeden dział, jedna linia / One Department Line | Pułapki | legendarny | Gdy stoją 4 pułapki jednej rodziny, uderzają o 30% częściej, a pozostałe o 20% rzadziej. | nie |
| 73 | Delegacja służbowa / Business Trip | Pułapki | zwykły | Pułapka przeniesiona przed falą przez jej pierwsze 12 s uderza o 50% częściej. | nie |
| 74 | Łańcuch podległości / Chain of Command | Pułapki | zwykły | Pułapki wspierające mają o 120 px większy zasięg. | nie |
| 75 | Tani serwisant / Discount Repairman | Pułapki | zwykły | Naprawa pułapek kosztuje o 40% mniej Zaworów. | nie |
| 76 | Gwarancja do pierwszej kontroli / Warranty Until Audit | Pułapki | rzadki | Gdy na salę wchodzi boss, wszystkie pułapki naprawiają się do pełna. | tak (sprawdzić) |
| 77 | Plakat BHP / Safety Poster | Pułapki | zwykły | Wyłączenia pułapek trwają 2 s zamiast 3, a spowolnienie wynosi 25% zamiast 40%. | nie |
| 78 | Karta zegarowa pod kluczem / Locked Time Clock | Pułapki | rzadki | Tykacz kradnie 1 s zamiast 2 s, a jego zabicie daje 10 monet. | częściowo |
| 79 | Koniec przerwy / Break's Over | Pułapki | zwykły | Gdy Tykacz ukradnie czas, wszystkie pułapki przez 5 s uderzają o 25% częściej. | tak (sprawdzić) |
| 80 | Płatny przestój / Paid Downtime | Pułapki | zwykły | Za każde wyłączenie pułapki przez stwora dostajesz 2 Dusze. | tak (sprawdzić) |
| 81 | Licznik okrążeń / Lap Counter | Pułapki | zwykły | Za każde okrążenie sali stwór dostaje o 10% więcej obrażeń (najwyżej 30%). | nie |
| 82 | Teczka na audytora / Dirt on the Auditor | Pułapki | rzadki | Boss wchodzi napiętnowany: przez 20 s dostaje o 30% więcej obrażeń. | tak (sprawdzić) |
| 83 | Kontrola krzyżowa / Cross-Examination | Pułapki | rzadki | Boss dostaje o 10% więcej obrażeń za każdą rodzinę pułapek na sali (najwyżej 40%). | nie |
| 84 | Ugoda z audytorem / Settlement with the Auditor | Pułapki | legendarny | Boss nie niszczy pułapek, tylko wyłącza je na 4 s, ale ma o 25% więcej życia. | nie |
| 85 | Centrala / Head Office | Pułapki | legendarny | Wszystkie pułapki sięgają całej sali, ale zadają o 40% mniej obrażeń. | częściowo |
| 86 | Gruby Piasek / COARSE SAND | Pasywne / klasy | zwykły | Każde dolanie czasu z automatu daje o 2 s więcej. | nie |
| 87 | Zamek na Zegarze / CLOCK LOCKBOX | Pasywne / klasy | rzadki | Wszystko, co zabiera czas, zabiera o 50% mniej. | nie |
| 88 | Rozliczenie Nadgodzin / OVERTIME CLAIM | Pasywne / klasy | rzadki | Zabity mini-boss dolewa 25 s zamiast 10 s, ale piętra są o 5% krótsze. | częściowo |
| 89 | Dodatek za Posprzątanie / CLEANUP ALLOWANCE | Pasywne / klasy | zwykły | Po każdej wyczyszczonej fali dostajesz 20 monet. | tak |
| 90 | Skraplacz Biurowy / DESK CONDENSER | Pasywne / klasy | zwykły | Przed każdą falą dostajesz 5 Dusz za każdy kryształ włożony w pułapkę, najwyżej 25. | nie |
| 91 | Lokata Zakładowa / COMPANY DEPOSIT | Pasywne / klasy | legendarny | Przy wejściu na nowe piętro dostajesz 20% odsetek od posiadanych monet, najwyżej 150. | nie |
| 92 | Hurtownik / BULK BUYER | Pasywne / klasy | zwykły | Wszystko w Sklepie i budowa pułapek kosztują 15% mniej. | tak (sprawdzić) |
| 93 | Lewy Magazynier / CROOKED STOREKEEPER | Pasywne / klasy | rzadki | Sklep ma 1 towar więcej, a pierwsze odnowienie na każdym piętrze jest za darmo. | nie |
| 94 | Uszczelka z Demona / DEMON GASKET | Pasywne / klasy | rzadki | Destylacja w Alembiku ma o 10 punktów większą szansę, ale sączenie trwa o 25% dłużej. | częściowo |
| 95 | Księgowość Kamieni / STONE LEDGER | Pasywne / klasy | rzadki | Za każdy inny rodzaj kryształu w pułapkach wszystkie pułapki biją o 6% mocniej. | nie |
| 96 | Kawa dla Kontrolera / INSPECTOR'S COFFEE | Pasywne / klasy | zwykły | Każda wizyta kontrolera wypłaca 80 monet i 20 Dusz. | tak |
| 97 | Skażona Pieczątka / TAINTED STAMP | Pasywne / klasy | legendarny | Każde 50% Podejrzenia daje pułapkom +12% obrażeń, ale Podejrzenie rośnie od razu o 25%. | nie |
| 98 | Uniwersalny Klucz / MASTER KEY | Pasywne / klasy | zwykły | Linia Kluczy na automacie daje dodatkowo 2 Zawory. | częściowo |
| 99 | Deszcz Zaworów / VALVE RAIN | Pasywne / klasy | rzadki | Gdy pułapka się zepsuje, dostajesz z powrotem 3 Zawory, a wszystkie pułapki biją 25% szybciej przez 8 s. | tak |
| 100 | Akcjonariusz / SHAREHOLDER | Pasywne / klasy | legendarny | Za wykonane zlecenie dostajesz o 25% więcej Udziałów, ale piętra są o 8% krótsze. | tak (sprawdzić) |
| 101 | Okres Próbny / PROBATION | Pasywne / klasy | zwykły | Darmowe kręcenie ładuje się po 3 pustych obrotach zamiast po 5. | nie |
| 102 | Sumienny Pracownik / MODEL EMPLOYEE | Pasywne / klasy | rzadki | Darmowe kręcenie płaci podwójnie. | nie |
| 103 | Wszechstronne Szkolenie / CROSS-TRAINING | Pasywne / klasy | rzadki | Za każdą inną rodzinę pułapek w sali fala płaci 10 monet i 3 Dusze więcej. | nie |
| 104 | Premia za Fumigację / FUMIGATION BONUS | Pasywne / klasy | zwykły | Każde Czyszczenie ogólne wypłaca 60 monet. | tak (sprawdzić) |
| 105 | Gęsta Mieszanka / THICK BLEND | Pasywne / klasy | rzadki | Komora Czyszczenia napełnia się po 5 symbolach zamiast po 8. | nie |
| 106 | Umowa Utylizacyjna / DISPOSAL CONTRACT | Pasywne / klasy | rzadki | Po zabitym bossie dostajesz 8 Zaworów i 100 monet, ale pułapki widmowe kosztują o 25% więcej. | tak |
| 107 | Protokół Ocalenia / SALVATION PROTOCOL | Pasywne / klasy | zwykły | Każde odebranie z Alembiku daje 30 Dusz i 2 Zawory oprócz kryształu. | tak |
| 108 | Czuły Detektor / SENSITIVE DETECTOR | Pasywne / klasy | rzadki | Symbol Ducha pada na bębnach przygotowawczych o 50% częściej, symbol Korony o 50% rzadziej. | nie |
| 109 | Pokuta Odliczona / PENANCE DEDUCTED | Pasywne / klasy | legendarny | Kręcenie w walce kosztuje o 40% mniej Dusz. | nie |
| 110 | Poduszka Ryzyka / RISK CUSHION | Pasywne / klasy | rzadki | Jeden pusty obrót nie przerywa gorącej serii; przerywają ją dopiero dwa z rzędu. | nie |
| 111 | Podbita Stawka / RAISED STAKES | Pasywne / klasy | legendarny | Gorąca seria rośnie do ×7 zamiast ×5, ale obrót kosztuje 15 monet zamiast 10. | nie |
| 112 | Fart Urzędowy / CERTIFIED LUCK | Pasywne / klasy | zwykły | Każdy rzut monetą, wygrany albo przegrany, daje 80 monet. | tak |
| 113 | Druga Zmiana / SECOND SHIFT | Pasywne / klasy | rzadki | Powtórzony obrót dolewa czas z Klepsydr razy 3. | nie |
| 114 | Krótsza Sprężyna / SHORT SPRING | Pasywne / klasy | zwykły | Powtórka ładuje się po 6 obrotach zamiast po 8. | nie |
| 115 | Jawne Akta Czasu / TIME AUDIT | Pasywne / klasy | legendarny | Zegar piętra płynie o 10% wolniej, ale Podejrzenie rośnie od razu o 50%. | częściowo |
| 116 | Premia za szkodliwe warunki / Hazard Pay | Siarka | zwykły | Pułapki biją o 20% mocniej. Po każdej fali tracisz 4 s. | tak |
| 117 | Zaliczka krwią / Blood Advance | Siarka | zwykły | Od ręki 200 monet. Za 120 s walki tracisz 35 s. | tak |
| 118 | Cięcie kosztów BHP / Safety Cutbacks | Siarka | zwykły | Pułapki pracują o 15% szybciej. Po każdej fali każda traci 8% zdrowia. | nie |
| 119 | Donos na samego siebie / Self-Report | Siarka | zwykły | Za każdą wizytę kontrolera dostajesz 120 monet i 4 Zawory. Podejrzenie +30%. | częściowo |
| 120 | Palacz na etacie / Furnace Stoker | Siarka | zwykły | Zabity stwór ma 10% szansy dać 1 Duszę. Życie stworów +8%. | nie |
| 121 | Umowa śmieciowa / Disposable Contract | Siarka | zwykły | Budowa i Sklep tańsze o 20%. Każda nowa pułapka zaczyna z 75% zdrowia. | częściowo |
| 122 | Krótki lont / Short Fuse | Siarka | zwykły | Zaklęcia potrzebują o 1 symbol mniej. Każde rzucone zabiera 2 s. | częściowo |
| 123 | Kreatywna księgowość / Creative Accounting | Siarka | zwykły | +10 Zaworów od ręki. Za 180 s walki Podejrzenie +50%. | częściowo |
| 124 | Odsetki karne / Penalty Interest | Siarka | rzadki | Za każdy spłacony Dług pułapki biją o 12% mocniej na stałe. | nie |
| 125 | Mięsny bezpiecznik / Meat Fuse | Siarka | rzadki | Gdy pułapka pada, wszystkie stwory dostają 150 obrażeń (razy mnożnik piętra). | tak |
| 126 | Nadgodziny bez zapłaty / Unpaid Overtime | Siarka | rzadki | Nadgodziny zamiast czasu dają +60% obrażeń pułapek na 8 s. Każde Nadgodziny −3 s. | nie |
| 127 | Gorące akta / Hot File | Siarka | rzadki | Za każde 30% Podejrzenia pułapki biją o 8% mocniej. | nie |
| 128 | Skup organów / Organ Buyback | Siarka | rzadki | Po fali możesz oddać 20 s za 150 monet i 25 Dusz (raz na piętro). | nie |
| 129 | Likwidacja stanowiska / Position Eliminated | Siarka | rzadki | Przed bossem rozbierz najsłabszą pułapkę: pozostałe biją o 35% mocniej w tej walce. | nie |
| 130 | Siarkowe opary / Sulphur Fumes | Siarka | rzadki | Czyszczenie zadaje 2× obrażenia, ale Twoje pułapki w dymie tracą 10% zdrowia. | nie |
| 131 | Konsolidacja zadłużenia / Debt Consolidation | Siarka | rzadki | Wszystkie Długi płacisz dopiero przy bossie, za to o 25% większe. | nie |
| 132 | Palenie w kotle / Burn the Books | Siarka | rzadki | Kręcenie bojowe bez Dusz kosztuje 6 s i ładuje komory podwójnie. | nie |
| 133 | Udział w wyrzutach sumienia / Guilt Dividend | Siarka | rzadki | Udziały za wygrane zlecenie +30%. Życie bossów +20%. | częściowo |
| 134 | Immunitet przez wpłatę / Paid Immunity | Siarka | rzadki | Wizytę kontrolera możesz spłacić 40 s czasu zamiast rozporządzenia. | nie |
| 135 | Prokura Samego Dołu / Power of Attorney | Siarka | legendarny | Pułapki biją 2× mocniej. Każda fala zabiera na stałe 1 Gniazdo albo 30 s. | częściowo |
| 136 | Czyste biurko / Clean Desk | NIMB | zwykły | Fala bez zniszczonej i wyłączonej pułapki daje +30 monet. | nie |
| 137 | Przegląd okresowy / Scheduled Inspection | NIMB | zwykły | Po każdej fali najsłabsza pułapka odzyskuje 25% zdrowia. | nie |
| 138 | Cisza w pracy / Quiet Hours | NIMB | zwykły | Stwory spowalniają i wyłączają pułapki o 40% krócej. | nie |
| 139 | Druk w trzech kopiach / Triplicate | NIMB | zwykły | Co 3. kręcenie przygotowawcze jest darmowe. | nie |
| 140 | Polisa od ognia / Fire Policy | NIMB | zwykły | Pierwsza zniszczona pułapka na piętrze wraca z 50% zdrowia. | częściowo |
| 141 | Sterylne narzędzia / Sterile Tools | NIMB | zwykły | Nietknięta pułapka (100% zdrowia) bije o 20% mocniej. | nie |
| 142 | Dieta bezgotówkowa / Cashless Fast | NIMB | zwykły | Jeśli w Sklepie nic nie kupisz, dostajesz 2 Zawory i 15 Dusz. | nie |
| 143 | Passa bez szkód / Claim-Free Record | NIMB | rzadki | Każda czysta fala z rzędu: +8% obrażeń pułapek, maks. +40%. Uszkodzenie zeruje. | nie |
| 144 | Odroczony wyrok / Stay of Execution | NIMB | rzadki | Fala, w której nie klikniesz żadnej umiejętności, zostawia w każdej komorze +2 symbole. | nie |
| 145 | Skarbiec pokory / Vault of Modesty | NIMB | rzadki | Za każde 100 niewydanych monet pułapki biją o 6% mocniej (maks. 30%). | nie |
| 146 | Bierzmowanie pieczęci / Sealed Blessing | NIMB | rzadki | Rodzina Pieczęci otwarta od ręki, a jej budowa tańsza o 30%. | tak |
| 147 | Wolne krzesło / Vacant Chair | NIMB | rzadki | Każde puste Gniazdo daje +4% obrażeń pułapek (maks. +32%). | nie |
| 148 | Likwidacja szkody / Settlement | NIMB | rzadki | Gdy Tykacz ukradnie Ci czas, dostajesz za każdą sekundę 3 Dusze. | tak |
| 149 | Kwarantanna / Quarantine | NIMB | rzadki | Pierwsze 3 s każdej fali stwory idą o 50% wolniej i nie mogą bić pułapek. | nie |
| 150 | Rozgrzeszenie kwartalne / Quarterly Absolution | NIMB | rzadki | Po każdym mini-bossie Podejrzenie spada o 60%. Kosztuje 40 Dusz, inaczej nic. | nie |
| 151 | Mur dobrej woli / Goodwill Wall | NIMB | rzadki | Raz na falę wszystkie pułapki są nietykalne przez 4 s (przycisk). | nie |
| 152 | Wzorowa dokumentacja / Immaculate Records | NIMB | rzadki | Kontroler przy Podejrzeniu poniżej 100% daje Ci 3 Zawory zamiast rozporządzenia. | nie |
| 153 | Polisa na życie wieczne / Eternal Life Policy | NIMB | legendarny | Pułapki nie mogą zostać zniszczone, a boss dostaje 25% więcej obrażeń. Nie możesz już nic rozebrać ani przenieść. | częściowo |
| 154 | Podwójna księgowość / Double Entry | Rozdarte | rzadki | Każda strata czasu z umowy lub perka daje 2 monety za sekundę. | nie |
| 155 | Dwóch przełożonych / Two Bosses | Rozdarte | rzadki | +8% obrażeń pułapek za każdą podpisaną umowę, obu firm. | nie |
| 156 | Mediacja / Arbitration | Rozdarte | rzadki | Na drzwiach firmy widzisz 1 druk więcej (4 zamiast 3). | nie |
| 157 | Niezależny audytor / Independent Auditor | Rozdarte | rzadki | Zaklęcia rzucają się 2 razy, gdy padnie co 4. z nich. | nie |
| 158 | Wolny strzelec obu dworów / Free Agent | Rozdarte | legendarny | +25% Udziałów i +20% obrażeń przeciw bossom, dopóki nikt Cię nie ma na własność. | częściowo |

## I. Combo i synergie

Transformatory (nr „Druk przewodzący” (nr 1)–„Nierzetelna księgowość” (nr 10)), perki rosnące od liczby, wada w zaletę i dwa zestawy po 3.

### A. Transformatory: X działa teraz także jako Y

#### 1. **Druk przewodzący** / Conductive Form — rzadki

- **Opis:** Stwory naznaczone Piętnem przewodzą: piorun Kondensatora Strachu przeskakuje na nie o 2 cele dalej i nie traci siły.
- **Zasada:** trafienie łańcuchem w stwora ze stanem "naznaczony" -> limit skoków +2, ten skok zachowuje 100% siły (ROBOCZE).
- **Łączy się z:** zaklęcie Piętno (10 s okna); Kondensator Strachu z jego Wyładowaniem tłumu; kryształ Onyks w Kondensatorze (podwójny łańcuch).
- **Ryzyko / wada:** bez Kondensatora i Piętna perk nic nie robi; oferować tylko, gdy Kondensator stoi.
- **Dziś:** nie – nowy: `trap_vs_state_mod` (stan stwora zmienia parametry ataku).
- **Ikona:** druk z pieczątką, przez który idzie iskra.

#### 2. **Sól w ranach** / Salt in the Wounds — zwykły

- **Opis:** Pompa Solna zostawia sól: trafiony stwór jest przez 3 s spowolniony o 25%.
- **Zasada:** trafienie Pompy -> spowolnienie 25% na 3 s; nie sumuje się z Zegarem Pokuty, liczy się mocniejsze.
- **Łączy się z:** perk „Zaległe odsetki” (nr 18); Młyn Relikwii obok; kryształ Kwarc (częstsza sól).
- **Ryzyko / wada:** brak; to perk-łącznik.
- **Dziś:** nie – nowy: `trap_on_hit`.
- **Ikona:** solniczka z czerwoną etykietą inwentarzową.

#### 3. **Dzwonek na obiad** / Dinner Bell — rzadki

- **Opis:** Każde uderzenie Dzwonnicy liczy się też jako Piętno: stwory osłabione biorą od zaklęć o 30% więcej.
- **Zasada:** stwór osłabiony przez Dzwonnicę -> obrażenia z automatu bitewnego x1,3 (ROBOCZE).
- **Łączy się z:** Piorun i Czyszczenie ogólne; Dzwonnica z Głuchym dzwonem; kryształ Opal (zasięg).
- **Ryzyko / wada:** nic nie daje bez automatu bitewnego (bez Dusz).
- **Dziś:** nie – nowy: `trap_vs_state_mod`.
- **Ikona:** dzwon z numerem stolika.

#### 4. **Recykling iskier** / Spark Recycling — zwykły

- **Opis:** Każdy rzucony Piorun naprawia wszystkie pułapki o 5% życia.
- **Zasada:** zdarzenie `spell_cast` (id = bolt) -> naprawa 5% życia każdej pułapki (ROBOCZE).
- **Łączy się z:** zaklęcie Naprawa (dwa źródła łatania); perk „Premia za szkodę” (nr 20); Destylator Ektoplazmy.
- **Ryzyko / wada:** mało przy zdrowych pułapkach.
- **Dziś:** nie – nowy: `machines_repair_pct` (dziś `machines_repair_all` naprawia w całości).
- **Ikona:** piorun zwinięty w kształt klucza płaskiego.

#### 5. **Nadgodziny płatne z góry** / Prepaid Overtime — rzadki

- **Opis:** Nadgodziny działają też jako Rozruch: poza +3 s pułapki pracują 2 razy szybciej przez 4 s.
- **Zasada:** `spell_cast` (id = overtime) -> `machines_boost_timed` x2,0 na 4 s. Kto już ma Rozruch, czas się odświeża, nie mnoży.
- **Łączy się z:** Rozruch (8 symboli kontra 6, więc częściej jest któryś z dwóch); Święte Światło na bossie; perk „Zegar premiowy” (nr 14).
- **Ryzyko / wada:** brak; siła zależy od tego, jak często kręcisz za Dusze.
- **Dziś:** tak – `event_hook` na `spell_cast` z `where.id`, `machines_boost_timed`.
- **Ikona:** zegar kontrolny z kartą wbitą do góry nogami.

#### 6. **Utylizacja przez transport** / Disposal by Relocation — legendarny

- **Opis:** Stwór pod Klatką Rezonansu ginie jak pod Separatorem: przy 25% życia lub mniej umiera i daje 8 Dusz.
- **Zasada:** stwór unieruchomiony, którego życie spada do <= 25% -> śmierć, +8 Dusz. Boss odporny.
- **Łączy się z:** Klatka Rezonansu; Czyszczenie ogólne; perk „Kolejka do okienka” (nr 15).
- **Ryzyko / wada:** Dusze wracają do automatu bitewnego, może rozkręcić pętlę (do sprawdzenia przez Analityka).
- **Dziś:** nie – nowy: `status_execute`.
- **Ikona:** klatka z plombą i etykietą "do likwidacji".

#### 7. **Tarcza jako broń** / Offensive Shielding — rzadki

- **Opis:** Pułapki pod tarczą Projektora Sigili oddają 100% zablokowanych obrażeń bijącemu stworowi.
- **Zasada:** cios w osłoniętą pułapkę -> stwór dostaje tyle, ile pochłonęła tarcza (dziś pochłania część, resztę biorą pułapki).
- **Łączy się z:** Kompresor Mgły (ściąga bicie); perk „Deszcz Zaworów” (nr 99); Pancerz z opiłków Młyna.
- **Ryzyko / wada:** żeby działało, pułapka musi obrywać; słabnie w hordzie bez bijących.
- **Dziś:** nie – nowy: `reflect_absorbed`.
- **Ikona:** tarcza z lusterkiem i pieczęcią działu prawnego.

#### 8. **Wrzutka do akt** / Filed Under Burning — zwykły

- **Opis:** Każde zabójstwo przez Piec Oczyszczenia liczy się podwójnie w Archiwum Grzechów.
- **Zasada:** zabicie ogniem Pieca -> licznik Archiwum +2 zamiast +1; sufit Archiwum bez zmian.
- **Łączy się z:** Piec + Archiwum (obie rodziny Pieczęci, więc potrzebny Zestaw Pieczęci ze Sklepu); perk „Akta zbiorcze” (nr 11).
- **Ryzyko / wada:** działa tylko po kupieniu Zestawu Pieczęci i gdy stoi para.
- **Dziś:** nie – nowy: `kill_credit_mult` (z filtrem sprawcy).
- **Ikona:** teczka wsunięta do pieca.

#### 9. **Waluta w obu kieszeniach** / Double Pocket — rzadki

- **Opis:** Linia Dusz na automacie przygotowawczym wypłaca też monety: 30% tej samej liczby; i odwrotnie.
- **Zasada:** wygrana linia symbolu duszy lub klucza -> +30% wartości w monetach; linia monet, czaszki, korony -> +30% w Duszach (zaokrąglone do 1).
- **Łączy się z:** perk „Praca na akord” (nr 16); bonus czaszki (bębny bonusowe); seria gorąca automatu.
- **Ryzyko / wada:** ogólne przyspieszenie ekonomii; zachowuje obie ścieżki.
- **Dziś:** nie – nowy: `reel_line_side_pay`.
- **Ikona:** płaszcz z dwiema wypchanymi kieszeniami.

#### 10. **Nierzetelna księgowość** / Off-the-Books Pull — legendarny

- **Opis:** Stawka 4x automatu bitewnego działa jak 2 kręcenia: płacisz 20 Dusz, a druga para bębnów też ładuje komory z siłą x2,5.
- **Zasada:** pociągnięcie na stawce 3 (x4) -> po nim darmowe drugie losowanie o mocy stawki x2 (gain 2,5), bez przeciążenia.
- **Łączy się z:** perk „Recykling ektoplazmy” (nr 42); komory x2; zaklęcia o niskim progu (Piorun 5).
- **Ryzyko / wada:** przy stawce 4x i pustym zbiorniku nie ma czym grać; szansa i wynik bębnów jawne jak dziś.
- **Dziś:** nie – nowy: `battle_extra_pull`.
- **Ikona:** liczydło z dodatkowym drutem dorobionym taśmą.

### B. Perki rosnące od liczby czegoś

#### 11. **Akta zbiorcze** / Consolidated Files — zwykły

- **Opis:** Za każde 10 zabitych stworów na piętrze pułapki biją o 3% mocniej (do 30%).
- **Zasada:** licznik zabitych na piętrze; `trap_damage_mult` +0,03 za każde 10, sufit +0,30; zejście zeruje.
- **Łączy się z:** Archiwum Grzechów (dwie osobne szuflady); fale "swarm"; „Wrzutka do akt” (nr 8).
- **Ryzyko / wada:** na początku piętra nic; słabe przy mini-bossie bez eskorty.
- **Dziś:** nie – nowy: `scaled_stat_mod` (licznik: zabójstwa na piętrze).
- **Ikona:** segregator z rosnącym grzbietem.

#### 12. **Pełna obsada** / Fully Staffed — zwykły

- **Opis:** Każda postawiona pułapka daje wszystkim pułapkom +4% obrażeń (do 12 gniazd).
- **Zasada:** liczba pracujących pułapek x 4% -> `trap_damage_mult`; rozbiórka i zniszczenie od razu odejmują.
- **Łączy się z:** tanie pułapki (perk "Zamówienie hurtowe" 13); Destylator (utrzymuje liczbę); Gniazda w sali.
- **Ryzyko / wada:** kusi, by stawiać byle co; to kontra do stylu "jedna mocna pułapka" (patrz „Specjalista na etacie” (nr 17)).
- **Dziś:** nie – nowy: `scaled_stat_mod` (licznik: pułapki pracujące).
- **Ikona:** tablica zmianowa z pełnymi okienkami.

#### 13. **Zamówienie hurtowe** / Bulk Order — rzadki

- **Opis:** Każda kolejna pułapka z tej samej rodziny kosztuje o 10% mniej i bije o 5% mocniej (do 4 kopii).
- **Zasada:** n-ta pułapka rodziny (n >= 2) -> cena x(1 - 0,10(n-1)), sufit 0,70; każda pułapka tej rodziny +0,05(n-1) obrażeń, sufit +0,15.
- **Łączy się z:** stat `build_cost_mult_<rodzina>` już istnieje; 4 pułapki Tesli; „Licencja na prąd” (nr 23) (zestaw).
- **Ryzyko / wada:** ciągnie w jedną rodzinę, więc boss z jednym słabym punktem może wygrać.
- **Dziś:** częściowo – nowy: `scaled_stat_mod` (licznik: pułapki rodziny). Cena rodziny ma stat.
- **Ikona:** paleta skrzynek z jedną fakturą.

#### 14. **Zegar premiowy** / Bonus Clock — rzadki

- **Opis:** Za każde 100 monet wydanych w Sklepie zyskujesz +5 s na zegarze (do +30 s na piętro).
- **Zasada:** `counter_bought` -> suma wydanych monet; co pełne 100 -> +5 s, limit 6 razy na piętro.
- **Łączy się z:** Rabat pracowniczy (umowa NIMB, -30% cen), perk „Debet służbowy” (nr 19); Puszczanie krwi.
- **Ryzyko / wada:** czas jest życiem; sufit pilnuje, żeby nie było nieskończonego życia.
- **Dziś:** nie – nowy: `every_n` (licznik w `event_hook`); czas przez `add_sand_instant`.
- **Ikona:** karta zegarowa z wyciętą dziurką jak bon lojalnościowy.

#### 15. **Kolejka do okienka** / Window Queue — zwykły

- **Opis:** Za każdego stwora czekającego przy jednej pułapce ta pułapka bije o 8% mocniej (do 40%).
- **Zasada:** liczba stworów w promieniu `near_px` od pułapki x 8%, sufit 5.
- **Łączy się z:** Kompresor Mgły ściąga tłum; Wyładowanie tłumu Kondensatora; Pompa Solna.
- **Ryzyko / wada:** tłum przy pułapce to też większe bicie.
- **Dziś:** nie – nowy: `scaled_stat_mod` (licznik: stwory w zasięgu pułapki).
- **Ikona:** taśma z numerkami do okienka.

#### 16. **Praca na akord** / Piecework — zwykły

- **Opis:** Każde 3 wygrane linie na automacie dają +1 Zawór.
- **Zasada:** `reels_spun` -> licznik wygranych linii, co 3 -> +1 Zawór; limit 10 na piętro.
- **Łączy się z:** „Waluta w obu kieszeniach” (nr 9); bonusy czaszek; Świetlista procedura (umowa za Zawory).
- **Ryzyko / wada:** zależne od losu; limit pilnuje dochodu.
- **Dziś:** nie – nowy: `every_n` + liczba linii w zdarzeniu; wypłata przez `add_scrap`.
- **Ikona:** trzy zawory na sznurku.

#### 17. **Specjalista na etacie** / Sole Specialist — legendarny

- **Opis:** Twoja jedyna pułapka jednego typu bije o 60% mocniej, ale każda jej kopia tego samego typu odbiera po 20%.
- **Zasada:** 1 sztuka typu X w sali -> +60%; 2 sztuki -> +40% obie; 3 -> +20%; 4+ -> 0.
- **Łączy się z:** różne pułapki w mieszanej obronie (przeciwwaga dla 12 i 13); Kruszarka jako "młot"; kryształ Granat.
- **Ryzyko / wada:** sprzeczny z "Zamówieniem hurtowym"; gracz wybiera styl.
- **Dziś:** nie – nowy: `scaled_stat_mod` (ujemny krok, licznik: ten sam typ).
- **Ikona:** jedno biurko pod reflektorem.

### C. Wada w zaletę

#### 18. **Zaległe odsetki** / Overdue Interest — zwykły

- **Opis:** Spowolnione i unieruchomione stwory biorą o 25% więcej obrażeń.
- **Zasada:** stwór ze stanem "spowolniony" lub "unieruchomiony" -> obrażenia od pułapek x1,25 (z dowolnego źródła spowolnienia).
- **Łączy się z:** Zegar Pokuty, „Sól w ranach” (nr 2), Czyszczenie ogólne.
- **Ryzyko / wada:** to nie jest wada gracza, ale zamienia wadę powolnej walki (fala trwa długo) w zysk.
- **Dziś:** nie – nowy: `trap_vs_state_mod`.
- **Ikona:** weksel z narosłym szronem.

#### 19. **Debet służbowy** / Company Overdraft — rzadki

- **Opis:** Sklep sprzedaje na kredyt do -150 monet; dopóki jesteś na minusie, pułapki biją o 25% mocniej.
- **Zasada:** monety mogą zejść do -150; gdy < 0 -> `trap_damage_mult` x1,25; każda wypłata najpierw spłaca dług.
- **Łączy się z:** „Zegar premiowy” (nr 14) (czas za zakupy); Zaliczka (umowa Siarki); Upust w Sklepie.
- **Ryzyko / wada:** kto jest na debecie, nie może płacić za umowy z góry.
- **Dziś:** nie – nowy: `allow_debt` + `cond_stat_mod` z warunkiem "monety < 0" (cond_stat_mod jest tylko zapowiedziany).
- **Ikona:** karta płatnicza z czerwonym paskiem.

#### 20. **Premia za szkodę** / Walking Wounded Bonus — rzadki

- **Opis:** Pułapka poniżej 50% życia pracuje o 30% szybciej.
- **Zasada:** życie pułapki < 50% -> czas jej cyklu x0,70; naprawa znosi premię.
- **Łączy się z:** „Recykling iskier” (nr 4) (częściowa naprawa trzyma próg); Projektor Sigili; Pancerz z opiłków.
- **Ryzyko / wada:** łatwo stracić pułapkę; Naprawa (zaklęcie) znosi premię.
- **Dziś:** nie – nowy: `cond_stat_mod` z warunkiem na pułapkę.
- **Ikona:** trybik z plasterem.

#### 21. **Zmiana na czarnej liście** / Blacklisted Shift — rzadki

- **Opis:** Za każde 25% Podejrzenia pułapki biją o 4% mocniej (do +24% przy 150%).
- **Zasada:** `trap_damage_mult` +0,04 x floor(Podejrzenie / 25), sufit +0,24.
- **Łączy się z:** umowy Siarki (100% za podpis); Nadciśnienie (+25% obrażeń za -10 s co 90 s); wizyty kontrolera.
- **Ryzyko / wada:** to samo Podejrzenie zwiększa szansę na kontrolera, który może zabrać pułapkę albo perk.
- **Dziś:** nie – nowy: `scaled_stat_mod` (licznik: Podejrzenie).
- **Ikona:** teczka z pieczęcią "obserwowany" i płonącym rogiem.

#### 22. **Zysk z opóźnienia** / Delay Dividend — zwykły

- **Opis:** Każdy Tykacz, który dojdzie do pułapki, ładuje wszystkie komory automatu bitewnego o 1.
- **Zasada:** `time_stolen` -> +1 naładowanie każdej komory (czas i tak przepada).
- **Łączy się z:** Święte Światło i Kruszarka (pozwalają wybrać, czy zabić, czy wpuścić); Cewka + Klucz; Zakup Godziny (Fiolka) na odrobienie czasu.
- **Ryzyko / wada:** czas to życie; opłaca się tylko przy silnych zaklęciach.
- **Dziś:** nie – nowy: `battle_meter_add`.
- **Ikona:** budzik z wypłatą wsuniętą pod dzwonek.

### D. Zestawy po 3 (premia za komplet)

Komplet liczy tylko perki, nie pułapki. Oferta pokazuje „1/3” i „2/3”. Pierwsze trzy to „Dział Spięć” (tesla), następne trzy to „Spółdzielnia Widm”.

#### 23. **Licencja na prąd** / Live Wire License — zwykły

- **Opis:** Pułapki Tesli kosztują o 20% mniej. Komplet Działu Spięć: piorun Kondensatora skacze o 1 raz więcej, Wyładowanie tłumu co 4 uderzenia zamiast 5.
- **Zasada:** `build_cost_mult_tesla` x0,80; przy 3/3 (z „Przepięcie kontrolowane” (nr 24) i „Uziemienie przez kadry” (nr 25)) parametry łańcucha.
- **Łączy się z:** „Druk przewodzący” (nr 1), „Zamówienie hurtowe” (nr 13); kryształ Kwarc.
- **Ryzyko / wada:** bez kompletu to tylko rabat.
- **Dziś:** częściowo – rabat: tak; premia kompletu: nowy `set_bonus`.
- **Ikona:** wtyczka z plombą.

#### 24. **Przepięcie kontrolowane** / Controlled Surge — zwykły

- **Opis:** Pułapki Tesli pracują o 12% szybciej. Komplet: ich trafienia mają 10% szans na spowolnienie o 30% na 2 s.
- **Zasada:** `machine_cycle_mult_tesla` x0,88; przy 3/3 dodatek.
- **Łączy się z:** „Zaległe odsetki” (nr 18) (spowolnione biorą więcej); Zegar Pokuty; Święte Światło na bossie.
- **Ryzyko / wada:** bez kompletu słaby perk kręgosłupowy.
- **Dziś:** tak – (stat rodziny); dodatek: nowy `trap_on_hit` z szansą.
- **Ikona:** dwa bezpieczniki i kawałek drutu.

#### 25. **Uziemienie przez kadry** / Grounded via HR — rzadki

- **Opis:** Pioruny z automatu są silniejsze o 50%. Komplet: rzucony Piorun uruchamia też wszystkie pułapki Tesli na raz.
- **Zasada:** obrażenia zaklęcia bolt x1,5; przy 3/3: `spell_cast` (bolt) -> każda Tesla wykonuje 1 atak poza cyklem.
- **Łączy się z:** „Nadgodziny płatne z góry” (nr 5), „Recykling ektoplazmy” (nr 42); Cewka + Klucz (klik w odpowiedniej chwili); Onyks.
- **Ryzyko / wada:** komplet to mocny skok; do pomiaru, czy nie przekracza 1,8x.
- **Dziś:** nie – nowy: `spell_damage_mult` i `trap_fire_family`.
- **Ikona:** pieczątka kadr z piorunem.

#### 26. **Umowa zbiorowa z duchami** / Collective Bargaining — zwykły

- **Opis:** Pułapki widmowe kosztują o 20% mniej. Komplet Spółdzielni: unieruchomiony stwór po śmierci daje 5 Dusz.
- **Zasada:** `build_cost_mult_ecto` x0,80; przy 3/3 (z „Łatanie ektoplazmą” (nr 27) i „Zwolnienie z pracy” (nr 28)): `enemy_killed` z tym stanem -> +5 Dusz.
- **Łączy się z:** Klatka Rezonansu, „Utylizacja przez transport” (nr 6) i „Zaległe odsetki” (nr 18).
- **Ryzyko / wada:** bez kompletu tylko rabat.
- **Dziś:** częściowo – rabat tak; premia: nowy `set_bonus` i filtr stanu w `event_hook`.
- **Ikona:** transparent związkowy na prześcieradle.

#### 27. **Łatanie ektoplazmą** / Ecto Patching — zwykły

- **Opis:** Destylator Ektoplazmy leczy o 50% więcej. Komplet: leczy też siebie i nie ma limitu zasięgu.
- **Zasada:** siła naprawy x1,5; przy 3/3 cała sala.
- **Łączy się z:** „Deszcz Zaworów” (nr 99), „Premia za szkodę” (nr 20); Kompresor Mgły (który bierze bicie).
- **Ryzyko / wada:** bez Destylatora zbędny; oferować tylko z Destylatorem.
- **Dziś:** nie – nowy: `repair_power_mult` i `range_override`.
- **Ikona:** rolka taśmy izolacyjnej, która świeci.

#### 28. **Zwolnienie z pracy** / Terminal Leave — legendarny

- **Opis:** Każdy stwór ginący od pułapki widmowej ma 10% szansy wrócić jako duch i przez 6 s bić obok. Komplet: szansa 25% i duch bije 2 razy mocniej.
- **Zasada:** zabicie przez widmową pułapkę -> losowanie (strumień traps) -> duch na drodze, 40 obrażeń co 1 s przez 6 s; boss się nie zamienia.
- **Łączy się z:** Separator Dusz; Mgła (więcej zabójstw w jednym miejscu); „Pełna obsada” (nr 12).
- **Ryzyko / wada:** nowa mechanika sojusznika, najdroższa w wykonaniu z całej listy; procent widoczny na karcie.
- **Dziś:** nie – nowy: `summon_ally` (to nie jest `summon_next_victim`).
- **Ikona:** kartonik z rzeczami z biurka, z którego wystaje duch.

## II. Automaty

Automat przygotowawczy i bojowy. Znak [POD MASZYNĘ] = opłaca się grać pod automat.

### Automat przygotowawczy (monety)

#### 29. **Drobne z szuflady** / Petty Cash Drawer — zwykły

- **Opis:** Kręcenie automatem przygotowawczym kosztuje 8 monet zamiast 10.
- **Zasada:** Każde płatne kręcenie przygotowawcze: koszt −2 monety (minimum 4). Darmowe spiny i bonus bez zmian.
- **Łączy się z:** „Reklamacja uwzględniona” (tańsze serie pustych spinów bolą mniej); „Audyt krzyżowy” (więcej kręceń = więcej szans na dwie linie); towar Sklepu „Upust” – zostaje więcej monet.
- **Ryzyko / wada:** Kontroler wpada tak samo często na kręcenie, więc przy większej liczbie kręceń zobaczysz go więcej razy.
- **Dziś:** nie – wymaga nowego statu: reel_cost_add
- **Ikona:** Wysunięta szuflada biurka z dwiema przyciętymi monetami.

#### 30. **Reklamacja uwzględniona** / Claim Accepted — zwykły

- **Opis:** Po 3 kręceniach bez wygranej z rzędu dostajesz zwrot 20 monet.
- **Zasada:** Licznik pustych kręceń przygotowawczych; na 3. pustym +20 monet i licznik wraca do 0. Wygrana zeruje licznik. Kropki licznika widoczne nad bębnami.
- **Łączy się z:** „Drobne z szuflady” (zwrot pokrywa 2,5 kręcenia); klasa Pracownik (puste spiny ładują też darmowy spin); „Premia za passę” (odwrotny biegun: seria wygranych).
- **Ryzyko / wada:** Brak.
- **Dziś:** nie – wymaga nowego efektu: licznik pustych spinów (reels_miss_streak w reels_spun)
- **Ikona:** Formularz z czerwoną pieczątką i jedną monetą przypiętą spinaczem.

#### 31. **Premia za passę** / Streak Bonus — zwykły

- **Opis:** Trzecia wygrana z rzędu na automacie daje 2 Zawory.
- **Zasada:** reels_spun, gdy streak = 3 → +2 Zawory (raz na serię; przy dłuższej serii nic więcej).
- **Łączy się z:** Klasa Hazardzista (gorąca seria rośnie równolegle); „Dziurkacz” (więcej Pieczęci = dłuższe serie); budowa i ulepszenia za Zawory.
- **Ryzyko / wada:** Brak.
- **Dziś:** tak – event_hook(reels_spun, where streak=3) → add_scrap
- **Ikona:** Koperta z zaworem wystającym zamiast banknotu.

#### 32. **Audyt krzyżowy** / Cross Audit — zwykły

- **Opis:** Dwie lub więcej linii w jednym kręceniu daje dodatkowo 15 Dusz.
- **Zasada:** reels_spun, gdy tier = 3 (co najmniej 2 linie) → +15 Dusz (paliwo na 3 kręcenia bojowe).
- **Łączy się z:** „Dziurkacz”, „Okienko numer cztery” (więcej linii); całe buildy bojowe (Dusze = paliwo).
- **Ryzyko / wada:** Brak.
- **Dziś:** tak – event_hook(reels_spun, where tier=3) → add_souls
- **Ikona:** Dwie przekreślone na krzyż linie z duszkiem w środku.

#### 33. **Okienko numer cztery** / Window No. Four — rzadki [POD MASZYNĘ]

- **Opis:** Linią są też cztery rogi: 4 takie same symbole w rogach płacą ×2.
- **Zasada:** Dodatkowy wzór wygranej: pola 0, 2, 6, 8 (Pieczęć zastępuje). Wypłata = 2 × kwota linii tego symbolu. Liczy się do liczby linii.
- **Łączy się z:** „Audyt krzyżowy”; „Dziurkacz”; „Druga karta zegarowa” (rogi czaszek też otwierają bonus – do decyzji, domyślnie NIE).
- **Ryzyko / wada:** Brak.
- **Dziś:** nie – wymaga nowego efektu: reel_pattern_add (dodatkowy wzór linii z mnożnikiem)
- **Ikona:** Kratka 3×3 z czterema zapalonymi rogami.

#### 34. **Teczka personalna** / Personnel File — rzadki [POD MASZYNĘ]

- **Opis:** Wybierasz symbol: trafia się o 50% częściej i jego linie płacą +25%.
- **Zasada:** Przy wzięciu perka wybór 1 z: moneta, duch, czaszka, klucz, korona. Waga symbolu ×1,5, wypłata jego linii ×1,25 (w dół do 5). Do końca przebiegu.
- **Łączy się z:** Czaszka: częstszy bonus + „Druga karta zegarowa”; duch: paliwo pod „Krwiobieg Dusz”; „Okienko numer cztery”.
- **Ryzyko / wada:** Pozostałe symbole trafiają się rzadziej (w tym klepsydra, czyli czas).
- **Dziś:** nie – wymaga nowego efektu: reel_symbol_mod (waga i wypłata symbolu)
- **Ikona:** Teczka z portretem symbolu i spinaczem.

#### 35. **Etat zlikwidowany** / Symbol Retired — rzadki [POD MASZYNĘ]

- **Opis:** Usuwasz z bębnów jeden symbol na stałe; reszta trafia się częściej.
- **Zasada:** Wybór 1 z: moneta, duch, klucz, korona. Waga wybranego = 0 do końca przebiegu (w obu trybach przygotowawczego, nie w bonusie). Ekran pokazuje procenty przed i po.
- **Łączy się z:** „Teczka personalna” (dwa razy mocniejsze zawężenie); „Audyt krzyżowy” (więcej podwójnych linii); „Premia za passę”.
- **Ryzyko / wada:** Tracisz źródło tej waluty z automatu.
- **Dziś:** nie – wymaga nowego efektu: reel_symbol_mod (waga = 0)
- **Ikona:** Nazwisko na drzwiach biura przekreślone czerwoną kreską.

#### 36. **Dziurkacz** / Hole Punch — rzadki

- **Opis:** Po każdej wygranej fali przez 2 kręcenia jedno losowe pole staje się Pieczęcią.
- **Zasada:** wave_cleared → reel_convert: symbol Pieczęć, spins 2, cells 1 (nie rusza kontrolera i istniejących Pieczęci).
- **Łączy się z:** „Okienko numer cztery”, „Audyt krzyżowy”, „Premia za passę” – każda Pieczęć domyka linie.
- **Ryzyko / wada:** Brak.
- **Dziś:** tak – event_hook(wave_cleared) → reel_convert
- **Ikona:** Biurowy dziurkacz, z którego wypadają okrągłe pieczęcie.

#### 37. **Druga karta zegarowa** / Double Punch Card — rzadki

- **Opis:** Po wejściu w bonus dostajesz 2 darmowe kręcenia bonusowe zamiast 1.
- **Zasada:** reels.bonus.spins +1. Wyzwalacz bez zmian (linia 3 czaszek).
- **Łączy się z:** „Teczka personalna” na czaszkę; „Premia z funduszu socjalnego”; „Kopia dla archiwum”.
- **Ryzyko / wada:** Brak.
- **Dziś:** nie – wymaga nowego statu: reel_bonus_spins_add
- **Ikona:** Zegar kontrolny z dwoma odbitymi kartami.

#### 38. **Zasiłek dla widza** / Spectator Allowance — zwykły

- **Opis:** Dwie czaszki gdziekolwiek na siatce (bez linii) dają 15 monet.
- **Zasada:** Scatter: liczba czaszek na 9 polach = 2 lub więcej i brak linii czaszek → +15 monet. Czaszki podświetlają się.
- **Łączy się z:** „Teczka personalna” na czaszkę (częściej), „Drobne z szuflady” (niemal darmowe kręcenia), „Reklamacja uwzględniona”.
- **Ryzyko / wada:** Brak.
- **Dziś:** nie – wymaga nowego efektu: reel_scatter_pay (symbol, próg, kwota)
- **Ikona:** Dwie czaszki zaglądające przez szybę, jedna moneta w kubku.

#### 39. **Premia z funduszu socjalnego** / Welfare Fund Payout — zwykły

- **Opis:** Każde wejście w bonus daje też 25 Dusz.
- **Zasada:** reels_spun, gdy bonus_triggered = true → +25 Dusz (5 kręceń bojowych).
- **Łączy się z:** „Druga karta zegarowa”, „Teczka personalna” (czaszka), „Krwiobieg Dusz”.
- **Ryzyko / wada:** Brak.
- **Dziś:** tak – event_hook(reels_spun, where bonus_triggered=true) → add_souls
- **Ikona:** Kartonowe pudło z napisem na datki, a w nim duszki.

#### 40. **Kopia dla archiwum** / Archive Copy — legendarny [POD MASZYNĘ]

- **Opis:** Co 10. kręcenie przygotowawcze wypłaca się dwa razy.
- **Zasada:** Licznik widoczny nad automatem (0/10). Na 10. kręceniu cała wypłata linii ×2 (monety, Dusze; czas i Ocaleni bez mnożenia).
- **Łączy się z:** „Drobne z szuflady” (szybciej do dziesiątego); „Okienko numer cztery” (duża wypłata do skopiowania); klasa Zegarmistrz (przekręcenie bębna na dziesiątym).
- **Ryzyko / wada:** Brak.
- **Dziś:** nie – wymaga nowego efektu: reel_nth_spin_mult (co_n, mult)
- **Ikona:** Kalka z podwójnym odbiciem monety.

#### 41. **Umowa o dzieło z maszyną** / Machine Contractor — legendarny [POD MASZYNĘ]

- **Opis:** Wypłaty linii +50%, ale pułapki biją o 20% słabiej.
- **Zasada:** Wypłata wszystkich linii zwykłego automatu ×1,5; trap_damage_mult × 0,8 do końca przebiegu.
- **Łączy się z:** „Krwiobieg Dusz” + „Wszystko na jedną kartę” (obrażenia z zaklęć zastępują pułapki); „Audyt krzyżowy”.
- **Ryzyko / wada:** Słabsze pułapki: bez mocnych zaklęć fale zaczną przeciekać.
- **Dziś:** nie – wymaga nowego statu: reel_pay_mult (druga połowa istnieje: trap_damage_mult)
- **Ikona:** Kontrakt podpisany dźwignią automatu zamiast pióra.

### Automat bojowy (Dusze)

#### 42. **Recykling ektoplazmy** / Ectoplasm Recycling — zwykły

- **Opis:** Każde rzucone zaklęcie zwraca 2 Dusze.
- **Zasada:** spell_cast → +2 Dusze (kręcenie na stawce 1 kosztuje 5).
- **Łączy się z:** „Zawyżone normy” (dwa rzuty w jednym kręceniu), „Krwiobieg Dusz”, niskie progi: Piorun 5, Piętno i Rozruch 6.
- **Ryzyko / wada:** Brak.
- **Dziś:** tak – event_hook(spell_cast) → add_souls
- **Ikona:** Słoik z zieloną mazią i strzałką obiegu.

#### 43. **Tania kadra** / Budget Staffing — zwykły [POD MASZYNĘ]

- **Opis:** Piorun potrzebuje 4 symboli zamiast 5.
- **Zasada:** charge_need bolt −1 (minimum 3). Wersje „Tania kadra” dla innego zaklęcia NIE – jeden perk, jedna komora.
- **Łączy się z:** „Recykling ektoplazmy”, „Stempel na piorunie”, „Wszystko na jedną kartę”.
- **Ryzyko / wada:** Brak.
- **Dziś:** nie – wymaga nowego statu: spell_charge_need_add (z wyborem zaklęcia)
- **Ikona:** Mała błyskawica z metką przeceny.

#### 44. **Stempel na piorunie** / Stamped Lightning — zwykły

- **Opis:** Po Piorunie wszystkie stwory na sali są naznaczone przez 4 s.
- **Zasada:** spell_cast id=bolt → mark_timed ×1,5 na 4 s. (Kolejne Piętno z komory liczy się osobno.)
- **Łączy się z:** „Tania kadra”; pułapki o dużym pojedynczym uderzeniu (Kruszarka Rogów); Granat w pułapce.
- **Ryzyko / wada:** Brak.
- **Dziś:** tak (sprawdzić) – event_hook(spell_cast, where id=bolt) → mark_timed (sprawdzić, czy krótsze nie skraca dłuższego)
- **Ikona:** Pieczątka odbijająca znak błyskawicy.

#### 45. **Dym po godzinach** / After-Hours Fumes — rzadki

- **Opis:** Rozruch zostawia na sali dym na 3 s: 20 obrażeń na sekundę i stwory o 30% wolniejsze.
- **Zasada:** spell_cast id=frenzy → enemies_smoke_timed value 20, slow 0,3, 3 s.
- **Łączy się z:** Pułapki z małym zasięgiem (wolniejszy stwór dłużej w kole); Wybuch; rodzina widmowa.
- **Ryzyko / wada:** Brak.
- **Dziś:** tak – event_hook(spell_cast, where id=frenzy) → enemies_smoke_timed
- **Ikona:** Koło zębate dymiące jak przypalony silnik.

#### 46. **Serwis w pakiecie** / Bundled Maintenance — zwykły

- **Opis:** Czyszczenie ogólne naprawia też wszystkie pułapki.
- **Zasada:** spell_cast id=cleanup → machines_repair_all.
- **Łączy się z:** Pozwala wyjąć Naprawę z planu; Onyks w pułapce; stwory niszczące pułapki przestają być problemem przy gęstym kręceniu.
- **Ryzyko / wada:** Brak.
- **Dziś:** tak – event_hook(spell_cast, where id=cleanup) → machines_repair_all
- **Ikona:** Mop owinięty wokół klucza francuskiego.

#### 47. **Kara umowna** / Contract Penalty — rzadki [POD MASZYNĘ]

- **Opis:** Po każdym Wybuchu do końca fali za zabitego stwora dostajesz 1 Duszę.
- **Zasada:** spell_cast id=blast → kill_bounty currency souls, base 1, value 1, per_count 0. Wymaga odblokowanego symbolu Wybuchu (dziś waga 0 – do decyzji).
- **Łączy się z:** „Recykling ektoplazmy”, „Krwiobieg Dusz”; hordy (dużo stworów).
- **Ryzyko / wada:** Bez Wybuchu w puli perk jest martwy.
- **Dziś:** tak (sprawdzić) – (efekty są; trzeba włączyć symbol blast albo zmienić wyzwalacz na cleanup)
- **Ikona:** Eksplozja z przyklejoną fakturą.

#### 48. **Podwójne etaty** / Double Shifts — rzadki [POD MASZYNĘ]

- **Opis:** Kręcenie, które rzuca 2 zaklęcia naraz, daje też 4 Zawory.
- **Zasada:** battle_reels_spun z co najmniej 2 pozycjami w spells → +4 Zawory.
- **Łączy się z:** „Zawyżone normy”, „Tania kadra”, ręczny spust (kumulacja gotowych komór nie liczy się – tylko kręcenie).
- **Ryzyko / wada:** Brak.
- **Dziś:** nie – wymaga nowego efektu: warunek liczbowy w event_hook (spells_min)
- **Ikona:** Dwa identyfikatory pracownicze na jednej smyczy.

#### 49. **Zawyżone normy** / Inflated Quota — rzadki [POD MASZYNĘ]

- **Opis:** Trzy takie same symbole w linii dają w komorze +2 dodatkowe.
- **Zasada:** W trybie collect: każda linia 3× (te same 8 linii co w przygotowawczym) dokłada 2 do komory tego zaklęcia.
- **Łączy się z:** „Tania kadra”, „Podwójne etaty”, „Przeładunek” (nadwyżka), Pieczęć nie działa w bojowym – liczą się czyste trójki.
- **Ryzyko / wada:** Brak.
- **Dziś:** nie – wymaga nowego efektu: battle_line_bonus (dodatkowe symbole za linię)
- **Ikona:** Trzy jednakowe kafle spięte zszywką z dopiskiem +2.

#### 50. **Przeniesienie budżetu** / Budget Carryover — zwykły [POD MASZYNĘ]

- **Opis:** Symbole nad próg komory nie przepadają, gdy zaklęcie czeka na klik – do 4 sztuk.
- **Zasada:** Ręczny spust: gotowa komora przyjmuje nadwyżkę (limit 4); po kliknięciu nadwyżka wraca do komory.
- **Łączy się z:** Cewka Spustowa + Klucz Zwalniający; „Trzymane na bossa”; Naprawa (próg 12).
- **Ryzyko / wada:** Bez obu części spustu perk nic nie robi (pokazywać tylko przy komplecie).
- **Dziś:** nie – wymaga nowego efektu: battle_ready_overflow
- **Ikona:** Skarbonka przelewająca się do drugiej.

#### 51. **Trzymane na bossa** / Held for Management — rzadki [POD MASZYNĘ]

- **Opis:** Zaklęcie odpalone ręcznie przyspiesza wszystkie pułapki ×1,4 na 5 s.
- **Zasada:** spell_cast z wyzwalaczem ręcznym → machines_boost_timed 1,4 na 5 s (to samo źródło odświeża, nie sumuje).
- **Łączy się z:** Cewka + Klucz; „Przeniesienie budżetu”; Kwarc i pułapki wolne, a mocne.
- **Ryzyko / wada:** Wymaga kompletu spustu.
- **Dziś:** tak – event_hook(spell_cast, where trigger=ręczny) → machines_boost_timed
- **Ikona:** Palec nad przyciskiem z kluczykiem na łańcuszku.

#### 52. **Kurier ze spustem** / Trigger Courier — legendarny [POD MASZYNĘ]

- **Opis:** Dostajesz od razu obie części ręcznego spustu i 30 Dusz.
- **Zasada:** Przy wzięciu: battle_manual_part trigger_coil i release_key + 30 Dusz.
- **Łączy się z:** Cały zestaw ręczny: „Trzymane na bossa”, „Przeniesienie budżetu”, „Zawyżone normy”.
- **Ryzyko / wada:** Trzeba klikać: pełna komora bez kliknięcia blokuje dalsze ładowanie tego zaklęcia.
- **Dziś:** tak – 2× battle_manual_part + add_souls
- **Ikona:** Paczka z cewką i kluczem przewiązana czerwonym sznurkiem.

#### 53. **Wysoka stawka, niska pensja** / High Stakes, Low Pay — rzadki [POD MASZYNĘ]

- **Opis:** Stawka 3 kosztuje 15 Dusz zamiast 20 i nadal przeładowuje komory.
- **Zasada:** cost_mult stawki 3: 4 → 3. Zysk symboli (×6) bez zmian.
- **Łączy się z:** „Zawyżone normy”, „Recykling ektoplazmy”, Alembik (dopływ Dusz), Ocaleni do destylacji.
- **Ryzyko / wada:** Łatwo wypalić cały zapas Dusz przed bossem.
- **Dziś:** nie – wymaga nowego statu: battle_stake_cost_mult
- **Ikona:** Żeton z cyfrą 3 i przekreśloną ceną.

#### 54. **Krwiobieg Dusz** / Soul Circulation — legendarny [POD MASZYNĘ]

- **Opis:** Każdy zabity stwór daje 1 Duszę, ale przy zabiciu przez pułapkę tylko co drugi.
- **Zasada:** Zabity zaklęciem (w tym dymem): +1 Dusza. Zabity pułapką: +1 co drugiego. Limit 30 Dusz na falę.
- **Łączy się z:** „Recykling ektoplazmy”, „Dym po godzinach”, Czyszczenie ogólne – pętla: zaklęcia zabijają, zabici płacą za zaklęcia.
- **Ryzyko / wada:** Limit 30 na falę chroni przed wiecznym kręceniem.
- **Dziś:** nie – wymaga nowego efektu: kill_reward_by_source (źródło zabójstwa + limit na falę)
- **Ikona:** Rura w kształcie pętli, przez którą płyną duszki.

#### 55. **Wszystko na jedną kartę** / All In on Automation — legendarny [POD MASZYNĘ]

- **Opis:** Zaklęcia obrażające biją +60% za każde puste gniazdo powyżej 6 (maks. +360%), pułapki bez zmian.
- **Zasada:** Piorun, Wybuch i Czyszczenie: obrażenia × (1 + 0,6 × max(0, puste gniazda − 6)). Z 12 gniazd: 12 pustych = ×4,6; 9 pustych = ×2,8; 6 pustych i mniej = ×1. Licznik na panelu.
- **Łączy się z:** „Umowa o dzieło z maszyną”, „Krwiobieg Dusz”, „Tania kadra”, „Zawyżone normy”.
- **Ryzyko / wada:** Im mniej pułapek, tym gorzej, gdy skończą się Dusze; boss zostaje z 1 punktem po zaklęciu – dobić go musi pułapka, więc co najmniej jedna jest potrzebna.
- **Dziś:** nie – wymaga nowego efektu: spell_damage_mult (za puste gniazdo)
- **Ikona:** Jedna samotna karta stojąca na pustej siatce gniazd.

#### 56. **Odsetki od bezczynności** / Idle Interest — zwykły [POD MASZYNĘ]

- **Opis:** Na starcie każdej fali komora Piorun dostaje 2 symbole.
- **Zasada:** wave_started → +2 do komory bolt (może od razu rzucić, jeśli było 3/5).
- **Łączy się z:** „Tania kadra” (4 potrzebne = pół komory gratis), „Stempel na piorunie”, pierwsze fale piętra z pustym automatem.
- **Ryzyko / wada:** Brak.
- **Dziś:** nie – wymaga nowego efektu: battle_meter_add (spell, amount)
- **Ikona:** Kalendarz z kapiącą do niego iskrą.

#### 57. **Zaliczka na bitwę** / Battle Advance — zwykły

- **Opis:** Na starcie fali dostajesz 5 Dusz (jedno kręcenie).
- **Zasada:** wave_started → +5 Dusz.
- **Łączy się z:** Cały build bojowy; „Krwiobieg Dusz”; Dzwonnica i inne pułapki nie zarabiają Dusz, więc to stały dopływ.
- **Ryzyko / wada:** Brak.
- **Dziś:** tak – event_hook(wave_started) → add_souls
- **Ikona:** Koperta z pięcioma małymi duszkami i napisem „zaliczka”.

## III. Pułapki, gniazda, drogi i bossowie

Kryształy: Kwarc = szybciej, Granat = mocniej, Onyks = szansa na drugie uderzenie, Opal = więcej celów lub zasięgu, Ametyst = mocniej i dłużej, ale wolniej. Żaden perk z tej grupy nie dodaje czasu.

### Rodziny pułapek

#### 58. **Przegląd na papierze** / Paper Inspection — zwykły

- **Opis:** „Pułapki mechaniczne uderzają o 12% częściej, ale ich budowa kosztuje 20% więcej.”
- **Zasada:** na stałe w przebiegu -> `machine_cycle_mult_mech` ×0,88; `build_cost_mult_mech` ×1,20.
- **Łączy się z:** Kruszarka rogów (Prasa pancerna wypada częściej); Kwarc w Pompie solnej; „Wycieraczka przed gabinetem” (nr 60).
- **Ryzyko / wada:** droższa rozbudowa na początku.
- **Dziś:** tak – `stat_mod`.
- **Ikona:** klucz francuski przybity pieczątką „SPRAWNE” do pękniętej zębatki.

#### 59. **Solona posadzka** / Brined Floor — rzadki

- **Opis:** „Pompa solna moczy trafione stwory na 4 s; pułapki tesla zadają zmoczonym o 35% więcej.”
- **Zasada:** trafienie Pompy solnej -> stan „zmoczony” 4 s; trafienie z rodziny tesla w taki cel ×1,35.
- **Łączy się z:** Kondensator strachu (łańcuch po całej zmoczonej grupie); Generator światła sakralnego na bossie; Kwarc w Pompie (stan nie spada).
- **Ryzyko / wada:** bez Pompy i tesli perk nic nie robi (oferować tylko, gdy stoją obie).
- **Dziś:** nie – nowy `trap_on_hit` (nałóż stan) i `trap_vs_state_mod`.
- **Ikona:** solniczka sypiąca iskry.

#### 60. **Wycieraczka przed gabinetem** / Doormat Policy — zwykły

- **Opis:** „Uderzenie pułapki mechanicznej cofa stwora na drodze o 40 px (bossa o 10 px).”
- **Zasada:** trafienie mech -> cel cofa się o 40 px, ten sam stwór najwyżej raz na 4 s.
- **Łączy się z:** Pompa solna (cofa całą grupę, Solny odrzut dokłada); „Biurko przy wejściu” (nr 67); Zegar pokuty (stwory dłużej stoją w zasięgu).
- **Ryzyko / wada:** cofnięty stwór może wypaść z zasięgu sąsiedniej pułapki.
- **Dziś:** nie – `trap_on_hit` (cofnięcie; samo cofanie już jest w grze przy odrzucie).
- **Ikona:** czarna wycieraczka z odciskiem buta uciekającego tyłem.

#### 61. **Transformator na akord** / Piecework Transformer — zwykły

- **Opis:** „Pułapki tesla uderzają o 15% częściej, ale wyłączenie przez stwora trwa na nich 1,5 s dłużej.”
- **Zasada:** `machine_cycle_mult_tesla` ×0,85; wyłączenie pułapki tesla +1,5 s.
- **Łączy się z:** Kondensator strachu (Wyładowanie tłumu częściej); „Plakat BHP” (nr 77) kasuje wadę; Kwarc w Zegarze pokuty nie pomaga, w Kondensatorze – tak.
- **Ryzyko / wada:** fale Średnich i Skruszonych gaszą tesle na dłużej.
- **Dziś:** częściowo – (`stat_mod`), kara wymaga `reach_mod`.
- **Ikona:** dymiący transformator z licznikiem sztuk.

#### 62. **Przewód do sąsiada** / Extension Cord — rzadki

- **Opis:** „Piorun Kondensatora strachu skacze na 2 stwory więcej, jeśli pierwszy cel jest spowolniony albo zatrzymany.”
- **Zasada:** cel pierwszy w stanie spowolniony/trzymany -> liczba celów łańcucha 3 -> 5.
- **Łączy się z:** Zegar pokuty; Klatka rezonansu; Ametyst (każdy skok mocniejszy).
- **Ryzyko / wada:** brak.
- **Dziś:** nie – `trap_vs_state_mod` (cele).
- **Ikona:** przedłużacz biurowy z wtyczką wbitą w róg demona.

#### 63. **Etat dla widma** / Ghost on Payroll — zwykły

- **Opis:** „Pułapki widmowe działają o 15% częściej, a Kompresor mgły ma o 30% więcej życia.”
- **Zasada:** `machine_cycle_mult_ecto` ×0,85; życie Kompresora ×1,30.
- **Łączy się z:** Destylator ektoplazmy (Destylat leczy Kompresor); Rozdzielacz klątw (dzieli ciosy ściągnięte przez mgłę); „Płatny przestój” (nr 80).
- **Ryzyko / wada:** brak.
- **Dziś:** częściowo – (`stat_mod`), życie konkretnej pułapki wymaga `trap_cond_mod`.
- **Ikona:** prześcieradło z identyfikatorem pracownika na smyczy.

#### 64. **Wypis z celi** / Release Papers — rzadki

- **Opis:** „Stwór wypuszczony z Klatki rezonansu przez 6 s dostaje o 30% więcej obrażeń.”
- **Zasada:** koniec trzymania lub Celi duchów -> stan „po celi” 6 s -> obrażenia ×1,30 od każdej pułapki.
- **Łączy się z:** Kruszarka rogów (60 obrażeń w wypuszczonego); Separator dusz (szybciej dochodzi do progu dobicia); Ametyst w Klatce (dłuższe trzymanie + mocniejszy wypis).
- **Ryzyko / wada:** brak; działa tylko z Klatką.
- **Dziś:** nie – `trap_vs_state_mod`.
- **Ikona:** otwarta kłódka z przypiętym kwitkiem.

#### 65. **Segregator spraw zamkniętych** / Closed Cases Binder — zwykły

- **Opis:** „Pieczęcie budujesz 30% taniej, a Archiwum grzechów może urosnąć do 70% zamiast 50%.”
- **Zasada:** `build_cost_mult_seal` ×0,70; limit premii Archiwum +20 punktów.
- **Łączy się z:** „Jeden dział, jedna linia” (nr 72); Młyn relikwii obok; długie fale (dużo zabójstw).
- **Ryzyko / wada:** premia Archiwum i tak rośnie od zera na każdym piętrze.
- **Dziś:** częściowo – (`stat_mod`), limit wymaga statu `trap_stack_cap_add`.
- **Ikona:** pękaty segregator z wystającym ogonem demona.

#### 66. **Pieczątka z datownikiem** / Date Stamp — zwykły

- **Opis:** „Niewrażliwość z Generatora pieczęci trwa o 2 s dłużej.”
- **Zasada:** `effect_s` Generatora 3 s -> 5 s (co 10 s, więc pół czasu chronione).
- **Łączy się z:** „Open space” (nr 70) (ciasna grupa pod jedną pieczęcią); Ściana pieczęci; fale Ciężkich i Zatwardziałych.
- **Ryzyko / wada:** brak.
- **Dziś:** nie – `trap_cond_mod` (czas efektu konkretnej pułapki).
- **Ikona:** datownik z kółkami ustawionymi na „WCZORAJ”.

### Gniazda, pozycje, sąsiedztwo

#### 67. **Biurko przy wejściu** / Front Desk — zwykły

- **Opis:** „Pułapka przy czynnym wejściu zadaje o 30% więcej, ale stwory biją ją o 25% mocniej.”
- **Zasada:** gniazdo do 200 px od odcinka wejściowego czynnej drogi tej fali -> obrażenia ×1,30, otrzymywane ×1,25.
- **Łączy się z:** tabliczki przed falą (wiesz, co stamtąd idzie); „Delegacja służbowa” (nr 73) (przenosisz biurko pod nowe wejście); Projektor sigili jako osłona.
- **Ryzyko / wada:** pierwsza przyjmuje Ciężkich.
- **Dziś:** nie – `trap_cond_mod` (warunek „przy wejściu”).
- **Ikona:** biurko recepcyjne z zębami zamiast szuflad.

#### 68. **Gabinet w głębi** / Back Office — zwykły

- **Opis:** „Pułapka z dala od czynnych wejść ma o 20% większy zasięg.”
- **Zasada:** gniazdo dalej niż 200 px od każdego czynnego odcinka wejściowego -> zasięg ×1,20.
- **Łączy się z:** Generator światła sakralnego (promień na cały obchód); Opal; Młyn relikwii w środku (obejmuje więcej sąsiadów).
- **Ryzyko / wada:** bije później niż pułapki przy drzwiach.
- **Dziś:** nie – `trap_cond_mod` + stat `trap_range_mult`.
- **Ikona:** drzwi z tabliczką „NIE PRZESZKADZAĆ” i lunetą w dziurce od klucza.

#### 69. **Praca zdalna** / Remote Work — rzadki

- **Opis:** „Pułapka, która nie ma innej pułapki w promieniu 320 px, zadaje o 45% więcej obrażeń.”
- **Zasada:** warunek sprawdzany po każdym postawieniu i przeniesieniu.
- **Łączy się z:** Kruszarka rogów albo Separator dusz samotnie na drugim końcu sali; „Wolne krzesło” (nr 147).
- **Ryzyko / wada:** nie korzysta ze wsparcia i łatwo ją zniszczyć – nikt jej nie osłania. Przeciwieństwo „Open space” (nr 70).
- **Dziś:** nie – `trap_cond_mod`.
- **Ikona:** kapcie pod gilotyną.

#### 70. **Open space** / Open Plan Office — zwykły

- **Opis:** „Pułapka z co najmniej 2 sąsiadkami w zasięgu 320 px uderza o 15% częściej; cios w nią rani też sąsiadki za 10%.”
- **Zasada:** warunek „≥2 w 320 px” -> czas między uderzeniami ×0,85; obrażenia od stworów rozlewają się 10% na sąsiadki.
- **Łączy się z:** Rozdzielacz klątw; Destylator ektoplazmy (łata całą grupę); „Pieczątka z datownikiem” (nr 66).
- **Ryzyko / wada:** wspólne zużycie, fale niszczące bolą wszystkich.
- **Dziś:** nie – `trap_cond_mod`.
- **Ikona:** trzy boksy biurowe splątane jednym kablem.

#### 71. **Komisja międzydziałowa** / Interdepartmental Committee — rzadki

- **Opis:** „Gdy stoją pułapki z 4 różnych rodzin, wszystkie zadają o 25% więcej.”
- **Zasada:** co najmniej 1 sprawna mech, tesla, widmowa i pieczęć -> obrażenia ×1,25; zniszczenie ostatniej z rodziny gasi premię.
- **Łączy się z:** „Kontrola krzyżowa” (nr 83); „Solona posadzka” (nr 59); Rozdzielacz klątw chroni najsłabszego członka.
- **Ryzyko / wada:** kłóci się z „Jeden dział, jedna linia” (nr 72).
- **Dziś:** nie – `trap_cond_mod`.
- **Ikona:** cztery różne kubki na jednym zalanym krwią protokole.

#### 72. **Jeden dział, jedna linia** / One Department Line — legendarny

- **Opis:** „Gdy stoją 4 pułapki jednej rodziny, uderzają o 30% częściej, a pozostałe o 20% rzadziej.”
- **Zasada:** ≥4 z rodziny -> ta rodzina czas ×0,70; inne ×1,20.
- **Łączy się z:** „Przegląd na papierze” (nr 58), „Transformator na akord” (nr 61), „Etat dla widma” (nr 63) albo 8 (dopłata do rodziny); umiejętność Rozruch; „Wolne krzesło” (nr 147) przy dokładnie 4 sztukach.
- **Ryzyko / wada:** kara dla reszty; strata jednej pułapki wyłącza całość.
- **Dziś:** nie – `trap_cond_mod`.
- **Ikona:** cztery identyczne garnitury maszerujące w jednym kroku.

### Przenoszenie, wsparcie, naprawa

#### 73. **Delegacja służbowa** / Business Trip — zwykły

- **Opis:** „Pułapka przeniesiona przed falą przez jej pierwsze 12 s uderza o 50% częściej.”
- **Zasada:** przeniesienie -> znacznik; start fali -> czas ×0,67 przez 12 s; liczy się raz na pułapkę na falę, przenoszenie tam i z powrotem na to samo gniazdo się nie liczy.
- **Łączy się z:** tabliczki wejść; „Biurko przy wejściu” (nr 67); Nadgodziny i Rozruch na otwarcie.
- **Ryzyko / wada:** trzeba przestawiać; przy 12/12 gniazd brak miejsca.
- **Dziś:** nie – `trap_cond_mod` (warunek „przeniesiona”).
- **Ikona:** walizka z kółkami i ostrzem piły.

#### 74. **Łańcuch podległości** / Chain of Command — zwykły

- **Opis:** „Pułapki wspierające mają o 120 px większy zasięg.”
- **Zasada:** zasięg `*_neighbors`, przyciągania i dzielenia 320 -> 440 px.
- **Łączy się z:** Młyn relikwii, Projektor sigili, Destylator, Generator pieczęci – każdy obejmuje więcej gniazd; „Gabinet w głębi” (nr 68).
- **Ryzyko / wada:** większy zasięg Kompresora mgły ściąga ciosy także spoza grupy (może być plusem albo minusem).
- **Dziś:** nie – nowy stat `support_range_add_px`.
- **Ikona:** schemat organizacyjny z czerwonych sznurków.

#### 75. **Tani serwisant** / Discount Repairman — zwykły

- **Opis:** „Naprawa pułapek kosztuje o 40% mniej Zaworów.”
- **Zasada:** koszt naprawy (0,04 Zaworu za punkt życia) ×0,60.
- **Łączy się z:** „Biurko przy wejściu” (nr 67), „Open space” (nr 70) (pułapki, które dużo obrywają); „Mięsny bezpiecznik” (nr 125) (Zawory z wraków); ulepszenia za Zawory.
- **Ryzyko / wada:** brak.
- **Dziś:** nie – nowy stat `repair_cost_mult`.
- **Ikona:** ręka serwisanta bez dwóch palców trzymająca taśmę klejącą.

#### 76. **Gwarancja do pierwszej kontroli** / Warranty Until Audit — rzadki

- **Opis:** „Gdy na salę wchodzi boss, wszystkie pułapki naprawiają się do pełna.”
- **Zasada:** `boss_spawned` -> `machines_repair_all` (także zepsute).
- **Łączy się z:** „Ugoda z audytorem” (nr 84); można nie płacić za naprawy przed hordą; „Mięsny bezpiecznik” (nr 125) (zepsucie przed bossem nie boli).
- **Ryzyko / wada:** po wejściu bossa nic już nie naprawia.
- **Dziś:** tak (sprawdzić) – sprawdzić) (`event_hook` + `machines_repair_all`.
- **Ikona:** karta gwarancyjna z nadpalonym drobnym drukiem.

### Stwory i drogi

#### 77. **Plakat BHP** / Safety Poster — zwykły

- **Opis:** „Wyłączenia pułapek trwają 2 s zamiast 3, a spowolnienie wynosi 25% zamiast 40%.”
- **Zasada:** działanie `disable` 3 -> 2 s; `slow` 40% -> 25%.
- **Łączy się z:** „Transformator na akord” (nr 61) (kasuje karę); Kondensator i Kruszarka (nie tracą ładowania); fale piętra 1–2.
- **Ryzyko / wada:** nie pomaga na niszczących i Tykacza.
- **Dziś:** nie – nowy `reach_mod`.
- **Ikona:** żółty plakat z ludzikiem, któremu ucięło głowę.

#### 78. **Karta zegarowa pod kluczem** / Locked Time Clock — rzadki

- **Opis:** „Tykacz kradnie 1 s zamiast 2 s, a jego zabicie daje 10 monet.”
- **Zasada:** `steal_time.steal_s` ×0,5; `enemy_killed` Tykacza -> +10 monet.
- **Łączy się z:** Klatka rezonansu (trzymany nie kradnie); ustawienie mocnej pułapki na drodze Tykaczy; „Koniec przerwy” (nr 79).
- **Ryzyko / wada:** nic nie daje na piętrze bez Tykaczy (nie oferować przed 2. piętrem).
- **Dziś:** częściowo – (sprawdzić, monety przez `event_hook`), kradzież wymaga `reach_mod`.
- **Ikona:** zegar kontrolny w klatce z kłódką.

#### 79. **Koniec przerwy** / Break's Over — zwykły

- **Opis:** „Gdy Tykacz ukradnie czas, wszystkie pułapki przez 5 s uderzają o 25% częściej.”
- **Zasada:** `time_stolen` -> `machines_boost_timed` ×1,25 na 5 s (odświeża się, nie sumuje).
- **Łączy się z:** Kompresor mgły jako przynęta (Tykacz stoi i włącza premię); „Karta zegarowa pod kluczem” (nr 78); umiejętność Rozruch.
- **Ryzyko / wada:** żeby działał, trzeba płacić czasem.
- **Dziś:** tak (sprawdzić) – sprawdzić.
- **Ikona:** syrena zakładowa z otwartą paszczą.

#### 80. **Płatny przestój** / Paid Downtime — zwykły

- **Opis:** „Za każde wyłączenie pułapki przez stwora dostajesz 2 Dusze.”
- **Zasada:** `machine_disrupted` z `effect = disable` -> `add_souls` 2.
- **Łączy się z:** Dusze to paliwo automatu bojowego (5 za kręcenie); Kompresor mgły (ściąga ciosy); Destylat i Czyszczenie ogólne utrzymują salę.
- **Ryzyko / wada:** nagroda za to, że coś ci stoi; „Plakat BHP” (nr 77) skraca przestój, ale nie liczbę wypłat.
- **Dziś:** tak (sprawdzić) – sprawdzić.
- **Ikona:** koperta z wypłatą przy wyjętej wtyczce.

#### 81. **Licznik okrążeń** / Lap Counter — zwykły

- **Opis:** „Za każde okrążenie sali stwór dostaje o 10% więcej obrażeń (najwyżej 30%).”
- **Zasada:** `lap` celu × 10%, maks. 3 okrążenia.
- **Łączy się z:** Zegar pokuty i Czyszczenie ogólne (przy długim życiu stworów); Generator światła na twardych; boss, który krąży długo.
- **Ryzyko / wada:** działa dopiero, gdy nie zabijesz od razu – w tym czasie stwory biją pułapki.
- **Dziś:** nie – `trap_vs_state_mod`.
- **Ikona:** bieżnia z kreskami wydrapanymi pazurem.

### Bossowie i duże zmiany zasad

#### 82. **Teczka na audytora** / Dirt on the Auditor — rzadki

- **Opis:** „Boss wchodzi napiętnowany: przez 20 s dostaje o 30% więcej obrażeń.”
- **Zasada:** `boss_spawned` -> `mark_timed` ×1,30, 20 s.
- **Łączy się z:** Generator światła sakralnego; umiejętność Piorun w tym oknie; umiejętność Piętno po wygaśnięciu (czy piętna się mnożą – do ustalenia).
- **Ryzyko / wada:** tylko mini-boss i boss główny.
- **Dziś:** tak (sprawdzić) – sprawdzić.
- **Ikona:** teczka ze zdjęciem demona w krawacie i czerwonym krzyżykiem.

#### 83. **Kontrola krzyżowa** / Cross-Examination — rzadki

- **Opis:** „Boss dostaje o 10% więcej obrażeń za każdą rodzinę pułapek na sali (najwyżej 40%).”
- **Zasada:** liczba rodzin ze sprawną pułapką × 10% do `boss_damage_mult`.
- **Łączy się z:** „Komisja międzydziałowa” (nr 71); „Teczka na audytora” (nr 82); „Gwarancja do pierwszej kontroli” (nr 76).
- **Ryzyko / wada:** boss niszczy pułapki, więc premia może spaść w trakcie walki.
- **Dziś:** nie – `trap_cond_mod` na stacie `boss_damage_mult`.
- **Ikona:** cztery lampy przesłuchaniowe w jeden róg.

#### 84. **Ugoda z audytorem** / Settlement with the Auditor — legendarny

- **Opis:** „Boss nie niszczy pułapek, tylko wyłącza je na 4 s, ale ma o 25% więcej życia.”
- **Zasada:** `boss_effect` = `disable` (4 s, co 6 s); życie bossów ×1,25.
- **Łączy się z:** wiele pułapek rozstawionych wzdłuż obchodu; „Płatny przestój” (nr 80) (Dusze za każde wyłączenie); „Teczka na audytora” (nr 82), „Kontrola krzyżowa” (nr 83).
- **Ryzyko / wada:** dłuższa walka = więcej zegara; przy 2–3 pułapkach perk szkodzi.
- **Dziś:** nie – `reach_mod`; samo życie bossa wymaga statu `boss_hp_mult`.
- **Ikona:** uścisk dłoni, z której jedna została w drugiej.

#### 85. **Centrala** / Head Office — legendarny

- **Opis:** „Wszystkie pułapki sięgają całej sali, ale zadają o 40% mniej obrażeń.”
- **Zasada:** zasięg pułapek z celami = cała sala; `trap_damage_mult` ×0,60; wspierające bez zmian.
- **Łączy się z:** Kruszarka i Separator biją zawsze najdalszego na drodze; „Wolne krzesło” (nr 147), „Praca zdalna” (nr 69) (pozycja przestaje kosztować); Onyks, Granat i Młyn odrabiają obrażenia.
- **Ryzyko / wada:** duża strata siły; stwory i tak dochodzą do pułapek.
- **Dziś:** częściowo – (`trap_damage_mult`), zasięg wymaga flagi `trap_range_global`.
- **Ikona:** centrala telefoniczna z kablami do każdego kąta sali.

## IV. Pasywne, ekonomia i klasy

Perki klas wymagają pola `character` w perku. Żaden nie działa „na start przebiegu”.

### Zegar i czas

#### 86. **Gruby Piasek** / COARSE SAND — zwykły

- **Opis:** „Każde dolanie czasu z automatu daje o 2 s więcej.”
- **Zasada:** trójka Klepsydr albo zaklęcie Nadgodziny → +2 s (dziś ok. 3 s, z perkiem 5 s).
- **Łączy się z:** Nadgodziny; „Druga Zmiana” (nr 113); Pieczęć jako wild na bębnach przygotowawczych.
- **Ryzyko / wada:** nic nie daje, jeśli gracz mało kręci.
- **Dziś:** nie – wymaga nowego statu `reel_time_add_s`.
- **Ikona:** klepsydra z jednym grubym, kanciastym ziarnem w szyjce.

#### 87. **Zamek na Zegarze** / CLOCK LOCKBOX — rzadki

- **Opis:** „Wszystko, co zabiera czas, zabiera o 50% mniej.”
- **Zasada:** kradzież Tykacza, haczyki Siarki (−10 s co 90 s, −45 s po 180 s) i bossowie zabierający czas × 0,5.
- **Łączy się z:** „Skażona Pieczątka” (nr 97) przy umowach Siarki; Klatka Rezonansu trzyma Tykacza; Zegar Pokuty spowalnia go w drodze.
- **Ryzyko / wada:** bez Tykaczy i umów jest martwy.
- **Dziś:** nie – wymaga nowego statu `time_loss_mult`.
- **Ikona:** kieszonkowy zegarek w żelaznej kratce z kłódką.

#### 88. **Rozliczenie Nadgodzin** / OVERTIME CLAIM — rzadki

- **Opis:** „Zabity mini-boss dolewa 25 s zamiast 10 s, ale piętra są o 5% krótsze.”
- **Zasada:** czas za mini-bossa +15 s; od następnego piętra czas piętra × 0,95 (ok. −40 s).
- **Łączy się z:** Piętno i Generator Światła Sakralnego (szybszy mini-boss); „Zamek na Zegarze”; premia za zapas czasu przy bossie głównym.
- **Ryzyko / wada:** na piętrze z dwiema hordami (+30 s) to strata netto ok. 10 s; zysk tylko przy zejściu wcześniej lub na bieżącym piętrze.
- **Dziś:** częściowo – `floor_time_mult` tak; nowy stat `boss_kill_time_add_s`.
- **Ikona:** karta zegarowa z czerwoną pieczątką i czaszką bossa.

### Monety i Dusze

#### 89. **Dodatek za Posprzątanie** / CLEANUP ALLOWANCE — zwykły

- **Opis:** „Po każdej wyczyszczonej fali dostajesz 20 monet.”
- **Zasada:** `wave_cleared` → +20 monet (dziś fala płaci 50).
- **Łączy się z:** „Hurtownik” (nr 92); Premia uznaniowa z NIMB (+25 za falę); wajcha za 10 monet, czyli 2 kręcenia więcej na falę.
- **Ryzyko / wada:** brak.
- **Dziś:** tak – `event_hook` + `add_blood`.
- **Ikona:** koperta płacowa z miotłą.

#### 90. **Skraplacz Biurowy** / DESK CONDENSER — zwykły

- **Opis:** „Przed każdą falą dostajesz 5 Dusz za każdy kryształ włożony w pułapkę, najwyżej 25.”
- **Zasada:** `wave_started` → +5 Dusz × liczba włożonych kryształów, maks. 25 (5 kręceń na stawce 1).
- **Łączy się z:** Młyn Relikwii i Archiwum Grzechów (po 2 gniazda); „Księgowość Kamieni” (nr 95); Onyks, Opal, każdy kryształ się liczy.
- **Ryzyko / wada:** bez kryształów nic.
- **Dziś:** nie – wymaga nowego efektu `scaled_instant` (ilość × licznik).
- **Ikona:** kropla ektoplazmy spływająca do kubka firmowego.

#### 91. **Lokata Zakładowa** / COMPANY DEPOSIT — legendarny

- **Opis:** „Przy wejściu na nowe piętro dostajesz 20% odsetek od posiadanych monet, najwyżej 150.”
- **Zasada:** `floor_entered` → +min(150, 20% salda monet).
- **Łączy się z:** „Dodatek za Posprzątanie”; „Hurtownik”; Zaliczka bez pytań z Siarki (+150 monet przed zejściem).
- **Ryzyko / wada:** wymaga oszczędzania, więc mniej kręceń i słabsze piętro teraz.
- **Dziś:** nie – wymaga nowego efektu `interest` (procent salda z limitem).
- **Ikona:** słoik monet z przyklejoną karteczką „NIE RUSZAĆ”.

### Sklep

#### 92. **Hurtownik** / BULK BUYER — zwykły

- **Opis:** „Wszystko w Sklepie i budowa pułapek kosztują 15% mniej.”
- **Zasada:** `price_mult_all` × 0,85.
- **Łączy się z:** Rabat pracowniczy NIMB (razem ok. −40%); Cewka Spustowa (150 monet) i Klucz Zwalniający (60 Dusz); drogie pułapki z 2 gniazdami.
- **Ryzyko / wada:** brak; dlatego mały procent.
- **Dziś:** tak (sprawdzić) – `stat_mod price_mult_all`; do sprawdzenia, czy obejmuje części spustu.
- **Ikona:** metka z przekreśloną ceną i zszywką.

#### 93. **Lewy Magazynier** / CROOKED STOREKEEPER — rzadki

- **Opis:** „Sklep ma 1 towar więcej, a pierwsze odnowienie na każdym piętrze jest za darmo.”
- **Zasada:** półka 5 → 6; pierwsze `counter_reset` na piętrze kosztuje 0.
- **Łączy się z:** szukanie części ręcznego spustu (8% na półce, 75% po pierwszej); Kwarc i Granat na półce; „Hurtownik”.
- **Ryzyko / wada:** darmowe odnowienie losuje, niczego nie gwarantuje.
- **Dziś:** nie – wymaga nowych statów `shelf_size_add`, `counter_free_resets_per_floor`.
- **Ikona:** ręka wysuwająca skrzynkę spod lady.

### Alembik i kryształy

#### 94. **Uszczelka z Demona** / DEMON GASKET — rzadki

- **Opis:** „Destylacja w Alembiku ma o 10 punktów większą szansę, ale sączenie trwa o 25% dłużej.”
- **Zasada:** szanse 50/35/22/12% → 60/45/32/22% (widoczne na bębnie, nigdy ponad 75%); `alembic_time_mult` × 1,25.
- **Łączy się z:** „Protokół Ocalenia” (nr 107); Opal i Onyks jako cel destylacji; symbol Ocalonego na bębnie.
- **Ryzyko / wada:** rzadsze naczynia; porażka dalej zabiera wszystko.
- **Dziś:** częściowo – `alembic_time_mult` tak; nowy stat `distill_chance_add`.
- **Ikona:** gumowa uszczelka z małymi rogami.

#### 95. **Księgowość Kamieni** / STONE LEDGER — rzadki

- **Opis:** „Za każdy inny rodzaj kryształu w pułapkach wszystkie pułapki biją o 6% mocniej.”
- **Zasada:** `trap_damage_mult` × (1 + 0,06 × liczba różnych rodzajów włożonych), maks. 30% przy 5 rodzajach.
- **Łączy się z:** „Skraplacz Biurowy”; Świetlista procedura i Nadciśnienie z umów; dublety z Alembiku rozkładane na różne pułapki.
- **Ryzyko / wada:** kara za stawianie samych Kwarców.
- **Dziś:** nie – wymaga nowego efektu `scaled_stat_mod` (albo planowanego `cond_stat_mod` z licznikiem).
- **Ikona:** otwarta księga z pięcioma kamieniami w rubrykach.

### Kontroler i Podejrzenie

#### 96. **Kawa dla Kontrolera** / INSPECTOR'S COFFEE — zwykły

- **Opis:** „Każda wizyta kontrolera wypłaca 80 monet i 20 Dusz.”
- **Zasada:** `controller_visit` → +80 monet, +20 Dusz. Kara przychodzi normalnie.
- **Łączy się z:** „Skażona Pieczątka” (nr 97); umowy Siarki (+100% Podejrzenia); „Jawne Akta Czasu” (nr 115).
- **Ryzyko / wada:** nie zdejmuje kary; wizyta najwyżej 1 na piętro, więc zysk mały i rzadki.
- **Dziś:** tak – `event_hook`.
- **Ikona:** kubek kawy z melonikiem na wierzchu.

#### 97. **Skażona Pieczątka** / TAINTED STAMP — legendarny

- **Opis:** „Każde 50% Podejrzenia daje pułapkom +12% obrażeń, ale Podejrzenie rośnie od razu o 25%.”
- **Zasada:** `trap_damage_mult` × (1 + 0,12 × pełne 50 punktów Podejrzenia), maks. +36% przy 150%. Waga kontrolera rośnie razem z Podejrzeniem, jak dziś.
- **Łączy się z:** umowy obu firm; „Kawa dla Kontrolera”; „Zamek na Zegarze” przy haczykach Siarki.
- **Ryzyko / wada:** kontroler częściej; unieważniona umowa zabiera też Podejrzenie i premię.
- **Dziś:** nie – wymaga `scaled_stat_mod` i statu `suspicion_add`.
- **Ikona:** pieczątka z pękniętą rączką i czerwonym okiem na gumie.

### Klucz i Zawory

#### 98. **Uniwersalny Klucz** / MASTER KEY — zwykły

- **Opis:** „Linia Kluczy na automacie daje dodatkowo 2 Zawory.”
- **Zasada:** wygrana linia symbolu `key` → 9 Dusz jak dziś + 2 Zawory.
- **Łączy się z:** Pieczęć (wild) domyka linie; naprawy i schematy za Zawory; „Deszcz Zaworów” (nr 99).
- **Ryzyko / wada:** zależy od losu na bębnach.
- **Dziś:** częściowo – `add_scrap` tak; `event_hook reels_spun` tylko jeśli `where` umie filtrować po symbolu linii – inaczej nowy efekt `on_line_win`.
- **Ikona:** klucz z zębem w kształcie koła zaworu.

#### 99. **Deszcz Zaworów** / VALVE RAIN — rzadki

- **Opis:** „Gdy pułapka się zepsuje, dostajesz z powrotem 3 Zawory, a wszystkie pułapki biją 25% szybciej przez 8 s.”
- **Zasada:** `machine_broken` → +3 Zawory i przyspieszenie 1,25 na 8 s.
- **Łączy się z:** Kompresor Mgły (ściąga ciosy i pęka pierwszy); Naprawa z automatu; Projektor Sigili chroni resztę.
- **Ryzyko / wada:** nagradza tylko straty; wszystkie zepsute = koniec zlecenia jak dziś.
- **Dziś:** tak – `event_hook` + `add_scrap`, `machines_boost_timed`.
- **Ikona:** pęknięta rura, z której lecą czerwone kółka.

### Udziały

#### 100. **Akcjonariusz** / SHAREHOLDER — legendarny

- **Opis:** „Za wykonane zlecenie dostajesz o 25% więcej Udziałów, ale piętra są o 8% krótsze.”
- **Zasada:** `shares_mult` × 1,25 (tylko wygrana), `floor_time_mult` × 0,92.
- **Łączy się z:** poziomy Nadgodziny i Zlecenie specjalne; moneta „×2” na raporcie; „Gruby Piasek” łata zegar.
- **Ryzyko / wada:** krótszy zegar, a po przegranej zero zysku.
- **Dziś:** tak (sprawdzić) – do sprawdzenia: `shares_mult` nie może działać po przegranej – decyzja autora 27.12.
- **Ikona:** akcja firmowa z woskową pieczęcią i rogami.

### Klasa: Pracownik (pusty obrót ładuje darmowe kręcenie)

#### 101. **Okres Próbny** / PROBATION — zwykły

- **Opis:** „Darmowe kręcenie ładuje się po 3 pustych obrotach zamiast po 5.”
- **Zasada:** maks. ładunków mocy klasy −2.
- **Łączy się z:** „Sumienny Pracownik” (nr 102); wajcha za 10 monet; symbol Klepsydry (darmowa szansa na czas).
- **Ryzyko / wada:** brak; działa tylko przy pustych obrotach.
- **Dziś:** nie – wymaga statu `class_power_max_add`.
- **Ikona:** identyfikator z nabazgranym „3”.

#### 102. **Sumienny Pracownik** / MODEL EMPLOYEE — rzadki

- **Opis:** „Darmowe kręcenie płaci podwójnie.”
- **Zasada:** wygrane z obrotu darmowego (moc klasy) × 2 (monety, Dusze; czas bez zmian).
- **Łączy się z:** „Okres Próbny”; „Uniwersalny Klucz”; Pieczęć jako wild.
- **Ryzyko / wada:** nie można wybrać momentu innego niż naładowana moc.
- **Dziś:** nie – wymaga statu `class_free_spin_mult`.
- **Ikona:** medal „pracownik miesiąca” z dwiema monetami.

#### 103. **Wszechstronne Szkolenie** / CROSS-TRAINING — rzadki

- **Opis:** „Za każdą inną rodzinę pułapek w sali fala płaci 10 monet i 3 Dusze więcej.”
- **Zasada:** `wave_cleared` → 10 monet i 3 Dusze × liczba różnych stojących rodzin (maks. 40 i 12).
- **Łączy się z:** Zestaw Pieczęci ze Sklepu (czwarta rodzina); Kruszarka + Kondensator + Klatka; „Dodatek za Posprzątanie”.
- **Ryzyko / wada:** rozproszenie zamiast mocnej jednej rodziny.
- **Dziś:** nie – wymaga `scaled_instant`.
- **Ikona:** cztery kamienie rodzin na jednym sznurku.

### Klasa: Rzeźnik (gaz)

#### 104. **Premia za Fumigację** / FUMIGATION BONUS — zwykły

- **Opis:** „Każde Czyszczenie ogólne wypłaca 60 monet.”
- **Zasada:** `spell_cast` (cleanup) → +60 monet.
- **Łączy się z:** „Gęsta Mieszanka” (nr 105); stawka 4× (przeładowanie); Pompa Solna dobija stwory w dymie.
- **Ryzyko / wada:** przy progu 8 to najwyżej 1–2 wypłaty na falę.
- **Dziś:** tak (sprawdzić) – do sprawdzenia (`event_hook spell_cast` z `where` po zaklęciu + `add_blood`).
- **Ikona:** butla gazowa z monetą zamiast manometru.

#### 105. **Gęsta Mieszanka** / THICK BLEND — rzadki

- **Opis:** „Komora Czyszczenia napełnia się po 5 symbolach zamiast po 8.”
- **Zasada:** `charge_need` zaklęcia cleanup 8 → 5.
- **Łączy się z:** „Premia za Fumigację”; Dzwonnica Egzorcyzmów (osłabienie w dymie); Deszcz monet + zabójstwa od gazu.
- **Ryzyko / wada:** dym nie sumuje się ze spowolnieniem Zegara Pokuty.
- **Dziś:** nie – wymaga statu `spell_charge_need_add` (z parametrem zaklęcia).
- **Ikona:** kanister z zielonym dymem uciekającym spod korka.

#### 106. **Umowa Utylizacyjna** / DISPOSAL CONTRACT — rzadki

- **Opis:** „Po zabitym bossie dostajesz 8 Zaworów i 100 monet, ale pułapki widmowe kosztują o 25% więcej.”
- **Zasada:** `boss_killed` → +8 Zaworów, +100 monet; `build_cost_mult_ecto` × 1,25.
- **Łączy się z:** tańsze pułapki mechaniczne Rzeźnika; Młyn Relikwii; „Lokata Zakładowa”.
- **Ryzyko / wada:** z bonusem klasy widmowe są o ok. 44% droższe.
- **Dziś:** tak.
- **Ikona:** worek z napisem „ODPAD” przewiązany drutem.

### Klasa: Pokutnik (detektor)

#### 107. **Protokół Ocalenia** / SALVATION PROTOCOL — zwykły

- **Opis:** „Każde odebranie z Alembiku daje 30 Dusz i 2 Zawory oprócz kryształu.”
- **Zasada:** `alembic_collected` → +30 Dusz, +2 Zawory. Wynikiem naczynia dalej jest kryształ.
- **Łączy się z:** „Uszczelka z Demona”; Separator Dusz i Destylator Ektoplazmy; stawka 2 na automacie bojowym.
- **Ryzyko / wada:** wymaga Ocalonych z automatu.
- **Dziś:** tak.
- **Ikona:** fiolka z małym duchem i pieczątką „PRZYJĘTO”.

#### 108. **Czuły Detektor** / SENSITIVE DETECTOR — rzadki

- **Opis:** „Symbol Ducha pada na bębnach przygotowawczych o 50% częściej, symbol Korony o 50% rzadziej.”
- **Zasada:** waga `soul` × 1,5 (4 → 6), waga `crown` × 0,5 (2 → 1); nowe szanse widoczne w tabeli bębnów.
- **Łączy się z:** moc klasy (zwrot po liniach Dusz); „Skraplacz Biurowy”; drogie zaklęcia na stawce 3.
- **Ryzyko / wada:** mniej dużych wygranych monet.
- **Dziś:** nie – wymaga statu `reel_symbol_mod`.
- **Ikona:** antena detektora z falami nad uchem ducha.

#### 109. **Pokuta Odliczona** / PENANCE DEDUCTED — legendarny

- **Opis:** „Kręcenie w walce kosztuje o 40% mniej Dusz.”
- **Zasada:** koszt 5/10/20 → 3/6/12.
- **Łączy się z:** „Czuły Detektor”; „Protokół Ocalenia”; zaklęcie Naprawa (próg 12) staje się realne.
- **Ryzyko / wada:** brak; dlatego legendarny i tylko dla jednej klasy.
- **Dziś:** nie – wymaga statu `battle_fuel_mult`.
- **Ikona:** kwit z przekreślonym duchem i nową, niższą kwotą.

### Klasa: Hazardzista

#### 110. **Poduszka Ryzyka** / RISK CUSHION — rzadki

- **Opis:** „Jeden pusty obrót nie przerywa gorącej serii; przerywają ją dopiero dwa z rzędu.”
- **Zasada:** seria pada po 2 pustych obrotach pod rząd; pusty nie podnosi mnożnika.
- **Łączy się z:** „Podbita Stawka” (nr 111); Pieczęć jako wild; „Uniwersalny Klucz”.
- **Ryzyko / wada:** żadna poza tym, że każdy obrót kosztuje monety.
- **Dziś:** nie – wymaga statu `hot_streak_grace`.
- **Ikona:** płomyk leżący na poduszce.

#### 111. **Podbita Stawka** / RAISED STAKES — legendarny

- **Opis:** „Gorąca seria rośnie do ×7 zamiast ×5, ale obrót kosztuje 15 monet zamiast 10.”
- **Zasada:** maks. mnożnik +2; koszt kręcenia +5.
- **Łączy się z:** „Poduszka Ryzyka”; „Dodatek za Posprzątanie”; „Lokata Zakładowa” jako przeciwny styl (wybór: trzymać albo grać).
- **Ryzyko / wada:** przy przegranej serii monety znikają o 50% szybciej.
- **Dziś:** nie – wymaga statów `hot_streak_max_add`, `reel_cost_add`.
- **Ikona:** stos żetonów z płonącym „×7”.

#### 112. **Fart Urzędowy** / CERTIFIED LUCK — zwykły

- **Opis:** „Każdy rzut monetą, wygrany albo przegrany, daje 80 monet.”
- **Zasada:** `coin_tossed` → +80 monet. Szansa monety dalej 50%.
- **Łączy się z:** Aneks „Umorzenie kary”; „Kawa dla Kontrolera”; va banque i gorąca seria.
- **Ryzyko / wada:** rzuty są rzadkie (Dział Umów, raport), a rzut na raporcie nic już w biegu nie zmienia.
- **Dziś:** tak – `event_hook coin_tossed`.
- **Ikona:** czterolistna koniczyna przybita zszywaczem do druku.

### Klasa: Zegarmistrz

#### 113. **Druga Zmiana** / SECOND SHIFT — rzadki

- **Opis:** „Powtórzony obrót dolewa czas z Klepsydr razy 3.”
- **Zasada:** na obrocie z mocy klasy linia Klepsydr daje czas × 3 (3 s → 9 s).
- **Łączy się z:** „Gruby Piasek” (razem 15 s); Pieczęć jako wild; „Krótsza Sprężyna” (nr 114).
- **Ryzyko / wada:** czas tylko, gdy trafi się linia.
- **Dziś:** nie – wymaga statu `class_respin_time_mult`.
- **Ikona:** tarcza zegara z dwiema parami wskazówek.

#### 114. **Krótsza Sprężyna** / SHORT SPRING — zwykły

- **Opis:** „Powtórka ładuje się po 6 obrotach zamiast po 8.”
- **Zasada:** maks. ładunków mocy klasy −2.
- **Łączy się z:** „Druga Zmiana”; symbol Klepsydry; „Uniwersalny Klucz”.
- **Ryzyko / wada:** brak.
- **Dziś:** nie – wymaga statu `class_power_max_add` (ten sam co w 16).
- **Ikona:** zwinięta sprężyna zegarowa z odciętym końcem.

#### 115. **Jawne Akta Czasu** / TIME AUDIT — legendarny

- **Opis:** „Zegar piętra płynie o 10% wolniej, ale Podejrzenie rośnie od razu o 50%.”
- **Zasada:** `sand_rate_mult` × 0,9; Podejrzenie +50 punktów.
- **Łączy się z:** „Skażona Pieczątka” (+12% obrażeń od razu); „Kawa dla Kontrolera”; „Zamek na Zegarze”.
- **Ryzyko / wada:** kontroler częściej (waga symbolu × 1,5).
- **Dziś:** częściowo – `sand_rate_mult` tak (do sprawdzenia, czy działa na zegar piętra); nowy stat `suspicion_add`.
- **Ikona:** zegar w segregatorze z czerwoną zakładką.

## V. Run piekielny: Siarka i Synowie

„Płacisz później. Z odsetkami.” Moc teraz, rachunek w czasie, zdrowiu pułapek, Podejrzeniu albo Długu. Sufit Podejrzenia 150%; każde +10% ponad sufit = −5 s (nowa zasada do decyzji).

### Jak działają perki firm (dotyczy części V–VII)

**Lojalność** liczona z umów już zapisanych w przebiegu. Unieważniona przez kontrolera też się liczy (jak przy znakach klas).

| Poziom | Warunek | Waga swojej firmy na następnym piętrze (z danych: 50% + 10 pkt za podpis) | Co otwiera |
| --- | --- | --- | --- |
| 1 | netto ≥ 1 | 60% | Siarka: 8 (nr 116–123); NIMB: 7 (nr 136–142) |
| 2 | netto ≥ 2 | 70% | Siarka: 7 (nr 124–130); NIMB: 6 (nr 143–148) |
| 3 | netto ≥ 3 | 80% | Siarka: 5 (nr 131–135); NIMB: 5 (nr 149–153), w tym zwieńczenie |
| Rozdarty | po ≥ 1 umowie z każdą i różnica ≤ 1 | 40–60% | 5 perków rozdartych |

- **Gdzie się pojawiają:** w wyborze perka po hordzie jedno z 3 miejsc ma pieczęć firmy prowadzącej (albo znak rozdarcia). Pozostałe 2 to zwykła pula. Perk trwa do końca przebiegu i liczy się do limitu 10.
- **Utrata poziomu:** wzięte perki zostają, nowe oferty idą za aktualnym poziomem. Wyjątek: zwieńczenie (cena fabularna przy perku).
- **Częstość:** jedna firma na piętro od 2., czyli 4 okazje do bossa. Mój rachunek dla gracza, który bierze tylko jedną firmę: netto 3 do końca piętra 4 ma ok. 21% przebiegów, do piętra 5 ok. 46%. Zwieńczenie jest więc rzadkie. Do sprawdzenia przez Analityka; dodatkowo na części pięter drzwi firmy mogą nie stanąć.
- **Zasada Siarki:** moc teraz, rachunek w czasie, zdrowiu pułapek, Podejrzeniu albo Długu. Sufit Podejrzenia 150% zostaje; każde +10% ponad sufit = −5 s czasu (nowa zasada). Dwie umowy z Siarką (+100% każda) już go osiągają.
- **Zasada NIMB:** porządek i powstrzymanie się. Nagradza nietknięte pułapki, niewydane waluty, niekręcenie i rzadkie klikanie. Nie nagradza czekania na PLAY, bo tam zegar stoi.
- Perki nie zmieniają sal ani zapłaty za falę z samego faktu umowy (decyzja 27.12); premie działają dopiero po wzięciu perka.

Do każdego perka potrzebne jest warunkowanie puli firmą i poziomem (nowe pola `firm`, `loyalty` w `PerkDef`). Pole „Dziś” przy perku dotyczy samego efektu.

### Poziom 1 (netto ≥ 1)

#### 116. **Premia za szkodliwe warunki** / Hazard Pay — zwykły

- **Opis:** „Pułapki biją o 20% mocniej. Po każdej fali tracisz 4 s.”
- **Zasada:** stale `trap_damage_mult` ×1,20; `wave_cleared` → −4 s.
- **Łączy się z:** Kruszarka Rogów; Granat; „Odsetki karne” (nr 124) (dłuższy rachunek opłaca się przy krótkich falach).
- **Ryzyko / wada:** przy długim przebiegu ok. 2 min z zegara.
- **Dziś:** tak – `stat_mod`, `event_hook` + `add_sand_instant`.
- **Ikona:** kask z wypalonym śladem kopyta.

#### 117. **Zaliczka krwią** / Blood Advance — zwykły

- **Opis:** „Od ręki 200 monet. Za 120 s walki tracisz 35 s.”
- **Zasada:** przy wzięciu +200 monet; `delayed` 120 s → −35 s (Dług).
- **Łączy się z:** Cewka Spustowa (150 monet); „Skup organów” (nr 128); budowa pułapki przed bossem.
- **Ryzyko / wada:** Dług przepada przy zejściu (tak jak druki), więc wzięty tuż przed zejściem jest za tani. Do decyzji: czy perkowy Dług przechodzi niżej (proponuję: tak).
- **Dziś:** tak – `add_blood`, `delayed`.
- **Ikona:** koperta z czerwonym odciskiem kciuka.

#### 118. **Cięcie kosztów BHP** / Safety Cutbacks — zwykły

- **Opis:** „Pułapki pracują o 15% szybciej. Po każdej fali każda traci 8% zdrowia.”
- **Zasada:** `machine_cycle_mult` ×0,85; `wave_cleared` → −8% maks. zdrowia każdej pułapki (nie schodzi poniżej 1).
- **Łączy się z:** Destylator Ektoplazmy; Naprawa; „Likwidacja stanowiska” (nr 129).
- **Ryzyko / wada:** bez naprawiania pułapki padają po kilku falach.
- **Dziś:** nie – wymaga nowego efektu `machine_hurt`.
- **Ikona:** przekreślona tabliczka BHP przybita nożem.

#### 119. **Donos na samego siebie** / Self-Report — zwykły

- **Opis:** „Za każdą wizytę kontrolera dostajesz 120 monet i 4 Zawory. Podejrzenie +30%.”
- **Zasada:** przy wzięciu +30% Podejrzenia; `controller_visit` → +120 monet, +4 Zawory.
- **Łączy się z:** „Gorące akta” (nr 127); „Immunitet przez wpłatę” (nr 134); rozporządzenie zabierające monety (odrabiasz część).
- **Ryzyko / wada:** sama wizyta dalej zabiera to, co wybierzesz z rozporządzeń.
- **Dziś:** częściowo – hook tak; Podejrzenie wymaga efektu `suspicion_add`.
- **Ikona:** teczka ze zdjęciem własnej twarzy.

#### 120. **Palacz na etacie** / Furnace Stoker — zwykły

- **Opis:** „Zabity stwór ma 10% szansy dać 1 Duszę. Życie stworów +8%.”
- **Zasada:** `enemy_killed` → 10%: +1 Dusza; `creature_hp_mult` ×1,08.
- **Łączy się z:** Pompa Solna; Wybuch; Piec Oczyszczenia (dużo dobić = paliwo do bębna bojowego).
- **Ryzyko / wada:** twardsze fale od razu.
- **Dziś:** nie – wymaga `chance` w `event_hook` (nowy parametr).
- **Ikona:** łopata z węglikami w kształcie twarzy.

#### 121. **Umowa śmieciowa** / Disposable Contract — zwykły

- **Opis:** „Budowa i Sklep tańsze o 20%. Każda nowa pułapka zaczyna z 75% zdrowia.”
- **Zasada:** `price_mult_all` ×0,80; `machine_built` → −25% zdrowia tej pułapki.
- **Łączy się z:** „Likwidacja stanowiska” (nr 129) (tanie mięso do spalenia); Generator Pieczęci; Młyn Relikwii.
- **Ryzyko / wada:** nowa pułapka może paść od jednego Ciężkiego.
- **Dziś:** częściowo – cena tak; zdrowie wymaga `machine_hurt`.
- **Ikona:** umowa zmięta i wyprostowana żelazkiem.

#### 122. **Krótki lont** / Short Fuse — zwykły

- **Opis:** „Zaklęcia potrzebują o 1 symbol mniej. Każde rzucone zabiera 2 s.”
- **Zasada:** próg każdej komory −1; `spell_cast` → −2 s.
- **Łączy się z:** Cewka i Klucz (rzucasz tylko wtedy, gdy warto płacić); Piorun (próg 4); „Palenie w kotle” (nr 132).
- **Ryzyko / wada:** bez obu części zaklęcia same wyjadają zegar.
- **Dziś:** częściowo – hook tak; próg wymaga `spell_charge_need_add`.
- **Ikona:** lont zawiązany w supeł przy samym ładunku.

#### 123. **Kreatywna księgowość** / Creative Accounting — zwykły

- **Opis:** „+10 Zaworów od ręki. Za 180 s walki Podejrzenie +50%.”
- **Zasada:** +10 Zaworów; `delayed` 180 s → +50% Podejrzenia.
- **Łączy się z:** ulepszenia i tier II; „Gorące akta” (nr 127); „Immunitet przez wpłatę” (nr 134).
- **Ryzyko / wada:** częstsze wizyty w drugiej połowie piętra.
- **Dziś:** częściowo – `add_scrap`, `delayed` tak; `suspicion_add` nowy.
- **Ikona:** liczydło z jednym koralikiem z zęba.

### Poziom 2 (netto ≥ 2)

#### 124. **Odsetki karne** / Penalty Interest — rzadki

- **Opis:** „Za każdy spłacony Dług pułapki biją o 12% mocniej na stałe.”
- **Zasada:** po odpaleniu Długu (każdy `delayed` ze stratą) +0,12 do `trap_damage_mult`, bez limitu w przebiegu.
- **Łączy się z:** „Zaliczka krwią” (nr 117); druk „Zaliczka bez pytań”; „Konsolidacja zadłużenia” (nr 131).
- **Ryzyko / wada:** moc dopiero po zapłaceniu.
- **Dziś:** nie – wymaga zdarzenia `debt_paid` (reszta: `event_hook` + `stat_mod`).
- **Ikona:** rachunek przebity szpikulcem, na nim rosnący słupek.

#### 125. **Mięsny bezpiecznik** / Meat Fuse — rzadki

- **Opis:** „Gdy pułapka pada, wszystkie stwory dostają 150 obrażeń (razy mnożnik piętra).”
- **Zasada:** `machine_broken` → `enemies_damage_all` 150.
- **Łączy się z:** „Cięcie kosztów BHP” (nr 118); „Umowa śmieciowa” (nr 121); „Likwidacja stanowiska” (nr 129).
- **Ryzyko / wada:** tracisz pułapkę, więc to ratunek, nie plan na bossa.
- **Dziś:** tak – `event_hook` + `enemies_damage_all`.
- **Ikona:** bezpiecznik ceramiczny z zębami w środku.

#### 126. **Nadgodziny bez zapłaty** / Unpaid Overtime — rzadki

- **Opis:** „Nadgodziny zamiast czasu dają +60% obrażeń pułapek na 8 s. Każde Nadgodziny −3 s.”
- **Zasada:** czar `overtime` podmieniony: zamiast +3 s → −3 s i `trap_damage_mult` ×1,6 na 8 s.
- **Łączy się z:** Rozruch (naraz szybciej i mocniej); „Krótki lont” (nr 122); Generator Światła Sakralnego na bossie.
- **Ryzyko / wada:** znika źródło czasu.
- **Dziś:** nie – wymaga efektu `spell_override`.
- **Ikona:** karta zegarowa z wyrwaną godziną wyjścia.

#### 127. **Gorące akta** / Hot File — rzadki

- **Opis:** „Za każde 30% Podejrzenia pułapki biją o 8% mocniej.”
- **Zasada:** maks. +40% przy 150%; liczone na bieżąco.
- **Łączy się z:** „Donos na samego siebie” (nr 119), „Kreatywna księgowość” (nr 123); umowa z Siarką (+100%); „Immunitet przez wpłatę” (nr 134).
- **Ryzyko / wada:** przy 150% szansa kontrolera na kręcenie rośnie z ok. 1,3% do ok. 3% (z dzisiejszych wag).
- **Dziś:** nie – wymaga warunku `suspicion` w `cond_stat_mod` (planned).
- **Ikona:** segregator, z którego idzie dym.

#### 128. **Skup organów** / Organ Buyback — rzadki

- **Opis:** „Po fali możesz oddać 20 s za 150 monet i 25 Dusz (raz na piętro).”
- **Zasada:** nowa akcja na przerwie; raz na piętro.
- **Łączy się z:** Sklep; budowa przed bossem; „Palenie w kotle” (nr 132) (Dusze na bęben). To opłata od ręki, nie Dług, więc nie liczy się do perka 9.
- **Ryzyko / wada:** czasu nie odzyskasz poza automatem i bossami.
- **Dziś:** nie – wymaga nowego efektu `trade_action` (koszt czasu za waluty).
- **Ikona:** słoik z nerką i metką cenową.

#### 129. **Likwidacja stanowiska** / Position Eliminated — rzadki

- **Opis:** „Przed bossem rozbierz najsłabszą pułapkę: pozostałe biją o 35% mocniej w tej walce.”
- **Zasada:** decyzja tak/nie przed bossem i mini-bossem; `dismantle_weakest` + `trap_damage_mult` ×1,35 do końca walki.
- **Łączy się z:** „Umowa śmieciowa” (nr 121); „Mięsny bezpiecznik” (nr 125) nie działa (to rozbiórka, nie zniszczenie); Kruszarka z kryształami.
- **Ryzyko / wada:** zostajesz z mniejszą liczbą pułapek na resztę piętra.
- **Dziś:** nie – wymaga akcji wyboru przed walką; same efekty istnieją (`dismantle_weakest`, `stat_mod`).
- **Ikona:** krzesło biurowe z przywiązaną kartką „wolne”.

#### 130. **Siarkowe opary** / Sulphur Fumes — rzadki

- **Opis:** „Czyszczenie zadaje 2× obrażenia, ale Twoje pułapki w dymie tracą 10% zdrowia.”
- **Zasada:** DPS dymu 25 → 50; po rzucie każda pułapka −10% zdrowia.
- **Łączy się z:** Krótki lont; „Mięsny bezpiecznik” (nr 125); Rozdzielacz Klątw.
- **Ryzyko / wada:** seria Czyszczeń niszczy własne pole.
- **Dziś:** nie – wymaga `spell_override` i `machine_hurt`.
- **Ikona:** żółta chmura wyżerająca dziurę w fartuchu.

### Poziom 3 (netto ≥ 3)

#### 131. **Konsolidacja zadłużenia** / Debt Consolidation — rzadki

- **Opis:** „Wszystkie Długi płacisz dopiero przy bossie, za to o 25% większe.”
- **Zasada:** zaległe `delayed` ze stratą czasu sumują się i odpalają przy wejściu na bossa głównego ×1,25.
- **Łączy się z:** „Zaliczka krwią” (nr 117); „Odsetki karne” (nr 124) (spłata dużego Długu przed walką liczy się od razu); Zaliczka.
- **Ryzyko / wada:** można wejść na bossa z resztką zegara.
- **Dziś:** nie – wymaga efektu `debt_defer`.
- **Ikona:** wszystkie rachunki spięte jedną kością.

#### 132. **Palenie w kotle** / Burn the Books — rzadki

- **Opis:** „Kręcenie bojowe bez Dusz kosztuje 6 s i ładuje komory podwójnie.”
- **Zasada:** przy braku Dusz wajcha bojowa pozostaje aktywna; koszt −6 s, `gain_mult` ×2.
- **Łączy się z:** „Krótki lont” (nr 122); „Nadgodziny bez zapłaty” (nr 126); Piorun.
- **Ryzyko / wada:** łatwo przepalić zegar; koszt widoczny na wajsze.
- **Dziś:** nie – wymaga nowego paliwa w `battle_fuel` (efekt `battle_fuel_time`).
- **Ikona:** księga rachunkowa w palenisku.

#### 133. **Udział w wyrzutach sumienia** / Guilt Dividend — rzadki

- **Opis:** „Udziały za wygrane zlecenie +30%. Życie bossów +20%.”
- **Zasada:** `shares_mult` ×1,3; życie bossów ×1,2.
- **Łączy się z:** „Prokura Samego Dołu” (nr 135); Piętno; trudny poziom.
- **Ryzyko / wada:** po przegranej premia nie działa.
- **Dziś:** częściowo – `shares_mult` tak; życie tylko bossów wymaga statu `boss_hp_mult` (albo `boss_damage_mult` ×0,83: tak).
- **Ikona:** czek z plamą w kształcie rogów.

#### 134. **Immunitet przez wpłatę** / Paid Immunity — rzadki

- **Opis:** „Wizytę kontrolera możesz spłacić 40 s czasu zamiast rozporządzenia.”
- **Zasada:** na ekranie rozporządzeń dodatkowy przycisk „−40 s”.
- **Łączy się z:** „Donos na samego siebie” (nr 119) (wizyta daje łup i możesz go zachować); „Gorące akta” (nr 127); „Kreatywna księgowość” (nr 123).
- **Ryzyko / wada:** czas; przy częstych wizytach nie do utrzymania.
- **Dziś:** nie – wymaga opcji `decree_bribe`.
- **Ikona:** gruba koperta wsunięta pod pieczątkę.

#### 135. **Prokura Samego Dołu** / Power of Attorney — legendarny (ZWIEŃCZENIE)

- **Opis:** „Pułapki biją 2× mocniej. Każda fala zabiera na stałe 1 Gniazdo albo 30 s.”
- **Zasada:** `trap_damage_mult` ×2; przed każdą falą gracz wybiera, co płaci: Gniazdo (z pułapką, która w nim stoi, do końca piętra) albo 30 s.
- **Łączy się z:** „Odsetki karne” (nr 124); „Mięsny bezpiecznik” (nr 125); kryształ Onyksu.
- **Ryzyko / wada:** pole się kurczy, a nowe piętro oddaje Gniazda, więc na długim piętrze boli najbardziej.
- **Dziś:** częściowo – obrażenia i czas tak; zabranie Gniazda wymaga efektu `slot_seal`.
- **Ikona:** pieczęć notarialna z przyklejonym ciągle żywym palcem.
- **Cena fabularna:** podpisujesz pełnomocnictwo. Do końca przebiegu drzwi NIMB pokazują kartkę „Klient nieubezpieczalny” (nie można u nich podpisać), a wygrana dopisuje w aktach postaci adnotację „własność Siarki i Synów”. Perk z tym zapisem nie znika.

## VI. Run niebiański: NIMB

„Cierpliwość jest objęta polisą.” Porządek i powstrzymanie się: nietknięte pułapki, niewydane waluty, rzadkie klikanie.

### Poziom 1 (netto ≥ 1)

#### 136. **Czyste biurko** / Clean Desk — zwykły

- **Opis:** „Fala bez zniszczonej i wyłączonej pułapki daje +30 monet.”
- **Zasada:** po fali bez `machine_broken` i `machine_disrupted` → +30 monet (baza za falę 50).
- **Łączy się z:** Projektor Sigili; Generator Pieczęci; „Passa bez szkód” (nr 143).
- **Ryzyko / wada:** brak.
- **Dziś:** nie – wymaga warunku w `where` (czysta fala); reszta tak.
- **Ikona:** biurko z jednym równo położonym ołówkiem.

#### 137. **Przegląd okresowy** / Scheduled Inspection — zwykły

- **Opis:** „Po każdej fali najsłabsza pułapka odzyskuje 25% zdrowia.”
- **Zasada:** `wave_cleared` → +25% maks. zdrowia jednej pułapki z najmniejszym procentem.
- **Łączy się z:** Destylator Ektoplazmy; „Passa bez szkód” (nr 143); Pieczęć muru.
- **Ryzyko / wada:** Brak.
- **Dziś:** nie – wymaga efektu `machine_repair_weakest`.
- **Ikona:** naklejka przeglądu z małą aureolą.

#### 138. **Cisza w pracy** / Quiet Hours — zwykły

- **Opis:** „Stwory spowalniają i wyłączają pułapki o 40% krócej.”
- **Zasada:** czas trwania `slow` i `disable` ×0,6.
- **Łączy się z:** Zegar Pokuty; Kompresor Mgły; „Czyste biurko” (nr 136).
- **Ryzyko / wada:** Brak.
- **Dziś:** nie – wymaga statu `reach_duration_mult`.
- **Ikona:** tabliczka „Nie przeszkadzać” na klamce z kości.

#### 139. **Druk w trzech kopiach** / Triplicate — zwykły

- **Opis:** „Co 3. kręcenie przygotowawcze jest darmowe.”
- **Zasada:** licznik widoczny przy wajsze; 3., 6., 9. kręcenie bez kosztu.
- **Łączy się z:** „Lokata Zakładowa” (nr 91); Kwarc z wygranych; klucze i Dusze z bębnów.
- **Ryzyko / wada:** Brak.
- **Dziś:** nie – wymaga efektu `free_spin_every`.
- **Ikona:** trzy kalki, na wierzchniej złoty stempel.

#### 140. **Polisa od ognia** / Fire Policy — zwykły

- **Opis:** „Pierwsza zniszczona pułapka na piętrze wraca z 50% zdrowia.”
- **Zasada:** raz na piętro po `machine_broken` naprawa tej pułapki do 50%.
- **Łączy się z:** Generator Pieczęci; „Bierzmowanie pieczęci” (nr 146); Pompa Solna na przedzie drogi.
- **Ryzyko / wada:** Brak.
- **Dziś:** częściowo – `once_per_life` istnieje; potrzebny limit na piętro i `machine_repair_weakest`.
- **Ikona:** polisa z nadpalonym rogiem i nienaruszonym środkiem.

#### 141. **Sterylne narzędzia** / Sterile Tools — zwykły

- **Opis:** „Nietknięta pułapka (100% zdrowia) bije o 20% mocniej.”
- **Zasada:** warunek liczony dla każdej pułapki osobno.
- **Łączy się z:** „Przegląd okresowy” (nr 137); Generator Światła Sakralnego; Projektor Sigili.
- **Ryzyko / wada:** jeden cios zdejmuje premię.
- **Dziś:** nie – wymaga warunku `full_hp` w `cond_stat_mod`.
- **Ikona:** skalpel w foliowej saszetce z pieczątką.

#### 142. **Dieta bezgotówkowa** / Cashless Fast — zwykły

- **Opis:** „Jeśli w Sklepie nic nie kupisz, dostajesz 2 Zawory i 15 Dusz.”
- **Zasada:** wyjście ze Sklepu bez zakupu → +2 Zawory, +15 Dusz.
- **Łączy się z:** „Lokata Zakładowa” (nr 91); „Skarbiec pokory” (nr 145); budowanie z Zaworów.
- **Ryzyko / wada:** rezygnujesz z towarów (w tym części spustu).
- **Dziś:** nie – wymaga zdarzenia `shop_left` z warunkiem (reszta tak).
- **Ikona:** pusty koszyk ze wstążką uznania.

### Poziom 2 (netto ≥ 2)

#### 143. **Passa bez szkód** / Claim-Free Record — rzadki

- **Opis:** „Każda czysta fala z rzędu: +8% obrażeń pułapek, maks. +40%. Uszkodzenie zeruje.”
- **Zasada:** licznik fal bez żadnego trafienia pułapki (`machine_hit`).
- **Łączy się z:** „Czyste biurko” (nr 136), „Przegląd okresowy” (nr 137), „Sterylne narzędzia” (nr 141); Generator Pieczęci; Zegar Pokuty.
- **Ryzyko / wada:** jedna zła fala kasuje wszystko.
- **Dziś:** nie – wymaga efektu `streak_stat_mod`.
- **Ikona:** kalendarz z samymi zielonymi ptaszkami.

#### 144. **Odroczony wyrok** / Stay of Execution — rzadki

- **Opis:** „Fala, w której nie klikniesz żadnej umiejętności, zostawia w każdej komorze +2 symbole.”
- **Zasada:** tylko przy komplecie części; `wave_cleared` bez `spell_cast` → +2 do komór.
- **Łączy się z:** Cewka i Klucz; salwa Piorun + Piętno na bossie; „Rozgrzeszenie kwartalne” (nr 150).
- **Ryzyko / wada:** fala bez zaklęć; bez części perk nie działa (i nie jest wtedy oferowany).
- **Dziś:** nie – wymaga `battle_meter_add`.
- **Ikona:** złożona kosa w futerale z metką „nie otwierać”.

#### 145. **Skarbiec pokory** / Vault of Modesty — rzadki

- **Opis:** „Za każde 100 niewydanych monet pułapki biją o 6% mocniej (maks. 30%).”
- **Zasada:** liczone z bieżącego salda.
- **Łączy się z:** „Lokata Zakładowa” (nr 91), „Druk w trzech kopiach” (nr 139), „Dieta bezgotówkowa” (nr 142).
- **Ryzyko / wada:** każdy zakup osłabia pole – decyzja przy każdym wydatku.
- **Dziś:** nie – wymaga warunku `wallet` w `cond_stat_mod`.
- **Ikona:** zaryglowana szafa z poświatą z dziurki.

#### 146. **Bierzmowanie pieczęci** / Sealed Blessing — rzadki

- **Opis:** „Rodzina Pieczęci otwarta od ręki, a jej budowa tańsza o 30%.”
- **Zasada:** `family_unlock` seal; `build_cost_mult_seal` ×0,7.
- **Łączy się z:** Generator Pieczęci; Piec Oczyszczenia; Rozdzielacz Klątw; „Passa bez szkód” (nr 143).
- **Ryzyko / wada:** miejsca w Gniazdach dla rodziny o małej sile ciosu.
- **Dziś:** tak – `family_unlock`, `stat_mod`.
- **Ikona:** biała pieczęć woskowa na żelaznych drzwiach.

#### 147. **Wolne krzesło** / Vacant Chair — rzadki

- **Opis:** „Każde puste Gniazdo daje +4% obrażeń pułapek (maks. +32%).”
- **Zasada:** 12 Gniazd; maks. przy 4 pułapkach lub mniej.
- **Łączy się z:** mocne pojedyncze pułapki z kryształami; „Skarbiec pokory” (nr 145); „Sterylne narzędzia” (nr 141).
- **Ryzyko / wada:** mniej pułapek = dziury w drogach.
- **Dziś:** nie – wymaga warunku `empty_slots`.
- **Ikona:** puste krzesło z wyhaftowaną poduszką.

#### 148. **Likwidacja szkody** / Settlement — rzadki

- **Opis:** „Gdy Tykacz ukradnie Ci czas, dostajesz za każdą sekundę 3 Dusze.”
- **Zasada:** `time_stolen` → +3 Dusze × sekundy (czasu nie oddaje).
- **Łączy się z:** bęben bojowy; Rozruch; Klatka Rezonansu.
- **Ryzyko / wada:** nagradza dopuszczenie Tykacza – limit 60 Dusz na piętro.
- **Dziś:** tak – z parametrem „za jednostkę” i limitem w `event_hook` (mały nowy parametr `per`, `cap`).
- **Ikona:** budzik w gipsie z formularzem szkody.

### Poziom 3 (netto ≥ 3)

#### 149. **Kwarantanna** / Quarantine — rzadki

- **Opis:** „Pierwsze 3 s każdej fali stwory idą o 50% wolniej i nie mogą bić pułapek.”
- **Zasada:** na `wave_started` czasowe spowolnienie i osłona.
- **Łączy się z:** Kompresor Mgły; Zegar Pokuty; „Passa bez szkód” (nr 143).
- **Ryzyko / wada:** przy dużej fali wejścia rozciągają się tylko na początku.
- **Dziś:** nie – wymaga efektu `wave_opening` (spowolnienie + `machine_shield_timed`).
- **Ikona:** taśma ostrzegawcza z piór.

#### 150. **Rozgrzeszenie kwartalne** / Quarterly Absolution — rzadki

- **Opis:** „Po każdym mini-bossie Podejrzenie spada o 60%. Kosztuje 40 Dusz, inaczej nic.”
- **Zasada:** decyzja po `boss_killed` (mini): zapłać 40 Dusz → −60% Podejrzenia.
- **Łączy się z:** druki NIMB (+50% za podpis); „Lokata Zakładowa” (nr 91); „Wzorowa dokumentacja” (nr 152).
- **Ryzyko / wada:** Dusze to też paliwo bębna bojowego (8 kręceń).
- **Dziś:** nie – wymaga `suspicion_add` (ujemne) i oferty z ceną.
- **Ikona:** miotełka zamiatająca akta pod dywan z chmur.

#### 151. **Mur dobrej woli** / Goodwill Wall — rzadki

- **Opis:** „Raz na falę wszystkie pułapki są nietykalne przez 4 s (przycisk).”
- **Zasada:** akcja w fali, 1 ładunek na falę; bez refleksu w praktyce, bo można włączyć w dowolnej chwili tłoku.
- **Łączy się z:** „Passa bez szkód” (nr 143) (ratuje passę); Młyn Relikwii; Naprawa.
- **Ryzyko / wada:** element wyboru chwili – jeśli autor uzna to za zręcznościowe, wersja automatyczna: przy pierwszym trafieniu w fali.
- **Dziś:** nie – wymaga `machine_shield_timed`.
- **Ikona:** parasol z piór nad kowadłem.

#### 152. **Wzorowa dokumentacja** / Immaculate Records — rzadki

- **Opis:** „Kontroler przy Podejrzeniu poniżej 100% daje Ci 3 Zawory zamiast rozporządzenia.”
- **Zasada:** wizyta przy < 100% nie pokazuje rozporządzeń.
- **Łączy się z:** „Rozgrzeszenie kwartalne” (nr 150); „Dieta bezgotówkowa” (nr 142).
- **Ryzyko / wada:** jeden podpis Siarki (+100%) wyłącza.
- **Dziś:** nie – wymaga efektu `decree_waive_if`.
- **Ikona:** idealnie równy stos teczek z aureolą.

#### 153. **Polisa na życie wieczne** / Eternal Life Policy — legendarny (ZWIEŃCZENIE)

- **Opis:** „Pułapki nie mogą zostać zniszczone, a boss dostaje 25% więcej obrażeń. Nie możesz już nic rozebrać ani przenieść.”
- **Zasada:** zdrowie pułapki nie spada poniżej 1 (wtedy tylko wyłączona na 3 s); `boss_damage_mult` ×1,25; akcje rozbiórki i przenoszenia zablokowane do końca przebiegu. Wyjątek: ustawienie po wejściu na nowe piętro (raz).
- **Łączy się z:** „Wolne krzesło” (nr 147); „Bierzmowanie pieczęci” (nr 146); Rozdzielacz Klątw.
- **Ryzyko / wada:** złe ustawienie zostaje na całe piętro.
- **Dziś:** częściowo – `boss_damage_mult` tak; reszta wymaga `machine_undying` i `action_lock`.
- **Ikona:** złota polisa przykuta łańcuchem do nadgarstka.
- **Cena fabularna:** w polisie drobnym drukiem jesteś „przedmiotem ubezpieczenia”. Drzwi Siarki wiszą zaplombowane, a po wygranej akta mówią: „Pracownik objęty ochroną bezterminową. Wypowiedzenie niemożliwe.”

## VII. Perki rozdarte (obie firmy)

Warunek: po co najmniej 1 umowie z każdą i różnica podpisów ≤ 1. Gdy różnica urośnie, premie gasną do powrotu równowagi.

#### 154. **Podwójna księgowość** / Double Entry — rzadki

- **Opis:** „Każda strata czasu z umowy lub perka daje 2 monety za sekundę.”
- **Zasada:** czas z Długu i haczyków → monety ×2 za sekundę.
- **Łączy się z:** „Premia za szkodliwe warunki” (nr 116), „Zaliczka krwią” (nr 117); Nadciśnienie; Lokata Zakładowa.
- **Ryzyko / wada:** nie zwraca czasu.
- **Dziś:** nie – wymaga zdarzenia `debt_paid` i parametru `per`.
- **Ikona:** dwie księgi zszyte grzbietami, biała i czarna.

#### 155. **Dwóch przełożonych** / Two Bosses — rzadki

- **Opis:** „+8% obrażeń pułapek za każdą podpisaną umowę, obu firm.”
- **Zasada:** liczone od wszystkich podpisów; maks. +56% w przebiegu z głębią.
- **Łączy się z:** Gorące akta; „Odsetki karne” (nr 124); „Świetlista procedura”.
- **Ryzyko / wada:** każdy podpis podnosi Podejrzenie.
- **Dziś:** nie – wymaga warunku `contracts` w `cond_stat_mod`.
- **Ikona:** identyfikator z dwiema smyczami ciągnącymi w przeciwne strony.

#### 156. **Mediacja** / Arbitration — rzadki

- **Opis:** „Na drzwiach firmy widzisz 1 druk więcej (4 zamiast 3).”
- **Zasada:** `side_deals.shown` +1.
- **Łączy się z:** łatwiej trzymać równowagę i dobrać Gwarancję; „Donos na samego siebie” (nr 119); „Rozgrzeszenie kwartalne” (nr 150).
- **Ryzyko / wada:** brak.
- **Dziś:** nie – wymaga statu `side_deals_shown_add`.
- **Ikona:** stół z krzesłami po obu stronach i czterema długopisami.

#### 157. **Niezależny audytor** / Independent Auditor — rzadki

- **Opis:** „Zaklęcia rzucają się 2 razy, gdy padnie co 4. z nich.”
- **Zasada:** licznik `spell_cast`; każde 4. powtórzone.
- **Łączy się z:** Krótki lont; Odroczony wyrok; Wybuch.
- **Ryzyko / wada:** brak; widać licznik.
- **Dziś:** nie – wymaga efektu `spell_echo`.
- **Ikona:** oko w lupie, tęczówka w dwóch kolorach.

#### 158. **Wolny strzelec obu dworów** / Free Agent — legendarny

- **Opis:** „+25% Udziałów i +20% obrażeń przeciw bossom, dopóki nikt Cię nie ma na własność.”
- **Zasada:** `shares_mult` ×1,25, `boss_damage_mult` ×1,2 przy spełnionym warunku rozdarcia i ≥ 3 umowach łącznie.
- **Łączy się z:** Dwóch przełożonych; Mediacja; trudny poziom.
- **Ryzyko / wada:** czwarta czy piąta umowa w jedną stronę gasi premię.
- **Dziś:** częściowo – staty tak; warunek wymaga `cond_stat_mod` (`weight_balanced`).
- **Ikona:** linoskoczek nad dwoma otwartymi segregatorami.

### Jak wygląda cały run (propozycja)

Decyzja 27.12: firmy nie zmieniają sal, cen ani zapłaty za falę. Wszystko poniżej poza perkami to **nowe propozycje do decyzji**, ułożone tak, żeby tej zasady nie łamać.

### Run piekielny
- **Piętro 1:** bez firm, budujesz zwyczajnie.
- **Piętro 2:** pierwszy podpis (np. Zaliczka, Nadciśnienie). Podejrzenie +100%. Otwiera się poziom 1.
- **Piętra 3–4:** poziom 2 i 3. Pole bije mocno, zegar i zdrowie pułapek topnieją, kontroler wpada częściej. Planujesz, kiedy przyjdą Długi.
- **Piętro 5:** boss z dużym atakiem i mało czasu w rezerwie.
- **Sklep:** dodatkowe, szóste miejsce „Spod lady Siarki”: towar za sekundy albo Podejrzenie (np. Zawory za 25 s; kryształ za +30%). Zwykłe towary i ceny bez zmian.
- **Nagrody:** po mini-bossie zamiast wypłaty zapasowej można wziąć „Premię za ofiarę”: 250 monet za rozbiórkę jednej pułapki. Skrzynki z pieczęcią Siarki.
- **Koniec:** boss 5 pada, demon-przedstawiciel wystawia fakturę. Ekran: „Zamykam zlecenie” (pieczątka czerwona, wpis „rozliczony w naturze”) albo „Schodzę” (Długi przechodzą na dół, +premia Udziałów). Znak klasy Siarki. Porażka: akta „windykacja zakończona”.

### Run niebiański
- **Piętro 1:** budujesz szeroko i ostrożnie, odkładasz monety.
- **Piętro 2:** pierwszy podpis NIMB (opłata z góry: monety, Dusze, Zawory). Podejrzenie +50%.
- **Piętra 3–4:** rośnie passa czystych fal i skarbiec. Grasz o to, by nic nie dostało ciosu i nic nie wydać bez potrzeby. Mniej kręcenia, więcej ustawiania.
- **Piętro 5:** boss przy nietkniętym polu i z zapasem czasu.
- **Sklep:** dodatkowe miejsce „Gablota NIMB”: polisy jednorazowe (osłona jednej pułapki na falę, zdjęcie 50% Podejrzenia). Płacisz z góry, bez haczyków. Zwykłe towary i ceny bez zmian.
- **Nagrody:** po piętrze bez straty pułapki „Dyplom wzorowego stanowiska”: wybór 2 Zawory albo naprawa wszystkiego. Nagroda za niewzięcie: pominięcie wyboru perka daje 40 Dusz.
- **Koniec:** boss 5 pada, przedstawiciel NIMB prosi o podpis na odbiorze. Pieczątka błękitna, wpis „zlecenie wykonane zgodnie z procedurą, zastrzeżeń brak (na razie)”. Znak klasy NIMB. Porażka: „polisa nie obejmuje tego zdarzenia”.

## 10 gotowych buildów

1. **Sieć prądu** – „Licencja na prąd” (nr 23), „Przepięcie kontrolowane” (nr 24), „Uziemienie przez kadry” (nr 25), „Druk przewodzący” (nr 1). Cztery pułapki Tesli przy jednym wejściu i Piorun klikany z Cewką i Kluczem. Czekasz na tłum, potem jeden klik i wszystkie Tesle strzelają naraz. Słabość: pułapki blisko siebie giną razem.
2. **Zamrożone akta** – „Sól w ranach” (nr 2), „Zaległe odsetki” (nr 18), „Umowa zbiorowa z duchami” (nr 26), „Utylizacja przez transport” (nr 6). Spowalniasz i unieruchamiasz (Zegar Pokuty, Pompa z solą, Klatka), potem dobijasz. Dusze wracają z unieruchomionych. Gra spokojna, dobra na silne stwory, słaba na bossa odpornego na dobijanie.
3. **Kasa bez dna** – „Waluta w obu kieszeniach” (nr 9), „Praca na akord” (nr 16), „Zegar premiowy” (nr 14), „Debet służbowy” (nr 19). Automat przygotowawczy to Twoja broń: kręcisz, kupujesz w Sklepie, zakupy oddają czas, debet daje obrażenia. Mało pułapek na początku, mocny środek przebiegu.
4. **Pełna hala** – „Pełna obsada” (nr 12), „Zamówienie hurtowe” (nr 13), „Łatanie ektoplazmą” (nr 27), „Recykling iskier” (nr 4). Dużo tanich pułapek, Destylator je utrzymuje, Piorun je łata. Liczba gniazd (12) to Twój limit; kontrola zabierająca pułapkę boli mniej.
5. **Szefowa zmiana** – „Specjalista na etacie” (nr 17), „Nadgodziny płatne z góry” (nr 5), „Premia za szkodę” (nr 20), „Tarcza jako broń” (nr 7). Po jednej pułapce każdego typu (Kruszarka, Święte Światło, Projektor, Kompresor). Krótkie okna po Nadgodzinach to czas na bossa.
6. **Tarcza i kolec** – „Tarcza jako broń” (nr 7), „Deszcz Zaworów” (nr 99), „Premia za szkodę” (nr 20), „Recykling iskier” (nr 4). Chcesz być bity: Kompresor ściąga stwory, tarcze oddają ciosy, zniszczona pułapka płaci. Trzeba pilnować jednej pułapki, która ma przeżyć.
7. **Wysokie ryzyko** – „Zmiana na czarnej liście” (nr 21), „Nierzetelna księgowość” (nr 10), „Recykling ektoplazmy” (nr 42), „Zysk z opóźnienia” (nr 22). Umowy Siarki, stawka 4x, Podejrzenie rośnie razem z mocą. Kontroler przychodzi częściej; grasz o szybką wygraną przed jego drukami.
8. **Archiwum płonie** – „Wrzutka do akt” (nr 8), „Akta zbiorcze” (nr 11), „Kolejka do okienka” (nr 15), „Dzwonek na obiad” (nr 3). Piec i Archiwum (z Zestawem Pieczęci), Dzwonnica osłabia tłum przed zaklęciem. Siła rośnie z każdym zabitym na piętrze; trudny start.
9. **Spółdzielnia** – „Umowa zbiorowa z duchami” (nr 26), „Łatanie ektoplazmą” (nr 27), „Zwolnienie z pracy” (nr 28), „Pełna obsada” (nr 12). Widmowe pułapki i duchy sojusznicze. Dużo ciał na drodze, mało klikania. Słaby na Tykaczy (nie ma czym wybrać).
10. **Dzwon i iskra** – „Dzwonek na obiad” (nr 3), „Nadgodziny płatne z góry” (nr 5), „Recykling ektoplazmy” (nr 42), „Zaległe odsetki” (nr 18). Dzwonnica i Zegar Pokuty, częste zaklęcia, zwrot Dusz. Styl "automat bitewny na pierwszym miejscu", pułapki tylko przygotowują ofiary.

## 20 najmocniejszych combo

Ocena „na papierze”, bez symulacji.

| # | Combo | Co robi | Dlaczego może być za mocne |
| --- | --- | --- | --- |
| 1 | „Prokura Samego Dołu” (nr 135) + „Odsetki karne” (nr 124) + „Zaliczka krwią” (nr 117) | ×2 obrażeń, a każdy spłacony Dług dodaje kolejne +12% | „Odsetki karne” (nr 124) nie ma limitu; mnożnik 2 razy rosnąca suma |
| 2 | „Wszystko na jedną kartę” (nr 55) + „Umowa o dzieło z maszyną” (nr 41) + „Tania kadra” (nr 43) | zaklęcia do ×4,6 przy pustej sali, automat płaci +50% | całe pułapki stają się zbędne; kara −20% obrażeń pułapek nic wtedy nie kosztuje |
| 3 | „Krwiobieg Dusz” (nr 54) + „Recykling ektoplazmy” (nr 42) + „Zaliczka na bitwę” (nr 57) + „Nierzetelna księgowość” (nr 10) | zabici płacą Dusze, Dusze kręcą automat, automat zabija | pętla bez końca; chroni tylko limit 30 Dusz na falę |
| 4 | „Utylizacja przez transport” (nr 6) + „Recykling ektoplazmy” (nr 42) + „Pokuta Odliczona” (nr 109) | dobicia dają 8 Dusz, kręcenie o 40% tańsze | Dusze z samych pułapek opłacają ciągłe zaklęcia |
| 5 | „Licencja na prąd” (nr 23) + „Przepięcie kontrolowane” (nr 24) + „Uziemienie przez kadry” (nr 25) + „Transformator na akord” (nr 61) | komplet tesli: tempo, więcej skoków, Piorun strzela całą rodziną | trzy premie mnożą się; jeden klik czyści falę |
| 6 | „Uziemienie przez kadry” (nr 25) + „Tania kadra” (nr 43) + „Zawyżone normy” (nr 49) | tani, częsty Piorun uruchamiający wszystkie tesle | „dodatkowy atak” przy każdym Piorunie omija czas cyklu |
| 7 | „Uniwersalny Klucz” (nr 98) + „Deszcz Zaworów” (nr 99) + „Tani serwisant” (nr 75) | Zawory z linii i z wraków, naprawa tańsza | psucie pułapek może się opłacać |
| 8 | „Lokata Zakładowa” (nr 91) + „Waluta w obu kieszeniach” (nr 9) + „Debet służbowy” (nr 19) | odsetki od monet, podwójne wypłaty, kredyt | ekonomia rośnie wykładniczo między piętrami |
| 9 | „Zegar premiowy” (nr 14) + „Debet służbowy” (nr 19) | zakupy na kredyt oddają czas na zegarze | jedyne źródło czasu ze Sklepu; łamie zasadę „czas tylko z automatu i bossów” |
| 10 | „Skażona Pieczątka” (nr 97) + „Gorące akta” (nr 127) + „Jawne Akta Czasu” (nr 115) | dwie premie od Podejrzenia naraz (+36% i +40%) i wolniejszy zegar | przy 150% to ok. +90%, a kontroler wpada najwyżej raz na piętro |
| 11 | „Podbita Stawka” (nr 111) + „Poduszka Ryzyka” (nr 110) + „Premia za passę” (nr 31) | seria do ×7, jeden pusty obrót nie przerywa | ogon rozkładu: pojedyncze piętro może dać ogromne wypłaty |
| 12 | „Teczka personalna” (nr 34) + „Etat zlikwidowany” (nr 35) + „Okienko numer cztery” (nr 33) | zawężony bęben i dodatkowy wzór rogów | dwa zawężenia z rzędu mocno podnoszą częstość linii |
| 13 | „Druga Zmiana” (nr 113) + „Gruby Piasek” (nr 86) + „Krótsza Sprężyna” (nr 114) | powtórka daje czas ×3, każde dolanie +2 s | zegar może nie maleć – nieskończone życie |
| 14 | „Centrala” (nr 85) + „Biurko przy wejściu” (nr 67) | zasięg na całą salę i premie od pozycji przestają kosztować | „Centrala” (nr 85) usuwa całą decyzję o ustawieniu |
| 15 | „Ugoda z audytorem” (nr 84) + „Płatny przestój” (nr 80) + „Cisza w pracy” (nr 138) | boss tylko wyłącza, każde wyłączenie daje Dusze | niszczący boss przestaje być groźny |
| 16 | „Polisa na życie wieczne” (nr 153) + „Wolne krzesło” (nr 147) + „Praca zdalna” (nr 69) | pułapki niezniszczalne, mało i mocne | główne zagrożenie gry znika |
| 17 | „Passa bez szkód” (nr 143) + „Mur dobrej woli” (nr 151) + „Przegląd okresowy” (nr 137) | seria czystych fal do +40% chroniona osłoną i naprawą | premia praktycznie stała, bez ryzyka |
| 18 | „Komisja międzydziałowa” (nr 71) + „Kontrola krzyżowa” (nr 83) + „Specjalista na etacie” (nr 17) | cztery rodziny po jednej sztuce: +25%, boss +40%, +60% za jedyną sztukę | trzy premie za to samo ustawienie |
| 19 | „Mięsny bezpiecznik” (nr 125) + „Umowa śmieciowa” (nr 121) + „Cięcie kosztów BHP” (nr 118) | tanie pułapki padają i za każdą stwory dostają 150 | samonapędzające się bomby; skaluje się z mnożnikiem piętra |
| 20 | „Dwóch przełożonych” (nr 155) + „Wolny strzelec obu dworów” (nr 158) + „Mediacja” (nr 156) | premia za każdy podpis, łatwiejszy dobór druków | do +56% obrażeń; koszt to tylko Podejrzenie |

## Perki ryzykowne dla balansu

| Perk | Powód | Proponowany hamulec |
| --- | --- | --- |
| „Zegar premiowy” (nr 14) | daje czas z zakupów (wbrew `phase.time_sources`) | zamienić na Zawory albo Dusze |
| „Utylizacja przez transport” (nr 6) | Dusze wracają do automatu bojowego | limit na falę |
| „Nierzetelna księgowość” (nr 10) | darmowe drugie losowanie na najwyższej stawce | 1 raz na falę |
| „Debet służbowy” (nr 19) | waluta na minusie, nowy stan gry | niższy limit długu |
| „Krwiobieg Dusz” (nr 54) | pętla Dusz | limit 30 na falę, zmierzyć |
| „Wszystko na jedną kartę” (nr 55) | mnożnik ×4,6 i obejście filaru pułapek | sufit ×3 |
| „Dziurkacz” (nr 36) | częste Pieczęcie domykają wiele linii | 1 kręcenie zamiast 2 |
| „Umowa o dzieło z maszyną” (nr 41) | +50% wypłat mnoży się z serią i kopią | liczyć addytywnie |
| „Jeden dział, jedna linia” (nr 72) | +30% tempa rodziny z kompletem łatwo osiągalnym | próg 5 pułapek |
| „Deszcz Zaworów” (nr 99) | Zawory w kółko przy Destylatorze | 1 raz na pułapkę na falę |
| „Centrala” (nr 85) | usuwa decyzję o ustawieniu | tylko za bossa |
| „Lokata Zakładowa” (nr 91) | procent od salda | sufit 150 zostaje |
| „Pokuta Odliczona” (nr 109) | czysta obniżka kosztu drugiego filaru | 25% zamiast 40% |
| „Druga Zmiana” (nr 113) | czas ×3 z powtórki | czas ×2 |
| „Zamek na Zegarze” (nr 87) | jeden perk kasuje wszystkie ceny czasowe Siarki | nie obejmować Długu z umów |
| „Odsetki karne” (nr 124) | brak limitu w przebiegu | sufit +48% |
| „Prokura Samego Dołu” (nr 135) | ×2 obrażeń | ×1,6 i limit zabieranych gniazd |
| „Polisa na życie wieczne” (nr 153) | niezniszczalne pułapki | wyłączenie 5 s zamiast 3 |
| „Druk w trzech kopiach” (nr 139) | co 3. kręcenie darmowe = stałe −33% | co 4. |
| „Praca zdalna” (nr 69) | premie warunkowe mogą się mnożyć | wszystkie premie pozycyjne w jednej sumie |

Zasada ogólna do Mechanika i Analityka: premie procentowe z perków **dodają się** w jednej sumie (nie mnożą), a skok mocy po jednym wyborze nie powinien przekraczać 1,8×.

## Nowe efekty do zamówienia u Mechanika

Liczba perków policzona z pól „Dziś” w tym dokumencie (perk może potrzebować kilku klocków). Nazwy robocze; ujednolicone (np. trzy różne nazwy „progu zaklęcia” to teraz jedna). Nie dopisano nic do `data/stats.json` ani `data/effects_catalog.json`.

| Efekt / stat | Co robi | Ile perków | Które (nr) |
| --- | --- | --- | --- |
| `trap_cond_mod` | premia dla pułapek spełniających warunek (przy wejściu, w głębi, sama, w grupie, rodziny, przeniesiona) | 10 | 63, 66, 67, 68, 69, 70, 71, 72, 73, 83 |
| `cond_stat_mod` | stat warunkowy (dziś tylko planned): Podejrzenie, pełne zdrowie, saldo, rodziny, puste gniazda, podpisy, równowaga firm | 9 | 19, 20, 95, 127, 141, 145, 147, 155, 158 |
| `scaled_stat_mod` | stat rośnie od licznika, z sufitem (można połączyć z planowanym cond_stat_mod) | 8 | 11, 12, 13, 15, 17, 21, 95, 97 |
| `trap_vs_state_mod` | premia przeciw stworom w stanie (naznaczony, spowolniony, trzymany, zmoczony, po celi, okrążenia) | 7 | 1, 3, 18, 59, 62, 64, 81 |
| `suspicion_add` | zmiana Podejrzenia | 5 | 97, 115, 119, 123, 150 |
| `reach_mod` | zmiana tego, co stwór robi przy pułapce (czas, siła, rodzaj) | 4 | 61, 77, 78, 84 |
| `machine_hurt` | pułapka traci procent zdrowia | 3 | 118, 121, 130 |
| `trap_on_hit` | trafienie pułapki nakłada stan albo cofa stwora (także z szansą) | 3 | 2, 59, 60 |
| `battle_meter_add` | dodanie symboli do komory | 2 | 22, 144 |
| `boss_hp_mult` | życie bossów | 2 | 84, 133 |
| `class_power_max_add` | maks. ładunków mocy klasy | 2 | 101, 114 |
| `every_n` | co N zdarzeń (parametr event_hook) | 2 | 14, 16 |
| `machine_repair_weakest` | naprawa najsłabszej lub wskazanej pułapki | 2 | 137, 140 |
| `machine_shield_timed` | czasowa nietykalność pułapek | 2 | 149, 151 |
| `scaled_instant` | jednorazowa wypłata razy licznik, z limitem | 2 | 90, 103 |
| `set_bonus` | premia za komplet 3 perków | 2 | 23, 26 |
| `spell_charge_need_add` | próg komory zaklęcia | 2 | 105, 122 |
| `spell_override` | podmiana działania zaklęcia | 2 | 126, 130 |
| `action_lock` | blokada rozbiórki i przenoszenia | 1 | 153 |
| `allow_debt` | monety na minusie | 1 | 19 |
| `battle_extra_pull` | darmowe dodatkowe losowanie bojowe | 1 | 10 |
| `battle_fuel_mult` | koszt Dusz w automacie bojowym | 1 | 109 |
| `battle_fuel_time` | czas zegara jako paliwo bębna bojowego | 1 | 132 |
| `boss_kill_time_add_s` | sekundy za mini-bossa | 1 | 88 |
| `class_free_spin_mult` | mnożnik wypłaty darmowego kręcenia | 1 | 102 |
| `class_respin_time_mult` | mnożnik czasu na powtórce | 1 | 113 |
| `counter_free_resets_per_floor` | darmowe odnowienia Sklepu | 1 | 93 |
| `debt_defer` | przesunięcie Długu na bossa | 1 | 131 |
| `decree_bribe` | opłacenie kontrolera czasem | 1 | 134 |
| `decree_waive_if` | brak Rozporządzenia pod warunkiem | 1 | 152 |
| `distill_chance_add` | szansa destylacji | 1 | 94 |
| `free_spin_every` | co n-te kręcenie darmowe | 1 | 139 |
| `hot_streak_grace` | ile pustych obrotów wybacza seria | 1 | 110 |
| `hot_streak_max_add` | sufit gorącej serii | 1 | 111 |
| `interest` | procent salda z limitem | 1 | 91 |
| `kill_credit_mult` | zabicie liczy się podwójnie do licznika | 1 | 8 |
| `machine_undying` | pułapki nie dają się zniszczyć | 1 | 153 |
| `machines_repair_pct` | częściowa naprawa wszystkich pułapek | 1 | 4 |
| `on_line_win` | efekt za linię wybranego symbolu | 1 | 98 |
| `range_override` | zasięg wsparcia na całą salę | 1 | 27 |
| `reach_duration_mult` | czas spowolnienia i wyłączenia od stworów | 1 | 138 |
| `reel_cost_add` | koszt kręcenia w monetach | 1 | 111 |
| `reel_line_side_pay` | linia płaci też w drugiej walucie | 1 | 9 |
| `reel_symbol_mod` | waga i wypłata symbolu na bębnie | 1 | 108 |
| `reel_time_add_s` | dodatkowe sekundy z automatu | 1 | 86 |
| `reflect_absorbed` | tarcza oddaje pochłonięte obrażenia | 1 | 7 |
| `repair_cost_mult` | koszt naprawy | 1 | 75 |
| `repair_power_mult` | siła naprawy przez wsparcie | 1 | 27 |
| `shelf_size_add` | miejsca na półce Sklepu | 1 | 93 |
| `side_deals_shown_add` | liczba druków firmy | 1 | 156 |
| `slot_seal` | zamknięcie Gniazda do końca piętra | 1 | 135 |
| `spell_damage_mult` | mnożnik obrażeń zaklęć | 1 | 25 |
| `spell_echo` | co n-te zaklęcie rzuca się dwa razy | 1 | 157 |
| `status_execute` | dobicie stwora w stanie poniżej progu | 1 | 6 |
| `streak_stat_mod` | premia za serię czystych fal | 1 | 143 |
| `summon_ally` | sojuszniczy duch na drodze | 1 | 28 |
| `support_range_add_px` | zasięg pułapek wspierających | 1 | 74 |
| `time_loss_mult` | mnożnik każdej straty czasu | 1 | 87 |
| `trade_action` | wymiana czasu na waluty na przerwie | 1 | 128 |
| `trap_fire_family` | strzał całej rodziny poza cyklem | 1 | 25 |
| `trap_range_global` | zasięg na całą salę | 1 | 85 |
| `trap_range_mult` | mnożnik zasięgu | 1 | 68 |
| `trap_stack_cap_add` | wyższy limit premii Archiwum | 1 | 65 |
| `wave_opening` | efekt na pierwsze sekundy fali | 1 | 149 |

Nowe zdarzenia: `debt_paid` (nr 124, 154), `shop_left` (nr 142).

Poza efektami: w `PerkDef` pola `firm`, `loyalty`, `character` i warunki oferty (stoi pasująca pułapka, ma obie części spustu, stan „rozdarty”), które musi czytać pula `phase.reward.pool`; limit na piętro dla `event_hook`. Zdarzenia `machine_broken`, `machine_disrupted`, `time_stolen`, `boss_spawned`, `controller_visit`, `coin_tossed`, `alembic_collected` są już wysyłane w kodzie; samego podpięcia ich pod perk nikt nie testował. Filtr `where` w `event_hook` porównuje dziś tylko równość pól.

## Pytania do autora

1. **Ile perków w przebiegu?** Rekomendacja: limit 8 przy ok. 9–10 wyborach, żeby wymiana była decyzją.
2. **Perk na cały przebieg czy na jedno piętro?** Rekomendacja: cały przebieg (inaczej zestawy i silniki nie mają sensu); „zasady na piętro” zostawić Rozporządzeniom.
3. **Jak duża pula na start?** Rekomendacja: 60 wybranych z tego dokumentu, najpierw te z „Dziś: tak”.
4. **Czy oferować perk tylko, gdy ma sens** (stoi pułapka, ma części spustu, klasa)? Rekomendacja: tak, z podpisem „dlaczego to widzisz”.
5. **Czy trzecią część zestawu gwarantować w ofercie, gdy masz dwie?** Rekomendacja: tak.
6. **Czy wolno łączyć pułapki z automatem** (perki-mosty)? Rekomendacja: tak, ale mało i tylko rzadkie lub legendarne; „Maszyna dokłada symbol” dalej odłożone.
7. **Czy perk może zmieniać wagi symboli** (procenty przed i po)? Rekomendacja: tak.
8. **Czy można grać prawie bez pułapek** („Wszystko na jedną kartę” (nr 55))? Rekomendacja: nie – sufit ×3, pułapki zostają rdzeniem.
9. **Perk dający czas ze Sklepu** („Zegar premiowy” (nr 14)) – zostaje? Rekomendacja: nie, zmienić nagrodę.
10. **Kredyt w Sklepie** („Debet służbowy” (nr 19)) – czy wolno mieć monety na minusie? Rekomendacja: nie w pierwszej partii.
11. **Perki zmieniające bossa i zasięg całej sali** („Ugoda z audytorem” (nr 84), „Centrala” (nr 85)) – tak? Rekomendacja: tylko jako legendarne, później.
12. **Sprzeczne pary** (dużo tanich kontra jedna mocna, „Pełna obsada” (nr 12) / „Specjalista na etacie” (nr 17)) – zostają? Rekomendacja: tak, to tworzy style.
13. **Wybuch ma dziś wagę 0**, więc „Kara umowna” (nr 47) jest martwy. Rekomendacja: przepiąć na Czyszczenie.
14. **Lojalność firm: netto czy ostatnia umowa?** Rekomendacja: netto.
15. **Zwieńczenie przy netto 3 jest rzadkie** (szacunek Projektanta: ok. 46% przebiegów jednej firmy do piętra 5). Rekomendacja: zostawić, sprawdzić u Analityka.
16. **Czy perkowy Dług przechodzi na następne piętro?** Rekomendacja: tak.
17. **Czy zwieńczenie może zamknąć drzwi drugiej firmy?** Rekomendacja: tak, to cena fabularna.
18. **Dodatkowe miejsce w Sklepie i nagrody firm** (strona „Jak wygląda cały run”) – czy mieści się w zasadzie „firma nie zmienia sal ani cen”? Rekomendacja: odłożyć, najpierw same perki.
19. **„Mur dobrej woli” (nr 151)** ma przycisk w czasie walki – czy to nie zręczność? Rekomendacja: wersja automatyczna (przy pierwszym trafieniu w fali).
20. **Czy bieg bez umów ma własną pulę?** Rekomendacja: tak, mała (8–10 perków), osobna partia.
21. **Czy limit Gniazd to 12 czy 15?** Perki liczą 12, a w `balance.json` jest `floor.max_slots` 15 i `slots_start` 4. Rekomendacja: potwierdzić i przeliczyć „Wolne krzesło” (nr 147), „Wszystko na jedną kartę” (nr 55), „Pełna obsada” (nr 12) przed wdrożeniem.

## Odrzucone duplikaty

Dwa perki o tej samej zasadzie: zostaje lepszy. Poniżej pełne treści odrzuconych, gdyby autor wolał odwrotnie.

#### Kontrola wewnętrzna / Internal Controls — zwykły (grupa Automaty)

**Dlaczego odrzucony:** Ta sama zasada: wizyta kontrolera wypłaca walutę. Zostaje „Kawa dla Kontrolera” (większa i ta sama wykonalność). Zostaje nr 96.

- **Opis:** Kontroler w dowolnym miejscu siatki daje od razu 30 monet odszkodowania.
- **Zasada:** controller_visit → +30 monet. Wizyta i kara przebiegają normalnie.
- **Combo:** Częste kręcenie („Drobne z szuflady”, „Umowa o dzieło z maszyną”); pakt z Siarką (ryzyko jako dochód); Sklep.
- **Ryzyko:** Sam perk nie chroni przed karą.
- **Dziś:** tak: event_hook(controller_visit) → add_blood
- **Ikona:** Kapelusz kontrolera odwrócony jak puszka na monety.

#### Stała pensja / Steady Salary — rzadki (grupa Combo)

**Dlaczego odrzucony:** Ta sama zasada: zaklęcia zwracają Dusze. Zostaje „Recykling ektoplazmy” (da się dziś, bez licznika). Zostaje nr 42.

- **Opis:** Za każde 2 rzucone zaklęcia dostajesz 5 Dusz z powrotem.
- **Zasada:** `spell_cast` co drugie -> +5 Dusz; limit 60 Dusz na piętro.
- **Combo:** „Nierzetelna księgowość” (nr 10), „Nadgodziny płatne z góry” (nr 5), „Recykling iskier” (nr 4); Cewka + Klucz (klikane umiejętności, więc częste rzuty).
- **Ryzyko:** Dusze są też na budowę; zwrot nie może przekroczyć kosztu kręceń.
- **Dziś:** nowy: `every_n`; wypłata przez `add_souls`.
- **Ikona:** koperta z wypłatą w kształcie fiolki.

#### Ubezpieczenie od szkód / Damage Insurance — zwykły (grupa Combo)

**Dlaczego odrzucony:** Ta sama zasada: zwrot za zniszczoną pułapkę. Zostaje „Deszcz Zaworów” (da się dziś, daje też tempo). Zostaje nr 99.

- **Opis:** Za każdą zniszczoną pułapkę dostajesz 60 monet i 3 Zawory.
- **Zasada:** `machine_broken` -> +60 monet, +3 Zawory; najwyżej 4 razy na piętro.
- **Combo:** Kompresor Mgły jako "ofiara"; Rozdzielacz Klątw (dzieli ciosy); „Premia za szkodę” (nr 20).
- **Ryzyko:** premia nie może przebić ceny budowy, więc farmienie się nie opłaca (sprawdzić).
- **Dziś:** tak (`event_hook` na `machine_broken` + `add_blood`, `add_scrap`); limit: nowy `uses` (w `once_per_life` istnieje, ale na życie, nie piętro).
- **Ikona:** polisa z dziurą po szponie.

#### Wakat / Open Position — rzadki (grupa Pułapki)

**Dlaczego odrzucony:** Ta sama zasada: premia za puste gniazda. Zostaje „Wolne krzesło” (perk NIMB; wyższy limit). Zostaje nr 147.

- **Opis:** „Za każde puste gniazdo wszystkie pułapki zadają o 3% więcej (najwyżej 24%).”
- **Zasada:** premia = min(puste, 8) × 3% z 12 gniazd.
- **Combo:** „Praca zdalna” (nr 69); pułapki 3. poziomu (mało, a drogich); Sklep +gniazdo nie szkodzi (limit 8).
- **Ryzyko:** każda dobudowa obniża premię – dostawiać opłaca się tylko mocną.
- **Dziś:** nie – `trap_cond_mod`.
- **Ikona:** puste krzesło z kartką „SZUKAMY”.

#### Odprawa dla maszyny / Severance Package — zwykły (grupa Pułapki)

**Dlaczego odrzucony:** Ta sama zasada: zepsuta pułapka rani wszystkie stwory. Zostaje „Mięsny bezpiecznik” (Zawory za wrak daje „Deszcz Zaworów”). Zostaje nr 125.

- **Opis:** „Gdy pułapka się zepsuje, dostajesz 2 Zawory, a każdy stwór na sali traci 40 życia.”
- **Zasada:** `machine_broken` -> `add_scrap` 2 i `enemies_damage_all` 40.
- **Combo:** tanie pułapki 1. poziomu jako „pracownicy na odstrzał” przy wejściu; „Gwarancja do pierwszej kontroli” (nr 76); Destylator (przywraca wrak, może wybuchnąć znowu).
- **Ryzyko:** pętla Destylator + zepsucie może dawać Zawory w kółko – Analityk ma sprawdzić; ewentualny limit 1 raz na pułapkę na falę.
- **Dziś:** tak (sprawdzić) (dwa `event_hook`).
- **Ikona:** wybuchająca maszyna z kopertą „Z PODZIĘKOWANIEM”.

#### Fundusz wytrwałości / Patience Fund — zwykły (grupa NIMB)

**Dlaczego odrzucony:** Ta sama zasada: procent od niewydanych monet na starcie piętra. Zostaje „Lokata Zakładowa”. Zostaje nr 91.

- **Opis:** „Na starcie piętra dostajesz 1 monetę za każde 4 niewydane (maks. 60).”
- **Zasada:** `floor_entered` → +25% salda monet, limit 60.
- **Combo:** „Dieta bezgotówkowa” (nr 142); „Skarbiec pokory” (nr 145); „Rabat pracowniczy”.
- **Ryzyko:** kusi nie budować – sala płaci za to pułapkami.
- **Dziś:** wymaga efektu `add_currency_pct` z limitem.
- **Ikona:** świnka-skarbonka w kształcie chmurki pod kłódką.

#### Równy rozdział obowiązków / Fair Workload — rzadki (grupa NIMB)

**Dlaczego odrzucony:** Ta sama zasada: premia za kilka rodzin pułapek. Zostaje „Komisja międzydziałowa”. Zostaje nr 71.

- **Opis:** „Gdy stoją 3 różne rodziny pułapek, wszystkie pracują o 15% szybciej.”
- **Zasada:** warunek liczony na bieżąco; `machine_cycle_mult` ×0,85.
- **Combo:** „Bierzmowanie pieczęci” (nr 146) (łatwa trzecia rodzina); Młyn + Zegar Pokuty + Separator; Kwarc.
- **Ryzyko:** rozbiórka albo zniszczenie jednej rodziny wyłącza premię.
- **Dziś:** wymaga warunku `families` w `cond_stat_mod`.
- **Ikona:** waga z trzema równymi szalkami.

#### Szara strefa / Grey Area — rzadki (grupa Rozdarte)

**Dlaczego odrzucony:** Ta sama zasada: monety po każdej fali. Zostaje „Dodatek za Posprzątanie”. Zostaje nr 89.

- **Opis:** „Po każdej fali: +15 monet, a przy zniszczonej pułapce jeszcze 20 Dusz.”
- **Zasada:** `wave_cleared` → +15 monet; jeśli w fali padła pułapka → +20 Dusz.
- **Combo:** Mięsny bezpiecznik; Polisa od ognia; Szkoda Tykacza.
- **Ryzyko:** brak, premia mała.
- **Dziś:** częściowo – monety tak; warunek fali wymaga `where`.
- **Ikona:** pieczątka z rozmazanym szarym tuszem.
