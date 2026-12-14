# 03 · Maszyny

**Stan na:** 07.11.2026 · **Kamień:** M2, M4, M5, M10 (zaimplementowane: tier I, budowa, cykl, rozbiórka – M2; kryształy – M4; 12 Maszyn, tier II–III, Seria, reguły szczególne – M5 (Grzech usunięty 14.11 – Z09, D218); drzewko Maszyny – M10, §12) · **Kanon:** `../DECYZJE.md` M1–M15, F3, O3, O5, K1, P6, S1–S4, W1, D1, D14, D14b, D14c, D15, D16, D22, D31
**Źródła:** Maszyny v3 (24–27.10) §1–§9; Krew i Dusze v3 2.2, 4.1; Kolejka v3 §1, §3; Schematy §4; Piwnica v4 §4; Postacie §2; Koperty v2 (Rozbiórka, Zacięcie).
**Liczby robocze**, `data/machines/*.tres`.

---

## 1. Idea w jednym akapicie

Maszyny (dawne pułapki, `machine`) to urządzenia na posadzce Piwnicy, do których gracz kładzie Potępionych. Są trzy **rodziny**: **Wyrok** (`verdict`) zawsze zabija i daje Krew; **Pokuta** (`penance`) zadaje cierpienie, ofiara wychodzi żywa, daje Dusze; **Próba** (`trial`) losuje – śmierć daje Krew ×2 (i szansę na Trofeum), przeżycie Dusze ×2 (i szansę na Ocalonego). **Bez zakładów**: szansę Próby przesuwają tylko pomocnik przy Maszynie, kryształ, karty i Łaski. Katalog MVP to **12 Maszyn serii B** (4 na rodzinę: I, II, II z Serią, III). Maszyna ma **czas pracy** (5–16 s), potem 1 s przerwy, zajmuje **1/2/4 Gniazda** (Gniazda to liczba w HUD, start 4), kosztuje tylko piasek (tier I) albo walutę rodziny + ~20% drugiej + Złom (tier II–III; Złom to jedyna część – D14). Nie ma wytrzymałości; rozbiórka zwraca 50% Złomu i niszczy kryształ. Maszyny tier II–III mają 1 slot na kryształ. Na posadzce mieści się 15 Maszyn.

---

## 2. Zasady szczegółowe

### 2.1 Rodziny

| | Wyrok `verdict` | Pokuta `penance` | Próba `trial` |
| --- | --- | --- | --- |
| Wynik | zawsze śmierć | zawsze przeżycie | los: `survive_chance` |
| Łup | Krew ×1 | Dusze ×1 | śmierć: Krew ×1,15; przeżycie: Dusze ×1,15 (D60, P-022 – było ×2; `resolve.trial_mult`) |
| Łup dodatkowy | Trofeum: tier II 5%, III 10% | Ocalony: tier II 5%, III 10% | Trofeum (śmierć) / Ocalony (przeżycie): 30/40/60% |
| Kto przesuwa szansę | – | – | Spowiednik +10 pkt przeżycia, Kat +10 pkt śmierci (D16), Kwarc +10, Hazardzista w Chórze +5, Łaska (Lada) +20 przez 0:30, Łaska Prób +5, Łut Szczęścia +20 (następna), Zatwardziałość −20 (3 Próby), Szczególny −15, Grzech +20 |
| Zakres szansy | – | – | przycięta do **[5%, 95%]** |
| Druga waluta | tylko z Granatu/Opalu/Pact of Flesh | jw. | Granat: 25% drugiej |
| ~~Tag Grzech~~ (usunięty – Z09, D218) | Żelazna Panna: stała premia +7% (`loot_bonus_pct` 0,07) | Krzesło Igieł: +7% | Obroża: baza 43% (było 40 + 20 pkt przy 1/7) – ROBOCZE |
| Pomocnik pasujący | Kat | Spowiednik | Kat i Spowiednik |
| Postać | Rzeźnik −15% ceny / Pokutnik +15% | Pokutnik −15% / Rzeźnik +15% | – |

### 2.2 Katalog MVP – 12 Maszyn, seria B

| # | Maszyna (PL) | EN (na ekranie) | id | Rodzina | Tier | Gniazda | Czas pracy | Części | Koszt (budowa) | Tag | Efekt szczególny |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Klatka z Piaskiem | SAND CAGE | `sand_cage` | Wyrok | I | 1 | 6 s | – | 0:15 piasku | – | Piasek z klepsydry demona zasypuje ofiarę. Krew ×1 |
| 2 | Żelazna Panna | IRON MAIDEN | `iron_maiden` | Wyrok | II | 1 | 10 s | Złom 3 (ROBOCZE) | 75 Krwi + 15 Dusz | stała premia +7% (Z09; było Grzech: Pycha) | Krew +60% |
| 3 | Kwasowa Kadź | ACID VAT | `acid_vat` | Wyrok | II | 2 | 12 s | Złom 6 (ROBOCZE) | 125 Krwi + 25 Dusz | **Seria 2** | Krew ×2 (za każdą ofiarę) |
| 4 | Wielki Kołowrót | GREAT WHEEL | `great_wheel` | Wyrok | III | 4 | 15 s | Złom 10 (ROBOCZE) | 250 Krwi + 50 Dusz | **Seria 3** | **M5 (kamień §7 p. 6 – obowiązuje w kodzie):** w jednej grupie Serii 2. zabójstwo +20%, 3. +40% Krwi (`resolve.wheel_series_step` do sumy premii). Wcześniejszy opis „passa między cyklami” – nie wdrożony (ROBOCZE, KOLEJKA Q-102) |
| 5 | Szklana Ścieżka | GLASS WALK | `glass_walk` | Pokuta | I | 1 | 7 s | – | 0:20 piasku | – | Ofiara przechodzi po szkle i dzwoni. Dusze ×1 |
| 6 | Krzesło Igieł | NEEDLE CHAIR | `needle_chair` | Pokuta | II | 1 | 9 s | Złom 3 (ROBOCZE) | 75 Dusz + 15 Krwi | stała premia +7% (Z09; było Grzech: Rozpusta) | Dusze +60% |
| 7 | Klatka Wstydu | CAGE OF SHAME | `cage_of_shame` | Pokuta | II | 2 | 12 s | Złom 6 (ROBOCZE) | 125 Dusz + 25 Krwi | **Seria 2** | po cyklu Klepsydra 20% wolniej przez 10 s (nie kumuluje, odświeża) |
| 8 | Komora Oddechu | BREATH CHAMBER | `breath_chamber` | Pokuta | III | 4 | 16 s | Złom 10 (ROBOCZE) | 250 Dusz + 50 Krwi | **Seria 3** | każdy ocalony 10% na Ocalonego (zamiast standardowych 10% tier III – to samo; zielony gaz, antidotum) |
| 9 | Skrzynia Kluczy | KEY CHEST | `key_chest` | Próba | I | 1 | 5 s | – | 0:20 piasku | – | **Maszyna startowa.** 50% czysty los: pasuje jeden klucz |
| 10 | Obroża z Zegarem | CLOCK COLLAR | `clock_collar` | Próba | II | 1 | 8 s | Złom 3 (ROBOCZE) | 60 Krwi + 60 Dusz | – (Z09; było Grzech: Lenistwo) | **43%** przeżycia bazowo (ROBOCZE); zegar odlicza do wyniku |
| 11 | Słój Krwi | BLOOD JAR | `blood_jar` | Próba | II | 2 | 11 s | Złom 6 (ROBOCZE) | 60 Krwi + 60 Dusz | **Seria 2** | trzy wyniki: przeżycie 40% / śmierć 45% / **odbicie 15%**. **M5 (ROBOCZE, kamień §5):** odbicie = śmierć z normalną Krwią + −5 s piasku gracza (`resolve.jar_backfire_s`; P-034, D83 2026-11-04: 15 → 5) z progiem `curse_floor_s` (jak Onyks – D83, nie zabija); ceny budowy 90+90 (kamień §6); **łup ×1,5** (`loot_mult`, ROBOCZE – Q-108, D83: ryzyko za nagrodę wobec Obroży; Analityk – regresja M5) |
| 12 | Cewka Losu | COIL OF FATE | `coil_of_fate` | Próba | III | 4 | 14 s | Złom 10 (ROBOCZE) | 175 Krwi + 175 Dusz | **Seria 3** | z trzech ofiar: jedna zawsze ginie, jedna zawsze przeżywa, trzecia losowo 50%. **M5 (ROBOCZE, kamień §7 p. 8):** role wg kolejności wejścia; przy 2 ofiarach: pierwsza ginie, druga losowo; przy 1: losowo |

