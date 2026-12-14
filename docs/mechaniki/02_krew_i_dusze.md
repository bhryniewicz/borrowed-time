# 02 · Krew i Dusze

**Stan na:** 14.11.2026 (Z09 – grzech usunięty, D218) / 02.11.2026 · **Kamień:** M2 (zaimplementowane: łup Maszyn, zła waluta, Passa, postęp życia, Waga/nastrój, Chór-zaślepka; Haki/Kat/Granat/karty – M4–M8) · **Kanon:** `../DECYZJE.md` F8, F9, O3, O4, O5, K1–K6, Z1, Z6, Z7, M13, P6, W3, D14, D14c
**Źródła:** Krew i Dusze v3 + ofiary jednej waluty (27–28.10) §1–§4, §6, §8; Kolejka v3 §2, §5–§7, §9; Maszyny v3 §4, §6; Lata v3 5.4; Schematy §4; Koperty v2 §3; Piwnica v4 §7.
**Liczby robocze**, wielokrotności 5, w `data/balance.json`, `data/victims/weights.tres`, `data/counter/*.tres`.

---

## 1. Idea w jednym akapicie

W życiu są dwie waluty: **Krew** (`blood`) – „teraz”, z zabijania (Wyrok, przegrana Próba), ma snowball (**Passa**) i kupuje szybkie rzeczy; **Dusze** (`souls`) – „później”, z ocalania (Pokuta, wygrana Próba), rosną liniowo (Chór) i kupują rzeczy trwałe. Każdy Potępiony ma dwie liczby (Krew za śmierć / Dusze za ocalenie) zależne od **Ciężaru grzechu** (6 Ciężarów); dwa Ciężary dają tylko jedną walutę i w złej Maszynie dają **nic**. Obie waluty są bez limitu, nic nie krzepnie, nie ma klikania Krwi – łup wpada sam. Każdy run potrzebuje obu (tier II+ kosztuje ok. 20% w drugiej walucie), różni się proporcją; **Waga** pokazuje tylko, jak demon widzi run (krwawy / 50/50 / duszny), i niczego nie zmienia.

---

## 2. Zasady szczegółowe

### 2.1 Wycena ofiary – 6 Ciężarów + rzadcy

| Ciężar | W kodzie | Udział (Sito 0) | Krew za śmierć | Dusze za ocalenie | Uwagi |
| --- | --- | --- | --- | --- | --- |
| Skruszony | `contrite` | 10% | **0** | **20** | tylko Dusze |
| Lekki | `light` | 20% | 5 | 15 | |
| Średni | `medium` | 32% | 10 | 10 | |
| Ciężki | `heavy` | 25% | 15 | 5 | |
| Zatwardziały | `hardened` | 10% | **20** | **0** | tylko Krew |
| Niewinny | `innocent` | 3% | 60 | 60 | rzadki; po wygranej Próbie **zawsze** Ocalony; czas pracy ×1,5 |
| Szczególny (5) | `special_*` | w puli rzadkich 5% łącznie z Niewinnym (O1) | 30 | 30 | Próba −15 pkt; czas pracy ×2; nie do rekrutacji |

- Średnio ok. **12 Krwi / 11 Dusz** na ofiarę.
- **Udziały przy Sicie:** Sito przesuwa Lekkich 30→50% i rzadkich 5→18%; dokładne tabele w `05_ofiary_i_zsyp.md`. Implementacja: wagi `weights[weight_class]` w `.tres`, Sito podmienia tabelę poziomem.
- **Grzech** – usunięty (Z09, D206/D218, 14.11.2026); Ciężar zostaje wewnętrznie (wycena), UI pokazuje tylko Krew i Dusze.
- Wycena widoczna nad ofiarą (plakietka). Ofiara jednej waluty: `20 · ⊘` (przekreślona druga ikona, kolor `flesh-dark`).

### 2.2 Ofiary jednej waluty w złej Maszynie – „nic”

| Ofiara | Wyrok | Pokuta | Próba: śmierć | Próba: przeżycie |
| --- | --- | --- | --- | --- |
| Zatwardziały | 20 Krwi | **nic** | 40 Krwi | **nic** |
| Skruszony | **nic** | 20 Dusz | **nic** | 40 Dusz |

