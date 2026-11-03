# Drzewko Maszyny – ulepszenia na to życie (za piasek)

> Kanon: `../DECYZJE.md` 2.11 (U1–U2), **D3 (29.10)**. Źródło: `../zrodla/Drzewko_Maszyny_HD.md` (28.10, układ v2). **Zatwierdzone 29.10 (D3), liczby robocze:** 1) nazwy gałęzi DRIVE/SPRING/HOOK/FLOOR zostają; 2) statystyki zamienione wg propozycji §5 (RINGS, WAVES, TROPHY %, SURVIVOR %, ALEMBIC TIME −%, CRYSTAL FIND, HELPER SPEED zamiast QUEUE / QUEUE SPD / BLOOD CAP / PICKUP / STAINS / TO SAND); 3) proporcje 22/22/13/13 ok; 4) premie rosną **tylko z odległością od napędu**; 5) ceny **wykładnicze** – im dalej, tym o wiele drożej. Wartości liczbowe (premie, ceny) są robocze – kalibruje Analityk (M13). Treść węzłów przestaje być zaślepką: projektant perków wpisuje dane `draft` wg §2.2–§2.3.

---

## 1. Czym jest (U1)

| Cecha | Ustalenie |
| --- | --- |
| Nazwa ekranu | `ScreenUpgradeTree`, w grze „THE MACHINE”; zakładka/przycisk z Piwnicy, powrót `BACK TO THE CELLAR` |
| Waluta | **piasek** (sekundy Klepsydry), płatne od razu (`SAND · PAID AT ONCE`) |
| Trwałość | **na to życie**; po śmierci wszystko znika, bez zwrotu |
| Czas | ekran decyzji – piasek **stoi** (`Hourglass.push_pause("upgrade_tree")`); pasek u góry `TIME PAUSED · 4:12` |
| Treść | **tylko premie liczbowe** do istniejących mechanik, bez nowych zasad (polecenie autora v2); wartości rosną z odległością od napędu |
| Rozgraniczenie | Maszyna = jak Maszyny pracują; Schematy = jakie Maszyny wolno budować; Drzewo Blizn = start i mnożniki na zawsze |
| Właściciel treści | projektant perków; staty i efekty – mechanik; ekran – grafik |

Dlaczego piasek: gracz płaci kawałkiem życia za szybszy zwrot – to główny „inwestuj czy przeżyj” tej gry obok Czarnej Koperty i Kaplicy.

---

## 2. Układ v2 – 70 zębatek, 4 gałęzie (zatwierdzone D3)

- **Hub** (napęd-klepsydra) w środku; cztery gałęzie w krzyż: **DRIVE** (TEMPO, w prawo), **SPRING** (FORCE, w lewo), **HOOK** (VICTIMS, w górę), **FLOOR** (SPILLS, w dół).
- Każda gałąź = **3 tory** (lane 0/1/2), każdy tor = jedna statystyka; węzeł na pierścieniu `k` (odległość od huba).
- Długość: DRIVE i SPRING 7 pierścieni (k = 0…6), HOOK i FLOOR 4 (k = 0…3). Węzły: 3×7+1 = 22, 22, 3×4+1 = 13, 13 → **70**. Proporcje 22/22/13/13 – **zatwierdzone (D3)**.
- **Poprzeczne rury** między torami co drugi pierścień (k = 0, 2, 4, 6). Zębatkę można kupić, gdy **którykolwiek sąsiad** (po rurze) jest zainstalowany; pierwszy pierścień sąsiaduje z hubem.
- **NOTABLE**: tor środkowy, k = 3, tylko DRIVE i SPRING; ranga IV, cena **120** (ROBOCZE).
- **KEYSTONE**: koniec każdej gałęzi (k = len), połączony ze wszystkimi trzema torami ostatniego pierścienia; ranga V, cena **300** (ROBOCZE). Wymaga **dowolnego** węzła ostatniego pierścienia (wariant v1 „wymaga obu poprzedników” zastąpiony w v2 regułą sąsiada).
- Rangi: 7-węzłowe `[I, I, II, II, III, III, IV]`, 4-węzłowe `[I, II, III, IV]`; kolory ramek I `ash-light`, II `flesh-dark`, III `flesh`, IV `blood`, V `alarm`.
- Na starcie życia zainstalowane: **nic** (makieta pokazuje 5 kupionych tylko dla podglądu).

