# 05 · Ofiary i Zsyp

**Stan na:** 07.11.2026 (M9: Naznaczeni P-058 H, Pokuta P-062 A) · **Kamień:** M2 (zaimplementowane: fale, rynna, pierścienie, 6 Ciężarów, 7 grzechów, wygląd) · M7 (zaimplementowane: Tłum/Sito, rzadcy Szczególni, Naznaczeni, Lata jako licznik – §11); przyzwania – M8 · **Kanon:** `../DECYZJE.md` O1–O9, O3, K4, E4, E5, L2 (Naznaczeni), D1
**Źródła:** Kolejka ofiar v3 (28.10 wieczór) §1–§4, §10; Krew i Dusze v3 2.1, 2.1a, 2.6; Lata v3 3.2–3.3; Piwnica v4 §3, §6; Koperty v2 (karty Ofiary); Koncept v2 §5; Perki §4 (gałąź Ofiary).
**Liczby robocze**, `data/balance.json → chute`, `victims`; `data/victims/*.tres`, `data/sins/*.tres`, Tłum/Sito `data/chute_upgrades.json` (M7; nie `data/chute/*.tres` – §5 nieaktualne).

---

## 1. Idea w jednym akapicie

Potępieni (`victim`) spadają **falami** przez **Zsyp** (`chute`) – rynnę w lewym końcu ściany Piwnicy – i stają przy **pierścieniach** (`ring`) w ścianie, każdy z plakietką wyceny i grzechu. Start: 2 ofiary, potem fala 2 co 12 s (D66, P-021; było 15 s – O1), 4 pierścienie. Gdy pierścienie są pełne, reszta czeka w rynnie – nic nie przepada, nie ma kary. Zsyp ma dwie ścieżki ulepszeń: **Tłum** (Krew: więcej pierścieni, szybsze fale, niższa wycena) i **Sito** (Dusze: wyższa wycena, więcej rzadkich i Lekkich, wolniejsze fale). Każda ofiara ma **Ciężar** (wycena), **grzech** (1 z 7, dopasowanie do Maszyny) i może być **rzadka** (Niewinny, 5 Szczególnych) albo **Naznaczona** (niesie lata). Gracz gra ręcznie: klik ofiary, klik Maszyny. Karty przyzwania zagrywa się na Zsyp.

---

## 2. Zasady szczegółowe

### 2.1 Zsyp i fale (O1)

| Parametr | Start | W kodzie |
| --- | --- | --- |
| Ofiary na start życia | 2 (spadają w 1. sekundzie) | `chute_initial` |
| Fala | 2 ofiary co 12 s (P-021; było 15 s) | `wave_size`, `wave_interval_s` |
| Pierścienie | 4 (co 140 px w ścianie) | `rings` |
| Pełne pierścienie | fala spada tylko w liczbie wolnych pierścieni; reszta czeka w rynnie (`chute_backlog`), pasek fali stoi (`NEXT WAVE` → `CHUTE FULL`) | `chute_backlog: int` |
| Kolejność brania | dowolna | – |
| Limit czekania | brak (poza MVP: rzadcy odchodzą po 60 s) | – |
| Pierwsza fala samouczka | jak zwykła | – |

Timer fali liczy `life_time_s` (stoi w pauzie). Gdy backlog > 0 i zwalnia się pierścień, ofiara z backlogu spada **natychmiast** (bez czekania na falę), a timer fali biegnie dalej.

### 2.2 Tłum (Krew) – ilość (O2)

| Poziom | Cena (Krew) | Pierścienie | Fala | Wycena |
| --- | --- | --- | --- | --- |
| 0 | – | 4 | 2 co 12 s (P-021) | ×1,0 |
| 1 | 40 | 5 | 3 co 13 s | ×0,9 |
| 2 | 80 | 6 | 3 co 11 s | ×0,8 |
| 3 | 160 | 7 | 4 co 9 s | ×0,75 |
| 4 | 320 | 8 | 4 co 7 s | ×0,7 |

Pełny Tłum ≈ 4× ofiar, każda warta 70% → ≈ 3× łupu. Zaprojektowany pod pomocników.

### 2.3 Sito (Dusze) – jakość (O2)

| Poziom | Cena (Dusze) | Wycena | Rzadcy (Niewinny + Szczególni łącznie) | Lekcy | Fala |
| --- | --- | --- | --- | --- | --- |
| 0 | – | ×1,0 | 5% | 30% | co 12 s (P-021) |
| 1 | 50 | ×1,2 | 8% | 35% | co 16 s |
| 2 | 100 | ×1,4 | 11% | 40% | co 17 s |
| 3 | 200 | ×1,6 | 14% | 45% | co 18 s |
| 4 | 400 | ×1,8 | 18%, Niewinni 2× częściej | 50% | co 19 s |

