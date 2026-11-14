# 09 · Schematy – drzewko na Stole kreślarskim

**Stan na:** 03.11.2026 · **Kanon:** `../DECYZJE.md` S1–S7, C1, C2, M9, M13, W2, L3, B2 (gałąź Kreślarz), D4, D5, D5b, D14, D14c, D15, D17, D17b
**Źródła:** Schematy (25–28.10) §1–§12; Maszyny v3 §4, §7; Krew i Dusze v3 4.1; Piwnica v4 §5; Lata v3 4.1; Perki §4; Kolejka v3 §8.
**Liczby robocze** – `data/balance.json → schematics`, `data/schematics/*.tres`, `data/stats.json` (`schematic_cost_currency_mult`, `schematic_goal_tier2_progress_add`). **Kamień:** M5 (zaimplementowane: M5 – logika · status: zaimplementowana; §10 – reguły dla kodu). Nazwy Maszyn: **seria B** (stare nazwy z dokumentu Schematy nie obowiązują).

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

**W kodzie (M5 – kamień §5):** `state` ∈ `bought` (= owned), `available`, `goal` (= locked_unknown / locked_known – rozróżnia pole `known`), `locked` (= blocked), `legendary_locked`; „z oferty” = `available` + pole `offered: true`; „brak środków” = `available` + `can_buy: false`, `why: no_*`.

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
| I | 15 | – | **0:00** (P-032, D83 2026-11-04; wcześniej 0:30) | – (bez Złomu – D14, D14c) | – |
| II (1 Gn.) | 60 | 15 (ROBOCZE: zaokr. z 12 do 15) | 1:00 | 3 | – |
| II (2 Gn., Seria) | 60 | 15 | 1:30 | 3 | **1** |
| III | 150 | 30 | 3:00 | 4 | **2** |

**W danych (M5, kamień §5–6 – ROBOCZE):** `balance.json → schematics.cost`: tier I 15 / **0:00** (P-032 – od M5 każda Maszyna wymaga schematu, 0:30 wypychało życie 1 poza D7) / 0 Złomu; tier II 55 (+20% drugiej → 10) / 1:15 / 3 Złomu (Seria: + 1 kryształ); tier III 150 (+30) / 3:00 / 4 Złomu / 2 kryształy. Waluty × `schematic_cost_currency_mult` (Cheaper Ink) × `build_cost_mult_<rodzina>` (postać), zaokrąglenie do 5; **piasek × `schematic_sand_mult`** – Warsztat ×0,85 (P-036, D83 2026-11-04: zniżka Warsztatu z D14b obejmuje także piasek schematów; tier II 1:15 → 1:03,75, tier III 3:00 → 2:33; bez zaokrąglenia, jak budowa); Złom i kryształy bez zmian. Palec (D77) – nie dotyczy schematów (osobny stat, nie `build_sand_mult`). Tabela wyżej (60 / 1:00 vs 1:30) zostaje jako wcześniejsza wersja – Projektant może różnicować ceny w `data/schematics/*.tres`.

Próba płaci po połowie: tier I 10 Krwi + 10 Dusz (ROBOCZE zaokr. 7,5→10), tier II 30+30, tier III 75+75. Kryształ dowolny (Kwarc z perka Quartz Seed – nie). Cheaper Ink (perk): −15% Krwi i Dusz. Palec (Lombard Ciała, D249): ×1,1 za palec – tylko budowa Maszyn, nie schematy. Postać: Rzeźnik −15% Wyrok / +15% Pokuta; Pokutnik odwrotnie (dotyczy schematu i budowy sztuk). Lichwa/Demon Pamięta +25%.

Relacja schemat ↔ budowa sztuk (D15): schemat **tylko odblokowuje**; każda sztuka, także pierwsza, jest płatna kosztem budowy z katalogu (`03` 2.4). Po zakupie schematu Maszyna pojawia się w zakładce `MACHINES` jako `BUILT 0` – Gniazda nie są sprawdzane przy zakupie schematu.

Bez czasu kreślenia.

### 2.5 Oferta demona – wariant B (S3)

