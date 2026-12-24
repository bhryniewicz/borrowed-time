# Łaski, Pakty, wzmocnienia, Kajdany, postacie, kary – ściąga „wszystko, co zmienia liczby”

> Kanon: `../DECYZJE.md` (E1–E7, L4, Z5, Z6, H2, P2, sekcja 3: Cela→Chór, Nawrócenie→rekrutacja, brak zakładów; 2.16: D8, D13, D13b, D16, D20, D22, D22b, D24, D31). Źródła (w `../zrodla/`): `Koperty.md` v2, `Lata.md` v3, `03_postacie.md`, `04_kolejka_ofiar_automatyzacja.md`. Staty i wzór składania: `00_zasady_projektowania_perkow.md` §4–5. Akta pracownika: `01_…`, drzewko Maszyny: `02_…`. Liczby robocze.

Kolumny wspólne: **źródło** (skąd), **czas** (jak długo), **stat** (z rejestru), **stack** (czy to samo źródło sumuje się ze sobą; różne źródła zawsze sumują się wg wzoru 5.3), **HUD** (jak wygląda; `EffectChip` = żeton pod klepsydrą w prawym panelu, W1).

---

## 1. Łaski z Popielatej (`blessing`, 6 kart, do końca życia)

Popielata: 120 Dusz + 0:10, ×1,5 za kolejną, gracz bierze 1 z 3 odsłoniętych; ok. 30% kart ma **klauzulę** (jawna kara, efekt ×2). Limit **2 sztuki każdej Łaski na życie** (D8b); klauzula liczy się jako sztuka. Przemianowane pod Chór (sekcja 3 decyzji). `timing = life`, `max_per_life = 2`.

| # | PL (nowa nazwa) | EN na karcie | Rz. | Efekt | Z klauzulą (×2) | Stat | Stack | Szczegóły / klauzula | HUD |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 21 | Cichy Piasek | QUIET SAND | 3 | Klepsydra −2% | −4% | `sand_rate_mult` ×0.98 | 2× (−4%) | **Własny limit** `quiet_sand_cap_pct` 4% (2 Łaski), niezależny od Okupu (D8c); przy 2 sztukach **nie wypada** | `EffectChip` ramka `bone`, ikona klepsydry, `−2%` |
| 22 | Szczerość | CANDOUR | 3 | Rekrutacja Ocalonego −20% piasku (0:12) | −40% (0:09) | `recruit_cost_mult` ×0.8 | 2× | d. „Nawrócenie −20%” (P4). Z Quick Recruit 0.6; z Kapłanem w Chórze 0 | `EffectChip`, ikona kaptura, `−20%` |
| 23 | **Ciepły Chór** (d. Ciepła Cela) | WARM CHOIR (d. WARM CELL) | 4 | +1 miejsce w Chórze | +2 | `choir_slots_start` +1 (w życiu `choir_slots_add`) | 2× (max 7+2 = 9? → **limit 7 obowiązuje**, nadwyżka przepada – tooltip ostrzega) `# ROBOCZE` | Darmowe miejsce, nie podnosi ceny kolejnych (50/100/150/200) | `EffectChip`, ikona ławy, `+1` |
| 24 | Łaska Prób | MERCY OF TRIALS | 4 | Wszystkie Próby +5 pkt | +10 pkt | `trial_survive_add` +5 | 2× (+10) | Dodaje się do Spowiednika, Kwarcu, Hazardzisty w Chórze; cap 95% | `EffectChip`, ikona kości, `+5` |
| 25 | Żałobny Welon | MOURNING VEIL | 4 | Dusze z Pokuty +10% | +20% | `souls_mult_penance` ×1.1 | 2× | Tylko Pokuta; Próby i Chór bez zmian | `EffectChip`, ikona welonu, `+10%` |
| 26 | Odkupienie | ATONEMENT | 5 | Każdy Ocalony oddaje +0:03 piasku | +0:06 | `survivor_sand_add_s` +3 | 2× | W chwili `survivor_created`, także z Prób i Pokuty II+ | `EffectChip`, ikona dłoni, `+0:03` |

**Klauzule** (jednorazowa albo krótka kara, płacona od razu po wyborze; patrz §6): Pośpiech, Zatwardziałość, **Zgaszona Świeca** (przemapowana: „jeden Ocalony **ucieka z Chóru**” – zabiera losowego zwykłego członka; przy pustym Chórze zamienia się w Sypki Piasek `# ROBOCZE`), Krzepnięcie. Podwójny Cichy Piasek (−4%) wyczerpuje od razu własny limit Cichego Piasku (D8c).

Zasada: Łaska **nie** może dać więcej niż jej odpowiednik na Ladzie za tę samą cenę (Okup 120 Dusz = −5%; Cichy Piasek −2%, ale wybór 1 z 3).

---

## 2. Pakty z Kart Losu (`pact`, 4 karty, Ręka)