Uwagi do katalogu:
- Koszty tier II/III z Krew i Dusze 4.1 (75+15 / 125+25 / 250+50; Próba 60+60 / 175+175). Złom (jedyna część, D14): tier I **0** (tylko piasek), tier II 1 Gn. 3, tier II Seria 6, tier III 10 – liczby ROBOCZE. Maszyna płaci osobno od schematu – patrz 2.4 (D15).
- Mapowanie ze starych nazw (sekcja 3 DECYZJE.md): Zapadnia→Klatka z Piaskiem, Wahadło→Żelazna Panna, Prasa→Kwasowa Kadź, Gilotyna→Wielki Kołowrót; Waga→Skrzynia Kluczy, Klucz w Szkle→Obroża z Zegarem, Trzy Fiolki→Słój Krwi, Labirynt Luster→Cewka Losu; Dyby→Szklana Ścieżka, Piętno→Krzesło Igieł, Studnia→Klatka Wstydu, Brama→Komora Oddechu.
- Grzechów nie ma (Z09, D218 – decyzja autora 14.11.2026). Tag `sin` usunięty z `MachineDef.TAGS`; trzy dawne Maszyny z tagiem dostały stałą premię o tej samej wartości oczekiwanej (szansa trafienia 1/7).

### 2.3 Czas pracy i cykl (M11, M12)

Stany: `idle → occupied → active → cooldown → idle`.

| Krok | Czas | Co się dzieje |
| --- | --- | --- |
| `idle` | – | czeka; po 15 s bez ofiary płyta lekko pulsuje, dymek `PULL!` |
| `occupied` | ok. 0,5 s (ofiara wchodzi) | ofiara zdjęta z pierścienia, Seria: czeka na komplet? **Nie** – Seria rusza po pierwszym wsadzeniu z opóźnieniem `series_wait_s` = 12 s na dołożenie kolejnych (P-035; ROBOCZE), albo od razu po kliknięciu `START` nad Maszyną |
| `active` | `work_time` × mnożniki | animacja pracy, pasek cyklu nad Maszyną |
| wynik | 0 | `ResolveSystem` losuje (Próba), wypłaca łup, Trofeum/Ocalonego, +1 s za zabójstwo |
| `cooldown` | **1 s** | przerwa; Kołowrót liczy „bez przerwy”, jeśli następna grupa wejdzie w ≤ 1 s po końcu cooldown |

Mnożniki czasu pracy (mnożą się): Niewinny ×1,5; Szczególny ×2; w Serii czas = **najdłuższy** z grupy; Kwarc w Wyroku ×0,6; Szał (Lada) ×0,667 (50% szybciej) przez 0:30; Naoliwione Tryby ×0,833 (20%) 0:20; Ostrzałka (Wyroki) ×0,8 0:30; Tępe Ostrza (Kajdany, Wyroki) ×1,3; Zardzewiałe Tryby (Kajdany) – losowa Maszyna stoi 30 s co 3 min; Zacięcie (karta) – losowa pracująca Maszyna stoi 20 s; Pact of Hours cykle ×0,85; Zegarmistrz (postać): ręczne akcje 20% wolniej (D22; ROBOCZE: „ręczne akcje” = czas `occupied` dla Maszyn obsługiwanych ręcznie, bez pomocnika, oraz czas kliknięć gracza – nie `work_time`); Steady Hand (perk) – pomocnicy 10% szybciej (czas przyprowadzenia, nie pracy).

### 2.4 Koszt, schemat i budowa (M13, S4)

**Z25 (D226, 14.11.2026):** każda **kolejna Maszyna tego samego tieru** kosztuje × `machines.same_tier_growth` 1,3 za każdą stojącą Maszynę tego tieru (piasek, waluty, Złom – zaokr. do 1; Maszyna startowa liczy się do tieru I) – `MachineSystem.same_tier_mult(tier)` w `build_cost`; ROBOCZE: liczone stojące (rozbiórka obniża cenę następnej). Drzewko Maszyny bez zmian.

**Model MVP (D15):** schemat na Stole kreślarskim **tylko odblokowuje** Maszynę w zakładce `MACHINES`. **Każda sztuka** – także pierwsza – kosztuje **koszt budowy** z katalogu (wg tieru; bez piasku schematu i bez kryształu) przez zakładkę `MACHINES` w prawym panelu (`BUILD`). Zapis Schematów „po zapłacie Maszyna jest gotowa od razu” jest nieaktualny. Limit sztuk: ograniczony tylko Gniazdami i 15 miejscami. Maszyny serii B są **samoczynne** – pracują same po położeniu ofiary; osobą przy Maszynie jest gracz (kładzie ofiarę) albo pomocnik (D22).

| Tier | Schemat (Stół, odblokowanie) | Budowa każdej sztuki |
| --- | --- | --- |
| I | 15 waluty rodziny (Próba 10+10 – ROBOCZE zaokrąglenie 7,5→10) + 0:00 piasku (P-032; wcześniej 0:30; bez Złomu – D14, D14c) | 0:15 / 0:20 / 0:20 piasku, bez części (D14) |
| II (1 Gn.) | 50–60 rodziny + ~20% drugiej + 1:00 + Złom 3 | 75 + 15 + Złom 3 (ROBOCZE) |
| II (2 Gn., Seria) | jw. + **1 kryształ** + 1:30 | 125 + 25 + Złom 6 (ROBOCZE) |
| III | 150 + ~20% + 3:00 + Złom 4 + **2 kryształy** | 250 + 50 + Złom 10 (ROBOCZE) |

Kryształ na schemat: gracz wybiera dowolny posiadany (Kwarc wystarczy); zużyty przepada. Perk Quartz Seed daje Kwarc „tylko do Maszyn” (`crystal.bound_to_machine = true`).

Budowa (`ScreenBuildMachine`): bez pauzy (D237 – czas leci zawsze), lista Maszyn z odblokowanym schematem, cena, `MISSING n SCRAP`, `SLOTS 5/8` – przy braku Gniazd przycisk nieaktywny `NO SLOTS`. Po zakupie Maszyna staje na pierwszym wolnym miejscu siatki (rząd 1 od lewej). Clockwork Heart: +0:10 za każdą zbudowaną.

### 2.5 Gniazda (M4)

- `slots_total` start **4**; `slots_used = Σ machine.slot_size`. Bez twardego limitu; perk Fifth Slot → 5. Perk „ogólna pula” (dokupienie za piasek) – w Drzewku Maszyny (U1, D3).
- Rozmiar: tier I = 1; tier II bez Serii = 1; tier II Seria = 2; tier III = 4.
- HUD: `SLOTS 5 / 8` w siatce zasobów.
- **Klucz → +1 Gniazdo (D1):** przy użyciu Klucza gracz może wybrać `+1 SLOT` zamiast otwarcia pomieszczenia (`08` §2.3). Każdy taki Klucz to `slots_total += 1` do końca życia (źródło `key`). Klucz **może przekroczyć** limit Gniazd wynikający z perków (Fifth Slot, Drzewko Maszyny) – jedyną twardą granicą pozostaje **15 miejsc siatki** (2.6); przy 15 zajętych miejscach opcja `+1 SLOT` jest wyszarzona (`FLOOR FULL`). Reset do bazy przy następnym życiu.
- **Warsztat (D14b):** po otwarciu kluczem `build_sand_mult` 0.85 – koszt budowy **w piasku** −15% do końca życia (waluty i Złom bez zmian); składa się mnożąco z Palcami z Lombardu Ciała (×1,1 za palec, D249). Noga z Lombardu Ciała: `machine_cycle_mult` ×1,1 za nogę (cykl dłuższy).

### 2.6 Siatka posadzki (M1, W1)

