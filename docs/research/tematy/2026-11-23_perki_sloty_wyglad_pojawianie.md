# Perki w grach slotowych i roguelike-deckbuilderach: wygląd, pojawianie się, niegeneryczność (zlecenie autora 23.11.2026)

> Badacz, 2026-11-23. Kanon: `../../DECYZJE.md` (F9, E2, D145, D241, D269; propozycje P-106, P-112, P-113 – otwarte). Ten raport **nie powtarza** wzorców W1–W12 z `drzewko-w-runie.md` (węzeł nie-płaski) ani W1–W10 z `2026-11-22_draft_perkow_zamiast_drzewka.md` (ile opcji, rzadkość a postęp, reroll) – odsyła do nich i dokłada trzy rzeczy, o które pyta autor: (1) **szata graficzna perka**, (2) **jak perk się pojawia** (rytm, odsłonięcie, odrzucenie), (3) **jak nie robić perków generycznych**. Nowe gry: CloverPit, Luck be a Landlord, Peglin, Dicey Dungeons, Ballionaire, Slots & Diapers, Scritchy Scratchy (karty w `../gry/`); uzupełnione: Slotbound (Items, Cores), Balatro (edycje, naklejki, kolejność). Liczby z innych gier są punktem odniesienia, nie wartościami do danych (stroi Analityk).

---

## 0. W skrócie

1. **Dobry perk ma trzy strefy i jedną liczbę „teraz”.** Balatro pisze na karcie skalującej *(Currently +7 Mult)*, Peglin obraca ikonę Pocketwatcha, gdy relikt pracuje; Ballionaire pokazuje, co się dzieje, gdy tego nie ma (boon jednorazowy znika z ekranu – gracze myślą, że nie zadziałał). U nas: ikona na lewym pasie + jedno zdanie z liczbą + licznik stanu na ikonie (§6 W1).
2. **Rzadkość to kolor i większa liczba, nie inne zdanie.** Hades: ten sam boon +20/30/40/49 %, biały/niebieski/fioletowy/czerwony; Balatro: niebieski/zielony/czerwony/fioletowy, 61/64/20/5. Nowe zdanie dostaje tylko legendarny (The Soul 0,3 %, Hades Legendary z wymaganiem). Rzadkość ma być widoczna **zanim** gracz przeczyta tekst (§6 W2).
3. **Generyczność to nie „+X %”, tylko „+X % bez stanu, bez warunku i bez wyboru”.** CloverPit ma ponad 150 amuletów, ale krytyka brzmi: „chance at X modifier for Y symbol”, ok. 40 wartych kupna; Balatro ma 150 Jokerów i niemal każdy ma licznik, warunek, rozpad albo pozycję. Lista 15 antywzorców w §5, siatka 8 archetypów niegenerycznych przełożona na nasze liczniki (Passa, Czuwanie, fale, Danina, Lata, piasek < 60 s) w §6 W3.
4. **Poziom II = większa liczba, poziom III = łagodniejszy warunek.** Dicey Dungeons ulepsza sprzęt przez `simplify` (gniazdo PARZYSTE → DOWOLNE), nie tylko przez +1; Hades Pom tylko podbija liczbę i gracze mają to za najnudniejsze ulepszenie (§6 W4).
5. **Najbardziej „nasze” odkrycie: naklejki Balatro w rękach demona.** Eternal / Perishable (5 rund) / Rental ($3 co rundę) to losowe wady w sklepie; u nas mogą być **treścią Kajdan** – demon przy progu Lat kładzie jawny znak na jednym perku gracza (KŁÓDKA / RDZA / CZYNSZ). Kajdany przestają być „−25 % Krwi”, zaczynają dotykać buildu (§6 W5, §7).
6. **Perk aktywny z ładunkiem odnawianym Daniną** (CloverPit Red Button + „thunder” per deadline; Dicey gniazdo CLICK) odpowiada na „non stop coś robić” bez nowego systemu (§6 W6).
7. **Juice odsłonięcia:** zakryte → odwracane kolejno → ramka rzadkości przed tekstem → wybrana karta wlatuje na pas, odrzucone zabiera demon; CloverPit 1.1 (najbardziej wyczekiwana łatka) uczy, że animację triggera trzeba dać przyspieszyć (§6 W8).

---

## 1. Pytanie i dlaczego jest ważne

Kierunek autora po playteście 22.11 (P-112, `2026-11-22_notatki_autora_analiza.md`): prostota, **draft perków 1 z 3 co N Lat** zamiast drzewka Maszyny D269 (P-106 wariant A), posiadane perki jako **lewy pas ikon z pipsami** (limit ~12), sklep z przedmiotami w prawym panelu, ciągła presja „co kupić”; czas / piasek / Lata / Kajdany / demon zostają; nie kopiować Slotbound; bez autobattlera; jedna postać, bez kolekcji. Projektant perków dostanie wkrótce pulę do napisania od zera (dziś: 35 perków Drzewa Blizn + 64 węzły D269 w trzech kształtach `flat` koło / `cond` sześciokąt / `flaw` kwadrat). Zanim napisze, trzeba wiedzieć:

- jak wygląda perk, który gracz rozumie w sekundę i potrafi porównać z drugim (ikona, ramka, rzadkość, liczby, tooltip, licznik),
- jak i kiedy perk się pojawia, żeby wybór był decyzją, a nie klikaniem (rytm, 1 z 3, reroll, skip, odsłonięcie),
- jak zbudować pulę 36–48 perków bez „+5 % do Y” × 40.

Obowiązują: F9 (liczby przed decyzją, cap 95 %), E2 (ukryta tylko zawartość Kopert – a te autor wycina), D145 (wada nigdy w `sand_rate_mult` / `quiet_sand_pct`), `perki/00` zasada 5 (jedno zdanie z liczbą) i zasada 9 (mnożniki 0,85–1,15 – uwaga: badania mówią, że poniżej ~10 % gracz nie czuje efektu; to już zgłosił raport o drzewku §4 – Analityk).

---

## 2. Wzorce z każdej gry (konkretne perki i ich mechanika)

### 2.1 Slotbound (Optima Arch, 12.11.2026) – przedmioty i rdzenie, nie draft

