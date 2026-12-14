# Slots & Diapers – co dzieje się w mid game i co z tego dla nas

Wersja do oglądania (ze zrzutami ze Steam i wykresami odbioru): `2026-11-30_slots_diapers_mid_game.html` (ten sam katalog; otworzyć w przeglądarce).

Data: 2026-11-30. Zlecenie autora (bezpośrednio): „patrząc na Slots & Diapers – co tam się dzieje ciekawego w mid game i co my byśmy mogli dodać, aby było lepiej”. Odbiorcy: autor (§6, §8), Mechanik, Projektant perków, Grafik, Analityk. Karta gry: `../gry/slots-and-diapers.md` (uzupełniona 30.11).

Kanon: `docs/DECYZJE.md`. Nic poniżej nie jest decyzją – propozycje w §6 mają status wobec kanonu i czekają na autora. Uwaga: w repozytorium są trzy wersje gry (main, worktree `dynamika`, worktree `nowa`; porównanie `2026-11-28_porownanie_wersji.md`). Propozycje piszę w pojęciach kanonu z `main`; tam, gdzie pasują tylko do jednej wersji, zaznaczam.

---

## 1. Pytanie i dlaczego jest ważne

Slots & Diapers (Parodie Games, Steam 3.06.2026, 88 % z 606 recenzji) to incremental z kasynem i prestiżem – najbliższy nam tytuł z listy startowej pod względem „automaty + reset + drzewko perma + boostery”. Interesuje nas **mid game**, bo to tam nasza gra ma zmierzony problem: po 10. minucie życia liczba decyzji spada o 21–44 % (`balans/raporty/2026-11-22-uproszczenie/notatka.md`), wynik jest dwumodalny (śmierć w 10–17 min albo „śnieżka” – P-111), Kajdany tylko zabierają (P-120), a w starym koncepcie zastój zaczynał się dokładnie wtedy, gdy kończyło się kupowalne drzewo (archiwum `perki_m6.md`: „zastój od życia 14–15”). Slots & Diapers ma **ten sam typ problemu** – 24 recenzje mówią, że „prestiż psuje się w połowie gry” – więc warto zobaczyć zarówno, co ich mid game robi dobrze, jak i gdzie pęka.

Definicje na potrzeby raportu:
- **S&D mid game** = po 2–3 Rebootach, 4–10+ RAM na Reboot (poradnik dq7reimagined), czyli godzina 1–3 z ok. 4,5 h do końca (VaporLens).
- **Nasz mid game** = w życiu: między pierwszymi Kajdanami (ok. 9–10 min, pomiar 14.11) a Sceną Demona; w kampanii: życia 5–15, gdy Drzewo Blizn jest w połowie kupione (D72: całe drzewo w 15–17 dobrych życiach).

## 2. Jak zbudowany jest mid game Slots & Diapers (fakty)

