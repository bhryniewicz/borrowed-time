# B2 – Różne Maszyny / profile wypłat: matematyka automatów i gry z kilkoma maszynami → 6 typów Maszyn dla Bębna Zsypu

Badacz, 2026-12-15. Materiał do koncepcji roboczej „Bęben Zsypu” (`KONCEPCJA.md`, niezatwierdzona). Nie dubluję B1 (combo, §4.3 „profile jako ulepszenia linii”) ani B3 (postacie) – odsyłam numerami. Liczby z innych gier i z kasyn to punkt odniesienia; liczby „dla nas” to ilustracje do wystrojenia przez Analityka. Fakt = źródło w §9; „Wniosek:” = moja interpretacja; wyliczenia własne oznaczam „wyliczenie Badacza”. Limit sieci: 12 pobrań + 8 wyszukiwań – czego nie potwierdziłem, piszę w §8.

---

## 0. Pytanie i dlaczego jest ważne

KONCEPCJA ma jeden automat 3×3 i trzy „linie = Maszyny” (Wyrok / Pokuta / Próba). Pytanie autora: czy mogą być **różne Maszyny z różnymi profilami wypłat** i jak dwie Maszyny mają działać naraz (przelew symboli). Odpowiedź wymaga dwóch rzeczy, których w zespole jeszcze nie ma na piśmie: (1) matematyki automatów jako języka projektowego (RTP, hit frequency, zmienność, udział jackpotu, geometria wypłat), bo inaczej „profil wypłat” zostanie przymiotnikiem; (2) przeglądu, jak gry z kilkoma maszynami/planszami różnicują ryzyko i jak maszyny ze sobą rozmawiają. Z tego wychodzi 6 typów Maszyn (§4) z tablicą PAR dla każdej.

---

## 1. Matematyka automatów jako wiedza projektowa (fakty)

### 1.1 Cztery liczby z PAR sheet

PAR sheet („Paytable and Reel strips”) to projekt automatu: paski bębnów z wagą symboli, tabela wypłat, prawdopodobieństwo każdego wyniku, RTP, hit frequency, częstość bonusów, odchylenie standardowe i przedziały ufności [mmccaa; easy.vegas]. Cztery liczby, które z niego wynikają:

| Liczba | Definicja | Fakty z liczbami | Źródło |
|---|---|---|---|
| **RTP** (return to player) | Σ wypłata × prawdopodobieństwo; wkład jednej kombinacji = wypłata × P (10× przy 5 % = 0,50) | Minima prawne: Nevada 75 %, New Jersey 83 %, Queensland 85 % / 92 %, UK fruit machines 70 % (puby ~78 %). Przykład 95 %: z 1 mln $ wraca 950 tys. | Wikipedia; mmccaa |
| **Hit frequency** | odsetek spinów z jakąkolwiek wypłatą (także 1× = „push”) | Typowo: klasyczna 3-bębnowa wysokiej zmienności **8–12 %**, niskiej **15–25 %**, 5-bębnowa wideo **25–35 %**, Megaways **30–45 %**, cluster pays **20–30 %**. Przykłady easy.vegas: „Coinflipper” 12,5 %, „A/B” 27 %, „Easy Vegas” 21 %, „Bluejay Bonanza” 24 % | mmccaa (blog branżowy – rząd wielkości); easy.vegas |
| **Zmienność** | jak RTP rozkłada się między częste małe a rzadkie duże wypłaty | Dwa automaty easy.vegas o **tym samym RTP 97–99 %**: „Easy Vegas” – jackpot 1 : 9 709, **12,3 % zwrotu siedzi w jackpocie**; „Bluejay Bonanza” – jackpot 1 : 262 144, **0,8 % zwrotu w jackpocie**. Autor: żeby wypłacić duży jackpot, maszyna „szybko wysysa pieniądze między jackpotami” (małe wypłaty obcięte) | easy.vegas |
| **Udział jackpotu / struktura zwrotu** | z czego składa się RTP | Nowoczesna 5-bębnowa (cel 96 %): symbole niskie 35 %, wysokie 20 %, wildy 10 %, scattery 5 %, **free spins 25 %**, bonus 5 %; ogólnie baza 60–75 % / bonusy 25–40 %; klasyczna 3-bębnowa 95 %+ z bazy. Maks. wygrana: klasyczna 500–2 500×, wideo 5 000–250 000× | mmccaa |

Ujawniony PAR z Wikipedii: 1:1 co ~8 spinów, 5:1 co 33, 80:1 co 219, 150:1 co 6 241, 2 400:1 co 262 144 (64 wirtualne stopy). Zdanie-klucz: hipotetyczny automat „4 000× co 4 000 spinów” ma RTP 100 % i **jest nudny** [Wikipedia]. Zasady projektantów (mmccaa): projektuj od celów wstecz (RTP, HF, zmienność, max win); częste kombinacje płacą mało, drogie są rzadkie; sama tabela bazowa nie dociąga do 95 % – resztę dają bonusy; złożone gry sprawdza się symulacją (~1 mld spinów).

**Wniosek:** „profil wypłat” = cztery liczby na tabliczce, nie przymiotnik. U nas „RTP” trzeba liczyć **per waluta** (Krew/ziarno piasku, Dusze/ziarno) i może być > 100 %, bo „przewagą domu” nie jest wypłata, tylko piasek, który spada, i Danina w Latach (§5.1).

### 1.2 Geometria wypłat

