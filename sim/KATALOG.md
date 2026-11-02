# Katalog kontroli

Właściciel: Analityk. Proces dopisywania: skill `symulacja` → „Rozwój silnika razem z grą”. Przepisany od zera po pivocie (2026-10-31, M0); stary katalog: `docs/archiwum/stary_koncept_2026-10/` – nie porównujemy.

**Statusy:** `czeka` (element tylko w dokumentach; kamień = kiedy wchodzi do gry) · `papier` (rachunek z danych) · `nie do zmierzenia` (gra nie wysyła potrzebnego zdarzenia/akcji – Q do Mechanika) · `aktywne` (silnik mierzy, jest w regresji) · `nieaktualne` (zasady się zmieniły – pomiar od nowa).

**Progi** są robocze: cele D7 (skill `balans`, od M13 `sim/cele.yaml`), alarmy `docs/balans.md` §8. Nazwy elementów wg `docs/SLOWNIK.md`; metryki wg skilla `symulacja` (tabela „Metryki”) i `tools/sim/metrics.py`. „Kanon” = numer w `docs/DECYZJE.md`.

## M0 – silnik i 8 wymagań gotowości do symulacji (F12, `00_przeglad` §4)

| Element | Kanon | Co sprawdzać | Metryka / jak | Scenariusz | Alarm, gdy | Kamień | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Pętla życia headless (wym. 1) | F12 | `start_life → advance → life_settled` bez sceny, kod wyjścia | `lives_ok`, kod procesu | `regresja/m0_pusty` | kod ≠ 0; `life_started`/`life_settled`/summary ≠ `--lives` | M0 | aktywne |
| Dziennik zdarzeń (wym. 6) | F12 | JSONL istnieje i ma zdarzenia | `events_total` | `regresja/m0_pusty` | pusty dziennik | M0 | aktywne |
| Determinizm (wym. 2, 3) | F12, F11 | ten sam seed + bot = ten sam dziennik bajt w bajt | sha256 dziennika, powtórka (`determinizm: true`) | `regresja/m0_pusty` | ten sam seed → różne dzienniki | M0 | aktywne |
| Seed działa (wym. 3) | F12 | różne seedy → różne dzienniki; różny przebieg bez pól `seed` | sha256 surowy + bez `seed` | `regresja/m0_pusty`, każda regresja | różne seedy → identyczny dziennik (surowo); **od M2 także identyczna treść bez `seed` = alarm** (`seed_zmienia_gre`, domyślnie true) | M0 | aktywne (M2: 0 duplikatów w m0/m1/m2) |
| Interfejs decyzji (wym. 4, 5) | F12, D45 | bot dostaje tylko legalne akcje | `actions_rejected` (`action.ok == false`) | `regresja/m0_pusty` | > 0 | M0 | aktywne |
| Nadpisania balansu w pamięci (wym. 7) | F12, A2 | `--override=a.b=v` zmienia wynik, `data/` nietknięte | `life_length_s` przy `time.tick_seconds` 0,05 vs 0,1; hashe `data/` przed/po | sweep ręczny 2026-10-31 | wynik bez zmian albo hash `data/` się zmienił | M0 | aktywne |
| Nadpisania definicji `.tres` (wym. 7) | F12, A2 | `kat/id.pole` w `nadpisania` → `--override` z `/` → `DB.try_override_def` (Q-019a) | kod wyjścia; `def_overrides` w summary; zmiana wyniku | test negatywny 2026-10-31; **pozytywny 2026-11-02**: `machines/sand_cage.work_time_s` 6 → 5 (`m2/m2_klatka_ab`: `idle_share` 0,53 → 0,59) | nadpisanie po cichu ignorowane albo trafia do `balance` | M1 | aktywne |
| Nadpisanie poza granicami statu | F12 | `--override` poza `min`/`max` z `stats.json` jest przycinane | pole `clamped` w summary runnera (Q-034a, M2) → alarm `PRZYCIĘTE NADPISANIE` w `sim_run.py` | każdy scenariusz | `clamped` niepuste | M1 | aktywne (od M2 automatycznie) |
| Meta z wejścia (wym. 8) | F12 | `--meta=plik` ładuje się, `to_dict` round-trip | porównanie wejście/wyjście (`lives_played` +1, reszta bez zmian) | ręcznie 2026-10-31 | pole zgubione/zmienione | M0 | aktywne |
| Wydajność headless | M13 §5 | życie 20 min gry ≤ 2 s | czas procesu (`sesje.csv` `wall_s`) | `regresja/m0_pusty`, `m1_klepsydra_brzegi` (`start_sand` 600 × `rate` 0,5) | > 2 s / 20 min gry | M0 | aktywne (M0: 0,24 s / 24 000 ticków, bezczynny; M1: 0,46 s / 20 min gry, losowy, 8 procesów naraz) |
| Samouczek raz na grę | M1 §10 | flaga `tutorial_shown` nie powtarza się między życiami | `tutorial_repeats` (sesja), `tutorial_flags_seen` | `regresja/m1_klepsydra` (3 życia; od M2 bot `bezczynny`) | `tutorial_repeats` > 0 | M1 | aktywne |