- Mnożniki wyceny Tłumu i Sita **mnożą się** (T2·S2 = ×1,12). Fala: przy obu ścieżkach obowiązuje **interwał Tłumu + (interwał Sita − 15)** (ROBOCZE: T2 11 s + S2 +2 s = 13 s; wielkość fali z Tłumu).
- „Lekcy X%” = przesunięcie tabeli Ciężarów: udział Lekkich rośnie kosztem Ciężkich i Średnich proporcjonalnie (ROBOCZE: przy Sicie 4: Skruszony 12, Lekki 50, Średni 20, Ciężki 12, Zatwardziały 6 → suma zwykłych = 100 − rzadcy). Pełna tabela w `data/victims/weights.tres`.
- Na ścianie widać puste mocowania z ceną kolejnego pierścienia: `RING 40`, `RING 80` (klik = zakup Tłumu). Sito kupuje się w tooltipie Zsypu (klik Zsypu → `SIFT II · 100 SOULS`).

### 2.4 Ciężary i wycena (O3) – skrót, pełne w `02`

| Ciężar | Udział (S0) | Krew / Dusze |
| --- | --- | --- |
| Skruszony | 10% | 0 / 20 (tylko Dusze) |
| Lekki | 20% | 5 / 15 |
| Średni | 32% | 10 / 10 |
| Ciężki | 25% | 15 / 5 |
| Zatwardziały | 10% | 20 / 0 (tylko Krew) |
| Niewinny | 3% (w puli rzadkich) | 60 / 60 |
| Szczególny | 2% (w puli rzadkich) | 30 / 30 |

Losowanie (`Rng.stream(&"victims")`): 1) rzadki? (5% przy S0; w tym Niewinny 3/5, Szczególny 2/5; Sito 4: Niewinni 2× częściej); 2) jeśli nie – Ciężar z tabeli poziomu Sita; 3) grzech równomiernie 1/7 (ROBOCZE; perki/Przechył poza MVP); 4) Naznaczony? (2.7); 5) wygląd `plain / mask / sack` równomiernie.

### 2.5 Grzechy (O4)

| Grzech | id | Maszyna z tagiem Grzech (MVP) |
| --- | --- | --- |
| Chciwość | `greed` | – |
| Gniew | `wrath` | – |
| Lenistwo | `sloth` | Obroża z Zegarem (Próba II) |
| Pycha | `pride` | Żelazna Panna (Wyrok II) |
| Zazdrość | `envy` | – |
| Obżarstwo | `gluttony` | – |
| Rozpusta | `lust` | Krzesło Igieł (Pokuta II) |

Dopasowanie: +50% łupu (Wyrok/Pokuta) albo +20 pkt szansy przeżycia (Próba). Grzech jest **zawsze widoczny** na plakietce (ikona; Kolejka §3: `SIN MATCH +50%` nad pasującą Maszyną). Perk Sin Revealed usunięty (D17) – węzeł w Drzewie Blizn czeka na zamiennik od projektanta perków (ROBOCZE).

### 2.6 Rzadcy (O5)

| Ofiara | id | Sprite | Znak | Wycena | Próba | Czas pracy | Pomocnik bierze? |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Niewinny | `innocent` | 32×48 (×2 = 64×96) | opaska, biała koszula, związane dłonie | 60 / 60 | bazowa; po przeżyciu zawsze Ocalony | ×1,5 | **nie** |
| Zegarmistrz | `special_clockmaker` | 32×48 | gogle, lupa, zegarek | 30 / 30 | −15 pkt | ×2 | nie |
| Kowal | `special_smith` | 32×48 | fartuch, młot | 30 / 30 | −15 | ×2 | nie |
| Lichwiarz | `special_usurer` | 32×48 | cylinder, monokl, sakiewka | 30 / 30 | −15 | ×2 | nie |
| Hazardzista | `special_gambler` | 32×48 | melonik, karty | 30 / 30 | −15 | ×2 | nie |
| Kapłan | `special_priest` | 32×48 | sutanna, różaniec | 30 / 30 | −15 | ×2 | nie |

- Zwykli: 20×32 (×2 = 40×64), `plain / mask / sack`.
- Poświata rzadkich: obrys 1 px `alarm` + 1 px ditheru `scab`, 2 klatki pulsu; plakietka z ramką `alarm`; własny dźwięk spadnięcia.
- Szczególny zabity → specjalne Trofeum (`08`); ocalony → Ocalony specjalny (czeka 30 s przy Maszynie, potem Próg) → Chór (efekt) albo Alembik; **nie** do rekrutacji.
- Wariant latowy Szczególnego (Lata 3.3, Zegarmistrz +0,25 lat/min) **nie obowiązuje** (D23) – obowiązuje Kolejka v3: Szczególni działają w Chórze i przez specjalne Trofea; Zegarmistrz w Chórze daje piasek (+0:05/min), nie lata.
- Niewinny zabity: liczy się na Wadze podwójnie.