### 2.1 Ceny w piasku (s) – wykładnicze (D3, liczby ROBOCZE)

Wzór roboczy dla **wszystkich** gałęzi: `cost(k) = 10 × 1,6^k`, zaokrąglone do 5. Liniowe `10 + 5k` / `10 + 8k` z v2 **nie obowiązują** (D3: „im dalej, tym o wiele drożej”).

| Gałąź | k = 0 | 1 | 2 | 3 | 4 | 5 | 6 | NOTABLE | KEYSTONE |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| DRIVE, SPRING (7) | 10 | 15 | 25 | 40 | 65 | 105 | 170 | 120 | 300 |
| HOOK, FLOOR (4) | 10 | 15 | 25 | 40 | – | – | – | – | 300 |

Suma pełnej gałęzi 7-węzłowej: 3 tory × 430 − 40 (NOTABLE zastępuje k=3 środkowego toru) + 120 + 300 = **1670 s**; 4-węzłowej: 3 × 90 + 300 = **570 s**. Całe drzewko: 1670×2 + 570×2 = **4480 s (ok. 75 min piasku)** – przy życiu 10–15 min gracz kupuje pierwsze 2–3 pierścienie kilku torów; keystone to świadoma inwestycja z długiego życia. Cel: żaden gracz nie kupuje wszystkiego. Ceny **nie** drożeją z każdym zakupem (odległość już podnosi cenę wykładniczo); mnożnik 1,6 i zaokrąglenia kalibruje Analityk.

### 2.2 13 premii i tory (po zamianie – D3; wartości ROBOCZE)

Premie rosną **tylko z odległością od napędu** (k), nigdy z czasem życia (D3; postęp życia ×1,25 co 5 min to osobny mechanizm, K4).

| Kod | Nazwa EN | Opis | Jedn. | Ikona | Gałąź / tor | Wartości k = 0 … | Stat (rejestr `00_…` §4) | Skąd |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `hs` | HELPER SPEED | pomocnicy przyprowadzają ofiary szybciej | +% | bellows | DRIVE / 0 | +3, +3, +4, +4, +5, +5, +6 | `helper_speed_mult` | zamiast COOLDOWN (baza 1 s – nieodczuwalne) |
| `sp` | SPEED | czas pracy Maszyny | −% | oilcan | DRIVE / 1 | −2, −2, −3, −3, −4, −4, −5 | `machine_cycle_mult` | v2 |
| `dc` | DOUBLE | szansa, że cykl liczy się podwójnie | +pkt | crank | DRIVE / 2 | +1, +1, +1, +2, +2, +2, +3 | `double_cycle_chance_pct` (jedna ofiara, łup ×2) | v2 |
| `bc` | BUILD | piasek za budowę Maszyny | −s | lever | SPRING / 0 | −2, −2, −3, −3, −4, −4, −5 | `build_cost_sand_add_s` | v2 |
| `bl` | BLOOD | Krew za zabójstwo | +% | keenedge | SPRING / 1 | +2, +3, +3, +4, +4, +5, +6 | `blood_mult` | v2 |
| `tt` | TRIAL TIME | czas pracy tylko Prób | −% | weight | SPRING / 2 | −2, −2, −3, −3, −4, −4, −5 | `machine_cycle_mult_trial` | zamiast STRUGGLE (dublował SPEED) |
| `rg` | RINGS | pierścienie w ścianie | +szt. | chain | HOOK / 0 | +1, 0, +1, 0 (węzły „0” = HELPER SPEED +3, +4 `# ROBOCZE`) | `rings_add` | zamiast QUEUE |
| `wv` | WAVES | odstęp fal krótszy | −% | lurelamp | HOOK / 1 | −3, −4, −5, −6 | `wave_interval_mult` | zamiast QUEUE SPD |
| `so` | SOULS | Dusze za ofiarę | +% | aureola-moneta | HOOK / 2 | +2, +3, +4, +5 | `souls_mult` | v2 |
| `tr` | TROPHY % | szansa na Trofeum | +pkt | meathook | FLOOR / 0 | +2, +2, +3, +3 | `trophy_chance_add` | zamiast STAINS |
| `sv` | SURVIVOR % | szansa na Ocalonego | +pkt | aureola | FLOOR / 1 | +2, +2, +3, +3 | `survivor_chance_add` | zamiast PICKUP |
| `at` | ALEMBIC TIME | czas sączenia Alembiku | −% | kocioł | FLOOR / 2 | −5, −5, −10, −10 | `alembic_time_mult` | zamiast TO SAND |
| `cf` | CRYSTAL FIND | Alembik: 10 pkt z Dusze×3 na Kwarc/Granat | +stopień | tygiel | FLOOR / keystone | – | `crystal_find_mult` `# ROBOCZE` | zamiast BLOOD CAP |

