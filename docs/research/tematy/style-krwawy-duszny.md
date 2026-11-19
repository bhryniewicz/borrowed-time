# Style runu: Krwawy (tempo, mnożniki) vs Duszny (skalowanie, compounding)

**Data:** 2026-11-15 · **Autor:** Badacz · **Zlecenie:** autor przez Reżysera (15.11.2026) · **Dla kogo:** autor (decyzje), Mechanik, Projektant perków, Analityk (kryteria), Grafik (pierwsze 60 s)
**Kanon:** `../../DECYZJE.md` (F7, F8, F9, K1–K6, L1–L4, D60, D145, D151, D225, D227, D244, D249). **Liczby z gry = robocze; liczby z innych gier = punkt odniesienia, nie wartość do danych.**
**Powiązane:** `../../mechaniki/02_krew_i_dusze.md`, `11_lata_kajdany_final.md`, `17_danina.md`, `06_ocaleni_chor_alembik.md`, `01_klepsydra_i_czas.md`, `../../perki/02_drzewko_maszyny.md`, `../../balans/LOG.md` (2026-11-14/15), P-095, P-097, P-098.

---

## 0. Pytanie i stan wyjściowy

**Cel autora (dosłownie):** „run krwawy ma być szybki i mieć mechanikę mnożników itd., a run duszny bardziej skalowalny, czysto teoretycznie pod late game. Run krwawy musi móc wygrać grę. Każdy run będzie potrzebował pułapek Próby, ale trzeba rozgraniczyć koncepty”.

**Co mówi symulacja (Analityk, 078f9f2, start 600 s):**

| Fakt | Liczba | Źródło |
| --- | --- | --- |
| Życie botów dziś | 2,5–7 min (bez drzewka: krwawy ~11, duszny 8–12, 50/50 11–15) | LOG 2026-11-15 |
| Kolejność stylów | krwawy > 50/50 > duszny (duszny −30…−50%) | j.w. |
| Blizny | ≈ 1,8–2,0 / min **w każdym stylu** – styl nie zmienia meta | j.w. |
| Kampania 20 żyć | 0 Kajdan, 0 wygranych | j.w. |
| Danina | zjada ~1/3 dochodu; 94% spłat Duszami (Dusze = 0,6 × Krew) | LOG 2026-11-14 |
| Waluta → czas | tylko Upust (+0:15, +20 pp/zakup) i Okup (−5%/stopień, cap 15% → 40% z węzła) | `01` §2.8 |

**Co już dziś różni style w kanonie (nie trzeba wymyślać):**

| | Krwawy | Duszny |
| --- | --- | --- |
| Mnożnik | **Passa** +5%/zabójstwo, max +100%, okno 8 s (K2) | brak – Dusze skalują się **liczbą** (Maszyny Pokuty, Chór) |
| Czas z waluty | +1 s/zabójstwo (limit 15 s/min, C3), Upust, Piec +0:10 | Okup −5%/stopień do końca życia |
| Pasyw | Haki +5% Krwi/Trofeum | Chór +5 Dusz/20 s za głowę; Lichwiarz 5%/min (max 25) |
| Lata | Naznaczony zabity **+1**; Krwawa Godzina +1 / 3 min; Danina +2 | Naznaczony ocalony **+3** (raty); Danina +2 (taniej: 0,6×) |
| Pomocnik | Kat (+15% Krwi, +10 pkt śmierci w Próbie) | Spowiednik (+10 pkt przeżycia) |
| Próba | Trofeum 30/40/60% (Wyrok: 5/10%) | Ocalony 30/40/60% (Pokuta: 5/10%) |
| Postać | Rzeźnik (Wyrok −15%, Pokuta +15%) | Pokutnik (lustro) |
| Kajdany `kill` | Wyschnięte Żyły, Tępe Ostrza, final Zamknięta Rzeźnia | `spare`: Zimny Chór, final Głusi Grzesznicy |

**Wniosek:** kości są dobre. Brakuje trzech rzeczy: (1) krwawy nie ma źródła Lat, które rośnie z tempem – wygrać „szybko” nie ma czym; (2) duszny nie ma procentu składanego – Chór i Okup są liniowe i capowane, więc „late game” nigdy nie przychodzi, a wcześniej run umiera; (3) różnica w pierwszych 60 s jest niewidoczna (Ocalony z Pokuty tier I = 0%, Chór pusty, Waga neutralna).

**Rachunek Lat do wygranej (Krąg I):** Próg 100 → Scena −10 → znowu 100 = **≈ 110 Lat w jednym życiu** (`11` §2.1). Krwawy w 20 min = **5,5 Lat/min**; duszny w 45 min = **2,4 Lat/min**. Dziś teoretyczny strop obu stylów ≈ 2,4–3 Lat/min (Danina 1,3–2 + Naznaczeni ~0,7 + Krwawa Godzina 0,33). Duszny ma więc tempo, brakuje mu **przeżycia**; krwawy ma przeżycie (krótko), brakuje mu **tempa Lat**.

---

## 1. Jak robią to inne gry

### 1.1 Tabela porównawcza