### 2.7 Naznaczeni (O6)

| Parametr | Wartość |
| --- | --- |
| Szansa bazowa | 1% na ofiarę (ROBOCZE – M9 P-058 A zestaw H, D83; wcześniej 2% – P-043 B, a przed nim 6%) (niezależnie od Ciężaru i rzadkości – Naznaczony to flaga `marked = true` na dowolnej ofierze; ROBOCZE: rzadcy nie bywają Naznaczeni) |
| Zabezpieczenie | +0,25 pp za każdą ofiarę bez Naznaczonego, reset po pojawieniu (P-058 H; było +1 pp) – oczekiwana częstość ≈ 4,5% zwykłych ofiar |
| Znak | ikona klepsydry na plakietce, ramka `flesh` |
| Zabij (Wyrok) | +1 rok od razu (`victims.marked_kill_years`; P-058 H, było +4) |
| Zabij (Wyrok tier II+) | dodatkowo Klepsydra Naznaczonego (Trofeum bez lat od M9 – `trophies.special.marked_years` 0, P-058 H; było +2; nie da się powiesić) |
| Zabij (Próba – śmierć) | +1 rok (`victims.marked_trial_death_years`; ROBOCZE: jak Wyrok, bez Klepsydry) |
| Ocal (Próba – przeżycie) | +1 rok co 30 s × 3 raty (`victims.marked_spare_count` 3 – P-064 A, D83; P-058 H dało 2, wcześniej 6); przepada przy śmierci gracza; licznik `MARKED +1 IN 0:22 (1/3)` pod klepsydrą |
| Pokuta | **M9 P-062 A (D83):** te same raty co ocalenie w Próbie (+1 rok co 30 s × 3 – P-064 A, źródło `marked_penance`, przepadają przy śmierci); zwykły Ocalony wg tieru. Dźwignia A/B `victims.marked_penance_spare` (false = dawne „lata nie trafiają do gracza”, `outcome: lost`) |
| Wyschnięte Źródło (Ostatnie Kajdany) | Naznaczeni przestają się pojawiać |
| Krąg VI | Naznaczeni o 25% rzadsi |
| HUD | aktualna szansa widoczna w tooltipie Zsypu `MARKED 5%` |

### 2.8 Gra ręczna (O8)

1. **Klik ofiary** (przy pierścieniu): strzałka wyboru, plakietka się rozjaśnia, `selected_victim`.
2. **Maszyny odpowiadają:** wolne (`idle` z miejscem) jasna ramka; pasujący grzech `SIN MATCH +50%` / `+20`; zła Maszyna dla ofiary jednej waluty `NOTHING HERE` (ramka `alarm`); Seria z miejscem `2/3`.
3. **Klik Maszyny:** `GameAPI.decide({type:"place_victim"})`; ofiara idzie (ok. 1 s animacji; ROBOCZE: natychmiastowe przeniesienie logiczne, animacja tylko wizualna), Maszyna rusza.
4. **Anulowanie:** klik w pustą posadzkę, PPM, Esc.
5. **Przeciąganie:** równolegle w MVP (drag z pierścienia na Maszynę); po playteście zostaje lepsze.
6. Klik w Maszynę bez wybranej ofiary = dymek/Wnętrze (`03`).

### 2.9 Przyzwania z kart (E4, E5)

| Karta | Działanie na Zsyp |
| --- | --- |
| Wezwij Ciężkiego (CALL THE WICKED) | **następna ofiara z Zsypu** jest Ciężka z wyceną ×1,5 (23/8 → zaokr. 25/10); grzech losowy; plakietka `alarm` `WICKED` |
| Wezwij Niewinnego (CALL THE INNOCENT) | następna ofiara z Zsypu to Niewinny |
| Przetasuj Kolejkę (SHUFFLE THE LINE) | ofiary przy pierścieniach wracają do rynny (znikają), **od razu spada nowa fala** w liczbie wolnych pierścieni; ofiary w Maszynach bez zmian; backlog zostaje |
| Pierścień w Ścianie (ROBOCZE, poza katalogiem 48) | +1 pierścień do końca życia (Szara/Czerwona, rz. 3); nie zastępuje karty #34 Klucz – Klucz (D1) to wybór pomieszczenie / +1 Gniazdo, nie pierścień; „Pierścień” jako 49. karta poza MVP |

„Następna ofiara z Zsypu” = pierwsza ofiara następnej fali lub z backlogu (jeśli backlog > 0, pierwsza z backlogu). Dwa przyzwania naraz: kolejka FIFO.

---

## 3. Przypadki brzegowe i interakcje