- Kolumny co **160 px**, rzędy co **180 px**, 3 rzędy × 5 kolumn = **15 miejsc** (`floor_spots[15]`), pierwszy rząd pod ofiarami. Siatka niewidoczna.
- Maszyna: **v6 pixel art (D266)** – płótno 64×64, w Piwnicy ×2 (128×128), Nearest, podstawą na posadzce; animacja pracy `work` 8 kl.; Glass Walk nadal v5 96×96 (D263). **Od 19.11.2026 (D264, ROBOCZE):** przy `floor.one_cell_per_machine: true` (`data/balance.json`) każda Maszyna zajmuje **1 miejsce siatki** (5×3, równe rzędy), niezależnie od `slot_size`; `slot_size` (1/2/4) liczy się tylko do Gniazd (`Run.slots_used`). Dawne zachowanie (`false`): 2 Gniazda = 2 sąsiednie miejsca w rzędzie, 4 = kwadrat 2×2 (`FloorSystem.find_place`).
- Pas ok. 80 px nad dolnym paskiem wolny.
- W MVP Maszyna stoi tam, gdzie się pojawiła; bez przesuwania.

### 2.7 Pomocnik przy Maszynie (skrót, pełne w `07`)

Baza Próby 50/50. **Spowiednik +10 pkt przeżycia, Kat +10 pkt śmierci** (decyzja autora D16, zamiast ±15 z Maszyn v3); dodatkowo Kat +10 pkt na Trofeum (P6).

### 2.8 Rozbiórka (M5)

- Klik Maszyny → `DISMANTLE`. Tier II+: panel Wnętrze z ostrzeżeniem `CRYSTAL WILL BE DESTROYED`.
- Zwrot **50%** Złomu (zaokrąglone w dół, min 0; tier I nie ma części → zwrot 0; perk Careful Hands 75%), waluta i piasek przepadają, kryształ zniszczony, Gniazda zwolnione, miejsce siatki zwolnione, schemat zostaje.
- Nie można rozebrać Maszyny w stanie `active`/`occupied`.
- Karta Rozbiórka (Czarna): **najsłabsza** Maszyna tier II+ (najniższy tier, potem najtańsza; remis → najstarsza) rozebrana z **zerowym** zwrotem (D8e).

### 2.9 Seria

- Maszyna z Serią N przyjmuje do N ofiar; cykl liczy czas dla całej grupy (najdłuższy mnożnik).
- Start cyklu: automatycznie, gdy grupa pełna, **albo** po `machines.series_wait_s` = **12 s** od pierwszej ofiary (P-035, D83 2026-11-04: 8 → 12 – przy 8 s Klatka Wstydu ruszała pełna w 43% cykli, próg M5 §11 < 50%; ROBOCZE). Klik `START` – nie wdrożony w M5 (brak akcji; ROBOCZE). Odliczanie stoi w pauzie.
- Każda ofiara rozstrzygana osobno (Próba: osobny rzut, poza Cewką Losu), wyceniana osobno.

### 2.10 Stany Maszyny na ekranie i interakcje z ofiarą

- `idle` i wolna: jasna ramka po kliknięciu ofiary (Z09: bez `SIN MATCH`).
- Ofiara jednej waluty nad złą Maszyną: ramka `alarm` i `NOTHING HERE`.
- Rzadcy: tylko gracz ich kładzie; pomocnik nigdy.
- **Sterowanie ofiarą – oba sposoby zostają** (decyzja autora 02.11.2026, Q23 = A): klik ofiary → klik Maszyny **i** przeciąganie ofiary na Maszynę. Oba kończą się tą samą akcją `place_victim {victim, machine}` – logika nie rozróżnia sposobu (zero zmian w kodzie systemów; UI – Grafik).

---

## 3. Przypadki brzegowe i interakcje

- **Próba 5%/95% przycięcie:** Dwie Strony Monety wymusza dokładnie 50% (bez modyfikatorów); Ostatnia Próba wymusza śmierć; Głusi Grzesznicy (Ostatnie Kajdany) sufit 40%.
- **Onyks w Próbie** (dwa rzuty, lepszy dla gracza): „lepszy” = przeżycie, jeśli gracz oznaczył Maszynę `PREFER SPARE`, inaczej śmierć; **ROBOCZE: domyślnie przeżycie** (Ocalony + Dusze ×2). Do decyzji.
- **Onyks w Wyroku** 5% odbicie −10 s: zabójstwo się odbywa, łup wpada, dodatkowo −10 s.
- **Słój Krwi odbicie:** ofiara wraca na wolny pierścień? **Nie** – ofiara znika (demon ją zabiera), bez łupu, bez +1 s (nie było zabójstwa), −0:05 (`jar_backfire_s`, P-034; wcześniej −0:15). W Serii 2 każdy rzut osobno; dwa odbicia = −0:10.
- **Cewka Losu z 1 ofiarą:** 50%. Z 2: jedna ginie, jedna przeżywa – która, losowo. Kryształ Kwarc (+10) działa tylko na „trzecią” losową.
- **Komora Oddechu „10% na Ocalonego”:** to standardowy tier III Pokuty; Opal w Pokucie +15% → 25% łącznie (sumuje się).
- **Kołowrót passa Maszyny** jest niezależna od Passy Krwi (`02`): +20% za cykl bez przerwy, premia osobna (`machine_streak_bonus`) dodawana do sumy premii.
- **Maszyna zajęta a śmierć ofiary z karty (Krwawy Weksel: Pokuta stoi 0:45):** Pokuta w `active` kończy bieżący cykl, potem stoi; nowe ofiary nie wchodzą (`BLOCKED 0:32`).
- **Zacięcie (karta):** losowa Maszyna w `active` – timer stoi 20 s; jeśli żadna nie pracuje, losowa `idle` blokowana 20 s.
- **Rozbiórka Maszyny z pomocnikiem:** pomocnik wraca do puli `HELPERS` bez Maszyny (`UNASSIGNED`), klik Maszyny → `ASSIGN`.
- **Gniazda poniżej użycia** (np. Dłoń z Lombardu Ciała spowalnia pomocników, nie zabiera Gniazd – D249; Kajdany nie zabierają Gniazd) – nie występuje w MVP.
- **Naznaczony w Wyroku tier I:** +4 lata, **bez** Klepsydry Naznaczonego (tylko tier II+).
- **Maszyna startowa:** zawsze stoi na miejscu [0] siatki; jej schemat jest odblokowany (można budować kolejne sztuki za koszt budowy).
- **Zegarmistrz (postać):** nie ma osobnej „Maszyny Samoczynnej” – wszystkie Maszyny serii B są samoczynne, ale ktoś musi przy nich stać (D22). Zegarmistrz startuje z Maszyną startową **i Katem przy niej**; minus: utrzymanie Kata ×3 (D158 – dawne „ręczne akcje 20% wolniej” wycofane, D160). Maszyna startowa = Skrzynia Kluczy (ROBOCZE, patrz PYTANIA D22). Szczegóły `12`.

---

## 4. Na ekranie