Wypadły (kanon): STAINS, PICKUP, TO SAND (K6: brak zbierania plam, czas kupuje się na Ladzie), BLOOD CAP (F8: Krew bez limitu), QUEUE / QUEUE SPD (O1: Zsyp zamiast kolejki), COOLDOWN (M11: baza 1 s), STRUGGLE (M5: brak wytrzymałości). Równowaga (zasada 8): pod Krew – BLOOD, TROPHY, DOUBLE; pod Dusze – SOULS, SURVIVOR, ALEMBIC; neutralne – reszta.

### 2.3 NOTABLE i KEYSTONE (po zamianie – D3; wartości ROBOCZE)

| Gałąź | NOTABLE (k = 3, tor środkowy, 120 s) | KEYSTONE (k = len, 300 s) |
| --- | --- | --- |
| DRIVE | FLYWHEEL – SPEED −8% | **IRON HEART** – SPEED −15% |
| SPRING | COIL – BLOOD +10% | **IRON JAWS** – BLOOD +20% |
| HOOK | – | **DRAGNET** – co 5. fala spada podwójna (`wave_size_every_nth = 5` `# ROBOCZE`; zamiast QUEUE +3) |
| FLOOR | – | **CRUCIBLE** – CRYSTAL FIND +1 stopień (zamiast CISTERN / BLOOD CAP) |

Suma toru SPEED z NOTABLE i KEYSTONE: 2+2+3+(8)+4+4+5+15 = **−43%** czasu (`machine_cycle_mult` 0.57) – razem z Kwarcem w Wyroku (−40%) i Szałem (−50%, 0:30) wg wzoru 5.3 z `00_…`: 1 − 0.43 − 0.40 − 0.50 < 0 → **wymaga `min` 0.25 w rejestrze** (cykl nie krótszy niż 1/4). Analityk ma to sprawdzić.

### 2.4 Geometria (px rysunku, ×3 na ekranie)

Plansza 960×700 (×3 = 2880×2100), hub w (480, 350). Gałęzie poziome: `x = 480 ± (110 + 48·k)`, tory `y = 350 + (lane − 1)·56`. Pionowe: `y = 350 ± (90 + 56·k)`, tory `x = 480 + (lane − 1)·64`. Keystone na przedłużeniu toru środkowego, `k = len`. Zoom ×2/×3, przeciąganie, `CENTER`, minimapa (jak Drzewo Blizn).

---

## 3. Sterowanie i ekran (v1 + v2)

- Klik w zębatkę = wybór; `← →` zmiana zębatki w pierścieniu, `↑ ↓` zmiana pierścienia `# ROBOCZE`; **Enter** instaluje (odejmuje piasek, odblokowuje sąsiadów); **Esc** wraca do Piwnicy.
- Zębatka: nitowana płytka z okienkiem ikony 16×16; **ranga = kolor ramki**; stany `installed / available / locked / selected / key / key_locked`; obrót klatkami (ćwierć zęba na klatkę, 4 klatki) tylko dla `installed`.
- Rury: kołnierze przy płytkach, nit na zagięciu; w kupionych płyną ziarna piasku **od huba na zewnątrz** (BFS). Przy „ogranicz ruch” ziarna stoją.
- Napisy: pod zębatką nazwa, przy `available` cena; cena `alarm`, gdy piasku brakuje.
- **Panel boczny**: podgląd węzła ×2, efekt jednym zdaniem, wymagania (sąsiedzi) z odhaczeniem, cena `SAND · PAID AT ONCE`, wiersz `TOTAL · SPEED +4% → +7%` (suma przed → po zakupie), niżej lista sum wszystkich premii w tym życiu (13 wierszy, zero ukryte).
- Pasek u góry (96 px): demon ×3 w ramce `scab`, `THE MACHINE`, podtytuł „Bonuses for this life – bigger the further from the drive.”, `TIME PAUSED · m:ss`, plakietki `5 / 70 COGS` i aktualnie wybranej Maszyny (jeśli ekran otwarto z Maszyny).
- Liczby zawsze przed zakupem (F9); brak zakupu losowego.

