# Drzewko w runie: perki konkretne zamiast „+X% wszystkiego” – wzorce z innych gier i katalog pomysłów dla drzewka Maszyny

Badacz · 2026-11-21 · zlecenie autora (21.11, przez Reżysera): „perki drzewka w runie są zbyt generyczne, drzewo ma zły wygląd i się nie nadaje”. Kontekst kanonu: `../../perki/02_drzewko_maszyny.md` (70 zębatek DRIVE/SPRING/HOOK/FLOOR, D3), D240 (perki specjalne), D241 (środek wymaga obu boków), D255 (ceny w Krwi/Duszach), Q-319 („przebudowa drzewka jako całości – przy kolejnych iteracjach”). Pomiary Analityka: P-102/P-103 (`../../DECYZJE.md`) – drzewko „duszne” (HOOK+FLOOR, Okup) daje 25 z 40 wygranych, duszny 0 wygranych, 50/50 dominuje.

Odbiorcy: autor (decyzje §7–§9), **Projektant perków** (katalog §5 – to on zbiera i wpisuje; raport nie dopisuje do DECYZJE/KOLEJKA), Mechanik (nowe staty/efekty oznaczone **[N]**), Grafik (§6 układ), Analityk (§8 kryteria). Liczby w propozycjach są **ROBOCZE** – punkt wyjścia do symulacji, nie wartości do danych.

---

## 1. Pytanie i dlaczego jest ważne

Drzewko Maszyny to jedyna warstwa ulepszeń **w życiu** (Blizny są między życiami, Schematy mówią *co* budować, Lada sprzedaje jednorazowe rzeczy). Jeśli jest generyczne, gracz nie ma w życiu żadnej decyzji budującej *styl* – a style (krwawy / duszny / 50/50) to oś całego balansu po P-099. Trzy pytania autora:

1. **Wzorce perków zmieniających zachowanie** (warunki, progi, synergie, keystone z kosztem) – §3–§4.
2. **Podział na gałęzie tematyczne i czytelny układ drzewa** – §6.
3. **Jak odróżnić podobne perki** (np. 3 × „szybkość Maszyny”) – §4 wzorzec W1 i §5 obszar D.

### 1.1 Diagnoza obecnego drzewka (fakty z `perki/02` §2–§4)

| Objaw | Fakt | Skutek dla gracza |
| --- | --- | --- |
| **Tor = jedna statystyka powtórzona 4–7 razy** | 13 torów; OIL CAN I–VI (−2/−2/−3/−4/−4/−5%), KEEN EDGE I–VI, WEIGHT I–VII, HALO I–IV… | zakup = „kolejne +3%”; nazwa z numerem rzymskim mówi wprost, że nic nowego się nie dzieje |
| **Pojedynczy węzeł nieodczuwalny** | wartości 2–6% (zasada 9 `perki/00`: mnożniki blisko 1) | gracz nie widzi różnicy po zakupie – brak feedbacku; dopiero suma toru (−28%) coś znaczy |
| **Specjalnych jest 23/70, ale rozsiane** | po D240: UCZEŃ, DZWONEK, ZERWANE KOŁO, UKRADZIONA GODZINA, NOWE STANOWISKO, PIERWSZY ODLEW, KRWAWA DZIESIĘCINA, ŻYŁA ZWROTU, MARTWY CIĘŻAR, ZEGAR WISIELCA, SZEROKA/CZERWONA/BLADA LAMPA, DODATKOWY HAK, DODATKOWA ŁAWA, WIESZAK, HYMN CHÓRU, KOWADŁO, PRASA, 4 KEYSTONE, ŁAŃCUCH OKUPU | dobre węzły istnieją, ale są „rodzynkami” w torach o innej nazwie (ZEGAR WISIELCA w torze RARE %, UCZEŃ w torze HELPER SPEED) – gałąź nie ma tematu, który dałoby się przewidzieć |
| **Gałęzie nazwane od części napędu, nie od tego, co robią** | DRIVE / SPRING / HOOK / FLOOR; w środku pomocnicy + tempo + DOUBLE; budowa + Krew + Próba; rzadcy + fale + Dusze; Trofea + Ocaleni + Alembik | gracz nie wie, gdzie szukać „perków pomocników” |
| **Plansza 960×700 ×3 = 2880×2100 px** | przewijanie, zoom ×2/×3, minimapa, 70 płytek 32 px z ikoną 16×16 i plakietką 144 px | nie widać całości na raz; „drzewo źle wygląda” = sieć bez hierarchii treści (ranga tylko kolorem ramki) |
| **Lista sum 30+ statów** | `THIS LIFE · TOTALS` wypycha `BACK TO THE CELLAR` poza 1080 px (`grafika/ekrany/upgrade_tree.md`, „Otwarte”) | panel nie mieści się |
| **Ujemny EV / brak zwrotu** | Q-192: 68/70 węzłów skracało życie (w cenie piasku); po D255 ceny w walutach, ale treść ta sama | drzewko nie buduje stylu, tylko „wydaje nadwyżkę” |

Wniosek: problem nie leży w liczbach, tylko w **jednostce projektowej** – tor-stat zamiast węzła-pomysłu. Inne gry, które gracze chwalą za build, prawie nigdy nie powtarzają jednej liczby 6 razy pod rząd.

---

## 2. Porównanie: jak robią to inne gry

