# 04 · Części i kryształy

**Stan na:** 29.10.2026 · **Kanon:** `../DECYZJE.md` M5–M8, S4–S7, Z3, P3, E1, E3, B2 (Maszyny), D14, D14b, D14c
**Źródła:** Maszyny v3 §4–§5; Kolejka v3 §5, §7, §8; Krew i Dusze v3 2.5, 4.2, 4.3; Schematy §4, §7–§8; Koperty v2 §4, §6; Perki §4 (gałąź Maszyny).
**Liczby robocze**, `data/parts/*.tres`, `data/crystals/*.tres`.

---

## 1. Idea w jednym akapicie

W całej grze jest tylko **jedna część**: **Złom** (`scrap`; D14, potwierdzone D14c – Mechanizm usunięty, dwie części to za dużo; kryształy zostają osobno). Warsztat nie produkuje części – obniża koszt budowy Maszyn w piasku (D14b). Złom jest potrzebny do Maszyn tier II–III i schematów tier II–III; **Maszyny tier I kosztują tylko piasek**. Są też **cztery kryształy** – **Kwarc**, **Granat**, **Onyks**, **Opal** – których efekt zależy od **rodziny Maszyny**, do której trafią. Kryształ wkłada się do jedynego slotu Maszyny tier II–III i zostaje tam do końca życia (rozbiórka go niszczy), **albo** zużywa się go na schemat tier II z Serią (1) / tier III (2) – to świadomy wybór „nowość czy ekonomia”. Źródła kryształów w MVP: Alembik, Lada Demona (tylko Kwarc i Granat), Koperty, perk Quartz Seed. Nic z tego nie przechodzi do następnego życia.

---

## 2. Zasady szczegółowe

### 2.1 Części

| Część | id | Rzadkość | Do czego | Ikona (opis) |
| --- | --- | --- | --- | --- |
| Złom | `scrap` | pospolita (jedyna – D14c) | Maszyny tier II (1 Gn.) 3 / tier II Seria 6 / tier III 10 – liczby ROBOCZE (balans); tier I 0 (D14); schematy tier II/III 3/4 (ROBOCZE) | sprężyny, łańcuchy, drut, tryby |

Start życia: Złom **0** (perk Scrap Stash: 6). Bez limitu posiadania. Bez `first_life_free_scrap` – tier I i tak nie kosztuje Złomu (D14).

### 2.2 Źródła części

| Źródło | Złom | Warunek |
| --- | --- | --- |
| Złomowisko (Zaplecze, `BUILD` 60 Krwi + 15 Dusz) | **5 / min** | zbudowane; działa gdy piasek płynie |
| Rozbiórka Maszyny | 50% (Careful Hands 75%; patrz `03` 2.8) | – |
| Kowal w Chórze | 5 co 2 min | ocalony Kowal |
| Młot (Trofeum Kowala, spalone) | 15 | zabity Kowal |
| Karty: Złom / Kupka Złomu | +3 / +6 | Szara, DD |
| Karta Garść Złomu (d. Mechanizm) | +4 | Szara, Czerwona, DD |
| Skrzynia Złomu (d. Skrzynia Mechanika) | +12 | Czerwona |
| Perk Scrap Stash | 6 na start | – |
| Master's Workshop (zbieg) | Złomowisko od startu, budowle −30% | – |

**Warsztat (za kluczem) nie jest źródłem Złomu** (D14b): po otwarciu koszt budowy Maszyn **w piasku −15%** do końca życia (`build_sand_mult` 0.85; waluty i Złom bez zmian). Szczegóły w `08` §2.2.

Tempo: krwawy run z Złomowiskiem od 2. minuty ma po 10 minutach ok. 40 Złomu – wystarczy na kilka Maszyn tier II i jedną tier III (Złom jest jedynym wąskim gardłem części – D14/D14c; liczby 3/6/10 ROBOCZE do balansu przez Analityka).

### 2.3 Kryształy – efekt per rodzina (M7)

| Kryształ | id | Rzadkość | W Wyroku | W Pokucie | W Próbie |
| --- | --- | --- | --- | --- | --- |
| **Kwarc** | `quartz` | niepospolity | czas pracy **−40%** | każda ofiara oddaje **+3 s** piasku | **+10 pkt** szansy przeżycia |
| **Granat** | `garnet` | rzadki | **+50% Krwi** | **+50% Dusz** | śmierć daje też Dusze, przeżycie też Krew (**25%** wyceny drugiej waluty) |
| **Onyks** | `onyx` | epicki | **15%**: łup ×3; **5%**: odbicie (−10 s) | **25%**: ofiara zostaje na drugi cykl (drugi łup, bez wchodzenia nowej ofiary) | **dwa rzuty**, liczy się lepszy dla gracza (ROBOCZE: przeżycie) |
| **Opal** | `opal` | legendarny | każde zabójstwo daje też **1 Duszę** | **15%** szansy na Ocalonego (sumuje się z tierem) | szansa na Ocalonego **×2** (60% → 95% cap? – ROBOCZE: cap 95% jak szansa Próby) |

