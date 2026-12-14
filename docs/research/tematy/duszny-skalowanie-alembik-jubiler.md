# Duszny: skalowanie w późnej grze, Alembik tylko dla dusznego, Jubiler

**Data:** 2026-11-21 · **Autor raportu:** Badacz · **Zlecenie autora (20–21.11):** „run duszny bardziej skalowalny – im dalej w las, tym więcej; Alembik dobalansowany tylko dla dusznego; nowa ofiara Jubiler, która zostawia kryształy tylko, jak się go zabije”.
**Dla kogo:** autor (decyzje §7), Mechanik (§3–4, §6), Projektant perków (§3.3, §4), Analityk (§5), Grafik (HUD Czuwania, kocioł, Jubiler).
**Kontynuacja:** `style-krwawy-duszny.md` (15.11; D1–D5, Koryto §9) – tu nie powtarzam; odwołuję się do numerów.
**Kanon:** DECYZJE P-099 (zatwierdzona częściowo: run ≥ 30 min, Pokuta zrywa Passę, Próba w każdym runie), P-100 (Koryto), P-101–P-103 (pomiary), decyzja autora 20.11: **krwawy = duszny, 50/50 trudniejszy**. Liczby w raporcie są **robocze** – punkt wyjścia dla Analityka, nie wartości do danych.

---

## 0. Problem w jednym zdaniu

Pomiar Analityka 20.11 (`sim/wyniki/2026-11-20-skalowanie-stylow`): Dusze dusznego rosną ×3 między 5. a 40. minutą (839 → 2616/min), ale **piasek dodawany spada z 52 do 17 s/min, a Lata stoją na ~2/min**. Duszny ma walutę, która skaluje, i **nie ma ujścia, które skaluje** – Okup ma cap (−15%, −40% z węzłem), Knot Duszy limit 6, Spowiednik płaci piaskiem, Alembik losuje kryształy (których duszny nie potrzebuje) albo Dusze (których ma nadmiar). Duszny umiera bogaty. 50/50 wygrywa, bo ma **oba** ujścia (Upust i czas za zabójstwa z Krwi + Okup z Dusz) i 65 s/min dopływu.

Rachunek celu (P-099 + D7): wygrana ≈ 110 Lat w jednym życiu, duszny w 45–60 min → **1,8–2,4 Lat/min średnio**, przy czym start jest wolny (1,3/min), więc późna gra musi dawać **2,5–3,5 Lat/min** i dopływ piasku **≥ 45–60 s/min** (dziś 17). To, co trzeba dodać, to nie Dusze – to **przetwórnie Dusz na czas i Lata o wydajności rosnącej z czasem życia**, zamknięte dla 50/50 regułą gry, nie etykietą.

---

## 1. Jak inne gry zamieniają „wolną walutę skalującą” na przetrwanie

