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
| Seed działa (wym. 3) | F12 | różne seedy → różne dzienniki; dodatkowo: różny przebieg bez pól `seed` | sha256 surowy + bez `seed` | `regresja/m0_pusty` | różne seedy → identyczny dziennik (surowo). Treść bez `seed` identyczna = uwaga (M0: gra nie losuje); od M2 – alarm | M0 | aktywne |
| Interfejs decyzji (wym. 4, 5) | F12, D45 | bot dostaje tylko legalne akcje | `actions_rejected` (`action.ok == false`) | `regresja/m0_pusty` | > 0 | M0 | aktywne |
| Nadpisania balansu w pamięci (wym. 7) | F12, A2 | `--override=a.b=v` zmienia wynik, `data/` nietknięte | `life_length_s` przy `time.tick_seconds` 0,05 vs 0,1; hashe `data/` przed/po | sweep ręczny 2026-10-31 | wynik bez zmian albo hash `data/` się zmienił | M0 | aktywne |
| Nadpisania definicji `.tres` (wym. 7) | F12, A2 | `DB.override_def("machines/<id>", pole, v)` z CLI runnera | – | – | brak flagi CLI | M0 (potrzebne od M2) | nie do zmierzenia (Q-019) |
| Meta z wejścia (wym. 8) | F12 | `--meta=plik` ładuje się, `to_dict` round-trip | porównanie wejście/wyjście (`lives_played` +1, reszta bez zmian) | ręcznie 2026-10-31 | pole zgubione/zmienione | M0 | aktywne |
| Wydajność headless | M13 §5 | życie 20 min gry ≤ 2 s | czas procesu (`sesje.csv` `wall_s`) | `regresja/m0_pusty` | > 2 s / 20 min gry | M0 | aktywne (M0: 0,24 s / 24 000 ticków, bot bezczynny) |

## Elementy kanonu (wchodzą z kamieniami)

| Element | Kanon | Co sprawdzać | Metryka / jak | Scenariusz | Alarm, gdy | Kamień | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Klepsydra – długość życia | F5, C4 | życie 1/5/10 w celach D7 | `life_length_s` | `regresja/m1_klepsydra` | poza `life_1_s` 180–240, `life_5_s` 360–480, `life_10_s` 600–900 | M1 | czeka |
| Nieskończone życie | F5, C3, C6 | dochód piasku vs odpływ 1 s/s | bilans piasku z dziennika | stres | dochód ≥ odpływ > 60 s | M1 | czeka |
| Pauza decyzyjna | C1, C2 | piasek stoi tylko na ekranach decyzji | `pause_time_s` (udział) | regresja | pauza > 25% życia bota | M1 | czeka |
| Alarm < 30 s | C5 | czas w alarmie | `alarm_time_s` | regresja | – (obserwacja) | M1 | czeka |
| Maszyny tier I (Wyrok, Pokuta, Próba) | M2, M11, M12, D14 | każda budowana i pracuje | `machine_idle_share`, `income_per_machine_min` | `regresja/m2_posadzka` | Maszyna bezczynna > 50% życia | M2 | czeka |
| Zsyp, fale, pierścienie | O1, D28 | posadzka nie stoi pusta | czas bez ofiar przy pierścieniach | m2 | > 20% życia bez ofiary | M2 | czeka |
| Ciężar grzechu (wycena) | O3 | rozkład 10/20/32/25/10/3%; ofiara jednej waluty w złej Maszynie = 0 | rozkład z dziennika vs dane (± 2 pp) | m2 | odchylenie > 2 pp | M2 | czeka |
| Krew i Dusze | F8, K1 | style się różnią, obie waluty potrzebne | `blood_total`, `souls_total`, `blood_souls_ratio` | macierz bot | run wygrywa jedną walutą (< 10% drugiej) | M2 | czeka |
| Passa | K2 | snowball Krwi nie dominuje | `streak_max`, udział Passy w Krwi | m2, sweep | Passa > 40% Krwi krwawego | M2 | czeka |
| Próba 50/50 (×2) | M3, D16, F9 | szansa w kodzie = w UI; EV vs Wyrok/Pokuta | `trial_survive_rate`, `gamble_ev`, `gamble_variance` | m2 (tryb dokładny) | UI ≠ kod ± 1 pp; EV Próby > EV bezpiecznych o > 10% | M2 | czeka |
| Gniazda | M4 | limit budowy | udział czasu przy pełnych Gniazdach | m2 | – (obserwacja) | M2 | czeka |
| +1 s za zabójstwo (limit 0:15/min) | C3 | limit trzyma | piasek z zabójstw / min | stres (same Wyroki) | > 15 s/min | M2 | czeka |
| Postęp życia ×1,25 co 5 min | K4 | wycena rośnie równo dla obu walut | łup/ofiarę w 5-minutówkach | m2 | – (obserwacja) | M2 | czeka |
| Waga (widok profilu runu) | K3 | profil bota zgodny z jego stylem | udział zabić/ocaleń (`KILL n%`) | m2 | krwawy < 65% Krwi / duszny < 65% Dusz | M2 | czeka |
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