---

## 4. Dane

### 4.1 `MachineNodeDef` (`data/upgrade_nodes/<id>.tres`)

```gdscript
class_name MachineNodeDef extends Resource
@export var id: StringName            # "drive_sp_3", "drive_notable", "hook_keystone"
@export var branch: StringName        # drive | spring | hook | floor   (nazwy zatwierdzone, D3)
@export var lane: int                 # 0..2; -1 dla keystone
@export var ring: int                 # k; len dla keystone
@export var kind: StringName          # cog | notable | keystone
@export var rank: int                 # 1..5 (kolor ramki)
@export var name_key: String          # NODE_DRIVE_SP_3_NAME (EN "OIL CAN III")
@export var stat: StringName          # stat z rejestru, np. machine_cycle_mult
@export var op: StringName            # add | mult | pct  (pct = odchylenie w % zamieniane na mult)
@export var value: float              # np. -3 dla "−3%"
@export var cost_sand_s: int          # 10..300 (10 × 1,6^k zaokr. do 5; NOTABLE 120, KEYSTONE 300)
@export var neighbors: Array[StringName]  # wyliczane z (branch, lane, ring) w edytorze, zapisane dla symulatora
@export var icon_id: StringName       # icon_cog_<name> (data/assets.json)
@export var status: StringName        # placeholder | draft | ready
@export var note: String              # źródło, # ROBOCZE
```

Węzły dostają `status = draft` z danymi z §2.2–§2.3 (D3); `placeholder` (`stat = &""`, kupuje się za cenę i nic nie zmienia) zostaje tylko jako stan przejściowy dla węzłów, których projektant perków jeszcze nie wpisał.

### 4.2 Stan w życiu

- `LifeState.machine_nodes_owned: Array[StringName]` – czyszczone na `life_started` (reset po śmierci, bez zwrotu, bez przeniesienia do następnego życia – żaden perk Drzewa Blizn tego nie zmienia w MVP).
- `UpgradeTreeSystem.can_buy(id)`: `not owned and sand >= cost and (ring == 0 or neighbors.any(owned))`.
- `buy(id)`: `Hourglass.spend(cost)`, `owned.append(id)`, `StatBook.apply(stat, op, value, source="node:"+id)`, sygnał `machine_node_bought(id, cost)`.
- Sumy w panelu liczone z `StatBook.breakdown(stat)` (ten sam wzór, co tooltipy – F9).
- Zapis gry w trakcie życia: `owned` w `user://life.json`.

---

## 5. Przeprojektowanie – zatwierdzone 29.10 (D3), liczby robocze

Stan kanonu, który unieważnił część v2: Zsyp zamiast kolejki (O1–O2), Krew bez limitu (F8), brak zbierania plam i klikania Krwi (K6), brak wytrzymałości (M5), czas kupowany na Ladzie (C6). Autor zatwierdził propozycję projektanta perków (D3); wynik jest już wpisany w §2.1–§2.3. Poniżej uzasadnienia i to, co zostało robocze.

### 5.1 Przemapowania 1:1 (zatwierdzone)

| Było | Jest | Stat | Uwaga |
| --- | --- | --- | --- |
| QUEUE +1 ×4 | **RINGS** | `rings_add` | Z Longer Queue i Tłumem IV: 4+1+4+2 = 11 pierścieni – ściana ma miejsce na ok. 9 (pytanie do grafika); dlatego tor RINGS **+1, 0, +1, 0** (razem +2), węzły „0” = HELPER SPEED `# ROBOCZE` |
| QUEUE SPD | **WAVES** | `wave_interval_mult` | mnoży się z Tłum/Sito; razem z Open Door i Pact of Flesh ≥ 7,5 s |
| DRAGNET QUEUE +3 | **DRAGNET** – co 5. fala podwójna | `wave_size_every_nth` `# ROBOCZE` | zostaje w klimacie „sieć” |
| STRUGGLE | **TRIAL TIME** | `machine_cycle_mult_trial` | Próby mają najdłuższe cykle; nie dubluje SPEED całkowicie |
| COOLDOWN | **HELPER SPEED** | `helper_speed_mult` | baza cooldownu 1 s (M11) → −5% = 0,05 s, nieodczuwalne; HELPER SPEED wymieniony w D3 |
| STAINS / PICKUP / TO SAND | **TROPHY % / SURVIVOR % / ALEMBIC TIME** (FLOOR → „zbiory”) | `trophy_chance_add`, `survivor_chance_add`, `alembic_time_mult` | to, co zostaje po ofierze |
| BLOOD CAP (CISTERN) | **CRYSTAL FIND** (CRUCIBLE) | `crystal_find_mult` `# ROBOCZE` | Alembik: 10 pkt z Dusze×3 na Kwarc/Granat |