„Nic” = zero waluty, **bez Trofeum, bez Ocalonego**, bez postępu celu schematu? – **ROBOCZE: cel schematu („przetwórz N ofiar rodziną”) liczy się**, bo cykl Maszyny się odbył (zgłoszone w KOLEJKA). Cykl mija normalnie. **+1 s za zabójstwo zostaje** (zasada zabójstwa, nie łupu). Passa: **zabójstwo bez Krwi nie zmienia Passy** – nie podnosi stopnia, nie resetuje jej i nie odświeża okna (decyzja autora 02.11.2026, Q20 = B). Nad Maszyną szare `+0` z przekreśloną ikoną.

### 2.3 Ile bierze Maszyna (K1)

| Rodzina | Ofiara ginie | Ofiara przeżywa |
| --- | --- | --- |
| Wyrok | 100% Krwi · Trofeum: tier II 5%, III 10% | – |
| Pokuta | – | 100% Dusz · Ocalony: tier II 5%, III 10% |
| Próba | **×1,15 Krwi** (D60, D66; było ×2 – K1) · Trofeum: 30 / 40 / 60% (I/II/III) | **×1,15 Dusz** · Ocalony: 30 / 40 / 60% |

Kolejność liczenia łupu (`LootCalc.compute`; w `Stats` add sumują się, mult mnożą):

```
base = victim.blood (lub souls)                       # z Ciężaru, już po mnożniku Zsypu i postępie życia (zapisane w VictimInstance)
× family_mult        (Próba 1,15 – D60/P-022, stat trial_loot_mult; Wyrok/Pokuta 1,0)
× machine_mult       (Żelazna Panna 1,6; Kwasowa Kadź 2,0; Krzesło Igieł 1,6; Kołowrót 1 + 0,2·passa_maszyny)
× (1 + Σ premii procentowych)                         # JEDNA suma: premia Maszyny (loot_bonus_pct, np. 0,07) + garnet 0,5 + hooks 0,05·n + executioner 0,15
                                                      #   + butcher_hook 0,5 + full_hands 0,25 + veil 0,10 + richer_damned 0,2
                                                      #   + streak 0,05·stopień (tylko Krew) − dry_veins 0,25 …
→ zaokrąglenie do najbliższej wielokrotności 5, połówki w górę (round_nearest_5; decyzja autora 02.11.2026, Q19 = A)
```

**ROBOCZE (zgłoszone):** Passa wchodzi do **tej samej sumy** co Haki, Kat i Granat (Kolejka §7: „Premia sumuje się z innymi premiami procentowymi do Krwi (Passa, Kat, Granat)”), więc max Passy +100% i 5 Haków +25% dają razem ×2,25, nie ×2,5. Mnożnik Zsypu (Tłum × Sito) i postęp życia (1,25^⌊life_time_s/300⌋) są wliczone w `base` już przy spadnięciu ofiary, żeby plakietka pokazywała dokładnie to, co wypłaci Maszyna (F9). Symulator sprawdzi.

### 2.4 Passa (`streak`, tylko Krew)

| Parametr | Wartość |
| --- | --- |
| Okno | zabójstwo w ciągu **8 s** (D61, D66; było 4 s – K2) od poprzedniego (dowolna Maszyna w Piwnicy) → +1 stopień |
| Stopień | **+5% Krwi** |
| Max | **20 stopni = +100%** |
| Wygaśnięcie | 8 s bez zabójstwa → 0 (Ucho z Lombardu Ciała, D249: `streak_window_s` mult 0,8 za ucho → 6,4 / 4,8 s; ROBOCZE) |
| Zła waluta | zabójstwo bez Krwi (Skruszony w Wyroku / przegranej Próbie, `+0` ⊘) **nie zmienia Passy** – ani nie podnosi, ani nie resetuje, ani nie odświeża okna (decyzja autora 02.11.2026) |
| Gorąca Passa (karta) | przez 0:30 nie wygasa, dalej rośnie |
| Krzepnięcie (karta/klauzula) | natychmiast 0 |
| Krwawa Godzina | Passa na max (20) nieprzerwanie przez 30 s → **+1 rok**, raz na 3 min |

