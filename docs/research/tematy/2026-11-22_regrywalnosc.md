# Regrywalność: co zatrzymuje gracza poza poziomami trudności i endless (zlecenie autora 22.11.2026)

Badacz · 2026-11-22 · raport tematyczny, **materiał do decyzji autora**, nie do wdrożenia. Buduje na `2026-11-22_draft_perkow_zamiast_drzewka.md` (P-106 – draft perków „Wspomnienia”) i `2026-11-22_uproszczenie_sklep_przedmioty.md` (P-108 – jedna Lada, mniej systemów) – nie powtarza ich; tam, gdzie propozycja z nich korzysta, odsyła. Kanon: `../../DECYZJE.md` (F7, F11, L1–L5, B1–B6, H1–H4, D13, D244, §5), `../../POZA_MVP.md` (P2, P8, P14, P19, P23, P27, P29). **Wszystkie liczby są ROBOCZE** – równolegle Analityk liczy to samo od strony danych i symulacji; ten raport nie wchodzi w jego liczby. Karta gry: `../gry/slotbound.md` (nowa).

Słowa autora (streszczenie): „Patrząc na Slotbound i inne tego typu gry – co zrobić, żeby moja gra była mocno regrywalna? To nie autobattler. Co może zatrzymać gracza **oprócz poziomów trudności i endless mode** (endless na pewno wprowadzimy)? Jakie mechaniki dodać, żeby było lepiej?” Kierunek z 22.11 (niezatwierdzony, ale wiążący dla propozycji): **więcej prostoty, mniej systemów – preferować scalanie z tym, co jest.**

---

## 0. W skrócie

1. **Gry, do których gracze wracają setki godzin, nie mają więcej mechanik – mają więcej POWODÓW, by zacząć kolejny run inaczej.** Balatro: 15 talii × 8 stawek, 45 ze 150 Jokerów za czyny, 20 wyzwań. Hades: 6 broni × 4 aspekty, 55 proroctw, Pakt Kary z 15 warunkami. Brotato: 74 postacie odblokowywane za *to, jak grasz*. Slotbound (12.11.2026, 200 000 kopii w tydzień) ma z tego najmniej – jedną postać, 6 map × 3 trudności, drzewko meta – i to właśnie „grind meta” (50 wzmianek) i „luck over skill” (59) gracze wytykają najczęściej; deweloper w tydzień dodał questy z gwarancją i walutę za przegraną (§3).
2. **Mamy już połowę dźwigni, ale wyłączoną albo niewidoczną:** 5 postaci z celami odblokowania (H3), 3 Pakty Blizn z ceną (= ryzyko dobrowolne), 18 Kajdan dobieranych do profilu (= modyfikatory runu), Lata jako wynik, seed i `overrides` w `begin_life` (F11, `API.md`), premie Blizn za czyny („pierwszy Ocalony”), 5 Szczególnych (= zdarzenia), demon z własnym systemem kwestii. Żadna z tych rzeczy nie jest dziś *wyborem gracza przed życiem* ani *celem, po który wraca* (§2).
3. **Dziesięć dźwigni (§3–§5), z których siedem da się zbudować przez SCALENIE istniejących danych, nie nowe systemy:** Klauzule (ryzyko à la carte z puli Kajdan), Zlecenia demona (cele w runie zamiast celów 30/60 schematów), Oblicza postaci (drugi start każdej postaci jako dane `CharacterDef`), Rejestr (odblokowania za czyny tym samym mechanizmem co postacie), Dzienny Kontrakt (seed + Klauzule, infrastruktura już jest), Wspomnienia jako nitka fabularna (tekst), Profil życia z rekordami (Podsumowanie). Osobny nowy system wymagałyby tylko „Szczególni jako zdarzenia z wyborem” (§6).
4. **Czego nie da się skopiować, a co mamy tylko my:** wynik, który jednocześnie się *wydaje* (Lata), wierzyciel, który jest jednocześnie zleceniodawcą i sędzią (Danina → Zlecenie → Kajdany), ciało jako stawka (Lombard → Klauzula „bez ręki”), modyfikatory dobierane *adaptacyjnie* do stylu (Kajdany z profilu – Hades ma statyczny Heat) (§7).
5. **TOP 5 na start (§8):** Klauzule → Zlecenia demona → Oblicza postaci → Rejestr → Dzienny Kontrakt. Pierwsze dwie dają najwięcej za najmniej i naprawiają przy okazji problem Analityka „50/50 dominuje, style nieodróżnialne” (P-101–P-105), bo nagradzają granie *w jakiś sposób*, a nie *jakkolwiek*.

---

## 1. Pytanie i dlaczego jest ważne

**Pytanie:** co – poza 7 Kręgami (L5) i trybem endless (decyzja autora) – sprawi, że gracz po wygranej na Kręgu I i po 25 życiach zacznie 26.?

**Dlaczego teraz:**
- Analityk: 0/48 wygranych w życiu 1–2 (dobrze), ale wygrywa prawie wyłącznie 50/50 ze ścieżką Klepsydry; krwawy i duszny 0/16 sesji; górne 20 perków Drzewa Blizn prawie nie zmienia przeżycia (P-101, P-102). Gra ma dziś **jedną drogę do wygranej** – a regrywalność to liczba dróg, nie długość jednej.
- P-106/P-108 upraszczają pętlę życia. Mniej systemów = mniej „nowości do odkrycia w 10. życiu” – trzeba ją oddać gdzie indziej: w *warunkach startu* i *celach*, nie w kolejnych ekranach.
- Po wygranej Kręgu I gracz dostaje `NEW CIRCLE UNLOCKED` i… ten sam run z wyższym Progiem. Kręgi II–VII to dziś pojedyncze dopiski do zasad (progi −5 pp, Scena 15%, 2 karty Kajdan, Naznaczeni −25%); Hades po pierwszej ucieczce otwiera Pakt Kary, listę proroctw, aspekty i ciąg dialogów – pięć powodów naraz.
- 5 postaci jest zaimplementowanych (M11), ale różnią się jednym mnożnikiem (±15% ceny Maszyn, +5 pkt, Kat na start). Analityk mierzy `character_pick_share > 60%` jako alarm – bez różnic w *starcie* postać nie jest powodem do kolejnego życia.

**Granice:** bez autobattlera; czas (piasek, Lata, Kajdany, demon) zostaje; **nie kopiujemy Slotbound**; rankingi online po premierze (P23); hazard bez prawdziwych pieniędzy; F9 (liczby jawne).

---

## 2. Co już mamy: inwentarz dźwigni regrywalności (stan 22.11)

| Dźwignia | U nas dziś | Stan |
| --- | --- | --- |
| D1 Różnorodność startów | 5 postaci (1 plus / 1 minus, Maszyna startowa), odblokowanie po życiach **lub** celu (H3, P-074) | jest, płytkie; pierwsze życia zawsze Skazańcem (H1) |
| D2 Synergie / archetypy | krwawy · duszny · 50/50 (Waga, Kajdany z profilu); Passa/Haki/Kat vs Chór/Okup/Spowiednik; draft perków z profilu (P-106) | jest, nieodróżnialne w pomiarze (P-099–P-105) |
| D3 Warianty runów (seed, dzienne, modyfikatory) | `begin_life {seed, character, circle, overrides}` (`API.md` §2), `Rng` z seedem (F11), `--override`/`--overrides` (symulacja §7) – **wszystko w logice, nic w UI** | infrastruktura jest, gracz jej nie widzi |
| D4 Odblokowania / kolekcja | postacie za cele; karty Losu widoczne wszystkie od startu; `NEW` dla kart Kręgami – P-053 (otwarta); P8 „Kolekcja kart – kosmetyczna” poza MVP | prawie nic |
| D5 Cele sterujące stylem | cele schematów 30/60 ofiar w rodzinie (S-decyzje; P-108 proponuje wyciąć), cele odblokowania postaci (5 rekrutacji, 8:00, 25 Lat), premie Blizn („pierwszy Ocalony”, „pierwsze Trofeum”, D6) | jest, rozsiane, bez ekranu |
| D6 Narracja / sekrety | demon (`DemonLineDef`, kwestie raz na grę), Scena Demona, koniec gry = scenka, Kręgi I–VII; P29 „sama Głowa” (osiągnięcie, poza MVP); P20 finał na cały ekran poza MVP | tekst jest, brak nitki, którą się odkrywa |
| D7 Zdarzenia losowe | Szczególni (5), Niewinny, Drobny Druk (5:00 i co 10:00), oferta demona (P-108 tnie), Krwawa Godzina | jest – ale każde to *ofiara do położenia*, nie *decyzja z dialogiem* |
| D8 Ryzyko dobrowolne | 3 Pakty Blizn z ceną (działają zawsze; od Kręgu V jeden – D13); Pakty z Kart (4); Czarna Koperta; Próba | jest, ale „na zawsze”, nie „na to życie” |
| D9 Wyniki / rankingi | Lata (`years_peak`), `Meta.best_life_s`, `best_years`, `wins`, `lives_played`; Podsumowanie z wierszami Blizn | jest, nie pokazane jako rekordy; rankingi online P23 |
| D10 „Jeszcze jeden run” | życie 1 ≈ 3 min → 10. ≈ 10–15 min → wygrane 40–60 min (D258); `restarted` tylko narzędziowo; plansze odblokowań, Podsumowanie, Drzewo Blizn między życiami | start każdego życia identyczny (Skrzynia Kluczy, 4 pierścienie, 10:00) |

**Wniosek:** nie brakuje nam *systemów* – brakuje **wyborów przed życiem** (D1, D3, D8) i **celów, które mówią, jak grać** (D4, D5). To dokładnie te dwie rzeczy, które w Balatro, Hadesie i Brotato robią 80% roboty.

---

## 3. Jak robią to inne gry

Dziesięć dźwigni, po 3–6 gier na każdą. Fakty z linkiem; „Wniosek:” to interpretacja.

### 3.1 D1 – Różnorodność startów (postacie, talie, stawki, aspekty)