| Mechanika | Co robi | Liczby | Wpływ na HF / zmienność | Źródło |
|---|---|---|---|---|
| **Linie (paylines)** | wypłata za układ na zdefiniowanej linii | klasyczne 1/3/5, wideo 9/15/25… do 100+; **liczba linii nie zmienia RTP** („RTP is the same whether you use one payline or twenty”), bo stawka rośnie z liniami | więcej linii = częstsze małe trafienia przy proporcjonalnie większej stawce → wygładzenie | easy.vegas; Wikipedia |
| **Ways to win** | symbol na ≥ 3 kolejnych bębnach od lewej, bez linii | 3×5 = 243, 4×5 = 1 024, 5×5 = 3 125 | HF w górę, pojedyncze wypłaty mniejsze | Wikipedia |
| **Megaways** | wysokość bębnów losowana co spin → zmienna liczba ways | do 117 649 = 7⁶ (6 bębnów × do 7 symboli); Dragon Born, Big Time Gaming, 2016 (wcześniej max 4 096) | HF 30–45 %, „high-risk end” wg dev.to; sama liczba ways zmienia się co spin = zmienność geometrii | lcb.org; dev.to; mmccaa |
| **Cluster pays** | skupiska stykających się symboli zamiast linii | zwykle ≥ 5 stykających się (fragmenty wyszukiwarki) | HF 20–30 %; pozycja i sąsiedztwo = decyzja | fragmenty; mmccaa |
| **Kaskady (tumble/avalanche)** | wygrane symbole znikają, nowe spadają; drabina mnożnika | Gonzo 1→2→3→5 (B1); „jeden płatny spin = kilka wygranych” | HF w górę, „częste niskie wygrane + ruch na ekranie” (dev.to); zmienność w drabinie | dev.to; B1 |
| **Scatter / pay anywhere** | płaci gdziekolwiek, zwykle ≥ 3; odpala free spins; wild go nie zastępuje | – | przenosi RTP do bonusu | Wikipedia |

### 1.3 Funkcje stanu (to, co „trzyma” między spinami)

| Funkcja | Jak działa | Liczby | Źródło |
|---|---|---|---|
| **Hold & Spin / Hold & Win** | symbole-monety blokują się, reszta bębnów kręci się ponownie; licznik respinów | Lightning Link (Aristocrat, **2015**): **6 monet** odpala, **3 respiny**, każda nowa moneta **resetuje licznik do 3**, koniec po 3 pustych; pełna siatka **15/15 = Grand**; Buffalo Link wymaga 8 | fragmenty (casinos.com, bonus.com, cdcgaming); Wikipedia („hold and re-spin”) |
| **Sticky wilds** | wild zostaje na bębnie przez określony czas (np. całą rundę bonusową) | – | fragmenty |
| **Expanding wilds / reels** | wild rozlewa się na cały bęben; bębny rosną o pozycje w trakcie spinu/bonusu | – | dev.to; fragmenty |
| **Free spins** | ≥ 3 scattery → N spinów bez stawki, retrigger; Wikipedia: „brak teoretycznego limitu” | 25 % RTP nowoczesnych slotów | Wikipedia; mmccaa |
| **Hold / nudge (UK fruit machines)** | gracz trzyma bębny przed spinem, przesuwa o 1 pole po spinie; „trzykrotne trzymanie tej samej pary na kolejnych spinach gwarantuje wygraną na większości maszyn” | – | Wikipedia (UK, Category C) |
| **Skill stop** | przycisk zatrzymujący bęben; w Mills od lat 20., w NJ wymagany jako „element kontroli gracza”; ciężarki, by bęben sam stawał > 10 s | – | Wikipedia |
| **Gamble / double-up** | podwój wygraną przy 50/50 (u nas: Próba) | – | wiedza ogólna; B1 #19 |
| **Progresywny / persistent state** | licznik zasilany częścią stawek; funkcje odpalane po spełnieniu warunku „na tej maszynie z czasem” | – | Wikipedia |
| **Stawka maksymalna** | na automatach bębnowych top jackpot **tylko przy maksymalnej liczbie monet** (zwykle 3) | – | Wikipedia |

### 1.4 Co wygląda jak projekt, a jest dark patternem (do §6)

- **Wirtualne bębny (patent Telnaesa, 1984, US 4,448,419):** 256 wirtualnych stopów → 16,8 mln pozycji; patent mówi wprost, że maszyna ma być „postrzegana jako dająca większe szanse niż daje” – prawie-trafienia z wagi symboli [Wikipedia].
- **Losses disguised as wins** (Dixon): wypłata mniejsza od stawki pokazana jak wygrana jest tak samo pobudzająca jak wygrana [Wikipedia; badanie juice 08.12].
- **Jackpot tylko przy max stawce** bez pokazania tego na tabliczce; **bonus buy** (kup bonus) = kupno rzadkości; „must hit by” = iluzja „należy się”.
- **Machine zone** (Schüll) – autoplay/turbo bez decyzji [Wikipedia].

### 1.5 Słownik: termin slotowy → nasze pojęcie