| Parametr | Wartość |
| --- | --- |
| Kiedy | `life_time_s` = **5:00**, potem co **10:00** (15:00, 25:00…) |
| HUD | dolny pasek: awatar demona + dymek + przycisk `A DRAWING FOR YOU` z paskiem czasu **0:20** (jak Drobny Druk, W2) |
| Niekliknięta | po 0:20 przepada do następnej |
| Ekran | `ScreenDemonOffer` (bez pauzy – D237, ttl leci): 3 schematy na stole |
| Dobór | 3 schematy **z różnych rodzin**, tylko **do tier III włącznie**, tylko takie, które da się kupić od razu (poprzednik `owned`), tylko nie-`owned`; **cel pominięty** |
| Gdy rodzina nie ma kandydata | mniej niż 3 karty (2 lub 1); gdy zero – oferta nie pojawia się (licznik idzie dalej) |
| Wybór | 1 z 3 → węzeł przechodzi w `offered` (cel spełniony na stałe w tym życiu); płatność: schemat **tier II z oferty darmowy** (węzeł od razu `owned`), **tier III płatny** normalnie (D4) – płatny gracz może kupić później ze Stołu |
| Reroll | `REROLL · 3 YEARS` (cena +1 rok za każde użycie w życiu – ROBOCZE), losuje 3 nowe |
| Odrzucenie | `REFUSE` – nic |
| Pierwszeństwo | oferta schematu przed Drobnym Drukiem w tej samej minucie (`01` 2.9) |

Przy życiu 20 min gracz widzi 2 oferty; przy 10 – jedną.

### 2.6 Przykładowe życie (seria B, Skazaniec, gra w Wyroki)

1. **0:00** – Skrzynia Kluczy stoi. Na pergaminie: Klatka z Piaskiem i Szklana Ścieżka `available`; reszta zakryta z celami (`???`). Perk Quartz Seed dał 1 Kwarc (do Maszyn).
2. **0:40** – Stół (piasek stoi): kupno schematu **Klatki z Piaskiem** za 15 Krwi (piasek 0 – P-032; bez Złomu – D14). Potem w zakładce `MACHINES` budowa sztuki za 0:15 piasku (D15). Staje na posadzce.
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

Od D237 (14.11.2026) bez pauzy na każdym Kręgu – każda sekunda przy Stole to koszt (wcześniej: pauza `drafting` na Kręgu I–II, C2). Pole `circles.json → drafting_no_pause` bez efektu.

---

## 3. Przypadki brzegowe i interakcje

- **Maszyna startowa innej postaci** (Rzeźnik: Klatka z Piaskiem): tier I Wyroku `owned` od startu; Skrzynia Kluczy `available` za **0** waluty (P-072 A, D83 – `data/schematics/key_chest.tres` `cost.currency` 0; pozostałe tier I – `schematics.cost.tier1`). Piasek schematu bez zmian (`schematics.cost.tier1.sand_s`); UI pokazuje cenę 0 waluty.
- **Zegarmistrz (postać):** nie ma osobnego wariantu Maszyny – startuje ze zwykłą Maszyną startową (Skrzynia Kluczy – ROBOCZE, patrz PYTANIA D22) i Katem przy niej (D22); w drzewku węzeł tej Maszyny jest `owned` jak u innych postaci.
- **Oferta z węzłem, którego cel właśnie spełniono:** może się pojawić (jest „do kupienia od razu”) – wtedy wartość oferty niska; dobór **preferuje** węzły z niespełnionym celem (ROBOCZE: najpierw `locked_*`, potem `available`).
- **Oferta, gdy wszystkie 3 rodziny mają tylko tier I `available`:** 3 × tier I (bez celu i tak) – dozwolone, słaba oferta; ROBOCZE: tier I wykluczone z oferty (nie mają celu, więc skrót nic nie daje). Przyjmujemy: **tier I wykluczone**.
- **Cel tier III a Ocalony z Pokuty tier I:** Pokuta tier I nie daje Ocalonych (0%) poza Niewinnym/Szczególnym – te liczą się.
- **„Nic” a licznik celu:** liczy się (ROBOCZE, `02` 2.2).
- **Kryształ na schemat a Kruchy Kryształ:** nie dotyczy.
- **Reroll oferty bez lat:** nieaktywny.
- **Demon Pamięta +25% przy zakupie schematu:** waluty ×1,25; piasek i Złom bez zmian (ROBOCZE).
- **Rozbiórka ostatniej sztuki:** schemat zostaje `owned`.
- **Stół z otwartą ofertą:** od D237 ani Stół, ani oferta nie pauzują – ttl oferty leci.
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