## Elementy kanonu (wchodzą z kamieniami)

| Element | Kanon | Co sprawdzać | Metryka / jak | Scenariusz | Alarm, gdy | Kamień | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Klepsydra – życie = piasek startowy | F5, C4 | bot, który nie rusza piasku, żyje dokładnie `start_sand` | `life_length_s`, `life_vs_start_sand_s` | `regresja/m1_klepsydra` (**od M2 bot `bezczynny`** – losowy buduje i zabija), sweep `m1_start_sand_sweep` | `life_length_s` ∉ [179, 181] przy 180; `life_vs_start_sand_s` ∉ [−1, 1] | M1 | aktywne |
| Klepsydra – długość życia vs cele D7 | F5, C4, D7 | życie 1/5/10 w celach D7 | `life_length_s` wg numeru życia (`cele: [life_length_s]`) | `regresja/m1_klepsydra`, `regresja/m2_posadzka` | poza `life_1_s` 180–240 – **tylko logowane** (M2: krwawy 189,5 w celu, duszny 161 i losowy 85,5 poza) | M1 | aktywne (logowane) |
| Nieskończone życie | F5, C3, C6 | dochód piasku vs odpływ | `sand_net_rate_60s` (najwyższa zmiana piasku w oknie 60 s bez pauzy, s/s; sam odpływ = −rate) | `regresja/m1_klepsydra`, `regresja/m2_posadzka`; stres `m2/m2_passa` (3 Klatki, fala 4/9 s) | ≥ 0 (dochód ≥ odpływ przez 60 s) | M1 | aktywne (M2: max −0,75 w stresie, −0,85 krwawy) |
| Źródła piasku | C3, C6, E2 | skąd gracz ma czas | `sand_added_by_source.<źródło>`, `sand_removed_by_source.<źródło>` | regresja; `m1_debug_stres` (kontrola metryki) | M1: dodany piasek bez akcji (`total` > 0 u bota losowego); od M2: jedno źródło > 50% dodanego (obserwacja) | M1 | aktywne |
| Pauza decyzyjna | C1, C2 | piasek stoi tylko na ekranach decyzji | `pause_total_s` (= `pause_time_s`); sprawdzone: `life_length_s − life_time_s − pause_total_s` = 0 (`m1_debug_stres`, 10/10) | `regresja/m1_klepsydra` | > 0 u bota, który nie pauzuje; od M2: pauza > 25% życia bota | M1 | aktywne |
| Alarm < 30 s | C5 | alarm raz przed końcem, czas w alarmie | `alarm_count`, `alarm_before_sand_out`, `alarm_time_s` | `regresja/m1_klepsydra` | `alarm_count` ≠ 1 albo brak `alarm_started` przed `sand_out` (bot bez źródeł piasku); `alarm_time_s` – obserwacja | M1 | aktywne |
| Odświeżanie piasku (`sand_changed`) | M1 §5 | HUD dostaje `flow` co 0,25 s | `sand_changed_per_s` | `regresja/m1_klepsydra` | ∉ [3,9; 4,1] | M1 | aktywne |
| Efekty czasowe (`effect_added/removed`), Zatrzymana Klepsydra (`sand_stopped/resumed`), limit +1 s (`kill_bonus_capped`) | D54, C3 | czas trwania, nakładanie | z dziennika | od M2/M3/M8 | – | M1 (zdarzenia), użycie M2–M8 | czeka (zdarzenia są w API, gra ich jeszcze nie wysyła w życiu bota) |
| Bot strategii kończy życie i gra swoją walutą | M2 §11, K3 | krwawy/duszny/losowy kończą życia; krwawy ≥ 65% Krwi, duszny ≥ 65% Dusz (pula), zła waluta krwawego ≤ 10% | `lives_ok`, pule `blood_total / loot_total`, `wrong_currency_count / victims_processed` | `regresja/m2_posadzka` (3 boty × 10 seedów, determinizm) | pula poza progiem; > 0 odrzuconych akcji | M2 | aktywne (0,87 / 0,16 / 0,05) |
| Życie krwawego (Krew nie kupuje czasu do M4) | M2 §11, C3 | 180 s − budowa + zabójstwa | `life_length_s` (krwawy) | `regresja/m2_posadzka` | < 185 albo > 260 s | M2 | aktywne (189,5 ± 1,5) |
| Maszyny tier I – bezczynność | 03 §7, M2 | Maszyny nie stoją przy podaży Zsypu | `idle_share` (= `machine_idle_share`; czas w `idle` / czas istnienia) | `regresja/m2_posadzka` (logowane), `m2/m2_posadzka_fala12` (kontrola) | > 0,50 | M2 | aktywne – **żółte**: krwawy 0,53, duszny 0,48 przy fali 2/15 s (propozycja P-A01) |
| Maszyny tier I – dochód | 03 §7 | łup na minutę istnienia Maszyny | `income_per_machine_min.<def>` | `m2/m2_klatka_ab` | – (punkt odniesienia; tier II < tier I ×1,3 od M5) | M2 | aktywne (Klatka 92 / min, Skrzynia u krwawego 19 / min) |
| Klatka z Piaskiem 6 s vs 5 s | M2 §11 | czy cykl Maszyny jest wąskim gardłem | `loot_per_min`, `idle_share` | `m2/m2_klatka_ab` | – | M2 | aktywne (łup bez zmian 114,8 = 114,8; wąskim gardłem jest Zsyp) |
| Zsyp, fale, pierścienie | O1, D28 | posadzka nie stoi pełna; Maszyny nie głodują | `chute_full_s`, `chute_full_share`, `victims_per_min`, `victim_wait_s_mean`, `waves_fallen` | `regresja/m2_posadzka`, sweep `m2/m2_fale_sweep` (interwał 9/12/15/18 × rozmiar 1–4) | `chute_full_share` > 0,25 (krwawy, duszny) | M2 | aktywne (baza 0; > 0,25 dopiero przy 4/9 s) |
| Ciężar grzechu – rozkład | O3 | 25/32/20/10/10/3% | pula `weight_count.<w> / victims_arrived` | `m2/m2_proba_10k` (n = 14 081) | odchylenie > 1 pp (katalog 05 §7: 2 pp) | M2 | aktywne (max 0,76 pp – light 20,76%) |
| Zła waluta (`+0 ⊘`) | O3, 02 §7 | ofiara jednej waluty w złej Maszynie | `wrong_currency_count`, `wrong_currency_share` (= `nothing_rate`) | `regresja/m2_posadzka` | krwawy > 10% ofiar; nowicjusz > 15% (M12) | M2 | aktywne (krwawy 5,0%) |
| Krew i Dusze | F8, K1 | style się różnią; łup na minutę | `blood_total`, `souls_total`, `blood_share`, `blood_per_min`, `souls_per_min`, `loot_per_min`, `currency_by_source.<waluta>.<źródło>` | `regresja/m2_posadzka`, `m2/m2_rodziny` | run wygrywa jedną walutą (< 10% drugiej) – od M4 (wydatki) | M2 | aktywne (punkt odniesienia) |
| Passa | K2, 02 §7 | Passa rośnie, ale nie snowball | `streak_max`, `streak_time_share` (czas z Passą ≥ 2) | `m2/m2_passa` | baza: `streak_max` ≤ 1 = **martwa** (żółte); Passa > 15 przez > 50% czasu = snowball | M2 | aktywne – **żółte**: przy 2/15 s `streak_max` 1 niezależnie od liczby Klatek (podaż 1 ofiara / 7,5 s > okno 4 s); przy 4/9 s i 3 Klatkach 20 przez 73% życia |
| `resolve.round_mode` | Q-042 | wpływ zaokrąglenia | `loot_per_min` nearest/up/down | `m2/m2_round_mode` | – (obserwacja) | M2 | aktywne (baza 0%; przy Passie 20: up +8%, down −6%) |
| Próba 50/50 – szansa UI = kod | M3, D16, F9 | `trial_resolved.p_survive` (= `preview.p_survive`) vs częstość | pula `(trial_survived − trial_p_sum) / trial_count` | `m2/m2_proba_10k` (n = 13 788); w regresji ± 3σ per bot | > 1 pp (stres); > 3σ (regresja) | M2 | aktywne (+0,20 pp, 1σ 0,43 pp) |
| Próba – EV vs Wyrok/Pokuta | M3, K1, 03 §7 | EV Próby = Krew + Dusze (×2 przy 50%) | `loot_per_min` bot `proba` vs krwawy/duszny przy tej samej inwestycji | `m2/m2_rodziny`, `m2/m2_proba_mnoznik` | EV Próby > EV bezpiecznych o > 10% | M2 | aktywne – **czerwone**: 204,7 vs 114,8 / 98,8 łupu/min (1,78× / 2,07×); ×1,5 → 1,56× (KOLEJKA, decyzja po M4) |
| Gniazda | M4 | limit budowy | udział czasu przy pełnych Gniazdach | m4 | – (obserwacja) | M2 / M4 | czeka (boty M2 budują 1–3 Maszyny przy 4 Gniazdach – limit nie działa) |
| +1 s za zabójstwo (limit 0:15/min) | C3 | limit trzyma | `kill_bonus_s` / min, `kill_bonus_capped` | stres `m2/m2_passa` (3 Klatki, 4/9 s) | > 15 s/min | M2 | aktywne (max 15,0 s/min) |
| Postęp życia ×1,25 co 5 min | K4 | wycena rośnie równo dla obu walut | łup/ofiarę w 5-minutówkach | m2 stres (życie > 5 min) | – (obserwacja) | M2 | czeka (życia botów M2 < 5 min; metryka – M3) |
| Grzech (dopasowanie, `SIN MATCH`) | M10, O4, 05 §7 | udział dopasowanych | `sin_match_rate` | m2 | < 10% lub > 60% | M2 / M4 | czeka (tier I bez grzechu – w M2 zawsze 0; kryształy M4) |
| Chór-zaślepka (+5 Dusz / 20 s) | P2 | Ocaleni z Próby | `survivors`, `currency_by_source.souls.choir` | `m2/m2_rodziny` | – (M6) | M2 | aktywne (punkt odniesienia: bot proba 3 Ocalonych / życie) |
| Waga (widok profilu runu) | K3 | profil bota zgodny z jego stylem | `blood_share`, summary `scales` | `regresja/m2_posadzka` | krwawy < 65% Krwi / duszny < 65% Dusz (pula) | M2 | aktywne |
| Wzór Blizn | D6, B4, F6 | dobre życie ≈ 80–90 Blizn; drzewo w 15–17 dobrych życiach | `scars_per_life` | kampania 3 życia, sweep wzoru | poza 80–90; drzewo < 15 / > 17 życiach | M3 | czeka |
| Drzewo Blizn (34 perki, +1/perk, reset) | B2, B3, D17, D18, D19, D20 | martwe / obowiązkowe perki, zastoje | `perk_share`, `lives_without_purchase`, `power_jump` | kampania | perk < 5%; > 2 życia bez zakupu; skok > 1,8× | M3 | czeka |
| Kryształy (Kwarc, Granat, Onyks, Opal) | M7, M8, D8k | „na schemat czy do Maszyny” jest wyborem | `crystal_choice_share` | ab | jedna opcja > 80% | M4 | czeka |
| Złom (jedyna część) | D14, D14c, M5 | czekanie na części | `scrap_wait_share` | m4 | bot czeka > 25% życia | M4 | czeka |
| Lada Demona – Upust, Okup, Szał, Łaska, najem | C6, Z6, D8b | czas kupiony vs koszt; limit Okupu −15% | `payback_s`, udział zakupów Lady | m4, sweep | Okup > −15%; jedna pozycja > 80% zakupów | M4 | czeka |
| Zaplecze: Złomowisko | Z3 | zwrot 60 Krwi + 15 Dusz | `payback_s` | m4 | zwrot > 50% życia | M4 | czeka |
| Warsztat (−15% piasku na budowę) | D14b | oszczędność w długich życiach | `workshop_saved_s` | ab | < 0:30 w życiach > 8 min | M4 | czeka |
| Klucz: pomieszczenie albo +1 Gniazdo | Z4, D1 | żadna opcja nie dominuje | udział wyborów | ab | jedna opcja > 80% | M4 | czeka |
| Kaplica – Pokój Ofiary | Z5, D19, D26 | karty części ciała opłacalne, kara odczuwalna | czas zyskany vs strata (Oko: Okup ×0,5) | ab | karta < 5% albo > 95% | M4 | czeka |
| Danina, Krwawa Godzina (Krew → Lata) | Z7, L2 | jedno źródło ≤ 10% Progu | `years_source_share` | m9 | > 10% Progu z jednego źródła | M4 / M9 | czeka |
| Schematy: cele 30/60 | S2, D5, D5b | tier II przed 12:00 bez oferty | `schematic_goal_met_s` | sweep 20/30/40 i 45/60/75 | tier II przed 12:00 w < 30% żyć | M5 | czeka |
| Oferta demona (5. min, co 10 min) | S3, D4 | pomija cel, nie jest obowiązkowa | udział schematów z oferty | m5 | oferta > 80% zakupów tier II | M5 | czeka |
| 12 Maszyn serii B, koszt każdej sztuki | M9, M13, D15 | każda kupowana, żadna dominująca | `machine_purchase_share`, `payback_s` | macierz | < 5% (martwa) albo zawsze pierwsza | M5 | czeka |
| Rodziny Wyrok / Pokuta / Próba | M2 | żadna nie dominuje | `family_share` | macierz bot × postać | > 60% wygranych | M5 | czeka |
| Złom w cenach tier II/III (3/6/10) | D14d | brak blokady | `scrap_wait_share` | sweep | > 25% życia | M5 | czeka |
| Tagi Seria i Grzech | M10, O4 | dopasowanie grzechu się opłaca, nie dominuje | udział dopasowanych | m5 | – (obserwacja) | M5 | czeka |
| Ocalony: Chór / Alembik / Rekrutuj | P1, P4 | żadna opcja > 80% | `survivor_choice_share` | ab | > 80% | M6 | czeka |
| Chór (+5 Dusz/20 s, miejsca) | P2, D10 | liniowe skalowanie Dusz | Dusze z Chóru / min | m6 | Chór > 70% Dusz | M6 | czeka |
| Alembik (tabela losowań) | P3 | rozkład wyników = tabela | `alembic_dist` (± 2 pp, tryb dokładny) | m6 | odchylenie > 2 pp | M6 | czeka |
| Pomocnicy Kat / Spowiednik | P5, P6, D16, D22 | opłacalność, `WAITING` | `helper_uptime` | bot automation | uptime < 40%; automation > 60% wygranych | M6 | czeka |
| +1 Blizna z Onyksu/Opalu i specjalnego Trofeum (50%) | D6, D6b | „bardzo rzadko” | udział tych Blizn w `scars_per_life` | ab 0/50% | zmienia krzywą Blizn > 10% | M6 / M7 | czeka |
| Trofea: powieś (+5% Krwi) vs spal (+0:20) | Z1 | oba wybory żywe | `trophy_hang_vs_burn` | ab | jedna opcja > 80% | M7 | czeka |
| Specjalne Trofea Szczególnych | Z2, D23 | efekt po spaleniu | wartość w s piasku | m7 | – (obserwacja) | M7 | czeka |
| Rzadcy: Niewinny, Szczególni | O5, P2, D10, D23 | częstość, wartość w Chórze | udział, wkład w łup | m7 | – (obserwacja) | M7 | czeka |
| Zsyp: Tłum vs Sito | O2, D28 | obie ścieżki żywe | `crowd_vs_sieve` | ab | jedna ścieżka > 80% | M7 | czeka |
| Koperty (Szara, Czerwona, Popielata, Czarna, Drobny Druk) | E1, E2, D8a, D8g, D8h | rozkład vs wagi, wartość na walutę | `envelope_rarity_dist`, `envelope_value_per_currency` | m8, tryb dokładny | rozkład ≠ wagi > 2 pp; jedna Koperta > 80% | M8 | czeka |
| Karty Losu (48) | E3, E6, D8e, D8f | martwe / dominujące karty | udział i wartość kart | m8 | karta zła kończy życie (Przekleństwo zostawia 0:05) | M8 | czeka |
| Ręka (2 sloty, max 3) | E4, D8i, D18 | pełna Ręka nie blokuje | czas z pełną Ręką | m8 | – (obserwacja) | M8 | czeka |
| Hazard (Próba, Słój Krwi, Cewka Losu, Czarna Koperta, Drobny Druk) | M3, E1, F9 | EV i rozrzut; hazard nie zabija runów | `gamble_ev`, `gamble_variance`, `lives_ended_by_gamble` | bot hazardzista | hazard kończy ≥ 30% runów hazardzisty; UI ≠ kod ± 1 pp | M8 | czeka |
| Perki Hazardu (Cheap Envelopes, Free Reroll, Wax Seal) | E7 | opłacalność | `perk_share` | m8 | < 5% | M8 | czeka |
| Lata – źródła i tempo | F7, L2, O6 | życia do finału 15–25, udane życie 40–50 min | `years_per_min`, `years_source_share`, `lives_to_win`, `time_to_win` | kampania | poza celami; źródło > 10% Progu | M9 | czeka |
| Naznaczeni (6% + ochrona przed suszą) | O6 | częstość i lata | udział Naznaczonych, lata z nich | m9 | – (obserwacja) | M9 | czeka |
| Niepokój i Kajdany (25/50/75/90%) | L4, D31 | odczuwalne, nie blokujące | `unrest_stage_dist`, wpływ na `life_length_s` | kampania | Kajdany skracają życie > 30% | M9 | czeka |
| Pieczęć (5 lat), Zerwanie (12), Ostatnia Szansa (12) | L3, D24, D25, C5 | opłacalność wydatków Lat | udział wydatków, uratowany czas | bot chciwy | wydatek < 5% albo > 95% | M9 | czeka |
| Scena Demona i finał | L1, D11 | drugie dojście kończy grę | `lives_to_win` | kampania | – | M9 | czeka |
| Kręgi (7) | L5 | Próg 100…250, zasada na Krąg | `time_to_win` per Krąg | kampania | Krąg nieosiągalny | M9 | czeka |
| Nastrój Demona | W3 | zgodny z profilem runu | rozkład nastroju vs Waga | m9 | – (obserwacja) | M9 | czeka |
| Pakty Drzewa Blizn (Krąg V) | B2, L5, D13 | wybór Paktu żywy | udział Paktów | macierz | Pakt > 80% | M9 / M11 | czeka |
| Drzewko Maszyny (70 węzłów, ceny `10 × 1,6^k`) | U1, U2, D3, D3b | brak martwych/obowiązkowych węzłów | `node_purchase_share` | sweep ceny | węzeł < 5% albo zawsze pierwszy | M10 | czeka |
| Postacie (5) | H1–H4, D22, D22b | ±10% od Skazańca; każda ma swój styl | `character_delta_pct` | macierz postać × bot | > ±10%; postać najlepsza we wszystkim | M11 | czeka |
| Odblokowania postaci | H3 | tempo odblokowań | życie odblokowania | kampania | – (obserwacja) | M11 | czeka |
| Samouczek, pierwsze życie | T1, T2 | pierwsze życie ok. 3 min, flagi widziane | `tutorial_flags_seen`, `first_life_s` | bot nowicjusz | `first_life_s` poza 150–240 | M12 | czeka |
| Regresja na buildzie eksportowym | – | te same wyniki co w edytorze | porównanie `regresja/*` | regresja | różne dzienniki | M14 | czeka |

## Poza MVP (nie mierzymy)

Ruletka o lata i zakłady (D9, D49, M3), wymiana Krew ↔ Dusze (K5), Legendarne Maszyny (M14), Serce Demona (M15), Kuźnia i Kostnica (S6), strefy Wagi i pokoje Ołtarz/Rzeźnia/Cele/Konfesjonał (K3), Koperty Lakowa i Cudza (E1), perki z zakładami (D2) – `docs/POZA_MVP.md`.