| Slot | U nas | Uwaga |
|---|---|---|
| reel strip / PAR | **worek Potępionych** – jawny, bez zwracania | nasz PAR liczy się na żywo z worka (F9) |
| RTP | **zwrot na ziarno** per waluta (Krew/ziarno, Dusze/ziarno) | house edge = piasek + Danina |
| hit frequency | **trafienia/spin** na tabliczce Maszyny | |
| volatility | **profil**: Pewna / Chwiejna / Szalona (propozycja nazw) | Astrea Safe/Balanced/Risky, DRG Clean/Balanced/Unstable |
| payline | **linia = Maszyna** (KONCEPCJA) | |
| ways / Megaways | bez linii; zmienna wysokość kolumn | kandydat na Krąg/modyfikator, nie MVP |
| cluster pays | **skupisko różnych grzechów** (Pokuta) | §4 typ 2 |
| cascade | **Lawina Zsypu** (B1 #22) | §4 typ 4 |
| hold & spin | **Kocioł** (Maszyna odbiorcza) | §4 typ 3 |
| sticky wild | **Ślub Pokutnika** (B3) | |
| expanding wild | **Niewinny rozlewa się na kolumnę** (wild Pokuty) | pomysł, nie propozycja |
| scatter | **Naznaczony płaci gdziekolwiek** | |
| free spins | **Łaska: N spinów bez piasku** | |
| gamble | **Próba** | kanon |
| progressive | **Chór** (persistent state) | kanon |
| max-coin jackpot | **Masakra tylko przy stawce ×3** | do decyzji (§7.3) |
| skill stop / hold | **zatrzymaj bęben** (KONCEPCJA), SPRĘŻYNA Zegarmistrza (B3) | |
| nudge | **Wahadło** (B3 Zegarmistrz E0) / Spowiednik-przemiana (B1 #14) | |

---

## 2. Gry z kilkoma maszynami / planszami o różnym charakterze

| Gra | Rozwiązanie | Jak różnicuje ryzyko vs stabilność, walutę, cykl | Interakcja między maszynami | Co działa / co nie | Źródło |
|---|---|---|---|---|---|
| **Rogue Reels** (Delias Games, 13.11.2026, 35,99 zł, 0 recenzji) | **3 automaty**, „każdy z własnym zestawem symboli i stylem gry”; 60+ ulepszeń, 15+ permanentnych; 6 poziomów trudności **per automat** | automat = tryb runu (jak talia w Balatro), nie dwa naraz; „Cash out while you're ahead – or keep gambling until inevitable debt. The Bank always wins” | brak (jeden automat na run) | strona nie mówi, **czym** automaty się różnią; brak recenzji → niepotwierdzone | Steam 3763080 |
| **CloverPit** | jeden automat 3×3, ale **11 wzorów** o różnej rzadkości (HOR ×1 … EYE ×8, JACKPOT ×10) i symbole 2 pkt (19,4 %) … 7 pkt (7,5 %); obok **ATM** – depozyt z **7 % odsetek co rundę**, Deadline Bonus | zmienność w jednym automacie przez wzory (częste ×1 vs rzadkie ×10); **ATM = maszyna o zerowej zmienności**, do której przelewa się nadmiar; Memory Cards zmieniają rytm (Fixation 7 rund × 1 spin, Screen Addiction 1 × 21) | slot → ATM (monety), ATM → termin (dług); 666 jako kara | działa: jedna stabilna „maszyna” obok losowej; nie działa: ukryte Luck i Pity Spins | cloverpit.wiki (Patterns, Symbols, ATM, Memory Cards – pamięć badań 14.12; B1) |
| **Balatro** | jedna „maszyna” (ręka), ale **12 układów = 12 profili**: High Card 5×1 → Pair 10×2 → Flush 35×4 → Four of a Kind 60×7 → Straight Flush 100×8 → Flush Five 160×16; poziomy per układ (Pair +15/+1, Straight +30/+3, Flush +15/+2, Flush Five +50/+3); 3 układy tajne (niemożliwe w talii 52) | gracz **wybiera profil** Planetami i Jokerami: częsty-mały (Pair, High Card) vs rzadki-duży (Four of a Kind); 15 talii = 15 maszyn (Plasma: wyrównuje Chips i Mult, Blind ×2; Erratic: losowe rangi/kolory = większa zmienność) | układ ↔ Jokery ↔ Planety; talia zmienia matematykę każdej ręki | działa: profil jest wyborem gracza i rośnie; nie działa: układy tajne odkrywane dopiero po zagraniu | balatrowiki Poker_Hands, Decks (B3) |
| **Peglin** | **orby = maszyny w kolejce**: Pebball 2/4 (płaski), Daggorb **1/7** (płaci prawie tylko na krytach – profil „scatter”), Bouldorb 2/4 pierce wszystkich (AoE, tylko naziemni), Orbelisk **0/0** + bonus za Pebballe/Bouldorby w talii (skalowanie), Matryorbshka 1/2 dzieli się (multiball = ways), Refreshircle odświeża planszę co 6 pegów do 10× (kaskada), Critiball zawsze kryt, Bramball/Infernorb/Nosforbatu – self-damage (15, +7 za użycie); relikt Dungeon Die: dmg losowane (stat−2 … stat+4) | każdy orb to inny rozkład; talia = **sekwencja maszyn**, discard = pomiń maszynę | orb ↔ orb (Orbelisk liczy inne orby), orb ↔ plansza (Refreshircle daje planszę następnemu) | działa: profil czytelny z dwóch liczb dmg/crit; nie działa: Bouldorb „anty-synergia z niemal wszystkim” (B1) | bloxodes Peglin orbs; peglin.wiki Orbs |
| **Ballionaire** | **5 plansz** (Pyramid start; Danger Wheel – obraca się, liczy się timing zrzutu; Pinball – skill shot; żyłka wędkarska; łódź z hakiem); 9 etapów, trybut rośnie do „setek tysięcy”; 5 zrzutów/rundę (pamięć badań) | plansza zmienia **geometrię**, nie tabelę wypłat; „autobonker” – po zrzucie wynik to los; plansze odblokowane po wygranej | triggery (portale cofają kulę na górę = respin; grzyby), łączenie składników | działa: nowa plansza = nowy run bez nowych liczb; nie działa: brak kontroli po zrzucie | rogueliker; fragmenty gamegrin/pcgamer |
| **Astrea** | **kości z etykietą profilu**: Safe (6 ścianek dodatnich, słabych), Balanced (3–4 dobre), Risky (2–3 dodatnie, „immense power”), Epic (bezpieczne i mocne, rzadkie, bez duplikatu), Wound Hex (od wrogów); 350+ kości, 6 Wyroczni z własnymi zestawami | zmienność jako **etykieta na przedmiocie** – gracz składa „maszynę” z kości o znanym profilu | kości ↔ Corruption/Purification | działa: profil widać przed wzięciem; (fragmenty – bez pełnej mechaniki) | fragmenty Wikipedia / PC Gamer; Steam 1755830 |
| **Slots & Daggers** | start 3 bębny; **dokupowane bębny** (win.gg), „aż nie odblokujesz więcej niż 3 slotów, runy urywają się szybko” (recenzja); symbole = broń, więcej symboli = gorsze szanse (opis Steam, pamięć 14.12); Stop meter (B1) | expanding reels jako ulepszenie; zmienność rośnie z liczbą symboli | symbol ↔ symbol (trucizna, kryty, multi-target) | nie działa: moc w mecie = martwy sklep (14.12), „łatwo zgubić, co dał spin” (noobfeed) | fragmenty (win.gg, gameshub, gamesasylum); B1 |
| **Slots & Diapers** | automat główny → **CraptoMachine** (druga waluta z „mishaps”) i **zdrapki 5 poziomów z nadmiaru biletów** (25.08.2026, po głosowaniu) | druga podpętla zasilana nadmiarem pierwszej; Double Down 25 %, Jackpot Frenzy | przelew nadmiaru do drugiej maszyny | działa: ujście nadmiaru; nie działa: „prestiż psuje się w połowie” (24 wzmianki) | pamięć badań 30.11 (dq7reimagined, vaporlens) |
| **Luck be a Landlord** | jedna plansza 4×5 = 20 pól, **pay anywhere + sąsiedztwo** (cluster/adjacency w roguelike); czynsz 12 rat; „rare chance” ukryta | profil = skład symboli (stałe małe: Cat/Milk vs rzadkie duże); ≤ 25 symboli | symbol ↔ sąsiad (Moon, Void Creature – B1) | nie działa: ukryta szansa rzadkości | pamięć 14.12; B1 |
| **Runeborn / Slotbound / Dicey Robot** | Runeborn: lock do 8 run, reszta się kręci (hold), 5 linii; Slotbound 3×3/8 linii/6 spinów; Dicey Robot: CPU 9 (+2/poziom), bust = utrata sprzętu, dokładne trafienie = jackpot | hold = sticky z wyboru; Robot = push-your-luck o dwóch progach | – | Robot: bust kasuje wszystko (za ostro – B3) | pamięć 14.12; B3 |

---

## 3. Wzorce

1. **Ten sam RTP, inny kształt.** Easy Vegas vs Bluejay Bonanza (12,3 % vs 0,8 % zwrotu w jackpocie) i Balatro (Pair vs Four of a Kind) pokazują, że profil to **gdzie siedzi zwrot**, nie ile go jest. Dwie Maszyny o tym samym „zwrocie na ziarno” mogą być skrajnie różne w odczuciu.
2. **Gatunek zna trzy sposoby „kilku maszyn”:** (a) maszyna = tryb runu (Rogue Reels, Ballionaire, talie Balatro) – nigdy dwie naraz; (b) maszyny w kolejce (orby Peglina, kości Astrei) – jedna na raz, gracz ustawia sekwencję; (c) kilka reguł wypłaty na **jednej siatce** (wzory CloverPit, układy Balatro, nasze linie = Maszyny). **Dwie maszyny naraz z przelewem między nimi** ma tylko para slot→ATM (CloverPit) i slot→CraptoMachine/zdrapki (Slots & Diapers) – zawsze **losowa → stabilna**, nigdy losowa → losowa. To luka (§5.2).
3. **Stabilna maszyna obok losowej jest warunkiem cash-outu.** CloverPit ATM 7 %/rundę, Rogue Reels „cash out while you're ahead”, S&D Stop meter – „wypłać albo graj dalej” wymaga miejsca, gdzie wygrana jest bezpieczna.
4. **Profil jako etykieta na przedmiocie** (Astrea Safe/Balanced/Risky; DRG Clean/Balanced/Unstable z badania 21.11; Peglin dmg/crit) – gracz wybiera zmienność świadomie, przed wzięciem.
5. **Funkcje stanu wydłużają cykl, nie podnoszą RTP.** Hold & Spin (6 monet, licznik 3), progresywne i persistent state tworzą „coś, co rośnie między spinami” – w roguelike'u to warunek, by run trwał 30–40 min bez monotonii spinu (badanie dynamiki 27.11).
6. **Bonus niesie 25–40 % zwrotu** w nowoczesnych slotach – czyli jedna trzecia radości jest w zdarzeniu, nie w zwykłym spinie. Dla nas: Lawina/Kocioł/Grand muszą nieść podobny udział, inaczej gracz czuje tylko „młyn”.
7. **Liczby ways/linii nie zmieniają RTP w kasynie, bo stawka rośnie** – u nas stawka jest za spin, więc każda dokupiona linia to **czysty wzrost zwrotu** (Analityk musi to liczyć: przy równym worku 7 grzechów jedna linia Wyroku = 2 pkt HF).

---

## 4. Dla naszej gry: 6 typów Maszyn, zasada „2 naraz” i przelew

### 4.0 Zasada ogólna (propozycja)

Dwa rodzaje Maszyn: **bębnowe** (czytają siatkę 3×3 Zsypu: Szubienica, Koło Pokuty, Lawina) i **odbiorcze** (nie mają bębnów; zasila je to, co z siatki spłynie: Kocioł, Koło Próby, Skarbonka/Chór). W Piwnicy stoją **2 naraz: 1 bębnowa + 1 odbiorcza** (MVP); później 2 bębnowe na tej samej siatce (= dzisiejsze „linie = Maszyny”, walczące o pola, B1 §3d). **Przelew** = po wypłacie Maszyny bębnowej symbole, które nie weszły w wypłatę, spływają według jawnej reguły odbiorczej (Kocioł bierze swoją „dietę”, Skarbonka Ocalonych, Koło Próby bierze wypłatę, nie symbole). Każdy Potępiony przechodzi przez siatkę raz, przez odbiorczą raz, potem wraca do worka albo opuszcza go (Hak/Piec/Chór) – liczba na worku zmienia się jawnie.

Każda Maszyna ma **tabliczkę PAR** z czterema liczbami liczonymi na żywo z worka: trafienia/spin, średnia wypłata/ziarno przy stawce ×1, maks., udział top 1 % wyników w zwrocie („ile siedzi w jackpocie”). Etykieta profilu: **Pewna / Chwiejna / Szalona** (nazwy do SLOWNIK – Kustosz).

Wszystkie liczby niżej: wyliczenie Badacza dla **równego worka 7 grzechów, 3×3, przybliżenie ze zwracaniem** – gra liczy dokładnie z worka bez zwracania; Analityk stroi.

### 4.1 Typ 1 – SZUBIENICA (Wyrok; „klasyczna 3-bębnowa z liniami”)

- **Układ:** siatka 3×3, 3 rzędy na start, dokupowane przekątne i kolumny (do 8 linii).
- **Reguła:** 3 te same grzechy na linii → Krew (wartość grzechu × stawka); 2 linie tego samego grzechu ×2 (B1 #2); Oko Demona ×8 (B1 #4); Masakra 9/9 ×10 + Trofeum (B1 #3).
- **Profil: Szalona.** 1 linia = 1/49 = **2,0 %**; 3 rzędy ≈ 6 %; 5 linii ≈ 10 %; 8 linii ≈ **15 %** (= klasyczny slot wysokiej zmienności 8–12 %). Koncentracja worka to dźwignia: jeden grzech 40 % → 1 linia 7 %, 8 linii ≈ 44 %; 50 % → 13 % / ≈ 67 %. Masakra: równy worek 1 : 5,8 mln (praktycznie nie), przy 55 % jednego grzechu 0,46 %, przy 80 % 13 % – jackpot Rzeźni (B1 archetyp A), jak EYE w CloverPit osiągalne tylko buildem. Oko Demona: równy 1 : 4 400, maks. ≈ 0,2 % przy 5/9. Udział jackpotu w zwrocie na start ≈ 0 %, w buildzie monokultury > 30 %.
- **Waluta:** Krew („teraz”).
- **Decyzja:** stawka ×1/×2/×3 przed spinem; zatrzymaj bęben za piasek po spinie; które linie dokupić.
- **Z drugą Maszyną:** symbole spoza linii spływają do odbiorczej; Trofea na Haki (+% Krwi) albo Piec (piasek).
- **Wpływ 5 × koszt 1** (to rdzeń z KONCEPCJI; nowe są tylko liczby na tabliczce). Mieści się w MVP.

### 4.2 Typ 2 – KOŁO POKUTY (Pokuta; „pay anywhere / cluster”)

- **Układ:** ta sama siatka, **bez linii** – liczy się cała plansza.
- **Reguła:** wypłata za **różnorodność**: 6 z 7 grzechów na 9 polach = 1 Dusza, 7 z 7 = 4 Dusze + Łaska („Pełna spowiedź”, B1 #6); Niewinny = wild (B1 #7). Powód zmiany wobec KONCEPCJI („3 różne na linii”): przy równym worku 3 różne na jednej linii to **61 %** – za często na cokolwiek poza 1 Duszą, a przy trzech rzędach wypłata byłaby niemal pewna.
- **Profil: Pewna.** 7 różnych = **5,8 %**, dokładnie 6 = **33 %**, 5 = 43 %, ≤ 4 = 18 %; HF przy progu 6 = **39 %** (= cluster/Megaways 20–45 %), małe wypłaty, cap ×3; udział jackpotu niski. Spada szybko, gdy worek się koncentruje – Koło Pokuty i Szubienica **walczą o ten sam worek** (B1 §3d), to jest napięcie Rzeźnia vs Spowiedź.
- **Waluta:** Dusze („później”).
- **Decyzja:** Ułaskaw (usuń powtórkę za Dusze, żeby domknąć 7/7); jaki worek budować.
- **Z drugą Maszyną:** Ocaleni (symbole, które „spowiadały” w 7/7) idą do Chóru/Skarbonki; powtórki spływają do Kotła.
- **Wpływ 4 × koszt 2** (liczenie „ile różnych na 9 polach” to jedna funkcja; UI: licznik 5/7 nad bębnem). Mieści się w MVP; zmienia zapis KONCEPCJI – decyzja (§7.5).

### 4.3 Typ 3 – KOCIOŁ (odbiorcza; „hold & spin”)

- **Układ:** 9 pól obok siatki, bez bębnów; licznik 3 (Lightning Link: 6 monet / 3 respiny / reset).
- **Reguła:** gracz ustawia **dietę** (jeden grzech). Po każdym spinie do 2 symbole diety, które nie weszły w wypłatę Maszyny bębnowej, **przelewają się** do Kotła i przyklejają (sticky); każdy nowy symbol resetuje licznik do 3; licznik spada o 1 co spin bez dostawy; **0 → auto-wypłata** sumy (Dusze = liczba symboli × wartość) i opróżnienie; **9/9 = Grand**: ×10 + Łaska (lub Trofeum). Symbole w Kotle **nie wracają do worka** do wypłaty – worek chudnie jawnie, więc trafienia Szubienicy zmieniają się w trakcie (interakcja widoczna liczbą).
- **Profil: Chwiejna, długi cykl.** Dieta = 1/7 worka: dostawa ≥ 1 w 75 % spinów, urwanie (3 puste) 1,6 % – pewna, mała; dieta = 1/14: dostawa 49 %, urwanie **13,5 %**; dieta = 1/21: dostawa 36 %, urwanie 27 % – rzadka dieta = realny Grand, ale licznik urywa się co czwarty cykl. Cykl 6–12 spinów (1–2 rundy). Udział Grandu w zwrocie ≈ 20–35 % (cel: jak bonus w slocie wideo).
- **Waluta:** Dusze (dieta grzechu) albo Krew, gdy dietą jest Naznaczony/Szczególny – do decyzji.
- **Decyzja:** dieta (pewna vs rzadka), **WYPŁAĆ teraz** (cash-out, jak Rogue Reels/Stop meter) vs czekać na Grand, **+1 do licznika za piasek** (kupujesz czas dosłownie).
- **Z drugą Maszyną:** to jest „przelew symboli” z briefu; Kocioł żyje z pudeł Szubienicy – pusty spin na siatce nie jest pusty (bez LDW: siatka pokazuje 0, Kocioł osobno „+2”).
- **Wpływ 5 × koszt 3** (nowy stan: 9 pól + licznik + reguła przelewu; Grafik: panel Kotła; Animator: wpadanie symboli). Nowa decyzja autora.

### 4.4 Typ 4 – LAWINA ZSYPU (Wyrok; „kaskada”)

- **Układ:** siatka 3×3; po wypłacie linii jej symbole spadają w Zsyp (z worka na dobre), z góry dosypuje się z worka; drabina ×1 → ×2 → ×3 (cap).
- **Reguła:** jak Szubienica, ale wielokrotnie w jednym spinie (B1 #22).
- **Profil: Szalona, „spin = łańcuch”.** Równy worek: łańcuch 2 ≈ 1,5 %, 3 ≈ 0,15 %; przy koncentracji 50 % łańcuchy stają się częste (rzędu 20–40 % – szacunek, do symulacji). Udział drabiny w zwrocie rośnie z buildem od ~5 % do > 40 % – to „bonus 25–40 %” slotów wideo, ale sterowany workiem, nie scatterem. Każda kaskada zjada worek → Szubienica/Pokuta potem mają inne szanse (jawnie).
- **Waluta:** Krew; symbole, które spadły, mogą iść do Pieca (piasek) – Lawina jako jedyna Maszyna „płaci czasem”.
- **Decyzja:** **zatrzymaj Lawinę** (zgarnij ×2, nie ryzykuj dosypu, który może zjeść worek) vs puść dalej; czy Piec, czy Hak.
- **Z drugą Maszyną:** spadłe symbole = dostawa do Kotła ×2 (synergia Lawina+Kocioł = najszybszy Grand, najszybsze chudnięcie worka).
- **Wpływ 4 × koszt 4** (nowa mechanika + animacja spadania; B1 #22 proponował to samo jako pytanie). Nowa decyzja; alternatywa: Lawina jako Schemat/ulepszenie Szubienicy (tier Potępiony).

### 4.5 Typ 5 – KOŁO PRÓBY (odbiorcza; „gamble / double-up”)

- **Układ:** bez bębnów; jedno wejście (wypłata innej Maszyny) i drabina ×2 → ×4 → ×8.
- **Reguła:** 50 % ± pomocnik/kryształ/Karty, cap 95 % (kanon F9); przegrana = strata wygranej i stawki w piasku (KONCEPCJA); krok 3 z haczykiem demona (przegrana = +Lata) – jawnie.
- **Profil: Szalona, cykl 1.** HF 50 % na krok, zwrot 1,0 przy 50/50 (jedyna Maszyna o „RTP 100 %” – demon nie ma edge'u w liczbach); 3 kroki = 12,5 % na ×8. Przy drabinie 50/40/30 (B3 Hazardzista) zwrot 3 kroków = 0,48 – ujemny, więc jawna liczba musi to pokazać.
- **Waluta:** ×2 jednej z walut (kanon).
- **Decyzja:** wejść / ile kroków / kiedy wysiąść (B1 #19).
- **Z drugą Maszyną:** przelew **wypłaty**, nie symboli; Hazardzista ma to jako regułę postaci (B3).
- **Wpływ 4 × koszt 1** (już w kanonie jako Próba). Mieści się w MVP.

### 4.6 Typ 6 – SKARBONKA DEMONA / CHÓR (odbiorcza; „ATM 7 %”)

- **Układ:** bez bębnów; licznik Ocalonych.
- **Reguła:** Ocaleni i nadwyżka Dusz odłożone tu rosną **+7 % co rundę** (CloverPit ATM) albo dają +1 Duszę/spin na 3 Ocalonych (B1 #10); wypłata na żądanie; **Danina bierze najpierw stąd** (demon widzi skarbonkę) – i tu zakładane są Kajdany, gdy jest pusta.
- **Profil: Pewna, zmienność 0.** HF 100 %, zwrot 1,07/rundę, cykl = runda; zero jackpotu. To Maszyna, która robi z „wypłać albo graj dalej” decyzję: Kocioł/Lawina/Próba mają sens tylko, jeśli jest dokąd odłożyć.
- **Waluta:** Dusze → Dusze (albo → kryształ w Alembiku).
- **Decyzja:** ile odłożyć vs grać; kiedy wypłacić przed Rundą Demona.
- **Z drugą Maszyną:** jedyny odbiorca Ocalonych z Koła Pokuty; cel przelewu nadmiaru (S&Diapers – ujście nadmiaru z capem, D228).
- **Wpływ 3 × koszt 1** (Chór i Alembik są w kanonie; nowe to „odsetki” i widoczność na tabliczce). Mieści się w MVP; liczba 7 % → Analityk.

### 4.7 Tablica PAR – porównanie (równy worek, orientacyjnie)

| Maszyna | Rodzaj | Trafienia/spin | Udział jackpotu w zwrocie | Cykl | Waluta | Profil | W × K |
|---|---|---|---|---|---|---|---|
| Szubienica | bębnowa | 6–15 % (→ 67 % w buildzie) | 0 → > 30 % | 1 spin | Krew | Szalona | 5 × 1 |
| Koło Pokuty | bębnowa | 39 % (→ spada w buildzie) | < 10 % | 1 spin | Dusze | Pewna | 4 × 2 |
| Kocioł | odbiorcza | dostawa 36–75 % | 20–35 % (Grand) | 6–12 spinów | Dusze | Chwiejna | 5 × 3 |
| Lawina | bębnowa | jak Szubienica + łańcuchy 0,15–40 % | 5 → > 40 % | 1 spin (łańcuch) | Krew + piasek | Szalona | 4 × 4 |
| Koło Próby | odbiorcza | 50 %/krok | 12,5 % na ×8 | 1 | ×2 waluty | Szalona | 4 × 1 |
| Skarbonka/Chór | odbiorcza | 100 % | 0 | runda | Dusze | Pewna | 3 × 1 |

**Pary (2 naraz) i ich „profil zespołu”:**
- **Szubienica + Kocioł** – para startowa: wysoka zmienność na siatce, akumulator obok; „pusty spin” prawie nie istnieje. Rekomendacja na życie 1.
- **Szubienica + Skarbonka** – najspokojniejsza (Krew teraz, Dusze rosną); dla Pokutnika/Spowiedzi.
- **Koło Pokuty + Kocioł** – „Spowiedź”: dwie Maszyny na Dusze, worek szeroki; walczy z Rzeźnią o worek.
- **Lawina + Kocioł** – „Szalona × Chwiejna”: najszybszy Grand i najszybciej chudnący worek – para dla aktu 3 / Kręgów.
- **Dowolna + Koło Próby** – para Hazardzisty; Koło Próby nie ma własnego wejścia, więc bez bębnowej nie istnieje.

**Metryki dla Analityka** (per Maszyna i per para): trafienia/spin, średnia i p95 wypłaty na ziarno, udział top 1 % wyników w zwrocie, cykl do wypłaty, **odsetek martwych spinów** (nic na siatce i nic w przelewie – cel orientacyjny ≤ 30 %; sloty mają 55–75 % i mogą sobie na to pozwolić, runda 6 spinów nie może), odsetek przelewu. Cel D7/H4 bez zmian.

---

## 5. Co możemy zrobić inaczej (luki gatunku)

1. **PAR sheet na żywo z worka.** Kasyno ukrywa PAR (patent Telnaesa ma to w treści), CloverPit ukrywa Luck i Pity, LBAL „rare chance”. Nasz worek bez zwracania pozwala **pokazać cztery liczby PAR na tabliczce każdej Maszyny i zmieniać je co spin** (Kocioł zabiera symbole → Szubienica ma inne szanse – widać). Żadna gra z §2 tego nie robi. To „demon oszukuje w słowach, nigdy w liczbach” zrobione mechaniką, nie tylko zasadą.
2. **Losowa → losowa z przelewem.** Gatunek łączy tylko losową ze stabilną (ATM, zdrapki). Szubienica → Kocioł, Lawina → Kocioł to dwie losowe Maszyny, które rozmawiają symbolami, i to w sposób, który zmienia szanse obu (worek). Decyzja „dieta Kotła” to wybór profilu drugiej Maszyny w locie.
3. **„RTP” per waluta i edge w czasie.** W kasynie RTP < 100 % jest całym modelem; u nas Maszyny mogą mieć zwrot > 100 % w Krwi/Duszach, a dom (demon) bierze **piasek** (każdy spin to czas) i **Lata** (Danina). To pozwala zrobić Koło Próby z uczciwym 50/50 (edge 0) – rzecz nie do pomyślenia w slocie – i przenieść „przewagę domu” tam, gdzie jest fabuła: wierzyciel. Haczyk demona wchodzi tylko na krok 3 drabiny i do Maszyn Demonicznych (tier z badania 14.12), zawsze liczbą.
4. **Licznik Kotła kupowany piaskiem.** W Hold & Spin respiny są darmowe (ukryte w wadze symboli). U nas „+1 do licznika” kosztuje ziarna – gracz dosłownie kupuje czas, żeby dług Kotła się nie urwał; Zegarmistrz ma to taniej (B3).
5. **Profil jako etykieta Schematu.** Astrea i DRG etykietują przedmioty; my etykietujemy **Maszyny i ulepszenia linii** (B1 §4.3 Ostry/Tępy) tym samym trio Pewna/Chwiejna/Szalona i trzema kształtami płytek (badanie 21.11: koło/sześciokąt/kwadrat) – jedna konwencja wizualna na Stole kreślarskim, w Ladzie i na tabliczce.
6. **Jackpot „max coin” jawny.** Slot ukrywa, że top wygrana wymaga 3 monet; my możemy napisać na tabliczce „Masakra: tylko przy ×3” – ta sama dźwignia (zachęta do stawki), bez oszustwa. Do decyzji (§7.3).

---

## 6. Czego nie kopiować

- **Wagi symboli robiące prawie-trafienia** (Telnaes: „perceived as offering greater chances”) – u nas bębny stają po kolei, ale szanse są z worka, a nie z wagi „pod oko”.
- **LDW** – wypłata Kotła/przelew pokazywana jako „wygrana” spinu; siatka ma pokazać 0, przelew osobno.
- **Bonus buy** („kup Grand”), **must hit by**, **free spins bez limitu** (Wikipedia: „no theoretical limit”) – cap na retriggerach i Łaskach.
- **Pity i gwarancje po seriach** – UK „3 holdy = pewna wygrana”, CloverPit Pity Spins; licznik Kotła liczy czas (spiny), nie pecha – to jest OK; „po 4 pudłach łatwiej” – nie.
- **Machine zone** – autoplay/turbo bez decyzji; nasza runda to 6 spinów z ≥ 4 decyzjami/min.
- **Zatłoczenie** – 2 Maszyny naraz to maks.; trzecia (Lawina + Pokuta + Kocioł) = Slots & Daggers „nie wiadomo, co dał spin”.
- **Maszyna jako tryb runu bez różnicy mechanicznej** (Rogue Reels: trzy automaty, strona nie mówi czym się różnią; Ballionaire: plansza = geometria) – różnica ma być w tabeli wypłat i w przelewie, nie w skórce.

---

## 7. Do decyzji autora

1. **2 Maszyny naraz w MVP** (1 bębnowa + 1 odbiorcza, pierścienie → 2 sloty), czy 1 bębnowa + Zaplecze jako odbiorcze bez osobnej Maszyny? Rekomendacja: 2 naraz, para startowa Szubienica + Kocioł.
2. **Przelew symboli (Kocioł) czy przelew wypłaty (Koło Próby)?** Rekomendacja: oba, ale symbole odbiera tylko Kocioł (jedna reguła do nauczenia); Skarbonka odbiera Ocalonych.
3. **Masakra/Grand tylko przy stawce ×3** – jawnie na tabliczce (dźwignia slotowa bez oszustwa) czy przy każdej stawce?
4. **Nazwy profili** Pewna / Chwiejna / Szalona + tabliczka PAR z 4 liczbami – Kustosz do SLOWNIK, Grafik do komponentu; czy tabliczka ma być zawsze widoczna, czy po najechaniu?
5. **Pokuta = różnorodność planszy (6/7 z 9), nie „3 różne na linii”** (61 % przy równym worku) – zmiana zapisu KONCEPCJI; liczby → Analityk.
6. **Lawina:** Maszyna (typ 4) czy Schemat/ulepszenie Szubienicy (B1 #22)? Rekomendacja: Schemat tier Potępiony – mniej do nauczenia w życiu 1.
7. **Skarbonka 7 %/rundę** – czy odsetki od Dusz mieszczą się w „Dusze = później” (kanon), czy zostaje tylko Chór +1/spin na 3 Ocalonych (B1 #10)?
8. **Maszyna Demoniczna** (od demona, z haczykiem: zwrot wyższy, ale co N-ty spin symbol Demona = +Lata, N jawne) – jako 7. typ dostępny tylko z Lady/Kajdan (B1 #16)?

---

## 8. Niepotwierdzone i prośby o zrzuty

- **Rogue Reels** – czym różnią się 3 automaty (strona milczy, 0 recenzji); jeśli autor ma dostęp: zrzut ekranu wyboru automatu i tabeli wypłat.
- **Slots & Daggers** – zakup 4./5. bębna i jak zmienia szanse (tylko fragmenty recenzji) – zrzut sklepu.
- **CloverPit ATM** – ekran depozytu/odsetek (liczby z wiki, bez obrazu).
- **Lightning Link** – ekran Hold & Spin z licznikiem 3 (żeby Animator zobaczył rytm resetu).
- **Megaways** – minimum 2 symbole na bęben (niezweryfikowane; 7 maks. potwierdzone, 117 649 = 7⁶).
- **Cluster pays ≥ 5** i **sticky wilds** – tylko fragmenty wyszukiwarki.
- **Astrea** Epic / Wound Hex – fragmenty Wikipedii i PC Gamera, bez wiki mechaniki.
- **Tabela hit frequency per typ** (8–12 % … 30–45 %) – blog branżowy bez autora; traktować jako rząd wielkości, nie normę.
- **Peglin** – strona wiki `Orbs` to tylko kategorie; liczby z bloxodes (117 orbów); PeglinAssetReader zwraca relikty, nie orby.
- Wyliczenia w §4 – przybliżenie ze zwracaniem dla równego worka; gra liczy hipergeometrycznie z rzeczywistego worka.

---

## 9. Źródła

- easy.vegas – PAR sheets (dwa automaty o tym samym RTP, 12,3 % vs 0,8 % w jackpocie; „RTP is the same whether you use one payline or twenty”): https://www.easy.vegas/games/slots/par-sheets
- Wikipedia – Slot machine (RTP i minima prawne, PAR 1:1 co 8 … 2 400:1 co 262 144, Telnaes US 4,448,419, LDW/Dixon, hold/nudge UK, skill stop, ways 243/1 024/3 125, max-coin jackpot): https://en.wikipedia.org/wiki/Slot_machine
- „Slot Math Models 101” (blog branżowy; definicje, tabela HF, struktura zwrotu 35/20/10/5/25/5, baza 60–75 %, max win): https://mmccaa-site.pages.dev/blog/slot-math-model-par-sheet-en
- dev.to – Popular slot game features explained (Megaways „up to 117,649”, kaskady, Hold and Win, expanding wilds): https://dev.to/nblogs/popular-slot-game-features-explained-4h62
- Hold & Spin / Lightning Link 2015, 6 monet, 3 respiny, reset, 15/15 Grand, Buffalo Link 8 (fragmenty): https://www.casinos.com/guides/lightning-link-guide ; https://www.bonus.com/slots/reviews/lightning-link ; https://cdcgaming.com/frank-floor-talk-hold-spin-repeat/
- Megaways / Dragon Born 2016, 117 649, wcześniej 4 096 (fragmenty): https://lcb.org/news/9722-big-time-gamings-dragon-born-launches-at-leovegas ; https://igamingbusiness.com/?p=119699
- Harrigan & Dixon 2009 (PAR sheets z Ontario, JGI 23 – tylko z wyszukiwarki, nie pobrane): https://www.easy.vegas/games/slots/par-sheets (odsyłacz), https://www.scribd.com/document/499007820/Par-Sheets-Slots
- Rogue Reels – Steam 3763080: https://store.steampowered.com/app/3763080
- Balatro – Poker Hands: https://balatrowiki.org/w/Poker_Hands ; Decks (B3)
- Peglin – orby (bloxodes): https://bloxodes.com/wiki/peglin/orbs ; kategorie: https://peglin.wiki.gg/wiki/Orbs
- Ballionaire – rogueliker EA review: https://rogueliker.com/ballionaire-early-access-review/ ; fragmenty: https://gamegrin.com/reviews/ballionaire-review , https://www.pcgamer.com/games/roguelike/ballionaire-review
- Astrea – fragmenty: https://en.wikipedia.org/wiki/Astrea:_Six-Sided_Oracles , https://www.pcgamer.com/astrea-six-sided-oracles-review , https://store.steampowered.com/app/1755830
- Slots & Daggers – fragmenty: https://win.gg/guide-mechanics-slots-daggers-slot/ , https://www.gameshub.com/news/reviews/slots-daggers-review-2837009/ , https://www.gamesasylum.com/2026/05/22/slots-daggers-review/ , https://noobfeed.com/reviews/slots-and-daggers-review
- Z pamięci wcześniejszych badań (14.12 slot-rdzeń/sklep; 30.11 S&D mid game; 21.11 drzewko w runie): cloverpit.wiki.gg (ATM, Patterns, Symbols, Slot_Machine, Memory_Cards), dq7reimagined.com (Slots & Diapers), deeprockgalactic.wiki.gg/wiki/Overclocks, Steam 3073990 (Runeborn), wikily.gg/slotbound, steamah (Dicey), gamepretty (LBAL).
- B1 (`slot/B1_combo.md`): #2, #3, #4, #6, #7, #10, #19, #22, §3d, §4.3; B3 (`slot/B3_postacie.md`): Pokutnik Ślub, Zegarmistrz Sprężyna/Wahadło, Hazardzista PODWÓJ.