Źródła: [poradnik Reboot](https://dq7reimagined.com/slots-and-diapers/reboot-ram-guide/), [poradnik perma-skilli](https://dq7reimagined.com/slots-and-diapers/best-perma-skills/), [Steam](https://store.steampowered.com/app/4409870), [patch notes](https://steamcommunity.com/app/4409870/allnews/), [devlog Remodeling](https://parodiegames.itch.io/slots-diapers/devlog/1412691/new-content-remodeling-the-managers-dashboard), [devlog QoL v0.0.67](https://parodiegames.itch.io/slots-diapers/devlog/1461614/-demo-update-v0067-the-quality-of-life-patch), [VaporLens](https://vaporlens.app/app/4409870/slots_diapers), [recenzje Steam](https://steamcommunity.com/app/4409870/reviews/?browsefilter=toprated), [incrementaldb](https://www.incrementaldb.com/game/slots-diapers).

### 2.1 Szkielet faz

| Faza | Co robi gracz | Bramka | Źródło |
| --- | --- | --- | --- |
| Early | korba → Cherry Machines → pierwsi seniorzy (automatyzują, potrzebują krzesła i pieluchy) | **50K Chips** odsłania przycisk Reboot (bramka, nie sygnał do resetu) | poradnik Reboot |
| Reboot 1–3 | 1–3 RAM, potem 2–5, 3–6; zakupy: Rebirth +25 % (1), Cherry Legend I (1), Addicted I (1), Adrenaline (1), Blueprints: Cherry (2), Perma Cherry (3) | „kolejny run ma dojść do tego samego punktu szybciej” | poradnik Reboot |
| **Mid** | 4–10+ RAM na Reboot; Double Down 25 % (4), The Bingo Legend → Whale Gambler (4), Floor Master (5); **CraptoMachine** (druga maszyna na drugą walutę), zdrapki, Remodeling, Jackpot Frenzy | RAM staje się „głównym wąskim gardłem” | poradniki, patch 25.08 |
| Late | All In (maszyna finałowa, „The Truth is Out There”), osiągnięcia The 1 %, Stinking Rich (100B), Crapto Grand (jackpot 15×), Crapto Royale (100 000 Craptocurrency na spiny) | 30 osiągnięć | poradnik, wątki Steam |

Pełna wersja: 45+ umiejętności w drzewku, demo 9 (incrementaldb). Ukończenie ok. 4,5 h, fabuła 3 h, endgame 8 h, typowa sesja 3 h (VaporLens).

### 2.2 Co mid game dodaje – siedem rzeczy

1. **Druga maszyna na drugą walutę, odblokowana prestiżem.** CraptoMachine otwiera się po Reboocie i przyjmuje **Craptocurrency** – produkt uboczny seniorów („mishaps”; High Fiber 2 RAM: „seniorzy srają o 50 % częściej”). Spin kosztuje np. 200 Craptocurrency; Crapto X5 (1 RAM) dodaje środkową linię i 5 slotów. Wypłaca bilety kosmetyczne i daje osobne jackpoty (Crapto Grand). *Wniosek:* mid game nie jest „większą liczbą”, tylko **nową podpętlą z własnym wejściem i wyjściem**, zasilaną odpadem z warstwy automatyzacji.
2. **Nadmiar → loteria.** Od 25.08.2026 nadmiarowe bilety kosmetyczne zamienia się na **zdrapki** (5 poziomów, odblokowane w drzewku Reboot; „po odblokowaniu wszystkich kosmetyków bilety dalej wypadają”). Zdrapki dają „instant cash bursts, rare currencies” i wzmocnienia postępu. *Wniosek:* twórcy dopisali ujście dla waluty, która w mid game zaczynała się piętrzyć – dokładnie problem, który Analityk zmierzył u nas (13 mln Krwi bez czego kupić).
3. **Drabina „co zostaje po resecie”.** Blueprints: Cherry (2 RAM – zostają ulepszenia), Perma Cherry (3 – zostają maszyny), Floor Master (5 – zostają ulepszenia kursora). Prestiż kupuje **skrócenie odbudowy**, warstwa po warstwie. Poradnik ostrzega: „zachowywanie słabych ulepszeń zbyt wcześnie” to pułapka.
4. **Zrywy dla aktywnego gracza.** Seniorzy zasypiają (wnioskuję z Adrenaline: „zebranie RAM budzi wszystkich”, Smelling Salts: „obudzenie gamblera daje 300 % prędkości przez 15 s”, wątek Steam „Auto Wake up”); **Jackpot Frenzy** – zdarzenie z ikoną „Affordable” (v0.0.67); boostery czasowe za Craptocurrency; Whale Gambler (Bingo Legend) – senior z wyższym szczęściem, „gra nie pokazuje wzoru”.
5. **Remodeling** – po odblokowaniu w sklepie ulepszeń można podnieść dowolną maszynę i przestawić (v0.0.67: także na zajęte miejsce, zamiana). VaporLens: gra „staje się bardzo wciągająca dopiero po odblokowaniu kluczowych ulepszeń, zwłaszcza remodelingu”; „czynnik odblokowujący zakup”.
6. **Manager's Dashboard („Command Center”)** – podgląd pasywnych umiejętności, łączne żetony, **postęp ekstrakcji RAM** i **odległość do następnego osiągnięcia**; zakładka Stats z **szansami i wypłatami maszyn po ulepszeniach** (v0.0.67).
7. **Trzy tryby tempa** (v0.0.67): Dopamine Seekers (szybko), Normal Experience, Clicker Addicts (dla klikających). Sześciu recenzentów poleca tryb łatwy „żeby ominąć problemy z tempem”.

### 2.3 Gdzie mid game pęka (odbiór)

VaporLens (liczniki wzmianek): wciągająca pętla 99, humor 77, progresja 74 – vs. **powtarzalna pętla 46**, grind osiągnięć 34, **„zepsuty prestiż i progresja” 24**, ból dłoni 22, nieistotna fabuła/kosmetyki 19.

| Skarga | Treść | Źródło |
| --- | --- | --- |
| Prestiż psuje się w połowie | „The prestige mechanic breaks around midway”; „rzadkie zasoby zbyt szybko stają się obfite” – znika zastrzyk z RAM | VaporLens |
| Klif resetu | po pewnym czasie „rośnie cliff”, Reboot przestaje się opłacać; jednocześnie „Why are the odds for ram so crazy low in the slots?” | recenzja Xsist-iwnl- (3,5 h, 5/10) |
| Zużywalne tracą sens | „later upgrades like diapers become obsolete fast” | VaporLens |
| Brak sprzedaży | maszyn kupionych po rebirth nie da się sprzedać ani usunąć – gracz zrestartował zapis, „far less engaging” | recenzja Sybarine (8,6 h) |
| Powtarzalność od 30 min | „becomes very repetitive after the first 30 minutes”, brak automatyzacji części czynności (wątek „automate ticket scratching?”), **wizualia nie zmieniają się w pętli prestiżu** | VaporLens, wątki |
| Klikanie | „people just click all the powerups”; ból dłoni 22 wzmianki | recenzje |
| Osiągnięcia | 29 osiągnięć w 5 h, 30. kolejne 3 h – „sztuczne wydłużanie” | recenzja Stardust |
| Ceny late | „All in costs too much” | wątek Steam |

Jak reagowali twórcy: demo – „Cherry Nerf & Economy Overhaul” (27.02: Cherry „significantly unbalanced (and admittedly broken)”, Bell/Diamond droższe, **Reboot droższy i bardziej widoczny przycisk**); po premierze – **głosowanie społeczności** (17–29.06, 1 857 głosów: Scratch-Off 743 / Endgame Challenges 608 / RAM-Jack 506) i wdrożenie zwycięzcy 25.08; poprawki pamięci, Steam Deck, mobile (1.10).

*Wniosek ogólny:* mid game S&D trzyma się na **nowej podpętli (Crapto) + rzadkim zdarzeniu (Mega Jackpot → RAM)**. Pęka, gdy (a) rzadkie przestaje być rzadkie, (b) drabina „zostaje po resecie” zjada powód do resetu, (c) nic nie zmienia się w obrazie i w czynnościach między resetami.

## 3. Porównanie z innymi grami (ten sam problem: „środek runu”)

| Gra | Co odblokowuje środek | Co działa | Co nie działa | Źródło |
| --- | --- | --- | --- | --- |
| Slots & Diapers | CraptoMachine po Reboocie, zdrapki z nadmiaru, Remodeling | nowa podpętla, ujście nadmiaru, swoboda ułożenia | RAM obfite → prestiż bez sensu; zużywalne martwe | jw. |
| Balatro | ante 1–8, Boss Blind co 3 rundy, vouchery (jeden na ante) | każdy akt = nowy warunek + jeden stały zakup | – | `../gry/balatro.md` |
| CloverPit | termin co 3 rundy, telefon 1 z 3 po terminie, Czerwony Guzik z ładunkami | punkt kontrolny jest **transakcją** (dług ↑, wybór do gracza) | Hard Mode 2× (patch 1.2–1.3 złagodził) | `../gry/cloverpit.md` |
| Cookie Clicker | Golden Cookie co ~5–13 min, Wrinklery, Sugar Lumps po 1e9 | środek dostaje **zdarzenie na klik** i wolną walutę (lumps 1/dobę) | – | `../gry/…` w `2026-11-22_notatki_autora_analiza.md` |
| Luck be a Landlord | czynsz rośnie 25 → 777 i rzadnie (5 → 10 spinów) | presja rośnie, ale dostaje więcej oddechu | – | `../gry/luck-be-a-landlord.md` |
| Dome Keeper | cykl fal, gadżety z reliktów, Resource Converter | środek = nowy przetwornik zasobu | – | `../gry/dome-keeper.md` |

Wzorzec, który powtarza się w udanych środkach gry: **środek = nowy zamiennik (przetwornik) + nowy warunek**, a nie większy mnożnik. Czego unikają: zużywalnych, które przestają skalować; waluty bez ujścia; punktu kontrolnego, który tylko zabiera.

## 4. Nasz mid game dziś – gdzie jesteśmy (z dokumentów, nie z nowych pomiarów)

- **Pierwsze Kajdany ok. 9–10 min** (regresja 14.11), potem 6 etapów 20/40/55/70/80/90 % (D244) – każdy **zabiera** (P-120: „Kajdany tylko zabierają, progres w Latach nie kupuje czasu”).
- **Spadek rytmu po 10 min** −21–44 % decyzji (notatka 22.11); **śnieżka** 50/50 z `progress_mult` ×2,44/20 min (P-111); **Krew bez ujścia** w długim życiu (13 mln).
- **Oferta Schematu** co ~10 min („życie 20 min – 2 oferty, 10 min – jedna”, `mechaniki/09`).
- **Danina** co 90 s (−5 s / 10 Lat, min 60 s) = podatek, +2 Lata (D225/D227).
- Mamy odpowiedniki S&D: Reboot ↔ śmierć + Blizny; RAM ↔ Blizny (ale z każdego życia, D6 – bez „crazy low odds”); seniorzy ↔ Kat/Spowiednik; CraptoMachine ↔ Próba / Alembik; Remodeling ↔ brak (siatka, pierwsza wolna komórka – D263–D265; swobodne ustawianie „nie wraca”, D204, P-114 pkt 7); Dashboard ↔ pasek Lat z kreskami Kajdan (`YearsStripJ4`) + plakietka Daniny; Stats z szansami ↔ opis Maszyny z liczbami w Warsztacie (ebe9815) + F9.

## 5. Wzorce z S&D do przełożenia

- **W1 Środek otwiera podpętlę, nie liczbę.** CraptoMachine = nowe wejście (odpad) i nowe wyjście (bilety, zdrapki).
- **W2 Nadmiar ma ujście z wbudowaną losowością.** Zdrapki za nadmiar biletów – ujście, które samo jest mikro-zdarzeniem.
- **W3 Zryw na klik z odnawianym ładunkiem.** Budzenie seniora +300 %/15 s; Jackpot Frenzy – krótki, nazwany, z początkiem i końcem.
- **W4 Widoczna odległość do następnej rzeczy.** Dashboard: postęp ekstrakcji RAM i odległość do osiągnięcia.
- **W5 Tempo jako tryb, nie tylko trudność.** Trzy tryby + „easy, by ominąć tempo”.
- **Antywzorzec A1:** rzadkie → obfite (RAM). **A2:** zużywalne, które wypada z użycia (pieluchy). **A3:** „zostaje po resecie” aż nie ma co odbudowywać. **A4:** bez sprzedaży/usuwania. **A5:** ten sam obraz w każdej pętli.

## 6. Dla naszej gry – propozycje

Ocena: **wpływ × koszt** (niski / średni / wysoki). Status wobec kanonu w nawiasie.

| # | Propozycja | Z czego | Kogo dotyczy | Status | Ryzyko | Wpływ × koszt |
| --- | --- | --- | --- | --- | --- | --- |
| **M1** | **Kajdany jako transakcja z kluczem.** Przy etapie 2 (40 %) i 4 (70 %) demon, zakładając Kajdany, **otwiera** coś naraz: pomieszczenie Zaplecza albo Schemat poza drzewkiem (np. Alembik otwiera się dopiero z Kajdanami, nie z Lady). Gracz dostaje „nowe wejście/wyjście” dokładnie wtedy, gdy rytm spada. | W1 (CraptoMachine po Reboocie) + P-120 R1 („akt = transakcja”) | Mechanik (`ShackleSystem` → odblokowanie), Projektant perków (który pokój/Schemat przy którym etapie), Grafik (ekran Kajdan: „demon daje i zabiera”) | **nowa decyzja** – zmienia L4/`mechaniki/11` §2.6 (Kajdany dziś tylko zabierają); sąsiaduje z P-120 R1 | gracz może **celowo** gnać w Lata po klucz – trzeba, by klucz nie wart był więcej niż Kajdany (Analityk) | **wysoki × średni** |
| **M2** | **Ujście nadmiaru z losem: „Lichwa”.** Gdy Krew przekracza N sekund dochodu (próg z pomiaru Analityka), Lada odsłania pozycję o rosnącej cenie, która **zamienia nadmiar na Próbę**: np. 50/50 „Krew → Lata −1 albo piasek +30 s”, szanse liczbami (F9). To nasza „zdrapka z nadmiaru”. | W2 (zdrapki za nadmiar) | Mechanik (pozycja Lady z progiem), Analityk (próg N, czy ujście nie karmi śnieżki), Grafik (jedna pozycja) | mieści się w MVP (Lada istnieje, T3 Nadpłata Daniny i Upust to podobne ujścia; różni się losem) ; **uwaga D228** – zwrot piasku skończony i capowany | kolejne ujście piasku = ryzyko śnieżki; dlatego cap i rosnąca cena | **średni × niski** |
| **M3** | **Bat na Kata / Sól dla Spowiednika** – klik w pomocnika: 10 s ×2 tempa, **jeden ładunek odnawiany Daniną** (wzorzec guzika z ładunkiem z raportu 23.11, W7). Daje aktywnemu graczowi „zryw” w środku życia bez klikania na okrągło. | W3 (Smelling Salts +300 %/15 s; Jackpot Frenzy) | Mechanik (akcja `spur_helper`), Grafik/Animator (klatka „smagnięcia”), Analityk (czy pomocnik nie staje się jedyną dźwignią) | mieści się w MVP (pomocnicy istnieją; ładunek = nowy stat) | ból dłoni z S&D (22 wzmianki) – dlatego ładunek, nie spam | **średni × niski** |
| **M4** | **Wiersz „następne”** w panelu: „Kajdany za N Lat → [co otworzą]” (jeśli M1) i „oferta Schematu za m:ss”. Pasek Lat już jest – brakuje **nazwania**, co nadchodzi. | W4 (Dashboard: odległość do osiągnięcia, postęp ekstrakcji RAM) | Grafik (jedna linia w panelu), Mechanik (`next_offer_s` już w stanie) | mieści się w MVP | zero – informacja | **niski × niski** |
| **M5** | **Zmiana obrazu per etap Kajdan.** Każdy z 6 etapów Niepokoju zmienia coś widocznego w Piwnicy na stałe do końca życia (światło świec, łańcuch na Zsypie, demon bliżej Lady). S&D traci graczy, bo „wizualia nie zmieniają się w pętli”. | A5 | Grafik (6 wariantów nakładki), Animator (1–2 pętle) | mieści się w MVP (D245 fazy demona 1–3 już istnieją – rozszerzyć do 6) | koszt grafiki; ilustracja v3 ułatwia nakładki | **średni × średni** |
| **M6** | **Szanse i wypłata „na minutę” w Warsztacie** – obok opisu Maszyny z liczbami dodać **oczekiwaną Krew/Dusze na minutę z obecnym drzewkiem** i po ulepszeniu. S&D dodał to w v0.0.67 jako QoL; u nas to wprost F9. | Stats tab v0.0.67 | Mechanik (funkcja oczekiwanej wartości z `StatLayer`), Grafik (dwie liczby) | mieści się w MVP | liczba może zdradzać za dużo? – nie, F9 wymaga jawności | **niski × niski** |
| **M7** | **Tryby tempa** (nie trudności): „Spokojny / Zwykły / Gorączka” = mnożnik odpływu piasku i interwału fal, z osobnym rankingiem/bez Blizn ×1. S&D ma 3 tryby; 6 recenzentów wybrało łatwy, by przejść przez środek. | W5 | Mechanik (`drain_mult`, `wave_interval_mult` w `balance.json`), Analityk (czy tryb nie łamie D228), Kustosz (nazwy) | **nowa decyzja** (dotyka D7 celów czasowych i Kręgów jako jedynej trudności) | dwa tryby = dwa balansy; dlatego tylko mnożniki, bez zmian treści | **średni × niski** |
| **M8** | **Przestawianie Maszyn jako odblokowanie w środku życia** („Remodeling”): węzeł drzewka albo Schemat „Dźwig” – pozwala zamienić dwie Maszyny miejscami (nie swobodne ustawianie). Ma sens tylko razem z perkami sąsiedztwa (P-114 pkt 7). | Remodeling = „przełom” wg recenzji | Mechanik (`swap_machines`), Grafik (chwyt/upuszczenie) | **dotyka D204 / P-114 pkt 7** (swobodne ustawianie „nie wraca”; zamiana miejscami to mniej) – tylko do decyzji | bez perków sąsiedztwa przestawianie nic nie znaczy (Ballionaire: „piny nie mają znaczenia”) | **średni × średni** (wysoki, jeśli bez sąsiedztwa) |

Kolejność, gdybym miał wybierać: **M1 → M4 → M2 → M3 → M5**, M6 przy okazji Warsztatu, M7 i M8 jako pytania.

## 7. Co możemy zrobić inaczej niż S&D (i inne)

1. **Prestiż z każdego życia, nie z rzadkiego jackpota.** S&D pęka, bo RAM ma „crazy low odds”, a potem staje się obfity. U nas Blizny płyną z każdego życia (D6) – ryzyko A1 jest u nas odwrotne: Blizny **za łatwe** (uwaga autora w §7 DECYZJE: „po 10 min odblokowuje się dużo Drzewa”). Nasza dźwignia to krzywa D7, nie szansa.
2. **Wierzyciel, który daje i zabiera jednym gestem.** Żadna z porównywanych gier nie ma postaci, która jest naraz bramką (Kajdany), sklepem (Lada) i zleceniodawcą. M1 używa tego: ten sam ekran Kajdan może **otworzyć pokój** – „demon oszukuje w słowach, nie w liczbach”, więc klucz ma jawną cenę w Kajdanach.
3. **Czas jako waluta robi z „nadmiaru” decyzję, nie licznik.** W S&D nadmiar biletów idzie w zdrapkę automatycznie. U nas M2 jest Próbą: nadmiar Krwi zamienia się na piasek albo Lata, z szansą liczbą – hazard w siódmym miejscu pętli nie jest potrzebny, bo to ta sama Próba (`mechaniki/15`).
4. **Ciało zamiast zużywalnych.** „Pieluchy tracą wartość” to problem zużywalnego, które nie skaluje. Nasz odpowiednik – Lombard Ciała (D249) – jest **skończony i nieodwracalny**, więc nigdy nie dewaluuje; warto to zachować i nie dodawać zużywalnych bez ceny w sekundach dochodu (P-110).
5. **Środek życia jako zmiana obrazu.** Ilustracja tuszem v3 pozwala tanio dokładać warstwy (łańcuchy, krew na ścianie, demon bliżej) per etap Kajdan – S&D jako pixel-artowy clicker tego nie zrobił i gracze to wytknęli.

## 8. Czego nie kopiować

- **Meta-waluta z rzadkiego zdarzenia** (Mega Jackpot → RAM) – kłóci się z D6 i z F9 („szanse widoczne”); S&D nie pokazuje szans RAM, gracze pytają.
- **Drabina „zostaje po resecie”** (Blueprints → Perma → Floor Master) jako główny towar prestiżu – zjada powód do resetu (24 wzmianki). U nas to samo ryzyko niesie R5 Księga Długu z P-120 – traktować jako pytanie o F7, nie jako wdrożenie.
- **Zużywalne bez skalowania** (pieluchy).
- **Brak sprzedaży/usuwania** Maszyn – u nas Złomowisko / SELL (P-108) ma zostać.
- **Osiągnięcie „30. za 3 godziny”** – grind jako wydłużacz; nie stosować przy M14 Steam.
- **Brak deklaracji o hazardzie na stronie Steam** – u nas deklaracja „bez prawdziwych pieniędzy” zostaje (`hazard-oceny.md`).

## 9. Do decyzji autora

1. **M1:** czy Kajdany mogą **otwierać** (pokój Zaplecza / Schemat) – zmiana L4 i `mechaniki/11` §2.6. Jeśli tak: które etapy (2 i 4?) i co otwierają.
2. **M7:** tryby tempa obok Kręgów – tak/nie; jeśli tak, czy tryb „Spokojny” daje Blizny ×1 czy mniej.
3. **M8:** zamiana Maszyn miejscami – czy to „swobodne ustawianie” z D204/§5 (nie wraca), czy osobna, mniejsza rzecz. Ma sens tylko z P-114 pkt 7.
4. **Proces:** S&D wybrało kolejną funkcję głosowaniem społeczności (1 857 głosów) – czy po M14 chcemy takiego mechanizmu (Promotor)? Nie dotyczy MVP.
5. **Prośba o zrzuty** (nie mam dostępu do gry): ekran drzewka Reboot (ile węzłów, jak czytelny), Manager's Dashboard, CraptoMachine, ekran zdrapki, Jackpot Frenzy – chcę potwierdzić pkt 2.2.4 i 2.2.6 (źródła opisowe, bez obrazów).

## 10. Źródła

- Steam: [store 4409870](https://store.steampowered.com/app/4409870) · [patch notes](https://steamcommunity.com/app/4409870/allnews/) · [recenzje](https://steamcommunity.com/app/4409870/reviews/?browsefilter=toprated) · [dyskusje](https://steamcommunity.com/app/4409870/discussions/)
- Poradniki fanowskie (jedyne źródło liczb RAM – traktować jako opinię jednego gracza): [przegląd](https://dq7reimagined.com/slots-and-diapers/) · [Reboot & RAM](https://dq7reimagined.com/slots-and-diapers/reboot-ram-guide/) · [perma-skille](https://dq7reimagined.com/slots-and-diapers/best-perma-skills/)
- Devlogi itch.io: [Remodeling & Manager's Dashboard 24.02.2026](https://parodiegames.itch.io/slots-diapers/devlog/1412691/new-content-remodeling-the-managers-dashboard) · [Cherry Nerf & Economy Overhaul 27.02.2026](https://parodiegames.itch.io/slots-diapers/devlog/1428481/update-the-cherry-nerf-economy-overhaul-) · [QoL v0.0.67 17.03.2026](https://parodiegames.itch.io/slots-diapers/devlog/1461614/-demo-update-v0067-the-quality-of-life-patch)
- Odbiór: [VaporLens](https://vaporlens.app/app/4409870/slots_diapers) · [incrementaldb](https://www.incrementaldb.com/game/slots-diapers) · [macgaming (opis)](https://www.macgaming.com/news/slots-diapers-on-mac-a-shamelessly-weird-incremental-casino-clicker-built-on-seniors-slots-and-liquid-assets)
- Nasze: `docs/balans/raporty/2026-11-22-uproszczenie/notatka.md`, `docs/DECYZJE.md` P-111, P-114, P-120 (worktree `dynamika`), D204, D244–D245, D249, D263–D265; `2026-11-28_dlugosc_runu.md`, `2026-11-28_porownanie_wersji.md`.

Niepotwierdzone: mechanika zasypiania seniorów (wnioskuję z nazw umiejętności i wątku „Auto Wake up”); dokładna liczba węzłów drzewka (45+ wg incrementaldb); koszt odblokowania Remodelingu; co dokładnie daje każdy z 5 poziomów zdrapek.