- **Backlog a Przetasuj:** backlog nie jest tasowany (ofiary w rynnie już wylosowane – ROBOCZE: tak, prościej). Alternatywa: tasuje też backlog. Do testu.
- **Tłum 4 bez pomocników:** 4 ofiary co 7 s = 34/min; gracz klika max ~20/min – zamierzone (O2).
- **Pomocnik a rzadcy:** nigdy ich nie bierze; rzadki może blokować pierścień bez końca (limit czekania poza MVP). Gracz widzi puls `alarm`.
- **Rzadki a pełne pierścienie:** rzadki w backlogu spada jak zwykły, gdy zwolni się pierścień.
- **Niewinny a Zatwardziały:** rozłączne (Niewinny ma własny Ciężar).
- **Naznaczony Skruszony w Wyroku:** „nic” z łupu, ale lata (dziś +1)? **ROBOCZE: lata są zasadą zabójstwa jak +1 s → tak, `marked_kill_years` (1 od M9).** Do decyzji (zgłoszone).
- **Postęp życia ×1,25 a plakietka:** plakietka pokazuje wartość aktualną; ofiara stojąca przez tick 5:00 dostaje nową wycenę (przeliczana przy wejściu do Maszyny).
- **Sito 4 „Niewinni 2× częściej”:** w puli rzadkich 18%: Niewinny 6/7 wobec 3/5 bazowo? ROBOCZE: Niewinny = 2 × (3/5) = 1,2 udziału vs Szczególni 0,4 → Niewinny 75% rzadkich.
- **Wszystkie Maszyny zajęte, ofiara jednej waluty:** czeka; nic nie zmusza do złej Maszyny (przy grze ręcznej). Pomocnik nie bierze niepasującej (`07`).
- **Shuffle przy pustych pierścieniach:** spada pełna fala.
- **Longer Queue / Open Door (perki Ofiary):** Longer Queue = **+1 pierścień na start**; Open Door = fale 15% szybciej (interwał fali ×0,85) – D17. Pact of the Flock „1 ofiara mniej w kolejce” → −1 pierścień.
- **Richer Damned (perk):** ofiary `mask` i `sack` +20% łupu (plain bez) – wygląd ma znaczenie tylko tu.
- **Dyby** – poza MVP.

---

## 4. Na ekranie