Dusze **nie mają** mnożnika (K2): skalują się liczbą Maszyn Pokuty i Ocalonych w Chórze.

### 2.5 Postęp życia (K4)

Wycena **wszystkich** ofiar ×1,25 co 5 minut `life_time_s` (bez pauz), równo dla obu walut: 0–5 min ×1,0; 5–10 ×1,25; 10–15 ×1,5625; 15–20 ×1,95; 20–25 ×2,44; 25–30 ×3,05; 30+ dalej geometrycznie (bez sufitu w MVP – do balansu). Pokazywane na plakietkach ofiar (wycena już przeliczona) i w tooltipie Zsypu `VALUE ×1.56`.

### 2.6 Źródła poza Maszynami

| Źródło | Krew | Dusze |
| --- | --- | --- |
| Chór | – | +5 / 20 s za zwykłego, +15 / 20 s za Niewinnego |
| Alembik | – | Dusze ×3 wyceny Ocalonego (45% u zwykłego) |
| Lichwiarz w Chórze | – | 5% posiadanych Dusz / min, max 25 |
| Trofeum Sakiewka (Lichwiarz zabity) | 100 (po spaleniu) | – |
| Karty | Krwawy Zastrzyk +40, Krwawy Weksel +120 | Dziesięcina +60 |
| Granat w Próbie | śmierć daje też Dusze (25% wyceny drugiej waluty) | przeżycie daje też Krew (25%) |
| Opal w Wyroku | – | +1 Dusza za każde zabójstwo |
| Pact of Flesh | +5 Krwi za ocalenie | +5 Dusz za zabójstwo (D20) |

### 2.7 Ceny – tabela zbiorcza (robocza)

| Zakup | Krew | Dusze | Piasek | Części / inne | Plik |
| --- | --- | --- | --- | --- | --- |
| Maszyna tier I: Wyrok / Pokuta / Próba | – | – | 0:15 / 0:20 / 0:20 | – (tier I bez części, D14) | `03` |
| Wyrok tier II (1 Gn.) Żelazna Panna | 75 | 15 | – | Złom 3 (ROBOCZE) | `03` |
| Wyrok tier II (2 Gn.) Kwasowa Kadź | 125 | 25 | – | Złom 6 (ROBOCZE) | `03` |
| Wyrok tier III Wielki Kołowrót | 250 | 50 | – | Złom 10 (ROBOCZE) | `03` |
| Pokuta tier II (1 Gn.) Krzesło Igieł | 15 | 75 | – | Złom 3 (ROBOCZE) | `03` |
| Pokuta tier II (2 Gn.) Klatka Wstydu | 25 | 125 | – | Złom 6 (ROBOCZE) | `03` |
| Pokuta tier III Komora Oddechu | 50 | 250 | – | Złom 10 (ROBOCZE) | `03` |
| Próba tier II Obroża z Zegarem | 60 | 60 | – | Złom 3 (ROBOCZE) | `03` |
| Próba tier II (2 Gn.) Słój Krwi | 60 | 60 | – | Złom 6 (ROBOCZE) | `03` |
| Próba tier III Cewka Losu | 175 | 175 | – | Złom 10 (ROBOCZE) | `03` |
| Schemat tier I / II / III (waluta rodziny) | 15 / 50–60 / 150 (+20% drugiej) | | 0:30 / 1:00–1:30 / 3:00 | Złom –/3/4 (tier I bez Złomu – D14, D14c; liczby 3/4 ROBOCZE); kryształ 1 (II Seria) / 2 (III) | `09` |
| Tłum 1–4 | 40 / 80 / 160 / 320 | – | – | – | `05` |
| Sito 1–4 | – | 50 / 100 / 200 / 400 | – | – | `05` |
| Hak 3 / 4 / 5 | 50 / 100 / 150 | – | – | – | `08` |
| Miejsce Chóru 4–7 | – | 50 / 100 / 150 / 200 | – | – | `06` |
| Kocioł 2 / 3 | – | 150 / 300 | – | – | `06` |
| Złomowisko `BUILD` | 60 | 15 | – | – | `08` |
| Koperta Szara / Czerwona | 25 ×1,25 / 60 ×1,25 | – | 0:05 / 0:10 | – | `10` |
| Koperta Popielata | – | 120 ×1,5 | 0:10 | – | `10` |
| Koperta Czarna | – | – | 2:00 +0:30 | – | `10` |
| Upust | 10% posiadanej (min 25), +5 pp | – | – | – | `01` |
| Okup | – | 25 / 50 / 100 | – | – | `01` |
| Danina | 20% posiadanej (min 150), +10 pp, max 5× | – | – | +2 lata | `11` |
| Szał / Łaska (boost 0:30) | 120 (P-081 A) | 40 | – | – | `08` |
| Kwarc / Granat (Lada) | 75 | 150 | – | oferta 2 szt./5 min | `04` |
| Najem Kata / Spowiednika | 100 ×1,5 | 100 ×1,5 | – | – | `07` |
| Rekrutacja | – | – | 0:15 | Ocalony | `07` |
| Utrzymanie Kata / Spowiednika | 5 / 30 s | – | 5 / 30 s (ROBOCZE) | – | `07` |