- **Posadzka:** Maszyna 96×96 (×2) w rzucie 3/4, kryształ widoczny na bryle, pomocnik 64×96 obok. Nad Maszyną: pasek cyklu (`Meter sand`), łup po cyklu, dymek `PULL!` (idle > 15 s), `START` (Seria niepełna), `+1 TROPHY`, karta Ocalonego, `BLOCKED 0:20`, `SIN MATCH +50%`.
- **Klik Maszyny tier I:** dymek: rodzina, czas pracy, ostatni łup, `DISMANTLE`. Tier II+: panel **Wnętrze** (`MachineInterior`): slot kryształu (`EMPTY SLOT` / ikona kryształu z opisem efektu dla tej rodziny), pomocnik, statystyki, `DISMANTLE` z ostrzeżeniem.
- **Zakładka `MACHINES`** w prawym panelu: lista odblokowanych schematów (`MachineCard`: ikona, nazwa EN, rodzina, tier, Gniazda, czas, koszt, `BUILT 2`, `BUILD` / `NO SLOTS` / `MISSING 3 SCRAP`).
- **Ekran budowy** (`ScreenBuildMachine`): pauza, podgląd Maszyny, koszt w częściach i walutach, `PausedBadge`.
- Grafika: seria B z systemu designu (próby z ceną, zielony kwas/gaz/prąd), warianty `_reduced` dla krwi ograniczonej.

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasób | `MachineDef` (`id`, `name_key`, `family`: `verdict/penance/trial`, `tier` 1–3, `slot_size` 1/2/4, `work_time_s`, `cooldown_s` 1.0, `parts: Dictionary` {`scrap`}, `build_cost` {`blood`, `souls`, `sand`}, `schematic_cost` {…, `crystals`}, `crystal_slots` 0/1, `tags: Array[StringName]` [`series`, `sin`], `series_size` 1–3, `sin: StringName`, `survive_chance` (Próba), `backfire_chance`, `loot_mult`, `special: StringName` (`wheel_streak`, `cage_slow`, `coil_fixed`), `sprite_idle`, `sprite_work`, `is_start_candidate`) |
| Walidator | tier I ⇒ `crystal_slots == 0`; `series` ⇒ `slot_size ≥ 2`; `trial` ⇒ `survive_chance` w [0,1] |
| Stan instancji | `MachineInstance` (`def_id`, `spot_index`, `state`, `victims: Array`, `crystal: StringName`, `helper_id`, `timer_s`, `idle_since_s`, `wheel_streak`) |
| Systemy | `FloorSystem` (miejsca, Gniazda), `MachineSystem` (stany, timery, budowa, rozbiórka), `ResolveSystem` (`resolve(machine, victim) -> Outcome`) |
| Staty (nazwy z `data/stats.json`, Q-046) | `slots_start` (Fifth Slot +1; `Run.slots_total` = stat na start + Klucze `+1 SLOT` – D1), `build_sand_mult` (Warsztat 0.85 – D14b), `build_cost_sand_add_s` (M10), `machine_cycle_mult`, `machine_cycle_mult_verdict/penance/trial` (d. `work_time_mult_*`), `machine_cooldown_s`, `double_cycle_chance_pct` (M10), `trial_survive_add`, `trial_survive_cap` 0.95, minimum szansy `balance.json → resolve.trial_survive_min` 0.05 (bez statu; `trial_survive_floor` to inny stat – Kajdany M9), `trophy_chance_add`, `trophy_chance_cap` 0.9 (M3), `survivor_chance_add`, `survivor_chance_mult` (M3), `survivor_chance_cap` 0.9, `salvage_return_pct` 0.5 (d. `dismantle_refund_pct`; Careful Hands +0.25), `build_cost_mult_verdict/penance/trial` (d. `machine_cost_mult_*`) |
| Sygnały | `machine_built(instance_id, def_id, spot)`, `machine_dismantled(instance_id, refund)`, `machine_state_changed(instance_id, state)`, `victim_entered(instance_id, victim_id)`, `cycle_started(instance_id, victims)`, `cycle_finished(instance_id, outcomes)`, `victim_killed(victim_id, machine_id)`, `victim_spared(victim_id, machine_id)`, `trial_resolved(machine_id, victim_id, chance, survived)`, `backfire(machine_id, sand_lost)`, `machine_idle_long(instance_id)`, `crystal_socketed(instance_id, crystal)` |
| GameAPI | `decide({type:"build_machine", def_id})`, `decide({type:"dismantle", instance_id})`, `decide({type:"place_victim", victim_id, instance_id})`, `decide({type:"start_series", instance_id})`, `decide({type:"socket_crystal", instance_id, crystal})` |
| Dane | `data/machines/<id>.tres` ×12; `data/balance.json`: `floor_cols` 5, `floor_rows` 3, `grid_x` 160, `grid_y` 180, `idle_pulse_s` 15, `series_wait_s` 12 (P-035) |

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwsze życie, Maszyna startowa stoi | `tutorial_seen.first_machine` | „That chest? One key fits. Put someone in and let them guess.” / „Ta skrzynia? Pasuje jeden klucz. Wsadź kogoś i niech zgaduje.” |
| Pierwsza zbudowana Maszyna | `tutorial_seen.build` | „A new toy. It takes slots – you have four. Spend them wisely.” / „Nowa zabawka. Zajmuje Gniazda – masz cztery. Wydawaj mądrze.” |
| Pierwsza Maszyna z Serią | `tutorial_seen.series` | „This one feeds on crowds. Fill it, or press START and waste the room.” / „Ta karmi się tłumem. Napełnij ją albo wciśnij START i zmarnuj miejsce.” |
| Pierwszy `PULL!` (idle 15 s) | `tutorial_seen.idle` | „It's hungry. So am I.” / „Jest głodna. Ja też.” |
| Pierwsza rozbiórka | `tutorial_seen.dismantle` | „Half the scrap back. The crystal? Gone. I did warn you.” / „Połowa Złomu wraca. Kryształ? Przepadł. Ostrzegałem.” |

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `machine_buy_share[id]` u zestrojonego bota | < 5% (martwa) albo zawsze pierwszy zakup |
| `income_per_slot_per_min[id]` | tier II < tier I ×1,3 (nie opłaca się) |
| `payback_s[id]` – czas zwrotu kosztu | > 4 min (za drogo) lub < 40 s |
| `family_win_share` | > 60% |
| `trial_chance_ui_vs_code` | > 1% różnicy na 10 000 rzutów |
| `series_fill_rate` – średnie zapełnienie Serii | < 60% (Seria rusza pusta) |
| `backfire_death_share` – śmierci gracza przez odbicie | > 10% żyć hazardzisty |
| `idle_share` – % czasu Maszyn w idle | > 50% (za mało ofiar / za dużo Maszyn) |
| `slots_bottleneck_s` – czas z pełnymi Gniazdami i walutą na Maszynę | > 25% życia |

---

## 8. Poza MVP / odrzucone

- Legendarne Maszyny (M14): Zegar Demona, Lustro Grzechów, Paszcza Demona, Sąd Ostateczny, Wrota Czyśćca – po całej gałęzi, z celem i ofiarą, nigdy z oferty.
- Serce Demona (M15) – Maszyna działa sama.
- Przesuwanie Maszyn, Korytarz, widoczna siatka Gniazd – odrzucone.
- Wytrzymałość, naprawy, Mechanik – usunięte.
- Zakłady w Próbie, ekran Zabić czy ocalić, `BetOption`/`StakeStepper` – wycofane (M3, W4).
- Dyby (drugie miejsce przy Maszynie) – poza MVP (O9).
- Flaga `auto_pull` / „Szklana Ścieżka Samoczynna” – nieaktualne (D22, D22b).
- „Karta `KEY` nie daje Gniazda” – nieaktualne: Klucz daje pomieszczenie **albo** Gniazdo (D1).

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Nazwa, swobodne ustawienie, siatka 160/180, 15 miejsc | M1 |
| Trzy rodziny | M2 |
| Próby bez zakładów, ±10 pkt | M3, D16 |
| Gniazda jako liczba, start 4, rozmiary 1/2/4 | M4 |
| Bez wytrzymałości, rozbiórka 50% | M5 |
| Części: tylko Złom, tier I bez części | D14, D14c (zastępuje M6) |
| Klucz może dać +1 Gniazdo (ponad limit perków, nie ponad 15 miejsc) | D1 |
| Warsztat: koszt budowy w piasku −15% | D14b |
| Kryształy: slot tylko tier II–III | M7 |
| Katalog 12, seria B, nazwy | M9 |
| Tag Seria (M10); tag Grzech usunięty | M10, D218 |
| Czas pracy, mnożniki | M11 |
| Stany, idle 15 s, `PULL!` | M12 |
| Koszt wg tieru | M13 |
| Legendarne, Serce Demona poza MVP | M14, M15 |
| Schematy: cel → zakup, koszt, kryształ | S2, S4 |
| Perki a schematy | S5 |
| Postacie: ceny rodzin, Maszyny startowe | H2 |
| Perki/karty po usunięciu zakładów | D2 (poza MVP, `POZA_MVP.md` P1) |
| Schemat odblokowuje, każda sztuka płatna | D15 |
| Maszyny serii B samoczynne; Zegarmistrz z Katem | D22 |

---

## 11. Implementacja M5 (dopisuje Mechanik)

