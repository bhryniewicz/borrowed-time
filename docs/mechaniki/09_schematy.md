# 09 · Schematy – drzewko na Stole kreślarskim

**Stan na:** 29.10.2026 · **Kanon:** `../DECYZJE.md` S1–S7, C1, C2, M9, M13, W2, L3, B2 (gałąź Kreślarz), D4, D5, D5b, D14, D14c, D15, D17, D17b
**Źródła:** Schematy (25–28.10) §1–§12; Maszyny v3 §4, §7; Krew i Dusze v3 4.1; Piwnica v4 §5; Lata v3 4.1; Perki §4; Kolejka v3 §8.
**Liczby robocze**, `data/schematics/*.tres`. Nazwy Maszyn: **seria B** (stare nazwy z dokumentu Schematy nie obowiązują).

---

## 1. Idea w jednym akapicie

Schematy Maszyn pochodzą z **drzewka na Stole kreślarskim** (`ScreenSchematics`), nie z Kopert. Drzewko ma trzy gałęzie (Wyrok, Pokuta, Próba), po 4 Maszyny: tier I → 2× tier II → tier III. **Resetuje się co życie**: na start odblokowana jest tylko Maszyna startowa postaci (Skazaniec: Skrzynia Kluczy). Ścieżka MVP to **cel → zakup**: tier I każdej rodziny jest od razu do kupienia; tier II+ są zakryte z widocznym celem (tier II: **30** ofiar rodziną; tier III: **60** ofiar + 1 Trofeum/Ocalony z tej rodziny – D5b; weryfikacja w balansie). Po spełnieniu celu płacisz walutą rodziny + ~20% drugiej + piaskiem + Złomem (tier II z Serią także 1 kryształem, tier III 2) i schemat **odblokowuje** Maszynę w zakładce `MACHINES`; **każdą sztukę** budujesz osobno za koszt budowy (D15). Skrót: **oferta demona** (wariant B) w 5. minucie i co 10 min – 3 schematy z różnych rodzin, wybrany pomija cel; schemat tier II z oferty jest **darmowy**, tier III **płatny** (D4). Maszyny poznane w poprzednich życiach widać jako czarne sylwetki z opisem. Na Kręgu I–II Stół zatrzymuje piasek.

---

## 2. Zasady szczegółowe

### 2.1 Układ drzewka (seria B)

```
        WIELKI KOŁOWRÓT         KOMORA ODDECHU           CEWKA LOSU          ← tier III (cel + 2 kryształy)
         ┌──────┴──────┐        ┌──────┴──────┐         ┌──────┴──────┐
   ŻELAZNA PANNA  KWASOWA KADŹ  KRZESŁO IGIEŁ  KLATKA WSTYDU  OBROŻA Z ZEGAREM  SŁÓJ KRWI   ← tier II (cel; Seria = +1 kryształ)
         └──────┬──────┘        └──────┬──────┘         └──────┬──────┘
         KLATKA Z PIASKIEM        SZKLANA ŚCIEŻKA        SKRZYNIA KLUCZY (start)  ← tier I (sam zakup)
```

| Rodzina | Tier I | Tier II | Tier II (Seria 2) | Tier III (Seria 3) |
| --- | --- | --- | --- | --- |
| Wyrok (Krew) | Klatka z Piaskiem `sand_cage` | Żelazna Panna `iron_maiden` | Kwasowa Kadź `acid_vat` | Wielki Kołowrót `great_wheel` |
| Pokuta (Dusze) | Szklana Ścieżka `glass_walk` | Krzesło Igieł `needle_chair` | Klatka Wstydu `cage_of_shame` | Komora Oddechu `breath_chamber` |
| Próba (obie) | Skrzynia Kluczy `key_chest` | Obroża z Zegarem `clock_collar` | Słój Krwi `blood_jar` | Cewka Losu `coil_of_fate` |

Kolejność: tier I → dowolny tier II (oba dostępne po tier I) → tier III (wystarczy **jeden** tier II tej rodziny).

Gałąź Warsztatu (Złomowisko, Kostnica, Kuźnia, Alembik) z dokumentu Schematy – **nie istnieje** (S6): Złomowisko = `BUILD` na Zapleczu, Alembik od startu, Warsztat za kluczem.

### 2.2 Stany węzła