---

## 10. Implementacja M5 (dopisuje Mechanik)

### 10.1 Reguły dla kodu
1. `SchematicSystem.start_life()` (z `Run.start_floor`, przed budową Maszyny startowej): `bought = [CharacterSystem.start_machine(Run.character)]` (M11, Q-211; brak postaci/Maszyny – `machines.start_machine`; `schematic_bought {source: start}`), cele z `EffectSystem.schematic_goals` (Remembered Drawing: oba tier II rodziny; rodzina z efektu `family` → `Meta.perk_choices[perk]` → rodzina Maszyny startowej postaci – ROBOCZE), Torn Corner: `progress[Meta.last_life_top_family].victims = stat schematic_goal_tier2_progress_add` (liczy się też do tier III – ROBOCZE), `next_offer_tick = offer_first_s`.
2. Liczniki (tylko w życiu): `victim_died`/`victim_spared` → `progress[payload.family].victims += 1` (każda ofiara Serii, także „nic”); `trophy_dropped`/`survivor_appeared` → rodzina Maszyny `machine` → `loot += 1`. Po każdej zmianie: węzły rodziny tier II+ z celem spełnionym pierwszy raz → `schematic_goal_met`.
3. Stan: legendarny → `legendary_locked`; kupiony → `bought`; poprzednicy niespełnieni (`requires_any = 0` – wszyscy, inaczej ≥ `requires_any`) → `locked`; tier I albo cel (albo `goal_override` z oferty/perka) → `available`; inaczej `goal`.
4. Zakup (`buy_schematic`): `can_buy` → piasek (`remove_sand(&"schematic")`), Złom, Krew, Dusze (`Run.spend(…, &"schematic")`), kryształy z zapasu **ogólnego** (`Run.take_crystal_general` → `crystal_spent`; zapas `machines_only` – nie, S4); wybór gracza `crystals: [id]` albo auto `schematics.crystal_auto_order`. Maszyna nie staje (D15); `Meta.machines_known` od razu (sylwetka). Cena piasku = `cost.sand_s × schematic_sand_mult` (Warsztat – P-036); ta sama liczba w koszcie akcji `buy_schematic`, `node_json.price` i karcie oferty – UI nie liczy zniżki samo. `schematic_bought.sand_saved_s` = piasek zaoszczędzony przez zniżkę (metryka `workshop_sand_saved_s`).
5. Oferta: `SchematicSystem.tick` (czas życia, stoi w pauzie): `life_time ≥ next_offer_tick` → `next += offer_every_s`, gdy brak aktywnej – `make_offer()`: po jednej karcie z rodziny (kolejność `verdict, penance, trial`), kandydaci tier II–III, `offerable`, niekupieni, z poprzednikiem; w rodzinie najpierw węzły z niespełnionym celem; wybór `Rng.randi_range(&"offers", …)`; > `offer_count` → `Rng.shuffle(&"offers")` i obcięcie; 0 kart → `schematic_offer_skipped`. Dymek `DemonSystem.say(offer, OFFER_SAY_n, offer_ttl_s, {}, {id: open_offer})`. Ttl liczony czasem życia → `schematic_offer_expired`.
6. `pick_offer`: `goal_override[id] = offer`; tier II (`offer_tier2_free`) → darmowy zakup (`schematic_bought {source: offer, free: true}`), tier III → `available`, płatny przy `buy_schematic` (D4); oferta zamknięta, dymek `withdrawn`, ekran oferty (jeśli otwarty) zamknięty.
7. `settle`: `Meta.last_life_top_family` = rodzina z największą liczbą ofiar (remis – kolejność rodzin; 0 → `""`), pola summary (API §4.5).