### 11.1 Reguły dla kodu
1. Budowa tylko z kupionym schematem (`MachineSystem.is_unlocked` → `SchematicSystem.is_bought`); każda sztuka płatna (D15). Koszt = `MachineDef.cost_*` × `build_cost_mult_<rodzina>` na walutach (do 5), piasek × `build_sand_mult`; Złom bez mnożnika. `can_build` – kolejność: `locked`, `no_slots`, `no_place`, `no_scrap`, `no_blood`, `no_souls`, `no_sand`.
2. Seria: `place_victim` dokłada ofiarę; `victims < series_size` → `occupied`, pierwsza ofiara ustawia `series_wait_left_ticks = s_to_ticks(series_wait_s)`; `MachineSystem.tick` w `occupied` odlicza (poza pauzą); komplet albo 0 → `_start_cycle` (`machine_cycle_started {series_size, filled, full, waited_s}`). Czas pracy = `work_time_s × max(work_time_mult ofiar) × staty × kryształ`.
3. Rozstrzyganie po kolei (kolejność wejścia), każda ofiara osobno: łup, Passa `on_kill` per zabójstwo, Trofeum/Ocalony per ofiara (strumień `loot`).
4. Reguły (`MachineDef.special_rule`, liczby `balance.json → resolve`): `wheel_streak` (+`wheel_series_step` × zabójstwa wcześniej w grupie do Σ premii), `cage_slow` (po cyklu `stat_mod sand_rate_mult mult cage_slow_mult` na `cage_slow_s`, źródło `machine:cage_of_shame` – odświeża, żeton `slow_sand`), `breath_survivor` (szansa Ocalonego = `breath_survivor_pts` + `survivor_chance_add`, × mult, cap), `coil_fixed` (role `ResolveSystem.COIL_ROLES`), `jar_backfire` (jeden `Rng.randf(trials)`: < p przeżycie, < p + b odbicie, b = min(`jar_backfire_pct`/100, 1 − p)).
5. ~~Grzech~~ (Z09, D218): zamiast niego `MachineDef.loot_bonus_pct` – stała premia do sumy premii Krwi i Dusz dla każdej ofiary (`victim_died/spared.machine_bonus_pct`, `machines[].loot_bonus_pct`).
6. Slot kryształu: `crystal_slots` (tier II+ = 1); tier I = 0 (`floor.debug_crystal_tier1` false; true tylko w buildzie debug – narzędzie).

### 11.2 Dane (M5)
`data/machines/*.tres` ×12 (tabela 2.2; id wg `SLOWNIK` – `great_wheel`, `cage_of_shame`, `coil_of_fate`; `art_id` wg taśm systemu designu: `machine_rack`, `machine_gibbet`, `machine_tesla_coil`), pola `rule_key`, `desc_args` (Q-095), `series_size`, `sin_id`, `loot_mult`, `special_rule`. Rozjazd: Słój 90+90 (kamień §6) vs 60+60 (tabela 2.2 – stara) – w danych 90+90.

### 11.3 Testy
`tests/unit/test_series.gd`, `test_special_rules.gd`, `test_build_costs_tier2.gd`; `tests/stats/test_blood_jar.gd` (10 000: 40/45/15 ± 1 pp), `test_coil_of_fate.gd` (10 000 grup: 0% / 100% / p ± 1 pp).

## 10. Implementacja M2 (dopisuje Mechanik)

Decyzja gracza: **którą Maszynę zbudować za piasek** (Krew teraz / Dusze później / los ×1,15 + Ocalony/Trofeum) i **do której Maszyny położyć którą ofiarę** (zła waluta = nic). Rutyna (praca, łup) bez pauzy; pauza tylko na ekranie Budowy.

### 10.1 Reguły dla kodu

1. Start życia (`Run.start_floor()` po `life_started`): `Run.scrap = stat scrap_start` (0), `Run.slots_total = stat slots_start` (4), `slots_used = 0`, posadzka pusta, Maszyna `balance.json → machines.start_machine` (`key_chest`; M11 – z postaci) budowana **za darmo** na miejscu 0 → `machine_built {free: true}`.
2. Budowa (`build_machine {machine}`): koszt = `cost_sand_s × build_sand_mult × build_cost_mult_<rodzina>` (piasek, `Hourglass.remove_sand(…, &"build")`), waluty `× build_cost_mult_<rodzina>` zaokrąglone do 5, Złom bez zmian. Warunki w kolejności: `locked` (M2: tylko tier I odblokowany; schematy – M5) → `no_slots` (`slots_used + slot_size > slots_total`) → `no_place` (`FloorSystem.find_place` puste) → `no_scrap` → `no_blood` → `no_souls` → `no_sand` (piasek < koszt; równy = wolno, piasek spada do 0 → `sand_out`). Miejsce: pierwsze wolne rząd po rzędzie od lewej. `Meta.machines_known` dostaje id przy pierwszej budowie.
3. Ofiara wchodzi (`place_victim`): `ChuteSystem.take` → wycena przeliczona (postęp życia) → `occupied` → od razu `active` (M2; Seria – M5) z `work_ticks = s_to_ticks(work_time_s × victim.work_time_mult × machine_cycle_mult × machine_cycle_mult_<rodzina>)`, min 1. Animacja wejścia (`machines.place_walk_s` = 1 s) jest tylko w UI – cykl liczy się od `decide`.
4. `tick()` (poza pauzą, Maszyny w kolejności budowy): `active` → `work_left − 1`; 0 → `ResolveSystem.resolve` → `machine_cycle_finished` → `cooldown` (`cooldown_s` z definicji, a gdy < 0 – stat `machine_cooldown_s` = 1 s) → 0 → `idle`. `idle` → `idle_ticks + 1`; przy `machines.idle_pulse_after_s` (15 s) jednorazowo `machine_idle_long` (puls). `PULL!` = `idle` i ofiary czekają przy pierścieniach (snapshot `pull`; od razu, nie po 15 s – AC M2).
5. Rozbiórka (`dismantle {machine}`): zabroniona w `occupied`/`active` (`busy`, ROBOCZE – Q-042); zwrot `floor(cost_scrap × salvage_return_pct)` (0,5; tier I → 0), miejsca i Gniazda zwolnione, kryształ przepada (M4).
6. Próba: `p = clamp((trial_base_survive + pomocnik 0 (M6) + kryształ 0 (M4) + trial_survive_add + ofiara.trial_points_add) / 100, 0,05, trial_survive_cap 0,95)`; rzut `Rng.roll(&"trials", p)`. Szansa w `place_victim.preview.p_survive` i w `machines[].p_survive` = ta sama liczba (F9).

### 10.2 Dane (M2)

`MachineDef` (`scripts/resources/machine_def.gd`): `id`, `name_key`, `desc_key`, `family`, `tier`, `slot_size`, `cost_sand_s`, `cost_blood`, `cost_souls`, `cost_scrap`, `cost_crystal_any`, `work_time_s`, `cooldown_s` (−1 = stat), `crystal_slots`, `tags`, `series_size`, `sin_id` (nie `sin` – nazwa funkcji wbudowanej), `trial_base_survive` (pkt), `trophy_chance` (pkt), `survivor_chance` (pkt), `loot_mult`, `special_rule`, `art_id`, `icon_id` (grafika po id z `data/assets.json`), `note`; `_validate()`: rodzina, `slot_size ∈ {1,2,4}`, tier I bez kryształu i Złomu, tagi, Seria ⇒ ≥ 2 Gniazda, Próba ma bazę. Pliki: `data/machines/key_chest.tres` (Próba, 0:20, 5 s, 50 / 30 / 30), `sand_cage.tres` (Wyrok, 0:15, 6 s), `glass_walk.tres` (Pokuta, 0:20, 7 s) – id wg `SLOWNIK.md` §2.1 (kamień M2 pisze `key_box`/`glass_path` – Q-042). `balance.json → floor`, `machines`; staty: `slots_start`, `machine_cycle_mult[_verdict|_penance|_trial]`, `machine_cooldown_s`, `salvage_return_pct`, `build_sand_mult`, `build_cost_mult_<rodzina>`, `trial_survive_add`, `trial_survive_cap`, `trophy_chance_add`, `survivor_chance_add`, `survivor_chance_cap`.

### 10.3 Testy