Uwagi do tabeli: jedyna część to **Złom** (D14, potwierdzone D14c – Mechanizm usunięty, kryształy osobno); fakt „tier I bez części” jest kanonem, natomiast **liczby** Złomu (3/6/10 budowa, 3/4 schemat) są ROBOCZE do balansu. Warsztat obniża koszt budowy Maszyn **w piasku** o 15% (D14b) – nie wpływa na kolumny Krew/Dusze/Złom.

### 2.8 Sprawdzenie tempa (start, tier I, bez bonusów)

| | Krew (Wyrok, Klatka z Piaskiem) | Dusze (Pokuta, Szklana Ścieżka) |
| --- | --- | --- |
| Czas pracy + przerwa | 6 + 1 s | 7 + 1 s |
| Średni łup na cykl | 12 | 11 |
| Na sekundę | **ok. 1,7** | **ok. 1,4** |
| Z Passą po 20 cyklach | do 3,4 | 1,4 |

Krew jest na starcie ok. 25% szybsza i tańsza w piasku (0:15 vs 0:20); Dusze nadrabiają Chórem i Okupem. Próba tier I (Skrzynia Kluczy, 5 s): 50% × 24 Krwi + 50% × 22 Dusz na cykl ≈ 2,0 Krwi/s **albo** 1,8 Dusz/s – ale losowo i z Ocalonym/Trofeum 30%. (Szacunek przy ×2 sprzed D60; od 2026-11-02 Próba ×1,15 – łup Próby ≈ łup Wyroku/Pokuty, nadwyżka z Ocalonych/Trofeów – P-022.)

### 2.9 Waga – widok profilu runu (K3)

- Liczy udział Krwi i Dusz **zdobytych w tym życiu** (nie posiadanych; wymienione się nie liczą – wymiany w MVP nie ma).
- Trzy stany: `bloody` (≥ 65% Krwi), `balanced`, `soulful` (≥ 65% Dusz).
- Pod Wagą tagi profilu runu (te same co dla Kajdan – `11`): `KILL 62% · GAMBLE 24% · SPARE 14%` i najbliższy próg Kajdan `NEXT SHACKLE AT 50 YEARS`.
- **Nie daje bonusów, nie zmienia zasad.** Nastrój demona na tablicy (`HUNGRY` przy bloody, `INTRIGUED` przy soulful, `UNDECIDED` przy balanced – ROBOCZE napis) wynika z tego samego profilu.

---

## 3. Przypadki brzegowe i interakcje