### 10.2 Brzegi
- Pauza: Stół (`drafting`) i oferta (`offer`) zatrzymują ttl oferty i termin następnej (czas życia). Krąg III bez pauzy – M9.
- Oferta w tej samej sekundzie co inna oferta demona (Drobny Druk – M8): `DemonSystem` trzyma oferty w kolejce; system schematów odlicza własny ttl (ROBOCZE).
- Zakup ze Stołu przy otwartej ofercie – dozwolony; jeśli kupiony węzeł jest na karcie, karta zostaje (pick daje już kupiony – nic nie robi poza zamknięciem; ROBOCZE).
- Rozbiórka ostatniej sztuki – schemat zostaje `bought`.
- Koniec życia – wszystko przepada poza `Meta.machines_known`, `last_life_top_family`, `perk_choices`.

### 10.3 Dane i kod (stan po M5)
| Element | Nazwa |
| --- | --- |
| Klasa | `SchematicDef` (`scripts/resources/schematic_def.gd`): `id` (= id Maszyny), `machine_id`, `family`, `tier` (1–3; 4 legendarny), `requires`, `requires_any`, `goal {kind: none / family_victims / family_victims_plus_loot / not_in_mvp, victims, loot}`, `cost {currency, other_pct, sand_s, scrap, crystals}` (liczba albo ścieżka `balance.json`), `offerable`, `legendary`, `pos` (siatka pergaminu), `silhouette_id`, `note` |
| Dane | `data/schematics/*.tres` ×15 (12 + `legendary_verdict/penance/trial`) |
| System | `SchematicSystem` (`Run.schematics`, tick po `counter`, strumień `offers`) |
| `balance.json` | `schematics.*` (cele 30/60/1 – D5b, oferta 300/600/20/3, `offer_tier2_free`, `reroll_years` 3 – M9, `crystal_auto_order`, `cost.<profil>`) |
| Staty | `schematic_cost_currency_mult` (Cheaper Ink ×0.85), `schematic_goal_tier2_progress_add` (Torn Corner +10), `build_cost_mult_<rodzina>` |
| Efekty | `schematic_goal_met {tier, family?}` – implemented (Remembered Drawing) |
| Akcje | `open_drafting`, `buy_schematic {schematic, crystals?}`, `open_offer`, `pick_offer {schematic}`, `decline_offer`, `reroll_offer` (disabled – M9), `choose_perk_option {perk, option}`, `debug_buy_schematics` – API.md §2 |
| Zdarzenia | `schematic_bought`, `schematic_goal_met`, `schematic_offer_shown/picked/declined/expired/skipped`, `crystal_spent`, `perk_option_chosen` – API.md §3 |
| Snapshot | `run.schematics {nodes, progress, bought, offer, next_offer_s, offers_shown, offers_picked}` – API.md §4.1 |
| Meta | `perk_choices`, `last_life_top_family` (schemat 3) |
| Samouczek | `FIRST_DRAFTING`, `FIRST_GOAL_MET`, `FIRST_SCHEMATIC_BOUGHT`, `FIRST_OFFER`, `FIRST_SERIES`, `FIRST_SIN_MATCH`, `FIRST_TIER3`, `FIRST_BACKFIRE` (`data/tutorial.json`, teksty kamienia §10) |

Nazwy w kodzie różnią się od §5 wyżej (pierwotny szkic): sygnały `schematic_*` zamiast `goal_met`/`offer_*`, akcje z kamienia M5 (`pick_offer`, `decline_offer`, `reroll_offer`) zamiast `offer_choose/refuse/reroll`; staty z rejestru (`schematic_cost_currency_mult`). Obowiązuje API.md.

### 10.4 Testy
`tests/unit/test_schematic_system.gd` (start, tier I, Próba po połowie, cel 30 rodziny, tier III 60 + łup, zakup z kryształem wybranym / auto / złym, Cheaper Ink, Remembered Drawing z wyborem i domyślnie, `choose_perk_option`, Torn Corner, settle, oferta 5:00/ttl/15:00, 3 rodziny, mniej kart, determinizm, pick tier II darmowy / tier III płatny, decline, sylwetka, legendarny, `not_available`, pauza Stołu, snapshot, P-032 tier I bez piasku, P-036 Warsztat ×0,85 piasku schematu tier II/III z `sand_saved_s`, Palec bez wpływu); `tests/sim/test_m5_life.gd` (bot krwawy na koncie średnim → tier II ≤ 10:00, bot buduje tier III z make_room, JSONL deterministyczny z ofertą).