`tests/unit/test_floor_system.gd` (kształty 1/2/4, 15 miejsc, px), `test_machine_system.gd` (koszt piasku i Złomu, `no_slots`/`no_scrap`/`no_sand`, Maszyna startowa za darmo, cykl 120 + 20 ticków, kolejność stanów, pauza, zwrot 2 → 1 / 3 → 1 / tier I → 0, `busy`, `machine_idle_long` po 15 s + `pull`, Niewinny 5 s × 1,5 = 150 ticków, `machine_cycle_mult`, `open_build`/`close_screen` z pauzą), `test_resolve_system.gd` (Próba na `trials`, clamp 5–95, cap nie do ruszenia), `tests/stats/test_trial_odds.gd` (10 000 rzutów dla p ∈ {5, 30, 50, 70, 95} – ±1 pp od `preview.p_survive`).

## 12. Drzewko Maszyny – implementacja M10 (dopisuje Mechanik)

Kanon: U1, U2, D3 (29.10), D39, D145, D148, D149. Treść węzłów: `../perki/02_drzewko_maszyny.md` (Projektant perków – źródło generatora); tu reguły dla kodu. Kontrakt: `API.md` §2.5, §3 (M10), §4.8.

Decyzja gracza (D255, decyzja autora 15.11.2026): **czy wydać Krew albo Dusze teraz na premię do końca tego życia zamiast na Maszyny, Ladę i czas** (piasek tylko jako dopłata 0:15 / 0:45 przy NOTABLE / KEYSTONE) i której gałęzi; dawniej (do D255): czy wydać kawałek życia (piasek), i której gałęzi (Krew – SPRING/DRIVE, Dusze – HOOK/FLOOR). Zakup jest decyzją na ekranie z pauzą (`upgrade_tree`); bot kupuje bez ekranu tą samą akcją.

### 12.1 Reguły dla kodu

1. **Dane.** `MachineNodeDef` (`scripts/resources/machine_node_def.gd`), `data/upgrade_nodes/*.tres` = **64 węzły + `hub`** (D269), **generowane** `tools/data/gen_upgrade_nodes.py` z tabeli `perki/02` §4.3 (D39; ręczna edycja `.tres` = błąd przy następnej regeneracji). Id: `<gałąź>_<tor>_<k>` (`drive_tm_3`), `<gałąź>_keystone`, `hub`; jedyny NOTABLE – `spring_so_3`. `lane` 0–2 (keystone/hub −1), `ring` = k (0–4; keystone = 5), `kind` `hub|normal|notable|keystone`, `style` (UI), `currency`, `planned`, `rank` 1–5, `stat`/`op`/`value` (jednostki statu: mult 0,95 = −5%; `shown`/`unit` – liczba z tabeli dla UI), `extra` (dodatkowe mody), `effects`, `neighbors`, `pos`, `gear_size`, `icon_id`, `name_key` (`NODE_<ID>_NAME`). Mapa stary → nowy id: `perki/propozycja_2026-11-21_drzewko_w_runie.md` §4.
2. **Start życia** (`Run.start_floor` → `UpgradeTreeSystem.start_life`): `installed = [hub]`, mody `node:` zdjęte → `upgrade_tree_reset {installed: 1, nodes: 64}`. Nic nie przechodzi do następnego życia (U1); perki Drzewa Blizn nie zmieniają cen ani dostępności (MVP).
3. **Stan węzła** (`state(id)`): `installed` ∋ id → `installed`; żaden sąsiad nie jest zainstalowany → `locked`; inaczej `available`, gdy **piasek > cena** (ROBOCZE – zakup nie może zabić; budowa Maszyny dopuszcza „=”), w przeciwnym razie `poor`. Keystone: `upgrade_tree.keystone_requires` `any_lane_end` (v2, domyślnie) | `all_lane_ends` (A/B).
   **D255 (decyzja autora 15.11.2026 (D255+)):** „stać” = `Run.blood >= cost.blood`, `Run.souls >= cost.souls` i (przy dopłacie > 0) **piasek > dopłata**; powód `poor` w kolejności `need_blood` → `need_souls` → `need_sand`.
4. **Rury** (generator, nie tabela): wzdłuż toru k ↔ k+1; poprzecznie tor ↔ tor ± 1 przy k ∈ {0, 2, 4, 6} (`cross_every` 2); hub ↔ k = 0 wszystkich 12 torów; keystone ↔ k = len − 1 trzech torów. Sąsiedztwo obustronne (`DB.validate`).
5. **Cena** (`price(id)`, s piasku): `upgrade_tree.price_mode` `formula` (domyślnie) – `round(cost_base × cost_growth^k / cost_round) × cost_round` = 10, 15, 25, 40, 65, 105, 170; NOTABLE `notable_cost` 120; KEYSTONE `keystone_cost` 300 (D3, ROBOCZE). `node` – `MachineNodeDef.cost_sand_s`. Ceny nie drożeją z zakupem, premie nie rosną z czasem. `--override=upgrade_tree.cost_growth=1.4` zmienia ceny bez regeneracji (sweep Analityka). `price_mult_all` (Demon Pamięta, Lichwa) **nie** dotyczy drzewka (piasek-opłata – D111; `perki/02` §6 mówi inaczej → KOLEJKA).
   **D255 (domyślnie od 15.11.2026):** `price_mode` **`currency`** – `cost(id) = {blood, souls, sand_s}`: waluta gałęzi `upgrade_tree.currency_by_branch` (DRIVE, FLOOR → Krew; SPRING, HOOK → Dusze; 35 / 35 węzłów), pierścień k = `round(cost_<waluta>_base × cost_growth^k / cost_round) × cost_round` (Krew 20, 30, 50, 80, 130, 210, 335; Dusze 10, 20, 30, 50, 80, 125, 200), NOTABLE `notable_cost_<waluta>` 240 / 145 + `notable_sand_s` 15 s, KEYSTONE `keystone_cost_<waluta>` 600 / 360 + `keystone_sand_s` 45 s; razem ≈ 4 465 Krwi, 2 690 Dusz, 210 s. `formula` = dawna cena w piasku (A/B Analityka), `node` = pola `MachineNodeDef.cost_blood/cost_souls/cost_sand_s` (generator wpisuje wzór `currency`; `DB.validate` pilnuje zgodności, gdy tryb ≠ `node` i brak `--override`). Ceny nie drożeją z zakupem; perki, karty i Kajdany ich nie zmieniają (MVP). Bez dodatkowej bramki startu – 0 Krwi i 0 Dusz na starcie (cel pierwszego zakupu ≥ 45 s – Analityk). ROBOCZE.
6. **Zakup** (`buy_upgrade {node}` → `buy`): `Hourglass.remove_sand(cena, &"upgrade")` → `installed.append` → każdy mod przez `EffectSystem.apply_effect({type: upgrade_stat_mod, stat, op, value}, node:<id>)` → `ChuteSystem.sync_rings()` (RINGS od razu) → `upgrade_installed`. Bez ticku i bez losowania; zakup możliwy przy otwartym i zamkniętym ekranie.
   **D255:** najpierw `Run.spend(blood|souls, cena, &"upgrade")` (`currency_changed {source: upgrade}`), potem dopłata `Hourglass.remove_sand(sand_s, &"upgrade")` (tylko NOTABLE/KEYSTONE); `upgrade_installed` niesie `cost_blood`, `cost_souls`, `cost_sand_s`, `currency`, `price_mode`, `spent_blood`, `spent_souls` (`cost` = s piasku – dopłata).
