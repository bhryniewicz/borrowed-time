# B1 – Systemy combo w grach slot/roguelike → combo dla Bębna Zsypu

Badacz, 2026-12-14. Materiał do koncepcji roboczej „Bęben Zsypu” (`KONCEPCJA.md`, niezatwierdzona). Nic z tego nie jest decyzją; liczby z innych gier to punkt odniesienia, nie wartości do danych (stroi Analityk). Fakty mają źródło w §7; „Wniosek:” = moja interpretacja. Czego nie udało się potwierdzić, piszę wprost.

Zakres źródeł: CloverPit (wiki: Patterns, Symbols, Lucky Charms), Balatro (wiki: Activation sequence, Jokers; patch 1.0.1f z prasy; analiza sekwencji liczenia), Luck be a Landlord (tier lista gamepretty, rzadkie symbole MGW, wątek Steam, blog TrampolineTales), Peglin (bloxodes – relikty), Dicey Dungeons (steamah – klasy; Cavanagh w Game Developer), Slay the Spire (TheGamer – archetypy; Megacrit o danych), Slots & Daggers (win.gg, noobfeed – tylko ogólnie), prawdziwe sloty z kaskadą (Gonzo's Quest). Słabo udokumentowane w tym raporcie: Slots & Daggers (Stop meter – tylko fragment recenzji), Peglin orby (tylko relikty), Slotbound (z pamięci wcześniejszych badań).

---

## 0. Pytanie i dlaczego to ważne

Koncepcja ma już szkielet (3×3, worek symboli, linie = Maszyny, stawka, hold, Ułaskawienie, Próba, sklep z Relikwiami). Brakuje jej tego, co w CloverPit/Balatro/LBAL robi „jeszcze jeden spin”: **combo** – sytuacji, w których dwa elementy builda dają więcej niż suma, a gracz widzi, że to on je zbudował. Pytanie autora: jakie combo mogą się dziać, jak postacie mogą działać, czy mogą być „2 Maszyny z innymi profilami wypłat”.

Odpowiedź w trzech krokach: (1) taksonomia combo w gatunku, (2) co sprawia, że combo „czuć” i jak gry pilnują, żeby jeden build nie zjadł reszty, (3) 22 combo dla Bębna Zsypu w 5 archetypach z oceną wpływ × koszt.

---

## 1. Siedem typów combo w gatunku (fakty)

| Typ | Co to | Przykłady (gra → mechanika) | Co działa | Co nie działa | Źródło |
|---|---|---|---|---|---|
| **T1 Wzór na planszy** (pattern / sąsiedztwo) | Wygrana zależy od tego, GDZIE symbole stoją | CloverPit: 11 wzorów HOR/VER/DIAG ×1, HOR‑L ×2, HOR‑XL ×3, ZIG/ZAG ×4, ABOVE/BELOW ×7, EYE ×8, JACKPOT ×10; mniejszy wzór nie liczy się, gdy zawiera go większy (wyjątek JACKPOT); EYE wymaga, by 5 pozostałych pól było INNE. LBAL: plansza 4×5, efekty „adjacent”: Moon – sąsiednie Owl/Rabbit/Wolf ×3; Wildcard – złoto = najwyższy sąsiad; Void Creature – +1 za każde puste sąsiednie pole; Geologist niszczy sąsiednie rudy | Czytelna geometria; „środek” i „rogi” stają się decyzją (hold, Ułaskawienie) | EYE jest tak trudny, że działa tylko z charmami (Pareidolia); w LBAL sąsiedztwo bez kontroli pozycji = loteria | cloverpit.wiki Patterns; gamepretty tier |
| **T2 Łańcuch wyzwoleń** (retrigger / kaskada) | Jedno trafienie uruchamia kolejne | Balatro: retrigger (Hack – 2/3/4/5; Sock and Buskin – figury; Dusk – ostatnia ręka; Seltzer – 10 rąk; Hanging Chad – pierwsza karta ×2; Mime – karty w ręce; Red Seal); CloverPit: modyfikator Repetition (symbol ponownie odpala wzory, które go zawierają), Hamsa (wzory ×2 w pierwszym spinie rundy), Broken Calculator (35 %: wzory jeszcze raz), Disc A (co 7 spinów wzory powtarzają się); prawdziwe sloty: Avalanche/Tumble (Gonzo's Quest) – wygrane symbole znikają, nowe spadają, drabina ×1→2→3→5 (bonus 3→6→9→15; źródła niezgodne) | „Łańcuch zdarzeń w jednym spinie”; drabina mnożnika widoczna | Retrigger bez limitu = nieskończoność (Balatro „NaN” przy ante 39, z pamięci) | balatrowiki Jokers; cloverpit.wiki Symbols/Lucky Charms; somuchpoker, casinos.com |
| **T3 Licznik / skalowanie** | Build rośnie z czasem lub z zachowaniem gracza | Balatro: Green Joker +1 Mult/ręka (−1/discard), Ride the Bus (+1 za rękę bez figury – resetuje), Hologram ×0,25 za każdą kartę dodaną do talii, Obelisk ×0,2 za rękę bez „najczęstszego układu”, Campfire ×0,25 za sprzedaną kartę, **reset po bossie**; CloverPit: Golden (symbol trwale +baza, gdy punktuje), Chain (wzór trwale +baza), Asy (Ace of Spades: Siódemka rośnie co 7 wyzwolonych charmów), Naughty Dealer +1 %/spin z 7+ wzorami (**cap 15 %**), Old Ones' Sigil (cap 50 %, reset po 666); LBAL: Geologist +1 na stałe za zniszczoną rudę, Mrs. Fruit +1 za owoc; Peglin: Bad Cheese 20 × liczba przeładowań | Nagroda za konsekwencję, widać „snowball” | Skalowanie bez capu/resetu daje LBAL‑owy endless 5^19 (wątek Steam) | balatrowiki; cloverpit.wiki; gamepretty; bloxodes |
| **T4 Przemiana / niszczenie symboli** | Build zmienia skład puli, nie tylko wypłatę | LBAL: Mrs. Fruit zjada owoce, Geologist rudy, Spirit znika po 4 spinach (4 g), Golem po 5 spinach → 5 Ore, Removal Capsule (sam się niszczy, daje usunięcie), Chemical Seven (0 g, niszczy się → 7 g + przedmiot; 3 przedmioty → 77 g), Midas Bomb (niszczy sąsiadów ×7), Card Shark (Suits → Wildcards), Tomb → Spirits, Beehive → Bees; CloverPit: Pain Killers (jedyny wzór → symbole w najcenniejszy), Halo (jedyny wzór → SĄSIEDNIE symbole zamieniają się w symbole tego wzoru), Rosary/Holy Bible (666 → zwykłe), 7 Sins Stone (7 Siódemek → złote), modyfikator Copy; Balatro: Midas Mask (figury → Gold), Vampire (zjada ulepszenia → ×0,1), Ceremonial Dagger (niszczy Jokera po prawej → +2× sell value), Madness (×0,5 i niszczy losowego Jokera), Glass Joker (+×0,75 za rozbite szkło); Peglin: Counterfeit Crits (trafiony crit‑peg zamienia 2 pegi w crit), Alchemist's Cookbook (5 % pegów odświeża się jako bomby); Spinny Dungeon (z pamięci): bohaterowie „niszczą własne symbole” | Pula jako zasób: „odchudzanie” i „zasiewanie” są decyzjami; poświęcenie = najsilniejsze emocje | Zjadanie bez trwałego zysku (General Zaroff 15 g jednorazowo) – gracze uznają za Z‑tier | gamepretty; MGW; cloverpit.wiki; balatrowiki; bloxodes |
| **T5 Mnożnik globalny** | Jedna liczba mnoży wszystko | Balatro: xMult (Polychrome ×1,5, The Duo ×2, Baron ×1,5/Król w ręce, Driver's License ×3 przy 16 ulepszonych), **kolejność addytywne→multiplikatywne**: 40×((4+4)×2)=640 vs 40×((4×2)+4)=480; CloverPit: Symbols Multiplier i Patterns Multiplier (Necronomicon +2, Pentacle +1 za każdy spin z 5+ wzorami, Dark Lotus = suma wartości sprzedaży charmów, Bullet Train – podwaja oba mnożniki po rundzie bez zarobku, Poker Deck – wszystkie bazowe symbole w rundzie → podwaja wartości na stałe); LBAL: Sun × Flowers – mnożniki sąsiedztwa nakładają się multiplikatywnie (19 słońc → 5^19) | Prosta dźwignia mocy, łatwa do balansu „jedną liczbą” | Mnożniki stakowane multiplikatywnie bez capu → liczby bez znaczenia | balatrowiki Activation sequence; cloverpit.wiki Lucky Charms; Steam wątek LBAL |
| **T6 Kombinacja ryzyka** | Moc za jawny haczyk | CloverPit: Evil Deal (50 biletów: podwaja szansę 666 **i** oba mnożniki, Interest, bilety), Golden Horseshoe (10 % odrzucenia po 5 użyciach/rundę), Ancient Coin (15 % po 3. użyciu), Cross (opuszczony: +3 % 666); Balatro: Gros Michel (+15 Mult, 1/6 zniszczenia/rundę), Ice Cream (+100 Chips, −5/ręka), Popcorn (+20 Mult, −4/rundę), Loyalty Card (×4 co 6 rąk), Turtle Bean (+5 ręka, −1/rundę), Mr. Bones (ratuje przy ≥ 25 %, niszczy się); Perishable (znika po 5 rundach) i Rental (koszt co rundę) – naklejki‑haczyki dodane w 1.0.1f; LBAL: Midas Bomb, Robin Hood (−4 g, 29 g co 4. spin); Peglin relikty bossa: Gopher Gold (+1 Multiball, ataki −2/−3), Wand of Skulltimate Wrath (×2, ale 3 self‑dmg co 30 pegów), Knife's Edge (każdy strzał crit poniżej 50 % HP); Dicey: Robot – Calculate: przekroczenie CPU niszczy cały ekwipunek, dokładne trafienie = bonus | Szansa i cena są liczbą → gracz czuje, że to jego wybór | Haczyk ukryty albo liczony licznikiem pecha (CloverPit Pity Spins) – u nas zakazane (E2/F9) | cloverpit.wiki; balatrowiki; press‑start/pcgamer 1.0.1f; bloxodes; steamah |
| **T7 Zmiana zasad** | Przedmiot zmienia definicję wygranej | Balatro: Four Fingers (Flush/Straight z 4 kart), Shortcut (przerwy w Straight), Pareidolia (wszystko = figura), Smeared Joker (2 kolory), Splash (każda karta punktuje), Blueprint/Brainstorm (kopiują sąsiada – pozycyjne); CloverPit: Angel's Hand (małe wzory ×0,5 – bezużyteczne w JACKPOT), D4 (30 %: przerzuca symbole spoza wzorów); Peglin: Viridian Trinket (odwrócona grawitacja), Constricting Chains (2 kopie orba ×0,5 dmg, 4 kierunki); Dicey: Witch – księga 6 slotów, kość = numer slotu; Lockpick dzieli kość na dwie | Otwiera nowe archetypy bez nowych liczb | Zbyt wiele „zmieniaczy” naraz = nieczytelność | balatrowiki; cloverpit.wiki; bloxodes; steamah |

**Wniosek:** udane gry mają wszystkie 7 typów, ale każdy archetyp opiera się na 2–3 z nich: monokultura = T3+T5, „pula jako zasób” = T4+T3, hazardowy = T6+T2, pozycyjny = T1+T7. Slots & Daggers (z recenzji) ma głównie T1 (3 te same symbole) + „Stop meter” (cash‑out combo zanim tura się urwie) – i jest krytykowane za „wiele symboli, łatwo zgubić, co dał ostatni spin” (noobfeed).

---

## 2. Co sprawia, że combo „czuć” (wzorce)

1. **Sekwencja pokazuje przyczynowość.** Balatro liczy od lewej do prawej, każdy Joker pulsuje, suma aktualizuje się po każdym wyzwoleniu; cała sekwencja ~300 ms i „zastępuje samouczek” – gracz uczy się, który element dołożył ile (blakecrosley). Nasze bębny już „stają po kolei” – wypłatę też trzeba liczyć po kolei, linia po linii.
2. **Kolejność jest regułą, nie szczegółem.** Addytywne przed multiplikatywnym (640 vs 480); CloverPit: większy wzór zjada mniejszy. Gracz musi móc przewidzieć wynik z tabeli przed spinem (u nas F9: szanse i mnożniki liczbą).
3. **Warstwy niosą osobną informację:** licznik roluje jak bębny (cyfry z opóźnieniem 50 ms, 0,4 s), kolor = etykieta (niebieskie żetony / czerwony mnożnik), wstrząs proporcjonalny do wyniku (> 1 000 = 0,3 s, > 10 000 = 0,5 s), rosnące nuty per karta (C‑D‑E‑F‑G), osobny „ka‑ching” dla mnożnika, bas i błysk przy progu (blakecrosley). Z mojego badania juice (08.12): pitch = mnożnik combo, ×2 = oktawa; drabina hitstopu 0/35/80/140 ms.
4. **Kaskada = kilka zdarzeń w jednym spinie.** Recenzenci Gonzo's Quest tłumaczą atrakcyjność tumble tym, że „skromna wypłata zamienia się w łańcuch” i że drabina mnożnika jest przejrzysta. Repetition w CloverPit robi to samo bez fizyki spadania.
5. **Każdy element musi z czymś „rozmawiać”.** LBAL: Z‑tier to symbole, które „nie wchodzą w interakcje z niczym” (Highlander) albo niszczą bez trwałego zysku. Cavanagh: „Having dice left over is the worst feeling in the game” – zła tura to taka, gdzie zasób został niewykorzystany; cel: „every action feels positive”.
6. **Napięcie przed wynikiem.** Bębny stają po kolei (CloverPit – z mojego badania juice: antycypacja wg Panik Arcade), Slots & Daggers – „Stop meter” urywa turę, więc trzeba wiedzieć, kiedy spieniężyć combo (thexboxhub, fragment; nie potwierdzone szczegółami).

**Wniosek dla nas (kolejność liczenia do zaproponowania Mechanikowi):** (1) linie Wyroku – Krew, (2) linie Pokuty – Dusze, (3) symbole specjalne po liniach (Kat zjada, Niewinny, Naznaczony licznik −1), (4) Relikwie: najpierw „+”, potem „×” (jak Balatro), (5) Próba – decyzja gracza na końcu, (6) Demon – Lata dopisane jako ostatnie (żeby ból był krótki i na końcu, nie w środku radości). Każdy krok = jeden dźwięk wyżej, licznik roluje, hitstop rośnie z progiem.

---

## 3. Jak gry pilnują, żeby jeden build nie dominował (fakty → dźwignie)

| Dźwignia | Kto i jak | Źródło |
|---|---|---|
| **Dane + odczucie** | Megacrit mierzy: jak często karta jest brana, nad czym jest wybierana, jak często jest w wygrywających taliach, obrażenia od wrogów; bot zbiera i przekazuje; „The numbers are really useful but they're not telling us how things feel”; cotygodniowe aktualizacje w EA | gamedeveloper (fragment), Wikipedia (fragment) |
| **Buff podłogi zamiast nerfu sufitu** | TrampolineTales: cel = mniej „unwinnable runs” bez psucia zabawy; „Cherry dające 20 monet odebrałoby powód do wybierania innych”; ~30 buffów w 1.1; Red/Black Suits przerobione z „wzmacniacza gotowego builda” na **enabler builda** (i nie da się ich zniszczyć przez 7 spinów); Flush = „wyjście awaryjne” z nieudanego builda Suits | blog.trampolinetales |
| **Balans jedną liczbą** | LocalThunk: „almost all balance changes can be made by changing a number (cost, rarity, chip bonus, mult bonus)”; 1.0.1f – głównie buffy, nerf m.in. Vampire; do tego naklejki Perishable/Rental = cena za moc | rogueliker (fragment), pcgamer/press‑start |
| **Cap i reset skalowania** | CloverPit: Naughty Dealer max 15 %, Greedy King 25 %, Old Ones' Sigil 50 % + reset po 666; Balatro Campfire reset po bossie, Loyalty Card cykl 6 rąk | cloverpit.wiki; balatrowiki |
| **Rodziny z powinowactwem (signpost)** | CloverPit „Affinity”: Lemon/Cherry → Token+Repetition, Clover/Bell → Ticket+Battery, Diamond/Treasure/Seven → Golden+Chain – każda rodzina symboli ma „swoje” modyfikatory, więc archetyp sam się pokazuje; w Balatro rzadkość = kanał (legendary nigdy w sklepie – z pamięci) | cloverpit.wiki Symbols |
| **Wzory, które się wykluczają** | CloverPit: EYE wymaga 5 innych symboli w pozostałych polach; Angel's Hand bezużyteczny w JACKPOT – build „wszystko jedno” i build „różnorodność” walczą o te same pola | cloverpit.wiki Patterns |
| **Boss jako test archetypu** | StS: Shivs słabe vs Time Eater, Powers vs Awakened One; Balatro Boss Blindy (z pamięci); Peglin relikty bossa = moc z kosztem (Gopher Gold) | thegamer; bloxodes |
| **Anty‑synergie wprost** | Peglin: Bouldorb „anty‑synergia z niemal wszystkim”, Bob‑orb vs relikt multiball; Dicey: Freeze psuje countdown | ludo.guide/steam (fragmenty); tvtropes (fragment) |
| **Oddzielne klasy = oddzielne archetypy** | Dicey: każda klasa inaczej traktuje kości (Warrior 3 rerolle, Robot CPU 9 blackjack, Witch księga 6 slotów, Inventor niszczy przedmiot po walce → gadżet, Thief kradnie, Jester talia); „combo” klasowe: Shield Bash skaluje z tarczami, Flamethrower + gadżet Fury = 48 dmg + 8 burn | steamah |

**Wniosek:** sześć dźwigni dla nas: (a) każdy archetyp ma enabler w tierze Grzesznym (podłoga), a nie tylko legendę; (b) skalowanie z capem albo resetem przy Rundzie Demona; (c) rodziny grzechów z powinowactwem do Maszyn/Relikwii; (d) Wyrok i Pokuta walczą o te same pola (jak JACKPOT vs EYE); (e) Runda Demona = test archetypu (utrudnienie celuje w build – ale jawnie, o Ladę wcześniej); (f) metryki Analityka: pick rate Relikwii, udział w wygranych, „chosen over”.

---

## 4. Dla naszej gry: 22 combo dla Bębna Zsypu

### 4.1 Archetypy (5; min. 4 wymagane)

| Archetyp | Rdzeń | Typy combo | Postać‑sygnał | Lustro w gatunku |
|---|---|---|---|---|
| **A. Rzeźnia** (Wyrok, Krew „teraz”) | jeden grzech zalewa worek; wartość grzechu rośnie na stałe | T3+T5+T1 | Rzeźnik | CloverPit Golden/Ace, LBAL Geologist, StS Strength |
| **B. Spowiedź** (Pokuta, Dusze „później”) | różnorodność na całej planszy, Niewinny, Chór | T1+T7+T2 | Pokutnik | CloverPit Poker Deck, Balatro Splash/Smeared, LBAL Wildcard |
| **C. Czystka** (Kat, Ułaskawienie, worek jako zasób) | zjadanie i usuwanie symboli → **jawne szanse rosną** | T4+T3 | Rzeźnik / Spowiednik | LBAL Mrs. Fruit/Removal, Balatro Vampire, Spinny Dungeon |
| **D. Dług** (Lata, Naznaczony, Demon, Kajdany) | moc za Lata; haczyki demona | T6+T4 | Zegarmistrz (cofnij za Lata) | CloverPit Evil Deal, Peglin relikty bossa, Balatro Perishable |
| **E. Hazard/Zegar** (Próba, stawka, piasek) | drabina ×2, stawka ×3, piasek jako stawka | T6+T2 | Hazardzista / Skazaniec | Gonzo drabina, Buckshot DoN, Loyalty Card, Knife's Edge |

Archetypy są „miękkie”: combo mają archetyp główny i (w nawiasie) drugi, żeby budowanie było hybrydowe (jak CloverPit: silne powinowactwa nakładają się tylko przez 3 lalki).

### 4.2 Lista combo

Ocena: **W** = wpływ na „jeszcze jeden spin” (1–5), **K** = koszt wdrożenia (1 = sama liczba w danych, 5 = nowa mechanika + grafika + animacja). F9 = szanse i mnożniki liczbą przed decyzją; każde combo musi mieścić się w F9/E2.

| # | Combo | Co dokładnie | Typ | Skąd | Archetyp | W | K | Kogo dotyczy / ryzyko |
|---|---|---|---|---|---|---|---|---|
| 1 | **Piętno grzechu** | Relikwia (Przeklęta): gdy grzech X punktuje w Wyroku, jego wartość rośnie o bazę **na stałe**; licznik na symbolu | T3 | CloverPit Golden, Ace of Spades; LBAL Mrs. Fruit | A | 5 | 2 | Projektant + Mechanik (stat „sin_value”); ryzyko dominacji → cap albo reset przy Rundzie Demona (Campfire) |
| 2 | **Zbiorowa egzekucja** | 2 linie Wyroku tego samego grzechu w jednym spinie → Krew ×2 za ten spin (3 linie ×3) | T5+T1 | CloverPit Pentacle (5+ wzorów), reguła zawierania | A | 4 | 1 | Mechanik (liczenie linii); mnożnik jawny w tabeli linii |
| 3 | **Masakra (9/9)** | cały bęben jednym grzechem → Krew ×10 i Trofeum na Hak; szansa z worka pokazana (np. 0,4 %) | T1 | CloverPit JACKPOT ×10 | A | 4 | 1 | Grafik/Animator (scena); cel builda monokultury; demon reaguje (telegraf Kajdan) |
| 4 | **Oko Demona** | krzyż 5 tych samych (środek + 4 boki), rogi **inne** → ×8 Krew; wymusza różnorodność w rogach | T1 | CloverPit EYE ×8 + „5 pozostałych inne” | A (B) | 3 | 1 | Mechanik; napięcie Rzeźnia vs Spowiedź o te same pola |
| 5 | **Krwawa dywidenda** | Wyrok trafiony przy stawce ×3 dodaje +1 na stałe do wartości tego grzechu | T3+T6 | Balatro Obelisk/Ride the Bus (skalowanie przez zachowanie), CloverPit Raging Capitalist | A (E) | 3 | 1 | Projektant; nagradza ryzyko stawki, nie licznik pecha |
| 6 | **Pełna spowiedź** | gdy na 9 polach widać wszystkie 7 grzechów → każda Pokuta ×2 Dusz + 1 Łaska | T1+T7 | CloverPit Poker Deck (wszystkie bazowe → podwaja), Balatro Flush Five | B | 3 | 2 | Mechanik; szansa jawna (bardzo mała – cel builda szerokiego worka) |
| 7 | **Niewinny‑wild** | Niewinny dopełnia linię Pokuty jako brakujący grzech (Dusze ×2 – już w koncepcji); na Wyroku zabiera Lata (już) | T7+T6 | LBAL Wildcard, Balatro Pareidolia | B (D) | 4 | 1 | Projektant; już w koncepcji – tylko doprecyzować „wild tylko dla Pokuty” |
| 8 | **Sąsiedzi w grzechu** | każda para **różnych** grzechów obok siebie poza linią = +1 Dusza (cap 6/spin) → Spowiedź gra całą planszą, nie tylko liniami | T1 | LBAL adjacency (Moon, Void Creature) | B | 3 | 2 | Mechanik (sąsiedztwo); ryzyko: liczenie wolne – pokazać jako jedną sumę „SĄSIEDZI +4” |
| 9 | **Echo Chóru** | Relikwia (Potępiona): w pierwszym spinie rundy linie Pokuty liczą się 2× | T2 | CloverPit Hamsa | B | 3 | 1 | Projektant; retrigger z limitem (1 spin) |
| 10 | **Ocaleni do Chóru** | Ułaskawiony symbol (usunięty za Dusze) idzie do Chóru: +1 Dusza co spin na każdych 3 Ocalonych; worek chudnie → szanse reszty rosną (liczba na worku) | T4+T3 | LBAL Removal + „≤ 25 symboli”; Balatro odchudzanie; nasz Chór | C (B) | 4 | 2 | Mechanik (Chór jako pasywka per spin); to nasz USP: usunięcie = widoczna zmiana szans |
| 11 | **Hak na Kacie** | każdy symbol zjedzony przez Kata wisi na Haku: +5 % Krwi za Trofeum (cap 10) | T3+T4 | LBAL Geologist +1/zniszczony; nasze Haki | C (A) | 4 | 1 | Projektant; cap = jedna liczba |
| 12 | **Kat na środku** | Kat w polu środkowym zjada po 1 symbolu z **każdej** linii przechodzącej przez środek (do 4) po wypłacie → Krew = suma wartości; worek −4 | T1+T4 | CloverPit środek jako hub (EYE/ABOVE), LBAL Midas Bomb (bez utraty wartości) | C | 4 | 2 | Mechanik; hold Kata na środku za piasek = decyzja (Zegarmistrz) |
| 13 | **Kat zjada Naznaczonego** | Naznaczony zjedzony przed ucieczką (3 spiny) → Lata, które niósł, stają się Krwią ×3 zamiast długu | T4+T6 | LBAL Spirit (4 spiny)/Golem (5 → 5 Ore); Peglin Grinding Monstera | C (D) | 4 | 2 | Mechanik; wymaga licznika na Naznaczonym widocznego na bębnie |
| 14 | **Spowiednik‑przemiana** | przycisk pomocnika (N użyć/rundę): zamień 1 symbol w kopię sąsiada (lewo/prawo) → składanie linii ręcznie, kosztem Dusz | T4+T7 | CloverPit Copy, Halo; Balatro Blueprint | C (B) | 4 | 2 | Mechanik (akcja GameAPI); UI: wybór pola kliknięciem |
| 15 | **Demon‑wild z haczykiem** | symbol Demona dopełnia dowolną linię, ale każda linia dopełniona Demonem dopisuje +X Lat; szansa Demona i X jawne | T6+T7 | CloverPit 666 (1,5 %/spin) + Rosary; LBAL Wildcard | D | 5 | 2 | Projektant + Mechanik; to „demon oszukuje w słowach, nigdy w liczbach” w jednym symbolu |
| 16 | **Kajdany jako moc** | każde Kajdany (25/50/75/90 %) odblokowują 1 Relikwię Demoniczną z haczykiem (np. „Wyroki ×1,5, Demon +2 w worku”); haczyk zawsze liczbą | T6 | Peglin relikty bossa, Balatro Perishable/Rental, CloverPit Evil Deal | D | 5 | 3 | Projektant (tier Demoniczny z badania sklepu 14.12); Kustosz – kanon Kajdan |
| 17 | **Wzrost Demona (Rising)** | każdy punktowany Demon (w linii) +1 do mnożnika Wyroków do końca rundy; reset co rundę | T3 | CloverPit modyfikator Rising (DLC) | D (A) | 3 | 1 | Projektant; skalowanie z wbudowanym resetem |
| 18 | **Hold Naznaczonego** | hold zamraża licznik ucieczki (3 spiny), ale cena holdu rośnie co spin (×1,5 piasku) → „ile czasu wart jest ten dług?” | T2+T6 | Runeborn lock (do 8 run), HMH statua drożejąca (z pamięci) | D (E) | 3 | 2 | Mechanik; Zegarmistrz ma hold taniej |
| 19 | **Drabina Próby** | po wygranej Próbie „dalej”: ×2 → ×4 → ×8, każdy krok jawne 50 % ± pomocnik/kryształ, przegrana = strata drabiny; cap 3 kroki | T2+T6 | Gonzo 1→2→3→5, Buckshot DoN, nasz Hazardzista | E | 4 | 2 | Mechanik; Grafik (drabina na ekranie); bez „prawie trafień” |
| 20 | **Ostatnie ziarno** | Skazaniec: piasek < 10 % → wypłaty ×2 (już w koncepcji); combo: Piec (spal Trofeum → piasek) pozwala „dolewać” tuż nad zerem | T6 | Peglin Knife's Edge (< 50 % HP = crit), CloverPit Bullet Train (runda bez zarobku → podwaja) | E (C) | 4 | 1 | Projektant; ryzyko: gra na krawędzi = śmierć przy 0 – F9 pokazuje piasek liczbą |
| 21 | **Co siódmy spin** | Relikwia (Grzeszna): co 7 spinów wszystkie linie liczą się jeszcze raz; licznik na Relikwii | T2+T3 | CloverPit Disc A (co 7 spinów) | E (B) | 3 | 1 | Projektant; rytm bez licznika pecha (licznik czasu, nie porażek) |
| 22 | **Kaskada Zsypu** | po wypłacie Wyroku symbole tej linii „spadają w Zsyp” (znikają z bębna, **z worka na dobre**), z góry dosypują się nowe z worka; kolejne linie w tym samym spinie ×2, ×3 (cap ×3) | T2+T4 | Gonzo Avalanche, CloverPit Repetition | wszystkie (A/C) | 5 | 4 | **nowa mechanika** (Mechanik + Animator + Analityk); worek bez zwracania sprawia, że kaskada zjada pulę – unikalne, ale do decyzji autora |

### 4.3 Dwie Maszyny z różnymi profilami wypłat (pytanie autora)

Linie = Maszyny już mają różne profile: Wyrok = wąski warunek (3 te same, rzadziej) → duża Krew; Pokuta = szeroki warunek (3 różne, częściej) → małe Dusze; Próba = ta sama linia, inny rozkład (50/50 ×2/0). To dokładnie struktura CloverPit (HOR ×1 często, EYE ×8 rzadko) i Balatro (High Card vs Flush Five). Propozycja dalsza, z gatunku: **profile jako ulepszenia linii za Dusze** (tier Przeklęty): „Wyrok‑Ostry” (3 te same: ×1,5, ale 2 te same = 0) vs „Wyrok‑Tępy” (2 te same = ×0,5, 3 = ×1) – Balatro nie ma 2‑kartowych wypłat, CloverPit Angel's Hand dodaje wzory ×0,5 (HOR‑S); to T7 i kosztuje tylko dane (W 3 / K 2). Każdy profil ma jawną tabelę przed spinem.

### 4.4 Jak postacie wchodzą w combo (z koncepcji + badanie klas 14.12)

- **Rzeźnik** (usuwa symbol na stałe za Krew) = enabler archetypów A i C: #1, #10, #11 działają u niego od pierwszej rundy.
- **Pokutnik** (lepki symbol Pokuty zbiera Dusze co spin, gracz decyduje o wypłacie) = T3 wbudowany w postać; #8, #9, #6.
- **Hazardzista** (podwój po wygranej z jawną szansą) = #19 jako zasada postaci; #5.
- **Zegarmistrz** (hold za piasek, cofnij spin za Lata) = #18, #12, #14.
- **Skazaniec** (< 10 % piasku → ×2) = #20, #17.
Zasada z badania klas: postać = relacja do losowości, nie ±15 %; każda ma jedno combo‑sygnał z listy, dostępne od startu (Dicey: Warrior ma tarcze, Thief countdown).

---

## 5. Co możemy zrobić inaczej (luki gatunku, które nasze pojęcia zamykają)

1. **Worek bez zwracania = combo przez odchudzanie z jawną szansą.** LBAL ukrywa „rare chance” (z badania sklepu), CloverPit liczy Luck jako ukryty stat, Pity Spins są ukryte. U nas każde zjedzenie (Kat), Ułaskawienie, kaskada i ucieczka Naznaczonego zmienia liczbę na worku – gracz widzi, że build C **podnosi szanse** reszty. Żadna z 12 gier z badania 14.12 tego nie pokazuje liczbą.
2. **Czas jako cena combo.** Hold w Runeborn/CloverPit D4 jest „darmowy albo losowy”; u nas hold kosztuje piasek, który drożeje – combo pozycyjne (#12, #18) ma cenę w jedynej walucie, której nie da się kupić bez Lat.
3. **Demon jako wierzyciel zamiast 666.** CloverPit 666 to czysta kara (−monety) łagodzona losowymi charmami (Rosary 35 %). Nasz Demon‑wild (#15) daje coś (dopełnia linię) i bierze coś (Lata) – ból przesunięty w czas, Kajdany jawne o Ladę wcześniej (z badania demona 30.11).
4. **Dwie waluty teraz/później = dwa profile wypłat w jednej linii.** Kat konwertuje Pokutę → Krew (teraz), Chór konwertuje usunięte → Dusze (później) – gracz decyduje, czy build „zjada” czy „ocala” ten sam symbol. Balatro ma jedną walutę (chips·mult), CloverPit monety + bilety bez konwersji na bębnie.
5. **Runda Demona jako test archetypu, ale jawny.** StS bossy testują build dopiero w walce (Time Eater vs Shivs); Balatro Boss Blind widać po wyborze. U nas warunek Rundy Demona powinien być widoczny od początku aktu (4 rundy wcześniej) – gracz ma czas przebudować worek, a demon „oszukuje w słowach”.
6. **Ciało jako koszt combo (Kaplica)** – poza tym raportem, ale: Peglin Wand of Skulltimate Wrath (self‑dmg) i Balatro Perishable to cena w HP/czasie; nasza Kaplica (części ciała za piasek) może być miejscem Relikwii Demonicznych (#16) – do decyzji.

---

## 6. Czego nie kopiować

- **Licznik pecha** (CloverPit Pity Spins +5 Luck po 4 pudłach; StS pity na rare) – zakazany (E2). Rytm przez licznik czasu (co 7 spinów) jest OK, przez licznik porażek – nie.
- **Ukryta szansa rzadkości** (LBAL „rare chance”, CloverPit Luck jako liczba bez tabeli).
- **Skalowanie multiplikatywne bez capu** (LBAL 5^19, Balatro NaN) – u nas cap/reset na każdym skalowaniu, bo Lata i piasek mają skończone progi.
- **Kolejność 5 Relikwii jako mikro‑zarządzanie** (Balatro L→R, Blueprint/Ceremonial Dagger) – przy prostocie ≤ 5 systemów proponuję, żeby kolejność Relikwii NIE miała znaczenia („+” zawsze przed „×”, reguła globalna), a pozycja liczyła się tylko na bębnie (hold, Kat na środku).
- **Zatłoczony bęben** (Slots & Daggers: „łatwo zgubić, co dał ostatni spin”) – maks. 1 symbol specjalny na pole, dymek łupu per linia.
- **Prawie‑trafienia i LDW** (wygrana mniejsza od stawki pokazana jako wygrana) – z badania juice 08.12.
- **Autobattler/armia** (Slotbound) i automatyzacja idle (Slots & Diapers) – z badania rdzenia 14.12.

---

## 7. Do decyzji autora

1. **#22 Kaskada Zsypu** – nowa mechanika (K 4). Czy wchodzi do MVP, czy jako ulepszenie linii za Dusze (tier Potępiony)?
2. **#15 Demon‑wild** – czy Demon ma dopełniać linie (moc + Lata), czy zostaje czystą karą (jak 666)? Rekomendacja: wild z haczykiem.
3. **Kolejność Relikwii** – bez znaczenia (rekomendacja) czy jak Balatro?
4. **Cap/reset skalowania** – reset przy Rundzie Demona (jak Campfire) czy twardy cap (jak CloverPit 15–50 %)? Liczby → Analityk.
5. **#8 Sąsiedzi w grzechu** – czy Pokuta ma grać całą planszą (sąsiedztwo), czy tylko liniami? Koszt czytelności.
6. **#16 Relikwie Demoniczne z Kajdan** – wymaga doprecyzowania Kajdan w kanonie (Kustosz).
7. **Profile linii (§4.3)** – czy ulepszenia linii mogą zmieniać warunek (2 te same = ×0,5), czy tylko mnożnik?
8. **Zrzuty do sprawdzenia przez autora:** Slots & Daggers – Stop meter i liczba bębnów; CloverPit – ekran wypłaty (kolejność wzorów, Repetition); LBAL – animacja sąsiedztwa (Moon/Wildcard).

Niepotwierdzone w tym raporcie (limit sesji na sieć w czwartej fali): pełna lista nerfów Balatro 1.0.1f (tylko Vampire z fragmentu), szczegóły artykułu Megacrit (tylko fragment), teksty orbów Peglina (tylko relikty), Stop meter S&D (fragment recenzji), „signpost” jako termin projektowy MtG (wiedza ogólna, bez linku), Gonzo drabina (źródła niezgodne 1‑2‑3‑5 vs 3‑6‑9‑15).

---

## 8. Źródła

- CloverPit wiki: Patterns – https://cloverpit.wiki.gg/wiki/Patterns ; Symbols (modyfikatory, affinity) – https://cloverpit.wiki.gg/wiki/Symbols ; Lucky Charms – https://cloverpit.wiki.gg/wiki/Lucky_Charms
- Balatro wiki: Activation sequence – https://balatrowiki.org/w/Activation_sequence ; Jokers – https://balatrowiki.org/w/Jokers
- Balatro 1.0.1f (prasa): https://press-start.com.au/news/2024/04/08/the-latest-balatro-update-has-some-massive-changes-that-should-make-winning-easier/ ; https://pcgamer.com/games/card-games/balatros-first-big-balance-patch-fiddles-with-fibonacci-and-makes-a-mod-to-odd-todd
- LocalThunk o balansie: https://rogueliker.com/balatro-interview/
- Sekwencja liczenia Balatro (analiza): https://blakecrosley.com/guides/design/balatro
- LBAL: tier lista – https://gamepretty.com/luck-be-a-landlord-tier-list-early-access/ ; rzadkie symbole – https://www.magicgameworld.com/?p=125789 ; wątek Steam (endless 5^19) – https://steamcommunity.com/app/1404850/discussions/0/3087760096582070259 ; Big Buffs – https://blog.trampolinetales.com/the-big-buffs-update-preview/
- Peglin relikty: https://bloxodes.com/wiki/peglin/relics ; orby (fragmenty): https://www.ludo.guide/guide/peglin/items-equipment/orb-list-synergies , https://steamcommunity.com/app/1296610/discussions/0/5829358177498651290
- Dicey Dungeons: klasy – https://steamah.com/dicey-dungeons-all-characters-guide/ ; Cavanagh – https://www.gamedeveloper.com/design/witch-craft-how-i-dicey-dungeons-i-balances-chance-and-predictability
- Slay the Spire: archetypy – https://www.thegamer.com/slay-the-spire-best-builds/ ; dane Megacrit – https://gamedeveloper.com/design/how-i-slay-the-spire-i-s-devs-use-data-to-balance-their-roguelike-deck-builder
- Slots & Daggers: https://win.gg/guide-mechanics-slots-daggers-slot/ ; https://www.noobfeed.com/articles/when-combat-runs-on-spinning-reels ; https://www.thexboxhub.com/slots-daggers-review/ (fragment)
- Kaskady w slotach: https://somuchpoker.com/casino-term/what-are-tumbling-reels-in-slots ; https://www.casinos.com/slot-features/cascading-reels
- Z pamięci wcześniejszych badań (14.12, 08.12, 30.11): Slotbound (wikily.gg/slotbound), Runeborn (Steam 3073990), Spinny Dungeon (Steam 2837790), CloverPit Pity Spins (cloverpit.wiki Slot_Machine), juice (news.xbox.com CloverPit deep dive).