- **Zaokrąglanie:** każdy pojedynczy łup zaokrąglany do najbliższej 5 (połówki w górę, 5 × 1,05 = 5,25 → 5; decyzja autora 02.11.2026) **po** wszystkich mnożnikach; Chór i Lichwiarz zaokrąglane do 5 w dół (min 5). Ceny procentowe (Upust, Danina) w górę do 5.
- **Seria:** każda ofiara wyceniana osobno (własny Ciężar), sumowana po zaokrągleniu; Passa rośnie o liczbę zabitych (3 naraz = +3 stopnie).
- **Niewinny w Wyroku:** 60 Krwi, na Wadze liczy się **podwójnie** (120 do udziału Krwi) – Krew i Dusze 2.1; Trofeum zwykłe wg tieru.
- **Szczególny w Pokucie:** 30 Dusz + zwykły Ocalony wg tieru? **Nie** – Szczególny po przeżyciu (Pokuta lub Próba) zawsze zostaje Ocalonym (specjalny, czeka 30 s – P1). ROBOCZE: Pokuta tier I też daje Szczególnego jako Ocalonego (inaczej efekt Chóru byłby nieosiągalny bez Próby).
- **Granat w Próbie:** 25% wyceny drugiej waluty (Krew i Dusze 2.2), nie 100%.
- **Kat przy Próbie:** +15% Krwi **nie** działa (tylko w Wyroku – „w swojej Maszynie” odnosi się do Wyroku; w Próbie Kat daje +10 pkt Trofeum i +10 pkt śmierci – D16). ROBOCZE: Kat w Próbie **nie** dodaje +15% Krwi.
- **Demon Pamięta (karta):** +25% wszystkich cen przez 1:00 – obejmuje Upust/Daninę w %? **Tak**, procent ×1,25 (ROBOCZE).
- **Lichwa (Kajdany) +25%:** jw., do końca życia.
- **Postęp życia a Ostatnia Szansa:** po powrocie z 1:00 `life_time_s` biegnie dalej (postęp zostaje).
- **Tłum 2 + Sito 2:** ×0,8 · ×1,4 = ×1,12 – mnożą się (O2).
- **Krew ujemna:** niemożliwa; utrzymanie Kata przy 0 Krwi → Kat `WAITING`, nie pracuje do następnej wypłaty (ROBOCZE, `07`).
- **Karty z walutą nie wpływają na Wagę** (Koperty §2) – Waga liczy tylko łup z Maszyn i Chóru? ROBOCZE: Waga liczy łup z Maszyn, Chóru i Alembiku; karty, Trofea specjalne i Lichwiarz – nie.

---

## 4. Na ekranie