### 5.2 Rozstrzygnięcia D3

- Nazwy gałęzi DRIVE / SPRING / HOOK / FLOOR **zostają** (nazwa tematyczna FLOOR = „HARVEST” tylko w opisie, nie w UI).
- Premie rosną **tylko z odległością od napędu**, nie z czasem życia (postęp życia ×1,25 co 5 min to osobny mechanizm, K4).
- Ceny **wykładnicze** (`10 × 1,6^k`, §2.1), **nie** drożeją dodatkowo z każdym zakupem.
- Proporcje 22/22/13/13 zostają.
- Drzewko dostępne od 1. życia; samouczek (T1) wspomina o nim dopiero przy pierwszym `sand ≥ 2:00` po 3. minucie (bez zmian).

### 5.3 Co zostało robocze (do Analityka / projektanta perków)

- Wszystkie wartości premii per k i ceny (mnożnik 1,6, NOTABLE 120, KEYSTONE 300) – kalibracja w M13.
- Węzły „0” toru RINGS jako HELPER SPEED; `wave_size_every_nth` (DRAGNET); `crystal_find_mult` (CRUCIBLE) – definicje efektów do dopisania w katalogu `00_…` §5 przez mechanika.
- Ikony nowych statów (aureola, kocioł, tygiel, aureola-moneta) – grafik.

## 6. Reset po śmierci i interakcje

- `life_settled` → `machine_nodes_owned.clear()`, `StatBook.clear_source_prefix("node:")`. Nic nie przechodzi do Blizn (brak zwrotu, brak premii za wydany piasek) – inaczej drzewko stałoby się drugą metą.
- Perki Drzewa Blizn **nie** obniżają cen drzewka w MVP (kandydat na przyszłość: „Oiled Drive” −10% cen węzłów).
- Kajdany „Lichwa” (`all_prices_mult` 1.25) i karta Demon Pamięta **podnoszą** ceny węzłów (to też „wszystkie ceny”).
- Kara Kaplicy „Palec” (`build_cost_sand_mult` 1.25) dotyczy budowy Maszyn, **nie** zębatek.
- Wzmocnienia na czas (Naoliwione Tryby, Szał) dodają się do SPEED wg wzoru 5.3 z `00_…`; EffectChip pokazuje tylko czasowe, suma stała jest w panelu drzewka i w tooltipie Maszyny.

---

## 7. Co sprawdza Analityk

- **Zwrot z węzła**: dla bota „kup, gdy piasek > 2:00 i zwrot < 3 min” każdy węzeł k=0 zwraca się w ≤ 3 min życia, keystone w ≤ 8 min; węzeł, który nigdy się nie zwraca, to błąd wartości albo ceny.
- **Udział wydatków**: piasek wydany na drzewko w udanym życiu 20–35% całego wydanego piasku (reszta: budowa, Koperty, rekrutacja, Czarna). Powyżej 50% → drzewko wypiera Maszyny.
- **Złożenia**: SPEED −43% + Kwarc + Szał nie schodzi poniżej `min` 0.25; RINGS po złożeniu ≤ 9; WAVES ≥ 7,5 s; TROPHY % + Kat + tier III Próby (60%) ≤ `trophy_chance_cap` (propozycja 0.9). Ceny wykładnicze: keystone (300 s) kupowany w < 10% żyć bota = OK, w 0% po 20 życiach = za drogi.
- **Żaden tor nie jest martwy**: każdy z 13 statów kupowany przez ≥ 1 z 3 botów stylu (krwawy / duszny / 50/50) w ≥ 30% żyć.
- Węzły `draft` są symulowane normalnie; dopóki jakiś węzeł ma `status = placeholder`, symulator go pomija i loguje `WARN tree_placeholder`.