- **Ściana** (ok. 180 px): Zsyp po lewej (okap, otwór, zjeżdżalnia, blacha ze śladem krwi); pasek fali `NEXT WAVE 0:06` (`Meter sand`), przy spadaniu `FALLING +2`, przy pełnych `CHUTE FULL · 3 WAITING` i nogi w rynnie.
- **Pierścienie** co 140 px; pod każdym ofiara (`Damned`) z plakietką (`ValueTag`: `15 / 5` + ikona grzechu + ikona klepsydry u Naznaczonego); wolny pierścień `FREE`; puste mocowania `RING 40` (klik = Tłum).
- **Tooltip Zsypu** (klik): `NEXT WAVE 0:06 · 2 VICTIMS`, `CROWD II (×0.8) · UPGRADE 160 BLOOD`, `SIFT I (×1.2) · UPGRADE 100 SOULS`, `RARE 8% · MARKED 9% · VALUE ×1.25`.
- **Klik ofiary:** tooltip `MEDIUM · WRATH · 10 BLOOD / 10 SOULS`; strzałka wyboru; Maszyny z ramką.
- **Rzadcy:** poświata, większy sprite, ramka plakietki `alarm` (Niewinny `bone`, Szczególny `flesh` wg Piwnicy v4 – ROBOCZE: Piwnica v4 ma inne kolory niż Kolejka v3; przyjmujemy Piwnicę v4: Niewinny `bone`, Szczególny `flesh`, z karty `alarm`, poświata `alarm` dla wszystkich rzadkich).
- **Karta przyzwania zagrana:** toast `CALL THE WICKED · PLAYED`, następna ofiara z plakietką `alarm` `20 · WICKED`.
- Krew ograniczona: ślad krwi na blasze – wariant `_reduced`.

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasoby | `VictimDef` (patrz `02`), `ChuteLevelDef` (`path`: `crowd/sift`, `level`, `price`, `rings_add`, `wave_size`, `wave_interval_s`, `value_mult`, `rare_pct`, `light_pct`, `innocent_mult`), `SinDef` (`id`, `name_key`, `icon`) |
| Stan | `GameState.rings: int`, `ring_slots: Array[victim_id or null]`, `chute_backlog: Array[VictimInstance]`, `crowd_level`, `sift_level`, `wave_timer_s`, `pending_summons: Array[StringName]`, `marked_pity_pp: int`, `selected_victim: int` |
| `VictimInstance` | `uid`, `def_id`, `weight_class`, `sin`, `look`, `is_rare`, `special_id`, `marked`, `from_card`, `blood_value`, `souls_value`, `arrived_t` |
| System | `ChuteSystem` (`tick`, `spawn_wave`, `drop_from_backlog`, `roll_victim`), `VictimSelect` (UI intencja) |
| Sygnały | `wave_dropped(count, backlog)`, `victim_arrived(uid, ring)`, `victim_left_ring(uid, reason)`, `chute_upgraded(path, level)`, `summon_queued(card_id)`, `summon_applied(uid, card_id)`, `line_shuffled(removed, dropped)`, `marked_spawned(uid)`, `rare_spawned(uid, kind)` |
| GameAPI | `decide({type:"upgrade_chute", path:"crowd"})`, `decide({type:"place_victim", victim_uid, instance_id})`, `decide({type:"play_card", card_uid})` |
| Dane | `data/chute/crowd_{0..4}.tres`, `data/chute/sift_{0..4}.tres`, `data/victims/weights.tres`, `data/sins/*.tres` ×7, `data/victims/special_*.tres` ×5, `innocent.tres`; `data/balance.json`: `marked_base_pct` 1, `marked_pity_pp` 0.25 (P-058 H), `marked_penance_spare` true (P-062 A), `rare_base_pct` 5 |

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwsza fala (sekunda 1 pierwszego życia) | `tutorial_seen.first_wave` | „Fresh ones. Click a sinner, then click a machine. The rest is their problem.” / „Świeżutcy. Kliknij grzesznika, potem Maszynę. Reszta to ich problem.” |
| Pierwszy raz `CHUTE FULL` | `tutorial_seen.chute_full` | „The chute's backed up. They can wait. Can you?” / „Zsyp się zatkał. Oni mogą poczekać. A ty?” |
| Pierwszy rzadki (dowolny) | `tutorial_seen.rare` | „Oh, that one's special. Your helpers won't touch him. Your call.” / „O, ten jest szczególny. Pomocnicy go nie tkną. Twoja decyzja.” |
| Pierwszy Naznaczony | `tutorial_seen.marked` | „See the hourglass on his tag? He's carrying years. Yours, once.” / „Widzisz klepsydrę na plakietce? Niesie lata. Kiedyś twoje.” |
| Pierwsza ofiara jednej waluty przy pierścieniu | `tutorial_seen.single_currency` | „Crossed-out soul. Nothing to save there – only blood. Pick the right machine.” / „Przekreślona dusza. Nie ma czego ratować – tylko krew. Wybierz dobrą Maszynę.” |
| Pierwszy klik `RING 40` | `tutorial_seen.crowd` | „More rings, more meat, cheaper meat. A butcher's bargain.” / „Więcej pierścieni, więcej mięsa, tańsze mięso. Rzeźnicki układ.” |
| Pierwsze Sito | `tutorial_seen.sift` | „Fewer, finer sinners. Patience pays in souls.” / „Mniej grzeszników, ale lepszych. Cierpliwość płaci duszami.” |

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `ring_occupancy` – średnie zapełnienie pierścieni | > 95% przez > 50% życia (gracz nie nadąża) lub < 30% (Maszyny głodują) |
| `backlog_avg` | > 6 przez > 2 min u bota z Tłumem i pomocnikami |
| `crowd_vs_sift_share` w wygranych | jedna ścieżka > 70% |
| `value_mult_effective` – realny mnożnik Tłum×Sito | T4 bez pomocników daje więcej niż T0 (Tłum za mocny bez automatyzacji) |
| `weight_distribution` vs tabela | odchylenie > 2 pp |
| `rare_rate`, `marked_rate` | odchylenie > 1 pp od celu |
| `rare_idle_s` – czas rzadkiego przy pierścieniu | mediana > 60 s (blokuje) |
| `sin_match_rate` | < 10% (grzech bez znaczenia) lub > 60% (za łatwo) |
| `summon_value` – zysk z kart przyzwania | < cena Koperty (martwe karty) |

---

## 8. Poza MVP / odrzucone

- Odprawienie ofiar – odrzucone (O9).
- Filtry Zsypu – odrzucone.
- Dyby, limit czekania rzadkich – poza MVP.
- Kolejka przy drzwiach, Hak jako bufor, przybycie co 4 s – nieaktualne.
- Przechył kolejki na start życia, Kontrakt – później.
- Perki Heavy Hearts / Penitent Queue – poza MVP.
- Karta Cudza (liścik ofiary) – poza MVP.
- Ofiary chodzące same do wolnych Maszyn (Maszyny v3 T3) – zastąpione klikaniem (O8).

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Fale, pierścienie, brak kary | O1 |
| Tłum i Sito | O2 |
| Ciężary, „nic” | O3 |
| Grzech niezależny | O4 |
| Rzadcy, sprite, automat nie bierze | O5 |
| Naznaczeni | O6, L2 |
| Maski i worki | O7 |
| Klik ofiary → klik Maszyny | O8 |
| Odrzucone: Odprawienie, Filtry, Dyby | O9 |
| Postęp ×1,25 | K4 |
| Przyzwania na Zsyp, Shuffle | E4, E5 |
| Klucz = pomieszczenie albo +1 Gniazdo (nie pierścień); Pierścień w Ścianie poza katalogiem | D1 |