| Gra | Rozwiązanie | Co działa | Co nie działa | Źródło |
| --- | --- | --- | --- | --- |
| **Balatro** | 15 talii (Red +1 discard … Erratic: losowe rangi i kolory); 8 **stawek** kumulatywnych *per talia* (Red: Small Blind bez pieniędzy; Black: Eternal Jokers; Orange: Perishable + losowa talia; Gold: Rental $3/rundę); wygrana z Jokerem = naklejka koloru stawki na Jokerze i talii | 15 × 8 = 120 „pierwszych wygranych” do zdobycia; talie odblokowują się *łańcuchem* (Magic po wygranej Red, Nebula po Blue…) i za **liczbę odkrytych rzeczy** (20/50/75/100) | stawki Green/Purple to „szybsze skalowanie” bez liczb na stronie; wyższe stawki = inne reguły sklepu, nie inna gra | [Stakes](https://balatrowiki.org/w/Stakes), [Decks](https://balatrowiki.org/w/Decks) |
| **Hades** | 6 broni × 4 **aspekty**; aspekt zmienia część albo cały moveset (Arthur: Excalibur, +50 HP, aura), kupowany i ulepszany Krwią Tytana (Zagreus 5 łącznie, Nemesis 15, Poseidon 16, Arthur 15); ukryte aspekty za warunek fabularny (niepotwierdzone w pobranym źródle) | 24 starty z jednej postaci; aspekt = *styl*, nie liczba | koszt Krwi Tytana wiąże aspekty z Heat (§3.8) – nowy gracz widzi 18 zamkniętych | [Infernal Arms](https://hades.wiki.fextralife.com/Infernal+Arms), [Stygius](https://hades.wiki.fextralife.com/Stygius) |
| **Brotato** | **74 postacie** (5 od startu), każda łamie jedną zasadę (One Armed, Pacifist, Engineer…) | odblokowania za *czyny statystyczne* (§3.4), nie za czas | przy 74 większość to warianty; gracze grają kilkoma | [Characters](https://brotato.wiki.spellsandguns.com/Characters) |
| **Peglin** | klasy (Peglin, Balladin, Roundrel, Spinventor); Balladin: inna talia startowa (3 Pebball + Sphear), własny zasób Ballwark; odblokowanie = osiągnięcie („skończ walkę z ≥ 100 Ballwark jako Peglin”) | klasa = nowy zasób, nie mnożnik; odblokowanie uczy mechaniki klasy *zanim* ją dostaniesz | tylko 4 | [Balladin](https://peglin.wiki.gg/wiki/Balladin) |
| **Dicey Dungeons** | 6 postaci × **epizody** – każdy epizod to ten sam loch z inną zasadą (nowy ruleset, trudniejszy); odblokowanie po pokonaniu bossa | wariant runu bez nowej postaci i bez nowej treści – tylko zasada | Wikipedia nie podaje liczby epizodów (wiki zablokowane) | [Wikipedia](https://en.wikipedia.org/wiki/Dicey_Dungeons) |
| **Slotbound** | jedna „postać” (gracz); 6 map × 3 trudności; start różni się tylko drzewkiem Originite | – | brak powodu do „innego” runu poza mapą; recenzje: powtarzalność części znanej z dema | `../gry/slotbound.md` |

**Wniosek:** różnorodność startu robi *reguła*, nie *mnożnik* (aspekt Arthura, Pacifist, epizod Dicey). Nasze ±15% ceny to mnożnik. Balatro pokazuje, że tę samą postać można grać 8 razy, jeśli każda wygrana zostawia **trwały ślad** (naklejka).

### 3.2 D2 – Synergie i buildy-archetypy

| Gra | Rozwiązanie | Źródło |
| --- | --- | --- |
| **Balatro** | 150 Jokerów, 5 slotów; archetypy (flush, high card, +chips, ×mult) wynikają z puli, nie z nazwanej klasy; Challenge „Jokerless” odwraca grę | [Jokers](https://balatrowiki.org/w/Jokers), [Challenges](https://balatrowiki.org/w/Challenges) |
| **Slotbound** | podklasy przy 2★/3★ („branching class choices”), Imprints, Cores – build rośnie *w głąb* przez wchłanianie duplikatów; gracze chwalą „unit progression and evolution” (31) | `../gry/slotbound.md` |
| **Brotato** | tagi klas broni (2–6 sztuk tej samej klasy = bonus), postać wymusza klasę | karta `../gry/brotato.md` |
| **Vampire Survivors** | ewolucje broni (broń + pasywka na max = nowa broń), Arcana, Limit Break po pełnym ekwipunku | fragmenty wyszukiwarki (Fandom blokuje) |

Pokryte w P-099 (silniki stylów), P-106 (draft z profilu), `drzewko-w-runie.md` – tu tylko odnośnik. **Wniosek:** archetyp musi mieć *nazwę, którą gracz zobaczy* (Balatro pokazuje układ pokerowy i jego poziom; StS nazywa premie Pauper/Highlander) – nasza Waga jest widokiem, nie nazwą stylu po życiu (→ R7).

### 3.3 D3 – Warianty runów: seedy, dzienne, modyfikatory/wyzwania

| Gra | Rozwiązanie | Co działa | Co nie działa | Źródło |
| --- | --- | --- | --- | --- |
| **Slay the Spire** | **Daily Climb**: ten sam seed dla wszystkich, 3 losowe z 28 modyfikatorów dziennych (Draft, Sealed, Hoarder, Insanity, Cursed Run, Midas, Night Terrors, Terminal…), ranking; **Custom Mode** (po jednym Daily): dowolne modyfikatory + seed + postać + Ascension, **bez osiągnięć i rankingu**; seedy-kody (`1HITWONDER`, `CURSED`, `DRAFT`) włączają modyfikatory | modyfikatory zmieniają *start* (talia) albo *ekonomię* – 28 sztuk daje tysiące kombinacji | Custom bez osiągnięć = nikt nie gra „na poważnie” | [Daily Climb](https://slaythespire.wiki.gg/wiki/Daily_Climb), [Custom Mode](https://slaythespire.wiki.gg/wiki/Custom_Mode) |
| **Balatro** | 20 **Challenge Decks** (The Omelette: bez pieniędzy z blindów; Inflation: ceny +$1 po każdym zakupie; Jokerless: 0 slotów; Golden Needle: discard $1), odblokowane po wygranej 5 taliami, kolejne po każdej wygranej w wyzwaniu; wyzwań nie da się seedować, ale seed z wyzwania działa na zwykłej talii | wyzwanie = *gotowa* kombinacja reguł z nazwą; 20 sztuk | brak nagrody za wyzwanie (poza satysfakcją); osiągnięcia wyłączone | [Challenges](https://balatrowiki.org/w/Challenges) |
| **Risk of Rain 2** | 16 **Artefaktów** (20 z DLC): modyfikatory włączane dowolnie (Command: wybierasz przedmioty; Glass: 500% obrażeń, 10% HP; Swarms; Kin; Sacrifice); **kod każdego ukryty na tablicy w świecie**, potem próba w Bulwark's Ambry | mieszanka trudności i zabawy; odblokowanie = sekret + walka | – | [Artifacts](https://riskofrain2.wiki.gg/wiki/Artifacts) |
| **Dome Keeper** | **Guild Assignments**: 25 zleceń (16 + 9 DLC), 4 od startu (Showdown: jedna fala 3 000 / Challenge 8 000; Iron Contribution: 200 żelaza w 30 min bez potworów; Upside Down; Maze), każde w wersji Regular i Challenge → **odznaki** → sklep Gildii (licznik HP, ekwipunek, dodatkowe rerolle, automatyczna broń) | zlecenie *zmienia cel*, nie tylko trudność; nagroda trwała i konkretna | – | [Guild Assignments](https://domekeeper.wiki.gg/wiki/Guild_Assignments) |
| **Vampire Survivors** | per mapa 4 przełączniki: **Hyper** (prędkość wrogów +65–75%), **Hurry** (zegar ×2, +25% XP; relikt Sorceress' Tears), **Inverse** (mapa do góry nogami; wszystkie 11 reliktów + Gracia's Mirror), **Endless**; każdy odblokowany *czynem na tej mapie* (np. miniboss o 25:00) | przełączniki łączą się; odblokowanie = odkrycie | – | fragmenty: [dotesports](https://dotesports.com/indies/news/how-to-unlock-inverse-mode-in-vampire-survivors), [gamertweak](https://gamertweak.com/hyper-mode-vampire-survivors) (Fandom blokuje) |

**Wniosek:** trzy formy, od najtańszej: (a) **seed** – darmowy, daje „zagraj to co ja”; (b) **gotowe wyzwania z nazwą** (Balatro 20, Dome Keeper 25) – kombinacje reguł, które projektant sprawdził; (c) **modyfikatory à la carte** (StS Custom, RoR2) – najwięcej kombinacji, najmniej „powagi”. Dzienny run to (a) + 2–3 z (c).

### 3.4 D4 – Odblokowania i kolekcja

| Gra | Rozwiązanie | Co działa | Co nie działa | Źródło |
| --- | --- | --- | --- | --- |
| **Balatro** | Collection: 340 pozycji; **105 Jokerów od startu, 45 za warunki** jawne i *sterujące stylem*: The Duo „wygraj bez Pary”, The Order „bez Strita”, Matador „boss w 1 ręce bez discardów”, Merry Andy „wygraj w ≤ 12 rund”, Invisible Joker „nigdy > 4 Jokerów”, Hanging Chad „boss High Cardem”, Rough Gem „≥ 30 Karo w talii”; talie za liczbę odkryć; „Unlock All” wyłącza osiągnięcia | warunek odblokowania = *zadanie na inny styl*; odkrycie ≠ odblokowanie (dwa liczniki) | wiki nie mówi, czy warunki widać przed odblokowaniem | [Collection](https://balatrowiki.org/w/Collection), [Jokers](https://balatrowiki.org/w/Jokers) |
| **Brotato** | 74 postacie za czyny: Engineer „5 wieżyczek naraz”, Doctor „ulecz 200 HP w jednej fali”, Entrepreneur „3 000 materiałów naraz”, Sick „−5% regeneracji”, Pacifist „10 000 materiałów”; wygrana na Danger N → postać → przedmiot | cel odblokowania *opisuje* postać („zrób to, co ona robi najlepiej”) | – | [Characters](https://brotato.wiki.spellsandguns.com/Characters) |
| **Slay the Spire** | wynik runu (§3.9) odblokowuje karty i relikty postaci progami | nawet przegrana coś odblokowuje | – | [Score](https://slaythespire.wiki.gg/wiki/Score) |
| **Vampire Survivors** | każde odblokowanie (poza DLC) = osiągnięcie; **cele widoczne w menu Unlocks**; 15–18 sekretnych postaci (trumny, zaklęcia w Secrets) | gracz zawsze widzi 3–5 „następnych rzeczy do zrobienia” | liczby różnią się między źródłami | fragmenty: [gfinity – coffin](https://www.gfinityesports.com/article/vampire-survivors-coffin), [Steam dyskusja](https://steamcommunity.com/app/1794680/discussions/0/4631482569784827084/?ctp=16) |
| **Luck be a Landlord** | 152 symbole i 227 przedmiotów **od pierwszego spinu** (wątek 2021), Esencje (113) po 7 wygranych (jedno źródło), 186 osiągnięć | – | brak odblokowań treści = brak „nowego” w 20. runie; 20 pięter ratuje | [Steam dyskusja](https://steamcommunity.com/app/1404850/discussions/0/5755024051050143249), [gamezebo – Essences](https://www.gamezebo.com/walkthroughs/luck-be-a-landlord-essences/) |
| **Slotbound** | rzadkie jednostki od Etapu 2 (po patchu 16.11), Prism za 200 Originite + Crimson Hell; Collection w runie z filtrem frakcji | kolekcja pod ręką w runie | odblokowania za *walutę meta*, nie za czyny → „grind” (50 wzmianek) | `../gry/slotbound.md` |

**Wniosek:** najsilniejsze odblokowania to **zadania opisujące inny sposób gry** (Balatro, Brotato), widoczne z góry (VS). Odblokowanie za walutę (Slotbound) albo za czas (nasze „po 6 życiach”) jest odbierane jako grind.

### 3.5 D5 – Cele i questy sterujące stylem (w runie i między runami)

| Gra | Rozwiązanie | Co działa | Co nie działa | Źródło |
| --- | --- | --- | --- | --- |
| **Hades** | **Fated List of Minor Prophecies**: 55 proroctw za 20 Gemstones; Master of Arms „uciecz każdą z 6 broni” (10 Krwi Tytana), Goddess of the Hunt „wszystkie 12 łask Artemidy” (150 Gemstones), Useless Trinket „pokonaj Hadesa na ≥ 8 Heat”, Divine Pairings „wszystkie Duo”; nagrody odbierane ręcznie między runami; część ukryta do spotkania | proroctwa *wysyłają* gracza w nieużywane bronie, bogów, Heat; nagroda = zasób meta | lista niedostępna w runie (trzeba pamiętać) | [Quests](https://hades.wiki.fextralife.com/Quests) |
| **Slotbound** | **questy Fate Stones** w runie: 3 karty C/B/A, każda = kamień + quest („9 wygranych spinów w 8 fal”, „2 awanse na 2★ w 8 fal”, „wygraj bossa z ≤ 1 stratą”, „1 fala z dokładnie 1 ocalałą”); **questy ograniczające** (bez sklepu, bez Nudge, „Self-Sufficient”) max 2 na planszy, bez powtórek w runie, nowe po wygranym bossie, reroll raz na run | cel *krótki* („w ciągu N fal”), *gwarantowana* nagroda (kamień = pewna jednostka) = odpowiedź na „luck over skill”; dwa tematy nie naraz | dodane/przebudowane już w tydzień po premierze (8 nowych, niemożliwe usunięte) | [Fate Stone quests](https://wikily.gg/slotbound/fate-stone-quests), [Fate Stones](https://wikily.gg/slotbound/fate-stones) |
| **Dome Keeper** | zlecenia Gildii (§3.3) – cel *zamiast* zwykłego („dostarcz 200 żelaza”) | – | – | [Guild Assignments](https://domekeeper.wiki.gg/wiki/Guild_Assignments) |
| **Slay the Spire** | premie wyniku z nazwami: Pauper (bez rzadkich, 50), Highlander (bez duplikatów, 100), Curses! (≥ 5 klątw, 100), Mystery Machine (≥ 15 „?”), Light Speed (< 45 min, 50), Collector (4 kopie) | gracz *dowiaduje się po runie*, że grał „w jakiś sposób” – i następnym razem celuje w to świadomie | – | [Score](https://slaythespire.wiki.gg/wiki/Score) |

**Wniosek:** dwa rytmy: **między życiami** (Hades – długie proroctwa, zasób meta) i **w życiu** (Slotbound – „w ciągu N fal”, nagroda natychmiast). Oba razem robią to, czego nam brakuje: mówią graczowi, *co innego* może spróbować, i płacą mu za to.

### 3.6 D6 – Narracja i sekrety odkrywane przez runy

| Gra | Rozwiązanie | Źródło |
| --- | --- | --- |
| **Hades** | każdy run = nowe kwestie (Codex Achillesa – proroctwo „odsłoń 70 wpisów”), ukryte aspekty za warunek fabularny, proroctwa fabularne (Family Reunion, The Queen's Plan) | [Quests](https://hades.wiki.fextralife.com/Quests) |
| **CloverPit** | 2 zakończenia: Deadline #8 z 250 000+ pkt; „999 True Ending” dodatkowo **zignoruj 3 czerwone telefony** (jedno źródło); ukryte szuflady; deweloper: „hidden challenges, secret modifiers”; PC Gamer: pogoń za zakończeniami „more grind than intrigue” | [Escapist](https://www.escapistmagazine.com/cloverpit-explained/), [findingdulcinea](https://findingdulcinea.com/how-to-get-cloverpit-endings/), [PC Gamer](https://www.pcgamer.com/games/roguelike/cloverpit-review) |
| **Risk of Rain 2** | kody Artefaktów wyryte na tablicach w świecie; Rebirth „zejdź na Petrichor V z darem z poprzedniego życia” | [Artifacts](https://riskofrain2.wiki.gg/wiki/Artifacts) |
| **Vampire Survivors** | trumny, zaklęcia, 15–18 sekretnych postaci, relikty odblokowujące tryby | fragmenty (§3.3) |
| **Inscryption – Kaycee's Mod** | poziomy wyzwań odblokowują **dev logi** (fabuła), talie startowe i karty | [Kaycee's Mod – challenges](https://sites.google.com/view/kaycees-mod-general-info/unlocks/challenges) |
| **Dead Cells** | Boss Stem Cells 1–5 otwierają *drzwi* do nowych biomów i zakończeń (BSC 1: Ancient Sewers, Ramparts; BSC 5: Astrolab) | [Boss Stem Cell](https://deadcells.wiki.gg/wiki/Boss_Stem_Cell) |

**Wniosek:** sekret działa, gdy *coś zmienia* (aspekt, tryb, biom), nie gdy jest tylko tekstem; ale tekst dozowany *za czyny* (Hades) jest najtańszą nitką, jaką gra może mieć. CloverPit pokazuje granicę: zakończenie za „zignoruj 3 telefony” bez wskazówki = grind.

### 3.7 D7 – Zdarzenia losowe

| Gra | Rozwiązanie | Źródło |
| --- | --- | --- |
| **Slay the Spire** | pokoje „?” z wyborem (Ascension 15: mniej dobrych wyników); Daily „Deadly Events” – „?” mogą kryć elity | [Ascension](https://slaythespire.wiki.gg/wiki/Ascension), [Daily Climb](https://slaythespire.wiki.gg/wiki/Daily_Climb) |
| **Peglin** | Cruciball 2: minibossy w spotkaniach „?” | [Cruciball](https://peglin.wiki.gg/wiki/Cruciball) |
| **Risk of Rain 2** | Shrine of Chance (55/45, +40%), Shrine of the Mountain (Artefakt Prestige: co etap) | `2026-11-22_uproszczenie_sklep_przedmioty.md` §3, [Artifacts](https://riskofrain2.wiki.gg/wiki/Artifacts) |
| **Dome Keeper** | zlecenia zmieniają skład fal (Projectile Hell: tylko latające i strzelające) | [Guild Assignments](https://domekeeper.wiki.gg/wiki/Guild_Assignments) |

**Wniosek:** zdarzenie z *wyborem* (StS „?”) zapamiętuje się bardziej niż zdarzenie-ofiara. Nasi Szczególni to ofiary o specjalnym łupie; brak im zdania do powiedzenia (→ §6 M-H).

### 3.8 D8 – Ryzyko dobrowolne: drabina vs à la carte

| Gra | Rozwiązanie | Co działa | Co nie działa | Źródło |
| --- | --- | --- | --- | --- |
| **Hades** | **Pact of Punishment**: 15 warunków (16 w Hell Mode) o własnej cenie w Heat (Hard Labor 1/rangę ×5: +20% obrażeń; Tight Deadline 2+3: −2:00 na region; Approval Process: −1 opcja łaski; Underworld Customs: oddaj łaskę przy wyjściu z regionu; Routine Inspection: wyłącz 3 talenty Lustra/rangę); max 61–63 Heat; **nagroda per broń za każdy nowy poziom Heat** (Krew Tytana / Diament / Ambrozja) – stąd rada „po jednym punkcie naraz” | gracz *składa własną* trudność z 15 klocków; nagroda wiąże Heat z aspektami (D1) i proroctwami (D5) | „skok o 5 Heat przepada nagrody 1–4” – zasada, którą trzeba znać | [RPG Site](https://rpgsite.net/feature/10287-hades-pact-of-punishment-heat-modifiers-and-how-to-maximize-your-rewards), [thegamer](https://www.thegamer.com/hades-heat-pact-punishment-trivia/) |
| **Inscryption – Kaycee's Mod** | **punkty wyzwań**: 14 wyzwań po 5–50 pkt (No Clover 5: bez rerolla; Single Candle 30: jedno życie; Grizzly Bosses 50), poziom 1 = 5 pkt, 2 = 15, dalej 10 × poziom do 12; poziomy odblokowują talie startowe (8), karty, dev logi | każdy poziom = *dowolna* kombinacja o danej sumie | suma 240 vs deklarowane 250 (rozjazd na stronie) | [Kaycee's Mod – challenges](https://sites.google.com/view/kaycees-mod-general-info/unlocks/challenges) |
| **Slay the Spire** | Ascension 1–20 kumulatywne, *per postać* (A1: +60% elit … A10: klątwa startowa, A15: gorsze zdarzenia, A20: dwóch bossów); +5% wyniku za poziom | per postać = 80 celów | drabina: brak wyboru *czego* się boisz | [Ascension](https://slaythespire.wiki.gg/wiki/Ascension) |
| **Peglin** | Cruciball 1–20 (C8: brak złota startowego; C15: wróg dodatkowa tura przy przeładowaniu; C20: każdy boss z unikalną zmianą); Orby i Relikty **pamiętają najwyższy Cruciball**, z którym wygrały | ślad per przedmiot (jak naklejki Balatro) | – | [Cruciball](https://peglin.wiki.gg/wiki/Cruciball) |
| **Dead Cells** | 5 Boss Stem Cells, każda *otwiera treść* (drzwi, biomy, zakończenie) i mnoży łup komórek ×2/×3 | trudność jako klucz, nie kara | – | [Boss Stem Cell](https://deadcells.wiki.gg/wiki/Boss_Stem_Cell) |
| **Brotato** | Danger 0–5; wygrana na każdym → postać → przedmiot | drabina z nagrodą-łańcuchem | – | [Characters](https://brotato.wiki.spellsandguns.com/Characters) |
| **Balatro** | stawki per talia (§3.1) – drabina z naklejką | – | – | [Stakes](https://balatrowiki.org/w/Stakes) |

**Wniosek:** autor wyklucza „poziomy trudności” – i słusznie, bo **drabinę już mamy (Kręgi)**. Czego nie mamy, to **à la carte z ceną i premią** (Hades, Kaycee): gracz sam wybiera *jakie* utrudnienie, a gra płaci mu jawną liczbą. To inna dźwignia niż Krąg: Krąg mówi „trudniej”, Klauzula mówi „inaczej, a za to więcej”.

### 3.9 D9 – Wyniki i rankingi

| Gra | Rozwiązanie | Źródło |
| --- | --- | --- |
| **Slay the Spire** | wynik liczony jawnie (5/piętro, 2/wroga, boss 50/100/150, +5%/Ascension) + ~20 nazwanych premii (§3.5); wynik → odblokowania postaci | [Score](https://slaythespire.wiki.gg/wiki/Score) |
| **Dome Keeper** | tryb **Prestige** = osobna gra o wynik (mnożnik kobaltu × baza), 4 warianty (Countdown, Endless, Fixed Cobalt, Miner), **ranking per wariant z sezonami** po każdej dużej aktualizacji; wpis pokazuje keepera, gadżet, kopułę | [Prestige](https://domekeeper.wiki.gg/wiki/Prestige) (strona oznaczona jako nieaktualna po 4.0) |
| **Slotbound** | rankingi online: czas przejścia kampanii i fale Endless (naprawy w v1.0.2–1.0.3) | `../gry/slotbound.md` |
| **Balatro** | brak rankingów; za to naklejki stawek i profil ze statystykami | [Stakes](https://balatrowiki.org/w/Stakes) |

**Wniosek:** ranking online to P23 (po premierze). Ale **lokalny rekord z nazwą** (Peglin: „ten Orb wygrał na C12”, Balatro: naklejka, StS: „Pauper”) działa bez serwera i jest powodem do powtórki.

### 3.10 D10 – „Jeszcze jeden run”: długość, start, restart

| Gra | Fakt | Źródło |
| --- | --- | --- |
| **Slotbound** | średnia sesja ≈ 12 min (vaporlens), ukończenie ≈ 15 h; v1.0.3: **„Give Up” w pauzie wypłaca Originite**; od 16.11 waluta także za przegraną | `../gry/slotbound.md` |
| **Brotato** | 20 fal; Endless włączany na ekranie trudności **albo tuż przed falą 20**; po fali 20 run liczy się jako wygrana niezależnie od tego, kiedy zginiesz; Harvesting −20%/falę zamiast +5% (gra sama wygasza run) | [Endless Mode](https://brotato.wiki.spellsandguns.com/Endless_Mode) |
| **CloverPit** | runy „od 5 minut do 2 godzin” (recenzja użytkownika), dług co 3 rundy jako metronom | [Escapist](https://www.escapistmagazine.com/cloverpit-explained/), [gamebrain](https://gamebrain.co/game/cloverpit) |
| **Vampire Survivors** | 30 min i koniec; Hurry ×2 skraca do 15 | fragmenty (§3.3) |
| **StS – Custom** | modyfikatory startu (Draft 15×3, Sealed 10 z 30, Insanity 50 losowych) – **pierwsze 2 minuty inne za każdym razem** | [Custom Mode](https://slaythespire.wiki.gg/wiki/Custom_Mode) |
| **Luck be a Landlord** | wygrana otwiera piętro i Endless; „wybór po każdym spinie” = zmęczenie (nasz wcześniejszy raport) | [Steam dyskusja](https://steamcommunity.com/app/1404850/discussions/0/5755024051050143249) |

**Wniosek:** „jeszcze jeden” zależy od (a) tego, czy *początek* jest inny (StS Draft/Sealed), (b) czy porażka coś zostawia (Slotbound po patchu, nasze Blizny – mamy), (c) czy da się *wyjść z honorem* (Give Up z wypłatą, Brotato „wygrana od fali 20”). U nas każde życie zaczyna się identycznie i nie ma „wyjścia” poza śmiercią.

---

## 4. Wzorce i antywzorce

- **W1. Regrywalność = liczba nazwanych „pierwszych razów”.** Balatro 120 (talia × stawka), StS 80 (postać × Ascension), Hades 24 aspekty × poziomy Heat, Peglin „orb wygrał na C-n”. Każdy zostawia *ślad* (naklejka, odznaka, wpis). Bez śladu wygrana jest jedna.
- **W2. Odblokowanie opisuje styl, nie czas.** Brotato „5 wieżyczek naraz”, Balatro „wygraj bez Pary”, Peglin „100 Ballwark”. „Po 6 życiach” (nasz Pokutnik, P-074) to fallback, nie powód.
- **W3. Cele widoczne z góry, w 2–3 horyzontach** (VS Unlocks, Hades Fated List, Slotbound 3 karty C/B/A): zawsze coś blisko, coś dalej, coś na później.
- **W4. Ryzyko à la carte z ceną i premią jawną liczbą** (Hades 1–5 Heat/warunek, Kaycee 5–50 pkt) obok drabiny (Kręgi). Premia musi być *per nowy poziom*, nie „za najwyższy”.
- **W5. Wariant runu to przede wszystkim inny START** (StS Draft/Sealed/Insanity, Balatro Erratic, Dicey epizody) – reszta pętli może zostać identyczna.
- **W6. Cel w runie jest krótki, nieprzeszkadzający i gwarantowany** (Slotbound: „w ciągu N fal”, max 2 ograniczające, bez powtórek, nagroda pewna). Cel „do końca runu” (Hades) idzie między runy.
- **W7. Porażka coś zostawia i da się ją wybrać** (Blizny – mamy; „Give Up” z wypłatą; Brotato wygrana od fali 20).
- **W8. Seed jest darmowy i społeczny** (StS kody, Balatro seedy z wyzwań na zwykłej talii). Przy F11 mamy go za zero.
- **W9. Ranking lokalny przed rankingiem online** (Balatro profil i naklejki bez serwera). Serwer = P23.
- **W10. Narracja za czyny, nie za czas** (Hades proroctwa fabularne, Kaycee dev logi) – i zawsze z *efektem*, nie tylko tekstem.

**Antywzorce:** odblokowania za walutę meta (Slotbound Originite → „grind” 50 wzmianek); zakończenie za czyn bez wskazówki (CloverPit „3 telefony”); tryb bez osiągnięć (StS Custom – gracze omijają); wszystko od startu (LBAL – brak „nowego”); 74 postaci, z których gra się pięcioma; jackpot 1 : 620 000; drabina trudności jako *jedyna* oś (po Kręgu VII pustka); ranking jako *jedyna* motywacja endless.

---

## 5. Dla naszej gry – dźwignia po dźwigni

Oznaczenia: **SCALA** = korzysta z istniejących danych/systemów, zmienia je lub łączy; **DOKŁADA** = nowy system `RefCounted`/ekran. Ocena wpływ × koszt: niski / średni / wysoki. Status wobec kanonu: mieści się w MVP / nowa decyzja (D-n) / dotyka POZA_MVP P-n lub §5.

### R1 · Oblicza postaci (D1) – **SCALA** (`CharacterDef`, cele odblokowania H3)

**Co:** każda z 5 postaci dostaje drugie (docelowo trzecie) **Oblicze**: ten sam portret, inna *zasada startu* – nie mnożnik. Przykłady w naszych pojęciach (ROBOCZE, do Projektanta perków): Rzeźnik „Oprawca” – start z Klatką z Piaskiem **i** Hakiem, ale 3 pierścienie; Pokutnik „Spowiednik” – start ze Spowiednikiem zamiast Maszyny, Wyroki tier II niedostępne do 25% Progu; Hazardzista „Lichwiarz” – start z Drobnym Drukiem już podpisanym (jawny: +2:00 piasku, pierwsza Danina ×2); Zegarmistrz „Bez Rąk” – ręczne kładzenie ofiar niemożliwe przez pierwsze 2 minuty, 2 Katów; Skazaniec „Bez Twarzy” – losowe Oblicze innej odblokowanej postaci (= Metamorphosis z RoR2). **Odblokowanie Oblicza = czyn tą postacią** (W2): „wygraj życie Rzeźnikiem bez Pokuty”, „ocal 10 Naznaczonych Pokutnikiem”, „przeżyj 20 min Hazardzistą z Czarną co Daninę” – warunki jawne na ekranie postaci (jak dziś `UnlockGoalRow`).
**Z czego:** Hades aspekty (6 × 4), Balatro łańcuch talii (Magic po Red), Peglin Balladin, Dicey epizody.
**Kogo dotyczy:** Projektant perków (dane `CharacterDef` – nowe `unlock.goals` kinds u Mechanika), Mechanik (goal kinds: `won_without_family`, `marked_spared`, `life_time_with`), Grafik (karta Oblicza = pieczęć/wstążka na istniejącym portrecie, **bez nowych ilustracji** w pierwszym kroku), Analityk (±10% H4 per Oblicze).
**Status:** H2 mówi „5 postaci, 1 plus / 1 minus” – Oblicze zachowuje 1+/1−, ale dodaje warianty startu → **nowa decyzja** (rozszerzenie H2); B6 (perki postaci) nienaruszone (to nie perki, to inne dane startu); P19 „postacie z latami” – Oblicze *może* użyć Lat (Lichwiarz: Kajdany od 15%) → pytanie do autora, czy P19 wraca w tej formie.
**Ryzyko:** rozmycie tożsamości postaci; balans ×2 pracy Analityka. Łagodzenie: Oblicze = jedna zasada, reszta postaci bez zmian.
**Ocena:** wpływ **wysoki** × koszt **niski–średni** (dane + 3–4 nowe rodzaje celów + pieczęć na karcie).

### R2 · Klauzule – ryzyko dobrowolne à la carte z puli Kajdan (D8) – **SCALA** (Kajdany `ShackleDef` 18, Pakty Blizn, Podsumowanie)

**Co:** przed życiem (na ekranie postaci, pas pod podestem jest dziś pusty – D13b) gracz może **podpisać 0–3 Klauzule**: to istniejące karty Kajdan (18: 12 + 6) założone *od pierwszej sekundy* na własne życzenie, każda z jawną **ceną w Niepokoju** (1–3, jak Heat) i **premią liczbą**: Blizny ×(1 + 0,10 × suma) i/lub Lata z Daniny +1 na Klauzulę (ROBOCZE – Analityk). Demon komentuje jak przy Drobnym Druku, ale wszystko jawne (F9). Krąg zostaje drabiną Progu (L5) – Klauzule są *poprzeczne*: ten sam Krąg, inny kształt życia. **Ślad (W1):** pierwsza wygrana z daną Klauzulą = pieczęć przy niej w Rejestrze (R4) i na karcie postaci (jak naklejki stawek).
**Scalenie z Paktami Blizn:** dziś 3 Pakty (Hours/Flesh/Flock) działają „na zawsze” z ceną, od Kręgu V jeden (D13). Propozycja do rozważenia: Pakty zostają w Drzewie, ale ich **cena** staje się Klauzulą (dobrowolną, z premią), a plus – zwykłym perkiem. Wtedy `ScreenPactChoice` (Krąg V) staje się ekranem Klauzul dla wszystkich Kręgów – **jeden ekran mniej**, ta sama scena. To zmiana B2/D13 → tylko autor.
**Z czego:** Hades Pact of Punishment (15 warunków, nagroda per poziom), Inscryption Kaycee (punkty 5–50), Balatro stawki/naklejki, Peglin ślad per przedmiot.
**Kogo dotyczy:** Mechanik (`ShackleSystem.apply_voluntary`, premia w `LifeSystem.settle`, snapshot), Projektant perków (które z 18 Kajdan nadają się jako Klauzule; ceny 1–3), Grafik (pas na ekranie postaci; pieczęć), Analityk (czy premia nie robi z Klauzul „obowiązku” – jak `pact_pick_share > 80%`).
**Status:** Kajdany jako kara z profilu (L4, D244) bez zmian – Klauzula to te same dane użyte wcześniej; **nowa decyzja** (dobrowolne Kajdany + premia); wariant z Paktami dotyka B2/D13/D13b; **nie** jest to P27 „Kontrakt na start = wybór stylu” (Klauzula utrudnia, nie wybiera stylu) – ale sąsiaduje, więc pytanie.
**Ryzyko:** gracz bierze zawsze te same 3 „tanie” Klauzule (Hades: „free heat”). Łagodzenie: premia per *nowa* kombinacja (pieczęć), nie per życie; Analityk mierzy rozkład.
**Ocena:** wpływ **wysoki** × koszt **średni** (logika mała, UI 1 pas + pieczęcie; dane są).

### R3 · Zlecenia demona – cele w życiu z gwarantowaną nagrodą (D5) – **SCALA** (cele schematów 30/60 `SchematicSystem`, Danina, Drobny Druk)

**Co:** zamiast celów schematów „30 ofiar w rodzinie” (które P-108 proponuje wyciąć) – **3 Zlecenia** w rogu HUD (jak 3 karty Fate Stones): stopnie C / B / A, każde „w ciągu N Danin” (nasz takt – W8 z poprzedniego raportu), z nagrodą *pewną* i *jawną*: C → +0:30 piasku albo 30 Krwi/Dusz; B → przedmiot z Lady za darmo albo +2 Lata; A → Schemat tier II/III za darmo (to dzisiejsza nagroda celu) albo Koperta. Przykłady (ROBOCZE, do Projektanta): C „5 Wyroków w ciągu 2 Danin”, „ocal 1 Naznaczonego przed następną Daniną”, „zapłać Daninę Krwią”; B „3 zabójstwa z Passą ≥ 10 w ciągu 3 Danin”, „2 Ocalonych do Chóru w ciągu 3 Danin”, „nie kupuj nic w Ladzie przez 2 Daniny” (ograniczające – max 1 naraz, jak Slotbound); A „Próba: 5 wygranych z rzędu”, „zbuduj Maszynę tier III przed 50% Progu”, „sprzedaj część ciała i przeżyj 5 Danin”. Zasady z Slotbound: żadne Zlecenie nie powtarza się w życiu; dwa tego samego tematu nie naraz; nowe po spłaconej Daninie na miejsce wykonanego/przepadłego; **oferta z profilu runu odwrotnie niż Kajdany** – 2 Zlecenia w *twoim* stylu + 1 w *cudzym* (hamulec 50/50 i zaproszenie do zmiany, spójne z P-106 „2 styl + 1 ogólna”).
**Dlaczego u nas:** demon jest już zleceniodawcą (Danina, Drobny Druk, oferta schematów) – Zlecenie to ta sama rola, jeden widok. Rozwiązuje też „cel schematu = czekanie na 30 ofiar” (bez decyzji) → cel z *wyborem*, który nagradza styl.
**Z czego:** Slotbound Fate Stone quests (C/B/A, „w ciągu N fal”, limit ograniczających, brak powtórek), Hades Fated List (między życiami – zob. R4), Dome Keeper zlecenia (cel zamiast celu).
**Kogo dotyczy:** Mechanik (`QuestSystem` jako przeróbka celów `SchematicSystem` – ten sam licznik zdarzeń; akcja `quest_reroll` za Lata 3 jak dziś reroll oferty), Projektant perków (katalog ~30 Zleceń jako dane), Grafik (3 kafle w HUD, bez ekranu), Analityk (`quest_complete_rate` per stopień, czy Zlecenia nie wydłużają życia 50/50 bardziej niż stylów).
**Status:** mieści się w MVP, jeśli *zastępuje* cele schematów i ofertę demona (S-decyzje D4/D5b – zmiana treści celu, nie zasady „schemat za cel”); w wariancie P-108 (schematy jako towar) Zlecenia są jedynym źródłem darmowych Schematów. **Nowa decyzja** co do nagród innych niż Schemat.
**Ryzyko:** HUD zatłoczony; Zlecenia „ograniczające” frustrują przy Daninie. Łagodzenie: max 1 ograniczające, przepadek bez kary.
**Ocena:** wpływ **wysoki** × koszt **średni**.

### R4 · Rejestr Piwnicy – kolekcja z odblokowaniami za czyny (D4, D6) – **SCALA** (cele odblokowania postaci `unlock.goals`, Kodeks z P-106, P-053)

**Co:** jedna księga w menu i w pauzie (jak Collection Balatro w runie): zakładki Potępieni (Ciężary, Niewinny, Szczególni), Maszyny (12), Przedmioty/Karty, Kajdany, Klauzule, Oblicza, Wspomnienia (R6). Każdy wpis: *odkryty* (widziałeś) / *odblokowany* (może się pojawić) / *pieczęć* (wygrałeś z tym – W1). **Część treści zamknięta za czynami jawnymi** – tym samym mechanizmem co postacie (`unlock {mode, goals[{kind, target}]}`): np. 6 z 36 przedmiotów, 2 z 5 Szczególnych (Jubiler z P-104 jako nagroda „zabij 50 w Próbie”), Maszyny tier III za „zbuduj 10 tier II”, 4 z 18 Kajdan jako Klauzule za „wygraj z 2 Klauzulami”. Warunek **opisuje styl** (W2): „wygraj życie bez Lady” → przedmiot „Pusta Kieszeń”; „0 Wyroków przez 10 min” → Łaska duszna; „Passa 25” → Hak II.
**Z czego:** Balatro 45/150 z warunkami, Brotato postacie za czyny, VS Unlocks widoczne, Hades Codex (proroctwo „70 wpisów”), Slotbound Collection w runie.
**Kogo dotyczy:** Mechanik (uogólnienie `CharacterSystem.check_unlocks` na dowolny `Def` z polem `unlock`; `Meta.unlocked[]`), Projektant perków (co za co – ok. 20–30 warunków), Grafik (ekran księgi – 1 ekran, może zastąpić wycofywany Stół kreślarski/plansza drzewka w P-108), Analityk (`unlock_life_index` per wpis – nic > 30 żyć).
**Status:** P-053 (karty `NEW` Kręgami) – ta propozycja ją zawiera i zastępuje „Kręgami” przez „czynami”; **P8** „Kolekcja kart – kosmetyczna, nigdy albo po Steam” – Rejestr *nie jest* kosmetyczny (gating), ale dotyka P8 → pytanie do autora; `NEW` na kartach (D106 nie ujawnia zawartości Kopert – Rejestr pokazuje tylko *odkryte* karty). Nowa decyzja.
**Ryzyko:** gating treści, którą gra ma od startu, może być odebrany jako sztuczne wydłużanie; „Unlock All” jak Balatro (wyłącza pieczęcie) dla niecierpliwych. Pierwsze życia (H1) bez wzmianki o Rejestrze – odsłania się po pierwszej śmierci.
**Ocena:** wpływ **wysoki** × koszt **średni** (1 ekran + uogólnienie istniejącego mechanizmu + dane).

### R5 · Dzienny Kontrakt i seed w Podsumowaniu (D3, D9) – **SCALA** (`begin_life {seed, overrides}`, Klauzule R2, Podsumowanie)

**Co:** (a) **seed** pokazany w Podsumowaniu i na ekranie postaci (`SEED 7F3K-…`, pole do wpisania; „ZAGRAJ TEN SAM” po śmierci) – przy F11 to zero logiki; (b) **Dzienny Kontrakt** w menu: seed z daty, narzucona postać/Oblicze, **2 Klauzule + 1 Zlecenie A** wylosowane z daty, jedno podejście dziennie, wynik = `years_peak` (a przy wygranej czas do wygranej), lokalny rekord i historia 7 dni; osiągnięcia i Blizny **liczą się** (anty-wzorzec StS Custom); (c) opcjonalnie **Tygodniowy Kontrakt** = 3 Klauzule + inny Krąg. Rankingi online dopiero w P23 – lokalna lista jest gotowa na podpięcie Steam leaderboards.
**Z czego:** StS Daily Climb (seed + 3 z 28), Balatro seedy, Dome Keeper sezony, Dead Cells daily (nazwa w nawigacji wiki – nieopisane).
**Kogo dotyczy:** Mechanik (seed z daty, `Meta.daily{date, done, best}`, UI czyta `life_started.seed`), Grafik (pozycja w menu `DAILY CONTRACT`, wiersz seedu), Analityk (czy seedowany start jest „uczciwy” – rozrzut `years_peak` między seedami tego samego dnia dla bota).
**Status:** mieści się w MVP technicznie (F11, F12); menu (D211) dostaje jedną pozycję → nowa decyzja; rankingi P23 nienaruszone.
**Ryzyko:** mała – jedyne: seed musi obejmować *wszystko* (dziś `Rng` per system z master seedu – tak).
**Ocena:** wpływ **średni** × koszt **niski**.

### R6 · Wspomnienia jako nitka fabularna i sekrety z efektem (D6) – **SCALA** (`DemonLineDef`, P-106 „Wspomnienia”, Scena Demona, Lombard)

**Co:** każda postać ma 6–8 **Wspomnień** – krótkie teksty (2–3 zdania w dymku demona albo na karcie), odsłaniane *za czyny*, nie za czas: pierwsze Kajdany, pierwsza Scena, pierwsza wygrana, sprzedana Głowa (P29 „sama Głowa”), życie bez Drobnego Druku, 100 Lat Pokutą bez Wyroku… Razem składają odpowiedź „dlaczego sprzedałeś duszę” – inną dla każdej postaci. Jeśli P-106 wejdzie z nazwą „Wspomnienia” dla perków: poziom III perku = ta sama ilustracja „wyostrzona” **i** jedno zdanie wspomnienia – fikcja i mechanika w jednym (bez osobnego systemu). **Sekrety z efektem** (W10): 2–3 na grę, każde zmienia coś mechanicznie: „Głowa jako ostatnia” → Oblicze Skazańca „Bez Twarzy”; „wygraj Kręg VII” → Klauzula ukryta „Ostatnie Słowo” (demon milczy do końca życia, ×1,5 Blizn); „0 Kopert przez całe wygrane życie” → przedmiot. Każdy sekret ma **wskazówkę w Rejestrze** (`???` + jedna linia), nie jak CloverPit.
**Kogo dotyczy:** Projektant perków/Kustosz (teksty PL/EN), Mechanik (flagi `Meta.memories[]`, warunki jako `unlock.goals`), Grafik (karta Wspomnienia = istniejący `PactCard`/karta Kajdan).
**Status:** mieści się w MVP jako treść (demon i kwestie są); P20 (finał na cały ekran) i P29 (osiągnięcie) nienaruszone, ale P29 dostaje odpowiedź w grze → pytanie.
**Ryzyko:** teksty wymagają redakcji; PEGI 18 bez zmian.
**Ocena:** wpływ **średni** × koszt **niski**.

### R7 · Profil życia i rekordy w Podsumowaniu (D2, D9) – **SCALA** (`life_settled.summary`, premie Blizn D6, `Meta.best_*`)

**Co:** Podsumowanie (ekran jest) dostaje: (a) **nazwę stylu życia** z Wagi – `KRWAWE · 71%` / `DUSZNE` / `PÓŁ NA PÓŁ` – i rekord *dla tego stylu i postaci*; (b) nazwane premie Blizn rozszerzone z 2–3 do ~15 jak w StS (dziś: „pierwszy Ocalony”, „pierwsze Trofeum”): `CZYSTE RĘCE` (0 Wyroków, +X), `BEZ LADY`, `SAMA GŁOWA`, `PASSA 30`, `TRZY MASZYNY III`, `BEZ KOPERT`, `WSZYSTKIE DANINY` – każda z liczbą; (c) tabela rekordów `POSTAĆ × KRĄG`: najdłuższe życie, najwięcej Lat, najszybsza wygrana, Klauzule; (d) seed (R5). Premie są jednocześnie *kandydatami na warunki odblokowań* w R4 – jedna lista, dwa użycia.
**Z czego:** StS Score (Pauper, Highlander, Curses!, Light Speed), Balatro naklejki/profil, Peglin „najwyższy Cruciball per Orb”.
**Kogo dotyczy:** Analityk (wzór Blizn D6 – premie to jego domena; tu tylko *nazwy i widoczność*), Mechanik (`summary.bonuses[]` już istnieje jako wiersze – rozszerzyć), Grafik (2 wiersze + zakładka rekordów).
**Status:** mieści się w MVP (D6: premie dobiera Analityk; wygląd Podsumowania B1/B4).
**Ocena:** wpływ **średni** × koszt **niski**.

### R8 · Inny początek i wyjście z honorem (D10) – **SCALA** (Zsyp pierwsza fala, `restarted`, pauza)

**Co:** (a) **pierwsze 2 minuty z seedu, nie z szablonu**: pierwsza fala losuje skład z 3 „otwarć” (ROBOCZE: Ciężcy – zachęta do Wyroku; Skruszeni – do Pokuty; 1 Naznaczony – do Próby), Oblicze/Klauzula zmienia start fizycznie (3 pierścienie, pomocnik, podpisany Druk) – StS Draft/Sealed dla naszej gry; (b) **„Oddaj Głowę”** – przycisk w pauzie, który kończy życie *z rozliczeniem* (dziś `restarted` tylko narzędziowo, UI nie wywołuje – `../../mechaniki/00_przeglad_petla_gry.md`, brzegi M3): Blizny za czas liczone normalnie, bez premii „przeżycia”, demon kwituje jedną kwestią; (c) skrót `R` na ekranie śmierci = nowe życie tą samą postacią z pominięciem plansz (poza odblokowaniami).
**Z czego:** Slotbound „Give Up” z wypłatą (v1.0.3), Brotato „wygrana od fali 20”, StS modyfikatory startu.
**Kogo dotyczy:** Mechanik (akcja `give_up` = `end_life(restarted)` z UI; `ChuteSystem.first_wave_profile`), Grafik (przycisk), Analityk (czy „Oddaj Głowę” nie staje się exploitem Blizn/min – premia D6 tylko za `sand_out`).
**Status:** mieści się w MVP (D204 fale bez kumulacji bez zmian; D249 Lombard – „Oddaj Głowę” to fikcyjnie to samo co Głowa jako ostatnia → pytanie, czy to ten sam przycisk).
**Ocena:** wpływ **średni** × koszt **niski**.

### R9 · Endless jako „Krąg bez dna” (notatka, autor już zdecydował)

Autor wprowadza endless – tylko dopasowanie do kanonu, bez badania: po drugim 100% Progu demon proponuje `ZOSTAŃ` (zamiast od razu `NEW CIRCLE UNLOCKED`, D11/D189): Lata liczą dalej jako wynik, Próg rośnie o +50% co „okrążenie” (Brotato Endless Factor), co 10% nowe Kajdany **bez wyboru** (Ostatnie Kajdany ×n), Danina −5 s co 10 Lat bez dolnego limitu 60 s, Chór/Passa bez zmian; wynik do rekordów R7 i Dziennego Kontraktu R5. Brotato wygasza endless karą do Harvestingu (−20%/falę) – u nas tę rolę pełnią Kajdany i Danina. Wpływ (dla endless) wysoki × koszt niski; **DOKŁADA tylko stan `endless` w `YearsSystem`**.

### Tabela zbiorcza

| # | Propozycja | Dźwignia | SCALA / DOKŁADA | Wpływ | Koszt | Kanon |
| --- | --- | --- | --- | --- | --- | --- |
| R1 | Oblicza postaci | D1, D10 | SCALA (`CharacterDef`, H3) | wysoki | niski–średni | nowa decyzja (H2+); pytanie P19 |
| R2 | Klauzule (dobrowolne Kajdany z premią) | D8, D3 | SCALA (`ShackleDef`, Pakty, Podsumowanie) | wysoki | średni | nowa decyzja; wariant z Paktami dotyka B2/D13; sąsiaduje z P27 |
| R3 | Zlecenia demona | D5, D2 | SCALA (cele schematów, Danina) | wysoki | średni | MVP, jeśli zastępuje cele 30/60 (D4/D5b); nagrody – decyzja |
| R4 | Rejestr Piwnicy z odblokowaniami za czyny | D4, D6, D9 | SCALA (`unlock.goals`, Kodeks P-106) | wysoki | średni | nowa decyzja; zawiera P-053; dotyka P8 |
| R5 | Dzienny Kontrakt + seed | D3, D9 | SCALA (`begin_life seed/overrides`, R2) | średni | niski | MVP technicznie; menu D211 +1 |
| R6 | Wspomnienia + sekrety z efektem | D6 | SCALA (`DemonLineDef`, P-106) | średni | niski | MVP (treść); pytanie P29 |
| R7 | Profil życia i rekordy | D9, D2 | SCALA (Podsumowanie, D6) | średni | niski | MVP |
| R8 | Inny początek, „Oddaj Głowę”, szybki restart | D10 | SCALA (Zsyp, `restarted`) | średni | niski | MVP; pytanie D249 |
| R9 | Endless = Krąg bez dna | – | SCALA (`YearsSystem`) | (autor) | niski | D11/D189 – dopasowanie |

---

## 6. Osobna lista: nowe mechaniki, które najbardziej poprawiłyby grę

Lista z perspektywy „co dodać”, nie „którą dźwignię”. Odrzucone wymienione na końcu.

| # | Mechanika | Co dokładnie | Wpływ | Koszt | SCALA / DOKŁADA | Uwaga kanon |
| --- | --- | --- | --- | --- | --- | --- |
| M-A | **Klauzule** (R2) | 0–3 Kajdan na własne życzenie przed życiem, cena 1–3 Niepokoju, premia Blizn/Lat liczbą, pieczęć za pierwszą wygraną | wysoki | średni | SCALA | nowa decyzja |
| M-B | **Zlecenia demona** (R3) | 3 cele C/B/A „w ciągu N Danin”, 2 w stylu + 1 obok, nagroda pewna (piasek / przedmiot / Lata / Schemat), max 1 ograniczające | wysoki | średni | SCALA (cele schematów) | MVP przy zamianie celów |
| M-C | **Oblicza postaci** (R1) | drugi start każdej postaci jako inna zasada, odblokowany czynem tą postacią | wysoki | niski–średni | SCALA (`CharacterDef`) | H2+; P19 pytanie |
| M-D | **Rejestr Piwnicy** (R4) | księga odkryte / odblokowane / pieczęć; 20–30 treści za czyny opisujące styl; wskazówki do sekretów | wysoki | średni | SCALA (`unlock.goals`) | P8, P-053 |
| M-E | **Dzienny Kontrakt + seed** (R5) | seed widoczny i wpisywalny; dzienny: seed daty + postać + 2 Klauzule + 1 Zlecenie; rekord lokalny | średni | niski | SCALA (`begin_life`) | menu +1 |
| M-F | **Szczególni jako zdarzenia z wyborem** (D7) | Szczególny po zejściu Zsypem **mówi** (dymek demona): Lichwiarz – „pożyczę 2:00, oddasz 3:00 za 5 Danin” / połóż go na Maszynie; Kapłan – „ocal mnie, a Chór ×2 przez 3 Daniny” / Wyrok; Hazardzista – „rzuć o moje Trofeum: 50/50 ×3” / normalnie; Kowal – „+1 Gniazdo za 150 Krwi” / Alembik. Dwa przyciski, liczby jawne (F9), 20 s na decyzję *bez pauzy*, potem zwykła ofiara. Zastępuje 5 osobnych „specjalnych Trofeów/efektów w Chórze” jedną regułą: **Szczególny = oferta**. | średni | średni | **częściowo DOKŁADA** (dialog + oferta w `ChuteSystem`/`DemonSystem`) | D205 (pomocnicy nie biorą rzadkich) bez zmian; P14 „Gra z Demonem” – oferta Hazardzisty jest jej jawną formą → pytanie; P11 (limit czekania rzadkich) – 20 s to to samo → pytanie |
| M-G | **Wspomnienia i sekrety z efektem** (R6) | 6–8 tekstów per postać za czyny; 2–3 sekrety zmieniające grę, każdy ze wskazówką | średni | niski | SCALA (`DemonLineDef`) | P29 pytanie |
| M-H | **Profil życia, premie z nazwami, rekordy** (R7) | nazwa stylu, ~15 premii z liczbą, tabela postać × Krąg, „zagraj ten seed” | średni | niski | SCALA (Podsumowanie) | MVP |

**Odrzucone jako sprzeczne z kanonem / POZA_MVP (tylko do wiadomości autora, bez propozycji):** Ruletka o lata (P2, D9) i Gra z Demonem jako osobne zdarzenie hazardowe (P14) – M-F dotyka P14 tylko jako *jawna oferta Hazardzisty*; perki postaci (B6, §5) – Oblicza to dane startu, nie perki, ale granica cienka; ukryte Pakty (§5) – Klauzule są jawne; zakłady w Próbach (D16, §5); Legendarne Maszyny jako nagroda Rejestru (P4); wymiana Krew ↔ Dusze jako Zlecenie (P12); strefy Wagi (P13); „Kontrakt na start = wybór stylu” (P27) – Klauzule i Oblicza *nie* wybierają stylu; rankingi online (P23) – R5 tylko lokalnie; kolekcja kosmetyczna (P8) – R4 nie jest kosmetyczny, ale dotyka P8; tryb „custom” bez osiągnięć (StS) – nie proponujemy; drugi poziom trudności obok Kręgów (autor wyklucza; Klauzule to nie drabina).

---

## 7. Co możemy zrobić inaczej (luki u innych, nasze przewagi)

1. **Wynik, który się wydaje.** W StS, Balatro i Slotbound wynik jest liczbą *po* runie. U nas Lata są wynikiem (Próg, rekord, dzienny) **i** walutą (Pieczęć 5, Zerwanie 12, Ostatnia Szansa 12, reroll 3) **i** zegarem kary (Kajdany). Dzienny Kontrakt „kto zbierze więcej Lat” staje się automatycznie pytaniem „ile z nich *wydasz*, żeby przeżyć” – nikt z badanych nie ma wyniku, którym się płaci.
2. **Modyfikatory adaptacyjne.** Hades Heat i Kaycee są statyczne – gracz wybiera, gra nie reaguje. Nasze Kajdany dobierają się do profilu (L4). Klauzule (R2) dokładają do tego warstwę dobrowolną: gracz wybiera *przed*, demon dobiera *w trakcie* – a Zlecenia (R3) proponują *odwrotnie* do profilu. Trzy warstwy modyfikatorów z jednych danych (18 kart), żadna gra nie ma tej pętli.
3. **Wierzyciel = zleceniodawca = sędzia.** Danina (kara/nagroda), Zlecenie (cel), Kajdany (modyfikator) i Drobny Druk (umowa) to *jedna postać* z jednym dymkiem. Slotbound ma questy bez twarzy, Dome Keeper Gildię bez głosu, Hades Fated List jako przedmiot. U nas każdy cel i każda kara ma autora, który je komentuje – i może kłamać w słowach (nigdy w liczbach).
4. **Ciało jako stawka na start.** Lombard (D249) sprzedaje części ciała *w* życiu. Klauzula „Bez Dłoni” (start z już sprzedaną częścią i jej karą, premia Blizn) albo Oblicze „Bez Twarzy” przenosi to *przed* życie – Hades i Balatro nie mają niczego, co gracz oddaje ze *siebie*. Sekret „sama Głowa” (P29) domyka tę oś.
5. **Dwie waluty jako modyfikator.** Dzienny Kontrakt „tylko Dusze” albo Klauzula „Danina wyłącznie Krwią” zmienia styl bez nowej treści – Balatro/StS mają jedną monetę, więc nie mogą. (Dotyka P-099 – do Analityka.)
6. **Odblokowanie = odkrycie w fikcji.** Rejestr nie jest menu „Unlocks” (VS), tylko księgą demona, w której *on* zapisuje twoje długi i czyny – a wpisy `???` z jedną wskazówką są tym, co CloverPit zrobił bez wskazówki.

---

## 8. Ranking TOP 5 na start

| Miejsce | Propozycja | Dlaczego | Warunek |
| --- | --- | --- | --- |
| **1** | **R2 Klauzule** | najwięcej „pierwszych razów” za najmniej pracy (18 kart już są); jedyna dźwignia poza Kręgami, która daje graczowi *wybór trudności*; pieczęcie = ślad W1; jednocześnie wkład do R5 (dzienny) | decyzja autora: dobrowolne Kajdany + premia (i czy ceny Paktów stają się Klauzulami) |
| **2** | **R3 Zlecenia demona** | naprawia dwie rzeczy naraz: martwe cele 30/60 i „50/50 dominuje” (nagroda za styl); gotowy wzorzec (Slotbound C/B/A, bez powtórek, max 1 ograniczające); HUD bez nowego ekranu | decyzja: Zlecenia zamiast celów schematów i oferty demona; nagrody poza Schematem |
| **3** | **R1 Oblicza postaci** | pięć postaci już jest – podwojenie startów to dane, nie kod; odblokowanie czynem tą postacią uczy jej stylu (Peglin); łączy się z R4 (pieczęcie) | decyzja: rozszerzenie H2; P19 jako pytanie |
| **4** | **R4 Rejestr Piwnicy** | długi horyzont (20–30 celów na 30+ żyć), jeden ekran zamiast wycofywanych (P-108), mechanizm `unlock.goals` istnieje; zawiera P-053 | decyzja: gating treści za czyny; P8 |
| **5** | **R5 Dzienny Kontrakt + seed** | prawie darmowy (F11/F12 zrobiły robotę w M0), społeczny („zagraj mój seed”), gotowy pod P23 | decyzja: pozycja w menu; dzienny po R2 (potrzebuje Klauzul) |

Równolegle, bo tanie i bez decyzji: **R7** (Profil życia i premie z nazwami – wejdzie do pomiaru D6 Analityka) i **R8b** („Oddaj Głowę”). **R6** razem z P-106 (nazwa „Wspomnienia”). **M-F** (Szczególni mówią) – po teście M8 z autorem, bo to jedyna rzecz z listy, która dokłada dialog w Piwnicy.

**Kolejność wdrożenia (propozycja):** R7 + R8b (M12, niemal zero ryzyka) → R2 (decyzja + Mechanik + Projektant, przed `DraftSystem`, bo Klauzule i draft dzielą „ofertę z profilu”) → R3 (razem z P-108, bo zastępuje cele schematów) → R1 (dane, po R2 – Oblicze może wymagać Klauzuli) → R4 (ekran, po tym jak R1–R3 dadzą *co* odblokowywać) → R5 (menu, po R2).

---

## 9. Czego nie kopiować

- **Autobattler i automat jako źródło armii** (Slotbound) – autor wprost; u nas gracz kładzie ofiary.
- **Odblokowania za walutę meta** (Slotbound Originite, 50 wzmianek „grind”) – Blizny kupują perki, nie treść; treść za czyny (R4).
- **Tryb bez osiągnięć i Blizn** (StS Custom) – Dzienny Kontrakt liczy się jak życie; inaczej nikt nie gra.
- **Drabina trudności per przedmiot do 20 poziomów** (Peglin Cruciball, StS A20) – mamy 7 Kręgów; druga drabina = to, czego autor nie chce.
- **Sekret bez wskazówki** (CloverPit „3 telefony”) – każdy `???` w Rejestrze ma linię.
- **74 postacie** (Brotato) – 5 × 2–3 Oblicza wystarczy; więcej = warianty, którymi nikt nie gra.
- **Nagroda Heat „tylko gdy idziesz po jednym punkcie”** (Hades) – premia Klauzul per *kombinacja*, nie per kolejny punkt; bez pułapki „przeskoczyłeś, przepadło”.
- **Jackpot 1 : 620 000** i „Random Stats” jako loteria statów (Slotbound) – żadnego celu ani nagrody o szansie kosmetycznej (F9 w duchu).
- **Wygaszanie endless karą do ekonomii** (Brotato Harvesting −20%/falę) – u nas endless wygaszają Kajdany i Danina, nie ujemne odsetki (klimat: demon dokręca, nie „inflacja”).
- **Wybór po każdym zdarzeniu** (LBAL) – Zlecenia odświeżają się Daniną (90 s), nie falą.

---

## 10. Dla Analityka (progi ROBOCZE; Analityk liczy równolegle – tu tylko co mierzyć)

| Kryterium | Co | Próg ROBOCZY |
| --- | --- | --- |
| A-R1 `clause_pick_dist` | rozkład wybieranych Klauzul (R2) u zestrojonego bota i w teście | żadna Klauzula > 60% żyć z Klauzulami; ≥ 10 z 18 użyte w 100 życiach |
| A-R2 `clause_premium_vs_win` | wygrane / długość życia z 1–3 Klauzulami vs bez | premia Blizn nie przewyższa straty z Kajdan o > 30% (inaczej Klauzule obowiązkowe – jak `pact_pick_share > 80%`) |
| A-R3 `quest_complete_rate[C/B/A]` (R3) | wykonane / zaoferowane | C 60–80%, B 35–55%, A 15–30%; ograniczające ≤ 1 naraz |
| A-R4 `quest_style_shift` | czy Zlecenie „obok stylu” zmienia profil Wagi w następnych 3 Daninach | > 0 (w ogóle działa), < 40% (nie przejmuje runu) |
| A-R5 `aspect_pick_share`, `life_length_by_aspect` (R1) | jak `character_pick_share`, per Oblicze | ±10% H4; żadne Oblicze > 60% |
| A-R6 `unlock_life_index` per wpis Rejestru (R4) | w którym życiu bot spełnia warunek | wszystko ≤ 30 żyć; żaden wpis < 2 |
| A-R7 `daily_seed_spread` (R5) | rozrzut `years_peak` tego samego bota na 20 seedach „dziennych” | p90/p10 ≤ 2,0 (seed nie decyduje bardziej niż gra) |
| A-R8 `give_up_share`, `scars_per_min_giveup` (R8) | ile żyć kończy się „Oddaj Głowę” i czy to exploit Blizn | < 15%; Blizny/min ≤ `sand_out` |
| A-R9 `first_two_minutes_variance` (R8a) | odchylenie dochodu Krwi/Dusz w min 0–2 między seedami | > dziś (start nie identyczny), bez wzrostu śmierci w min 0–3 |

---

## 11. Do decyzji autora

1. **R2 Klauzule – tak/nie**, a jeśli tak: tylko dobrowolne Kajdany z premią, czy także **ceny Paktów Blizn jako Klauzule** (zmiana B2/D13 – ekran Paktu staje się ekranem Klauzul na każdym Kręgu)?
2. **Premia Klauzul: Blizny, Lata z Daniny, czy obie** – rząd wielkości do Analityka; kierunek do autora.
3. **R3 Zlecenia zamiast celów schematów 30/60 i oferty demona** (D4/D5b) – oraz czy nagrodą mogą być Lata (sąsiaduje z Q12 „perki związane z latami nie w MVP” i L2 „żadne źródło > 10% Progu naraz”).
4. **R1 Oblicza: ile na postać (2 czy 3) i czy Oblicze może używać Lat** (P19 – Lichwiarz „Kajdany od 15%”). Rekomendacja: 2, bez Lat w pierwszym kroku.
5. **R4 Rejestr: czy treść może być zamknięta za czynami** (dziś wszystko od startu poza postaciami) – i los **P8** (kolekcja kosmetyczna) oraz **P-053** (karty `NEW` Kręgami → czynami). Rekomendacja: tak, ≤ 20% treści, z „Unlock All” w ustawieniach wyłączającym pieczęcie.
6. **R5: Dzienny Kontrakt w MVP czy po premierze** (z P23)? Rekomendacja: seed w Podsumowaniu w MVP (zero kosztu), dzienny po R2.
7. **M-F Szczególni mówią** – czy dialog w Piwnicy (20 s bez pauzy) jest zgodny z „gracz = ręka, demon mówi tylko gdy ma co” (D212/D216)? Oferta Hazardzisty = jawna forma **P14** – wraca jako to, czy zostaje odłożona? **P11** (limit czekania rzadkich) – 20 s to to samo pytanie.
8. **R8b „Oddaj Głowę” a D249** – czy to ten sam gest co sprzedaż Głowy w Lombardzie (fikcja: tak), czy osobny przycisk w pauzie?
9. **R6 / P29** – czy „sama Głowa” dostaje efekt w grze (Oblicze „Bez Twarzy”), czy zostaje osiągnięciem Steam?
10. **R9 endless** – `ZOSTAŃ` po drugim 100% (zamiast od razu `NEW CIRCLE UNLOCKED`) czy osobny tryb w menu? Rekomendacja: `ZOSTAŃ` (jeden przycisk, zero ekranów), rekord do R7.
11. **Kolejność wobec P-106/P-108:** Klauzule i draft dzielą „ofertę z profilu” – decydować razem? Rekomendacja: tak, R2 przed `DraftSystem`.
12. **Zrzuty od autora:** Slotbound – panel questów Fate Stones (3 karty) i ekran „Give Up”; Hades – ekran Pact of Punishment (jak pokazuje cenę i nagrodę per poziom) – jeśli autor ma te gry.

---

## 12. Źródła

**Slotbound:** karta `../gry/slotbound.md` – [Steam 4459590](https://store.steampowered.com/app/4459590), [aktualności v1.0.0(5)–v1.0.3](https://steamcommunity.com/app/4459590/allnews/), [wikily – Fate Stone quests](https://wikily.gg/slotbound/fate-stone-quests), [wikily – Fate Stones](https://wikily.gg/slotbound/fate-stones), [wikily – hub](https://wikily.gg/slotbound), [vaporlens](https://vaporlens.app/app/4459590). **Balatro:** [Stakes](https://balatrowiki.org/w/Stakes), [Decks](https://balatrowiki.org/w/Decks), [Challenges](https://balatrowiki.org/w/Challenges), [Collection](https://balatrowiki.org/w/Collection), [Jokers](https://balatrowiki.org/w/Jokers); karta `../gry/balatro.md`. **Hades:** [RPG Site – Pact of Punishment](https://rpgsite.net/feature/10287-hades-pact-of-punishment-heat-modifiers-and-how-to-maximize-your-rewards), [thegamer – Heat trivia](https://www.thegamer.com/hades-heat-pact-punishment-trivia/), [fextralife – Quests (Fated List)](https://hades.wiki.fextralife.com/Quests), [fextralife – Infernal Arms](https://hades.wiki.fextralife.com/Infernal+Arms), [fextralife – Stygius](https://hades.wiki.fextralife.com/Stygius). **Slay the Spire:** [Ascension](https://slaythespire.wiki.gg/wiki/Ascension), [Daily Climb](https://slaythespire.wiki.gg/wiki/Daily_Climb), [Custom Mode](https://slaythespire.wiki.gg/wiki/Custom_Mode), [Score](https://slaythespire.wiki.gg/wiki/Score). **Dome Keeper:** [Guild Assignments](https://domekeeper.wiki.gg/wiki/Guild_Assignments), [Prestige](https://domekeeper.wiki.gg/wiki/Prestige); karta `../gry/dome-keeper.md`. **Peglin:** [Cruciball](https://peglin.wiki.gg/wiki/Cruciball), [Balladin](https://peglin.wiki.gg/wiki/Balladin). **Risk of Rain 2:** [Artifacts](https://riskofrain2.wiki.gg/wiki/Artifacts). **Brotato:** [Characters](https://brotato.wiki.spellsandguns.com/Characters), [Endless Mode](https://brotato.wiki.spellsandguns.com/Endless_Mode); karta `../gry/brotato.md`. **Dead Cells:** [Boss Stem Cell](https://deadcells.wiki.gg/wiki/Boss_Stem_Cell). **Inscryption – Kaycee's Mod:** [challenges (community)](https://sites.google.com/view/kaycees-mod-general-info/unlocks/challenges), [starter decks (community)](https://sites.google.com/view/kaycees-mod-general-info/unlocks/starterdecks), [gamerjournalist](https://gamerjournalist.com/inscryption-kaycees-mod/). **Vampire Survivors (fragmenty wyszukiwarki – Fandom blokuje):** [dotesports – Inverse](https://dotesports.com/indies/news/how-to-unlock-inverse-mode-in-vampire-survivors), [gamertweak – Hyper](https://gamertweak.com/hyper-mode-vampire-survivors), [gamertweak – Hurry](https://gamertweak.com/hurry-mode-vampire-survivors), [gfinity – coffin](https://www.gfinityesports.com/article/vampire-survivors-coffin), [Steam – dyskusja o odblokowaniach](https://steamcommunity.com/app/1794680/discussions/0/4631482569784827084/?ctp=16). **CloverPit:** [Escapist – explained](https://www.escapistmagazine.com/cloverpit-explained/), [PC Gamer – recenzja](https://www.pcgamer.com/games/roguelike/cloverpit-review), [findingdulcinea – endings](https://findingdulcinea.com/how-to-get-cloverpit-endings/), [gamebrain](https://gamebrain.co/game/cloverpit), [Xbox Wire – deweloperzy o 150 charmach](https://news.xbox.com/en-us/2025/11/20/clover-pit-xbox-partner-preview/). **Luck be a Landlord:** [Steam – dyskusja (symbole od startu)](https://steamcommunity.com/app/1404850/discussions/0/5755024051050143249), [gamezebo – Essences](https://www.gamezebo.com/walkthroughs/luck-be-a-landlord-essences/), [PlayStation Store – opis pięter](https://store.playstation.com/concept/10010938). **Dicey Dungeons:** [Wikipedia](https://en.wikipedia.org/wiki/Dicey_Dungeons). **Nasza gra:** `../../mechaniki/API.md` §2 (`begin_life {seed, character, circle, overrides}`), `../../mechaniki/symulacja.md` §7 (`--override`), `../../mechaniki/11` §2.10 (Kręgi), `../../mechaniki/12` (postacie, `unlock.goals`), `../../mechaniki/16` (Pakt), `../../perki/03` §3 (Pakty Blizn), `../../balans.md` (premie Blizn D6), `../../grafika/03_ekrany.md` (Podsumowanie), P-099–P-108.

**Niepotwierdzone / do sprawdzenia:** Slotbound – wybory między falami poza sklepem, liczba osiągnięć, „3 poziomy trudności” (vaporlens vs wiki Easy/Hard); Hades – warunek ukrytego aspektu Arthura, dokładny max Heat (61 vs 63 wg źródeł) i reguła „pierwsze przejście per poziom”; Balatro – strona Seeded Run (404) – determinizm i wyłączenia z pamięci, nie ze źródła; LBAL – Esencje „po 7 wygranych” (jedno źródło), wątek o symbolach z 2021; CloverPit – warunki zakończeń z jednego poradnika; Vampire Survivors – liczba sekretnych postaci (15 vs 18), Limit Break tylko z wcześniejszego raportu; Dead Cells / Monster Train daily – nieopisane (tylko nawigacja wiki); Dome Keeper Prestige – strona oznaczona jako nieaktualna po 4.0; Peglin – progres Cruciball per postać (strona nie mówi); Dicey Dungeons – liczba epizodów (wiki zablokowane).