- **Prawy panel:** kafel **Krew** (`ResourceTile`, ikona kropli, liczba, pod spodem pasek Passy `STREAK ×1.45` z 20 kreskami, kolor `blood`→`alarm` przy max); kafel **Dusze** (ikona płomyka `grace`, liczba, pod spodem `CHOIR +15 / 20s` i mały licznik do następnej wypłaty).
- **Nad Maszyną** po cyklu: `+25` z ikoną waluty (`blood` lub `grace`); przy Serii trzy liczby jedna po drugiej; przy „nic” szare `+0 ⊘`.
- **Plakietka ofiary** (`Damned` + `ValueTag`): `15 / 5` (Krew / Dusze), ofiara jednej waluty `20 · ⊘`; Niewinny ramka `bone`, Szczególny `flesh`, z karty `alarm`. Wartości już po postępie życia i mnożniku Zsypu.
- **Waga (`THE SCALES`)** w panelu: szalki `blood` / `grace`, napis stanu `BLOODY · 68%`, tagi profilu, najbliższy próg Kajdan.
- **Tablica u góry:** `HUNGRY · BLOOD ×1.2` (×1.2 to tylko przykładowy napis nastroju – w MVP bez mnożnika; ROBOCZE: napis `HUNGRY` bez liczby).

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasób ofiary | `VictimDef` (`id`, `weight_class`: `contrite/light/medium/heavy/hardened/innocent/special`, `blood_value`, `souls_value`, `sin`, `is_rare`, `special_id`, `sprite`, `work_time_mult`) |
| Tabela wag | `data/victims/weights.tres` (`WeightTableDef`: `per_sift_level: Array[Dictionary]`) |
| Staty | `blood_gain_mult_sum` (suma premii), `souls_gain_mult_sum`, `streak_step_pct` 5, `streak_max_steps` 20, `streak_window_s` 8, `life_progress_mult_per_5min` 1.25, `sin_match_bonus` 0.5, `trial_loot_mult` 1.15 |
| GameState | `blood: int`, `souls: int`, `blood_earned_life: int`, `souls_earned_life: int`, `streak_steps: int`, `streak_last_kill_t: float`, `run_profile: Dictionary` (`kill`, `spare`, `gamble`, `automation`, `time`, `economy` → 0–1) |
| Metody | `GameState.add_blood(amount, source)`, `add_souls(amount, source)`, `spend_blood(amount, reason) -> bool`, `spend_souls(amount, reason) -> bool`; `LootCalc.compute(victim, machine, outcome) -> LootResult` (czysta funkcja, testowalna) |
| Sygnały | `blood_changed(blood, delta, source)`, `souls_changed(souls, delta, source)`, `loot_paid(machine_id, victim_id, blood, souls, extra)`, `loot_nothing(machine_id, victim_id)`, `streak_changed(steps)`, `streak_broken`, `streak_maxed_30s` (Krwawa Godzina), `life_progress_tick(mult)`, `scales_changed(state, shares)` |
| GameAPI | brak akcji bezpośrednich (łup automatyczny, K6); `available_actions()` zawiera zakupy z tabeli 2.7 z polami `cost_blood`, `cost_souls`, `cost_sand`, `affordable` |
| Dane | `data/balance.json`: `round_to` 5 |

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwszy łup Krwi | `tutorial_seen.first_blood` | „Blood. Spend it fast – it was never meant to sit still.” / „Krew. Wydawaj szybko – nie po to płynie, żeby stać.” |
| Pierwszy łup Dusz | `tutorial_seen.first_souls` | „A soul. Slower than blood, but it keeps. Souls build things that last.” / „Dusza. Wolniejsza niż krew, ale się trzyma. Dusze budują to, co trwa.” |
| Pierwsza Passa ≥ 3 | `tutorial_seen.streak` | „Keep them coming. Hesitate and the streak dies with them.” / „Nie przerywaj. Zawahasz się – Passa umrze razem z nimi.” |
| Pierwsze „nic” | `tutorial_seen.nothing` | „That one had nothing for this machine. Read the tag next time.” / „Ten nie miał nic dla tej Maszyny. Następnym razem czytaj plakietkę.” |
| Pierwszy tick ×1,25 (5:00) | `tutorial_seen.life_progress` | „Five minutes in. They're worth more now – so are your mistakes.” / „Pięć minut. Teraz są warci więcej – twoje błędy też.” |

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `blood_per_min`, `souls_per_min` na styl i minutę życia | duszny run wygrywa bez ocaleń; krwawy bez Prób |
| `currency_share_in_spend` – ile % wydatków w drugiej walucie | < 10% (20% w cenie nie wymusza drugiej waluty) |
| `nothing_rate` – udział cykli „nic” | > 15% u bota `nowicjusz` (plakietki nieczytelne / za dużo ofiar jednej waluty) |
| `streak_avg_steps`, `streak_max_share` | Passa > 15 przez > 50% czasu (snowball za łatwy) |
| `life_progress_dominance` – udział łupu po 15. minucie | > 70% całego łupu (wczesna gra bez znaczenia) |
| `scales_state_share` | wynik runu nie zależy od stanu Wagi (OK) vs. jeden stan wygrywa > 60% |
| `price_to_income_ratio` – cena Maszyny tier II / dochód na minutę | < 1 min (za tanio) lub > 6 min (zastój) |
| Wycena vs. kod | plakietka ≠ `LootCalc` (bug, F9) |

---

## 8. Poza MVP / odrzucone

- Wymiana Krew ↔ Dusze (K5) – może jako pozycja Lady z zabezpieczeniami Konceptu v2 §6b.
- Perki na ofiary jednej waluty: Heavy Hearts, Penitent Queue, Second Look (25% zamiast zera).
- Strefy Wagi zmieniające zasady, pokoje Ołtarz/Rzeźnia/Cele/Konfesjonał – poza MVP (K3).
- Run 50/50 ciekawszy (4 karty Kajdan, oferty w obu walutach) – do przemyślenia.
- Klikanie Krwi – odrzucone (K6). Zbieranie plam, `BLOOD CAP`, `PICKUP` z Drzewka Maszyny v2 – do przeprojektowania (U2).
- „Wypuść Ocalonego +150% Dusz” – zastąpione Chórem.

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Dwie waluty, bez limitów, wielokrotności 5 | F8 |
| Ciężary, ofiary jednej waluty, „nic” | O3 |
| Grzech usunięty, Ciężar ukryty; stała premia 3 Maszyn | O4 → D206, D218 |
| Szczególni 30/30, −15 pkt | O5 |
| Źródła, Próba ×2 → ×1,15, łup dodatkowy od tier II | K1, D60 (P-022) |
| Passa, Dusze bez mnożnika | K2 |
| Waga tylko widok | K3 |
| Postęp ×1,25 / 5 min | K4 |
| Bez wymiany, bez klikania | K5, K6 |
| Druga waluta ok. 20% w cenie | M13 |
| Haki +5%, Trofea | Z1 |
| Lada: działy i ceny | Z6, Z7 |
| Kat +15% Krwi w swojej Maszynie | P6 |
| Nastrój bez kar | W3 |