---

## 10. Implementacja M2 (dopisuje Mechanik)

Decyzja gracza: **którą ofiarę wziąć i do której Maszyny** (wycena i grzech widać na plakietce). Zsyp to mechanika tła – bez pauzy, bez kary.

### 10.1 Reguły dla kodu

1. Start (`ChuteSystem.start_life`, po `life_started`): pierścieni `stat rings_start` (4), `chute.start_count` (2) ofiar od razu → `wave_fell {start: true}` → `victim_arrived` ×2 (pierścienie 0, 1); licznik fali = pełny interwał (`NEXT WAVE 0:12`).
2. `tick()` (poza pauzą): najpierw krok postępu (`VictimSystem.update_progress`) – przy zmianie wyceny ofiar przy pierścieniach i w rynnie przeliczone → `victims_revalued`. Potem: rynna niepusta i `chute.wave_timer_stops_when_full` → **licznik stoi** (ROBOCZE, Q-042); inaczej `wave_left − 1`; 0 → fala.
3. Fala: `stat wave_size` (2) ofiar losowanych do rynny (`wave_fell`) → `drain()`: dopóki jest wolny pierścień (od lewej) i ofiara w rynnie → przeniesienie (`victim_arrived`, `arrived_tick` = teraz). Rynna niepusta po `drain` → `chute_full` (raz na stan); opróżniona → `chute_drained {waited_s}`. Interwał = `s_to_ticks(wave_interval_s × wave_interval_mult)`. Rynna bez limitu w praktyce (`chute.gutter_cap` 99 – bezpiecznik).
4. `take(victim)` (akcja `place_victim`): zdejmuje z pierścienia i od razu `drain()` – następna z rynny spada natychmiast.
5. Losowanie ofiary (`VictimSystem.roll_victim`, strumień `victims`, w tej kolejności): Ciężar `pick_weighted` po `VictimDef.weight_share` (10/20/32/25/10/3, suma 1 – `DB.validate`), grzech po `SinDef.weight` (równe), wygląd po `victims.looks`/`look_weights` (`plain/mask/sack` równo; **w logice**, bo Richer Damned – `valuation_mult_masked` – zależy od wyglądu; UI nie losuje wyglądu). Rzadcy Szczególni i Naznaczeni – M7 (Niewinny już jest jako Ciężar 3%, ×1,5 czasu).
6. Wycena = `round_currency(def × 1,25^⌊life_time_s / 300⌋ × valuation_mult × [valuation_mult_masked dla mask/sack])` – plakietka pokazuje to, co wypłaci Maszyna przed premiami (F9). Przeliczana przy każdym kroku postępu i przy wejściu do Maszyny.

### 10.2 Dane i kontrakty (M2)

`VictimDef` (`id`, `name_key` `WEIGHT_*`, `weight_share`, `blood`, `souls`, `only` `""`/`blood`/`souls`, `is_rare`, `work_time_mult`, `trial_points_add`, `glow`, `special_id`, `art_id`), `SinDef` (`id`, `name_key` `SIN_*`, `icon_id`, `weight`). `balance.json → chute {start_count 2, wave_size 2, wave_interval_s 15, rings 4, gutter_cap 99, wave_timer_stops_when_full true}`, `victims {progress_mult 1.25, progress_every_s 300, looks, look_weights, masked_looks, valuation_mult 1.0, valuation_mult_masked 1.0}` (dwie ostatnie = baza statów, ścieżka do `--override` – Q-078). Staty: `rings_start`, `wave_size`, `wave_interval_s`, `wave_interval_mult`, `valuation_mult`, `valuation_mult_masked`. Zdarzenia: `wave_fell`, `victim_arrived`, `chute_full`, `chute_drained`, `victims_revalued`, `victim_placed` (`API.md` §3). Snapshot: `chute` (pierścienie, rynna, licznik).

### 10.3 Samouczek (M2)

`FIRST_WAVE` (`victim_arrived` + 2 s, ROBOCZE) – „Fresh ones. Pick one, then pick where it goes.”; `FULL_FLOOR` (`chute_full`) – „They'll wait. They have nowhere else to go.” (teksty z kamienia M2 §5 zastępują wersje z §6 tego pliku – Kustosz ujednolica).

### 10.4 Testy