| Gra | Mechanizm (liczby) | Co z tego dla nas | Źródło |
| --- | --- | --- | --- |
| **Balatro** | Odsetki **$1 za każde $5** w banku, **cap $5/rundę** (od $25); nagrody za blind $3/$4/$5; $1 za niezużytą rękę. Pieniądze nie ratują runu wprost – idą w Jokery/Vouchery co rundę, a Ante rośnie wykładniczo. Cap odsetek = świadomy hamulec procentu składanego. | Procent składany **z capem**, ale cap podnoszony inwestycją (Vouchery) – wzór dla „Okup Głęboki”: głębsze stopnie odblokowane stanem gry, nie od razu. | [balatrowiki Money](https://balatrowiki.org/w/Money) |
| **Cookie Clicker** | Prestiż = **∛(ciastka / 10¹²)**: 1 bln → 1, 8 bln → 2, 27 bln → 3 poziomy; każdy poziom +1% CpS. Gigantyczna waluta zamieniana **podliniowo** na trwałą moc. | Konwersja Dusze → Lata powinna być **wklęsła względem Dusz** (Dusze rosną ×3, Lata ×1,5), ale **rosnąca z czasem życia** – inaczej duszny dostaje nieskończone życie. | [cookieclicker.wiki.gg Ascension](https://cookieclicker.wiki.gg/wiki/Ascension) |
| **Brotato** | Harvesting wypłaca materiały na koniec fali i **rośnie +5%/falę** (Crown +8 pp, Farmer +3 pp); **materiały = XP 1:1** – waluta jest jednocześnie postępem. Endless: od fali 21 **−20%/falę** (twardy hamulec nieskończoności). | Wydajność przetwórni rosnąca o stały % za „cykl bez przerwy” (u nas: za sączenie / za Nieszpory). Jawny hamulec zamiast cichego capu. | [brotato wiki Harvesting](https://brotato.wiki.spellsandguns.com/Harvesting) |
| **Slay the Spire** | **Feed**: 10 dmg, przy zabiciu (Fatal) **+3 max HP** na stałe, Exhaust (ulepszone 12/+4). Fatal tylko za prawdziwe zabójstwo (nie Minion, nie podział Slime). Siostry: Ritual Dagger, Lesson Learned, Hand of Greed. | Przetrwanie **wyłącznie z zabójstwa**, małe, ale kumulujące się – rdzeń Jubilera (kryształ tylko z zabicia) i lustro dla dusznego (Lata tylko z Ocalonego w Alembiku). | [slaythespire.wiki.gg Feed](https://slaythespire.wiki.gg/wiki/Feed) |
| **Dome Keeper** | **Resource Converter** (gadżet piwnicy): 4 Iron → 1 Water, 1 Water → 3 Iron, 12 Iron → 1 Cobalt (Efficient 8:1), cykle 0,4–1,0; łączenie ulepszeń daje „nieskończone zasoby” (wiki). | Budynek-przetwórnia nadmiaru w deficyt – to nasz Alembik dusznego. Przestroga: pętla A→B→A bez strat = nieskończoność; u nas kierunek jeden (Dusze/Ocaleni → Lata), bez powrotu. | [domekeeper.wiki.gg Resource Converter](https://domekeeper.wiki.gg/wiki/Resource_Converter) |
| **Vampire Survivors** | Złoto w runie **nie ma ujścia w runie** (tylko meta PowerUps); Greed/Gold Fever/Stone Mask (+10%/poziom, ok. +50%; fragmenty z poradników – przybliżone) skalują złoto, Curse skaluje wrogów. Run kończy czas (30 min), nie bankructwo. | **Wzorzec „umiera bogaty” zaprojektowany celowo** – działa tam, bo złoto jest meta-walutą. U nas Dusze są walutą życia, więc brak ujścia to błąd, nie styl. | [gameranx](https://gameranx.com/features/id/329552/article/vampire-survivors-how-to-earn-thousands-of-gold-per-run-ultimate-farming-method/), [Steam dyskusje](https://steamcommunity.com/app/1794680/discussions/0/3392911947300736834) (fragmenty) |
| **Luck be a Landlord** | Czynsz rośnie **co rundę**, 12 wpłat do wygranej; poradnik: „ok. 200 za cykl = środek gry”; moneta jest jednocześnie wynikiem i przetrwaniem. Dokładna tabela czynszu **niepotwierdzona** (wiki blokuje fetch). | Jedno ujście (czynsz) rosnące szybciej niż liniowo zmusza do procentu składanego – u nas rolę czynszu gra Danina (co 90 → 60 s, +2 lata) i sam odpływ piasku. | [gamezebo](https://www.gamezebo.com/walkthroughs/luck-be-a-landlord-strategy-guide/), [dekudeals](https://www.dekudeals.com/items/luck-be-a-landlord?format=digital), [Wikipedia](https://en.wikipedia.com/wiki/Luck_Be_a_Landlord) |
| **Risk of Rain 2** (z raportu 15.11) | Współczynnik trudności rośnie z czasem; ceny skrzyń skalują się z nim – złoto jest „bieżnią”: więcej złota, ale wszystko droższe. | Ceny Okupu/Knota geometryczne (×1,5–2) = bieżnia, która zjada wykładniczy wzrost Dusz. | [riskofrain2.wiki.gg Difficulty](https://riskofrain2.wiki.gg/wiki/Difficulty) |
| **Diablo (Treasure Goblin)**, **Deep Rock Galactic (Huuli Hoarder)** | Goblin ucieka po trafieniu, gubi trochę łupu w biegu, **pełny łup tylko przy zabiciu**, po chwili otwiera portal i znika. Huuli: ucieka od pierwszego obrażenia, **1 na misję, rzadki**, zabity oddaje dużo Nitry/złota i surowce biomu; ogłuszenie nie pozwala mu się zakopać. | Wzór „nosiciela skarbu”: rzadki, ograniczony czasem, nagroda wyłącznie za zabójstwo, częściowa za próbę. U nas Jubiler stoi przy pierścieniu (nie ucieka – nie kopiujemy gonitwy), ale **ocalony zabiera kryształy ze sobą**. | [PC Gamer](https://www.pcgamer.com/crushing-diablo-3s-treasure-goblins), [diablowiki](https://di.diablowiki.net/Gobby), [DRG wiki](https://deeprockgalactic.gamepedia.com/Huuli_Hoarder), [gamepressure](https://www.gamepressure.com/deep-rock-galactic/loot-bugs/z1d4d5) |
| **Ball x Pit** (2025) | Złoto z runów + zbiory (zboże, drewno, kamień) w mieście; budynki Economy/Warfare/Housing, sąsiedztwo budynków zwiększa zbiory. Czysto meta. | Mało trafne do runu; potwierdza tylko, że „waluta skalująca bez ujścia w runie” musi iść w metę – u nas tym są Blizny, nie Dusze. | [Push Square](https://www.pushsquare.com/reviews/ps5/ball-x-pit), [Engadget](https://www.engadget.com/gaming/ball-x-pits-deeply-satisfying-grind-keeps-me-coming-back-for-more-171000754.html) |

**Wzorce (Wniosek):**
1. Udane gry **nie dają nieskończonego procentu składanego** – mają cap podnoszony inwestycją (Balatro), konwersję podliniową (Cookie Clicker) albo jawny hamulec (Brotato −20%).
2. Waluta, która ma skalować, musi mieć **ujście o rosnącej cenie** (RoR2, LBAL) – inaczej gracz albo umiera bogaty (VS, nasz duszny), albo żyje wiecznie.
3. Przetrwanie „z czynu” jest czytelne i kumulatywne: Feed (+3 HP za zabójstwo), Huuli (łup za zabójstwo). Lustrzane u nas: Lata za Ocalonego (duszny) / kryształ za Jubilera (krwawy).
4. Przetwórnia (Dome Keeper) jest dobra, gdy ma **jeden kierunek** i jest **budynkiem**, który gracz widzi, karmi i ulepsza – nasz Alembik już stoi na Zapleczu.

---

## 2. Reguła lustra: **Czuwanie** (`VIGIL`) – klucz do „nie wzmacnia 50/50”

Każda dźwignia z danych, którą Analityk mierzył od 15.11, najbardziej wzmacniała 50/50 (P-099, P-101, P-103). Powód strukturalny: 50/50 ma **więcej Dusz niż duszny** (5798 vs 2616/min w 30–45 min), więc każde ujście Dusz karmi go bardziej. Stąd wniosek: ujścia dusznego muszą być zamknięte **regułą gry**, tak jak Koryto krwawego zamyka „ocalenie drenuje” (P-100 – Analityk potwierdził: 50/50 i duszny 0 nagród Koryta).

Krwawy ma już **Passę** (`STREAK`, zabójstwa z Krwią w oknie 8 s, 0–20, +5% Krwi za stopień), którą **Pokuta zrywa** (P-099 A, Q-322: przeżyta Próba nie zrywa). Proponuję lustrzany licznik dusznego:

> **Czuwanie (`VIGIL`, kod `vigil`) = minuty czasu życia od ostatniego zabójstwa w Wyroku**, cap **20** (`vigil_cap_min`). Każde zabójstwo w **Wyroku** zeruje. Śmierć w Próbie **nie** zeruje (lustro Q-322: Próba nie rusza silników żadnego stylu). Pokuta i ocalenia nie są potrzebne do wzrostu – Czuwanie rośnie samym czasem, bo duszny „gra ponad zegar” (raport 15.11 §2.2).

- **Duszny:** Czuwanie = czas życia (20 po 20 minutach). **Krwawy:** 0 (Wyrok co 7 s). **50/50 (Wyrok + Pokuta):** ~0 – każda ofiara w Wyroku zeruje; dostaje tylko to, co jest dostępne przy Czuwaniu 0 (tak jak dziś). To **ten sam** mechanizm wyłączności, który autor wybrał dla krwawego (wariant A), tylko w drugą stronę; nie wymaga Wagi (wariant B odrzucony).
- **F9:** jedna liczba na HUD (`VIGIL 12:40`, lustro paska `STREAK ×1.35` z S4), efekty opisane progami („od 4:00 Alembik sączy Lata”, „od 8:00 Okup −20%”). Demon komentuje w słowach, nie kłamie w liczbach.
- **Dlaczego czas, nie licznik czynów:** licznik ocaleń (wariant B) nagradzałby Próbę ze Spowiednikiem tak samo jak Pokutę i wymagałby nowego systemu zliczania; czas jest jednym znacznikiem (`last_verdict_kill_t`) i daje dokładnie „im dalej w las, tym więcej”. W grze z Klepsydrą nie da się „czekać za darmo” – czas kosztuje piasek, więc Czuwanie nie jest idle'owaniem.
- **Luka do zmierzenia:** run **Próba-only** (zabójstwa w Próbie dają Krew i Passę, ocalenia karmią Chór) trzyma **i Passę, i Czuwanie**. Zabezpieczenie (do pomiaru, nie od razu): **Passa ≥ 5 zeruje Czuwanie** (`vigil_streak_reset_level`) – pięć zabójstw w oknach po 8 s nie zdarza się w czystym dusznym, zdarza się w Próba-only z Katem. Kryterium A-V3 w §5.
- **Kajdany:** naturalny cel dla Kajdan `spare` (dziś Zimny Chór −30%): np. „Przerwane Czuwanie” – cap 10 zamiast 20 (Projektant perków, później).
- **Nazwa:** Czuwanie / VIGIL (propozycja do SLOWNIK przez Kustosza). Alternatywy: Cisza (SILENCE), Skupienie (FOCUS). Nie używać: Nawrócenie, Konfesjonał (zakazane).

Wszystkie mechanizmy §3 są **skalowane Czuwaniem** – jeden licznik zamiast pięciu osobnych bramek, Analityk mierzy jedną wielkość (`vigil_minutes` per styl).

---

## 3. Mechanizmy: Dusze → czas i Lata, rosnąco z czasem życia

Kolejność = rekomendowana kolejność wdrożenia i pomiaru (jedna zmiana naraz, jak w P-099).

### 3.0 Spowiednik w Duszach (Q-325 – już zmierzone, wdrożyć)

Analityk 20.11: 15 Dusz / 30 s zamiast 3 s piasku → duszny 13 → 20 min, krwawy 16 → 36 min (pełne drzewo), konta 0/8 bez wygranych. **Uczciwie:** to wzmacnia też 50/50 (P-103: 50 → 100%). Samo nie wystarczy – jest warunkiem, nie silnikiem. Z Czuwaniem (§3.2–3.4) 50/50 i tak nie dostanie reszty. Wpływ **wysoki × niski** (gotowy przełącznik).

### 3.1 Alembik dusznego – **Destylarnia Lat** (rdzeń; szczegóły w §4)

**Zasada:** Alembik przestaje losować kryształy. Ocalony w kotle po 3:00 daje **Dusze ×3 wyceny (jak dziś) + Lata zależne od Czuwania w chwili odbioru**:

| Czuwanie (min) | 0–3 | 4–7 | 8–11 | 12–15 | 16–19 | 20 |
| --- | --- | --- | --- | --- | --- | --- |
| Lata ze zwykłego Ocalonego | **0** (tylko Dusze ×3) | 1 | 2 | 3 | 4 | 5 |
| Szczególny | 0 | ×2 | ×2 | ×2 | ×2 | ×2 (10 = cap L2) |
| Niewinny | 1 | ×3 (3) | 6 | 9 | 10 (cap L2) | 10 |

(ROBOCZE: `alembic_years_per_vigil_step` 1 co 4 min; cap jednej wypłaty = L2 `years.source_cap_pct` 0,1 × Próg = 10.)

- **Dlaczego ponadliniowo:** trzy czynniki rosną z czasem naraz – liczba kotłów (1 → 3 za Dusze), liczba Ocalonych (Próba ze Spowiednikiem, Chór pełny → nadwyżka idzie do Alembiku automatycznie – już w kanonie `06` §2.2) i wydajność sączenia (Czuwanie). Przy 1 sączeniu/min i Czuwaniu 12–20: **+3–5 Lat/min** – za dużo razem z Daniną (1,3–2/min) i ratami Naznaczonych (~1/min); Analityk ma stroić **krok** (1 rok co 4 → co 5–6 min) i **cap** (5 → 3–4), cel: Alembik = **30–50% Lat dusznego**, suma 2,5–3,5/min od 20. minuty.
- **Dlaczego nie wzmacnia 50/50:** przy Czuwaniu 0–3 Alembik daje to, co dziś jest jego najsłabszym wynikiem (Dusze ×3). 50/50 traci też dotychczasowe kryształy z Alembiku (55% sączeń) – one idą do Jubilera (§4), do którego 50/50 ma dostęp taki sam jak krwawy.
- **Czym różni się od Chóru:** Chór = **strumień Dusz** z Ocalonego, który zostaje (pasywny, bez końca); Alembik = **konsumpcja** Ocalonego na **Lata** (jednorazowo, rosnąco). Gracz ma prawdziwy wybór „zostaw w Chórze (Dusze teraz i zawsze) czy wygotuj (Lata, więcej im później)” – w późnej grze Chór jest pełny, więc wybór robi się sam: Chór pierwszy, nadwyżka do Lat.
- **Opcjonalne paliwo (do pomiaru osobno):** sączenie kosztuje Dusze **rosnąco** – n-te w życiu `50 × 1,15^(n−1)` (n = 10 → 176, n = 20 → 710). To jest dosłowne „Dusze → Lata”; zjada część nadwyżki i jest naturalną bieżnią (RoR2). Bez paliwa Alembik jest tańszy w pojęciu i UI; z paliwem – silniejsze ujście. Rekomendacja: start **bez**, dodać, gdy Analityk pokaże, że Dusze dusznego dalej rosną szybciej niż ujścia.
- **Wpływ × koszt: wysoki × średni** (Mechanik: nowy typ wyniku `years`, tabela per rodzaj zależna od Czuwania, `alembic_collected {years}`; Projektant: teksty; Grafik: kocioł pokazuje `+N YEARS AT VIGIL 8:00` zamiast tabeli kryształów).

### 3.2 **Okup Głęboki** – stopnie 4–8 odblokowane Czuwaniem, nie węzłem

**Zasada:** ceny 8 stopni już są w danych (25/50/100/200/400/800/1200/1600). Dziś stopnie 4–8 wymagają węzła ŁAŃCUCH OKUPU (cap 0,15 → 0,40). Propozycja: **dostępny stopień = 3 + ⌊Czuwanie / 4⌋** (max 8 przy 20 min). Kupione stopnie ≥ 4 **zasypiają**, gdy Czuwanie spadnie poniżej progu (Wyrok) – efekt wraca do −15%, stopień zostaje kupiony i **budzi się**, gdy Czuwanie wróci. HUD: `RANSOM −40%` / `RANSOM −15% · 5 DORMANT`.

- **Ponadliniowo:** każdy stopień to −5% tempa, czyli przy odpływie 1 s/s stopień 8 oszczędza 0,4 s/s – ale ceny rosną ×2, więc Dusze (×3 w 40 min) nie nadążają za ceną (×64 od 25 do 1600). Dokładnie bieżnia Balatro/RoR2.
- **Nie wzmacnia 50/50:** Czuwanie ~0 → stopnie 4–8 śpią (dziś 50/50 bierze je z węzła – P-102: „drzewko duszne daje 25 z 40 wygranych – wygrywa ścieżka Okupu”). **Krwawy:** nie ma Dusz.
- **Różnica od Chóru:** Chór daje Dusze; Okup je **zamienia na tempo**. Dziś to jedyne ujście dusznego w czas, które „trwa” – wzmacniamy je, nie dublujemy.
- **Ryzyko:** nieskończone życie przy −40% + Nieszpory (§3.3) + Spowiednik w Duszach. Dlatego cap efektu zostaje **0,40** (D151), bez „bez capu” z zlecenia – „bez capu dla stylu duszy” realizujemy przez **bez bramki węzła**, nie bez limitu. Węzeł ŁAŃCUCH OKUPU → do decyzji (P-095 C: zostaje tylko limit zabójstw albo węzeł znika).
- **Wpływ × koszt: wysoki × niski/średni** (Mechanik: `ransom_available_level(vigil)`, stan `dormant`; Grafik: etykieta).

### 3.3 **Nieszpory** (`VESPERS`) – Chór zatrzymuje piasek, coraz dłużej

**Zasada:** co **3:00 czasu życia** (`vespers_every_s`), jeśli Czuwanie ≥ 3 i Chór ma ≥ 3 głowy, Klepsydra **stoi** przez `głowy × (1 + ⌊Czuwanie / 5⌋)` s – 7 głów przy Czuwaniu 20 = **35 s / 3 min ≈ 0,19 s/s**; przy Czuwaniu 5 i 4 głowach = 8 s. Poza limitem C3 (jak Koryto `TIME`). Nie jest pauzą gry – ofiary spadają, Maszyny pracują, tylko piasek nie leci (jak spust Koryta).

- **Ponadliniowo:** głowy × próg Czuwania – oba rosną z życiem; iloczyn rośnie szybciej niż każdy z czynników.
- **Nie wzmacnia 50/50:** Czuwanie < 3 → brak Nieszporów; krwawy nie ma Chóru.
- **Różnica od Chóru:** Chór sam daje Dusze (`+5/20 s`); Nieszpory to **czas** – odpowiednik spustu Koryta. Krwawy: zabójstwa napełniają Koryto → wybuch czasu; duszny: Chór śpiewa → piasek stoi. Symetria widoczna na ekranie (Koryto na prawym końcu ściany, Chór na Zapleczu z dźwiękiem śpiewu co 3 min).
- **Ryzyko:** z Okupem −40% suma dopływu dusznego może przeskoczyć 50/50 (65 s/min). Rachunek: Spowiednik w Duszach +0,2–0,3 s/s, Okup 4–8 +0,25 s/s, Nieszpory +0,1–0,19 s/s → **+0,55–0,75 s/s**, czyli z 17 do ~50–60 s/min. Mieści się w celu, ale Analityk ma kręcić `vespers_every_s` (3:00 → 4:00) i capem (35 → 25 s).
- **Wpływ × koszt: średni/wysoki × średni** (Mechanik: timer w `SurvivorSystem`, `Hourglass.push_pause("vespers")`/zatrzymanie jak Koryto; Grafik/Animator: Chór śpiewa, licznik `VESPERS IN 1:12`).

### 3.4 **Knot Duszy bez twardego limitu** – limit rośnie z Czuwaniem

**Zasada:** dziś `soul_wick` 60 Dusz × 1,5ⁿ, +0:30, **max 6**. Propozycja: limit = **6 + ⌊Czuwanie / 5⌋** (do 10). Cena geometryczna zostaje (n = 10 → 60 × 1,5⁹ ≈ 2300 Dusz za 30 s – samoograniczająca).

- **Ponadliniowo:** nie – to **wentyl** (Dusze nadmiarowe → 30 s), rosnący powoli; cena ×1,5 zjada wzrost Dusz ×3.
- **Nie wzmacnia 50/50:** limit 6 zostaje przy Czuwaniu 0 (jak dziś).
- **Różnica od Chóru/Okupu:** jednorazowy wlew, nie tempo – gra „na ratunek” w dołku (Danina, Kajdany).
- **Wpływ × koszt: niski/średni × niski** (Mechanik: limit z formuły; Projektant: opis T2).

### 3.5 Chór z procentem składanym (D1 – przypomnienie, nie nowa propozycja)

Przełącznik `choir_network_pct` istnieje (0 = kanon K2); P-103 mierzyło +30%/głowę. **Z Czuwaniem** D1 można uzależnić od stylu bez nowej bramki: sieć Chóru = `0,1 × ⌊Czuwanie / 5⌋` (0 → 0,4 przy 20 min). Zostawiam Analitykowi jako wariant; sam Chór Dusz nie jest problemem dusznego (Dusze **już** skalują ×3) – problemem są ujścia. Nie rekomenduję jako pierwszego kroku.

### 3.6 Czego celowo **nie** proponuję

- **Okup bez capu** (dosłownie z zlecenia): −5%/stopień bez końca → tempo → 0 → życie nieskończone, co łamie D7 i cel 45–60 min. Zamiast tego: bez bramki węzła, cap 0,40 zostaje.
- **Dusze → Lata na Ladzie wprost** (np. „100 Dusz = 1 rok”): to sklep, nie gra; Alembik robi to samo przez Ocalonego, z decyzją (Chór czy kocioł) i czasem oczekiwania (3:00).
- **Lata za sam upływ czasu** – D227 zniosło; Czuwanie nie daje Lat, tylko **otwiera** przetwórnie.

---

## 4. Alembik tylko dla dusznego – jako reguła gry

### 4.1 Co się zmienia w kanonie `06` §2.4

| Dziś (P3, D6, D98) | Propozycja | Status |
| --- | --- | --- |
| Tabela `common`: Dusze ×3 45 / Kwarc 30 / Granat 17 / Onyks 7 / Opal 1 | **Dusze ×3 100%** + Lata wg Czuwania (§3.1); los kryształu znika | zmiana P3 – **Propozycja do DECYZJE** |
| `special`: Granat 60 / Onyks 30 / Opal 10 | Dusze ×3 + Lata ×2 | zmiana |
| `innocent`: Onyks 70 / Opal 30 | Dusze ×3 (Niewinny 60 → 180) + Lata ×3, min 1 | zmiana |
| Blizna D6b: Onyks/Opal → 50% +1 Blizna | **Niewinny albo Szczególny w Alembiku → 50% +1 Blizna** (rzadkość źródła zachowana: rzadcy ≈ 5% ofiar × ocalenie × wybór kotła) | zmiana D6b |
| Kotły 1 → 3 za 150/300 Dusz, 3:00 | bez zmian; opcjonalnie trzeci kocioł dopiero od Czuwania 8 (żeby 50/50 nie kupował „na zapas”) – do pomiaru | – |
| Wynik losowany przy starcie | **liczony przy odbiorze** (Czuwanie z chwili `alembic_collect`) – gracz widzi na kotle, ile Lat dostanie **teraz** i ile po następnym progu; Wyrok przed odbiorem obniża wypłatę do 0 Lat – to jest cena 50/50, widoczna liczbą (F9) | zmiana D98 |
| Alembik gotowy przy śmierci – przepada | bez zmian | – |
| Kruchy Kryształ „kryształ z Alembiku to pierwszy zdobyty” | brzeg znika (Alembik nie daje kryształów); pierwszy kryształ = Lada/Jubiler/karta | porządkowe |

**Dlaczego to reguła, nie etykieta:** Alembik przyjmuje każdego Ocalonego, od każdego stylu – ale **Lata wychodzą tylko z Czuwania**, a Czuwanie ma tylko ten, kto nie zabija w Wyroku. 50/50 widzi na kotle `+0 YEARS · VIGIL 0:40 / 4:00` i rozumie, czego nie dostaje.

### 4.2 Co z kryształami dusznego

Po zmianie duszny traci Opal (Pokuta +15% Ocalonego, Próba ×2) i Granat (+50% Dusz) z Alembiku. Zostaje mu: **Granat z Lady** (150 Dusz, 2 szt./5 min – wystarcza na 3 Maszyny tier II+), karty Kopert (słabo – Koperty są za Krew) i **Jubiler zabity w Próbie** (§5: śmierć w Próbie liczy się jako zabicie i **nie zeruje Czuwania**) – duszny z Spowiednikiem przy Próbie ma ~40–60% szansy, że Jubiler **nie** przeżyje, czyli kryształ „z przypadku”, z Krwią jako efektem ubocznym. To celowo niepewne: duszny jest stylem Lat i Dusz, kryształy są mnożnikiem krwawego (zlecenie autora). **Do decyzji:** czy to nie za mało (P9 Kuźnia: Złom → kryształ – jako pytanie, nie propozycja).

### 4.3 Co z P-103 pkt 3 (D2 – Naznaczony w Chórze)

Analityk 20.11: D2 „gorzej dla dusznego”, bo bot nie kieruje Naznaczonego do Chóru (Q-327). Z Destylarnią D2 staje się zbędne: Naznaczony ocalony daje raty (3 lata, kanon), a **dodatkowo** może trafić do Alembiku jak każdy Ocalony (Lata z Czuwania) – bez nowego typu miejsca w Chórze. Rekomendacja: **D2 odłożyć**, zmierzyć Destylarnię.

---

## 5. **Jubiler** – nowa ofiara, kryształy tylko za zabicie

### 5.1 Kim jest

Rzadki Potępiony, który **niesie kryształy na sobie**. Zabity (Wyrok albo śmierć w Próbie) **zostawia kryształ**; ocalony – zabiera go ze sobą (jest zwykłym Ocalonym: Chór +5, Alembik Dusze ×3 + Lata). Lustro Naznaczonego (który niesie Lata i oddaje je **bardziej** za ocalenie): Jubiler niesie kryształy i oddaje je **tylko** za śmierć. Krwawy dostaje w ten sposób źródło mnożników, którego dziś nie ma (Alembik wymagał Ocalonych).

Wzór: Treasure Goblin / Huuli Hoarder – nosiciel skarbu, rzadki, łup wyłącznie za zabicie. **Nie kopiujemy** gonitwy ani znikania po czasie: Jubiler stoi przy pierścieniu jak każdy rzadki (puls `alarm`), pomocnicy go nie biorą (kanon rzadkich), gracz decyduje.

### 5.2 Dane (robocze – Projektant perków / Mechanik)

| Pole | Propozycja | Uwaga |
| --- | --- | --- |
| id | `jeweler` (plik `data/victims/jeweler.tres`); PL **Jubiler**, EN `JEWELER` | nie `special_*` – Jubiler **nie** jest Szczególnym (brak efektu w Chórze, może być rekrutowany jak zwykły? – rekomendacja: **nie**, jak rzadcy); własna klasa rzadkiego obok Niewinnego i Szczególnych |
| `is_rare` | true, poświata, 32×48 | ramka plakietki `flesh` (jak Szczególny) + ikona kryształu (jak klepsydra Naznaczonego) – gracz **widzi**, co niesie (F9) |
| Krew / Dusze | **20 / 20** | niższa wycena niż Szczególni (30/30) – jego wartością jest kryształ |
| `trial_points_add` | **0** | bez −15 Szczególnych – Próba ma być realną drogą dusznego do kryształu |
| `work_time_mult` | 1,0 | – |
| Nowe pole `kill_crystal_table` | `data/jeweler_table.json` (patrz 5.3) | nowy efekt `add_crystal_on_kill` (kind `crystal`, `planned` → Mechanik) |
| Trofeum | zwykłe wg Ciężaru (Średni) | bez specjalnego Trofeum – nie dublować nagrody |
| Naznaczony | nie (jak rzadcy) | – |
| Ocalony | zwykły Ocalony (Chór +5 / Alembik / rekrutacja **nie**) | tekst karty: `HE KEPT THE STONES.` |

### 5.3 Częstość i tabela

- **W puli:** dziś rzadcy 5% (Niewinny 3%, Szczególni 2% łącznie). Jubiler jako **trzeci rodzaj rzadkiego**: `rare_base_pct` 5 → **7**, udziały Niewinny 3 / Szczególni 2 / **Jubiler 2** (ROBOCZE). Rachunek dla krwawego: 8 ofiar/min × 2% ≈ **1 Jubiler / 6 min** → ~7 kryształów w 45-minutowym życiu (dziś Lada daje 2 Kwarc / 5 min za Krew – Jubiler to drugi strumień, lepszej jakości). Sito 4 „Niewinni ×2” nie dotyka Jubilera (Sito to ścieżka dusznego); **Tłum** (ścieżka krwawego) mógłby na poziomie 3–4 dodawać `jeweler_mult` ×1,5 – do decyzji, nie od razu.
- **Tabela kryształu przy zabiciu** (`Rng.stream(&"crystals")`, ROBOCZE):

| Warunek | Kwarc | Granat | Onyks | Opal |
| --- | --- | --- | --- | --- |
| bazowo (Wyrok tier I, Próba) | 45 | 35 | 15 | 5 |
| **Passa ≥ 10** przy zabiciu (`jeweler_streak_min`) | 25 | 40 | 25 | 10 |
| **Krwawa Godzina** trwa | +1 dodatkowy rzut z tabeli bazowej | | | |

  Passa podbija **jakość**, nie liczbę – krwawy, który utrzymał Passę, widzi na plakietce Jubilera dwie kolumny szans (F9: „demon nie kłamie w liczbach”). Koryto **nie** rusza Jubilera (Koryto ma własny spust; nie splatać dwóch nowych systemów przed pomiarem).
- **Blizna:** D6b przechodzi tu – Onyks/Opal z Jubilera **50% +1 Blizna**. Z Alembikiem (Niewinny/Szczególny) daje to dwa rzadkie źródła Blizn w życiu, po jednym na styl – symetria (Analityk: `scars_per_life` styl vs styl ±20%, jak A-kryterium z 15.11).

### 5.4 Jak zmienia style

- **Krwawy:** zyskuje kryształy bez Ocalonych → Kwarc w Wyroku (−40% czasu), Granat (+50% Krwi), Onyks (15% ×3) – **mnożniki tempa**, zgodne z „krwawy = tempo i mnożniki”. To domyka brak z raportu 15.11 (Haki + Koryto + kryształy).
- **Duszny:** Jubiler to **pokusa** – zabić w Wyroku = kryształ, ale Czuwanie 0 (Alembik i Okup zasypiają). Zostaje mu Próba (śmierć nie zeruje Czuwania) – los 40–60%. To dobra decyzja fabularna: „jubiler stoi przy pierścieniu, ma w kieszeni to, czego ci brakuje, a ty od 14 minut nie zabiłeś nikogo”.
- **50/50:** dostaje Jubilera jak krwawy (zabija), **traci** kryształy z Alembiku (55% sączeń dziś). Netto ok. zero – ale razem z utratą Okupu 4–8 i Lat z Alembiku (Czuwanie 0) 50/50 robi się trudniejszy, czego autor chce. **Ryzyko:** jeśli Jubiler pojawia się za często, 50/50 z większą liczbą Maszyn (więcej ofiar/min) zbiera go najwięcej – kryterium A-J3.

### 5.5 Co Jubiler **nie** robi (uczciwość)

Nie ucieka, nie ma ukrytego licznika, nie znika bez ostrzeżenia – rzadki czeka przy pierścieniu, pulsuje, blokuje pierścień (kanon `05` brzegi). Szanse kryształu widoczne na plakietce **przed** decyzją. Żadnego „prawie Opal” – wynik po prostu jest.

---

## 6. Tabela propozycji – wpływ × koszt, kto, co mierzy Analityk

| # | Propozycja | Kto | Kanon | Wpływ × koszt | Metryka Analityka | Kryterium |
| --- | --- | --- | --- | --- | --- | --- |
| **V** | **Czuwanie** (`vigil` = minuty od ostatniego zabójstwa w Wyroku, cap 20; Próba nie zeruje; opcjonalnie Passa ≥ 5 zeruje) | Mechanik (`VigilSystem` albo pole w `StreakSystem`), Grafik (HUD lustro Passy), Kustosz (SLOWNIK) | nowa decyzja (lustro P-099 A) | **wysoki × średni** | `vigil_minutes` mediana per styl w oknach 10–20 / 20–30 / 30–45 | A-V1: duszny ≥ 0,9 × czas życia; krwawy < 1; 50/50 (Wyrok+Pokuta) < 2. A-V3: bot Próba-only nie ma wyższego % wygranych niż najlepszy styl czysty |
| **0** | Spowiednik w Duszach (Q-325) | Mechanik (gotowy przełącznik) | P-103 pkt 1 | wysoki × niski | `life_len_s` duszny | A-0: +40–60% życia dusznego (potwierdzone); z V–3 50/50 **nie** rośnie o więcej niż duszny |
| **1** | **Destylarnia** – Alembik: Dusze ×3 + Lata wg Czuwania (0/1/2/3/4/5 co 4 min), Szczególny ×2, Niewinny ×3; bez kryształów; Blizna z Niewinnego/Szczególnego; wynik przy odbiorze | Mechanik, Projektant perków (teksty), Grafik (kocioł) | zmienia P3, D6b, D98 – **Propozycja do DECYZJE** | **wysoki × średni** | `alembic_years_share` (Lata z Alembiku / wszystkie Lata dusznego), `years_per_min_by_style` 20–45 min, `alembic_use_share` 50/50 | A-1: Alembik 30–50% Lat dusznego; duszny 2,5–3,5 Lat/min po 20. minucie; 50/50 ≤ 0,3 Lat/min z Alembiku; pierwsza wygrana dusznego między życiem 6 a 20, konta 0/8 – 0 |
| **2** | **Okup Głęboki** – stopnie 4–8 od Czuwania (3 + ⌊v/4⌋), zasypiają przy Wyroku, cap 0,40 zostaje, bez bramki węzła | Mechanik, Grafik (`DORMANT`), autor (P-095 C) | zmienia D145/D151 (bramka) – Propozycja | wysoki × niski/średni | `ransom_level_active` vs `ransom_level_owned` per styl, `sand_rate_mult` mediana | A-2: duszny aktywny stopień ≥ 6 od 20. min; 50/50 aktywny ≤ 3 przez ≥ 80% czasu; żadne życie > 90 min |
| **3** | **Nieszpory** – Chór zatrzymuje piasek co 3:00 na głowy × (1 + ⌊v/5⌋) s, od Czuwania 3 i 3 głów | Mechanik, Grafik, Animator | nowa decyzja | średni/wysoki × średni | `sand_added_per_min` źródło `vespers`, suma dopływu dusznego | A-3: duszny dopływ 45–60 s/min w 30–45 min (dziś 17), nie więcej niż 50/50 dziś (65); 50/50 i krwawy 0 s z Nieszporów |
| **4** | Knot Duszy – limit 6 + ⌊v/5⌋ | Mechanik, Projektant perków | zmienia D256 T2 (limit) – Propozycja | niski/średni × niski | `soul_wick_buys` per styl | A-4: duszny 7–10 zakupów w życiu 45 min; 50/50 ≤ 6 |
| **5** | **Jubiler** – rzadki 2% (rare 5 → 7), 20/20, bez −15, kryształ tylko za zabicie (tabela 45/35/15/5; Passa ≥ 10 → 25/40/25/10; Krwawa Godzina +1 rzut), Blizna 50% z Onyksu/Opalu, ocalony = zwykły Ocalony | Mechanik (pole `kill_crystal_table`, efekt `add_crystal_on_kill`), Projektant perków (`.tres`, teksty), Grafik (ilustracja tuszem, plakietka), Analityk | nowa ofiara – **Propozycja do DECYZJE**; przenosi D6b | **wysoki × średni** | `jeweler_rate`, `crystal_source_share` per styl, `jeweler_outcome` (kill/spare/trial_death), `crystals_per_life` | A-J1: częstość 2 ± 0,5%; A-J2: krwawy ≥ 5 kryształów/45 min, kryształy z Jubilera 40–70% źródeł krwawego; A-J3: 50/50 nie ma więcej kryształów/życie niż krwawy ×1,2; A-J4: duszny 1–3 kryształy/życie (z Próby); `scars_per_life` styl vs styl ±20% |
| **6** | Alembik – paliwo w Duszach 50 × 1,15ⁿ (opcja po pomiarze 1) | Mechanik | – | średni × niski | `souls_spent_share` (alembic) | A-6: Dusze dusznego wydane ≥ 70% zarobionych w 30–45 min (dziś: nadwyżka) |

**Pakiet minimalny do pierwszego pomiaru:** V + 0 + 1 + 2 (Czuwanie, Spowiednik, Destylarnia, Okup Głęboki) i osobno 5 (Jubiler). Nieszpory (3) dopiero, gdy dopływ piasku dusznego po V+0+1+2 jest < 45 s/min. Jedna zmiana naraz, te same seedy (jak P-099).

**Alarmy ogólne (wszystkie warianty):** konta 0 i 8 perków – 0 wygranych; krwawy i duszny % wygranych ±10 pp przy 24+ perkach; 50/50 mniej wygranych i później niż oba; żadne życie > 90 min; `years_source_share` per styl: duszny ≥ 60% Lat z `spare`/`tribute`/`alembic` (S3 z 15.11).

---

## 7. Co możemy zrobić inaczej niż inne gry

1. **Dwa lustrzane liczniki zamiast „klasy postaci”.** Brotato i Balatro przypisują styl do wyboru na starcie (postać, talia). U nas styl **wynika z czynów**: Passa (zabijasz w oknie 8 s) i Czuwanie (nie zabijasz w Wyroku) – oba widoczne, oba zrywalne, oba otwierają własną przetwórnię (Koryto / Alembik + Okup). 50/50 nie jest karany etykietą – po prostu **nigdy nie ma żadnego licznika wysoko**. To realizuje decyzję autora „50/50 trudniejszy” bez jednego nowego zakazu.
2. **Ocalony jako surowiec na Lata.** W StS zabójstwo daje HP (Feed); w Hadesie zasób idzie w metę. U nas duszny zamienia **życie ocalonego w swoje lata** – fabularnie demon „destyluje” odkupionego, a gracz wybiera: Chór (śpiewa Dusze na zawsze) czy kocioł (oddaje lata teraz). Żadna z badanych gier nie ma tej decyzji na jednostce, którą gracz sam uratował.
3. **Nosiciel, którego nie da się okraść bez zabicia.** Goblin Diablo ucieka; Jubiler **stoi i czeka**. Dylemat jest moralny i mechaniczny naraz: duszny z Czuwaniem 14:00 patrzy na kryształ i wie, co straci. Dark pattern (goniony timer) zamieniony na jawny koszt.
4. **Demon komentuje Czuwanie.** `DEMON_RUN_SOULFUL_*` już istnieją (M8); dodać linie przy progach Czuwania 4/8/12/20 („czternaście minut bez krwi – zaczynasz mnie nudzić”) – tekst Projektanta, zero logiki.

## 8. Czego nie kopiować

- **Złoto bez ujścia w runie (Vampire Survivors)** – u nas Dusze są walutą życia; „umiera bogaty” to błąd balansu, nie klimat.
- **Pętla konwersji A→B→A (Dome Keeper)** – Alembik tylko w jedną stronę (Ocalony → Lata/Dusze); nigdy Lata → Dusze ani Dusze → Ocalony.
- **Procent składany bez capu** – Balatro capuje odsetki na $5 i podnosi cap Voucherem; my capujemy Okup na 0,40 i podnosimy dostęp Czuwaniem.
- **Cichy hamulec (Brotato Endless −20%/falę)** – u nas każdy próg i cap jest liczbą na ekranie.
- **Gonitwa za uciekającym łupem i ukryty timer znikania (Diablo, DRG)** – Jubiler czeka; rzadki blokuje pierścień, puls `alarm` jak każdy rzadki.
- **Nagroda za bezczynność** – Czuwanie rośnie czasem, ale czas kosztuje piasek; nie dodawać żadnego „+Lata za samo Czuwanie” (D227).

## 9. Do decyzji autora

1. **Czuwanie:** wariant A (minuty od ostatniego Wyroku – rekomendacja) czy B (licznik ocaleń/Pokut, zerowany Wyrokiem)? Nazwa: Czuwanie / VIGIL (alternatywy: Cisza, Skupienie).
2. **Czy śmierć w Próbie ma zerować Czuwanie?** Rekomendacja: **nie** (lustro Q-322, Próba w każdym runie); zabezpieczenie „Passa ≥ 5 zeruje” tylko jeśli Analityk wykaże lukę Próba-only (A-V3).
3. **Alembik bez kryształów** (zmiana P3, D6b, D98) – zgoda na kierunek? Blizna: z Niewinnego/Szczególnego w Alembiku **i** z Onyksu/Opalu Jubilera (dwa źródła, po jednym na styl) czy tylko jedno?
4. **Węzeł ŁAŃCUCH OKUPU** (P-095 C): zostaje tylko z limitem zabójstw, znika, czy zostaje jako „+1 stopień dostępny niezależnie od Czuwania”? Rekomendacja: zostaje tylko limit zabójstw (Okup w całości w Czuwaniu).
5. **Jubiler:** osobna klasa rzadkiego (rekomendacja) czy 6. Szczególny? `rare_base_pct` 5 → 7 (więcej rzadkich blokujących pierścienie – `rare_idle_s` do obserwacji) czy 5 z przesunięciem udziałów? Ocalony Jubiler: zwykły Ocalony (rekomendacja) czy drobny efekt w Chórze (np. wycena Dusz +5%)?
6. **Czy Tłum 3–4 ma zwiększać częstość Jubilera** (ścieżka krwawego, lustro „Sito 4: Niewinni ×2”)? Rekomendacja: dopiero po pomiarze bazowym.
7. **P9 Kuźnia (Złom → kryształ)** – pytanie z POZA_MVP: po przeniesieniu kryształów do Jubilera duszny ma kryształy tylko z Lady (Granat) i Próby. Jeśli Analityk pokaże głód (A-J4 < 1/życie), Kuźnia byłaby ścieżką dusznego do kryształu bez zabijania. Tylko pytanie, nie propozycja.
8. **Paliwo Alembiku w Duszach** (§3.1) – od razu czy po pomiarze?
9. **Nieszpory** – wdrażać w pakiecie czy dopiero, gdy V+0+1+2 nie dowiezie 45 s/min dopływu?

## 10. Źródła

- Balatro – Money: https://balatrowiki.org/w/Money ; Blinds (Ante): https://balatrowiki.org/w/Blinds
- Cookie Clicker – Ascension (prestiż ∛): https://cookieclicker.wiki.gg/wiki/Ascension
- Brotato – Harvesting (+5%/falę, Endless −20%): https://brotato.wiki.spellsandguns.com/Harvesting
- Slay the Spire – Feed (Fatal +3 max HP): https://slaythespire.wiki.gg/wiki/Feed ; Ritual Dagger: https://slaythespire.wiki.gg/wiki/Ritual_Dagger
- Dome Keeper – Resource Converter: https://domekeeper.wiki.gg/wiki/Resource_Converter
- Vampire Survivors – złoto w runie (fragmenty poradników, przybliżone): https://gameranx.com/features/id/329552/article/vampire-survivors-how-to-earn-thousands-of-gold-per-run-ultimate-farming-method/ ; https://steamcommunity.com/app/1794680/discussions/0/3392911947300736834
- Luck be a Landlord – czynsz (bez tabeli, niepotwierdzone): https://www.gamezebo.com/walkthroughs/luck-be-a-landlord-strategy-guide/ ; https://www.dekudeals.com/items/luck-be-a-landlord?format=digital ; https://en.wikipedia.com/wiki/Luck_Be_a_Landlord
- Risk of Rain 2 – Difficulty (współczynnik, ceny): https://riskofrain2.wiki.gg/wiki/Difficulty
- Diablo – Treasure Goblin: https://www.pcgamer.com/crushing-diablo-3s-treasure-goblins ; https://di.diablowiki.net/Gobby ; https://diablo4.wiki.fextralife.com/Treasure+Goblins
- Deep Rock Galactic – Huuli Hoarder: https://deeprockgalactic.gamepedia.com/Huuli_Hoarder ; https://www.gamepressure.com/deep-rock-galactic/loot-bugs/z1d4d5
- Ball x Pit: https://www.pushsquare.com/reviews/ps5/ball-x-pit ; https://www.engadget.com/gaming/ball-x-pits-deeply-satisfying-grind-keeps-me-coming-back-for-more-171000754.html
- Nasze: `docs/research/tematy/style-krwawy-duszny.md` (15.11), DECYZJE P-099–P-103, `docs/mechaniki/06_ocaleni_chor_alembik.md` §2.4, `05_ofiary_i_zsyp.md` §2.6–2.7, `04_czesci_i_krysztaly.md` §2.3, `data/alembic_table.json`, `data/balance.json` (`counter`, `tribute`, `years.source_cap_pct`, `survivors`), pomiar Analityka `sim/wyniki/2026-11-20-skalowanie-stylow`.

**Niepotwierdzone / do sprawdzenia przez autora:** dokładna tabela czynszu LBAL; liczby Greed/Stone Mask w VS (różne poradniki podają 10%/poziom i cap 50%); czy Huuli Hoarder zawsze gubi część surowców w biegu (wiki oznaczona jako stub).