| Gra | Archetyp szybki | Archetyp skalujący | Czym skalujący płaci za wolny start | Jak gra pilnuje, by oba wygrywały | Wspólny „los” i jak różni się per archetyp | Źródło |
| --- | --- | --- | --- | --- | --- | --- |
| **Balatro** | +Chips / +Mult (Joker +4 Mult za $2, Banner +30 Chips/discard) | xMult rosnące w runie: Ride the Bus +1 Mult/rękę, Hologram ×0,25/kartę, Obelisk ×0,2/rękę, Campfire ×0,25/sprzedaną kartę (reset na Bossie) | slotem Jokera i czasem: scaler musi wejść do Ante 4–5, inaczej nie zdąży | wymaganie rośnie ~2,7× → 1,4× między Ante 1–8 (300 → 50 000), od Ante 9 wykładniczo (110k, 560k… 8,6e20) – flat umiera ok. Ante 5, run kończy się na Ante 8 | Booster packi i Blind wspólne; Boss Blind celuje w typ ręki (The Needle: 1 ręka; The Wall ×4) – kara „w styl” | [Jokers](https://balatrowiki.org/w/Jokers), [Blinds](https://balatrowiki.org/w/Blinds), [Steam dyskusja](https://steamcommunity.com/app/2379780/discussions/0/4346606879513948670) |
| **Slay the Spire** | Frontload: Strength + multi-hit (Inflame +2, Demon Form +2/turę, Sword Boomerang ×3 – Siła liczona na każdy cios) | Poison: 5 stacków = 15 dmg, ulepszone 7 = 28; z Catalyst ×2 → 55, ×3 → 120 (kwadratowo); Noxious Fumes narasta co turę | HP – scaling bierze obrażenia w pierwszych turach; wrogowie z Artifact negują całe nałożenie | twórcy śledzili pick rate i udział w wygrywających taliach każdej karty; cel: „reasonably viable”, nie równe; boss Awakened One osłabiony, bo karał talie Power | wspólne losowanie nagród 1 z 3; archetyp decyduje, które karty są „dobre” | [Poison](https://slaythespire.wiki.gg/wiki/Poison), [Strength](https://slaythespire.wiki.gg/wiki/Strength), [Game Developer – dane](https://www.gamedeveloper.com/design/how-i-slay-the-spire-i-s-devs-use-data-to-balance-their-roguelike-deck-builder) |
| **Brotato** | Damage-first (większość postaci), kara: brak ekonomii późno | **Harvesting**: na koniec fali +N materiałów i XP, stat rośnie **5%/falę** (Crown +8%, Farmer +3%); Entrepreneur ×1,5 zmian | mocą: Farmer – mniej materiałów z wrogów; Entrepreneur – 0 materiałów na start fali, gorsze dmg; Hunter/Sailor −100% Harvesting | run ma **20 fal, 20–60 s każda, boss na 20.** – compounding ma twardy horyzont; Endless (fala 21+) **odbiera 20% Harvesting/falę** – koniec snowballa | sklep i fale wspólne; postać przesuwa, co się w nim opłaca | [Harvesting](https://brotato.wiki.spellsandguns.com/Harvesting), [Waves](https://brotato.wiki.spellsandguns.com/Waves), [Characters](https://brotato.wiki.spellsandguns.com/Characters) |
| **Risk of Rain 2** | Speedrun: `coeff = (1 + min × 0,1012) × 1,15^etapy` – czas liniowy, etapy wykładnicze; szybkie etapy = niski poziom wrogów | Looping: każdy etap ×1,15 – wzrost wykładniczy, build skaluje się przedmiotami | HP i czasem – wrogowie +30% HP / +20% dmg na poziom | koszt skrzyń `× coeff^1,25`, złoto `2 × coeff` – ekonomia rośnie z trudnością; poziom wroga cap 99 | ten sam zegar; szybki gra „pod zegar”, skalujący „ponad zegar” | [Difficulty](https://riskofrain2.wiki.gg/wiki/Difficulty) |
| **Cookie Clicker** | Aktywne combo: Frenzy ×7 (77 s) × Click Frenzy ×777 (13 s); okno nakładki ≤ 64 s od startu Frenzy | Idle CpS + Lucky = min(15% banku, 900 s CpS) – gracz trzyma bank ≥ 6000 s CpS, żeby Lucky był pełny | uwagą: combo wymaga klikania w oknie; idle płaci brakiem skoków | Golden Cookie co 300–900 s (ulepszenia ×0,5, ×0,25) – rytm okien; prestiż (ascension) resetuje | wspólne Golden Cookies; aktywny poluje na combo, idle na Lucky | [Golden Cookie](https://cookieclicker.wiki.gg/wiki/Golden_Cookie) |
| **Hades** | Ares Doom: 50/75/100/125 dmg po opóźnieniu (burst); Zeus pioruny 30–96 | Dionysus Hangover: 4–7 dmg/stack w czasie; Demeter Chill: 10 stacków → Arctic Blast 100–160 | pokojami: DoT potrzebuje czasu na pokój, build „ustawia się” do 2. biomu | run ma stałą długość (4 biomy), Pact of Punishment dokłada warunki | wspólne losowanie boonów; Duo boony nagradzają połączenie burst + DoT | [Boons](https://hades.wiki.fextralife.com/Boons) |
| **Antimatter Dimensions** | – (gra czysto skalująca) | każdy wymiar produkuje poprzedni; Dimension Boost ×2^k, Galaxy +2 pp tickspeed – **reset za mnożnik**; Infinity → IP → Infinity Power^7 | czasem rzeczywistym; każdy reset cofa postęp liczbowy, zostaje mnożnik | warstwy prestiżu (Infinity, Eternity) co kilka rzędów wielkości; autobuyery automatyzują poprzednią warstwę | brak losu | [How to play](https://usavictor210.github.io/b/eternity-respecced/howto.html) |
| **Dicey Dungeons** | Warrior: prosty dmg/obrona; Thief: dzieli kości, wiele ciosów, kradnie sprzęt wroga | Witch: księga zaklęć na ścianki kości, planowanie; Inventor: niszczy sprzęt, by tworzyć | czytelnością – Witch przeszła 3 iteracje, start zmniejszony z 6 do 2 zaklęć | Cavanagh: „They're very different games” – każda klasa inaczej traktuje **tę samą kość** | kość = wspólny los; klasa decyduje, co z nią robi | [Game Developer – Witch](https://www.gamedeveloper.com/design/witch-craft-how-i-dicey-dungeons-i-balances-chance-and-predictability), [Wireframe](https://wireframe.raspberrypi.com/articles/dicey-dungeons-terry-cavanagh-interview) |
| **Luck be a Landlord** | symbole „płacące od razu” (Diamond 5) | synergie i usuwanie symboli – „gets stronger as the run goes longer” | miejscem na planszy i czynszem: słabe symbole rozwadniają | czynsz rośnie co spłatę, 12 spłat do wygranej (ostatnia 777); Endless 1000, +500/spłatę (niepotwierdzone) | wspólna 1 z 3 po spinie; strategia decyduje, co brać | [Gamezebo](https://www.gamezebo.com/walkthroughs/luck-be-a-landlord-strategy-guide/), [Wikipedia](https://en.wikipedia.com/wiki/Luck_Be_a_Landlord) |
| **Idle – teoria (Pecorella, GDC 2016)** | – | koszt ulepszeń rośnie wykładniczo, produkcja ~liniowo → wzrost „zlogarytmowany”; prestiż pozwala zajść dalej po krzywej kosztu | – | prestiż = jedyny sposób, by nie utknąć | – | [Math of Idle Games I](https://gamedeveloper.com/design/the-math-of-idle-games-part-i), [slajdy](https://www.slideshare.net/slideshow/quest-for-progress-gdc-europe-2016/65405507) |

Słabo potwierdzone (fragmenty wyszukiwarki, bez wiki): Backpack Battles („early burst” vs „long-fight scaling”, [Casual Game Guides](https://casualgameguides.com/walkthroughs/backpack-battles/counter-popular-builds)); Monster Train (Melting Remnant „snowball”, Umbra zależne od Morsels – [Steam](https://steamcommunity.com/app/1102190/discussions/0/2299597907722364629)); Dome Keeper (Assessor szybszy, ale niestabilny; Engineer przewidywalny – [Steam](https://steamcommunity.com/app/1637320/discussions/0/4520010593954352306)); Vampire Survivors (Curse = więcej wrogów za więcej złota, Golden Eggs jako nieskończone meta – [Prima](https://primagames.com/gaming/vampire-survivors-golden-eggs-guide)).

### 1.2 Wzorce, które się powtarzają

1. **Dwie osie, jedna mnoży.** Balatro (Chips × Mult), StS (Siła × liczba ciosów; Poison × Catalyst), Cookie Clicker (CpS × Frenzy × Click Frenzy). Archetyp szybki żyje na osi „dodaj”, skalujący na osi „pomnóż” – ale **mnożnik bez bazy jest zerem**, więc skalujący musi najpierw przeżyć na osi „dodaj”. Wniosek: styl skalujący potrzebuje pomostu (tanie, słabe, pewne) na pierwsze minuty.
2. **Skalowanie ma termin.** Balatro: scaler ma sens tylko do Ante 4–5; Brotato: 20 fal, Endless tnie Harvesting; RoR2: etapy ×1,15. Compounding bez horyzontu = nieskończony run. Horyzont jest **w regułach gry**, nie w arbitralnym timerze.
3. **Skalujący płaci mocą teraz, nie tylko czasem.** Farmer traci drop z wrogów, Poison bierze obrażenia, Entrepreneur ma 0 na start fali. Sama „wolniejsza waluta” to za mało – gracz musi czuć, że coś oddał.
4. **Kara celuje w styl.** Boss Blind The Needle (1 ręka) karze talie wielu rąk; Awakened One karał talie Power; Artifact neguje Poison. Nasze Kajdany dobierane z tagów profilu (L4) to ten wzorzec – trzymać.
5. **Wspólny los, inny użytek.** Dicey Dungeons: ta sama kość, sześć gier. Balatro: ta sama paczka, inny Joker jest „dobry”. Próba u nas już to robi (Trofeum vs Ocalony 30–60%) – trzeba to tylko **nazwać i pokazać**.
6. **Twórcy mierzą styl osobno.** StS: pick rate i udział w wygrywających taliach per karta; cel „reasonably viable”, nie równość. Dla nas: win rate i czas do Progu **per styl**, nie średnia.

---

## 2. Dwa koncepty runu dla „Borrowed Time”

### 2.1 Krwawy – tempo, mnożniki, krótkie życie, szybka wygrana

**Zdanie:** „Nie przerywaj. Zawahasz się – Passa umrze razem z nimi.” Krwawy gra **pod zegar**: każda sekunda musi być zabójstwem, Krew wydaje od razu, a demon płaci Latami za widowisko.

**Pętla decyzji (co 8 s):** jest ofiara na pierścieniu? → na Wyrok (Passa) albo na Próbę z Katem (Trofeum → Hak = mnożnik) → Krew > cena? → Szał na najszybszy Wyrok / Upust / Hak / Koperta Czerwona → Passa na max? → trzymać 30 s (Krwawa Godzina) → Danina: płacić **Krwią** (Lata).

**Krzywa mocy:** szybki start (Wyrok 0:15, cykl 6 s, +1 s/zabójstwo), płaski dochód po ~3 min (Passa max, Haki 5/5), potem **stały wyścig** z odpływem: Upust drożeje +20 pp, Kajdany `kill` tną limit zabójstw i cykl. Życie ma skończyć się szybko – wygraną albo śmiercią.

**Mechaniki (istniejące elementy, zmiany) – propozycje K1–K5:**

| # | Co dokładnie | Z czego się wzięło | Domena | Kanon | Ryzyko | Wpływ × koszt |
| --- | --- | --- | --- | --- | --- | --- |
| **K1** | **Krwawa Godzina powtarzalna:** każde kolejne 30 s nieprzerwanej Passy na max = +1 rok (dziś +1 i 3 min przerwy). Źródło Lat rośnie z **utrzymanym** tempem, nie z liczbą zabójstw. Cap L2 (10% Progu / zdarzenie) zostaje. | Cookie Clicker: Frenzy + Click Frenzy – nagroda za okno utrzymane, nie za klik; Brotato Harvesting – „na koniec fali” rytm | Mechanik (`years.blood_hour_cooldown_s` → 0 albo 30), Analityk | zmienia Z7 (Krwawa Godzina) – **Propozycja do DECYZJE** | przekroczy alarm `years_source_share` > 35% (ten alarm był pisany pod „czas” jako główne źródło – do przestawienia per styl) | **wysoki × niski** |
| **K2** | **Passa mnoży Lata z Naznaczonych:** Naznaczony zabity przy Passie ≥ 10 daje +2 (dziś +1); przy Passie 20 – +3. Liczba widoczna na plakietce Naznaczonego (F9). | Balatro: Jokery xMult mnożą to, co już jest; StS Siła na każdy cios | Mechanik (stat `marked_kill_years` × próg Passy), Projektant perków (opis) | mieści się w L2 (≤ 10% Progu); zmienia P-058 H – **Propozycja** | Naznaczeni ~4,5% ofiar → wpływ zależy od Tłumu; sprawdzić, czy nie robi Tłumu obowiązkowym | **średni × niski** |
| **K3** | **Szał = okno combo:** przez 0:30 Szału Passa **nie wygasa** na tej Maszynie (jak Gorąca Passa), cykl −50% bez zmian. Krwawy kupuje Szał, żeby domknąć Krwawą Godzinę (K1). Cena 120 Krwi bez zmian. | Cookie Clicker: nakładanie Frenzy na Click Frenzy wymaga timingu; Hades Duo boony nagradzają połączenie | Mechanik (efekt `streak_hold` w Szale), Grafik (żeton `FRENZY · STREAK HELD`) | rozszerza D192 (Szał) – **Propozycja** | Szał + K1 może dać Lata za Krew „na pewniaka” – Analityk: Lat/min przy bocie, który kupuje Szał co 30 s | **średni × niski** |
| **K4** | **Danina Krwią przy Passie ≥ 10: +3 lata** (zamiast +2). Odwraca dzisiejsze 94% spłat Duszami: krwawy ma powód płacić Krwią, duszny dalej płaci taniej (0,6×). | LBAL: czynsz jako wspólna presja, ale styl decyduje czym płacić; RoR2 złoto `2 × coeff` – nagroda rośnie z presją | Mechanik (`tribute.paid_years_blood_streak`), Analityk | zmienia D225 – **Propozycja** | podwójne premiowanie krwawego (K1+K2+K4) – wybrać 2 z 3 po pomiarze | **średni × niski** |
| **K5** | **Finał krwawego = Próby z Katem.** Po Scenie Ostatnie Kajdany `kill` to Zamknięta Rzeźnia (Wyroki bez Krwi i Lat), ale Próba-śmierć **zostaje** źródłem Krwi i +1 za Naznaczonego. To już kanon (`11` §3) – propozycja to **pokazać**: w Scenie demon mówi wprost, że „rzeźnia zamknięta, ale koło losu kręci się dalej”; samouczek `FIRST_FINAL_SHACKLE` wskazuje Próbę. | Balatro Boss Blind: zamyka jeden typ ręki, gracz musi mieć plan B; Dicey Dungeons: ta sama kość, inny użytek | Projektant perków (tekst), Grafik | mieści się w MVP | brak – zmiana tekstu | **średni × niski** |

**Rola Próby w krwawym:** fabryka **Trofeów** (30/40/60% vs 5/10% w Wyroku) → Haki (+5% Krwi każdy, 5 Haków = +25%) i Piec (+0:10). Kat przy Próbie: +10 pkt śmierci i +10 pkt Trofeum. Krwawy **chce** przegranej Próby. Kryształ: Kwarc (+10 pkt – nie, to pod przeżycie; krwawy bierze Granat tylko dla 25% Dusz na tier II). Po Scenie Próba to jedyne źródło Krwi i Lat `kill`.

**Czego krwawy NIE dostaje:** Okupu ponad bazę (cap 15%; ŁAŃCUCH OKUPU rozdzielić – zob. S2), Chóru (Ocaleni z Prób idą do Alembiku po Kwarc/Granat albo do rekrutacji Kata), postępu Dusz. Jego czas to **sekundy z zabójstw** (limit 15 s/min) i Upust – nie tempo Klepsydry.

**Droga do wygranej (robocza, do pomiaru):** Danina Krwią (K4) ~2/min + Krwawa Godzina powtarzalna (K1) do 2/min + Naznaczeni z Passą (K2) ~1,5–2/min przy Tłumie 3–4 → **5–6 Lat/min → 110 Lat w ~20 min**. Warunek: przepustowość ≥ 1 zabójstwo / 6 s (3–4 Wyroki tier II + Kat + Tłum). Kajdany `kill` (Tępe Ostrza +30% cyklu, Wyschnięte Żyły limit ×0,5) łamią Passę – to jest **ryzyko** krwawego.

### 2.2 Duszny – skalowanie, compounding, długie życie, późna wygrana

**Zdanie:** „Dusza. Wolniejsza niż krew, ale się trzyma. Dusze budują to, co trwa.” Duszny gra **ponad zegar**: spowalnia piasek, buduje Chór, a każdy Ocalony podnosi wartość następnego.

**Pętla decyzji (co 20 s – tick Chóru):** ofiara → Pokuta (pewne Dusze) albo Próba ze Spowiednikiem/Łaską (Ocalony 30–60%) → Ocalony: Chór (pasyw) / Alembik (Opal → więcej Ocalonych) / rekrutacja Spowiednika → Dusze ≥ cena? → Okup (tempo) > Sito (lepsze ofiary) > miejsce w Chórze > Kocioł → Danina Duszami (0,6×) → Naznaczony **zawsze** do Pokuty (+3 w ratach).

**Krzywa mocy:** wolny start (Pokuta 0:20, cykl 7 s, 0 s za ocalenie, Ocalony z Pokuty tier I = 0%), dołek w min 2–6 (Danina zjada Dusze, Okup 25/50/100 ledwo starcza), potem – **jeśli przeżyje** – Chór 5–7 głów (105 Dusz/min) + Okup −15…−40% + postęp życia ×1,25/5 min. Dziś krzywa się urywa, bo Chór nie dostaje postępu życia (K2 „stałe +5”) i run umiera przed 10. minutą.

**Mechaniki – propozycje D1–D5:**

| # | Co dokładnie | Z czego się wzięło | Domena | Kanon | Ryzyko | Wpływ × koszt |
| --- | --- | --- | --- | --- | --- | --- |
| **D1** | **Chór z procentem składanym.** Dwa warianty do pomiaru: (a) dochód Chóru × postęp życia (×1,25 / 5 min, jak wycena ofiar – dziś wyłączone); (b) „chór śpiewa głośniej”: +5 Dusz × (1 + 0,1 × liczba głów) – 7 głów = 35 → 59,5/20 s. Wybrać jeden. | StS Poison: Catalyst mnoży to, co już stoi; AD: każdy wymiar produkuje poprzedni; Brotato Harvesting 5%/falę | Mechanik (`survivors.choir_life_progress` / `choir_network_pct`), Analityk | zmienia K2 („Dusze bez mnożnika”) – **Propozycja do DECYZJE**; **nie** rusza Okupu (D151 cap) | nieskończone życie: Dusze → tylko Okup (cap 40%) – saldo −0,6 s/s nawet przy pełnym Chórze; sprawdzić z Lichwiarzem (5%/min, cap 25 – podnieść cap? nie, zostawić) | **wysoki × niski** |
| **D2** | **Naznaczony w Chórze śpiewa Lata.** Ocalony Naznaczony wybrany do Chóru zajmuje miejsce i daje +1 rok **co 60 s do końca życia** (zamiast 3 rat po 30 s). Miejsce w Chórze = inwestycja w Lata; Zgaszona Świeca może go zabrać. | Balatro Campfire/Hologram: zasób, który rośnie, dopóki go nie stracisz; AD reset-za-mnożnik (Alembik vs Chór) | Mechanik (`marked_choir_years_every_s` 60), Projektant perków (karta Ocalonego `MARKED · +1 / 60s`) | zmienia D140/D144/P-064 – **Propozycja**; L2 cap 10%/zdarzenie OK | alarm `years_source_share` > 35% – przestawić per styl (jak K1); Wyschnięte Źródło (final `time`) wyłącza nowych Naznaczonych, nie śpiewających – OK | **wysoki × średni** |
| **D3** | **Pierwszy Ocalony w pierwszej minucie.** Pokuta tier I: Ocalony 5% (dziś 0) **albo** reguła „pierwszy Skruszony w życiu zawsze Ocalony” (deterministyczna, F9: „100%” na plakietce). Cel: Chór i jego licznik `+5 / 20s` widoczne przed pierwszą Daniną. | Balatro: scaler bierzesz w Ante 1; Brotato Farmer startuje z +20 Harvesting – skalowanie widać od 1. fali | Mechanik (`PenanceDef.survivor_chance` tier I / flaga `first_contrite_survives`), Projektant perków | zmienia K1 (tier I bez Ocalonego) – **Propozycja** | 5% × ~8 ofiar/min ≈ 1 Ocalony / 2,5 min – za rzadko; wariant deterministyczny lepszy do testu | **wysoki × niski** |
| **D4** | **Okup bez bramki węzła, z geometryczną ceną.** Stopnie 4–8 (−20…−40%) dostępne zawsze za 200/400/800/1200/1600 Dusz; węzeł ŁAŃCUCH OKUPU zostaje tylko dla limitu zabójstw **albo** znika (zob. S2 / P-095 C). Duszny ma ścieżkę przeżycia bez wydawania piasku na drzewko. | RoR2: looping skaluje się wykładniczo, ale **płaci** wykładniczo; Pecorella: koszt wykładniczy = „log” wzrostu | Mechanik (`counter.ransom_prices`, `ransom_cap` baza 0,40), Analityk (saldo s/s) | zmienia D145/D151 – **Propozycja**; P-095 (A/B/C) | nieskończone życie przy miksie Okup 40% + Upust ×5 + cap 30 – dlatego **rozdzielić** limity (S2) | **wysoki × niski** |
| **D5** | **Alembik jako „Catalyst” dusznego:** Opal w Pokucie (+15% Ocalonego – jest) i Granat/Onyks – bez zmian; propozycja tylko **czytelności**: na karcie Ocalonego przy `ALEMBIC · 3:00` pokazać „Opal → +15% Ocalonych w Pokucie” jako efekt, nie tylko szansę. | StS Catalyst: gracz rozumie, że podwaja stos; Dicey Dungeons Witch: planowanie, nie przypadek | Grafik, Projektant perków (tekst) | mieści się w MVP | brak | **niski × niski** |

**Rola Próby w dusznym:** fabryka **Ocalonych** (30/40/60% vs 5/10% w Pokucie) → Chór (D1) i Alembik (D5). Spowiednik +10, Łaska +20 (0:30, 40 Dusz), Hazardzista w Chórze +5, Kwarc +10 → p do 95% (cap F9). Dusze ×1,15 to tylko bonus. Cewka Losu (1 ginie / 1 przeżywa / 1 losowo) = pewny Ocalony co cykl. Duszny **chce** wygranej Próby i boi się Krzywej Kości (łup ×0,6) oraz Głuchych Grzeszników (max 40%).

**Czego duszny NIE dostaje:** Passy (K2 – jest), sekund za zabójstwa (nie zabija), Upustu (brak Krwi), Haków. Jego czas to **tempo Klepsydry** (Okup, Klatka Wstydu −20% przez 10 s, Zegarmistrz w Chórze +0:05/60 s) – mało, ale do końca życia.

**Droga do wygranej (robocza):** Danina Duszami ~1,5–2/min (interwał skraca się z Latami 90 → 60 s) + Naznaczeni w Pokucie/Chórze (D2) ~1–2/min → **2,5–4 Lat/min → 110 Lat w 30–45 min**. Warunek: przeżyć minuty 2–8 (D3, D4) i dowieźć Chór do 5+ głów do 10. minuty (D1 wtedy zaczyna ciągnąć).

### 2.3 Wspólne i strukturalne – S1–S4

| # | Co dokładnie | Z czego | Domena | Kanon | Wpływ × koszt |
| --- | --- | --- | --- | --- | --- |
| **S1** | **Drzewko Maszyny w walucie stylu** (rozwinięcie P-097 Analityka): jeśli drzewko ma być płatne walutą, gałęzie **SPRING** (BLOOD) i **DRIVE** (SPEED) za Krew, **HOOK** (VICTIMS, Okup) i **FLOOR** (Chór, Alembik) za Dusze; hub i NOTABLE za obie. Styl kupuje „swoją” połowę drzewka, druga wymaga ~20% drugiej waluty (M13). | Balatro: slot Jokera to waluta stylu; Brotato: Farmer/Entrepreneur częściej widzą przedmioty Harvesting w sklepie | Projektant perków, Mechanik | łączy się z P-097 – **Do decyzji autora** | **wysoki × średni** |
| **S2** | **Rozdzielić limity w węźle ŁAŃCUCH OKUPU** = P-095 wariant **C** (cap zabójstw 15, węzeł tylko dla Okupu) z argumentem stylu: dziś jeden węzeł daje krwawemu +15 s/min **i** dusznemu +25% Okupu, a 50/50 bierze oba → ogon 2000+ s. Rozdział = 50/50 nie dostaje obu połówek naraz. | Brotato Endless: snowball ma stop w regułach; RoR2 cap poziomu 99 | Analityk (ma), autor | P-095 otwarta – **argument, nie nowa propozycja** | **wysoki × niski** |
| **S3** | **Alarmy Lat per styl.** `years_source_share` > 35% i `years_per_min_by_style` różnica > 30% (`11` §7) były pisane, gdy „czas” był głównym źródłem (przed D227). Po K1/D2 **celem** jest, by krwawy miał ≥ 60% Lat z tagów `kill`, duszny ≥ 60% ze `spare`/`tribute`. Przepisać progi. | StS: „reasonably viable” per archetyp, nie równość | Analityk, Kustosz (`11` §7) | porządkowe | **średni × niski** |
| **S4** | **Pierwsze 60 s – anty-jednolitość (Grafik, bez nowej logiki):** (1) pasek Passy pojawia się przy 2. zabójstwie z napisem `STREAK ×1.05` i gaśnie z animacją po 8 s – krwawy **widzi**, że coś traci; (2) licznik Chóru `+5 / 20s` pojawia się przy 1. Ocalonym (D3) i **tyka** – duszny widzi, że coś rośnie; (3) pierwsza Danina (90 s) pokazuje obie ceny z `0.6×` przy Duszach – duszny widzi swoją przewagę; (4) Waga zmienia stan i napis demona (`HUNGRY` / `INTRIGUED`) po pierwszych ~5 ofiarach, nie przy 65% całego życia (próg procentowy zostaje, ale pierwsze 5 ofiar liczy się „na gorąco”). | Balatro: wynik ręki animowany po kolei (chips → mult → ×) – gracz czuje mnożnik; Dicey Dungeons: klasa widoczna od 1. walki | Grafik, Mechanik (4 – tylko jeśli próg „na gorąco” ma być w logice) | (1)–(3) w MVP; (4) zmienia K3/W3 – **Propozycja** | **wysoki × niski/średni** |

---

## 3. Anty-jednolitość: co gracz czuje w pierwszych 60 s

| Sekunda | Krwawy (Rzeźnik / Skazaniec z Wyrokiem) | Duszny (Pokutnik / Skazaniec z Pokutą) |
| --- | --- | --- |
| 0–15 | Wyrok za 0:15; pierwsza ofiara ginie po 6 s, `+10` Krwi, **+1 s** piasku (licznik drga w górę) | Pokuta za 0:20; pierwsza ofiara cierpi 7 s, `+10` Dusz, piasek **nie** wraca |
| 15–30 | drugie zabójstwo: `STREAK ×1.05` – pasek Passy i tykanie 8 s; demon: „Keep them coming” | drugi ocalony; pierwszy Skruszony (D3) → **Ocalony**: karta `CHOIR / ALEMBIC / RECRUIT`, licznik `TO THE CHOIR 0:15` |
| 30–45 | Passa ×1,15; Krew 40 → Lada: Upust `25 BLOOD → +0:15` już dostępny (Krew = czas **teraz**) | Chór: `+5 / 20s` zaczyna tykać; Dusze 40 → Okup `25 SOULS · −5%` – tempo spada do `0.95 S/S` na **zawsze** |
| 45–60 | przerwa między falami → Passa gaśnie (animacja) – gracz uczy się, że **nie wolno czekać** | fala stoi, Chór i tak tyka – gracz uczy się, że **może czekać** |
| 60–90 | Waga: `BLOODY` – demon `HUNGRY`; zapowiedź Daniny `TRIBUTE IN 0:30` | Waga: `SOULFUL` – demon `INTRIGUED`; Danina: `PAY 25 BLOOD` / `PAY 15 SOULS` – Dusze tańsze |

**Wniosek:** różnica ma być w **kierunku strzałki**: u krwawego liczby skaczą i gasną (Passa, +1 s, Upust), u dusznego liczby tykają i zostają (Chór, Okup). To da się pokazać bez nowej mechaniki – wymaga D3 (pierwszy Ocalony w minucie) i S4.

---

## 4. Mierzalne kryteria dla Analityka

Wszystko na botach czystego stylu (krwawy / duszny) i 50/50, konto nowe / średnie / późne, bez drzewka w piasku (P-097) albo z S1.

| # | Kryterium | Cel (robocze – okna czasowe do decyzji autora, zob. §6) | Alarm |
| --- | --- | --- | --- |
| A1 | **Czas do wygranej** (`game_won`, `life_time_s`) na koncie późnym | krwawy: 15–25 min w ≥ 30% żyć; duszny: 35–50 min w ≥ 30% żyć | którykolwiek styl < 10% wygranych po 25 życiach; albo oba w tym samym oknie ±5 min |
| A2 | **Lata/min per styl** (`years_changed` / min) | krwawy ≥ 4,5/min w minutach 5–20; duszny ≤ 2/min w min 0–10 i ≥ 3/min po 25. min | krwawy < 3,5/min (K1–K4 za słabe); duszny > krwawy w min 5–15 (duszny nie jest „późny”) |
| A3 | **Krzywa dochodu** (`blood_per_min`, `souls_per_min` **po odjęciu postępu życia ×1,25/5 min**) | duszny: Dusze/min w 20. min ≥ 2× wartość z 5. min; krwawy: Krew/min w min 3–15 płasko (±30%) | duszny < 1,5× (D1 nie działa); krwawy rośnie > 2× (ma compounding, którego nie powinien mieć) |
| A4 | **Źródła Lat** (`years_sources_share`) | krwawy: `kill` (Naznaczeni, Krwawa Godzina, Danina Krwią) ≥ 60%; duszny: `spare` + `tribute` Duszami ≥ 60% | jedno źródło > 70% (monokultura); Danina > 50% u obu (style nieodróżnialne) |
| A5 | **Anty-jednolitość w 60 s** (`scales_changed`, `streak_changed`, `survivor_appeared`) | w ≥ 80% żyć czystego bota: Waga ≠ `even` do 90 s; krwawy: Passa ≥ 3 do 60 s; duszny: ≥ 1 Ocalony do 60 s | < 50% |
| A6 | **50/50 nie dominuje** | win rate 50/50 ≤ max(krwawy, duszny); czas życia 50/50 nie dłuższy niż duszny o > 20% | 50/50 najlepszy w obu metrykach (dziś tak jest) |
| A7 | **Nieskończone życie** (`life_tail_900`, saldo s/s) | saldo piasku < 0 w 100% przebiegów przy pełnym Okupie 40% **bez** Upustu; i przy Upuście ×5 + cap 15 **bez** Okupu | saldo ≥ −0,1 s/s u któregokolwiek bota |
| A8 | **Kajdany trafiają w styl** (`shackle_picked.in_style`, `shackle_impact`) | spadek dochodu po Kajdanach `kill` u krwawego 15–40%, u dusznego < 5% (i odwrotnie) | kara symetryczna (style nieodróżnialne dla demona) |
| A9 | **Finał per styl** (`final_shackle_survival`) | krwawy po Zamkniętej Rzeźni kończy grę w ≥ 30% (przez Próby); duszny po Głuchych Grzesznikach ≥ 30% (przez Pokutę) | < 15% – finał zabija styl |
| A10 | **Blizny per styl** (`scars` / życie) | różnica ≤ 25% między stylami przy równym czasie – ale **czas** różny (A1), więc Blizny/życie krwawego < dusznego; sprawdzić, czy krwawy nie jest „gorszym życiem” w meta | krwawy Blizny/godzinę gry < 70% dusznego → dodać premię Blizn za wygraną szybką (do autora, B4) |

---

## 5. Co możemy zrobić inaczej niż inne gry

1. **Czas jest i HP, i walutą.** W Balatro/StS skalujący płaci „slotem”, w Brotato „mocą”. U nas obie strony płacą **tym samym piaskiem**, ale inaczej: krwawy kupuje sekundy (Upust, +1 s, Piec – skokowo, capowane na minutę), duszny kupuje tempo (Okup – do końca życia). To naturalna oś add/mult z §1.2 pkt 1 – żadna z badanych gier nie ma jej na **zegarze życia**. Nie dodawać trzeciej drogi (Krew → tempo, Dusze → sekundy); Puszczanie Krwi (`bloodletting`, −3% tempa za Krew) **zamazuje** tę różnicę – do przemyślenia (§6).
2. **Demon jako wierzyciel karze styl, nie czas.** RoR2 i Brotato karzą za **czas** (coeff, Endless). My od D227 nie dajemy Lat z czasu, a Kajdany idą z profilu – więc duszny **może** grać 45 min bez kary za powolność, a krwawy może wygrać w 20 bez kary za pośpiech. To jest nasza przewaga – nie wracać do Lat z czasu ani do kar za długość życia. Horyzont compoundingu dusznego to **Kajdany `spare`** i Scena (−10%), nie timer.
3. **Jedna Próba, dwie fabryki.** Dicey Dungeons robi to klasami, Balatro Jokerami. My mamy to w **jednej Maszynie**: Trofeum vs Ocalony 30–60%. Nikt z badanych nie ma hazardu, w którym **oba wyniki są wygraną dla kogoś** – warto to wypowiedzieć w samouczku Próby („dla rzeźnika przegrana to trofeum, dla spowiednika – chór”).
4. **Danina jako podatek proporcjonalny (30 s dochodu).** LBAL ma czynsz stały rosnący (ściana), RoR2 koszt `coeff^1,25`. Nasz jest proporcjonalny – nigdy nie jest ścianą (Z26 pokazał, że stała kwota = pułapka), ale za to **nie różnicuje stylów**. K4 (Krwią przy Passie = +3) daje mu styl bez ściany.
5. **Ciało jako waluta – tylko krwawy.** Lombard Ciała (D249) to „glass cannon” z Brotato w fikcji: krwawy sprzedaje Palec za 0:15, bo i tak gra krótko; duszny nie powinien potrzebować. Metryka: `body_sold` per styl – jeśli duszny sprzedaje ciało, znaczy, że Okup/Chór nie wystarczają (D4 za słabe).

---

## 6. Czego nie kopiować

- **Brotato Endless −20% Harvesting/falę** – arbitralny decay. U nas horyzont dusznego to Kajdany `spare` (Zimny Chór, Głusi Grzesznicy) – kara z fikcją, wybierana przez gracza 1 z 3.
- **RoR2 / stare Lata z czasu** – kara za czas gry zabija styl skalujący. D227 słusznie to usunęło; K1/D2 nie wracają do „czasu” jako źródła.
- **LBAL czynsz stały rosnący** – Z26 Analityka: pułapka w 67–100% żyć. Danina proporcjonalna zostaje.
- **Balatro ukryty podgląd wyniku** (GMTK: „fundamental design flaw” wg autora artykułu) – u nas F9: szanse i ceny liczbami przed decyzją. Jedyny wyjątek to Koperty (E2).
- **Vampire Survivors Golden Eggs** – nieskończone meta bez horyzontu. Drzewo Blizn ma 34 perki i koniec (D226).
- **Cookie Clicker „bank na Lucky”** – trzymanie waluty, żeby więcej zyskać, jest **odwrotnością** Krwi („wydawaj szybko”). Nie dodawać krwawemu nic, co nagradza trzymanie Krwi.

**Uczciwość hazardu:** żadna z propozycji nie ukrywa szansy ani ceny; K2 i D2 pokazują Lata na plakietce przed decyzją (F9). Brak dark patternów. Presja czasu na wydanie Krwi wynika z reguł gry (Passa, Upust), nie z UI.

---

## 7. Do decyzji autora

1. **Okna czasowe wygranej per styl.** Zlecenie mówi „krwawy 15–25 min, duszny 35–50”; D7 mówi „udane życie 40–50 min po 15–25 życiach”. Propozycja: D7 dotyczy dusznego i 50/50, krwawy dostaje własne okno **20–30 min** (bezpieczniejsze dla Kajdan: 6 etapów w 20 min = Kajdany co ~3 min). Potrzebna liczba, zanim Analityk zestroi K1–K4.
2. **Które 2 z 3 premii Lat krwawego** (K1 Krwawa Godzina powtarzalna, K2 Passa × Naznaczony, K4 Danina Krwią +3) – wszystkie trzy naraz mogą dać > 6 Lat/min. Rekomendacja Badacza: **K1 + K4** (oba nagradzają *utrzymanie* tempa, nie szczęście na Naznaczonych).
3. **D1 wariant (a) postęp życia czy (b) „chór głośniej”** – (a) spójne z wyceną ofiar i zerowy koszt; (b) bardziej czytelne jako compounding (liczba rośnie z liczbą). Rekomendacja: (a) do pomiaru najpierw.
4. **D3 wariant** – 5% w Pokucie tier I (losowo) czy „pierwszy Skruszony zawsze Ocalony” (deterministycznie). Rekomendacja: deterministyczny – pokazuje Chór w każdej pierwszej minucie dusznego.
5. **S1 waluta drzewka per gałąź** – tylko jeśli P-097 (drzewko płatne walutą) zostanie przyjęte.
6. **Puszczanie Krwi (`bloodletting`, Z14 L2)** – Krew → tempo Klepsydry zamazuje oś „Krew = sekundy / Dusze = tempo” (§5 pkt 1). Pytanie: zostawić jako drogi zlew Krwi (200 ×1,8, max −14%) czy zamienić na zlew w stylu krwawym (np. Hak 6/7, Szał tańszy)?
7. **P-095 wariant C** – argument stylu (S2) przemawia za C.
8. **POZA_MVP:** nic z P1–P27 nie jest tu potrzebne. Ruletka o lata (P2, D9) **nie** wraca – K1/K4 dają krwawemu Lata bez nowego hazardu.

---

## 8. Źródła

Balatro: [Jokers](https://balatrowiki.org/w/Jokers) · [Blinds](https://balatrowiki.org/w/Blinds) · [Steam – chips vs mult](https://steamcommunity.com/app/2379780/discussions/0/4346606879513948670) · [Mobalytics tier list](https://mobalytics.gg/blog/tier-lists/best-balatro-jokers/) · [LocalThunk o projektowaniu Jokerów (Reddit)](https://lr.sudovanilla.org/r/balatro/comments/1czo9g0/guidelines_for_joker_design) · [GMTK – Cursed Design Problem](https://gmtk.substack.com/p/balatros-cursed-design-problem)
Slay the Spire: [Poison](https://slaythespire.wiki.gg/wiki/Poison) · [Strength](https://slaythespire.wiki.gg/wiki/Strength) · [Game Developer – dane do balansu](https://www.gamedeveloper.com/design/how-i-slay-the-spire-i-s-devs-use-data-to-balance-their-roguelike-deck-builder) · [Game Developer – osie deckbuildingu](https://gamedeveloper.com/design/enemies-as-targeted-challenges-in-roguelite-deckbuilders)
Brotato: [Harvesting](https://brotato.wiki.spellsandguns.com/Harvesting) · [Waves](https://brotato.wiki.spellsandguns.com/Waves) · [Characters](https://brotato.wiki.spellsandguns.com/Characters)
Risk of Rain 2: [Difficulty](https://riskofrain2.wiki.gg/wiki/Difficulty)
Cookie Clicker: [Golden Cookie](https://cookieclicker.wiki.gg/wiki/Golden_Cookie)
Hades: [Boons (Fextralife)](https://hades.wiki.fextralife.com/Boons)
Antimatter Dimensions: [How to play](https://usavictor210.github.io/b/eternity-respecced/howto.html)
Dicey Dungeons: [Game Developer – Witch-craft](https://www.gamedeveloper.com/design/witch-craft-how-i-dicey-dungeons-i-balances-chance-and-predictability) · [Wireframe – wywiad](https://wireframe.raspberrypi.com/articles/dicey-dungeons-terry-cavanagh-interview)
Luck be a Landlord: [Gamezebo](https://www.gamezebo.com/walkthroughs/luck-be-a-landlord-strategy-guide/) · [Wikipedia](https://en.wikipedia.com/wiki/Luck_Be_a_Landlord)
Idle – teoria: [Pecorella, Math of Idle Games I](https://gamedeveloper.com/design/the-math-of-idle-games-part-i) · [slajdy GDC Europe 2016](https://www.slideshare.net/slideshow/quest-for-progress-gdc-europe-2016/65405507)
Słabe (fragmenty wyszukiwarki): [Backpack Battles](https://casualgameguides.com/walkthroughs/backpack-battles/counter-popular-builds) · [Monster Train – Steam](https://steamcommunity.com/app/1102190/discussions/0/2299597907722364629) · [Dome Keeper – Steam](https://steamcommunity.com/app/1637320/discussions/0/4520010593954352306) · [Vampire Survivors – Prima](https://primagames.com/gaming/vampire-survivors-golden-eggs-guide)

**Niepotwierdzone / do sprawdzenia:** LBAL czynsz Endless 1000 + 500 (dev wspominał mnożnik 2,5 – wersje się różnią); Backpack Battles limit czasu walki (strony 410/429); per-klasa win rate StS z GDC 2019 (Vault za loginem); Monster Train oficjalne opisy klanów (strona bez mechanik).

---

## 9. Silnik krwawego (po decyzji 15.11)

**Zlecenie autora (P-099, „zatwierdzona częściowo”, 15.11.2026):** run do wygranej ≥ 30 min (najlepiej 45–60; krwawy może krócej, ale ≥ 30); Pokuta/ocalenie **zrywa Passę** (wyłączność silników, wariant A); krwawy dostaje K1 + K2; Próba zostaje w każdym runie. **Otwarte:** „Chór jest pod run duszny, a krwawy dostaje coś innego – Trofea to za mało”. Tu: 2–3 warianty „silnika krwawego” – odpowiednika Chóru.

### 9.0 Ramy i rachunek czasu

Co silnik musi spełniać (brief): (a) skalowanie w 30–45 min, ale w odczuciu **mnożnik / tempo / ryzyko**, nie pasywny przychód; (b) **nie działa dla 50/50** – współgra z „Pokuta zrywa Passę”; (c) z istniejących elementów (Haki, Piec, Trofea, Kat, Passa, Krwawa Godzina, Szał, Lombard Ciała); (d) **daje czas** (sekundy) albo spowalnia odpływ – bo wąskim gardłem jest długość życia.

**Rachunek (robocze, dla Analityka):** cel 30–45 min = 1 800–2 700 s życia. Start 600 s (D238), odpływ 1 s/s. Dzisiejszy dopływ krwawego: +1 s/zabójstwo w limicie C3 ≤ 0,25 s/s (praktycznie ~0,2 – Zsyp ~0,27 ofiary/s, Analityk P-099); Piec **w** C3 (0 netto); Upust ~5 zakupów × 15 s ≈ 75 s/życie; Lombard Ciała do ~750 s bez Głowy (z karami). Z tego wychodzi strop ok. 20–25 min przy maksymalnym tempie i sprzedanym ciele – boty żyją 9–11 min. **Brakuje ok. 0,2–0,3 s/s dopływu utrzymanego przez całe życie (≈ 400–800 s w 30–45 min)** – to jest rozmiar silnika. Spowolnienie odpływu (tempo) dla krwawego odradzam: zamazuje oś „Krew = sekundy / Dusze = tempo” (§5 pkt 1) i najszybciej prowadzi do nieskończonego życia (P-095: cap 30 + Okup 40% → saldo ≈ 0). **Porcje czasu w własnym rytmie (wybuchy) łatwiej capować niż mnożnik tempa.**

**Czym jest Chór strukturalnie** – i czego potrzebuje odpowiednik:

| Cecha Chóru (duszny) | Odpowiednik dla krwawego |
| --- | --- |
| Karmiony **Ocalonymi** (Pokuta, wygrana Próba) | karmiony **zabójstwami z Krwią** (Wyrok, przegrana Próba) – „zabójstwo bez Krwi nie zmienia Passy” (`02` §2.4) → nie karmi też silnika |
| Rośnie **liczbą miejsc** za Dusze (3 → 7) | rośnie **poziomem** za Krew (zakup w stylu `+1 HOOK · 50`) |
| Daje **pasywny tick** co 20 s (liczba tyka i zostaje) | daje **wybuch** na komendę gracza (liczba skacze i gaśnie – S4) |
| Skaluje się **liczbą głów** (po D1 – procentem) | skaluje się **tempem zabójstw** (Tłum, Kat, Szał, drzewko SPEED) i **Passą** (mnożnik napełniania) |
| Wróg: Zgaszona Świeca (karta), Zimny Chór (Kajdany `spare`) | wróg: **ocalenie** (zrywa Passę i drenuje silnik – wyłączność), Kajdany `kill` |
| Widoczny: pomieszczenie Zaplecza + kafel `CHOIR 4 · +20/20s` pod Duszami | widoczny: **element Piwnicy** + kafel pod Krwią (symetria HUD) |
| Decyzja: karta Ocalonego `CHOIR / ALEMBIC / RECRUIT` (15 s, potem auto) | decyzja: karta pełnego silnika **1 z 3** (15 s, potem auto) |

### 9.1 Wzorce z gier – „zasób tylko z agresji”

| Gra | Mechanika | Co bierzemy | Źródło |
| --- | --- | --- | --- |
| **Hollow Knight** | **Soul**: każdy cios gwoździem +11 Soul, miernik 99; **Focus** (leczenie 1 maski) kosztuje 33, zaklęcia też 33; 3 **Soul Vessels** (po 3 fragmenty) ×33 jako rezerwa, która dolewa do głównego miernika | zbiornik napełniany **tylko atakiem**, wydawany na **przeżycie (czas) albo moc**; pojemność rośnie zakupem (naczynia) – wprost wzór Wariantu A | [Fextralife – Soul](https://hollowknight.wiki.fextralife.com/Soul), [Soul Vessel](https://hollowknight.wiki.fextralife.com/Soul+Vessel), [saschb2b – soul and focus](https://saschb2b.github.io/game-mechanics/games/hollow-knight/soul-and-focus) (strony wiki blokują fetch – liczby z wyszukiwarki, do potwierdzenia) |
| **Doom Eternal** | „agresywne zarządzanie zasobami”: piła → amunicja, glory kill → zdrowie, miotacz → pancerz; **Blood Punch** ładuje się glory killami (piła go nie ładuje); AI karze bierność | każdy zasób ma **swoją** akcję agresji; naładowany cios = wybuch z zabójstw; „rozwiązaniem każdego problemu jest agresja” (Hugo Martin) | [Game Developer](https://www.gamedeveloper.com/design/the-aggressive-resource-management-of-i-doom-eternal-i-), [Doom Wiki – Chainsaw](https://doom.fandom.com/wiki/Chainsaw/Doom_Eternal) |
| **Dead Cells** | **Curse**: skrzynia przeklęta = 10 punktów; dopóki licznik > 0, **każde trafienie zabija**; każde zabójstwo −1; Alienation: zdjęcie klątwy leczy 5%, ale wymaga +50% zabójstw | **dług zabójstw** – weź nagrodę teraz, odpracuj ją trupami, ryzyko w międzyczasie – wzór Wariantu C | [Dead Cells wiki – Curse](https://deadcells.wiki.gg/wiki/Curse) |
| **Slay the Spire** | **Ritual Dagger**: 15 dmg, jeśli zabije – **na stałe** +3 (ulepszony +5) do końca runu, Exhaust; tylko zagrana kopia rośnie | przedmiot, który **rośnie z każdym zabójstwem** do końca życia – wzór Wariantu B (Trofeum na Haku „dojrzewa”) | [StS wiki – Ritual Dagger](https://slaythespire.wiki.gg/wiki/Ritual_Dagger) |
| **ULTRAKILL** | „BLOOD IS FUEL”: zdrowie wraca tylko z krwi (zabójstwa z bliska, kałuże); **hard damage** – 35% otrzymanych obrażeń tnie czasowo max HP, znika szybciej przy wysokim stylu | agresja leczy, bierność zabija; **kara, która sama się rozpuszcza, gdy trzymasz tempo** – wzór dla kary Kajdan `kill` | [ULTRAKILL wiki – Hard Damage](https://ultrakill.wiki.gg/wiki/Hard_Damage), [Fandom](https://ultrakill.fandom.com/wiki/Hard_Damage) |
| **Balatro / Crypt of the NecroDancer** | Campfire ×0,25 Mult za sprzedaną kartę, **reset na Bossie** (§1.1); NecroDancer: mnożnik monet rośnie z zabójstw bez zgubienia rytmu, **spada do 1 przy zgubieniu** (do ×3 po ~5 zabójstwach – słabo potwierdzone) | mnożnik, który **gubi się przy złamaniu rytmu** – nasza Passa; silnik ma być jej „pamięcią” między falami, ale **ocalenie** ma go kasować | [Balatro – Jokers](https://balatrowiki.org/w/Jokers), [biggieblog – NecroDancer](https://biggieblog.com/breaking-crypt-of-the-necrodancer-for-profit/) (słabe) |

**Wniosek:** w udanych grach „krwawy” zasób (1) napełnia się **wyłącznie** aktem agresji, (2) jest **wydawany** przez gracza w porcjach (nie tyka sam), (3) ma **pojemność**, która rośnie zakupem, (4) kara za zgubienie rytmu uderza w **zgromadzony** zasób, nie w dochód. Żadna z nich nie ma przy tym waluty = czasu życia, więc porcja czasu jako „nagroda z wybuchu” jest naszym własnym rozwiązaniem.

### 9.2 Wariant A – **Koryto** (`BLOOD TROUGH`, kod `trough`) – rekomendowany

**Idea w jednym zdaniu:** krew z Maszyn spływa rynnami posadzki (motyw jest już w `13` §2.1: „rynny z krwią”) do **Koryta** pod ścianą; każde zabójstwo z Krwią je napełnia (szybciej przy Passie), **ocalenie** je drenuje, a pełne Koryto gracz **spuszcza** – na czas, na Szał albo na Trofeum.

**Pętla (co ~1–3 min):** zabijaj → Koryto rośnie `18 / 20` (Passa ≥ 10 pompuje ×2) → `TROUGH FULL` – karta 1 z 3 (15 s, potem auto `TIME`): **`TIME`** piasek **stoi** 0:20–0:50 (jak Zatrzymana Klepsydra: Maszyny pracują, Danina leci), **`FRENZY`** wszystkie Wyroki i Próby ×1,5 tempa przez 0:30 (darmowy Szał na całą posadzkę), **`TROPHY`** +1 zwykłe Trofeum na tacę → między spustami: klik Koryta `DEEPEN · 100 BLOOD` (poziom II–IV) → Pokuta/ocalenie (także przez Spowiednika!) → `−50%` zawartości, Passa 0.

**Liczby robocze (Analityk stroi, A11–A16):**

| Parametr | Wartość robocza | Uwagi |
| --- | --- | --- |
| Napełnienie za zabójstwo **z Krwią** (Wyrok, Próba-śmierć, Kat, Seria – każda ofiara osobno) | **+1**; przy Passie ≥ 10: **+2** | zabójstwo „nic” (zła waluta) nie napełnia – ta sama zasada co Passa (`02` §2.4) |
| Krwawa Godzina (K1, co 30 s Passy na max) | dodatkowo **+5** | spina K1 z silnikiem |
| Pojemność / poziom | **20 / 30 / 40 / 50** (I–IV) | `DEEPEN` 100 / 200 / 400 Krwi; reset co życie |
| `TIME` – piasek stoi | **0:20 / 0:35 / 0:50 / 1:05** | `stop_for_ticks`, **poza limitem C3**; z kartą Zatrzymana Klepsydra sumuje się jak karty (`01` §3) albo „dłuższy wygrywa” jak Pact of Hours – Mechanik wybiera |
| `FRENZY` | ×1,5 tempa wszystkich Wyroków i Prób przez 0:30 | ten sam efekt co Szał (`machine_boost_timed`), odświeża |
| `TROPHY` | +1 zwykłe Trofeum na tacę | zlew, gdy gracz chce Haków |
| Drenaż | **ocalenie** (Pokuta, wygrana Próba, Spowiednik) → zawartość **×0,5** | wygaśnięcie Passy z braku zabójstw (przerwa między falami) **nie** drenuje – Koryto jest „pamięcią Passy” między falami |
| Auto po 15 s bez decyzji | `TIME` | lustro karty Ocalonego (Chór po 15 s) |

Szacunek dopływu: 12 zabójstw/min, Passa ≥ 10 przez połowę czasu → ~18 napełnień/min → poziom I: spust co ~67 s → 20 s stop ≈ **0,3 s/s**; poziom IV: co ~2,8 min → 65 s ≈ **0,39 s/s**. Z C3 (0,2) i Upustem razem ≈ 0,55–0,6 s/s → życie ≈ 600 / 0,4 ≈ 25 min + Lombard Ciała (750 s / 0,4) → **ok. 35–45 min przy utrzymanym tempie** – w oknie autora. 50/50 (ocalenie co ~3. ofiarę) traci połowę zawartości co 20–30 s → praktycznie nie spuszcza nigdy. Duszny: 0.

**Ekran / element Piwnicy (Grafik, Animator):** Koryto na **prawym końcu ściany** (naprzeciw Zsypu: lewo – ludzie wchodzą, prawo – krew wychodzi; rynny posadzki schodzą w tę stronę), ok. 160×120 px, poziom krwi jako wskaźnik + plakietka `TROUGH 18 / 20` i `LVL II`; przy pełnym – puls `alarm` i karta `TroughCard` w stylu `SurvivorCard` (3 przyciski z liczbami: `TIME · 0:35`, `FRENZY · 0:30`, `TROPHY`, pasek 15 s). HUD: pod kaflem Krwi, obok paska Passy, kafel `TROUGH 18/20` (symetria z `CHOIR 4 · +20/20s` pod Duszami). Krew ograniczona: Koryto z zamkniętą pokrywą, tylko wskaźnik i cyfry, bez cieczy (`_reduced`). Animator: napełnianie (3–4 klatki poziomu), spust (odpływ / para przy `TIME`), `_reduced`. Alternatywa umiejscowienia: w Hakowni (Zaplecze) – słabsza, bo niewidoczna z Piwnicy; do decyzji autora.

**Rola Próby i Kata:** Próba-śmierć napełnia jak Wyrok (Kat +10 pkt śmierci i +10 pkt Trofeum = więcej napełnień i więcej Trofeów); Spowiednik przy Próbie **drenuje** (jego ocalenia) – krwawy ma powód brać Kata, nie Spowiednika (metryka `executioner_vs_confessor_share`, `07` §7). Po Scenie: **Zamknięta Rzeźnia** zabiera Krew z Wyroków → Wyroki nie napełniają (zabójstwo bez Krwi), **Próba-śmierć zostaje jedynym karmicielem** – zgodne z K5 i `11` §3; krwawy przestawia się na Próby z Katem.

**Ryzyko (Kajdany `kill` i inne):** Tępe Ostrza (+30% cyklu Wyroków) → wolniejsze napełnianie; Wyschnięte Żyły tną C3, ale Koryto jest poza C3 – żeby kara trafiała w styl (A8), **propozycja**: Wyschnięte Żyły dodatkowo „Koryto napełnia się ×0,5” (zmiana opisu Kajdan – Projektant) **albo** 13. Kajdany `kill` **Zatkane Koryto** (`CLOGGED TROUGH`: `TIME` ×0,5) – zmienia pulę D31/D125 → decyzja autora. Nieskończone życie: Koryto + cap C3 30 s/min (węzeł ŁAŃCUCH OKUPU) + Okup 40% = ryzyko A7 – argument za **P-095 C** (cap 15, węzeł tylko Okup). Przecieki Dusz bez ocaleń (Granat w Próbie 25%, Pact of Flesh +5 Dusz/zabójstwo, Prasa Krwi) pozwalają kupić Okup bez drenażu – Analityk sprawdza botem „Granat + Pact of Flesh + Okup”.

**Domena:** Mechanik – `TroughSystem` (`RefCounted`, tick po `ResolveSystem`), zdarzenia `trough_changed {fill, cap, level, reason}`, `trough_full`, `trough_tapped {choice, sand_s}`, `trough_drained {by: spare}`, akcje `trough_tap {choice}`, `trough_deepen`, staty `trough_fill_per_kill`, `trough_streak_fill`, `trough_drain_mult`, liczby w `balance.json → trough.*`; Projektant perków – teksty EN/PL, poziomy jako dane, ewentualnie węzeł/perk („Koryto startuje na poziomie II”, Łaska „Szczelne Koryto: drenaż ×0,75”), Kajdany; Grafik – element Piwnicy, `TroughCard`, kafel HUD, `_reduced`; Animator – napełnianie/spust; Analityk – A11–A16. **Wpływ × koszt: wysoki × średni** (zakres jak Chór w M6: system + element + karta + kafel).

### 9.3 Wariant B – **Wędzenie Trofeów** (`CURING`, kod `trophy_cure`)

**Idea:** Haki stają się silnikiem: Trofeum wiszące na Haku **dojrzewa** z każdym zabójstwem z Krwią (jak Ritual Dagger) – `FRESH` (+5%, dziś) → `CURED` (+10%) → `DRIED` (+15%); **ocalenie cofa wszystkie wiszące o jeden stopień**. Spalenie w Piecu daje czas zależny od stopnia: `FRESH` +0:10 w C3 (dziś), `CURED` **+0:30 poza C3**, `DRIED` **+1:00 poza C3**. Gracz trzyma Trofea dla mnożnika albo „zbiera żniwa” na czas – i ryzykuje, że jedna Pokuta zetnie stopnie.

**Pętla (co ~5–8 min):** Trofeum (Próba z Katem 40–70%) → `HANG` → licznik `TALLY 23 / 30` pod Hakiem → `CURED` → trzymać do `DRIED` (90) czy spalić teraz? → ocalenie → wszystko o stopień w dół.

**Liczby robocze:** progi 30 / 90 zabójstw (ROBOCZE; licznik wspólny – każde zabójstwo liczy się każdemu wiszącemu); max 5 Haków = do +75% Krwi (dziś +25%; z Passą +100% i Katem suma ×2,9 – Krew rośnie, ale Krew → czas tylko przez Upust, więc nie grozi nieskończonym życiem); auto-spalenie przy pełnej tacy bez zmian (`FRESH`). Dopływ czasu: `DRIED` za 90 zabójstw ≈ 7,5 min → 60 s / 7,5 min ≈ 0,13 s/s na Hak; **5 Haków dojrzewa naraz** → „spal wszystko” = 5 min co 7,5 min = 0,67 s/s – za dużo, jeśli gracz cyklicznie wiesza i pali. Hamulec do wyboru: progi rosną z numerem Haka (30/90, 40/120, 50/150…) **albo** Piec „stygnie” (jedno spalenie poza C3 na 60 s) – Mechanik/Analityk.

**Ekran:** Hakownia (Zaplecze) – Trofea na belce ciemnieją (3 sprite'y stopnia, `_reduced` bez ociekania), pod Hakiem `TOOTH · CURED +10% · 61/90`; kafel HUD pod Krwią `HOOKS 3/5 · CURED 2`. Widoczność w Piwnicy słaba (tylko kafel) – minus wobec briefu „widoczny element Piwnicy”.

**Rola Próby i Kata:** Próba to fabryka Trofeów (30/40/60% + Kat 10 pkt), a jej zabójstwa liczą się do dojrzewania; po Zamkniętej Rzeźni Trofea z Prób i licznik z Prób działają dalej. **Ryzyko:** Tępe Ostrza spowalniają licznik; Wyschnięte Żyły tną tylko `FRESH` (w C3) – `CURED`/`DRIED` poza C3 omijają karę (jak w A – do decyzji). Degeneracja „nigdy nie palę” (sam mnożnik) jest OK – to też decyzja; metryka `trophy_hang_vs_burn` (`08` §7).

**Domena:** Mechanik – rozszerzenie `TrophySystem` (`cure_stage`, `tally`, `trophy_cured`, `trophy_uncured {by: spare}`), Piec poza C3 dla stopni ≥ II (`burn_kill_capped` per stopień); Projektant – progi, teksty, opisy Haków; Grafik – 3 stany Trofeum, licznik pod Hakiem, kafel; Animator – ciemnienie, `_reduced`. **Wpływ × koszt: średni × niski** – najtańszy, dobry jako **dodatek** do A (decyzja osobna), za słaby jako jedyny silnik (brak elementu Piwnicy, czas w rzadkich dużych porcjach).

### 9.4 Wariant C – **Dług Krwi** (`BLOOD DEBT`, kod `blood_debt`)

**Idea:** demon-wierzyciel pożycza **czas teraz za trupy później** (Dead Cells Curse, nasz Pakt Pożyczka u Demona): na Ladzie `BLOOD DEBT · +0:45 NOW · 20 KILLS IN 2:00`. Na ścianie Piwnicy pojawiają się **karby** `DEBT 7 / 20 · 1:32`. Spłacisz – dług znika, następny jest większy; nie spłacisz **albo ocalisz kogokolwiek** – demon ściąga z nawiązką.

**Pętla (co ~2–4 min):** Lada → `BLOOD DEBT` → +0:45 → zabijaj (Krwawa Godzina liczy ×2) → spłata: `DEBT PAID` (+1 Trofeum, odblokowany stopień II: `+1:00 · 30 KILLS IN 2:30` … do V: `+1:30 · 50 / 3:30`) → brak spłaty / ocalenie: piasek ×1,5 przez 1:00 (≈ −30 s) i stopień −1 (ROBOCZE). Dopływ przy spłacie na stopniu III ≈ 45 s / 2,5 min ≈ 0,3 s/s; cel udział spłat 60–80% (inaczej darmowy czas albo pułapka).

**Ekran:** karby na ścianie między pierścieniami a prawym panelem (gore: nacięcia w tynku / krwi), żeton pod klepsydrą `DEBT 7/20 · 1:32` (jak `DEMON'S LOAN −2:30 IN 2:59`), pozycja Lady w dziale Krew. Krew ograniczona: karby kredą.

**Rola Próby i Kata:** zabójstwa Kata i Próby-śmierci liczą się; Spowiednik = zerwanie; po Zamkniętej Rzeźni dług spłacalny tylko Próbami (kontyngent trzeba wtedy obniżyć – `11` §3 ROBOCZE). **Ryzyko:** Tępe Ostrza utrudniają kontyngent (A8 w styl – dobrze); Lichwa +25% podnosi kontyngent (economy); pokusa pętli „pożyczka na pożyczkę” – limit jednego długu naraz. To **nie** jest hazard (bez RNG, liczby jawne – F9), ale najbliżej P2 (Ruletka o lata) klimatem – stawką jest piasek, nie Lata (feedback 14.11: bez Lat za Krew).

**Domena:** Mechanik – `DebtSystem`, pozycja Lady, zdarzenia `debt_taken/paid/failed`, flaga zerwania na `victim_spared`; Projektant – stopnie, teksty demona; Grafik – karby, żeton, karta Lady. **Wpływ × koszt: średni × średni.** Trwały i rosnący tylko przez stopnie – to bardziej **kontrakt powtarzalny** niż budowla; najmocniejszy w osi „ryzyko” i w fikcji wierzyciela. Rekomendacja: **nie teraz**, zachować jako Pakt/pozycję Lady po pomiarze A.

### 9.5 Porównanie i rekomendacja

| Kryterium | A Koryto | B Wędzenie | C Dług Krwi |
| --- | --- | --- | --- |
| (a) skalowanie 30–45 min, odczucie ≠ Chór | **tempo + mnożnik (Passa ×2) + wybuch na komendę**; rośnie poziomem i tempem zabójstw | mnożnik rosnący per zabójstwo + decyzja trzymaj/spal (ryzyko) | ryzyko + tempo; rośnie stopniami |
| (b) wyłączność vs 50/50 | **ocalenie ×0,5 zawartości** – 50/50 nie spuszcza; przerwy między falami nie karzą | ocalenie −1 stopień wszystkim | ocalenie = zerwanie długu |
| (c) istniejące elementy | rynny posadzki, Szał (opcja), Trofeum (opcja), Passa, K1, Kat, Lombard obok | Haki, Piec, Trofea, Kat, Passa | Lada, Pakt Pożyczka, Passa/K1, Kat |
| (d) czas | **porcje `stop_for_ticks` poza C3, własny rytm (łatwy cap)** | rzadkie duże porcje poza C3 (trudniejszy cap) | pożyczka z góry (kontyngent) |
| Próba / Kat | Próba-śmierć karmi; po Zamkniętej Rzeźni jedyny karmiciel; Kat +, Spowiednik − | fabryka Trofeów + licznik | kontyngent z Prób po Scenie |
| Kajdany `kill` | Tępe Ostrza tak; Wyschnięte Żyły – dopisać wpływ (decyzja) | jw. | Tępe Ostrza utrudniają spłatę |
| Widoczny element Piwnicy | **tak (ściana, prawy koniec)** | nie (Hakownia) | karby na ścianie |
| Wpływ × koszt | **wysoki × średni** | średni × niski | średni × średni |
| Nieskończone życie (A7) | średnie – własny rytm, cap przez pojemność | wysokie przy „spal wszystko” | średnie – limit jednego długu |

**Rekomendacja: Wariant A (Koryto).** Jedyny, który spełnia wszystkie cztery warunki naraz i jest lustrem Chóru (zakup poziomów za Krew ↔ miejsca za Dusze; karta 1 z 3 ↔ karta Ocalonego; kafel pod Krwią ↔ kafel pod Duszami), a jednocześnie czuje się inaczej: **Chór tyka, Koryto się napełnia i wybucha**. B warto rozważyć osobno jako tani dodatek (Piec poza C3 dla `CURED`/`DRIED`), C odłożyć jako późniejszy Pakt.

### 9.6 Kryteria dla Analityka (uzupełnienie A1–A10)

| # | Kryterium (bot krwawy / 50/50 / duszny, konto późne) | Cel (robocze) | Alarm |
| --- | --- | --- | --- |
| A11 | długość życia krwawego (`life_time_s`) | mediana **30–45 min**, ≥ 50% żyć ≥ 30 min | < 25 min (silnik za słaby) / > 60 min (za mocny) |
| A12 | udział silnika w dopływie piasku (`sand_added_by_source trough`, `01` §7) | krwawy **25–40%**; 50/50 < 10%; duszny ≈ 0 | krwawy > 50% (monokultura) / 50/50 > 20% (wyłączność nie działa) |
| A13 | `trough_taps_per_life`, `trough_drain_share` | krwawy ≥ 8 spustów; 50/50 ≤ 2; u 50/50 drenaż > 50% napełnień | 50/50 ≥ 50% spustów krwawego |
| A14 | saldo piasku (A7) także bot „Granat + Pact of Flesh + Okup 40% + cap 30” | < 0 w 100% przebiegów | ≥ −0,1 s/s |
| A15 | Kajdany `kill` → spadek spustów (`shackle_impact`) | 15–40% po Tępych Ostrzach; po Zamkniętej Rzeźni krwawy z Próbami ≥ 1 spust / 5 min | < 5% (kara nie trafia) / 0 spustów po Scenie (finał zabija styl – A9) |
| A16 | podział wyboru `TIME / FRENZY / TROPHY` (`trough_tapped.choice`) | żadna opcja > 70%, auto (`timeout`) < 30% | jedna opcja > 85% (dwie martwe) |

Dla B: `cure_stage_share`, `burn_by_stage`, `trophy_hang_vs_burn`; dla C: `debt_success_rate` 60–80%, `debt_fail_by_spare_share`.

### 9.7 Czego nie kopiować i uczciwość

- **Hollow Knight „Soul leak” przy obrażeniach / ULTRAKILL hard damage jako kara losowa** – u nas drenaż tylko za **decyzję** gracza (ocalenie), nie za los.
- **Dead Cells Curse „jedno trafienie zabija”** – śmierć natychmiastowa z silnika nie; kara w C to piasek z liczbą przed decyzją.
- **Doom „jedyna droga = agresja”** – u nas Koryto to silnik krwawego, nie obowiązek; duszny i 50/50 mają swoje (Chór, elastyczność).
- Wszystkie opcje spustu i ceny poziomów liczbami przed decyzją (F9); brak RNG w A i C; `TROPHY` daje pewne Trofeum. Nic nie sprzedaje Lat za Krew (feedback 14.11). Presja „spuść teraz” wynika z pełnego Koryta i 15 s auto – reguła gry, nie UI.
- Nazwy zakazane ominięte: nie „Rzeźnia” (odrzucona przy Lombardzie), nie „Rynna” jako bufor (§11), nie „Cysterna/CISTERN” (stary keystone), nie „Kontrakt”, nie „Kostnica” (P9). **Koryto / Wędzenie / Dług Krwi** to propozycje – wpisuje Kustosz.

### 9.8 Do decyzji autora (§9)

1. **Wariant:** A (rekomendacja) – i czy B wchodzi równolegle jako tani dodatek (Piec poza C3 dla stopni ≥ II), czy dopiero po pomiarze A.
2. **Nazwa i miejsce Koryta:** `BLOOD TROUGH` na prawym końcu ściany Piwnicy (naprzeciw Zsypu) vs w Hakowni; alternatywy nazwy: „Misa Krwi” / `BLOOD BASIN`.
3. **Opcje spustu:** 3 (`TIME / FRENZY / TROPHY`) czy 2 (`TIME / FRENZY`); auto po 15 s → `TIME`.
4. **Drenaż przy ocaleniu:** ×0,5 (rekomendacja – 50/50 nadal „czuje” Koryto, ale go nie używa) czy do zera (twardsza wyłączność).
5. **Kajdany:** czy Wyschnięte Żyły mają tłumić też Koryto (zmiana opisu), czy pula dostaje 13. Kajdany `kill` „Zatkane Koryto” (zmienia D31/D125).
6. **P-095 C** – z Koryciem poza C3 argument za capem 15 i węzłem tylko dla Okupu rośnie (A14).
7. **Wariant C** – zachować jako późniejszy Pakt / pozycję Lady (nowa decyzja, nie POZA_MVP) czy odrzucić.
8. **POZA_MVP:** nic z P1–P29 nie wraca; Koryto ≠ Kostnica (P9: Złom z ciał), ≠ wymiana walut (P12), ≠ Ruletka (P2).

### 9.9 Źródła §9

Hollow Knight: [Fextralife – Soul](https://hollowknight.wiki.fextralife.com/Soul) · [Soul Vessel](https://hollowknight.wiki.fextralife.com/Soul+Vessel) · [saschb2b – soul and focus](https://saschb2b.github.io/game-mechanics/games/hollow-knight/soul-and-focus) · [hollowknight.wiki – Soul](https://hollowknight.wiki/w/Soul) (blokuje fetch) · Doom Eternal: [Game Developer – aggressive resource management](https://www.gamedeveloper.com/design/the-aggressive-resource-management-of-i-doom-eternal-i-) · [Doom Wiki – Chainsaw](https://doom.fandom.com/wiki/Chainsaw/Doom_Eternal) · Dead Cells: [Curse](https://deadcells.wiki.gg/wiki/Curse) · Slay the Spire: [Ritual Dagger](https://slaythespire.wiki.gg/wiki/Ritual_Dagger) · ULTRAKILL: [Hard Damage (wiki.gg)](https://ultrakill.wiki.gg/wiki/Hard_Damage) · [Fandom](https://ultrakill.fandom.com/wiki/Hard_Damage) · Crypt of the NecroDancer: [Wikipedia](https://en.wikipedia.org/wiki/Crypt_of_the_NecroDancer) · [biggieblog](https://biggieblog.com/breaking-crypt-of-the-necrodancer-for-profit/) (słabe).

**Niepotwierdzone:** liczby Soul (11/cios, 33 Focus, 3 × 33) – z fragmentów wyszukiwarki, wiki blokują fetch (403/401/402); NecroDancer cap ×3 po 5 zabójstwach – jeden blog; Doom: czy piła odnawia paliwo czasem czy licznikiem – źródła się różnią (nieistotne dla wniosku).

_Historia: 2026-11-15 – pierwsza wersja (zlecenie autora: rozgraniczyć run krwawy i duszny); 2026-11-15 (wieczór) – §9 Silnik krwawego po decyzji P-099 (Koryto / Wędzenie / Dług Krwi, rekomendacja A)._