---

## 10. Implementacja M2 (dopisuje Mechanik)

### 10.1 Reguły dla kodu (`ResolveSystem`, `StreakSystem`, `RunProfile`, `Run.earn/spend`)

1. Łup (jedno miejsce: `ResolveSystem._blood/_souls`): `round_currency(wycena × rodzina (Próba stat trial_loot_mult 1,15; Wyrok/Pokuta 1) × def.loot_mult × (1 + Σ premii) × blood_mult [× blood_mult_verdict w Wyroku])`; Dusze analogicznie z `souls_mult [× souls_mult_penance]`. Σ premii = stała premia Maszyny (`MachineDef.loot_bonus_pct` – Żelazna Panna, Krzesło Igieł 0,07 zamiast Grzechu, Z09/D218 ROBOCZE; Krew i Dusze) + Passa (`streak.step × stopień`, tylko Krew) – **jedna suma** (§2.3). Wynik > 0 nie schodzi poniżej `resolve.min_loot` (5).
2. **Zaokrąglenie** (`ResolveSystem.round_currency`, jedyne w kodzie): do `resolve.round_to` (5), tryb `resolve.round_mode` = **`nearest`** (połówki w górę) – **decyzja autora 02.11.2026 (Q19 = A, Q-042 e)**, „5 × 1,05 = 5,25 → 5”. Tryby `up`/`down` zostają w kodzie tylko do porównań (`--override=resolve.round_mode=up`).
3. Zła waluta (`only` ≠ waluta wyniku): łup 0, bez rzutu Trofeum/Ocalonego, `reason: wrong_currency`; zabójstwo nadal: `kills + 1`, `Hourglass.kill_bonus()` (+1 s, limit 15/min), profil `kill`; **Passa bez zmian** – `StreakSystem.on_kill()` nie jest wołane: stopień nie rośnie, nie spada, `last_kill_tick` się nie przesuwa (okno liczy się dalej od ostatniego zabójstwa z Krwią), brak `streak_changed` (decyzja autora 02.11.2026, Q20 = B, Q-042 d). Zabity w Próbie Skruszony – to samo. Pokuta i ocalenie nigdy nie ruszają Passy (tylko Krew). *Przełączniki do pomiaru (Q-308, P-099, ROBOCZE; domyślnie wyłączone = kanon):* `streak.break_on_spare` true → każde ocalenie (Pokuta i przeżyta Próba, także przy złej walucie) zeruje Passę i wygasza okno (`streak_changed {reason: "spare"}`) – o ile źródło jest w `streak.break_on_spare_sources` (domyślnie `["penance", "trial"]`; `["penance"]` = przeżyta Próba nie zrywa Passy, Q-322/P-102, ROBOCZE); `streak.marked_years_per_level` > 0 → zabity Naznaczony daje `victims.marked_kill_years` / `marked_trial_death_years` + stopień Passy w chwili zabójstwa (przed podniesieniem) × wartość lat (float, bez zaokrąglenia; podgląd `marked_years.kill` liczy z bieżącym stopniem).
4. Passa: zabójstwo w ≤ `streak_window_s` (8 s czasu życia, stoi w pauzie) od poprzedniego → +1 stopień (max `streak.max_level` 20); pierwsze zabójstwo serii = stopień 0; > 8 s bez zabójstwa → 0 (`streak_changed {reason: expired}`). **Premia liczona przed podniesieniem** (ROBOCZE, kamień M2 §7): 3 zabójstwa w oknie → `STREAK ×1.10`, łup 3. zabójstwa z ×1,05.
5. Trofeum / Ocalony: rzut `Rng.roll(&"loot", (def.trophy_chance + trophy_chance_add) / 100)` tylko gdy szansa > 0 i łup nie jest „nic”; Ocalony przycięty do `survivor_chance_cap` 0,9. M2: Trofeum → `Run.trophies_pending + 1` (`trophy_dropped`), Ocalony → Chór-zaślepka (`survivor_appeared {to}`; max `survivors.choir_slots_start` 3 – P2; pełny Chór = `to: none`, Ocalony przepada – ROBOCZE do M6).
6. Chór-zaślepka (`SurvivorSystem.tick`): co `survivors.choir_every_s` (20 s czasu życia, wspólny zegar od startu) `Run.earn(&"souls", choir_income 5 × choir_count, &"choir")`.
7. `Run.earn` (przychód) → `currency_changed {delta > 0}` + `blood_total_earned`/`souls_total_earned` + `RunProfile.refresh()`; `Run.spend` (wydatek) → `currency_changed {delta < 0}`, Waga bez zmian.
8. Waga (K3, W3): `blood_share = blood_total / (blood_total + souls_total)`; ≥ `profile.scales_threshold` (0,65) → `bloody` / nastrój `hungry`; Dusze ≥ 0,65 → `soulful` / `intrigued`; inaczej (i przed pierwszym łupem) `even` / `neutral`. Zmiana → `scales_changed`. `DemonSystem.mood()` czyta `RunProfile.mood()` (tablica). Profil liczy też `counts {kill, spare, gamble}`.
9. Seria (M5): każde zabójstwo osobno podnosi Passę (3 w jednym ticku → +3 stopnie) – ROBOCZE (kamień M2 §14).

