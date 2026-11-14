# Schematy – treść 12 Maszyn, cele, ceny, oferta (M5)

Właściciel: Projektant perków. Kanon: `docs/DECYZJE.md` (S1–S7, D4, D5b, D14, D14c, D15, D17b, D83). Zasady Stołu: `docs/mechaniki/09_schematy.md`. Klasa: `scripts/resources/schematic_def.gd`. Wszystkie liczby **ROBOCZE** – stroi Analityk (regresja `m5_schematy`).

## 1. Zasady pisania tekstów (Q-095, D83)

- Każda liczba w `MACHINE_*_DESC/_RULE` to `{nazwa}` z `MachineDef.desc_args` (źródło: `@pole` definicji albo ścieżka `balance.json`; `TextFmt`). Cyfra wpisana na sztywno = ostrzeżenie `DB.desc_warnings()`. Także „2nd/3rd” piszemy słownie.
- Opis: co Maszyna robi z ofiarą + szansa/mnożnik łupu. Reguła szczególna osobno w `_RULE`. Czas cyklu i koszt budowy pokazuje UI z danych (tooltip, Budowa) – nie powtarzamy ich w opisie.
- Cel i cena schematu nie są w tekście – UI składa je z `SchematicSystem.node_state()` i kluczy `SCHEM_GOAL_*` (§3).

## 2. 12 Maszyn – treść

| id | EN / PL | rodzina · tier · Gn. | opis (EN, z `{…}`) | reguła |
| --- | --- | --- | --- | --- |
| `sand_cage` | SAND CAGE / KLATKA Z PIASKIEM | Wyrok · I · 1 | always death, Blood `{loot}` | – |
| `iron_maiden` | IRON MAIDEN / ŻELAZNA PANNA | Wyrok · II · 1 | always death, Blood `{loot}`, +`{bonus}`% loot (D218: stała premia `loot_bonus_pct` +7% zamiast Pride +`{sin}`% – Mechanik) | – |
| `acid_vat` | ACID VAT / KWASOWA KADŹ | Wyrok · II · 2 | `{n}` at once, waits `{wait}`, Blood `{loot}` each | – |
| `great_wheel` | GREAT WHEEL / WIELKI KOŁOWRÓT | Wyrok · III · 4 | breaks `{n}` on one turn, Blood `{loot}` | each next kill in a turn another +`{step}`% Blood (2. +20%, 3. +40%) |
| `glass_walk` | GLASS PATH / SZKLANA ŚCIEŻKA | Pokuta · I · 1 | always live, Souls `{loot}` | – |
| `needle_chair` | NEEDLE CHAIR / KRZESŁO IGIEŁ | Pokuta · II · 1 | always live, Souls `{loot}`, +`{bonus}`% loot (D218: zamiast Lust +`{sin}`% – Mechanik) | – |
| `cage_of_shame` | CAGE OF SHAME / KLATKA WSTYDU | Pokuta · II · 2 | `{n}` at once, Souls `{loot}` | after each turn sand `{slow}`% slower for `{s}` |
| `breath_chamber` | BREATH CHAMBER / KOMORA ODDECHU | Pokuta · III · 4 | `{n}` at once, Souls `{loot}` | each spared `{pts}`% to stay as a Survivor |
| `key_chest` | KEY CHEST / SKRZYNIA KLUCZY | Próba · I · 1 | `{p}`% live (Souls `{mult}`), rest die (Blood `{mult}`) | – |
| `clock_collar` | CLOCK COLLAR / OBROŻA Z ZEGAREM | Próba · II · 1 | `{p}`% live (D218: 43% zamiast 40% + Sloth +`{pts}` – Mechanik) | – |
| `blood_jar` | BLOOD JAR / SŁÓJ KRWI | Próba · II · 2 | `{n}` at once, `{p}`% live | `{back}`% bites back: death for Blood, −`{s}` sand (próg 0:05, D83) |
| `coil_of_fate` | COIL OF FATE / CEWKA LOSU | Próba · III · 4 | takes `{n}`, Souls/Blood `{mult}` | first dies, second lives, third `{p}`% (przy dwóch losuje drugi) |

Zmiany Projektanta w M5 (na tekstach Mechanika z Q-103): `MACHINE_GREAT_WHEEL_RULE` (narastanie premii zamiast „+20% za każde”), `MACHINE_COIL_OF_FATE_RULE` (przypadek dwóch ofiar, „to live”), `MACHINE_BLOOD_JAR_RULE` (odbicie daje Krew – zgodnie z kodem), `OFFER_SAY_1` (bez „three” – oferta może mieć mniej kart), `PERK_REMEMBERED_DRAWING_DESC` (oba tier II rodziny, bez cyfry).

## 3. Cele (D5b) i teksty celów

| tier | `goal.kind` | liczby (ścieżki `balance.json`) | tekst |
| --- | --- | --- | --- |
| I | `none` | – | – |
| II | `family_victims` | `schematics.goal_tier2_victims` = 30 | `SCHEM_GOAL_FAMILY_FMT` „{family} VICTIMS {n}/{max}” |
| III | `family_victims_plus_loot` | `goal_tier3_victims` = 60, `goal_tier3_loot` = 1 | `SCHEM_GOAL_FAMILY_FMT` + `SCHEM_GOAL_LOOT_<FAMILY>_FMT` |