`tests/unit/test_chute_system.gd` (start 2, `NEXT WAVE` = `chute.wave_interval_s` z danych (12 s = 240 ticków), fala co interwał, rynna bez strat, licznik stoi, zsunięcie po `take`, `chute_drained`, akcja `place_victim`, `wave_interval_mult`), `test_victim_system.gd` (wycena 6 Ciężarów, `only`, zaokrąglenie, ×1,25 / ×1,5625, przeliczenie na kroku, Richer Damned, strumień `victims` nie rusza `trials`), `tests/stats/test_victim_distribution.gd` (10 000: Ciężary ±1 pp, grzechy i wygląd ±1,5 pp).


## 11. Implementacja M7 (dopisuje Mechanik)

Decyzje gracza: **Tłum czy Sito** (Krew na ilość vs Dusze na jakość – `buy_crowd`/`buy_sieve`), **co z rzadkim** (zabić → specjalne Trofeum; ocalić → Szczególny w Chórze albo Alembik; pomocnik go nie weźmie) i **co z Naznaczonym** (Wyrok +1 rok od razu, Próba i Pokuta – raty 3 lat, które przepadają przy śmierci – M9 P-058 H, P-062 A, P-064 A).

### 11.1 Reguły dla kodu

1. **Losowanie Ciężaru** (`VictimSystem.roll_victim`, strumień `victims`, **jeden** `pick_weighted` jak w M2) z `share_table()`:
   - rzadcy = `rare_share()` = (`rare_pct` poziomu Sita, baza `victims.rare_pct_base` 5) + stat `rare_pct_add`, /100, clamp 0–1;
   - w puli rzadkich Niewinny waga `innocent_share_of_rare` (0,6) × `innocent_mult` Sita (×2 przy Sicie 4), Szczególni po równo reszta (1 − 0,6) → bazowo Niewinny 3%, każdy Szczególny 0,4%; przy Sicie 4: Niewinny 1,2 / 1,6 = 75% rzadkich (ROBOCZE);
   - zwykli: `VictimDef.weight_share` (O3 10/20/32/25/10) = **wagi względne** w puli zwykłych × (1 − rzadcy) → bazowo Skruszony 9,8%, Lekki 19,6, Średni 31,3, Ciężki 24,5, Zatwardziały 9,8 (ROBOCZE – tabela §2.4 sumowała się do 102%);
   - Sito „Lekcy X%”: `light_pct` = udział `victims.light_group` (Skruszony + Lekki) w puli zwykłych; przesunięcie Δ = `light_pct` − `light_pct_base` (30) pp: grupa lekka +Δ proporcjonalnie do udziałów, `heavy_group` (Średni, Ciężki, Zatwardziały) −Δ/3 każdy (ROBOCZE – kamień §2; min 0, suma puli = 1 – test).