### 10.2 Kontrakty (M2)

`balance.json → resolve {trial_mult 1.15, trial_survive_min 0.05, trial_survive_cap 0.95, survivor_chance_cap 0.9, round_to 5, round_mode nearest, min_loot 5}`, `streak {window_s 8, step 0.05, max_level 20}`, `survivors {choir_income 5, choir_every_s 20, choir_slots_start 3}`, `profile {scales_threshold 0.65}`. Staty: `blood_mult`, `blood_mult_verdict`, `souls_mult`, `souls_mult_penance`, `trial_loot_mult` (zakres 1,0–3,0; baza 1,15 – zatwierdzona przez autora 2026-11-02, P-022/Q-056, robocza do M13), `streak_window_s` (zakres 2–10; baza 8 – zatwierdzona przez autora 2026-11-02, P-023/Q-056, robocza do M13). Zdarzenia: `victim_died`, `victim_spared`, `trial_resolved`, `trophy_dropped`, `survivor_appeared`, `streak_changed`, `currency_changed`, `scales_changed`. Samouczek: `FIRST_LOOT` (`currency_changed {source: machine}`), `FIRST_TRIAL_RESULT`, `FIRST_STREAK` (`streak_changed {level: 3}`).

### 10.3 Testy

`tests/unit/test_resolve_system.gd` (Wyrok zawsze śmierć + 1 s, Pokuta zawsze przeżycie, Próba × `resolve.trial_mult` z danych (i `--override` 2,0 → 20) raz tak raz nie, jedna waluta, zła waluta = nic + 1 s, zła waluta nie rusza Passy (stopień, okno, brak `streak_changed`), zaokrąglenie `nearest` jako baza (5,25 → 5, 7,5 → 10), Grzech +50% / +20 pkt na fixture tier II, Passa przed podniesieniem 20/20/20 → ×1,10 → stopień 9 = 30, min 5, Trofeum na `loot` (Wyrok tier I bez rzutu), Chór 3 miejsca i +5/20 s, profil), `test_streak_system.gd` (okno `streak.window_s` z danych włącznie, wygaśnięcie, pauza, max 20, ×1,35, Ucho okno −1 s), `test_run_profile.gd` (próg 65%, nastrój, wydatek nie zmienia Wagi).