7. **Premie w systemach** (czytane na żywo przez `EffectSystem.stat`; D269 – tory wg `perki/02` §4.3, węzły `planned` jeszcze nic nie zmieniają):
   | Tor / węzeł | Stat | Gdzie działa |
   | --- | --- | --- |
   | DRIVE `tm` (OLIWIARKA `drive_tm_0`, PRZECIĄŻENIE `drive_tm_3`/`_4`) | `machine_cycle_mult`, `machine_cycle_mult_<rodzina>` (min 0,25 – ROBOCZE) | `MachineSystem.work_ticks` – od następnego cyklu |
   | DRIVE `hp` (UCZEŃ, DZWONEK, WSPÓLNA MISA) | `hire_helper`, `helper_upkeep_mult_<klasa>` | `HelperSystem` – zatrudnienie, utrzymanie |
   | DRIVE `bs` (DŹWIGNIA, PIERWSZY ODLEW, NOWE STANOWISKO, ŻYŁA ZWROTU) | `build_cost_sand_add_s` (−30…0), `free_build_first`, `slots_start`, `salvage_currency_pct` | `MachineSystem.build_cost` (piasek = max(0, `cost_sand_s` × mnożniki + stat)), `dismantle` |
   | SPRING `bl` (OSTRZE, ZERWANE KOŁO, UKRADZIONA GODZINA) / `so` (MONETA, PRASA KRWI `spring_so_3`) | `blood_mult` / `souls_mult`, `cycle_double_every_n`, `double_cycle_sand_s`, `survivor_chance_add` | `ResolveSystem._blood/_souls`, `_double` (`cycle_doubled.forced`), `survivor_chance` |
   | SPRING `pr` (ODWAŻNIK, MARTWY CIĘŻAR) | `trial_survive_add`, `trial_death_souls_pct`, `trial_loot_mult` | `ResolveSystem` – Próba (cap `trial_survive_cap` bez zmian) |
   | HOOK `wv` (LAMPA-WABIK, ZEGAR WISIELCA) | `wave_interval_mult`, `periodic` + `summon_next_victim` | `ChuteSystem.interval_s` – od następnej fali |
   | HOOK `sz` (SZEROKA LAMPA) | `wave_extra_chance_pct` | `ChuteSystem.spawn_wave` |
   | HOOK `dr` (ZŁOTY ŁAŃCUCH, DZIESIĘCINA, ŁAŃCUCH OKUPU `hook_dr_3`) | `rare_pct_add`, `wave_lead_hardened`, `ransom_cap` + `wave_lead_contrite` | `ChuteSystem` (losowanie, czoło fali), `CounterSystem` (Okup) |
   | FLOOR `ch` (KOCIOŁ, ŁAWA, HYMN) | `alembic_time_mult`, `choir_slots_add`, `choir_join_sand_s` | `SurvivorSystem` – Alembik, Chór |
   | FLOOR `hk` (HAK RZEŹNICKI, DODATKOWY HAK, DOJRZAŁE HAKI) | `trophy_chance_add`, `hooks_add`, `hook_bonus_each` | `ResolveSystem.trophy_chance` (te same liczby w `preview` i `machines[]` – F9), Haki |
   | FLOOR `sc` | `salvage_scrap`, `scrapyard_rate_mult`, `build_sand_mult` (layer), `alembic_cauldrons_add` | `MachineSystem` (rozbiórka, budowa), Złomowisko, Alembik |
   | TYGIEL (`floor_keystone`) | `crystal_find_mult` (baza 1, add +1 = stopień) | `SurvivorSystem.alembic_weights`: każdy stopień przesuwa `survivors.crystal_find_shift_pts` (10) pkt z `souls_x3` po równo na `crystal_find_targets` (Kwarc, Granat); tylko tabela ze `souls_x3` (zwykli) |
   | KEYSTONE DRIVE / SPRING / HOOK (ZMIANA NOCNA, ŻELAZNE SZCZĘKI, ZATOR) | wg `perki/02` §4.3 (ZMIANA NOCNA i ZATOR `planned`) | – |
   Dawne tory sprzed D269 (`sp`, `hs`, `dc`, `bc`, `tt`, `rg`, `rc`, `tr`, `sv`, `at`, NIEWÓD `wave_size_every_nth`, `double_cycle_chance_pct`) nie istnieją; staty zostają w rejestrze jako dźwignie (`--override`, inne źródła).
8. **D145** (**D257, 15.11.2026:** żaden węzeł nie podnosi już limitu (dawny `hook_rc_3` → `hook_dr_3`, D269: sam `ransom_cap`) – efektywny cap zabójstw 15 s/min; liczby odpływu w tym punkcie są historyczne). Węzły mogą nieść `kill_bonus_cap_s_per_min` (0–30) i `ransom_cap` (0–0,40; P-069 A, D83 – było 0–0,30) – to nie twarde limity (D148); węzeł może nieść kilka statów (`extra`; ŁAŃCUCH OKUPU `hook_dr_3`: `ransom_cap` + `wave_lead_contrite`). `Hourglass.add_kill_sand` czyta limit przy każdym zabójstwie, `CounterSystem` przelicza Okup na `effect_added` (Q-185), a `counter.ransom_prices` ma **8 stopni** (25/50/100/200/400/800/1 200/1 600 Dusz – ROBOCZE; 8 × `ransom_step` 0,05 = 0,40), żeby limit 40% dało się kupić (test: liczba stopni = max `ransom_cap` / `ransom_step`). Przy maksimum obu: tempo 0,60 s/s − dochód 30 s / 60 s = **0,10 s/s odpływu netto** (test; było 0,20 przy −30%). Uwaga: `sand_rate_mult` (min 0,5) i `quiet_sand_pct` mogą zejść niżej – do pomiaru Analityka (P-069: stres `hourglass.rate`).

9. **Węzeł łączący (Z1, decyzja autora 14.11.2026 (feedback)).** Tor środkowy gałęzi (lane 1 – D269: `tm`, `so`, `sz`, `hk`) na pierścieniach poprzecznych 2, 4 (D269; było 2, 4, 6) wymaga **poprzednika w torze i węzłów tego pierścienia z obu torów bocznych** (`MachineNodeDef.requires_all`, np. `drive_tm_2` ← `drive_tm_1` + `drive_bs_2` + `drive_hp_2`); pierścienie 0–1 i 3 środka bez zmian. Rury poprzeczne jednokierunkowe bok → środek, koniec toru → KEYSTONE (`one_way_to`) – ze środka i z KEYSTONE nie wchodzi się w tor boczny. NOTABLE `spring_so_3` (pierścień 3, nie poprzeczny) wymaga tylko poprzednika (`spring_so_2`, który sam wymaga obu boków). `reachable(d)` = `requires_all.all(installed)` i `neighbors.any(installed, rura wchodzi)`; `upgrade_tree.join_rule` `any_neighbor` = dawna reguła (A/B). Struktura w `.tres` z generatora (`upgrade_tree.join_both_sides`, `join_lane`).
10. **Efekty węzła (Z2).** `MachineNodeDef.effects` – dowolne typy z katalogu (np. `hire_helper`, `counter_item_unlock`, `periodic` + `summon_next_victim`) wykonywane przy zakupie (`EffectSystem.apply_effect`, źródło `node:<id>`); węzeł może mieć same efekty. Generator: kolumna `effects` (JSON) w tabeli węzłów `perki/02`.
11. **Staty Maszyn z feedbacku 14.11 (ROBOCZE).** `free_build_first` – pierwsze N budów w życiu bez piasku (`build_cost.free_sand`); `cycle_double_every_n` – co n-ty cykl Maszyny podwójny bez rzutu (`cycle_doubled.forced`), `double_cycle_sand_s` – piasek za podwójny łup (limit zabójstw); `trial_death_souls_pct` – śmierć w Próbie daje ułamek wyceny Dusz (`trial_death_souls`); `salvage_scrap` – stały Złom za rozbiórkę, `salvage_currency_pct` – zwrot zapłaconej Krwi/Dusz (`machine_dismantled.refund_blood/souls`; `salvage_return_pct` dotyczy tylko Złomu); Hartowanie z Lady (`MachineInst.temper`, tempo × (1 + 0,08 × poziom), `08` §2.5).