| Stan | W kodzie | Co widać | Co można |
| --- | --- | --- | --- |
| Zakupiony | `owned` | pełny rysunek z pieczęcią | budować sztuki (zakładka `MACHINES`) |
| Do kupienia | `available` | pełny rysunek, cena | `BUY` |
| Cel spełniony, brak środków | `available` | jw., cena w `alarm` | – |
| Zakryty z celem, nigdy nie miany | `locked_unknown` | `???` + pasek celu `VERDICT VICTIMS 4/30` | – |
| Zakryty z celem, znany z poprzednich żyć | `locked_known` | czarna sylwetka + opis + pasek celu | – |
| Poprzednik niekupiony | `blocked` | sylwetka/`???` bez paska, kłódka | – |
| Z oferty demona (cel pominięty) | `offered` | pełny rysunek, pieczęć demona, cena | `BUY` |

Legenda stanów w panelu – **usunięta** (Schematy dec. 17); stany czytelne na pergaminie + tooltip.

### 2.3 Cele (S2, D5, D5b)

| Tier | Cel | Licznik |
| --- | --- | --- |
| I | brak | – |
| II | **30 ofiar** przetworzonych Maszynami tej rodziny w tym życiu (zabite, ocalone, „nic” – ROBOCZE liczy się każdy zakończony cykl) | `family_victims[family]` |
| III | **60 ofiar** tej rodziny **i** ≥ 1 Trofeum (Wyrok/Próba) lub Ocalony (Pokuta/Próba) z Maszyny tej rodziny | `family_victims[family]`, `family_extra_loot[family]` |

Liczby 30/60 to decyzja autora (D5b, zamiast roboczych 15/30); **Analityk weryfikuje w balansie** (M13), czy cel tier II mieści się w życiu 8–12 min i czy oferta demona nie staje się jedyną drogą do tier II.

Cele liczą się **tylko w bieżącym życiu**; wszystkie Maszyny rodziny liczą do jednego licznika (Serie liczą każdą ofiarę). Perk Remembered Drawing: cel tier II wybranej rodziny spełniony na start (płacić trzeba).

### 2.4 Koszt odblokowania (S4, M13)

| Tier | Waluta rodziny | Druga waluta (~20%) | Piasek | Złom | Kryształ |
| --- | --- | --- | --- | --- | --- |
| I | 15 | – | 0:30 | – (bez Złomu – D14, D14c) | – |
| II (1 Gn.) | 60 | 15 (ROBOCZE: zaokr. z 12 do 15) | 1:00 | 3 | – |
| II (2 Gn., Seria) | 60 | 15 | 1:30 | 3 | **1** |
| III | 150 | 30 | 3:00 | 4 | **2** |

Próba płaci po połowie: tier I 10 Krwi + 10 Dusz (ROBOCZE zaokr. 7,5→10), tier II 30+30, tier III 75+75. Kryształ dowolny (Kwarc z perka Quartz Seed – nie). Cheaper Ink (perk): −15% Krwi i Dusz. Palec (Kaplica): ×1,25. Postać: Rzeźnik −15% Wyrok / +15% Pokuta; Pokutnik odwrotnie (dotyczy schematu i budowy sztuk). Lichwa/Demon Pamięta +25%.

Relacja schemat ↔ budowa sztuk (D15): schemat **tylko odblokowuje**; każda sztuka, także pierwsza, jest płatna kosztem budowy z katalogu (`03` 2.4). Po zakupie schematu Maszyna pojawia się w zakładce `MACHINES` jako `BUILT 0` – Gniazda nie są sprawdzane przy zakupie schematu.

Bez czasu kreślenia.

### 2.5 Oferta demona – wariant B (S3)

| Parametr | Wartość |
| --- | --- |
| Kiedy | `life_time_s` = **5:00**, potem co **10:00** (15:00, 25:00…) |
| HUD | dolny pasek: awatar demona + dymek + przycisk `A DRAWING FOR YOU` z paskiem czasu **0:20** (jak Drobny Druk, W2) |
| Niekliknięta | po 0:20 przepada do następnej |
| Ekran | `ScreenDemonOffer` (pauza `offer`): 3 schematy na stole |
| Dobór | 3 schematy **z różnych rodzin**, tylko **do tier III włącznie**, tylko takie, które da się kupić od razu (poprzednik `owned`), tylko nie-`owned`; **cel pominięty** |
| Gdy rodzina nie ma kandydata | mniej niż 3 karty (2 lub 1); gdy zero – oferta nie pojawia się (licznik idzie dalej) |
| Wybór | 1 z 3 → węzeł przechodzi w `offered` (cel spełniony na stałe w tym życiu); płatność: schemat **tier II z oferty darmowy** (węzeł od razu `owned`), **tier III płatny** normalnie (D4) – płatny gracz może kupić później ze Stołu |
| Reroll | `REROLL · 3 YEARS` (cena +1 rok za każde użycie w życiu – ROBOCZE), losuje 3 nowe |
| Odrzucenie | `REFUSE` – nic |
| Pierwszeństwo | oferta schematu przed Drobnym Drukiem w tej samej minucie (`01` 2.9) |