- Procenty Granatu i Opalu liczone zgodnie z `02` 2.3 (Granat w sumie premii; Opal w Próbie mnoży `survivor_chance`).
- Kwarc w Wyroku ×0,6 na czas pracy; w Serii skraca czas całej grupy.
- Onyks w Pokucie: „drugi cykl” = Maszyna od razu po cooldown zaczyna `active` z tą samą ofiarą; Ocalony losowany po każdym cyklu; Szczególny ×2 czasu dalej obowiązuje.

### 2.4 Zasady slotu

| Zasada | Ustalenie |
| --- | --- |
| Liczba slotów | tier I: **0**; tier II–III: **1** |
| Wkładanie | zakładka `CRYSTALS` → klik kryształu → klik Maszyny z pustym slotem (jasna ramka) **albo** panel Wnętrze → `SOCKET` → wybór. Bez pauzy. |
| Wyjmowanie / przenoszenie | **nie da się** (zostaje do końca życia) |
| Wymiana | **nie da się** w MVP (slot zajęty na stałe – ROBOCZE; alternatywa: nadpisanie niszczy stary – do decyzji) |
| Rozbiórka | niszczy kryształ, bez zwrotu |
| Karta Rozbiórka | jw., zerowy zwrot |
| Kruchy Kryształ (karta) | następny włożony kryształ pęka (slot zostaje pusty, kryształ przepada); bez kryształów w zapasie – pęka pierwszy kupiony/wylosowany |
| Koniec życia | wszystkie kryształy (w zapasie i w Maszynach) przepadają |
| Kryształ z perka Quartz Seed | `bound_to_machine = true` – nie można zużyć na schemat |
| Kryształ na schemat | tier II Seria: 1 dowolny; tier III: 2 dowolne (mogą być różne) |

### 2.5 Źródła kryształów (M8)

| Źródło | Kwarc | Granat | Onyks | Opal | Szczegóły |
| --- | --- | --- | --- | --- | --- |
| **Alembik** – zwykły Ocalony | 30% | 17% | 7% | 1% | 45% Dusze ×3; ok. 3:00 sączenia |
| Alembik – Szczególny | – | 60% | 30% | 10% | |
| Alembik – Niewinny | – | – | 70% | 30% | |
| **Lada Demona** | 75 Krwi | 150 Dusz | – | – | oferta **2 szt.** (losowo Kwarc/Granat, ROBOCZE 60/40), odnawia się co **5:00** `life_time_s`; kupione nie wracają do odnowienia |
| **Koperty** | Szara (rzadko, rz. 3), Popielata | Czerwona, Popielata, DD (rz. 4) | Czarna (rz. 5) | Czarna (rz. 6) | `10` |
| **Perk Quartz Seed** (Maszyny III) | 1 na start | – | – | – | tylko do Maszyn |
| Perki Kreślarza „Kryształ na start I–III” (Schematy §8) | – | – | – | – | **nieaktualne** – w Drzewie Blizn jest tylko Quartz Seed (B2); Schematy §8 zastąpione |

### 2.6 Wybór „nowość czy ekonomia”

Przykład: gracz ma 1 Kwarc w 4. minucie. Opcja A: Kwarc do Żelaznej Panny (czas 10 → 6 s, +67% ofiar/min). Opcja B: Kwarc na schemat Kwasowej Kadzi (Seria 2, Krew ×2). Analityk sprawdza, czy obie opcje są wybierane (próg 80/20).

---

## 3. Przypadki brzegowe i interakcje