Pakt **najpierw daje, potem zabiera**; koszt zawsze krótki albo jednorazowy (E2). Karta na Rękę (`timing = hand`), klik = zagranie od razu (E4). Pakty **nie** stackują się same ze sobą: druga ta sama karta odświeża licznik (E6).

| # | PL | EN | Rz. | Koperty | Daje | Zabiera | Stat / efekt | HUD |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 | Dwie Strony Monety | TWO-FACED COIN | 4 | Cz | Następne 3 Próby: przeżycie ×2 Dusz, śmierć ×2 Krwi (na wierzchu Próby ×2 → łącznie ×4) | Szansa tych 3 Prób = **dokładnie 50%**; pomocnik, kryształy, Łaski, Hazardzista nie działają | `charges 3 {event: trial_resolved}`: `set trial_fixed_chance 0.5`, `mult trial_loot_mult 2.0` | `EffectChip` ramka `bone`, `3×`, moneta; plakietka Próby pokazuje `50%` w `alarm` |
| 31 | Ostatnia Próba | LAST TRIAL | 5 | Cz | Następna Próba daje ×3 Krwi | Ta Próba kończy się śmiercią, bez Ocalonego i bez Trofeum `# ROBOCZE` (źródło: „bez Ocalałego”; Trofeum do decyzji) | `charges 1`: `set trial_fixed_chance 0.0`, `mult blood_mult 3.0 {family=trial}` | `EffectChip` `1×`, czaszka; plakietka `0%` |
| 32 | Krwawy Weksel | BLOOD BOND | 5 | Cz, Ca | +120 Krwi od razu | Przez 0:45 wszystkie Maszyny Pokuty stoją (`idle` zablokowane, ofiary nie wchodzą) | `instant blood +120`; `timed 45 s flag penance_locked` | `+120` przy kaflu Krwi; `EffectChip` ramka `alarm` `0:45`, kłódka; Maszyny Pokuty przygaszone z kłódką |
| 33 | Pożyczka u Demona | DEMON'S LOAN | 5 | Ca | +2:00 piasku teraz | Po 3:00 demon zabiera 2:30 (nie zabija: zostaje 0:05) | `instant sand +120`; `delayed 180 s → instant sand −150 floor 5` | `+2:00` przy klepsydrze; `EffectChip` `alarm` `DEMON'S LOAN −2:30 IN 2:59` (Piwnica v4); licznik stoi w pauzie |

Pożyczka u Demona **zostaje** (D8f) – mieści się w „złe tylko na chwilę”, bo kara jest jednorazowa. Dwie Strony Monety – klauzula „dokładnie 50%” nadpisuje wszystkie premie punktowe Próby (tag Grzech usunięty – D218).

---

## 3. Pakty Akt pracownika (3, na zawsze; cena działa zawsze / od Kręgu V tylko aktywny)

Pełny opis w `01_drzewo_blizn.md` §4. Tu tylko „co zmienia liczby”:

| Pakt | Plus | Cena (zawsze) | Staty | HUD |
| --- | --- | --- | --- | --- |
| Pact of Hours | pierwsze zabójstwo każdej Maszyny: piasek stoi 15 s; `machine_cycle_mult` ×0.85 | `start_sand` −60 | `trigger victim_killed{first_for_machine}`; `mult`; `add` | Przy pauzie: `TIME PAUSED · PACT 0:15` nad klepsydrą; stały wpis w tooltipie tempa; brak żetonu (stałe) |
| Pact of Flesh | zabójstwo +5 Dusz, ocalenie +5 Krwi (D20); `wave_interval_mult` ×0.8 | `sand_rate_mult` ×1.10 | `trigger`, `mult`, `mult` | Tempo piasku przy klepsydrze pokazuje `1.10×` w `flesh-dark`; łup pokazuje `+1` drugą ikoną |
| Pact of the Flock | pomocnik na start (`start_helper_class`); `survivor_chance_mult` ×1.5 | `envelope_price_blood_mult` ×1.25; `rings_start` −1 | `set`, `mult`, `mult`, `add` | Ceny w zakładce `ENVELOPES` przekreślone i wyższe; na ścianie 3 pierścienie |

Od Kręgu V aktywny Pakt wybiera się na osobnym ekranie `ScreenPactChoice` na początku gry, przed wyborem postaci (D13, D13b; `../mechaniki/16_wybor_paktu.md`) – jeden z wyrytych albo `NO PACT`, na całą grę na tym Kręgu; w życiu pokazuje go ikona Paktu w rzędzie Kajdan po lewej (stałe, kolor `alarm`).

---

## 4. Wzmocnienia na czas i na N zdarzeń (`boon`, 6 kart) i boosty z Lady

Zasady (E6, Z6): ikona z licznikiem pod klepsydrą; **ta sama karta odświeża** licznik do pełna (nie sumuje); **różne efekty dodają się** (+20% i +25% = +45%, nie ×); licznik stoi w pauzie; „następne N” liczy tylko pasujące zdarzenia.

| # | PL | EN | Rz. | Skąd | Efekt | Czas / N | Stat | Stack z innymi | HUD |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 15 | Naoliwione Tryby | OILED GEARS | 2 | Sz | Wszystkie Maszyny 20% szybciej | 0:20 | `machine_cycle_mult` ×0.8 | + Ostrzałka (−25% Wyroki) + Szał (−50% jedna) + drzewko SPEED; `min` 0.25 | `EffectChip` `bone`, oliwiarka, `0:20` |
| 16 | Pełna Garść | FULL HANDS | 2 | Sz | Następne 5 łupów +25% | 5× `loot_gained` | `blood_mult` i `souls_mult` ×1.25 | + Passa, Haki, Kat, Granat, premia Maszyny | `EffectChip`, dłoń, `5×` |
| 17 | Łut Szczęścia | STROKE OF LUCK | 3 | Sz, DD | Następna Próba +20 pkt | 1× `trial_resolved` | `trial_survive_add` +20 | + Spowiednik, Kwarc, Łaska Prób, Łaska (Lada); cap 95%. **Zapis „nie łączy się z zakładem” wykreślony** (M3) | `EffectChip`, kość, `1×`; plakietka Próby pokazuje nową szansę |
| 18 | Rzeźnicki Hak | BUTCHER'S HOOK | 3 | Cz, DD | Następne 5 zabójstw w Wyrokach +50% Krwi | 5× `victim_killed{family=verdict}` | `blood_mult_verdict` ×1.5 | + Passa, premia Maszyny, Haki, Kat | `EffectChip`, hak, `5×` |
| 19 | Ostrzałka | WHETSTONE | 3 | Cz | Wyroki 25% szybciej | 0:30 | `machine_cycle_mult_verdict` ×0.75 | jw. SPEED | `EffectChip`, osełka, `0:30` |
| 20 | Gorąca Passa | HOT STREAK | 4 | Cz | Passa nie wygasa | 0:30 | `streak_frozen` true | Passa rośnie dalej do +100% | `EffectChip`, płomień, `0:30`; pasek Passy przy Krwi świeci `alarm` |
| – | **Szał** (Lada) | FRENZY | – | 40 Krwi | Wybrana Maszyna 50% szybciej | 0:30 | `machine_cycle_mult` ×0.5 (jedna Maszyna, `target`) | + reszta SPEED | `EffectChip` z miniaturą Maszyny `0:30`; Maszyna ma iskry |
| – | **Łaska** (Lada) | GRACE | – | 40 Dusz | Próby +20 pkt | 0:30 | `trial_survive_add` +20 (wszystkie Próby) | + Łut Szczęścia (+40 w tej Próbie), cap 95% | `EffectChip`, aureola, `0:30` |
| – | Zatrzymana Klepsydra (Czas) | STILLED GLASS | 6 | Ca | Piasek stoi, Maszyny pracują | 0:45 | `stop_sand_timed` 45 → `Hourglass.stop_for_ticks` (nie `sand_rate_mult` ×0) | nie stackuje z Pact of Hours (dłuższy wygrywa) | Klepsydra z lodem, `0:45` |

Boosty z Lady kupione drugi raz w trakcie działania: **odświeżają** licznik (jak karta), nie wydłużają – tooltip ceny ostrzega `REFRESHES 0:12 → 0:30`.

---

## 5. Kajdany – „negatywne perki” z Lat (12 + 6 Ostatnich – D31, D83/Q-166 p. 6)

Źródło: Niepokój Demona (L4): progi 25 / 50 / 75 / 90% Progu → 1 / 1 / 2 / 2 Kajdany; wybór **1 z 3** kart (2 z tagów stylu ≥ 10% + 1 ogólna `time`/`economy`; Krąg V: 2 karty). Brak drugiej różnej karty w tagu (np. `spare` ma jedną) → inny styl ≥ 10% → pula ogólna → reszta (D83, Q-166 p. 6). Profil liczy **wszystkie 6 tagów** (`balance.profile.weights`), `top_tag()` z 6 (Q-166 p. 10). Czas: **do końca życia**; zdjęcie tylko Zerwaniem Kajdan (12 lat); Pieczęć (5 lat – D24) blokuje najbliższe Kajdany, przy progu z 2 Kajdanami jedne z dwóch (gracz wybiera). Progów się nie cofa. Te same Kajdany nie wypadną drugi raz, dopóki są noszone (zerwane mogą wrócić). Bez Zakładów i Ruletki (D9). HUD: rząd ikon Kajdan pod licznikiem `YEARS`, tooltip z liczbami; Ostatnie – osobna, większa ikona (L6).

**Dane (M9):** `data/shackles/<id>.tres` (`ShackleDef`), liczby **wyłącznie** jako ścieżki `balance.json → shackles.<id>.*` (D118; `--override` działa), opis przez `desc_args` (TextFmt) – liczba na karcie = liczba w kodzie (F9). Teksty `SHACKLE_<ID>_NAME/_DESC`. Wszystkie typy efektów `implemented`. Wszystkie liczby ROBOCZE (Lata §5.5).

| id | Kajdany PL / EN | Tag | Efekt (tekst na karcie, EN) | Efekt w danych | Liczby (`balance.json`) | Ikona |
| --- | --- | --- | --- | --- | --- | --- |
| `heavy_sand` | Spieszący Zegarek / RUSHING WATCH | `time` | The sand falls ×1.1 faster. | `stat_mod sand_rate_mult` mult | `shackles.heavy_sand.value` **1.1** (P-059 A: 1.2 → 1.1) | `icon_shackle_heavy_sand` |
| `short_fuse` | Krótszy Lont / SHORT FUSE | `time` | The alarm sounds 0:30 sooner and Last Chance returns 0:30 less sand. | `stat_mod alarm_threshold_s` add; `stat_mod last_chance_sand_s` add | `alarm_add_s` +30 (30 → 60 s), `last_chance_add_s` −30 (1:00 → 0:30) | `icon_shackle_short_fuse` |
| `usury` | Lichwa / USURY | `economy` | Envelopes, Counter goods, Machines and schematics cost 25% more. | `stat_mod price_mult_all` mult | `shackles.usury.value` 1.25 | `icon_shackle_usury` |
| `year_thief` | Złodziej Lat / YEAR THIEF | `economy` | Every 2:00 the demon takes back 2 years. | `periodic {every_s, add_years}` | `year_thief.every_s` 120, `year_thief.years` −2 | `icon_shackle_year_thief` |
| `dry_veins` | Wyschnięte Żyły / DRY VEINS | `kill` | Kills return at most 7.5 s of sand per minute. | `stat_mod kill_bonus_cap_s_per_min` mult (limit C3 15 → 7,5 s/min; **P-059 A** – dawniej `blood_mult_verdict` ×0,75: krwawy +3% życia) | `shackles.dry_veins.kill_cap_mult` 0.5 | `icon_shackle_dry_veins` |
| `dull_blades` | Tępe Ostrza / DULL BLADES | `kill` | Verdict Machines work 30% longer. | `stat_mod machine_cycle_mult_verdict` mult | `shackles.dull_blades.value` 1.3 | `icon_shackle_dull_blades` |
| `cold_choir` | Zimny Chór (d. Zimne Cele) / COLD CHOIR | `spare` | The Ransom slows the sand by at most 5%. | `stat_mod ransom_cap` mult (limit C6 15% → 5%; **P-059 A** – dawniej `choir_income_mult` ×0,7: duszny +2% życia; tekst: `counter.ransom_cap × mult × 100`, format `int`) | `shackles.cold_choir.ransom_cap_mult` 0.33 | `icon_shackle_cold_choir` |
| `forged_envelopes` | Fałszywe Koperty / FORGED ENVELOPES | `gamble` | Every Envelope except Fine Print holds +1 bad card. | `stat_mod extra_bad_per_envelope` add | `shackles.forged_envelopes.value` 1 | `icon_shackle_forged_envelopes` |
| `crooked_die` | Krzywa Kość (d. Krzywy Bęben) / CROOKED DIE | `gamble` | Trials give 40% less loot. | `stat_mod trial_loot_mult` mult – **×0,6** (P-059 A: 0,8 → 0,6; Q-166 p. 8): Próba 1,15 → 0,69 | `shackles.crooked_die.value` 0.6 | `icon_shackle_crooked_die` |
| `rusted_gears` | Zardzewiałe Tryby / RUSTED GEARS | `automation` | The gears rust: time gives 25% fewer years. | `stat_mod years_time_mult` mult (**P-059 A** – dawniej `periodic machine_stall_timed` 0:30 co 3:00: ±5% życia; automatyzacja zbiera lata głównie z czasu) | **tymczasowo** `shackles.dry_veins.value` 0.75 → docelowo `shackles.rusted_gears.years_time_mult` 0.75 (Q-184) | `icon_shackle_rusted_gears` |
| `deaf_executioner` | Głuchy Kat / DEAF EXECUTIONER | `automation` | Each Executioner takes 10 Blood upkeep every 0:30. | `stat_mod helper_upkeep_mult_executioner` mult – utrzymanie ×2 (**P-059 A** – dawniej tempo ×0,7: 0% życia; osobny wpis – Q-166 p. 6) | `shackles.deaf_executioner.upkeep_mult` 2 | `icon_shackle_deaf_executioner` |
| `blind_confessor` | Ślepy Spowiednik / BLIND CONFESSOR | `automation` | Each Confessor takes 0:06 of sand upkeep every 0:30. | `stat_mod helper_upkeep_mult_confessor` mult – utrzymanie ×2 (**P-059 A** – dawniej tempo ×0,7: automation +14% życia) | `shackles.blind_confessor.upkeep_mult` 2 | `icon_shackle_blind_confessor` |

Rozkład tagów: `kill` 2, `spare` 1, `gamble` 2, `automation` 3, `time` 2, `economy` 2. Uwagi: Ciężki Piasek sumuje się z Pact of Flesh (odchylenia dodawane – `perki/00` §5.3); Lichwa + karta Demon Pamięta → +50%; ceny w latach (Pieczęć, Zerwanie, Ostatnia Szansa) Lichwa nie rusza (ROBOCZE, Q-174 c); Złodziej Lat nie obniża szczytu lat (progi nie wracają); Woskowa Pieczęć nadal chroni pierwszą Czarną; Zardzewiałe Tryby tną tylko lata z czasu (Naznaczeni, Danina, Krwawa Godzina bez zmian). **P-059 A (M9, D83):** Kajdany stylowe przerobione na koszt w czasie lub latach – waluta nie zamienia się w czas (limit C3, D95), więc karty tnące Krew/Dusze nie bolały; liczby ROBOCZE, pomiar Analityka (Q-184).

### 5.1 Ostatnie Kajdany (Scena Demona, bez wyboru, nie do zdjęcia ani zapieczętowania; Krąg VII: dwa)

Demon bierze Kajdany dla tagu profilu ≥ 10% od największego (`targets_profile == tag`); brak → `years.final_default` = Pęknięta Klepsydra.

| id | PL / EN | Kogo trafia (`targets_profile`) | Efekt (tekst na karcie, EN) | Efekt w danych | Ikona |
| --- | --- | --- | --- | --- | --- |
| `cracked_hourglass` | Pęknięta Klepsydra / CRACKED HOURGLASS | `default` (brak tagu ≥ 10%) | The sand falls ×1.5 faster. | `stat_mod sand_rate_mult` mult, `shackles.cracked_hourglass.value` 1.5 | `icon_final_cracked_glass` |
| `slaughterhouse_shut` | Zamknięta Rzeźnia / SLAUGHTERHOUSE SHUT | `kill` | Verdicts give no Blood and no years. | `flag_set verdict_disabled` (Trofea i Próba-śmierć bez zmian – `mechaniki/11` §3) | `icon_final_slaughterhouse_shut` |
| `deaf_sinners` | Głusi Grzesznicy / DEAF SINNERS | `spare` | No Trial survives with a chance above 40%. | `set trial_survive_floor` (działa jako **górny limit** szansy, po `trial_survive_cap` – Q-174), `shackles.deaf_sinners.value` 0.4 | `icon_final_deaf_sinners` |
| `demon_folds` | Demon nie gra / THE DEMON FOLDS | `gamble` | No more Envelopes, Fine Print included. | `flag_set envelopes_disabled` | `icon_final_house_closed` |
| `mutiny` | Bunt / MUTINY | `automation` | Helpers revolt: every 0:30 each Executioner takes 10 Blood and each Confessor 0:06 of sand. | `stat_mod helper_upkeep_mult_executioner` mult + `stat_mod helper_upkeep_mult_confessor` mult – utrzymanie ×2 obu klas, pomocnicy **pracują** (**P-059 A** – dawniej `flag_set helpers_disabled`: automation +29% życia, bo pomocnicy kosztowali więcej, niż dawali; teraz Bunt podnosi cenę stylu – płać albo zwolnij). Z Głuchym Katem / Ślepym Spowiednikiem: ×3 (odchylenia dodawane, max stat 3). Liczby **tymczasowo** `shackles.deaf_executioner.upkeep_mult` / `blind_confessor.upkeep_mult` → docelowo `shackles.mutiny.upkeep_mult` (Q-184) | `icon_final_mutiny` |
| `dry_well` | Wyschnięte Źródło / DRY WELL | `time` (Q-166 p. 9; bez osobnego tagu `marked`) | No new Marked appear; years already flowing keep coming. | `flag_set marked_disabled`; trwające raty lat biegną | `icon_final_dry_spring` |

Nazwy EN: CRACKED HOURGLASS zamiast CRACKED GLASS (kolizja z kartą `cracked_glass` PĘKNIĘTE SZKŁO z M8; id ikony bez zmian), THE DEMON FOLDS (jak `mechaniki/11`; dawniej tu THE HOUSE IS CLOSED), DRY WELL (dawniej DRY SPRING). HUD: Ostatnie Kajdany jako duża ikona `alarm` na początku rzędu; tooltip z „CANNOT BE BROKEN”.

### 5.2 Kwestie demona (M9, `locale/strings.csv`)

`SHACKLE_SAY_1..4` – dymek na ekranie wyboru Kajdan wg etapu Niepokoju (bez liczb na sztywno; liczba Kajdan i % progu są na ekranie z danych). `DEMON_SCENE_1..3` – Scena (krok 2 z `{cut}` = lata zabrane, liczba z `years_state.scene.line_args`; `{threshold}` nieużyte, bo przychodzi jako float – Q-176). `DEMON_END_1..2` – koniec gry (demon zdenerwowany, D11). `CIRCLE_1..7_RULE` – zasada Kręgu na `NEW CIRCLE UNLOCKED` bez liczb na sztywno (Próg stoi osobno w `UI_CIRCLE_THRESHOLD_FMT`; liczby po Q-176).

---

## 6. Przekleństwa i klauzule (12 złych kart, jednorazowe albo ≤ 1:00)

Dla kompletu: nic z Koperty nie trwa do końca życia; przekleństwo nie zabija (zostaje 0:05); Koperty nigdy nie dają Kajdan (E2). `EffectChip` ramka `alarm`.

| # | PL | EN | Rz. | Efekt | Czas | Stat / efekt | Koperty |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 37 | Sypki Piasek | LOOSE SAND | 1 | −0:10 | raz | `instant sand −10 floor 5` | Sz, DD |
| 38 | Zacięcie | JAMMED | 2 | Losowa pracująca Maszyna stoi | 0:20 | `timed flag machine_jammed{random_active}` | Sz, Cz, DD |
| 39 | Zdzierstwo (karta `usury`; d. Lichwa – Q-186) | PRICE GOUGE | 3 | Następna Koperta +50% ceny | 1 zakup | `charges 1 envelope_next_price_mult 1.5` | Sz, DD |
| 40 | Pośpiech | HASTE | 3 | Klepsydra 2× szybciej | 0:15 | `timed sand_rate_mult ×2` | Cz, Po (klauzula), DD |
| 41 | Zatwardziałość | HARDENED HEARTS | 3 | Następne 3 Próby −20 pkt | 3× | `charges 3 trial_survive_add −20` | Cz, Po (klauzula) |
| 42 | Zgaszona Świeca | SNUFFED CANDLE | 4 | Jeden zwykły Ocalony **ucieka z Chóru** (d. z Celi) | raz | `trigger choir_remove_random` | Cz, Po (klauzula), DD |
| 43 | Krzepnięcie | CLOTTING | 4 | Passa spada do 0 stopni | raz | `set streak_level 0` | Po (klauzula), DD |
| 44 | Kruchy Kryształ | BRITTLE CRYSTAL | 5 | Następny kryształ włożony do Maszyny pęka | 1× | `charges 1 flag next_crystal_breaks` | Ca, DD |
| 45 | Głód Demona | DEMON'S HUNGER | 5 | −1:00 | raz | `instant sand −60 floor 5` | Ca, DD |
| 46 | Utracony Rok | LOST YEAR | 5 | −3 Lata (stan, nie szczyt) | raz | `instant years −3` | Ca |
| 47 | Rozbiórka | TORN DOWN | 6 | **Najsłabsza** Maszyna tier II+ (najniższy tier, potem najtańsza; D8e) rozebrana: 0 zwrotu, kryształ przepada; bez takich → Głód Demona | raz | `trigger salvage_weakest{tier>=2, refund 0}` | Ca |
| 48 | Demon Pamięta | DEMON REMEMBERS | 6 | Wszystkie ceny +25% | 1:00 | `timed all_prices_mult ×1.25` | Ca |

---

## 7. Modyfikatory postaci (H2) i kary z Lombardu Ciała (D249, dawniej Kaplica Z5)

### 7.1 Postacie – `CharacterDef.boon[]` / `bane[]` (po 1 efekcie, źródło `character:<id>`), całe życie od startu, nie stackują (jedna postać)

Pełny opis (teksty, motto, odblokowanie, uzasadnienie H4, ikony): `postacie.md` (M11). Liczby: `data/balance.json → characters` (w `.tres` tylko ścieżki).

| Postać (EN) | id | Maszyna startowa | Plus | Minus | Staty | HUD |
| --- | --- | --- | --- | --- | --- | --- |
| Skazaniec (THE CONDEMNED) | `condemned` | Skrzynia Kluczy | – | – | – | brak |
| Rzeźnik (THE BUTCHER) | `butcher` | Klatka z Piaskiem | Wyroki −15% ceny | Pokuta +15% ceny | `build_cost_mult_verdict` 0.85; `build_cost_mult_penance` 1.15 | ceny w Budowie/Stole pokazują `−15%` / `+15%` w kolorze; portret postaci w rogu panelu |
| Pokutnik (THE PENITENT) | `penitent` | Szklana Ścieżka | Pokuta −15% ceny | Wyroki +15% ceny | `build_cost_mult_penance` 0.85; `build_cost_mult_verdict` 1.15 | jw. |
| Hazardzista (THE GAMBLER) | `gambler` | Skrzynia Kluczy | +5 pkt szansy na Ocalonego | Klepsydra 5% szybciej | `survivor_chance_add` +5; `sand_rate_mult` ×1.05 | tempo piasku `1.05×`; plakietka Ocalonego z `+5` |
| Zegarmistrz (THE CLOCKMAKER) | `clockmaker` | Skrzynia Kluczy (D22b) | Startuje z Katem przy Maszynie startowej | Utrzymanie Kata ×3 (15 Krwi co 0:30; P-073 A, D83) | efekt `start_with_helper {class: executioner}` (stat `start_helper` nie powstał); `helper_upkeep_mult_executioner` ×3 (wcześniej `manual_action_time_mult` ×1.2 – wycofane, martwe w sim) | Kat stoi przy Maszynie od 0:00; utrzymanie Kata w HUD `15` Krwi |

Uwaga do Zegarmistrza (D22): Maszyny serii B są samoczynne, ale musi przy nich stać osoba (gracz albo pomocnik) – stąd plus „startuje z Katem”. Kat obsługuje Wyrok/Próbę, więc Maszyna startowa = Skrzynia Kluczy, nie Szklana Ścieżka – potwierdzone przez autora (D22b: Skrzynia Kluczy + Kat na start). `auto_loot_penalty_pct` / `pull_time_mult` / „Samoczynne” – nieaktualne. Balans H4: ±10% czasu życia względem Skazańca. Perki postaci – odrzucone (B6); modyfikator **nie** zmienia zasad Kopert ani drzewek.

### 7.2 Kary z Lombardu Ciała (dawniej Kaplica) – każda część raz na życie, kary do końca życia

> **D249 (14.11.2026):** Kaplica zastąpiona **Lombardem Ciała** (`pawnshop`, od startu, bez Klucza). Zestaw: Palec ×4, Ucho ×2, Oko ×2, Dłoń ×2, Noga ×2, Głowa ×1; bez Lat za części. Poniższe liczby i kary to stan M4 – aktualne w `DECYZJE.md` D249 i `data/sacrifices.json`.
Poniższa tabela = stan M4 (4 części). Dodane w D249: Ucho ×2, Oko ×2, Dłoń ×2 (pomocnicy −15%), Noga ×2 (Maszyny −10%), Głowa ×1; kara Palca składana op `layer` (4 palce ≈ +46%, mnoży się z Warsztatem; ROBOCZE).

Dane: `data/sacrifices.json` (M4, wartości ROBOCZE), teksty `SACRIFICE_<PART>_NAME/PENALTY`.

| Część | EN | Piasek teraz | Kara | Stat | HUD |
| --- | --- | --- | --- | --- | --- |
| Palec | FINGER | +0:36 | Budowa Maszyn ×1,25 piasku (M4: tylko piasek; waluty/Złom – pytanie, Q-084) | `build_sand_mult` ×1.25, op `layer` (z Warsztatem mnożąco: 0,85 × 1,25 = 1,0625) | żeton `SACRIFICE_FINGER_PENALTY` „BUILD SAND ×1.25” |
| Ucho | EAR | +0:45 | Passa spada po 6 s zamiast 8 s (−25%, D74) | `streak_window_s` mult 0.75 | żeton „STREAK 8 S → 6 S”; pasek Passy krótszy |
| Oko | EYE | +1:03 | Dusze dają mniej piasku ×0,5 `# ROBOCZE` – w M4 Okup −2,5% na stopień zamiast −5% (także kupiony wcześniej) | `souls_to_sand_mult` ×0.5 | żeton „RANSOM −5% → −2.5%” |
| Dłoń | HAND | +1:30 | Jedno miejsce pomocnika mniej (pomocnik z zajętego miejsca odchodzi – gracz wybiera który; czytelnik M6) | `helper_slots_start` add −1 | żeton „HELPER SLOTS −1” |