Przy życiu 20 min gracz widzi 2 oferty; przy 10 – jedną.

### 2.6 Przykładowe życie (seria B, Skazaniec, gra w Wyroki)

1. **0:00** – Skrzynia Kluczy stoi. Na pergaminie: Klatka z Piaskiem i Szklana Ścieżka `available`; reszta zakryta z celami (`???`). Perk Quartz Seed dał 1 Kwarc (do Maszyn).
2. **0:40** – Stół (piasek stoi): kupno schematu **Klatki z Piaskiem** za 15 Krwi + 0:30 (bez Złomu – D14). Potem w zakładce `MACHINES` budowa sztuki za 0:15 piasku (D15). Staje na posadzce.
3. **ok. 7:00–9:00** – 30 ofiar w Wyrokach (D5b): cele Żelaznej Panny i Kwasowej Kadzi spełnione, rysunki odsłonięte. Kupno schematu **Żelaznej Panny** (60+15, 1:00, 3 Złomu) i budowa sztuki (75+15, 3 Złomu). Wcześniej `BUILD` Złomowiska.
4. **5:00** (czyli jeszcze przed spełnieniem celu) – oferta demona: Kwasowa Kadź / Krzesło Igieł / Obroża z Zegarem. Gracz bierze **Krzesło Igieł** (Dusze bez grania Szklaną Ścieżką) – tier II z oferty darmowy (D4), płaci tylko za budowę sztuki.
5. **Kryształ:** Kadź wymaga 1 kryształu (Kwarc z perka nie liczy się). Granat z Alembiku: do Panny (+50%) czy na Kadź? Gracz czeka na drugi.
6. **15:00–20:00** – 60 ofiar w Wyrokach + Trofeum z Panny → cel Kołowrotu (D5b). Zbiera 250+50 i 2 kryształy. Kupno **Wielkiego Kołowrotu**.
7. **15:00** – druga oferta: Cewka Losu (jeśli ma tier II Próby – nie) / Komora Oddechu (ma Krzesło) / Słój Krwi (nie) → 1 karta: Komora.
8. **Śmierć** – pergamin płonie. Zakupy i cele przepadają.
9. **Następne życie** – znowu tylko Skrzynia Kluczy; Panna, Krzesło, Kołowrót, Komora jako czarne sylwetki z opisem.

### 2.7 Reset i pamięć (S1, S2)

- `GameState.schematics_owned`, `schematic_goals` – reset co życie.
- `MetaState.machines_known: Array[StringName]` – każda Maszyna kiedykolwiek `owned` → czarna sylwetka z opisem na zawsze.
- Perki **nigdy** nie odblokowują schematów na start (S5). Kept Sketch – **usunięty** (D17; zamiennik węzła I Kreślarza zapisuje od razu do danych projektant perków – D17b, `perki/01`). Torn Corner (strzęp) – odnosi się do odkrywania poza MVP; ROBOCZE: „cel tier II rodziny granej najdłużej w poprzednim życiu ma licznik startowy 10/30” – zgłoszone.

### 2.8 Pauza (C1, C2)

Krąg I–II: `Hourglass.push_pause(&"drafting")`. Krąg III+: bez pauzy; każda sekunda przy Stole to koszt.

---

## 3. Przypadki brzegowe i interakcje