- **Złomowisko a pauza:** produkcja stoi w pauzie (timer gry).
- **Warsztat a pauza:** nie dotyczy – Warsztat niczego nie produkuje ani nie zużywa (D14b); zniżka −15% piasku działa przy każdym `BUILD` do końca życia (dawne `WAITING FOR SCRAP` nieaktualne).
- **Rozbiórka Maszyny tier I:** nie ma części → zwrot 0 (D14).
- **Kryształ zużyty na schemat a Kruchy Kryształ:** Kruchy dotyczy tylko slotów Maszyn; zużycie na schemat nie „pęka”.
- **Kruchy Kryształ a Quartz Seed:** jeśli jedyny kryształ to Kwarc z perka – też pęka przy włożeniu.
- **Oferta Lady a Demon Pamięta:** 75 → 95 Krwi (×1,25, w górę do 5).
- **Opal w Pokucie tier III:** 10% + 15% = 25% Ocalonego; Mercy Ledger +10 pkt → 35%.
- **Opal w Próbie tier III:** 60% ×2 = 120% → cap **95%** (ROBOCZE).
- **Granat w Próbie przy ofierze jednej waluty:** Zatwardziały ginie → 40 Krwi + 25% z 0 Dusz = 0; przeżyje → „nic” (Granat nie ratuje).
- **Onyks w Wyroku ×3 i Seria 3:** rzut osobno dla każdej ofiary.
- **Onyks w Pokucie, drugi cykl, a karta Krwawy Weksel (Pokuta stoi):** drugi cykl nie rusza, ofiara wychodzi normalnie.
- **Dwa Onyksy w dwóch Maszynach:** niezależne.
- **Kowal w Chórze + Złomowisko:** sumują się.
- **Alembik gotowy, nie odebrany:** kryształ czeka w kotle (`READY`), kocioł zajęty do odbioru klikiem (Kolejka §9).
- **Śmierć z kryształem w kotle:** przepada.

---

## 4. Na ekranie

- **Prawy panel, siatka zasobów 3×2:** `SCRAP 12`, `CRYSTALS 2`, `SLOTS 5/8`, `HELPERS 1/2`, `HOOKS 1/2 · TRAY 2/4`, `KEYS 0` (bez Mechanizmu – D14; ROBOCZE układ, patrz `13` 2.2). Kryształy szczegółowo w zakładce.
- **Zakładka `CRYSTALS`:** 4 kafle (`CrystalTile`: ikona 24×24 ×2, nazwa EN `QUARTZ · 2`, rzadkość ramką: `ash-light`/`flesh`/`blood`/`alarm`), tooltip z efektem **per rodzina** (trzy linie), przycisk `SOCKET` → tryb wyboru Maszyny (jasna ramka na Maszynach z pustym slotem). Pod spodem oferta Lady skrótem `COUNTER: QUARTZ 75 · GARNET 150 · NEW IN 3:12` (klik → zakładka `DEMON`).
- **Na Maszynie:** kryształ widoczny na bryle (mały sprite 8×8 ×2 w kolorze rzadkości).
- **Panel Wnętrze** (tier II+): `CRYSTAL SLOT · EMPTY` / `GARNET · +50% BLOOD`, `DISMANTLE · CRYSTAL WILL BE DESTROYED`.
- **Alembik** (Zaplecze): kotły z paskiem `2:14`, tabela szans w liczbach (F9), `READY · CLICK TO COLLECT`.
- **Złomowisko:** licznik `+5 IN 0:42`, suma `SCRAP 12`. **Warsztat:** bez licznika – plakietka `BUILD −15% SAND` na mapie i żeton przy `SLOTS` (D14b); w `ScreenBuildMachine` cena piasku pokazana po zniżce (`0:17` zamiast `0:20`, tooltip „przed → po”).
- **Stół kreślarski:** koszt schematu z ikoną kryształu `1 ✦ ANY CRYSTAL`; przy zakupie wybór, który zużyć.
- Krew ograniczona: bez zmian (kryształy nie są krwawe).

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasoby | `PartDef` (`id`, `name_key`, `rarity`: `common/rare`, `icon`); `CrystalDef` (`id`, `name_key`, `rarity`: `uncommon/rare/epic/legendary`, `effects_by_family: Dictionary` {`verdict`: [effect], `penance`: [...], `trial`: [...]}, `icon`, `frame_color`) |
| Efekty (katalog `data/effects_catalog.json`) | `work_time_mult` (0.6), `sand_per_victim_add` (3), `trial_survive_add` (10), `loot_mult_add` (0.5), `trial_cross_currency_pct` (0.25), `loot_x3_chance` (0.15), `backfire_chance` (0.05, 10 s), `second_cycle_chance` (0.25), `trial_double_roll` (prefer `spare`), `souls_per_kill_add` (1), `survivor_chance_add` (0.15), `survivor_chance_mult` (2.0) |
| GameState | `scrap: int`, `crystals: Dictionary[StringName, int]`, `crystals_bound: Dictionary` (Quartz Seed), `brittle_pending: bool`, `counter_crystal_offer: Array`, `counter_offer_refresh_t: float` |
| Metody | `GameState.add_part(id, n, source)`, `spend_parts(dict, reason) -> bool`, `add_crystal(id, n, source, bound := false)`, `spend_crystal(id, reason) -> bool`; `MachineSystem.socket_crystal(instance_id, crystal_id) -> bool` |
| Systemy | `BackroomSystem` (Złomowisko, Warsztat – stat `build_sand_mult`, Alembik), `CounterSystem` (oferta kryształów) |
| Sygnały | `parts_changed(id, count, delta, source)`, `crystal_gained(id, source)`, `crystal_spent(id, reason)`, `crystal_socketed(instance_id, crystal_id)`, `crystal_shattered(instance_id, crystal_id, cause)` (`dismantle`/`brittle`/`torn_down`), `alembic_started(cauldron, survivor_kind)`, `alembic_finished(cauldron, result)`, `scrapyard_tick(amount)`, `counter_offer_refreshed(items)` (bez `workshop_tick` – Warsztat nie produkuje, D14b) |
| GameAPI | `decide({type:"socket_crystal", instance_id, crystal})`, `decide({type:"buy_counter", item:"quartz"})`, `decide({type:"build_room", room:"scrapyard"})`, `decide({type:"collect_alembic", cauldron})` |
| Dane | `data/parts/scrap.tres`, `data/crystals/{quartz,garnet,onyx,opal}.tres`; `data/balance.json`: `scrapyard_rate` {5, 60}, `workshop_build_sand_mult` 0.85 (D14b), `counter_crystal_refresh_s` 300, `counter_crystal_offer_size` 2 |

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwszy Złom (dowolne źródło) | `tutorial_seen.scrap` | „Scrap. Springs, chains, teeth. Every machine wants some.” / „Złom. Sprężyny, łańcuchy, zęby. Każda Maszyna chce trochę.” |
| Pierwszy kryształ | `tutorial_seen.crystal` | „A crystal. What it does depends on where you put it. Choose a machine – or a drawing.” / „Kryształ. Co robi, zależy, gdzie go włożysz. Wybierz Maszynę – albo rysunek.” |
| Pierwszy slot zajęty | `tutorial_seen.socketed` | „It's in. It stays in. Tear the machine down and it shatters.” / „Siedzi. Zostaje. Rozbierzesz Maszynę – pęknie.” |
| Pierwsza oferta kryształów na Ladzie (po otwarciu Lady) | `tutorial_seen.counter_crystals` | „Two stones on the counter. Come back in five minutes if you want others.” / „Dwa kamienie na ladzie. Wróć za pięć minut, jeśli chcesz inne.” |

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `parts_wait_share` – czas czekania na części z walutą w ręku | > 25% życia |
| `scrap_source_share` – skąd Złom | > 80% z jednego źródła (np. tylko karty) |
| `crystal_choice_share` – schemat vs Maszyna | jedna opcja > 80% |
| `crystal_value_by_family[crystal][family]` – zysk z kryształu na minutę | jedno pole dominuje > 3× nad resztą tej rzadkości |
| `crystal_source_share` | Lada > 70% (Alembik bez sensu) |
| `alembic_distribution` vs tabela | odchylenie > 2 pp na 10 000 |
| `onyx_backfire_deaths` | > 5% śmierci w runach z Onyksem w Wyroku |
| `scrapyard_build_minute` | zestrojony bot zawsze przed 2:00 (obowiązkowy zakup) |