12. **D269 (decyzja autora 21.11.2026, etap 1 – N12; propozycja `perki/propozycja_2026-11-21_drzewko_w_runie.md` §2, §6.1).** Zastępuje w pkt 1, 3–5 i 9 liczby 70 / 22-22-13-13 / 7 i 4 pierścienie / waluta gałęzi:
    - **Struktura:** 4 gałęzie × 5 pierścieni (k = 0…4) × 3 tory + KEYSTONE = **64** + hub. Id `<gałąź>_<tor>_<k>` / `<gałąź>_keystone`; tory (`upgrade_tree.lanes`, lane 0/1/2): DRIVE `bs`/`tm`/`hp`, HOOK `wv`/`sz`/`dr`, SPRING `bl`/`so`/`pr`, FLOOR `ch`/`hk`/`sc`. Rury poprzeczne przy k ∈ {0, 2, 4}; `requires_all` toru środkowego przy k = 2 i 4 (D241). Jedyny NOTABLE: `spring_so_3` (kind `notable`, bez `requires_all`).
    - **Waluta per węzeł:** `MachineNodeDef.currency` (`blood`/`souls`, kolumna `cur` tabeli) – `upgrade_tree.currency_by_branch` usunięte. Ceny (`price_mode currency`): pierścień k = `ring_cost_<waluta>[k]` (Krew 60/100/165/270/440, Dusze 35/60/100/165/265), NOTABLE `notable_cost_blood` 600 + 15 s, KEYSTONE `keystone_cost_blood` 1500 / `keystone_cost_souls` 900 + 45 s. Podział 34 Krew / 30 Dusz (DRIVE 11/5, HOOK 6/10, SPRING 8/8, FLOOR 9/7). ROBOCZE.
    - **`style`** (`flat` / `cond` / `flaw` / `notable` / `keystone`) – tylko dla UI (kształt płytki); logika go nie czyta poza `active`.
    - **Węzły planowane** (`planned: true` – [N] z §6.1): `_validate` przepuszcza staty spoza rejestru i typy `planned` z katalogu (`cond_stat_mod`, `alembic_progress_add_s`); węzeł kupowalny z typem nie-`implemented` = błąd. Stan: `locked`, gdy nieosiągalny; osiągalny → **`planned`** (akcja `buy_upgrade` na liście z `enabled: false`, `why_disabled: planned`, `decide` → `not_available`). **Nie blokuje toru:** w `reachable()` sąsiad i wymaganie `requires_all` planowane liczą się jak zainstalowane, gdy same są osiągalne (rekurencja z ochroną przed pętlą); w `flow` / `path_from_hub` są przelotowe. Zdjęcie flagi po wdrożeniu efektu (etap 2) = węzeł kupowalny bez zmiany struktury.
    - **`active` / `counter`** (`run.upgrades.nodes[]`, `node_json`): etap 1 – `active = zainstalowany`, `counter = -1`; etap 2 (N2) policzy warunki `cond_stat_mod` na tick i doda zdarzenie `node_condition_changed {node, active}`.
    - Generator: `tools/data/gen_upgrade_nodes.py` czyta tabelę z kolumnami `id, style, cur` z `perki/02` (Projektant), a do tego czasu szkielet `tests/fixtures/upgrade_nodes_skeleton.md` (treść z propozycji §3); wymaga kompletu 64 węzłów.

### 12.2 Brzegi

- Pauza: ekran `upgrade_tree` pauzuje piasek, Maszyny i fale; zakup w pauzie odejmuje piasek od razu (`sand_removed {source: upgrade}`).
- Piasek = cena → `poor` (`no_sand`) – zakup nie doprowadza do 0:00. D255: piasek ≤ dopłata NOTABLE/KEYSTONE → `need_sand`; brak Krwi/Dusz → `need_blood`/`need_souls` (Krew sprawdzana pierwsza). Na starcie życia (0 walut) każdy węzeł jest `poor` – pierwszy zakup po pierwszych ofiarach.
- D237: ekran drzewka nie pauzuje (zdanie o pauzie wyżej – historyczne).
- Pełne pierścienie: D204 – rynny nie ma, nowy pierścień czeka na falę. D220 (14.11) / D269: żaden węzeł nie dodaje pierścieni – ZŁOTY ŁAŃCUCH `hook_dr_0` `rare_pct_add`, DODATKOWY HAK `floor_hk_1` `hooks_add`; Maszyny nie dodają pierścieni (D207).
- Ten sam tick: `buy_upgrade` działa natychmiast (decyzja), skutki w systemach od następnego odczytu statu.
- Koniec życia: `life_settled` ma pola `upgrade*` (stan w chwili śmierci); następne życie – `upgrade_tree_reset`.
- `--override` skrajne: `cost_growth`, `keystone_requires`, `price_mode`; `DB.override_def("upgrade_nodes/<id>", "value", …)` zmienia premię w pamięci.
- Brak plików w `data/upgrade_nodes/` → drzewko puste (tylko akcja `open_upgrade_tree`), gra działa.
- D269: dwa sąsiednie węzły planowane (np. `drive_tm_1` → `drive_tm_2`) – drugi osiągalny, gdy pierwszy osiągalny i spełnione jego `requires_all`; planowany koniec toru otwiera KEYSTONE (`any_lane_end`); przy `all_lane_ends` planowany koniec liczy się tylko, gdy sam osiągalny. Bot nie kupuje planowanych (`legal()` filtruje `enabled`), ale lista `nodes` polityki z planowanym id nigdy się nie domknie (`path_whole`) – Analityk usuwa je z list.

### 12.3 Samouczek

`FIRST_UPGRADE_TREE` (`screen_opened {id: upgrade_tree}`), `FIRST_UPGRADE_INSTALLED` (`upgrade_installed`), `FIRST_KEYSTONE` (`upgrade_installed {kind: keystone}`) – `data/tutorial.json`, teksty `TUT_*`. Pulsowanie przycisku THE MACHINE do pierwszego otwarcia – UI (flaga `FIRST_UPGRADE_TREE`).

### 12.4 Co sprawdza Analityk (z dziennika)

| Metryka | Z czego | Alarm |
| --- | --- | --- |
| `upgrades_bought_per_life`, `sand_spent_on_upgrades_s` | `life_settled.upgrades_bought`, `upgrade_sand_spent_s`; `upgrade_installed.spent_s` | wydatek > 50% piasku życia |
| D255: `blood_spent_on_upgrades`, `souls_spent_on_upgrades`, udział w dochodzie | `life_settled.upgrade_blood_spent`, `upgrade_souls_spent`; `upgrade_installed.cost_blood/cost_souls/currency` | niewydana Krew/Dusze przy śmierci > 30% (D258) |
| D255: `time_to_first_notable_s`, pierwszy zakup ≥ 45 s | `upgrade_installed {kind: notable}.life_time_s`, `life_settled.upgrade_first_at_s` | pierwszy zakup < 45 s; NOTABLE poza 6–10 min per styl |
| `upgrade_share_by_node` / `_by_branch` | `upgrade_installed.id`, `branch`; `life_settled.upgrade_by_branch` | węzeł < 2% (martwy), > 90% pierwszych zakupów (obowiązkowy) |
| `first_upgrade_at_s` | `life_settled.upgrade_first_at_s`, `upgrade_installed.life_time_s` | – |
| `keystones_reached` | `upgrade_installed {kind: keystone}`, `life_settled.upgrade_keystones` | 0% po 20 życiach = za drogi |
| `totals_at_death` | `life_settled.upgrade_totals` | SPEED poniżej min 0,25 po złożeniu |
| `double_rate` | `cycle_doubled` / ofiary z łupem | ≠ `double_chance` ± 1 pp |
| `life_length_with_vs_without` | `upgrade_policy` {} vs domyślna (A/B) | drzewko skraca życie albo > 1,8× |

### 12.5 Testy

D255: `tests/unit/test_upgrade_tree_currency.gd` (tryb `currency` w danych, krzywe Krwi/Dusz, ceny per gałąź i rodzaj, pola `.tres` = wzór, podział 35/35 i 210 s dopłat, 0 walut na starcie → `need_blood`/`need_souls`, zakup Krwią bez piasku, dopłata NOTABLE i `need_sand`, kolejność powodów, dźwignie `formula`/`node`/`--override`, `_validate` jednej waluty). Stare testy struktury (`test_upgrade_tree_system.gd`) w trybie `formula`.

`tests/unit/test_upgrade_tree_system.gd` (hub, 70 + hub, ceny 10…170 / 120 / 300 i suma 4480, sąsiad odblokowuje, rury poprzeczne tylko k parzyste, keystone any/all, zakup przez `decide` + zdarzenie, sumy i `TOTAL`, reset po śmierci, podwójny zakup, `poor`, pauza ekranu + samouczek, perki Blizn bez wpływu, `path_from_hub`/`flow`, RINGS od razu, generator `--check` bez diffu, **D145**: limity na żywo i odpływ netto ≥ 0,2 s/s), `test_upgrade_stats.gd` (każda premia z AC 3), `tests/stats/test_cycle_double.gd` (10 000 rzutów przy 10% → 10 ± 0,6 pp; 3%), `tests/sim/test_m10_life.gd` (bot kupuje i resetuje, `pick_upgrade`, determinizm JSONL).