- **Maszyna startowa innej postaci** (Rzeźnik: Klatka z Piaskiem): tier I Wyroku `owned` od startu; Skrzynia Kluczy `available` (15, jak każdy tier I).
- **Zegarmistrz (postać):** nie ma osobnego wariantu Maszyny – startuje ze zwykłą Maszyną startową (Skrzynia Kluczy – ROBOCZE, patrz PYTANIA D22) i Katem przy niej (D22); w drzewku węzeł tej Maszyny jest `owned` jak u innych postaci.
- **Oferta z węzłem, którego cel właśnie spełniono:** może się pojawić (jest „do kupienia od razu”) – wtedy wartość oferty niska; dobór **preferuje** węzły z niespełnionym celem (ROBOCZE: najpierw `locked_*`, potem `available`).
- **Oferta, gdy wszystkie 3 rodziny mają tylko tier I `available`:** 3 × tier I (bez celu i tak) – dozwolone, słaba oferta; ROBOCZE: tier I wykluczone z oferty (nie mają celu, więc skrót nic nie daje). Przyjmujemy: **tier I wykluczone**.
- **Cel tier III a Ocalony z Pokuty tier I:** Pokuta tier I nie daje Ocalonych (0%) poza Niewinnym/Szczególnym – te liczą się.
- **„Nic” a licznik celu:** liczy się (ROBOCZE, `02` 2.2).
- **Kryształ na schemat a Kruchy Kryształ:** nie dotyczy.
- **Reroll oferty bez lat:** nieaktywny.
- **Demon Pamięta +25% przy zakupie schematu:** waluty ×1,25; piasek i Złom bez zmian (ROBOCZE).
- **Rozbiórka ostatniej sztuki:** schemat zostaje `owned`.
- **Stół na Kręgu III z otwartą ofertą:** oferta ma własną pauzę `offer` zawsze.
- **Dwie oferty naraz:** niemożliwe (kolejka).
- **Drzewko Maszyny (`ScreenUpgradeTree`, U1):** osobny ekran; nie ma związku ze schematami.

---

## 4. Na ekranie

- **Wejście:** przycisk `DRAFTING TABLE` w HUD (ROBOCZE: w zakładce `MACHINES` u góry) → `ScreenSchematics`: pergamin na całym polu gry, `PausedBadge` (Krąg I–II), prawy panel zostaje.
- **Pergamin:** 3 kolumny gałęzi, węzły jako rysunki Maszyn (seria B) 96×96; stany wg 2.2 (kształt, pieczęć, sylwetka, `???`); pod węzłem cena (`60 BLOOD · 15 SOULS · 1:00 · 3 SCRAP · 1 ✦`) albo pasek celu (`VERDICT VICTIMS 4 / 30`); linie między węzłami tuszem.
- **Tooltip węzła:** nazwa EN, rodzina, tier, Gniazda, czas pracy, efekt, tag, koszt z rozbiciem, cel z postępem, `BUY` / `GOAL NOT MET` / `NEED 1 CRYSTAL`.
- **Zakup:** animacja rozlewającego się tuszu i pieczęci; przy krysztale okno wyboru `SPEND WHICH CRYSTAL?`.
- **Koniec życia:** pergamin płonie (animacja na `ScreenLifeSummary` lub przed nim).
- **Oferta** (`ScreenDemonOffer`): demon przy stole, 3 karty schematów (rysunek, rodzina, tier, cena), `TAKE` pod każdą, `REROLL · 3 YEARS` (kolor lat), `REFUSE`; pauza.
- **Dolny pasek** przy ofercie: awatar + „I drew something for you.” + przycisk `A DRAWING FOR YOU 0:17`.

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasób | `SchematicDef` (`id` = id Maszyny, `machine: MachineDef`, `family`, `tier`, `requires: Array[StringName]` (poprzednicy; tier III: `requires_any` z dwóch tier II), `cost` {`blood`, `souls`, `sand`, `scrap`, `crystals`}, `goal: GoalDef` or null, `offerable: bool`) ; `GoalDef` (`kind`: `family_victims` / `family_victims_and_extra`, `family`, `count` 30/60 (D5b), `extra_count` 1) |
| Stan | `GameState.schematics: Dictionary[id → state]`, `schematic_goals: Dictionary[family → {victims, extra}]`, `offer_timer_s`, `offer_count`, `offer_reroll_cost_years`; `MetaState.machines_known` |
| System | `SchematicSystem` (`refresh_states`, `buy`, `goal_progress`, `make_offer`, `apply_offer_choice`) |
| Staty | `schematic_cost_mult_blood/souls` (Cheaper Ink 0.85), `machine_cost_mult_verdict/penance/trial`, `machine_cost_mult` (Palec), `offer_interval_s` 600, `offer_first_s` 300, `offer_window_s` 20, `offer_reroll_years` 3 |
| Sygnały | `schematic_state_changed(id, state)`, `schematic_bought(id, cost)`, `goal_progressed(family, victims, extra)`, `goal_met(id)`, `offer_available(ids)`, `offer_opened`, `offer_chosen(id)`, `offer_rerolled(ids, cost)`, `offer_expired`, `drafting_opened`, `drafting_closed` |
| GameAPI | `decide({type:"buy_schematic", id, crystals:[...]})`, `decide({type:"open_offer"})`, `decide({type:"offer_choose", id})`, `decide({type:"offer_reroll"})`, `decide({type:"offer_refuse"})` |
| Dane | `data/schematics/<id>.tres` ×12 (`glass_walk_auto` jako 13. dla Zegarmistrza); `data/circles/circle_{1..7}.tres` z `drafting_pauses` |

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwsze otwarcie Stołu (po pierwszej Krwi/Duszach ≥ 15, podświetlony przycisk) | `tutorial_seen.drafting` | „My drawings. The bottom row is yours for a price. The rest you'll have to earn – or beg me for.” / „Moje rysunki. Dolny rząd jest twój za cenę. Resztę musisz zasłużyć – albo mnie o nią prosić.” |
| Pierwszy spełniony cel | `tutorial_seen.goal_met` | „Thirty through the verdicts. The ink's dry on the next two.” / „Trzydziestu przez Wyroki. Tusz wysechł na następnych dwóch.” |
| Pierwsza oferta demona | `tutorial_seen.offer` | „I drew something for you. Three to choose from, no questions asked. Twenty seconds.” / „Narysowałem coś dla ciebie. Trzy do wyboru, bez pytań. Dwadzieścia sekund.” |
| Pierwszy węzeł z kryształem w cenie | `tutorial_seen.crystal_cost` | „This one wants a crystal. Spend it here, or keep it for a machine. Not both.” / „Ten chce kryształu. Wydaj tu albo zachowaj dla Maszyny. Nie oba.” |
| Drugie życie, pierwsza czarna sylwetka | `tutorial_seen.known_silhouette` | „You remember this one. I don't give it back. Earn it again.” / „Pamiętasz tę. Nie oddam jej. Zasłuż jeszcze raz.” |

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `tier2_unlock_minute`, `tier3_unlock_minute` | tier II > 6:00 u optymalizatora; tier III nieosiągalny w 80% żyć ≥ 15 min |
| `goal_met_share` – ile celów tier II spełnianych bez oferty | < 30% (oferta zastępuje cele) |
| `offer_take_rate`, `offer_family_share` | oferta brana < 20% (bezwartościowa) / zawsze ta sama rodzina |
| `reroll_use_rate` | > 50% ofert (3 lata za tanio) |
| `branch_share` w wygranych | zawsze ta sama gałąź |
| `schematic_cost_to_income_s` | > 5 min dochodu (zastój) |
| `crystal_on_schematic_share` | patrz `04` |
| `dead_schematics` | węzeł nigdy niekupiony przez żadnego bota |