---

## 8. Poza MVP / odrzucone

- Kuźnia (Złom → kryształ) – poza MVP (M8, S6).
- Kostnica (ciała → Złom) – poza MVP (S6).
- Trybik demona, 7 części Konceptu v2 – usunięte (M6).
- „Kryształ = Mechanizm” (Schematy dec. 4) – zastąpione (S7); sam Mechanizm usunięty (D14, D14c).
- Warsztat produkujący Mechanizm (Kolejka v3) / Złom 5 na min (robocze po D14) – zastąpione zniżką piasku (D14b).
- Serce Demona – poza MVP (M15).
- Młyn Kości, części od Mechanika – później.
- Wyjmowanie / przenoszenie kryształów – odrzucone w MVP.

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Rozbiórka 50%, kryształ niszczony | M5 |
| Jedna część (Złom), tier I bez części; kryształy osobno | D14, D14c (zastępuje M6) |
| Warsztat: koszt budowy Maszyn w piasku −15% | D14b |
| Cztery kryształy, efekt per rodzina, sloty | M7 |
| Źródła kryształów, Lada 75/150, oferta 2 co 5 min | M8 |
| Kryształ na schemat (1 / 2) | S4 |
| Perki: Quartz Seed, bez schematów na start | S5 |
| Gałąź Warsztatu zastąpiona Zapleczem | S6 |
| Kryształ ≠ część | S7 |
| Złomowisko `BUILD`, Warsztat za kluczem | Z3 |
| Tabela Alembiku, kotły | P3 |
| Kryształy w Kopertach | E1, E3 |
| Perki Maszyn (Scrap Stash, Quartz Seed, Careful Hands) | B2 |