**Cele tier III tematyczne (propozycja z kamienia §11, D83 – rekomendacja przyjęta jako tekst):** licznik łupu liczy Trofea i Ocalonych z Maszyn rodziny, więc tematyka wynika z samej mechaniki – Wyrok (zawsze śmierć) daje tylko Trofea, Pokuta (zawsze życie) tylko Ocalonych, Próba jedno i drugie. Dlatego teksty łupu są per rodzina: `+ TROPHY {n}/{max}` · `+ SURVIVOR {n}/{max}` · `+ TROPHY OR SURVIVOR {n}/{max}`. Zmiana zasady liczenia – brak. Do zapisu w `DECYZJE.md` „Propozycje” (Kustosz).

## 4. Ceny schematów

Wszystkie 12 `.tres` wskazują ścieżki `schematics.cost.<profil>.*` (bez różnicowania per Maszyna – decyzja D83: różnicę między tier II robią Seria, Gniazda, Złom budowy i kryształ; ścieżki zostawiają `--override` dla sweepów Analityka).

| profil | Maszyny | waluta rodziny | druga | piasek | Złom | kryształy |
| --- | --- | --- | --- | --- | --- | --- |
| `tier1` | sand_cage, glass_walk, key_chest | 15 (Próba 10 + 10) | – | 0:30 | 0 | 0 |
| `tier2` | iron_maiden, needle_chair, clock_collar | 55 (Próba 30 + 30) | 20% → 10 | 1:15 | 3 | 0 |
| `tier2_series` | acid_vat, cage_of_shame, blood_jar | 55 (Próba 30 + 30) | 20% → 10 | 1:15 | 3 | 1 |
| `tier3` | great_wheel, breath_chamber, coil_of_fate | 150 (Próba 75 + 75) | 20% → 30 | 3:00 | 4 | 2 |

Zaokrąglenie do 5 (`resolve.round_to`). Cheaper Ink (−15% walut) i `build_cost_mult_<rodzina>` (postać) mnożą tylko waluty.

## 5. Perki Kreślarza (M5)

| id | efekt | status |
| --- | --- | --- |
| `chalk_outline` (I, D17b) | budowa Maszyny −10% piasku (`build_sand_mult` 0.9) | implemented (M3) |
| `torn_corner` (II) | cel tier II rodziny z `Meta.last_life_top_family` zaczyna od 10/30 (`schematic_goal_tier2_progress_add` +10; liczy się też do tier III) | **implemented (M5)** |
| `remembered_drawing` (III) | oba cele tier II wybranej rodziny spełnione od startu (`schematic_goal_met`; wybór `choose_perk_option`, domyślnie rodzina Maszyny startowej) | **implemented (M5)** |
| `cheaper_ink` (IV) | waluty schematów −15% (`schematic_cost_currency_mult` 0.85) | **implemented (M5)** |

M8: opisy perków dostaną `desc_args` (Torn Corner „10/30”, Cheaper Ink „15%” – dziś cyfry na sztywno, poza zakresem `desc_warnings` M5).

## 6. Oferta demona – kwestie

`OFFER_SAY_1..3` (liczba linii: `schematics.offer_say_lines` = 3, rotacja wg numeru oferty). Kwestie bez liczb (liczba kart i czas na pasku z danych).

## 7. Przegląd: czy każdy tier II / III jest atrakcyjny

| para | obserwacja (papier, łup na ofiarę / na Gniazdo) | ryzyko |
| --- | --- | --- |
| Żelazna Panna vs Kwasowa Kadź | Panna ×1,6 (×2,4 z Pychą), 1 Gniazdo, cykl 10 s; Kadź ×2,0 na ofiarę, ale 2 Gniazda, kryształ do schematu, 6 Złomu, czekanie Serii. Panna = mało ofiar/Pycha, Kadź = dużo ofiar. | OK – różny styl |
| Krzesło Igieł vs Klatka Wstydu | Krzesło ×1,6 (+Żądza); Klatka ×1,0, ale ~2 s piasku oszczędności na cykl 12 s (−20% przez 10 s) ≈ −17% odpływu przy ciągłej pracy | **Klatka + Okup (max −15%) – możliwe „nieskończone życie”** (alarm) – mierzy Analityk |
| Obroża z Zegarem vs Słój Krwi | te same szanse (40%), ten sam mnożnik Próby i Trofeum/Ocalony 40%; Słój: dłuższy cykl na Gniazdo, 15% odbicia −0:15 | **Słój zdominowany** – propozycja do Mechanika: `blood_jar.loot_mult` 1,0 → 1,5 (ryzyko za nagrodę) albo inna przewaga; decyzja po symulacji |
| tier III (Kołowrót, Komora, Cewka) | ×1,0 na ofiarę (Kołowrót do ×1,2 śr. z narastaniem) przy 4 Gniazdach i 3:00 + 2 kryształach – słabsze na Gniazdo niż tier II; zaletą jest przepustowość (3 ofiary naraz przy dużych falach) | Analityk: udział tier III w łupie (martwy element < 5%) |