---

## 8. Poza MVP / odrzucone

- Trzy kroki (odkrycie → cel → zakup), strzępy, Przesłuchanie Ocalonego, Karta Strzępu – poza MVP (Schematy §10).
- Legendarne Maszyny (po całej gałęzi, z ofiarą, 2 kryształy, nigdy z oferty) – poza MVP.
- Gałąź Warsztatu, Kuźnia, Kostnica – zastąpione/poza MVP (S6).
- Karta Schematu w Kopertach – usunięta (E3).
- „Rozbiórka uczy” – odrzucone.
- Nowa szata graficzna Stołu w HD – razem ze zmianą całej grafiki.
- Startowa oferta 1 z 3 schematów (Koncept v2) – zastąpiona Maszyną startową postaci.

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Drzewko, reset, Skrzynia Kluczy na start | S1 |
| Cel → zakup, sylwetki | S2 |
| Oferta wariant B | S3 |
| Koszt + kryształ, bez czasu kreślenia | S4 |
| Perki a schematy | S5 |
| Gałąź Warsztatu zastąpiona | S6 |
| Kryształ ≠ część (Mechanizm usunięty) | S7, D14, D14c |
| Pauza przy Stole | C1, C2 |
| Nazwy seria B | M9 |
| Koszty tierów | M13 |
| Oferta na dolnym pasku | W2 |
| Reroll za lata | L3 |
| Oferta: tier II darmowy, tier III płatny | D4 |
| Cele 30 / 60 (+1 Trofeum/Ocalony), weryfikacja w balansie | D5, D5b |
| Schemat odblokowuje, każda sztuka płatna | D15 |
| Perki Kreślarza | B2 |