Krew ograniczona: ikony z opatrunkiem (`_reduced`). Lombard Ciała jest otwarty od startu (D249); Chapel Key = Lombardowy Kwit (pierwsza część +50% piasku). Lat za części nie ma (D249 zastępuje D121).

---

## 8. Żetony efektów w HUD (`EffectChip`) – jedna zasada dla wszystkich

| Rodzaj | Ramka | Treść | Gdzie | Zostaje do |
| --- | --- | --- | --- | --- |
| `boon` (na czas / N) | `bone` | ikona + `0:20` albo `5×` | pod klepsydrą, od lewej, najkrótszy pierwszy | końca licznika |
| `blessing` (Łaska) | `bone`, kropka `grace` | ikona + wartość (`−2%`, `+1`, `+5`); drugi egzemplarz = `×2` | za `boon` | końca życia |
| `pact` (karta) | `alarm` w fazie kary, `bone` w fazie zysku | ikona + licznik (`−2:30 IN 2:59`, `3×`, `0:45`) | pierwszy w rzędzie (najpilniejszy) | końca kary |
| `curse` (Przekleństwo na czas) | `alarm` | ikona + licznik | pierwszy w rzędzie | końca licznika |
| `shackle` (Kajdany) | `blood`; Ostatnie `alarm` większe | ikona | **osobny rząd** pod `LATA` | końca życia / Zerwania |
| `sacrifice` (Lombard Ciała) | `scab` | mini-ikona części | obok Kajdan | końca życia |
| `pact_tree` (aktywny Pakt Udziałów od Kręgu V) | `alarm` cienka | ikona Paktu | początek rzędu Kajdan | zawsze |
| Haki, Okup, Chór, postęp życia, drzewko Maszyny | brak żetonu | widoczne w tooltipie tempa / kafli walut (`+10% HOOKS`, `−10% RANSOM`, `×1.25 · 10:00`) | prawy panel | – |