| Gra | Rozwiązanie w runie | Co działa | Co nie działa | Źródło |
| --- | --- | --- | --- | --- |
| **Slay the Spire** (relikty) | Boss relics: **ta sama korzyść (+1 Energii) z 10 różnymi wadami** (Coffee Dripper: bez odpoczynku; Sozu: bez mikstur; Ectoplasm: bez złota; Velvet Choker: ≤ 6 kart/turę; Busted Crown: −2 karty w nagrodach; Runic Dome: nie widzisz intencji; Philosopher's Stone: wrogowie +1 Siły; Cursed Key: Klątwa za skrzynię). Relikty z licznikiem: Pen Nib „każdy 10. Atak ×2”, Nunchaku „co 10 Ataków +1 Energii”, Letter Opener „3 Umiejętności w turze → 5 dmg wszystkim”, Happy Flower „co 3 tury +1 Energii”, Pocketwatch „≤ 3 karty w turze → +3 karty następnej” | gracz wybiera **którą wadę zniesie jego build**, nie „czy chce +1 Energii”; liczniki dają rytm i cel na turę | – | [Relics List](https://slaythespire.wiki.gg/wiki/Relics_List) |
| **Balatro** (vouchery) | 16 par: bazowy ($10) → ulepszony odblokowany **warunkiem w metagrze** (Hone: edycje ×2 → Glow Up ×4 po 5 Jokerach z edycją; Reroll Surplus → Glut po 100 rerollach; Seed Money: limit odsetek $5 → $10 → Money Tree $20); vouchery zmieniają **zasady sklepu/rundy**, nie wynik ręki (Magic Trick: karty do kupienia w sklepie; Hieroglyph: −1 Ante, −1 ręka) | para „to samo, ale więcej + coś nowego” jest czytelna; voucher = decyzja strukturalna | ulepszone były za drogie ($20 → $10, patch 1.0.0h) | [Vouchers](https://balatrowiki.org/w/Vouchers) |
| **Balatro** (Jokery) | wzorce czasowe: **licznik zerowany błędem** (Ride the Bus: +1 Mult za każdą rękę bez figury; Green Joker: +1 za rękę, −1 za discard; Obelisk ×0,2 za rękę bez najczęstszego układu), **rozpad** (Ice Cream +100 Chips, −5 za rękę; Popcorn +20 Mult, −4 za rundę; Ramen ×2, −0,01 za discard), **samozniszczenie** (Gros Michel 1/6 na koniec rundy), **jawna wada** (Madness: ×0,5 Mult, ale niszczy losowego Jokera; Vampire: zjada ulepszenia kart; Credit Card: dług do −$20), **zmiana reguł** (Four Fingers: Flush/Straight z 4 kart; Shortcut; Pareidolia) | każdy Joker ma **jedno zdanie i jedno „ale”**; liczniki pokazane na karcie | – | [Jokers](https://balatrowiki.org/w/Jokers) |
| **Brotato** (przedmioty, klasy broni) | przedmioty z warunkiem i wadą: Blood Donation „+40 Zbiorów, ale 1 dmg/s”; Sad Tomato „+8 regen, start fali −50% HP”; Esty's Couch „−20% Speed, +2 regen za każdy −1% Speed”; Piggy Bank „+20% materiałów na start fali, **przestaje działać od fali 20**”; Extra Stomach „+1 HP za jedzenie przy pełnym, **max +8/falę**”; Candy Bag „+8 pkt losowo/falę, ale +10% szansy na elitę”. **Klasy broni = progi liczebności** 2/3/4/5/6 sztuk (Precise +3…+15% kryt; Blunt +Armor, ale −2…−10% Speed; Ethereal +6…+30% Dodge, −1…−5 Armor) | wada jest w tym samym zdaniu co korzyść; progi liczebności nagradzają **spójny build**, kara w klasie (Blunt, Ethereal) odróżnia ją od innych | większość przedmiotów nadal płaska (strona wiki) | [Items](https://brotato.wiki.spellsandguns.com/Items) · [Weapons – klasy](https://brotato.wiki.spellsandguns.com/Weapons) |
| **Hades II** (Młot Dedala) | ulepszenie **zmienia zachowanie i ma „ale”**: Marauder Slice „trzymasz Atak → seria, **ale bez Omega Attack**”; Executioner „ostatni cios ×2, **kosztuje 20 Magick**”; Fetching Array „Pociski wracają same, **−1 Pocisk**”; Sidelong Crash „+120% dmg i dalej, **ale tylko w jedną stronę**”; Double Cataclysm „Omega ×2, **ale nie uderza za plecami**” | jedno zdanie opisuje nowy sposób gry; wada jest fizyczna, nie procentowa | reguły (liczba Młotów, brak rerollu, wykluczenia) – w pobranych źródłach niepotwierdzone (fandom zablokowany) | [gameriv (05.2024)](https://gameriv.com/hades-2-all-daedalus-hammer-upgrades) |
| **Hades II** (Arcana) | 25 kart, **budżet Grasp** (start 10; karty 1–5 Grasp); karty **0 Grasp aktywują się za kształt buildu**: The Messenger „≥ 3 karty o tym samym koszcie”, The Queen „≤ 2 karty o tym samym koszcie”, The Centaur „po 1 karcie z każdego kosztu 1–5”, Divinity „cały rząd aktywny”, Judgment „≤ 3 karty aktywne”; Strength „+30% dmg / −30% obrażeń, gdy HP ≤ 30%” | nagroda za **konfigurację**, nie za sumę; warunek stanu (niskie HP) zamiast płaskiego bonusu | – | [Shacknews – lista](https://shacknews.com/article/139815/hades-2-arcana-cards-list-how-to-unlock) |
| **Vampire Survivors** (Arcana, Curse) | Arcana z kompromisem: Game Killer „**zatrzymuje XP**, klejnoty = pociski, skrzynie ≥ 3 przedmioty”; Silent Old Sanctuary „+3 Reroll/Skip/Banish, **każdy pusty slot broni +20% Might, −8% CD**”; Wicked Season (statystyki podwajane w rytmie). **Curse** = stat, który gracz **sam podnosi** (Skull O'Maniac +10%/poziom, max +50%): więcej, szybszych i mocniejszych wrogów = więcej XP | „mniej, ale lepiej” (puste sloty) i „trudniej, ale więcej” jako świadome dźwignie gracza | efekty oscylujące (−50…+50%) są nieczytelne | [Arcana – BlueStacks](https://www.bluestacks.com/blog/game-guides/vampire-survivors/vps-arcana-card-guid-en.html) · [Curse – Siliconera](https://www.siliconera.com/what-does-curse-do-in-vampire-survivors/) |
| **Halls of Torment** (cechy) | cechy w **wariantach A/B na tym samym tierze** (Proficient Strike A: Dexterity – tempo i kryt melee; B: Reach – zasięg); wybór jednej **usuwa drugą na tym tierze**, wraca na następnym; Potion of Memory „zachowaj cechę na później” (8×/run) | ta sama nazwa, inny charakter = czytelne „co wolisz”; wykluczenie w tierze buduje build | losowość ofert (nie dla drzewka) | [Steam – wątek](https://steamcommunity.com/app/2218750/discussions/0/4297069066249939806) |
| **CloverPit** (amulety) | płatne biletami (1–7); warunki: Hamsa „+7 Luck na ostatnim spinie rundy”; Toy Train „+5 Luck, gdy 2 ostatnie spiny bez nagrody”; Pentacle „+1 mnożnik, gdy ≥ 5 wzorów w spinie”; **rozpad**: Grandma's Purse „+15% odsetek, −3 pkt co rundę do 0”; Red Pepper „losowo +5 Luck, **12 użyć**”; **modyfikator innych**: Horseshoe „×2 szansa amuletów ‚Triggers Randomly'”; **koszt miejsca**: Nuclear Button „Red Button ×2, **ale −1 miejsce na amulet**” | pocieszenie po pechu (Toy Train) bez licznika pecha – wprost w opisie; amulet, który zjada slot, to wada w walucie „miejsca” | tier-listy sprzeczne; brak wiki z liczbami | [roonby](https://roonby.com/2025/09/30/cloverpit-lucky-charms-guide-how-to-get-them-all-effects-and-tier-list/) |
| **Dome Keeper** (gadżety, drzewko Keepera) | gadżety **dodają czynność** (Orchard Snare Roots – korzenie łapią średnich; Teleporter Teleport Resources – przyciąga surowce; Underground Station – sterowanie kopułą z kopalni); **rozwidlenia 1 z 2** (Spire: Burst Fire *albo* Sustained Fire; Projectile Split *albo* Energy Trap; Auto Cannon: rapid fire *albo* shotgun); drzewko Keepera = 3 statystyki × 4 poziomy w żelazie (Drill 4/8/14/22; Speed 4/8/12/18; Carry 4/8/12/20), poziom 4 Drill **powtarzalny** (+10 żelaza/zakup) | gałęzie krótkie (4 poziomy), każda z inną walutą-rolą (żelazo = ulepszenia, woda = gadżety, kobalt = naprawy); rozwidlenie zamiast dwóch płaskich | opis układu ekranu – tylko podpis „In-game view of the Engineer's tech tree” (do obejrzenia u autora) | [Gadgets](https://domekeeper.wiki.gg/wiki/Gadgets) · [Engineer](https://domekeeper.wiki.gg/wiki/Engineer) |
| **Deep Rock Galactic** (Overclocks) | trzy klasy tego samego ulepszenia: **Clean** (zielony trójkąt – bonus bez kary, „jak dodatkowy tier modów”), **Balanced** (żółty sześciokąt – większy bonus z równą karą: Oversized Magazine „+10 mag., +0,5 s przeładowania”), **Unstable** (czerwony kwadrat – największy, zmienia broń: Pump Action „+5 dmg, +2 śruciny, ×0,45 tempo, ×0,67 amunicja”); warunek: po 1 modzie w każdym tierze | **kształt i kolor ramki = charakter ulepszenia**; dokładnie odpowiada pytaniu „3 perki szybkości – płaski / warunkowy / z wadą” | układ „5 tierów × 2–3 mody, 1 na tier” – powszechnie znany, ale w pobranej stronie niepotwierdzony | [Overclocks](https://deeprockgalactic.wiki.gg/wiki/Overclocks) |
| **Nodebuster** (drzewko w runie, incremental) | węzły płaskie wielopoziomowe (Power +1 dmg ×15; Firewall +0,2 armor ×10), **warunkowe** (First Strike/Ambush – nieuszkodzeni; Last Strike – < 50% HP; Connection Buster – skaluje z liczbą wrogów obok), **przeciw bossom** (Giant Slayer +50 dmg ×10), **odblokowania czynności/zakładek** (Pulse Bolts, Auto Pulser – dron, Lightning Rod, Crypto Mine, Lab, Milestones), **konwersje** (Blood Armor: armor = 1% max HP; Bloodblade: dmg = 0,1% HP), ścieżka Cryptic (9 węzłów o **ukrytych** efektach) | mieszanka 6 typów węzłów w jednym drzewie; odblokowania zakładek jako kamienie milowe drzewka | **odbiór:** „UI drzewa przytłaczające i źle zaprojektowane, nawigacja niewygodna, brak zakładki statystyk”; statystyki „maksuje się trywialnie”, mało buildów; zoom resetuje się | [Steam](https://store.steampowered.com/app/3107330/Nodebuster/) · [vaporlens](https://vaporlens.app/app/3107330/nodebuster.md) · [mejoress](https://www.mejoress.com/the-nodebuster-bible-complete-walkthrough-skill-tree-and-prestige-strategy/) |
| **Shapez 2** (badania) | **dwie kolumny**: ulepszenia liniowe (Speed 100/125/150%; Vortex Inputs 4→12; Platform Capacity 10 poziomów) **vs odblokowania** (Cutter, Fluid Tank, 3rd Machine Level, Longer Platforms); wszystko bramkowane **kamieniem milowym**; Shape Multiplier 1×–12× jako „nieskończone” z rosnącą ceną (35k → 999 900 RP) | wyraźny rozdział „więcej tego samego” / „nowa rzecz”; gating treścią (milestone), nie sąsiedztwem | – | [Upgrades](https://shapez2.wiki.gg/wiki/Upgrades) |
| **Cookie Clicker** (synergie, przełączniki) | **synergie par** budynków: „Farmy +5% CpS za każdą Maszynę Czasu; Maszyny Czasu +0,1% za każdą Farmę” (próg 15/15, Vol. II 75/75); **kotki** mnożą przez Mleko (1 + 0,1 × milk%); **przełączniki z kompromisem**: Golden Switch „+50% CpS, **ale Golden Cookies nie spadają**” (cena 1 h produkcji), Shimmering Veil „+50%, **pęka przy kliknięciu**” (naprawa 24 h CpS), Elder Covenant „koniec gniewu, **−5% CpS**” | synergia = dwa systemy karmią się nawzajem jawnym wzorem; przełącznik = gracz sam wybiera, z czego rezygnuje | 717 ulepszeń – skala nie do przeniesienia | [Upgrades](https://cookieclicker.wiki.gg/wiki/Upgrades) |
| **Path of Exile** (keystone) | **keystone = konwersja z wadą**: Blood Magic „bez many, umiejętności za Życie”; Avatar of Fire „50% obrażeń → Ogień, **zero obrażeń nie-ogniowych**”; Iron Reflexes „Unik → Pancerz”; Resolute Technique „nie do uniknięcia, **nigdy kryt**”; Chaos Inoculation „Życie = 1, odporność na Chaos”; Eldritch Battery „mana z Tarczy, **−50% regen Tarczy**” | słowo „keystone” znaczy *definiuje build*, nie „duży procent” | 2 268 węzłów, „rzuca wiele bez wskazówek” (Game Informer) – antywzorzec skali | [poedb – Keystone](https://poedb.tw/us/Keystone) · [Wikipedia](https://en.wikipedia.org/wiki/Path_of_Exile) |
| **Ball x Pit** (fuzje) | poziom max 3; **Fusion** (dwie kule lvl 3 → jedna, zwalnia slot) i **Evolution** (dwie konkretne lvl 3 → nowy typ); przepisy, nie procenty | „dwa maksy = nowa rzecz” daje cel na końcu toru | źródła niespójne co do reguł fuzji | [PCGamesN](https://www.pcgamesn.com/ball-x-pit/evolutions-tier-list) · [gamepressure](https://www.gamepressure.com/newsroom/ball-x-pit-evolutions-complete-combo-guide-and-all-combinations/z387a3) |
| **Luck be a Landlord** | wybór 1 z 3 symboli po spinie; przedmioty (np. Lucky Carrot – więcej rzadkich) – **efekty w pobranych źródłach niepotwierdzone** (wiki 401) | – | – | [magicgameworld](https://www.magicgameworld.com/?p=125788) |
| **The Tower** (idle TD) | Warsztat = trwałe; **karty** wymieniane przed i **w trakcie** bitwy dają zdolności, których Warsztat nie ma | „co innego kupuję w metagrze, co innego w runie” – rozdział ról | źródła słabe (store, poradniki) | [bluestacks](https://www.bluestacks.com/blog/game-guides/the-tower-idle-tower-defense/ttitd-weapons-guide-en.html) |

Teoria (dwa teksty projektowe, słabsze źródła): „niskie tiery proste, ale **odczuwalne**; tożsamość drzewa widoczna już w pierwszych węzłach; najmocniejsze na końcu; tooltip zapowiada następny tier” ([tutsplus](https://code.tutsplus.com/lets-spec-into-talent-trees-a-primer-for-game-designers--gamedev-6691a)); „jeśli da się kupić wszystko, nie ma wyboru; każda gałąź zakotwiczona w innej sile i słabości; keystone +50–100%, nie +5%” ([bugnet](https://bugnet.io/blog/how-to-design-a-skill-tree-thats-fun-to-plan)); skarga graczy Last Epoch na „węzły-wypełniacze” ([forum](https://forum.lastepoch.com/t/why-are-there-so-many-generic-increased-damage-nodes-in-skill-trees/45083)).

---

## 3. Wzorce – co powtarza się w udanych grach

Dwanaście wzorców węzła „nie-płaskiego”. Każdy ma przykład i to, do czego pasuje w naszej pętli.

| # | Wzorzec | Przykłady | Do czego u nas |
| --- | --- | --- | --- |
| **W1** | **Ta sama korzyść, inna cena** – trio Clean / Balanced / Unstable | DRG Overclocks; StS Boss relics (+1 Energii × 10 wad); Brotato Blunt/Ethereal | **odpowiedź na pytanie 3 autora**: trzy węzły „szybkość” = płaski / warunkowy / z wadą; kształt ramki mówi, który jest który |
| **W2** | **Próg lub licznik** („każdy N-ty”, „≥ N w oknie”, „gdy masz ≥ N”) | Pen Nib, Letter Opener, Happy Flower; Brotato klasy 2–6; Cookie synergie 15/75 | Passa, Chór (głowy), Haki (sztuki), zabójstwa (co 10.), fale (co 5. – DRAGNET już jest) |
| **W3** | **Licznik zerowany błędem** | Ride the Bus, Obelisk, Green Joker | Passa (Wyrok) i jej lustro Czuwanie (`duszny-skalowanie…` §3) – naturalne liczniki stylu; przestój Maszyny |
| **W4** | **Rozpad / skończone użycia** | Ice Cream, Popcorn, Grandma's Purse, Red Pepper 12×, Piggy Bank do fali 20, Extra Stomach max 8/falę | zgodne z D228 („wlewy czasu skończone”); HYMN CHÓRU 10× już tak działa |
| **W5** | **Konwersja (keystone PoE)** – zamiana jednego zasobu/zasady na inną, z wadą | Blood Magic, Avatar of Fire, Iron Reflexes; Cookie Golden Switch; VS Game Killer; Silent Old Sanctuary | KEYSTONE gałęzi: „Dusze zamiast Krwi z Próby”, „fale ×2 rzadziej, ×2 większe”, „puste Gniazda = tempo” |
| **W6** | **Zmiana zachowania z „ale” fizycznym** | Młot Dedala (bez Omega; −1 Pocisk; tylko w jedną stronę) | Maszyny: cykl inaczej (podwójny co N, tylko jedna rodzina), pomocnik inaczej (bierze tylko Ciężkich) |
| **W7** | **Wybór wykluczający w tierze** | Halls of Torment A/B; Dome Keeper Burst *albo* Sustained; DRG 1 mod/tier | pierścień = temat, kupujesz jedną z trzech zębatek (wariant „twardy”, §6 U2) albo środek wymaga obu boków (D241 – wariant „miękki”) |
| **W8** | **Odblokowanie czynności / zakładki** | Nodebuster Crypto Mine, Lab, Auto Pulser; Balatro Magic Trick; Shapez „unlockables” | D240 już to robi (PRASA, HARTOWANIE, UCZEŃ); rozszerzyć: pozycje Lady, drugi kocioł, Piec na Złom |
| **W9** | **Para bazowa → ulepszona warunkiem w runie** | Balatro Hone → Glow Up (5 Jokerów z edycją); Reroll Surplus → Glut (100 rerolli) | węzeł II toru odblokowany **czynem w życiu** (10 rzadkich, 3 Trofea na Hakach), nie tylko sąsiadem – nowość w drzewku |
| **W10** | **Nagroda za kształt buildu** | Hades II Arcana 0 Grasp (Messenger, Queen, Centaur, Divinity) | węzeł darmowy (0 Krwi/Dusz), aktywny gdy „po 1 zębatce w każdej gałęzi” albo „≥ 6 w jednej gałęzi” – nasz krzyż 4 gałęzi aż się o to prosi |
| **W11** | **Modyfikator innych perków / systemów** | Horseshoe ×2 „Triggers Randomly”; Cookie kotki × Mleko; synergie par | węzeł „Chór karmi Alembik”, „Haki karmią Kata”; a nie trzeci +3% |
| **W12** | **Ryzyko jako dźwignia gracza** | VS Curse (więcej wrogów = więcej XP); Brotato Candy Bag (+10% elity) | „więcej ofiar w fali, ale przepadające kosztują”; „Zatwardziali 2× częściej” (CZERWONA LAMPA już jest) |

**Antywzorce** (powtarzają się w skargach): węzły-wypełniacze (Last Epoch, Nodebuster „stats maxed trivially”); sieć bez hierarchii i bez zakładki sum (Nodebuster); efekty oscylujące (VS); ukryte efekty węzłów (Nodebuster Cryptic – u nas łamie F9); skala PoE.

---

## 4. Jak odróżnić trzy podobne perki (pytanie 3)

Reguła z W1 + W7, na przykładzie „szybkość Maszyny” (dziś OIL CAN I–VI + KOWADŁO + ŻELAZNE SERCE = 8 węzłów jednej liczby):

| Charakter (ramka) | Co mówi zdanie | Przykład u nas (ROBOCZE) | Dla kogo |
| --- | --- | --- | --- |
| **Płaski** (koło, `ash-light`) – „Clean” | „zawsze, mało, bez ale” – **jeden** węzeł, wartość **odczuwalna** (≥ 10%, nie 2%) | OLIWIARKA: wszystkie Maszyny −10% czasu cyklu | każdy; kręgosłup gałęzi |
| **Warunkowy** (sześciokąt, `flesh`) – „Balanced” | „więcej, ale tylko gdy…” – warunek stanu/licznika widoczny w Piwnicy | ROZGRZANY MECHANIZM: Maszyna, która rusza ≤ 3 s po poprzednim cyklu, ma następny cykl −25%; przestój zeruje | gracz aktywny / pomocnicy |
| **Z wadą** (kwadrat, `blood`) – „Unstable” | „dużo, ale coś tracisz” – wada w tej samej walucie rytmu (nie w piasku/s – D145) | PRZECIĄŻENIE WYROKU: Wyrok −30% cyklu, ale Trofeum −10 pkt; PRZECIĄŻENIE POKUTY: Pokuta −30%, ale Ocalony −10 pkt | krwawy / duszny |

Zasady pochodne:
- **Jeden płaski na temat**, nie sześć. Jeśli Analityk potrzebuje „ściany” kosztów, rośnie cena i wartość jednego węzła (Dome Keeper Drill 4 „repeatable +10 żelaza”), a nie liczba zębatek.
- **Warunek musi być widoczny poza drzewkiem** (Balatro pokazuje licznik na Jokerze; Arcana świeci, gdy warunek spełniony) – inaczej gracz nie wie, że perk działa (F9 w duchu).
- **Wada nigdy w `sand_rate_mult` ani `quiet_sand_pct`** (rachunek odpływu D145, `perki/02` §2.5) i nigdy ukryta (ukryta wada = tylko Drobny Druk, E2).
- Nazwy własne zamiast numerów (StS, Brotato, Balatro – zero „Relic III”); numer rzymski tylko gdy węzeł naprawdę powtarza poprzedni (max II).

---

## 5. Dla naszej gry – katalog 20 pomysłów w 6 obszarach autora

Format: nazwa EN / PL (propozycja; nazwy do SLOWNIK wpisuje Kustosz) · efekt jednym zdaniem z liczbą ROBOCZE · wzorzec · stat/efekt (**[N]** = nowy, do katalogu `effects_catalog.json` przez Mechanika) · waluta/gałąź wg D255 · kanon · ryzyko · **wpływ × koszt**. Oznaczenie **▲** = zastępuje istniejący płaski węzeł (nie dodaje węzła do 70).

### A. Pomocnicy (Kat / Spowiednik)

Dziś: MIECH I–IV (+3/+3/+4/+4% tempa Maszyny z pomocnikiem), UCZEŃ, DZWONEK, ZAKRWAWIONY FARTUCH, ŻELAZNE SERCE (cykle −15%, utrzymanie ×1,5). Granica: P15 (dalsza automatyzacja) nie wraca; D205 (pomocnik nie wybiera najlepszej) zostaje.

| # | Węzeł | Efekt (ROBOCZE) | Wzorzec | Stat / efekt | Waluta | Kanon | Ryzyko | Wpływ × koszt |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A1 ▲ | **EXECUTIONER'S RHYTHM / RYTM KATA** (za MIECH II–IV) | Maszyna z Katem po 5 kolejnych zabójstwach bez Ocalenia pracuje ×1,25 szybciej; Ocalenie na tej Maszynie zeruje licznik. | W3 (Ride the Bus) | **[N]** `helper_streak_speed_mult` 1,25, `helper_streak_n` 5; licznik per Maszyna; zdarzenie `helper_streak_changed` do HUD | Krew (DRIVE) | MVP; D205 bez zmian | krwawy z 3 Katami – sprawdzić sumę z `helper_machine_speed_mult` ≤ 2,0 | **wysoki × średni** |
| A2 | **NIGHT SHIFT / ZMIANA NOCNA** | Gdy piasek < 0:30 (alarm), wszyscy pomocnicy pracują ×1,5 szybciej. | W2 warunek stanu (Arcana Strength ≤ 30% HP) | **[N]** `helper_speed_alarm_mult` 1,5 (czyta `alarm_started/ended`) | Krew (DRIVE) | MVP | „nieskończone życie” – nie, bo nie dodaje piasku wprost; Analityk: czas w alarmie ↑? | **średni × niski** |
| A3 | **SHARED BOWL / WSPÓLNA MISA** | Drugi i każdy kolejny pomocnik tej samej klasy płaci utrzymanie ×0,5. | W2 próg liczebności (Brotato klasy) | **[N]** `helper_upkeep_same_class_mult` 0,5 | Dusze (SPRING – para dla A1) | MVP; D242 (bez limitu miejsc) – hamulcem zostaje najem ×1,5 | taniej = więcej pomocników = automatyzacja; sprawdzić `automation_share` | **średni × niski** |
| A4 ▲ | **HOODED CONFESSOR / SPOWIEDNIK W KAPTURZE** (za MIECH I) | Spowiednik daje +20 pkt przeżycia w Próbie zamiast +10, ale jego Maszyna ma cykl ×1,15. | W1 „z wadą” | `trial_points` ścieżki Spowiednika +10 (źródło node), **[N]** `helper_machine_cycle_mult_confessor` 1,15 | Dusze (SPRING) | MVP; `trial_survive_cap` 0,95 bez zmian | – | **średni × niski** |

### B. Szybkość fal Zsypu

Dziś: LAMPA-WABIK I–II (−3/−4% odstępu), SZEROKA LAMPA, CZERWONA LAMPA; ZEGAR WISIELCA (co 2:00 +1 skazaniec). D204: fale się nie kumulują.

| # | Węzeł | Efekt (ROBOCZE) | Wzorzec | Stat / efekt | Waluta | Kanon | Ryzyko | Wpływ × koszt |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| B1 ▲ | **CHUTE BELL / DZWON ZSYPU** (za LAMPA-WABIK II) | Gdy wszystkie pierścienie są puste, następna fala spada natychmiast (najwyżej raz na 0:45). | W2 warunek stanu | **[N]** `wave_rush_on_empty` true, `wave_rush_cooldown_s` 45; zdarzenie `wave_rushed` | Dusze (HOOK) | MVP (O1 bez zmian: Zsyp, nie kolejka) | nagradza tempo = krwawy; duszny z Pokutą (długie cykle) rzadko opróżnia pierścienie – **to zamierzone różnicowanie** | **wysoki × niski** |
| B2 | **THE JAM / ZATOR** – KEYSTONE HOOK (alternatywa dla NIEWODU) | Fale spadają 2× rzadziej, ale każda jest 2× większa (4 ofiary co 24 s). | W5 konwersja | `wave_interval_mult` 2,0 + **[N]** `wave_size_mult` 2,0 | Dusze (HOOK) + 45 s | **nowa decyzja**: przy 4 pierścieniach nadwyżka przepada (D204) – gracz musi kuć pierścienie w Ladzie (D207) → węzeł **sprzęga drzewko z Ladą** | przy Tłumie IV (wave_size 4) = 8 ofiar/falę – `rings` ≤ 8 → część przepada; Analityk: `victims_lost` | **średni × średni** |
| B3 | **HUNGRY CHUTE / GŁODNY ZSYP** | Odstęp fal −25%, ale każda ofiara, która przepada bez pierścienia, zabiera 0:02 piasku. | W1 „z wadą”, W12 | `wave_interval_mult` 0,75 + **[N]** `lost_victim_sand_s` 2 (per zdarzenie, **nie** `sand_rate_mult`) | Krew (FLOOR? – patrz §6 U1 o przeniesieniu fal) | MVP; zgodne z D145 (kara zdarzeniowa, nie tempo) | gracz AFK traci piasek – ale to jego wybór i liczba jest jawna (F9) | **średni × niski** |

### C. Liczba Potępionych w fali

Dziś: SZEROKA LAMPA (20% +1), NIEWÓD (co 5. fala ×2), D226 (+1 co 25 lat).

| # | Węzeł | Efekt (ROBOCZE) | Wzorzec | Stat / efekt | Waluta | Kanon | Ryzyko | Wpływ × koszt |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| C1 | **BUTCHER'S MARKET / RZEŹNICKI TARG** | Gdy Passa ≥ 5, każda fala ma +1 ofiarę. | W2 próg na liczniku stylu | **[N]** `wave_size_add_if_streak` 1, `wave_size_streak_min` 5 | Krew | MVP; Passę zrywa Pokuta (P-099) – więc węzeł krwawy z definicji | snowball krwawego; Analityk: udział fal z +1 u krwawego ≥ 40%, u dusznego ≤ 5% | **wysoki × niski** |
| C2 | **PROCESSION / PROCESJA** | Gdy Chór ma ≥ 3 głowy, każda fala ma +1 ofiarę. | W2 próg (lustro C1 – zasada 8) | **[N]** `wave_size_add_if_choir` 1, `wave_size_choir_min` 3 | Dusze | MVP | duszny i tak ma długie cykle – +1 ofiara może przepadać (D204); sprawdzić `victims_lost` | **średni × niski** |
| C3 | **LAST CALL / OSTATNIE WEZWANIE** | Gdy piasek < 1:00, każda fala ma +1 ofiarę i +5 pkt szansy, że to Naznaczony. | W2 warunek stanu, W12 | `wave_size` +1 warunkowo, `marked_chance_pct` +0,05 warunkowo (**[N]** warunek `sand_below_s` 60 na `stat_mod`) | obie (zbieg) | MVP; D227 (Lata z Naznaczonych) bez zmian | comeback może „nieskończyć” życie – mierzyć `alarm_recoveries` | **średni × średni** |

### D. Maszyny: szybkość działania, więcej Gniazd

Dziś: OLIWIARKA I–VI, KORBA I–VI (DOUBLE +1…+3 pkt), KOWADŁO, ŻELAZNE SERCE, NOWE STANOWISKO (+1 Gniazdo), PIERWSZY ODLEW, ZERWANE KOŁO, UKRADZIONA GODZINA, ODWAŻNIK I–VII (Próba −2…−5%).

| # | Węzeł | Efekt (ROBOCZE) | Wzorzec | Stat / efekt | Waluta | Kanon | Ryzyko | Wpływ × koszt |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| D1 ▲ | **OIL CAN / OLIWIARKA** (jeden za OLIWIARKA I–III) | Wszystkie Maszyny −10% czasu cyklu. | W1 płaski, odczuwalny | `machine_cycle_mult` 0,90 | Krew (DRIVE) | D3 „premie rosną z odległością” – zostaje: jeden mocny węzeł na k = 0–1, nie sześć | – | **średni × niski** (konsolidacja; usuwa 2–3 węzły albo zwalnia miejsce na D2/D3) |
| D2 ▲ | **HOT MECHANISM / ROZGRZANY MECHANIZM** (za OLIWIARKA IV) | Maszyna, która rusza ≤ 3 s po zakończeniu cyklu, ma następny cykl −25%; przestój > 3 s zeruje. | W3 | **[N]** `machine_hot_cycle_mult` 0,75, `machine_hot_window_s` 3; stan `hot` w `machines[]` (HUD: żar na Maszynie) | Krew (DRIVE) | MVP; naturalna synergia z pomocnikami (D205: biorą „od razu”) | z pomocnikiem zawsze aktywny → de facto −25% płasko dla Maszyn z pomocnikiem; sprawdzić, czy `helper_machine_speed_mult` nie staje się zbędny | **wysoki × średni** |
| D3 ▲ | **OVERDRIVE: VERDICT / PRZECIĄŻENIE WYROKU** i **OVERDRIVE: PENANCE / PRZECIĄŻENIE POKUTY** (za OLIWIARKA V–VI) | Wyrok −30% cyklu, ale Trofeum −10 pkt · Pokuta −30% cyklu, ale Ocalony −10 pkt. | W1 „z wadą”, W7 (para wykluczająca: kupujesz jedno) | `machine_cycle_mult_verdict` 0,7 + `trophy_chance_add` −10 · `machine_cycle_mult_penance` 0,7 + `survivor_chance_add` −10 | Krew / Dusze | MVP; wymaga reguły „jeden z pary” (**[N]** `excludes` w `MachineNodeDef` – D241 ma już `requires_all`) | krwawy bierze Wyrok bez żalu (Trofea 15–30% i tak), duszny Pokutę kosztem Ocalonych – wada musi boleć: Analityk stroi −10 → −15 | **wysoki × średni** |
| D4 | **CRAMPED CELLAR / CIASNA PIWNICA** | +2 Gniazda, ale piasek budowy każdej Maszyny +50%. | W1 „z wadą” (lustro NOWEGO STANOWISKA) | `slots_start` +2, `build_sand_mult` ×1,5 (op `layer`) | Krew (DRIVE) | MVP; D243 (+1 SLOT w Ladzie) zostaje osobnym ujściem | Warsztat (×0,85) i Palce (×1,1) składają się – sprawdzić zakres `build_sand_mult` 0,6–1,5 (po Palcach przekracza) | **średni × niski** |
| D5 | **EMPTY SEATS / PUSTE STANOWISKA** – kandydat na KEYSTONE DRIVE | Każde wolne Gniazdo daje wszystkim Maszynom −5% czasu cyklu (max −20%). | W5 (Silent Old Sanctuary „puste sloty = moc”) | **[N]** `cycle_mult_per_free_slot` 0,05, cap 4 | Krew + 45 s | **nowa decyzja** (odwraca „buduj więcej”) | konflikt z Lombardem/Gniazdami jako celem; dla stylu „mało, lepszych Maszyn” (tier III) – ciekawa alternatywa dla ŻELAZNEGO SERCA | **średni × średni** |

### E. Losowanie: więcej dużych / krwawych ofiar, większa szansa na Ocalenie

Dziś: ZŁOTY ŁAŃCUCH I–II (rzadcy +2/+3 pkt), CZERWONA/BLADA LAMPA (Zatwardziali/Skruszeni ×2), KRWAWA DZIESIĘCINA i ŁAŃCUCH OKUPU (pierwszy w fali Zatwardziały/Skruszony), AUREOLA I–IV (Ocalony +2/+2/+3/+3), HAK RZEŹNICKI I–III (Trofeum +2/+2/+3). Limity: `survivor_chance_cap` 0,90, `trial_survive_cap` 0,95, `rare_pct_add` ≤ 15.

| # | Węzeł | Efekt (ROBOCZE) | Wzorzec | Stat / efekt | Waluta | Kanon | Ryzyko | Wpływ × koszt |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| E1 | **HEAVY HAND / CIĘŻKA RĘKA** | Ciężcy i Zatwardziali spadają ×1,5 częściej, Lekcy i Skruszeni ×0,5 (tabela się przesuwa, suma 100%). | W5 konwersja (Avatar of Fire) | **[N]** `victim_weight_mult_heavy` 1,5, `victim_weight_mult_light` 0,5 (jak istniejące `_hardened/_contrite`) | Krew | MVP; O3 (Ciężar ukryty, D218) – gracz widzi skutek w liczbach Krwi nad ofiarą | duszny nie kupi – dobrze; lustro: **LIGHT HAND / LEKKA RĘKA** dla Dusz (zasada 8) | **wysoki × niski** |
| E2 ▲ | **DEATHBED CONFESSION / SPOWIEDŹ NA ŁOŻU** (za AUREOLA III–IV) | W Pokucie szansa na Ocalonego +15 pkt, dopóki Chór ma wolne miejsce. | W2 warunek stanu (ujście Dusz) | `survivor_chance_add` +15 z warunkiem **[N]** `choir_not_full`; cap 0,90 obowiązuje | Dusze | MVP | zachęca do kupowania ław (`choir_buy_seat`) – sprzęga drzewko z Zapleczem | **wysoki × niski** |
| E3 | **GOLD CHAIN II – odblokowany czynem** | ZŁOTY ŁAŃCUCH II (rzadcy +3 pkt) staje się dostępny po **10 rzadkich w tym życiu** (licznik 7/10 na zębatce), nie tylko po sąsiedzie. | W9 (Balatro Hone → Glow Up) | **[N]** `unlock_condition {event: victim_dropped, filter: is_rare, count: 10}` w `MachineNodeDef`; `UpgradeTreeSystem.reachable()` + licznik w `preview.requirements` | Dusze (HOOK) | **nowa decyzja** (nowy rodzaj wymagania w drzewku; D241 ma `requires_all`) | źle dobrany licznik = węzeł martwy (Analityk: odblokowany w ≥ 50% żyć > 15 min) | **średni × średni** |
| E4 | **TALLY OF THE STREAK / RACHUNEK PASSY** | Każdy stopień Passy powyżej 5 daje +1 pkt szansy na Trofeum (max +10). | W2 skalowanie licznikiem | **[N]** `trophy_pts_per_streak_step` 1, `trophy_pts_streak_from` 5, cap 10 | Krew | MVP; lustro dla dusznego = Czuwanie → Ocalony (patrz `duszny-skalowanie-alembic-jubiler.md` §3, nie dublować) | – | **średni × niski** |
| E5 | **CROSSROADS / ROZSTAJE** – węzeł 0 Krwi / 0 Dusz | Aktywny, gdy w każdej z 4 gałęzi masz ≥ 2 zębatki: szansa na rzadkiego +3 pkt i Naznaczonego +1 pkt. | W10 (Arcana 0 Grasp – kształt buildu) | **[N]** `active_if {branches_min: 4, cogs_each: 2}`; `rare_pct_add` +3, `marked_chance_pct` +0,01 | darmowy (przy hubie) | **nowa decyzja**: nagradza 50/50 – a autor 20.11 chce 50/50 **trudniejszego**; zamiennik: **FURROW / BRUZDA** – aktywny, gdy ≥ 8 zębatek w **jednej** gałęzi (nagroda za czysty styl) | `rare_pct_add` ≤ 15 z Sitem | **średni × średni** (wariant BRUZDA rekomendowany) |

### F. Pokoje: szybszy Alembik, więcej Złomu, Piec, Złomowisko

Dziś: KOCIOŁ I–IV (Alembik −5/−5/−10%), DODATKOWA ŁAWA, TYGIEL (CRYSTAL FIND +1), WIESZAK (taca +1), DODATKOWY HAK, HYMN CHÓRU. Złomowisko 5 Złomu/min (60 Krwi + 15 Dusz), Warsztat −15% piasku budowy, Piec +0:10 w limicie C3.

| # | Węzeł | Efekt (ROBOCZE) | Wzorzec | Stat / efekt | Waluta | Kanon | Ryzyko | Wpływ × koszt |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| F1 | **SCRAP FROM THE BONE / ZŁOM Z KOŚCI** | Co 10. zabójstwo w Wyroku daje +1 Złom (licznik na HUD). | W2 „każdy N-ty” (Pen Nib) | **[N]** `scrap_every_n_kills` 10 (event_hook `victim_killed{family=verdict}`, `add_scrap` 1) | Krew (FLOOR) | MVP; D14 (jedna część Złom) | Złom tier II–III ma być „ścianą” – Analityk: udział Złomu z F1 ≤ 30% całości | **wysoki × niski** |
| F2 ▲ | **QUICK BOIL / SZYBKI WAR** (za KOCIOŁ III–IV) | Alembik sączy 2× szybciej (1:30), ale nie wydaje Onyksu ani Opalu (tylko Dusze ×3, Kwarc, Granat). | W1 „z wadą” | `alembic_time_mult` 0,5 + **[N]** `alembic_table_variant: no_rare` | Dusze (SPRING/FLOOR) | MVP; D6b (Blizna z Onyksu/Opalu) – duszny traci rzadkie źródło Blizn, zyskuje tempo; lustro propozycji „Destylarnia” z raportu dusznego | CRUCIBLE (+1 stopień) z F2 – sprzeczne? nie: F2 tnie tylko Onyks/Opal | **średni × niski** |
| F3 | **CHOIR FEEDS THE CAULDRON / CHÓR KARMI KOCIOŁ** | Każda nowa głowa w Chórze skraca bieżące sączenie Alembiku o 0:30. | W11 synergia dwóch pokoi (Cookie synergie) | event_hook `choir_joined` → **[N]** `alembic_progress_add_s` 30 | Dusze | MVP | – | **średni × niski** |
| F4 | **SCRAP FURNACE / PIEC NA ZŁOM** | Spalone Trofeum daje +1 Złom oprócz piasku. | W11 (Hakownia ↔ Złom) | event_hook `trophy_burnt` → `add_scrap` 1 (istnieje) | Krew (FLOOR) | MVP; P-050 A (piasek w limicie) bez zmian – Złom poza limitem | krwawy pali zamiast wieszać → mniej +5% Krwi na Hakach; to wybór, nie błąd | **średni × niski** |
| F5 | **SCRAPYARD OVERTIME / NADGODZINY ZŁOMOWISKA** | Złomowisko daje 8 Złomu/min zamiast 5, ale żąda 5 Krwi co minutę; bez zapłaty wraca do 5. | W1 „z wadą” (utrzymanie jak Kat) | `scrapyard_scrap_per_min` 8 + **[N]** `scrapyard_upkeep_blood` 5 / 60 s | Krew (FLOOR) | MVP (`scrapyard_scrap_per_min` jest w rejestrze 1–10) | kolejny odpływ Krwi – dobrze (ujścia Krwi to problem z propozycji 14.11 §4) | **średni × średni** |

Razem: 20 węzłów (A4 + B3 + C3 + D5 + E5 + F5), z czego **9 to zamiany istniejących płaskich (▲)** – nie zwiększają liczby 70. Pod Krew: A1, A2, B3, C1, D1–D4, E1, E4, F1, F4, F5; pod Dusze: A3, A4, B1, B2, C2, E2, E3, F2, F3; zbiegi: C3, D5, E5 – zasada 8 (≥ 1 pod Dusze na 2 pod Krew) spełniona per obszar poza D (D jest wspólne, waluta DRIVE = Krew wg D255 – patrz §7 pytanie 1).

Co zostawić jako kręgosłup (płaskie, po jednym na temat): OLIWIARKA (D1), OSTRZE (Krew +10%), MONETA DUSZ (+10%), ODWAŻNIK (Próba −10%), DŹWIGNIA (budowa −10 s), AUREOLA I (+5 pkt), HAK RZEŹNICKI I (+5 pkt), KOCIOŁ I (−15%), LAMPA-WABIK I (−10%), ZŁOTY ŁAŃCUCH I. Dziesięć płaskich zamiast ~40.

---

## 6. Układ i wygląd drzewa – propozycje

### 6.1 Co mówią inne gry o czytelności

- **Nodebuster** (najbliższy nam: drzewko w runie, incremental) zbiera ocenę „przytłaczające, źle zaprojektowane, nawigacja niewygodna, brak zakładki statystyk” – mimo 97% pozytywnych recenzji gry. Swobodna sieć bez hierarchii treści to najczęstszy błąd ([vaporlens](https://vaporlens.app/app/3107330/nodebuster.md)).
- **DRG / Halls of Torment / Dome Keeper**: rzędy tierów z 2–3 opcjami, **całość widoczna bez przewijania**; charakter opcji zakodowany kształtem i kolorem ramki (Clean/Balanced/Unstable).
- **Hades II Arcana**: siatka 5×5 z budżetem; karty-warunki świecą, gdy spełnione.
- **Shapez 2**: dwie kolumny – „więcej tego samego” (liniowe poziomy) osobno od „nowa rzecz” (odblokowania).
- **PoE**: hierarchia rozmiaru (małe → notable → keystone) i **klastry tematyczne** (sąsiedztwo = temat), ale skala 2 268 węzłów to antywzorzec.

### 6.2 Propozycje (dla Grafika i Mechanika; decyzja autora – §7)

| # | Propozycja | Skąd | Status | Wpływ × koszt |
| --- | --- | --- | --- | --- |
| **U1** | **Gałąź = obszar z listy autora, tor = charakter.** Zostają 4 gałęzie i proporcje 22/22/13/13 (D3), zmienia się temat: **DRIVE = Maszyny i pomocnicy** (tory: tempo Maszyn / Gniazda i budowa / pomocnicy), **HOOK = Zsyp** (tempo fal / liczba w fali / losowanie), **SPRING = Łup** (Krew / Dusze / Próba), **FLOOR = Zaplecze** (Alembik–Chór / Haki–Piec / Złomowisko–Warsztat). Nazwy DRIVE/SPRING/HOOK/FLOOR zostają (D3 pkt 1), podtytuł gałęzi na ekranie mówi temat (`MACHINES & HANDS`, `THE CHUTE`, `THE HARVEST`, `THE BACKROOM`). | PoE klastry, Dome Keeper kategorie | **nowa decyzja** (zmienia treść torów D3 pkt 2, nie strukturę); waluty D255 bez zmian (DRIVE+FLOOR Krew, SPRING+HOOK Dusze) | **wysoki × średni** (dane: Projektant; ekran: tylko podtytuły) |
| **U2** | **Pierścień = temat, trzy zębatki = trio Clean / Balanced / Unstable** (W1). Kształt płytki mówi charakter: koło (płaski), sześciokąt (warunkowy), kwadrat z pęknięciem (z wadą) – 3 kształty zamiast 40 nowych ikon; ikona toru 16×16 zostaje. Wariant **miękki**: wszystko kupowalne, środek (Unstable) wymaga obu boków – to już **D241**. Wariant **twardy**: z pierścienia kupujesz **jedną** zębatkę (Halls A/B, DRG) – 70 węzłów → ~26 zakupów na życie, decyzje realne, ale „kup wszystko” znika. | DRG Overclocks, Halls of Torment, D241 | miękki: MVP; twardy: **nowa decyzja** (zmienia D3 „70 zębatek do kupienia”) | **wysoki × średni** |
| **U3** | **Widok gałęzi zamiast jednej planszy.** Cztery zakładki (jak bronie w DRG / kategorie Dome Keepera) + mała róża huba jako przełącznik; jedna gałąź = 7 pierścieni × 3 tory + KEYSTONE przy ×3 mieści się w polu 1372×936 (7 × 144 px = 1008 px) **bez przewijania i minimapy**. Widok całości (4 gałęzie) tylko jako mapa ×1 po `TAB`. | DRG, Dome Keeper; antywzorzec Nodebuster | MVP (Grafik; `upgrade_tree.geometry` bez zmian) | **wysoki × średni** |
| **U4** | **Rząd tieru czytany jak zdanie.** Nad każdym pierścieniem etykieta tematu (`SPEED`, `WAVES`, `SURVIVORS`), pod zębatką **nazwa własna** (bez I–VII) i wartość; opis jednym zdaniem w karcie (jest). Numeracja tylko dla prawdziwych powtórzeń (max II). | StS, Brotato, Balatro | MVP (teksty – Projektant) | **średni × niski** |
| **U5** | **Warunek widoczny w Piwnicy.** Węzeł warunkowy (sześciokąt) ma w HUD mały wskaźnik stanu: aktywny (żar) / nieaktywny (zimny) + licznik (`4/5`, `7/10`) – jak licznik na Jokerze i świecąca Arcana. API: `run.upgrades.nodes[].active`, `.counter` (Mechanik), `EffectChip`-podobny żeton przy Maszynie / Zsypie / Chórze (Grafik). | Balatro, Hades II | MVP (nowy kontrakt API) | **wysoki × średni** |
| **U6** | **Panel sum = 6 kafli obszarów**, nie 30 wierszy: `MACHINES −25% · HOT`, `CHUTE 12 s · +1`, `HARVEST +15 pts`, … z rozwinięciem w podpowiedzi; rozwiązuje „BACK poza 1080 px”. | Nodebuster (brak zakładki statów – skarga) | MVP (Grafik) | **średni × niski** |
| **U7** | **Hierarchia rozmiaru z treścią**: płaski 32 px, warunkowy 36 px, z wadą 40 px, NOTABLE 44 px (odblokowanie Lady), KEYSTONE 56 px (konwersja). Dziś rozmiar koduje tylko `kind`; kolor ramki – rangę (I–V). Propozycja: kolor ramki = **waluta** (Krew `blood` / Dusze `bone`), kształt = charakter, rozmiar = waga. Ranga I–V staje się zbędna (cena jest liczbą). | PoE, DRG | MVP (Grafik; D155 placeholdery i tak do podmiany) | **średni × niski** |
| **U8** | **Zapowiedź następnego pierścienia** w karcie węzła (`NEXT · HOT MECHANISM −25%`) – gracz planuje tor, nie klika w ciemno. | tutsplus (tooltip zapowiada tier) | MVP (Grafik; dane z definicji) | **niski × niski** |

Do sprawdzenia zrzutem przez autora (nie udało się potwierdzić w źródłach): układ ekranu drzewka Nodebustera (sieć czy siatka?) i widok drzewka Keepera w Dome Keeperze (podpis „In-game view of the Engineer's tech tree” bez opisu).

---

## 7. Co możemy zrobić inaczej – luki u innych i nasze przewagi

1. **Czas jako warunek.** Żadna z badanych gier nie ma zasobu, który jest jednocześnie życiem i walutą. Perki z warunkiem na stanie Klepsydry (A2 Zmiana Nocna, C3 Ostatnie Wezwanie) są u nas naturalne, a u innych nie istnieją (Strength w Hades II to najbliższy odpowiednik – niskie HP). Reguła bezpieczeństwa: warunek na piasku **nigdy nie dodaje piasku** wprost (D145).
2. **Dwa liczniki stylu już są: Passa i Czuwanie.** Ride the Bus/Obelisk musiały wymyślić swój licznik; my mamy Passę (Wyrok) i jej lustro (raport dusznego). Węzły W3 (A1, D2, C1, E4) tylko podpinają się pod istniejące liczniki – koszt Mechanika niski, czytelność wysoka (licznik Passy jest w HUD).
3. **Drzewko sprzęgnięte z Ladą i Zapleczem**, nie obok nich. D240 zaczęło (PRASA, HARTOWANIE w NOTABLE). B2 Zator wymusza kucie pierścieni, E2 kupowanie ław, F3 łączy Chór z Alembikiem, F4 Piec ze Złomem. U innych drzewko i sklep to osobne światy (Shapez: badania vs budowa; Nodebuster: zakładki).
4. **Demon jako autor wady.** Węzeł „z wadą” (kwadrat) może mieć opis w głosie demona – jawny, liczbowy (F9), ale z ironią Drobnego Druku: „Szybciej? Proszę bardzo. Trofea zostaw mnie.” Odróżnia nas od suchych „+5 dmg, ×0,67 ammo” DRG.
5. **Kajdany jako rdza na zębatkach.** Kajdany już tną staty drzewka (Wyschnięte Żyły, Zimny Chór – `perki/02` §2.5). Z trio W1 Kajdany mogą celować w **charakter**: „Zardzewiałe Przeciążenia” (węzły z wadą tracą połowę korzyści, wada zostaje) – kara czytelna, bez nowych statów. Do rozważenia przez Projektanta przy Kajdanach, nie w tym raporcie.
6. **Odblokowanie czynem w życiu** (E3, W9) – Balatro robi to w metagrze (osiągnięcia), u nas może działać **w runie**, bo życie trwa 10–60 min i ma liczniki (rzadcy, Trofea, Ocaleni). To nagroda za granie stylem, nie za nadwyżkę waluty.

---

## 8. Czego nie kopiować

- **Ukryte efekty węzłów** (Nodebuster – ścieżka Cryptic) – łamie F9; ukryta jest u nas tylko zawartość Kopert (E2) i rodzaj klątwy Drobnego Druku.
- **Losowe oferty w drzewku** (Halls of Torment, VS, Brotato – losowanie 3 opcji) – drzewko ma być deterministyczne; losowość zostaje w Kopertach i Kajdanach (wybór 1 z 3 dobranych).
- **Wada w tempie zasobu-życia** (Brotato Blood Donation „1 dmg/s”, Bloody Hand) – u nas odpowiednik to `sand_rate_mult` ↓, zakazany w drzewku, dopóki działają limity D145. Wady tylko zdarzeniowe (0:02 za przepadłą ofiarę) albo w walutach/szansach.
- **Kara za podstawową czynność** (Cookie Shimmering Veil pęka przy kliknięciu) – u nas klik Maszyny jest całą grą.
- **Oscylacje** (VS „−50…+50% co 10 s”) – nieczytelne liczbą.
- **Skala PoE** (2 268 węzłów) i 717 ulepszeń Cookie Clickera – 70 to już górna granica; raczej mniej, mocniejszych (bugnet: „jeśli da się kupić wszystko, nie ma wyboru”).
- **Dark patterns** – nie znaleziono w badanych drzewkach (wszystkie za walutę w grze, bez presji czasu rzeczywistego); Balatro/CloverPit/LBAL omówione pod kątem ocen w `hazard-oceny.md`.

---

## 9. Do decyzji autora

1. **U1 – retematyzacja torów** (DRIVE = Maszyny i pomocnicy, HOOK = Zsyp, SPRING = Łup, FLOOR = Zaplecze) przy zachowaniu nazw i proporcji D3? Jeśli tak, tor „pomocnicy” ląduje w Krwi (DRIVE), a Spowiednik to Dusze – czy przenieść walutę gałęzi per **tor** (D255 mówi per gałąź)?
2. **U2 – model trio na pierścieniu**: wariant miękki (wszystko kupowalne, D241) czy twardy (jedna zębatka z pierścienia, ~26 zakupów na życie)?
3. **Liczba węzłów**: zostaje 70 (D3) czy 4 gałęzie × 5 pierścieni × 3 + 4 KEYSTONE + 2 NOTABLE = 66 / mniej? (9 zamian ▲ nie zmienia liczby; §5 „kręgosłup” ma 10 płaskich zamiast ~40.)
4. **E3 – odblokowanie węzła czynem w życiu** (nowy rodzaj wymagania `unlock_condition`) – wprowadzać?
5. **B2 Zator** (fale ×2 rzadziej, ×2 większe) – akceptowalne wobec D204 (nadwyżka przepada), skoro wymusza kucie pierścieni w Ladzie?
6. **D5 Puste Stanowiska** (wolne Gniazda = tempo) – kierunek „mało, lepszych Maszyn” jako alternatywa dla ŻELAZNEGO SERCA?
7. **E5** – nagroda za kształt buildu: ROZSTAJE (po 2 w każdej gałęzi – wzmacnia 50/50, wbrew decyzji 20.11) czy **BRUZDA** (≥ 8 w jednej gałęzi – wzmacnia czysty styl)? Rekomendacja: BRUZDA.
8. **P15 (POZA_MVP)** – żadna propozycja A1–A4 nie wraca do „dalszej automatyzacji” (pomocnik nadal bierze dowolną zwykłą ofiarę, D205). Potwierdzić, że A3 Wspólna Misa (tańsze utrzymanie wielu pomocników) nie przekracza tej granicy.
9. **U3 – widok gałęzi w zakładkach** zamiast jednej planszy z minimapą – zgoda na przebudowę ekranu (Grafik), czy najpierw tylko U4/U6/U7 (tańsze)?
10. **Ikony**: 3 kształty płytek (U2/U7) zamiast ~40 nowych ikon – zgoda?

---

## 10. Dla Analityka – kryteria po wdrożeniu (do `balans.md` §7 drzewka)

- **A-T1** Każdy węzeł warunkowy jest **aktywny ≥ 30% czasu życia** u stylu docelowego i **≤ 10%** u przeciwnego (A1/C1/E4 krwawy; B1 krwawy–50/50; C2/E2 duszny). Poza zakresem = warunek źle dobrany.
- **A-T2** Węzeł z wadą ma **EV > 0 dla stylu docelowego i EV < 0 dla przeciwnego** (D3 Wyrok: krwawy zyskuje, duszny traci) – inaczej wada jest kosmetyczna.
- **A-T3** „Obowiązkowych” węzłów (kupowanych w > 90% żyć > 15 min) **≤ 2 na gałąź**; martwych (< 10%) **0** (dziś: `perki/02` §7 „żaden tor nie jest martwy”).
- **A-T4** Udział wydatków na drzewko 20–35% całego wydatku walut (zostaje z §7).
- **A-T5** E3: odblokowany w ≥ 50% żyć > 15 min u dusznego; B2: `victims_lost` po Zatorze ≤ 15% ofiar.
- **A-T6** Suma tempa z D1 + D2 + D3 + Kwarc + Szał nie schodzi poniżej `min` 0,25 cyklu (jest w §2.3 `perki/02`).
- **A-T7** Po U2 twardym: liczba zakupów na życie 15–26, a wygrane 50/50 **nie rosną** względem stylów czystych (decyzja 20.11).

---

## 11. Źródła

Slay the Spire – [Relics List](https://slaythespire.wiki.gg/wiki/Relics_List) · Balatro – [Vouchers](https://balatrowiki.org/w/Vouchers), [Jokers](https://balatrowiki.org/w/Jokers) · Brotato – [Items](https://brotato.wiki.spellsandguns.com/Items), [Weapons (klasy)](https://brotato.wiki.spellsandguns.com/Weapons) · Hades II – [Młot Dedala (gameriv, 05.2024)](https://gameriv.com/hades-2-all-daedalus-hammer-upgrades), [Arcana (Shacknews)](https://shacknews.com/article/139815/hades-2-arcana-cards-list-how-to-unlock), [warunki Awakening (Game8/Gamespot/Vandal – fragmenty)](https://game8.co/games/Hades-2/archives/453753) · Vampire Survivors – [Arcana (BlueStacks)](https://www.bluestacks.com/blog/game-guides/vampire-survivors/vps-arcana-card-guid-en.html), [Curse (Siliconera)](https://www.siliconera.com/what-does-curse-do-in-vampire-survivors/) · Halls of Torment – [wątek Steam o cechach A/B](https://steamcommunity.com/app/2218750/discussions/0/4297069066249939806) · CloverPit – [roonby – amulety](https://roonby.com/2025/09/30/cloverpit-lucky-charms-guide-how-to-get-them-all-effects-and-tier-list/) · Dome Keeper – [Gadgets](https://domekeeper.wiki.gg/wiki/Gadgets), [Engineer](https://domekeeper.wiki.gg/wiki/Engineer) · Deep Rock Galactic – [Overclocks](https://deeprockgalactic.wiki.gg/wiki/Overclocks) · Nodebuster – [Steam](https://store.steampowered.com/app/3107330/Nodebuster/), [vaporlens (odbiór)](https://vaporlens.app/app/3107330/nodebuster.md), [mejoress (typy węzłów)](https://www.mejoress.com/the-nodebuster-bible-complete-walkthrough-skill-tree-and-prestige-strategy/), [incrementaldb – recenzja](https://www.incrementaldb.com/community/review/5808) · Shapez 2 – [Upgrades](https://shapez2.wiki.gg/wiki/Upgrades) · Cookie Clicker – [Upgrades](https://cookieclicker.wiki.gg/wiki/Upgrades) · Path of Exile – [poedb – Keystone](https://poedb.tw/us/Keystone), [Wikipedia](https://en.wikipedia.org/wiki/Path_of_Exile) · Ball x Pit – [PCGamesN](https://www.pcgamesn.com/ball-x-pit/evolutions-tier-list), [gamepressure](https://www.gamepressure.com/newsroom/ball-x-pit-evolutions-complete-combo-guide-and-all-combinations/z387a3) · The Tower – [bluestacks](https://www.bluestacks.com/blog/game-guides/the-tower-idle-tower-defense/ttitd-weapons-guide-en.html) · Teoria – [tutsplus: talent trees primer](https://code.tutsplus.com/lets-spec-into-talent-trees-a-primer-for-game-designers--gamedev-6691a), [bugnet: skill tree fun to plan](https://bugnet.io/blog/how-to-design-a-skill-tree-thats-fun-to-plan), [Last Epoch forum – generic nodes](https://forum.lastepoch.com/t/why-are-there-so-many-generic-increased-damage-nodes-in-skill-trees/45083).

Zablokowane / niepotwierdzone: fandom (Hades I Młot, VS Curse, LBAL, Halls of Torment Traits – 402), hades.wiki.gg (404), mobalytics i progameguides (403), poewiki.net (Anubis), ign.com (niedostępny), luckbealandlord.wiki.gg (401), domekeeper.wiki.gg/Upgrades (404). Reguły Młota Dedala (liczba na run, brak rerollu, wykluczenia) i układ „5 tierów × 2–3 mody” DRG – znane z gry, ale **nie potwierdzone w pobranych źródłach**.

_Historia: 2026-11-21 – pierwsza wersja (zlecenie autora 21.11)._