2. **Naznaczony** (`roll_marked`, strumień `marked` – osobny, nie przesuwa `victims`): tylko zwykli (`victims.marked_rare` false – ROBOCZE); p = (`marked_base_pct` 1 + `marked_pity_pp` 0,25 × `marked_since` + stat `marked_pct_add`)/100 (M9 P-058 H; wcześniej 2 + 1); trafienie → `marked_since = 0`, pudło → +1; rzadki nie rzuca i nie rusza pity. **P-043 B (D83, ROBOCZE):** baza 6 → 2, pity bez zmian – oczekiwana częstość ≈ **8,8–9,1%** (Analityk; najdłuższa susza ≈ 26; `tests/stats/test_marked_pity.gd`: rozkład z pity ± 1 pp, susza < 40). Przy 6% było ≈ 11,6% – poza 7–9% z kamienia §11.7; rozjazd zamknięty. **M9 P-058 H (D83, ROBOCZE):** 1% + 0,25 pp → oczekiwana częstość ≈ **4,5%** zwykłych ofiar (Analityk: 3–4% wszystkich), limit suszy w teście z rozkładu = **95** (P(susza ≥ L) × liczba cykli w 10 000 < 0,001; przy 2% + 1 pp było 47).
3. **Wycena** = def × postęp × `valuation_mult` × [maska] × `value_mult` Tłumu × `value_mult` Sita (mnożą się – T1·S1 ×1,08). Zakup poziomu przelicza ofiary przy pierścieniach i w rynnie (`victims_revalued`) – plakietka = wypłata (F9).
4. **Tłum/Sito** (`ChuteSystem.upgrade`, `data/chute_upgrades.json`, poziom 0 = baza z `balance.json`): pierścienie = stat `rings_start` + (`rings` Tłumu − `chute.rings`) – nowy pierścień od razu, z rynny spada ofiara; fala = stat `wave_size` + (`wave` − `chute.wave_size`); interwał = (stat `wave_interval_s` + (`interval_s` Tłumu − 12) + (`interval_s` Sita − 12)) × stat `wave_interval_mult` (ROBOCZE, kamień §7.6; bieżące odliczanie nie jest skracane – nowy interwał od następnej fali). **Q-080:** interwały ×0,8 (bazowe 15 s → 12 s): Tłum 10,4 / 8,8 / 7,2 / 5,6 s, Sito 12,8 / 13,6 / 14,4 / 15,2 s (ROBOCZE). Ceny Tłumu = `chute.ring_prices` (40/80/160/320 – D28, `DB.validate` pilnuje zgodności).
5. **Rzadcy w Maszynie:** Szczególny 30/30, `trial_points_add` −15 (w `trial_chance` – ta sama liczba w popupie), `work_time_mult` 2; Niewinny ×1,5; przeżycie → zawsze Ocalony (K1, D98); pomocnik ich nie bierze (`HelperSystem.pick_victim`). Zabity Szczególny → zawsze specjalne Trofeum (`VictimDef.trophy_special`, bez rzutu), także w Próbie.
6. **Naznaczony w Maszynie** (`ResolveSystem`, `marked_resolved`): śmierć (Wyrok, Próba – ROBOCZE, także odbicie Słoja i „nic” złej waluty) → `YearsSystem.add_years(marked_kill_years 1 / marked_trial_death_years 1, marked_kill)`; ocalenie w Próbie → `add_stream(marked_spare_years_each 1, marked_spare_every_s 30, marked_spare_count 3 – P-064 A, marked_spare)` (czas życia, stoi w pauzie; przepada przy śmierci – `years_stream_ended {reason: death, lost}`); Pokuta (M9 P-062 A) → te same raty ze źródłem `marked_penance`, `marked_resolved {outcome: spare, family: penance, stream: true}`; przy `victims.marked_penance_spare` false → `outcome: lost` (Ocalony normalnie). Snapshot ofiary: `marked_years {kill, spare, penance}`. Wyrok tier ≥ `trophies.marked_min_tier` (2) → Klepsydra **zamiast** zwykłego rzutu Trofeum (ROBOCZE); zła waluta → bez Trofeum.
7. **Lata** (`YearsSystem` minimalny): `Run.years` (float), `add_years` → `years_changed`; bez Progu, Kajdan i wpływu na Blizny do M9 (P-025).

### 11.2 Dane i kontrakty (M7)

`balance.json → victims` (`rare_pct_base`, `innocent_share_of_rare`, `light_pct_base`, `light_group`, `heavy_group`, `marked_*`), `chute.ring_prices`; `data/chute_upgrades.json` (`crowd`/`sieve` × 4 – `--override=chute_upgrades.<path>.<poziom>.<pole>`); `data/victims/special_{clockmaker,smith,usurer,gambler,priest}.tres` (`trophy_special`); staty `rare_pct_add`, `marked_pct_add`; akcje `buy_crowd`, `buy_sieve` (`why`: `max`, `no_blood`/`no_souls`); zdarzenia `chute_upgraded`, `marked_resolved`, `years_*`; snapshot `chute.crowd_level…shares`, victim `rare_kind`, `marked_years` (`API.md` §2.2, §3, §4.1). Samouczek: `FIRST_SPECIAL_VICTIM`, `FIRST_INNOCENT`, `FIRST_MARKED`, `FIRST_CROWD`, `FIRST_SIEVE`, `FIRST_YEARS` (`data/tutorial.json`, teksty z kamienia M7 §10 – zastępują §6).

### 11.3 Rozjazdy (KOLEJKA)

- Nazwy akcji: kamień/brief `buy_crowd`/`buy_sieve` (w kodzie) vs SLOWNIK `upgrade_chute(crowd|sieve)`; Sito = `sieve` (nie `sift` z §2.3/§5).
- Tabela §2.4 (102%) → wagi zwykłych względne; Lekcy 30% przy S0 = Skruszony + Lekki.
- ~~Częstość Naznaczonych z pity ≈ 11,6%, nie 7–9% (kamień §11.7).~~ Zamknięte: P-043 B (D83) – `marked_base_pct` 2 → ≈ 9%.

### 11.4 Testy

`tests/unit/test_chute_upgrades.gd` (poziomy, AC `RING 40`, ceny, ×1,08, Niewinni ×2, udziały bazowe, `--override` poziomu), `test_rare_victims.gd`, `test_marked.gd`; `tests/stats/test_rare_distribution.gd` (5 ± 1 pp, Sito 4 18 ± 1,5, 60:40, każdy Ciężar ±1 pp od `share_table`), `test_marked_pity.gd` (częstość = wartość oczekiwana ± 1 pp, susza < limitu z rozkładu – 95 przy 1% + 0,25 pp). M9: `test_marked.gd` – Pokuta = raty (`marked_penance`), dźwignia `marked_penance_spare` false.