Zasady: maks. 8 żetonów w rzędzie, dalej `+n` z tooltipem listy; klik w żeton = tooltip z pełnym rozbiciem źródeł (`StatBook.breakdown`); pauza zatrzymuje liczniki; „ogranicz ruch” wyłącza pulsowanie ostatnich 5 s. Każdy żeton ma `source_id`, żeby odświeżenie tej samej karty podmieniło licznik zamiast dodać drugi żeton.

---

## 9. Szybka tabela „kto zmienia ten stat” (najczęstsze kolizje – dla mechanika i Analityka)

| Stat | Źródła (wszystkie warstwy) | Składanie | Limit |
| --- | --- | --- | --- |
| `sand_rate_mult` | Slow Grains ×0.95; Okup (3× −5%) do 15%; Cichy Piasek (−2%/−4%) do własnych 4% (D8c); Hazardzista ×1.05; Pact of Flesh ×1.10; Ciężki Piasek ×1.2; Pęknięta Klepsydra ×1.5; Pośpiech ×2 (0:15); Zatrzymana Klepsydra / Pact of Hours = `stop_sand_timed` (poza statem) | suma odchyleń; zatrzymanie nadrzędne | min 0.5, max 2.0 |
| `trial_survive_add` | Spowiednik +10 / Kat −10 (jego Maszyna; D16); Kwarc +10; Łaska Prób +5/+10; Hazardzista w Chórze +5; Łaska (Lada) +20 (0:30); Łut Szczęścia +20 (1×); Szczególny −15; Zatwardziałość −20 (3×); Dwie Strony Monety / Ostatnia Próba = `set` (Kajdany „Twarde Serca” −10 usunięte – D31) | suma pkt, potem `set`, potem cap | 0.95; Głusi Grzesznicy max 0.40 (`set trial_survive_floor` – górny limit) |
| `blood_mult` (+ `_verdict`) | drzewko BLOOD do +43%; Haki +5% ×≤5; Kat +15%; Passa do +100%; Granat +50%; premia Żelaznej Panny +7% (D218, zamiast Grzechu +50%); Pełna Garść +25% (5×); Rzeźnicki Hak +50% (5×); Wyschnięte Żyły −25% (`blood_mult_verdict`); Zamknięta Rzeźnia = flaga `verdict_disabled` (0 Krwi i 0 lat z Wyroków, poza statem) | suma odchyleń; flaga nadrzędna | – |
| `recruit_cost_mult` | Quick Recruit 0.8; Szczerość 0.8/0.6; Kapłan 0 | suma odchyleń; 0 jako warstwa | min 0 |
| `helper_slots_start` | 2; Third Hand +1; Dłoń −1; Pact of the Flock (zajmuje 1 od startu); One Stays (zajmuje 1) | suma | 1–4 |
| `rings_start` | 4; Longer Queue +1; Pact of the Flock −1; kucie / Tłum w Ladzie +1 ×4 (D220; drzewko RINGS +2 usunięte – tor RARE %) | suma | 2–9 (ściana) |
| `price_mult_all` (d. `all_prices_mult`) | Lichwa (Kajdany) 1.25; Demon Pamięta 1.25 (1:00); ceny w latach go nie biorą – Krąg VI ma osobny `years_price_mult` 1.25 | suma odchyleń | 0.5–2.0 |

## Dodatek 15.11.2026 (D256 T6) – karta `long_night`

**LONG NIGHT / DŁUGA NOC** (`data/fate_cards/long_night.tres`): `pact`, Czerwona Koperta, rzadkość 4, timing `hand` (gracz zagrywa na Ręce), efekt `sand_on_credit` {+3:00 piasku teraz; następne 2 Daniny +50%}; liczby `balance.json → cards.long_night_*` (ROBOCZE); gdy Danina wyłączona → `fallback_card` `handful_of_sand`. Bez Kajdan (E2). Karta spoza katalogu 48 (49. karta; zawartość Koperty ukryta, E2). Placeholdery grafiki: `card_art_demons_loan`, `chip_loan`; docelowo `icon_card_long_night`.