Fakty (wikily `items`, `cores`; Steam): **Items 63** (Common 24 / Uncommon 20 / Rare 10 / Legend 9), **Cores 48** (16 / 16 / 11 / 5); 51 i 22 od startu, reszta do odblokowania. Sklep: **3 przedmioty, odświeżenie co 2 fale**, reroll 2 Essence (+1 za każdy kolejny, reset przy nowej ofercie), **ponowny zakup tego samego = poziom wyżej** (każdy poziom ma swoją cenę), usunięcie zwraca 50 % (80 % z ulepszeniem), 6 slotów → 8. Rdzenie zmieniają **sam automat**: Old Crown (+5 % na wybrany symbol, zmienialny), Ban Stamp (symbol nie wypada w następnym spinie), Golden Lever (co 5. spin złoty – wygrana podnosi rzadkość jednostki), Chalice of Greed (bank 100 Gold za wygraną do 300, **przegrany spin zabiera bank**), Twisted Bell (pierwszy spin fali bez wygranej = darmowy przespin), Echo Shell (inny rdzeń +1 użycie na falę). Przedmioty: pozycyjne (Frontline Armor „najdalej wysunięty sojusznik −10 % obrażeń”, Magic Circle „magowie na kręgu −20 % cooldown, +10 % obrażeń”), z wadą (Burning Heart +50 % ataku / −20 % HP; Demon Pact – skill gotowy od startu, ale 15 % HP przy pierwszym użyciu), z limitem częstości („raz na 8 s per sojusznik”), skalujące kształtem buildu (Necklace of Unity: 2 klasy +8 % / 3 +16 % / 4+ +24 %), meta (Peddler's Pack: co bitwę 2 losowe nieposiadane przedmioty na poziomie 1).

**Wniosek:** Slotbound nie ma draftu perków – ma sklep 3-slotowy z poziomami przez ponowny zakup i osobną warstwę „perków na los” (Cores). Dla nas ciekawe są dwa odruchy: **perk, który zmienia zasadę losowania, a nie jego wynik** (Ban Stamp, Golden Lever – u nas odpowiednik na Zsypie / Próbie), i **cena poziomu rośnie, nie liczba perków**. UI (karta przedmiotu w grze, półka, tooltip) – nadal bez źródeł; wiki pokazuje format „ikona 64 px + etykieta rzadkości + nazwa + zdanie”.

### 2.2 Balatro – złoty standard karty perku

Fakty (balatrowiki `Jokers`, `Editions`, `Card modifiers`, `Activation sequence`): 150 Jokerów, **Common 61 (niebieski) / Uncommon 64 (zielony) / Rare 20 (czerwony) / Legendary 5 (fioletowy)**; sklep 70 / 25 / 5 %, Legendary tylko z The Soul (0,3 % w paczkach Spectral/Arcana); średnia cena $6,14. Karta skalująca pokazuje **licznik na żywo**: Ride the Bus *(Currently +0 Mult)*, Obelisk *(Currently X1 Mult)*, Loyalty Card *(5 remaining)*, Invisible Joker *(0/2)*, Cloud 9 *(Currently $4)*. Rodziny efektów:

| Rodzina | Przykłady (tekst skrócony) | Co to daje projektowi |
| --- | --- | --- |
| Licznik rosnący | Green Joker +1 Mult/hand, −1/discard; Hologram +X0,25 za kartę dodaną do talii; Flash Card +2 Mult za reroll; Campfire +X0,25 za sprzedaną kartę, **reset po bossie** | perk rośnie z czynnością gracza, nie z czasem |
| Licznik zerowany błędem | Ride the Bus (bez figury), Obelisk (bez najczęstszej ręki) | styl = dyscyplina |
| Rozpad / skończone użycia | Ice Cream +100 Chips −5/hand; Popcorn +20 Mult −4/rundę; Turtle Bean +5 ręki −1/rundę; Seltzer 10 rąk; Ramen X2 −0,01/discard | mocne „teraz”, słabnące „później” |
| Ryzyko jawne | Gros Michel +15 Mult, **1 na 6** zniszczenia; Cavendish X3, 1 na 1000 | liczba szansy na karcie |
| Pozycja | Blueprint „kopiuje Jokera po prawej”, Brainstorm „kopiuje skrajnie lewego”, Ceremonial Dagger „niszczy Jokera po prawej i bierze 2× jego wartość” | kolejność = decyzja |
| Zmiana zasady | Four Fingers (strit/kolor z 4 kart), Pareidolia (każda karta = figura), Splash, Smeared Joker, Shortcut, Oops! All 6s („podwaja wszystkie wypisane prawdopodobieństwa”) | keystone bez liczb |
| Ekonomia | Egg (+$3 wartości sprzedaży co rundę), Rocket, Bull (+2 Chips za $1), Credit Card (dług do −$20), Delayed Gratification | perk mówi o walucie „później” |
| Meta-perk | Showman (duplikaty w sklepie), Astronomer (planety darmowe), Chaos the Clown (1 darmowy reroll) | perk zmienia sam draft/sklep |

**Kolejność ma znaczenie:** Jokery odpalają od lewej; +4 Mult na lewo od X2 daje 640, na prawo 480. **Edycje** (rzadkość ortogonalna, losowa): Foil +50 Chips (2 %), Holographic +10 Mult (1,4 %), Polychrome X1,5 (0,3 %), Negative +1 slot (0,3 %); dopłata $2/$3/$5/$5. **Naklejki** (od wyższych stawek, ~30 % każda): Eternal „nie można sprzedać ani zniszczyć”, Perishable „osłabiony po 5 rundach” (licznik na naklejce), Rental „cena $1, −$3 co rundę”. LocalThunk (Rogueliker): „prawie wszystkie zmiany balansu to zmiana jednej liczby (koszt, rzadkość, chips, mult)”; Jokery powstały, bo gra „bez nich była płaska”.

### 2.3 CloverPit (Panik Arcade, 26.09.2025; 90 % z 13 031 recenzji)

Fakty (Steam, roonby, bearblog, PCGamesN, Steam news): „150 + items and synergies”; amulety kupowane za **bilety** w sklepie w celi, odświeżenie za monety; **start 7 miejsc na amulety** (jedno źródło – bearblog), 4 szuflady na zapas, twardy limit 33 (łatka 1.1); po każdym terminie **telefon: 3 perki do wyboru**. Przykłady: Raging Capitalist (+2 % szansy na modyfikator biletu, **+1 % za każdy kupiony amulet, cap 25 %**), Tarot Deck (mnożnik rośnie o 1 za każdy trigger amuletu, **zeruje się, gdy nic nie zadziała**), Cloverpet (+mnożnik za każde 5 biletów), Grandma's Purse (+15 % odsetek, **−3 % co rundę do zera**), Red Pepper (20 % na +5 Luck, **wyrzucony po 12 użyciach**), Hamsa (+7 Luck na ostatnim spinie rundy), Toy Train (+5 Luck, jeśli dwa ostatnie spiny puste), Lucky Cat (≥ 3 wzory w spinie = pieniądze równe odsetkom), Horseshoe (**podwaja aktywację amuletów „Triggers Randomly”** – meta-perk), Nuclear Button / Megaphone (podwajają guzik / telefon, **−1 miejsce**), Car Battery i Clover Voucher (**nie zajmują miejsca**), amulety „Picture” uruchamiane **Czerwonym Guzikiem** z ładunkami odnawianymi co termin. Ewolucja: 1.1 – szybsze animacje kombinacji („najbardziej wyczekiwane”), suwak tempa działa też na animacje triggerów; 1.2 – „reworked loads of charms”; 1.3 – papierosy 100 % w sklepie, drożeją o 1 bilet, reset przy terminie; 1.4 – **Surgery Machine: fuzja dwóch amuletów w jeden** (30 Fusion Charms). Krytyka (bearblog): większość amuletów to „chance at X modifier for Y symbol”, prawdziwa gra to przekładanie amuletów między szufladami przy każdym telefonie („juggling act”), ekonomia bilety/monety „utterly broken”.

**Wniosek:** CloverPit pokazuje, że **liczba perków nie robi głębi** – 150 szablonowych amuletów daje 40 wartych kupna; za to wzorce guzika z ładunkami, meta-perku (Horseshoe) i licznika zerowanego (Tarot Deck) są dokładnie tym, czego brakuje płaskim węzłom.

### 2.4 Luck be a Landlord – sąsiedztwo jako jedyna gramatyka

Fakty (Wikipedia, gamepretty, Steam dyskusje): 152 symbole / 227 przedmioty (fragment gamezebo), rzadkości Common / Uncommon / Rare / Very Rare (kolory – nieznane, prośba o zrzut); plansza 20 pól; po **każdym spinie 1 z 3 symboli** (nasz `koperty-i-karty.md` W2), przedmioty po czynszu; adjacency jest rdzeniem (Telescope „łamie zasadę sąsiedztwa”, Card Shark „sąsiednie karty = dzikie”). Perki-symbole: Matryoshka (0 → 4 z czasem), Void Stone (płaci za puste pola **albo niszczy się za 8**), Hex of Thievery (ok. 3/spin, ale trzy −3 z rzędu kończą run), Snail (5 co 4 spiny), Magpie (−1 co turę, co 4. turę +9), Spirit (4, niszczy się), Coal → Diamond, Oyster → Pearls (zaśmieca talię), Thief (zabiera złoto, aż ktoś go zabije). Społeczność: „nie przekraczaj 25 symboli bez żetonów usuwania”, „pierwsze przedmioty nadają ton runowi”.

**Wniosek:** sąsiedztwo daje głębię bez tekstu (relacja jest narysowana planszą), ale kosztuje pamięć – stąd skarga „za dużo synergii do zapamiętania” i limit 20–25. Dla nas: jeśli sąsiedztwo, to **3–4 perki w puli i linia na posadzce**, nie gramatyka całej puli (§6 W7).

### 2.5 Peglin – relikt jako ikona na tacy

Fakty (peglin.wiki.gg `Relics`, `Encounters`, `Fight`, strony reliktów, asset reader v1.0.6): relikty Common 58 / Rare 74 / Boss 25 / Event 6 / Starter 4; skrzynia = **losowy relikt + prawo pominięcia**, miniboss **1 z 2**, boss **1 z 3** (Eye of Turtle +1 wszędzie; Peglintuition +1 poza elitą); orby po walce 3 do kupienia (25 / 35 / 45 Gold – „rzadkość nie ma wpływu na cenę”). Relikty: Knife's Edge (każdy strzał krytyczny **poniżej 50 % HP**), Molten Mantle (co 3 monety pełne obrażenia w cel, **ale zero złota z plansz**), Infernal Ingot (co 5 pegów kradnie 1 HP), Kinetic Meteorite (co 3 pegi wybuch), Haglin's Hat (15 % HP co 100 monet), Cursed Mask (boss: +2/+4 przy negatywnym statusie, **start każdej walki z Konfuzją 4**), Consuming Chalice (+5 Spinesse, −1 Refresh Peg), Sealed Conviction (+3/+2, −1 odrzut orbu), Short Stack (−1/+1 za każdy Crit Peg), Weighted Chip (dolne gniazda ×2 albo ×0,5), Pocketwatch (+obrażenia za czas lotu – **ikona na tacy obraca się co sekundę, gdy orb leci**), Mask of Joy (+1 do każdego dodatniego statusu), Wall Chicken (+25 max HP – płaski, ale odczuwalny).

**Wniosek:** Peglin ma 170 reliktów i prawie żadnego „+5 %” – zamiast tego progi (co 3, co 5, co 100), warunki stanu (< 50 % HP) i wady w **innej walucie** (Molten Mantle płaci złotem za obrażenia). Ikona reliktu, która **porusza się, gdy relikt pracuje**, to najtańszy „licznik na żywo”.

### 2.6 Dicey Dungeons – warunek jako kształt gniazda

Fakty (Wikipedia, referencja modderska Dicey Wastelands, Steam 89 % z 6 329): sprzęt = karta z 1–2 gniazdami na kości; gniazdo ma **warunek na wejściu**: NORMAL, EVEN / ODD, MIN2–5 / MAX2–5, REQUIRE1–6, **COUNTDOWN** (przyjmuje każdą kość, odpala, gdy licznik dojdzie do zera), **DOUBLES** (dwie równe), **CLICK** (bez kości, przycisk). Ulepszenie to nie „+1”: `simplify` (gniazdo mniej wymagające, np. EVEN → NORMAL), `adduse` (dodatkowe użycie), `reducecountdown` (−50 % licznika); osłabienie odwrotnie (`complicate`, `noreuseable`). Rozmiar sprzętu 1 lub 2 (miejsce w plecaku jako koszt). Postacie mają własne zasady (Złodziej kradnie sprzęt co turę, Robot gra w blackjacka o kości, Wynalazca niszczy sprzęt po walce dla gadżetu).

**Wniosek:** w Dicey warunek **widać zanim się czyta** – jest kształtem gniazda i liczbą na nim. To wzór dla naszej karty perku: warunek rysowany jako „gniazdo” (ikona Passy z „≥ 5”, klepsydra z „< 1:00”, fala z „co 3.”), a poziom III = **łagodniejsze gniazdo**, nie większa liczba.

### 2.7 Ballionaire (newobject / Raw Fury, 10.12.2024; 85 % z 1 863)

Fakty (Steam, devlogi, dyskusja Steam): 145+ triggerów, 55+ boonów, trzy plansze o innych zasadach; co rundę draft triggera na planszę; w prototypie **1 z 3 Paktów** (każdy = boon + bane), rzadkości Common / Uncommon / Rare / Mythic (9 / 10 / 7 / 5). Relacje są **fizyczne** (kulka odbija się): Plate „podwaja każde zbonkowane jedzenie, do 8× (256×)”, Volcano „Fireball, jeśli trafiony zaraz po Warning”, Nudge w 4 kierunkach (po poprawce pojawia się tak często jak inne – wcześniej 4× częściej, bo 4 kierunki), Lucky Charm 100 % (było 75 % z cooldownem), Piggy Bonk przestaje jeść przy 30. **Lekcja UI:** boon Lunch Money („każdy Holder robi 5 depozytów”) jest jednorazowy – nie pojawia się obok innych boonów, więc gracz sądził, że nie zadziałał; nie działa z Closet, bo ten nie jest „Holderem” (słowo-klucz, którego nie widać). PC Gamer: „piny nie mają znaczenia”.

**Wniosek:** sąsiedztwo fizyczne bez czytelnej linii rodzi te same skargi co LBAL; efekt natychmiastowy **musi zostawić ślad** (§6 W9).

### 2.8 Slots & Diapers i Scritchy Scratchy – incrementale slotowe (krótko)

**Slots & Diapers** (Parodie Games / Lazy Otter, 3.06.2026; 87 % z 588): RAM („Retired Adult Memories”) z Mega Jackpota, **Reboot** (prestiż) → „Perma-Skill Tree” jako mapa z liniami; węzły wg poradnika fanowskiego: Rebirth 1 RAM (wszystkie maszyny +25 % żetonów), Cherry Legend I 1 (+1 do zbiornika RAM maszyny Cherry), Addicted I 1 (gracze kręcą 2×), Adrenaline 1 (zebranie RAM budzi wszystkich, +300 % tempa na 15 s), Blueprints: Cherry 2 (ulepszenia Cherry zostają po Reboocie), Double Down 25 % 4 (25 % na podwójny RAM), Floor Master 5. Boostery czasowe za „crapto”. Strona Steam **bez** deklaracji o hazardzie (tag „Gambling”). **Scritchy Scratchy** (Lunch Money Games / Funday, 18.03.2026; 94 % z 9 517): ulepszenia w trzech koszykach (szanse i wypłaty / szybsze drapanie / nowe zdrapki „z własnymi zasadami”), zdrapki „z dziwactwami, niespodziankami i wadami” (duża wypłata + surowa kara / stały dochód / cały run na szali), prestiż Jack Points → trwałe ulepszenia pod „trzy style: powolny, wybuchowy, chaotyczny”. Brak deklaracji o hazardzie. Pokrewny nowy tytuł: **Scratch Off!** (Juice Store, 23.06.2026) – „50+ monet” jako relikty, 8 talii z modyfikatorami.

**Wniosek:** incrementale slotowe nazywają węzły własnymi nazwami i jednym zdaniem (Addicted I, Adrenaline), ale są to perki „+% / automatyzacja” – przydatne jako wzór tonu nazw, nie archetypów. Wada w zdrapce („duża wypłata, surowa kara”) to wzór dla Próby / Kopert, nie perków.

### 2.9 Sąsiedzi (dla kompletu, jedna linia każda)

- **Hades:** rzadkość = kolor + liczba (Greater Haste +20 / +30 / +40 / +49 %), Duo wymaga boonów obu bogów, Legendary wymaga konkretnych boonów – wymaganie wypisane na karcie.
- **Brotato:** tiery 1–4, **limit sztuk per przedmiot** (Coupon 5, Gentle Alien 10), wady w drugiej linii (Candy Bag +8 statów/falę, **+10 % elita**; Piggy Bank do fali 20; Tardigrade raz na falę; Torture +15 HP i 5 HP/s, **ale żadnego innego leczenia**; Fairy +1 regen za każdy inny przedmiot T1, −3 za T4).
- **Slay the Spire:** 193 relikty; cała rodzina „co N” (Pen Nib co 10. atak ×2, Letter Opener co 3 Skille, Happy Flower co 3 tury, Incense Burner co 6 tur, Sundial co 3 tasowania), warunek tury (Pocketwatch „≤ 3 karty → +3 karty”), raz na run (Lizard Tail), ograniczenie (Velvet Choker max 6 kart). Licznik na ikonie w górnym pasku – z własnej obserwacji (wiki go nie opisuje), do potwierdzenia zrzutem.

---

## 3. Tabela wzorców – jak perk się pojawia

| Gra | Kiedy | Ile opcji | Rzadkość a moment | Reroll · skip · odrzucenie | Duplikat | Odsłonięcie / juice | Źródło |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Balatro | sklep po każdym blindzie | 2 karty + 2 paczki + 1 voucher | 70/25/5 stałe; Legendary tylko The Soul | reroll $5 +$1; paczkę można pominąć; sprzedaż Jokera | brak łączenia (Showman pozwala na duplikaty) | karty z paczki wyjeżdżają i odwracają się kolejno; licznik „Currently” | `../gry/balatro.md` |
| CloverPit | sklep między terminami + telefon po terminie | sklep (odświeżany), telefon **3** | – (bilety = cena) | odświeżenie za monety; szuflady (4) na zapas | fuzja (Surgery Machine, 1.4) | 1.1 przyspieszone animacje triggerów; suwak tempa | `../gry/cloverpit.md` |
| LBAL | **po każdym spinie** | 1 z 3 symboli; przedmioty po czynszu | Common…Very Rare | żetony Reroll / Removal / Essence | brak | symbol dodaje się do talii; plansza pokazuje sąsiedztwo | `../gry/luck-be-a-landlord.md` |
| Peglin | po walce (orby), skrzynia, miniboss, boss | 3 orby do kupienia; skrzynia 1 + skip; miniboss 1 z 2; boss 1 z 3 | Common ze skrzyń, Rare z minibossów | skip skrzyni; brak rerollu | brak (mody dodają) | ikona na tacy; Pocketwatch obraca się przy pracy | `../gry/peglin.md` |
| Dicey Dungeons | skrzynie, sklep, stacja ulepszeń | wg węzła | – | sklep sprzedaje/wymienia | ulepszenie zamiast duplikatu | karta z gniazdami – warunek widać od razu | `../gry/dicey-dungeons.md` |
| Ballionaire | co rundę trigger na planszę; Pakty na start | prototyp 1 z 3 | Common/Uncommon/Rare/Mythic | rerolle i usuwanie jako boony | – | boon jednorazowy znika bez śladu (skarga) | `../gry/ballionaire.md` |
| Slotbound | sklep co 2 fale | 3 | po rzadkości, część za odblokowanie | reroll 2 Essence +1; remove 50/80 % | **ponowny zakup = poziom** | Class Promotion ze strzałkami statów | `../gry/slotbound.md` |
| Hades / Brotato / StS | po pokoju / po fali / po walce | 3 / 4 / 3 | gwarancje (Brotato co 5 poz.), offset (StS) | 4 na run / rosnący / brak | Pom / łączenie broni / – | portret boga + kolor ramki; tier kolorem | raport o drafcie §3 |

**Wzorce:** (P1) rytm = jedna okazja na jednostkę postępu (blind, termin, fala, pokój) – nigdy co zdarzenie (LBAL to wyjątek i skarga); (P2) pominięcie zawsze możliwe i czasem opłacalne; (P3) duplikat ma znaczenie (poziom / fuzja / sprzedaż) – albo nie wypada (Hades wymagania); (P4) odsłonięcie ma takty: zakryte → kolejno → rzadkość → tekst; (P5) im rzadsze pauzy, tym bogatsze odsłonięcie (Hades, Balatro paczki) – u nas pauza zatrzymuje Klepsydrę, więc draft ma być krótki w kliknięciach, ale pełny w „taktach”.

---

## 4. Tabela wzorców – jak perk wygląda

| Gra | Nośnik | Rzadkość pokazana | Liczby na karcie | Licznik na żywo | Stan (zużyty / rozpad / wada) | Tooltip / warstwa 2 |
| --- | --- | --- | --- | --- | --- | --- |
| Balatro | karta 71×95 (styl), rząd 5 u góry | etykieta pod nazwą: niebieski / zielony / czerwony / fioletowy (wg znaczników wiki; zrzut do potwierdzenia) | w zdaniu, kolorowane typem (Chips / Mult / $ – niepotwierdzone) | „(Currently +X)”, „(5 remaining)”, „(0/2)” | naklejki Eternal / Perishable z licznikiem / Rental; edycja = shader | najechanie = pełna karta + cena sprzedaży |
| Hades | kafel z portretem boga | kolor ramki (biały / niebieski / fioletowy / czerwony) | w zdaniu; przy rzadkości ta sama liczba większa | – | Pom = poziom w rogu | opis + wymagania Duo/Legendary |
| Peglin | ikona na tacy u góry | brak koloru w źródłach; rzadkość w tooltipie | w zdaniu | ikona porusza się przy pracy (Pocketwatch) | – | nazwa + zdanie |
| Dicey Dungeons | karta z 1–2 gniazdami | – | liczba = kość w gnieździe | licznik COUNTDOWN na gnieździe | ulepszona (złota) / osłabiona wersja | tekst krótki; warunek = kształt |
| Brotato | kafel z listą statów | kolor tieru (biały / niebieski / fioletowy / czerwony – niepotwierdzone) | lista linii +/− z ikonami statów | – | limit sztuk na karcie | – |
| CloverPit | fizyczny amulet na półce w celi | brak rzadkości; cena w biletach | zdanie + cena | ładunki guzika („thunder”) | zużycie (Red Pepper 12×) | opis przy najechaniu (niepotwierdzone) |
| Slotbound | ikona 64 px + etykieta rzadkości (wiki) | etykieta tekstowa | zdanie | poziom (Lv.) | – | – |
| Slay the Spire | ikona 32 px w górnym pasku | nie na ikonie | zdanie w tooltipie | licznik na ikonie (obserwacja) | wyszarzona po użyciu (obserwacja) | tooltip z flavor text |

**Wzorce:** (G1) jeden nośnik na warstwę: karta przy wyborze, ikona w HUD – ta sama ilustracja w obu; (G2) rzadkość **kolorem przed tekstem**, 3–4 stopnie, ta sama paleta wszędzie; (G3) liczba w zdaniu, nigdy „trochę”; (G4) stan perku na nośniku (licznik, ładunek, rozpad), nie tylko w tooltipie; (G5) warunek narysowany (gniazdo Dicey, portret boga Hades) skraca tekst; (G6) karta ma limit długości: Balatro 1–2 linie, Peglin 1 zdanie, Brotato ≤ 4 linie statów.

---

## 5. Antywzorce generyczności (15) – z przykładem i zamiennikiem

| # | Antywzorzec | Gdzie widać | Zamiennik u nas |
| --- | --- | --- | --- |
| A1 | **Ten sam stat × N węzłów z numerem rzymskim** (OIL CAN I–VI) | nasze dawne drzewko (Q-319), Nodebuster | jeden perk „Oliwiarka” z poziomami I–III; reszta puli to warunki |
| A2 | **Mnożnik poniżej progu odczuwalności** (+2–5 %) | Last Epoch, nasze `perki/00` zasada 9 | poziom I ≥ 10 % (Hades common +20 %); Analityk waży siłą × rzadkością |
| A3 | **Macierz „X % dla Y”** – ten sam szablon dla każdej rodziny i każdego statu | CloverPit „chance at X modifier for Y symbol” (150 → 40 wartych) | zamiast „+10 % Krwi z Wyroku / +10 % Dusz z Pokuty / +10 % z Próby” jeden perk „wybierz rodzinę” albo perk z warunkiem |
| A4 | **Perk bez widocznego stanu** – gracz nie wie, czy działa | Ballionaire Lunch Money | licznik / ładunek / podświetlenie na ikonie (W1) |
| A5 | **Wada ukryta albo w tempie zasobu-życia** | Brotato 1 HP/s; Drobny Druk (celowo, E2) | wada zdarzeniowa, w walucie albo szansie; nigdy `sand_rate_mult` (D145) |
| A6 | **Warunek, którego nie widać w kadrze** | StS offset rzadkości, HoT | warunek podpięty pod licznik HUD (Passa, Czuwanie, piasek, fala, Danina) |
| A7 | **Perk-wypełniacz „+1 slot”** powtarzany trzy razy | VS, Slotbound Item Slot I–II | jeden raz; drugi raz jako wada perku (Balatro Negative = +1 slot jest **edycją**, nie Jokerem) |
| A8 | **Rzadkość zmienia zdanie zamiast liczby** – nie da się porównać | – (Hades robi to dobrze) | rzadkość = ta sama karta, większa liczba; nowe zdanie tylko „Demoniczny” |
| A9 | **Oscylacje i losowe staty** | VS „−50…+50 % co 10 s”, Slotbound Random Stats | liczba stała, licznik rośnie z czynem |
| A10 | **Perk „do wszystkiego”** (wszystkie waluty, wszystkie ceny) | nasze `all_prices_mult`, dawne BLOOD/SOULS obok siebie | perk wybiera stronę (teraz / później); dwie waluty = dwie twarze perku |
| A11 | **Synergia z tabeli, nie z ekranu** | LBAL „za dużo do zapamiętania”, Ballionaire „Holder” | partner synergii narysowany na karcie (Hades Duo pokazuje oba portrety); linia na posadzce |
| A12 | **Pula dobijana do liczby** | CloverPit 150, Cookie Clicker 717 | pula mała i cała grywalna; metryka pick-rate ≥ 15 % dla każdego perku |
| A13 | **Perk zamienia hazard w pewnik** | – | capy 0,95 / 0,90 nietknięte; perk Próby zmienia **cenę** porażki, nie szansę ponad cap |
| A14 | **Perk-wiedza** w grze, gdzie nic nie jest ukryte | Sin Revealed (usunięty, D17) | nie wraca; jedyna wiedza do kupienia to zapowiedź fali (P-112 pkt 11) |
| A15 | **Numerowanie zamiast nazw** („Relic III”) | – | nazwa własna + jedno zdanie (StS, Balatro, nawet Slots & Diapers „Addicted I” ma treść) |

---

## 6. Dla naszej gry – propozycje (wpływ × koszt)

Nazwy robocze; perki z draftu = „Wspomnienia” (P-106, nazwa dla Kustosza).

### W1. Karta perku w trzech strefach + jedna liczba „teraz” — wpływ **wysoki × koszt niski/średni**

- **Co:** każdy perk ma jeden nośnik w dwóch rozmiarach: **karta** przy drafcie (ikona 96 px, nazwa, **jedno zdanie z liczbą**, pod spodem „gniazdo warunku” – ikona licznika z progiem) i **ikona 64 px na lewym pasie** (ta sama ilustracja, pipsy poziomu, **licznik stanu w rogu**: `+7`, `3/5`, `0:40`, ładunki). Perk bez stanu nie ma licznika (nie udawać). Perk warunkowy **świeci**, gdy warunek spełniony (Arcana Hades II, Pocketwatch Peglina), gaśnie, gdy nie.
- **Skąd:** Balatro „Currently +X”, StS liczniki na ikonach, Peglin ikona w ruchu, Dicey gniazdo.
- **Kogo dotyczy:** Grafik (karta + ikona + licznik), Mechanik (`perk_state {id, counter, active}` w snapshotcie, zdarzenie `perk_triggered`), Projektant (każdy perk deklaruje `counter_kind`).
- **Kanon:** mieści się (F9 wzmocnione). **Ryzyko:** licznik na 64 px nieczytelny → max 3 znaki, font `hd-label`.

### W2. Rzadkość = kolor ramki + większa liczba; trzy stopnie — wpływ **średni × koszt niski**

- **Co:** Zwykły / Rzadki / Demoniczny (robocze). Zwykły i Rzadki to **ta sama karta z większą liczbą** (Hades ×1 / ×1,5 / ×2 – Analityk), Demoniczny to osobne zdanie (KEYSTONE 1 z 4 przy Scenie – P-106 §7.3). Kolor ramki z 21 tokenów (propozycja: `bone` / `grace` / `blood` + obrys `alarm`) i **dźwięk rzadkości przed odwróceniem karty**. Wagi rzadkości liczbą na ekranie draftu (`RARE 20 %`), rosnące z % Progu (P-106 §7.2).
- **Skąd:** Hades (+20/30/40/49 %), Balatro 61/64/20/5 i kolory, Peglin (rzadkość nie zmienia ceny – u nas draft nie ma ceny, więc rzadkość jest czystą nagrodą).
- **Kogo:** Projektant (jedna karta = 3 wiersze liczb), Grafik (3 ramki), Analityk (mnożnik rzadkości vs zasada 9 w `perki/00`).
- **Kanon:** mieści się. **Ryzyko:** trzy ramki + trzy kształty warunku (D269: koło / sześciokąt / kwadrat) to za dużo kodów – rekomendacja: **kolor = rzadkość, kształt gniazda = typ warunku**, kształt karty jeden.

### W3. Siatka 8 archetypów niegenerycznych i kwota ≥ 60 % puli — wpływ **wysoki × koszt średni**

Każdy archetyp podpięty pod licznik, który **już** jest w HUD albo w danych; przykłady ROBOCZE, do napisania przez Projektanta (nie są projektem):

| # | Archetyp | Wzór | Nasz licznik | Przykład (robocze, 1 zdanie) |
| --- | --- | --- | --- | --- |
| T1 | **Licznik rosnący z czynu** | Green Joker, Hologram, Flash Card | zabójstwa, Ocaleni, Trofea na Hakach, Daniny spłacone | „Każde spalone Trofeum: +2 % Krwi na stałe (teraz +0 %)” |
| T2 | **Licznik zerowany błędem** | Ride the Bus, Tarot Deck | Passa (Wyrok), Czuwanie (duszny) | „+5 % Dusz za każdą minutę bez Wyroku; Wyrok zeruje (teraz +15 %)” |
| T3 | **Próg / co N-ty** | Pen Nib, Snail, Infernal Ingot | co N. ofiara, co N. fala, co N. Danina | „Co 5. ofiara w Pokucie oddaje 0:03 piasku (3/5)” |
| T4 | **Rozpad / ładunki** | Ice Cream, Red Pepper 12×, Perishable | Daniny, fale | „+30 % Krwi z Wyroku, −5 pp z każdą Daniną (teraz +20 %)” |
| T5 | **Gniazdo z warunkiem wejścia** | Dicey EVEN/MIN, Knife's Edge < 50 % HP | piasek < 1:00, pierścienie ≥ 3 czekające, fala parzysta | „Gdy piasku < 1:00: Maszyny −25 % cyklu (świeci)” – dziś KEYSTONE Zmiana Nocna |
| T6 | **Konwersja / zmiana zasady** | Four Fingers, Oops! All 6s, Ban Stamp | Próba, Zsyp, Chór | „Próba płaci ×3, ale tylko w walucie, której masz mniej” |
| T7 | **Meta-perk** (modyfikuje inne perki / pomocników / draft) | Horseshoe, Blueprint, Chaos the Clown, Echo Shell | lewy pas, Kat / Spowiednik, draft | „Perk po prawej na pasie działa 2× (wybierasz kolejność)” – wariant ostrożny: „Kat liczy się jako 2 Haki” |
| T8 | **Guzik z ładunkiem** (aktywny) | CloverPit Red Button, Dicey CLICK, StS Lizard Tail | Danina odnawia ładunek | „GUZIK: wszystkie Maszyny kończą cykl teraz (1 ładunek, odnawia Danina)” |

Kwota: **≤ 40 % puli płaskie** (T0, z poziomami), **≥ 60 % T1–T8**, w tym ≥ 2 perki T8 i ≤ 3 perki T7 (meta jest trudna do czytania). Dla każdego perku T1–T5 obowiązuje **W1** (licznik na ikonie). Mechanik: `cond_stat_mod`, `charges`, `event_hook`, `delayed` są już w katalogu (`perki/00` §5.1, część `planned`) – nowe to `perk_state` i akcja `use_perk` (T8).

- **Kanon:** mieści się (capy, D145, F9). **Ryzyko:** pula warunkowa „martwa” na starcie życia (0 Maszyn, 0 pomocników) → pierścień 0 draftu musi mieć ≥ 9 perków bez wymagań (P-106 §7.6). Q12 („perki związane z Latami – nie w MVP”) dotyka T3/T4 liczonych w Daninach – wymaga decyzji.

### W4. Poziom II = większa liczba, poziom III = łagodniejszy warunek albo zdjęta wada — wpływ **średni × koszt niski**

- **Co:** duplikat w drafcie = poziom (P-106). Poziom II podbija liczbę (×1,5), poziom III **zmienia gniazdo** (`simplify`): próg 5 → 3, „tylko Wyrok” → „każda Maszyna”, wada −5 pp → 0. Na karcie poziom III ma inny kolor gniazda, nie inny tekst całości. Dla płaskich: III = +1 efekt drugorzędny (jak Slotbound Lv.).
- **Skąd:** Dicey `simplify` / `adduse` / `reducecountdown`; Brotato łączenie broni; krytyka Pom (tylko liczby).
- **Kogo:** Projektant (3 wiersze per perk: wartość, wartość, warunek), Mechanik (`level_effects[]`), Grafik (gniazdo w 3 stanach).
- **Kanon:** mieści się. **Ryzyko:** poziom III zbyt mocny → limit: jeden perk III na życie bez Demonicznego (Analityk).

### W5. Naklejki demona jako treść Kajdan — wpływ **wysoki × koszt średni** · **nowa decyzja (L4, `mechaniki/11` §2.6)**

- **Co:** przy progu Lat demon zamiast (albo obok) płaskich Kajdan pokazuje **3 posiadane perki gracza** i kładzie na wybranym przez gracza (1 z 3, jak dziś Kajdany) jedną z naklejek: **KŁÓDKA** („tego perku nie wymienisz ani nie podniesiesz”), **RDZA** („perk gaśnie za 3 Daniny” – licznik na ikonie), **CZYNSZ** („−0:05 piasku przy każdej Daninie, póki perk żyje” – wada zdarzeniowa, nie tempo, D145). Jawne, liczbowe, z wyborem – Drobny Druk zostaje jedynym sekretem.
- **Skąd:** Balatro Eternal / Perishable (5 rund) / Rental ($3 co rundę) – tam losowo w sklepie, u nas **wierzyciel celuje w build**.
- **Kogo:** Projektant (3 naklejki × 3 siły wg progu), Mechanik (`perk_sticker {kind, counter}`), Grafik (nakładka na ikonie pasa), Analityk (czy naklejka na kluczowym perku nie zabija runu – porównać z −25 % Krwi).
- **Kanon:** zmienia treść Kajdan (L4), nie ich progi ani liczbę; Ostatnie Kajdany bez zmian. **Ryzyko:** frustracja → zasady: naklejka nigdy na Demoniczny; gracz wybiera, który z 3 perków; RDZA zwraca perk do puli draftu (nie znika na zawsze).

### W6. Guzik z ładunkiem (1–2 perki T8 w puli) — wpływ **średni × koszt średni**

- **Co:** perk aktywny na lewym pasie z przyciskiem i 1–2 ładunkami; **Danina odnawia ładunek** (CloverPit odnawia „thunder” co termin). Kandydaci (robocze): „Dzwon” (wszystkie Maszyny kończą cykl teraz), „Zatrzask” (następna fala zatrzymana na 0:10 na pierścieniach – nie dotyka piasku), „Wymiana” (jedna ofiara z pierścienia wraca do Zsypu, następna spada natychmiast). Nigdy ładunek = piasek (D228, D145).
- **Skąd:** CloverPit Red Button, Dicey CLICK, StS Lizard Tail raz na run.
- **Kogo:** Mechanik (`use_perk` przez `GameAPI.decide()` + `available_actions`, boty też go używają), Grafik (przycisk na ikonie, ładunki jako pipsy innego koloru), Animator.
- **Kanon:** mieści się (akcje przez GameAPI, F12). **Ryzyko:** gracz zapomina o guziku → ikona pulsuje, gdy ładunek pełny i warunek sensowny („Ogranicz ruch”: ramka statyczna).

### W7. Perki sąsiedztwa na posadzce (3–4 w puli, opcjonalnie) — wpływ **średni × koszt średni/wysoki** · **nowa decyzja**

- **Co:** posadzka ma siatkę (kolumny co 160, rzędy co 180, max 15), ale `build_machine` **nie ma pola miejsca** – Maszyna trafia do pierwszej wolnej komórki (`API.md`: `cells`). Perki sąsiedztwa wymagają (a) wyboru komórki przy budowie albo (b) relacji po kolejności budowy. Jeśli (a): 3–4 perki typu „Maszyna Pokuty obok Wyroku: Ocalony z niej +10 pkt”, „Kat stojący między dwiema Maszynami obsługuje obie”, „Piec obok Maszyny Wyroku: Trofeum z niej +0:05 przy spaleniu”. Przy najechaniu na perk posadzka **rysuje linie** między parami (A11).
- **Skąd:** LBAL adjacency (i skarga o pamięć), Ballionaire (i skarga „piny nie mają znaczenia”), Balatro Blueprint. Slots & Daggers jako wzór swobodnego ustawiania jest w DECYZJE §5 (odrzucone) – ta propozycja **nie** wraca do swobodnego ustawiania, tylko do wyboru komórki na siatce.
- **Kogo:** Mechanik (`build_machine {cell}` + `FloorSystem.neighbours`), Grafik (podświetlenie komórek, linie), Projektant.
- **Kanon:** nowa decyzja (dotyka D204 układu posadzki i §5). **Ryzyko:** sprzeczne z „prostotą” 22.11 – dlatego opcja, nie rdzeń; bez (a) nie wdrażać.

### W8. Juice odsłonięcia draftu w czterech taktach — wpływ **średni × koszt niski**

- **Co:** (1) trzy karty wjeżdżają **rewersem** (rewers = kolor rzadkości już widoczny? – nie: rewers jednolity, żeby takt 3 miał sens), (2) odwracają się **kolejno** z odstępem ~0,15 s, (3) ramka rzadkości rozbłyska i gra dźwięk **zanim** pojawi się tekst, (4) wybrana karta **wlatuje** na lewy pas (nowa ikona / pips w górę), dwie odrzucone demon zgarnia ręką pod ladę. Najechanie na kartę = podgląd „po wyborze: Krew +10 % → +25 %” (jak dziś `TOTAL` w prawym panelu). Suwak tempa animacji w ustawieniach działa też na drafty i triggery (CloverPit 1.1); „Ogranicz ruch” = klatki końcowe.
- **Skąd:** Balatro paczki, Hades, CloverPit 1.1, Slotbound Class Promotion.
- **Kogo:** Animator, Grafik, Mechanik (zdarzenie `draft_offered {cards, weights}` / `draft_picked`).
- **Kanon:** mieści się (D42 animacje w sekcjach tematycznych). **Ryzyko:** pauza Klepsydry trwa dłużej – cały draft ≤ 2 s animacji + decyzja.

### W9. Perk natychmiastowy zostawia ślad — wpływ **niski × koszt niski**

- **Co:** jeśli w puli są efekty jednorazowe („+120 Krwi teraz”, „następna fala to Naznaczeni”), karta ma stempel `NATYCHMIAST`, po wyborze liczba wyskakuje przy zasobie, a Kodeks (P-106 §7.7) zapisuje „zużyte”; na lewy pas nie trafia (nie zajmuje limitu 12). Rekomendacja: ≤ 10 % puli.
- **Skąd:** Ballionaire Lunch Money (gracz nie wie, że zadziałało), CloverPit Clover Voucher „nie zajmuje miejsca”.
- **Kogo:** Grafik, Mechanik. **Kanon:** mieści się.

### W10. Rozmiar puli i limit pasa – punkt odniesienia dla Analityka — wpływ **średni × koszt niski**

- Balatro: 150 Jokerów na 5 slotów × 8 ante (~30 ofert sklepu); Peglin ~170 reliktów na ~10 skrzyń/elit; CloverPit 7 → 33 miejsc (przekładanie krytykowane); LBAL „≤ 25 symboli”; Hades II – problem czytelności HUD. U nas przy 6–9 draftach na życie (P-106: co 10 Lat / między progami Kajdan): **36–48 perków × 3 poziomy**, pierścień 0 ≥ 9 bez wymagań, pas **max 12 ikon** (P-112), potem tylko pipsy; perki T8 zawsze na górze pasa; perki T7 ≤ 3.
- **Kogo:** Analityk (A-P1–A-P8, §10), Projektant.

---

## 7. Co możemy zrobić inaczej (luki u innych, nasze przewagi)

1. **Lata jako zegar perków w obie strony.** W Balatro naklejki Perishable/Rental liczą rundy; u nas licznik perku może biec w **Daninach** (zasługa, D227/D248) – perk rośnie, gdy płacisz demonowi, i rdzewieje, gdy demon zakłada Kajdany. Nikt w gatunku nie wiąże rozpadu perku z postępem gracza ku końcowi gry.
2. **Kajdany celują w build, nie w staty** (W5). Hades ma Pact of Punishment (globalne), StS Ascension (globalne), Balatro naklejki (losowe w sklepie). Demon, który **wybiera twój perk i kładzie na nim kłódkę**, to nasz wierzyciel w jednej ikonie.
3. **Piasek jako gniazdo warunku** (T5): „gdy piasku < 1:00” to warunek, którego nie ma żadna z badanych gier (najbliżej Knife's Edge < 50 % HP). Ikona perku świeci w alarmie – gracz widzi nagrodę za ryzyko bez czytania.
4. **Dwie waluty = dwie twarze karty.** Zamiast perku „+10 % wszystkiego” karta ma lewą (Krew, teraz) i prawą (Dusze, później) stronę; poziom II podnosi jedną, poziom III drugą. Balatro ma jedną walutę, CloverPit dwie i „broken economy” – u nas podział teraz/później jest fabułą, nie błędem.
5. **Ciało jako cena Demonicznego** (pytanie, nie propozycja): Kaplica (D246/D247) sprzedaje części ciała za piasek; perk Demoniczny poza Sceną mógłby kosztować część ciała – „oddaj Oko, dostaniesz Wspomnienie demona”. Dotyka D246/D247 i P-106 §7.3 – tylko do decyzji autora.
6. **Demon jako lektor rzadkości.** Zwykły perk ma suchy tekst, Demoniczny – zdanie w głosie demona (ironia Drobnego Druku), ale liczba zawsze ta sama czcionka (`hd-label`). Odróżnia nas od suchych kart DRG/Brotato bez łamania F9.

---

## 8. Czego nie kopiować

- **Losowe naklejki i edycje w sklepie** (Balatro Rental/Perishable ~30 % przy złotej stawce; edycje 0,3–2 %) – u nas wada tylko z ręki demona, jawna, z wyborem; edycja jako loteria kosmetyczna nic nie wnosi do F9.
- **Szuflady i przekładanie amuletów** (CloverPit 7 → 33) – „juggling act” zamiast decyzji; nasz pas ma twardy limit i zero zapasu.
- **Draft po każdym zdarzeniu i pula 150+ szablonów** (LBAL co spin; CloverPit „40 wartych ze 150”).
- **Losowe staty i Prism 1 : 620 000** (Slotbound) – rzadkość ma być widoczna, nie kosmiczna.
- **Boon bez śladu** (Ballionaire Lunch Money) i **sąsiedztwo bez linii** („piny nie mają znaczenia”).
- **Relikt ze skrzyni bez wyboru** (Peglin) – jedyna losowość bez wyboru była w Kopertach, a te autor wycina; draft zawsze 1 z 3.
- **Kolejność na pasie jako cała gramatyka** (Balatro +Mult przed xMult, 640 vs 480) – fascynujące, ale dla naszej prostoty za dużo; dopuszczalny jeden perk T7 „po prawej”, nie system.
- **Dark patterns:** nie znaleziono w badanych perkach (wszystko za walutę w grze, bez presji czasu rzeczywistego); uwaga: Slots & Diapers i Scritchy Scratchy nie mają na Steamie deklaracji „bez prawdziwych pieniędzy” (CloverPit i LBAL mają) – dopisane do `hazard-oceny.md`.

---

## 9. Do decyzji autora

1. Trzy stopnie rzadkości (Zwykły / Rzadki / Demoniczny) czy dwa + Demoniczny tylko przy Scenie (W2)?
2. **Naklejki demona jako treść Kajdan** (W5) – tak / nie / tylko od 3. progu? Zmienia L4 (`mechaniki/11` §2.6).
3. Kwota ≥ 60 % perków niegenerycznych (W3) – akceptacja jako zasada w `perki/00` (zasada 11)? Czy perki liczone w Daninach łamią Q12?
4. Poziom III zmienia warunek (W4) – czy chcemy, by poziom III był „inną kartą w środku”, czy tylko większą liczbą (prostota)?
5. Guzik z ładunkiem (W6): 0 / 1 / 2 perki w puli? Czy Dźwignia Zsypu (P-112) zostaje osobno, czy staje się perkiem T8?
6. Perki sąsiedztwa (W7): wdrażać tylko z wyborem komórki przy budowie (zmiana `build_machine`) – teraz / później / nigdy?
7. Perki natychmiastowe w puli draftu (W9) – tak (≤ 10 %) czy zero (czystość: draft = tylko trwałe)?
8. Limit pasa 12 ikon i pula 36–48 × 3 poziomy (W10) – zgoda na te widełki jako cel dla Analityka?
9. Kaplica jako cena Demonicznego poza Sceną (§7.5) – pytanie otwarte, dotyka D246/D247.
10. Zrzuty od autora (żadne źródło ich nie opisuje): karta Jokera z „Currently” i etykietą rzadkości (Balatro), półka amuletów i telefon 1 z 3 (CloverPit), sklep i karta przedmiotu (Slotbound), taca reliktów (Peglin), karta sprzętu z gniazdami (Dicey Dungeons), plansza z sąsiedztwem (LBAL).

Propozycja zbiorcza: **P-114** w `DECYZJE.md` §7.

---

## 10. Dla Analityka – co zmierzyć po wdrożeniu draftu

- **A-P1** udział archetypów T0–T8 w puli (cel: T0 ≤ 40 %) i w **wyborach** graczy/botów (żaden archetyp < 10 % wyborów przy ofercie).
- **A-P2** pick-rate każdego perku ≥ 15 % przy ofercie; perki < 5 % po 200 żyć → do przepisania (CloverPit „40 ze 150”).
- **A-P3** % perków z licznikiem aktywnym ≥ 1 raz w życiu (cel ≥ 80 % T1–T5) – wykrywa perki martwe jak Lunch Money.
- **A-P4** średnia liczba ikon na pasie w 10., 20., 30. minucie (cel ≤ 12; poziomy zamiast nowych ikon).
- **A-P5** użycia guzika T8 na życie (cel ≥ 3 w ≥ 50 % żyć, które go mają).
- **A-P6** naklejki demona: wpływ na długość życia vs płaskie Kajdany (cel: podobny, ale większa wariancja wyborów; żadna naklejka > 60 % wyborów).
- **A-P7** rzadkość: wartość Rzadkiego vs Zwykłego (×1,5) nie przekracza limitu „perk poziomu 1 nie wydłuża życia > 60 %”.
- **A-P8** poziom III: udział żyć z ≥ 1 perkiem III (cel 30–60 %), nigdy > 1 bez Demonicznego.

---

## 11. Źródła

Balatro: [Jokers](https://balatrowiki.org/w/Jokers) · [Editions](https://balatrowiki.org/w/Editions) · [Card modifiers / Stickers](https://balatrowiki.org/w/Stickers) · [Activation sequence](https://balatrowiki.org/w/Activation_sequence) · [Joker](https://balatrowiki.org/w/Joker) · [Rogueliker – wywiad z LocalThunkiem](https://rogueliker.com/balatro-interview/). CloverPit: [Steam 3314790](https://store.steampowered.com/app/3314790) · [Steam – aktualności](https://steamcommunity.com/app/3314790/allnews/) · [roonby – lista amuletów](https://roonby.com/2025/09/30/cloverpit-lucky-charms-guide-how-to-get-them-all-effects-and-tier-list/) · [PowerUp – tier list](https://powerupgaming.co.uk/2025/09/30/cloverpit-tier-list-best-charms-ranked/) · [Escapist – explained](https://www.escapistmagazine.com/cloverpit-explained/) · [PCGamesN – 1.1](https://www.pcgamesn.com/cloverpit/update-1-1-patch-notes) · [bearblog – analiza projektowa](https://urflow.bearblog.dev/roguelites-cloverpit/). Luck be a Landlord: [Wikipedia](https://en.wikipedia.org/wiki/Luck_Be_a_Landlord) · [gamepretty – symbole i przedmioty](https://gamepretty.com/luck-be-a-landlord-symbol-item-guide/) · [MGW – rzadkie symbole](https://www.magicgameworld.com/?p=125789) · [Steam – dyskusja o synergiach](https://steamcommunity.com/app/1404850/discussions/0/3128289956321728971). Peglin: [Relics](https://peglin.wiki.gg/wiki/Relics) · [Encounters](https://peglin.wiki.gg/wiki/Encounters) · [Fight](https://peglin.wiki.gg/wiki/Fight) · [Pocketwatch](https://peglin.wiki.gg/wiki/Pocketwatch) · [Cursed Mask](https://peglin.wiki.gg/wiki/Cursed_Mask) · [Ring of Pain](https://peglin.wiki.gg/wiki/Ring_of_Pain) · [Mask of Joy](https://peglin.wiki.gg/wiki/Mask_of_Joy) · [Wall Chicken](https://peglin.wiki.gg/wiki/Wall_Chicken) · [asset reader v1.0.6](https://archindivide.github.io/PeglinAssetReader). Dicey Dungeons: [Wikipedia](https://en.wikipedia.org/wiki/Dicey_Dungeons) · [Steam 861540](https://store.steampowered.com/app/861540) · [referencja modderska (Dicey Wastelands)](https://itch.io/t/444008/adding-your-own-equipment-enemies-characters). Ballionaire: [Steam 2667120](https://store.steampowered.com/app/2667120) · [devlog Build #10](https://newobject.itch.io/ballionaire/devlog/628087/build-10-released) · [devlog Build #9](https://newobject.itch.io/ballionaire/devlog/625217/build-9-released) · [Steam – wątek Lunch Money](https://steamcommunity.com/app/2667120/discussions/0/715609751875010032). Slots & Diapers: [Steam 4409870](https://store.steampowered.com/app/4409870) · [itch.io](https://parodiegames.itch.io/slots-diapers) · [poradnik Perma-Skills (fanowski)](https://dq7-reimagined.pages.dev/slots-and-diapers/best-perma-skills/). Scritchy Scratchy: [Steam 3948120](https://store.steampowered.com/app/3948120) · [Kotaku](https://kotaku.com/new-hit-steam-game-lets-me-enjoy-scratch-off-lotto-tickets-without-feeling-terrible-and-i-love-it-2000682652). Scratch Off!: [Steam 4553140](https://store.steampowered.com/app/4553140). Slotbound: [wikily – Items](https://wikily.gg/slotbound/items) · [wikily – Cores](https://wikily.gg/slotbound/cores) · [wikily – Units](https://wikily.gg/slotbound/units). Sąsiedzi: [Hades – Boons](https://hades.wiki.fextralife.com/Boons) · [Brotato – Items](https://brotato.wiki.spellsandguns.com/Items) · [StS – Relics List](https://slaythespire.wiki.gg/wiki/Relics_List).

Niepotwierdzone (fragmenty wyszukiwarki albo własna obserwacja): kolory etykiet rzadkości Balatro (wnioskowane ze znaczników wiki), kolorowanie liczb w tekście Jokera, start 7 miejsc na amulety w CloverPit (jedno źródło), kolory tierów Brotato i rzadkości LBAL, liczniki na ikonach reliktów StS, układ półki amuletów CloverPit, karta przedmiotu Slotbound w grze. Blokady: tvtropes (403), cavac.at (410), diceydungeons.wiki.gg (401), progameguides/destructoid (403); `magicgameworld.com/?p=20745` to inny artykuł (kolizja id).

_Historia: 2026-11-23 – raport założony (zlecenie autora 23.11 przez Reżysera: perki w grach slotowych / deckbuilderach – wygląd, pojawianie się, niegeneryczność; Slotbound, CloverPit, LBAL, Balatro, Slots & Diapers, Scritchy Scratchy, Dicey Dungeons, Peglin + Ballionaire)._
