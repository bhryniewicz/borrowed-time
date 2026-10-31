# M13 – Balans i symulator (pełny silnik Analityka)

**Szacunek:** 5 dni (rozłożone: część po każdym kamieniu już zrobiona; tu domknięcie) · **Gałąź:** `m13-symulator` · **Zależy od:** M12 (silnik rośnie od M0) · **Właściciel kamienia:** **analityk** (mechanik dostarcza, reszta wspiera)

---

## 1. Cel

Silnik symulacji Analityka w pełnej formie z `Analityk_plan.md` §5–10: **runner headless** gra wiele sesji w jednym procesie Godota, do 10 procesów naraz; **9 profili botów** (krwawy, duszny, pół na pół, hazardzista, chciwy, ostrożny, nowicjusz, losowy, **optymalizator**) z parametrami i **strojeniem** (prosty algorytm ewolucyjny: rundy krótkich symulacji, najlepsze parametry, mutacja); **scenariusze YAML** 7 typów (sweep, ab, macierz, kampania, stres, regresja, eksploracja); **regresja** uruchamiana automatycznie, gdy gra się zmieniła (commit + sumy `data/`), tylko różnice w konsoli; **raport HTML** offline z wykresami na prośbę („+ stwórz raport”); **kampanie do finału** (nowe konto → wygrana Kręgu I; konto średnie/późne) z szacunkiem czasu; **cele balansu (D7, zatwierdzone na teraz)** jako dane `sim/cele.yaml` (życie 1 ≈ 3–4 min, życie 10 ≈ 10–15 min, udane życie 40–50 min po 15–25 życiach, żaden styl > 60%, skok mocy ≤ 1,8×, max 2 życia bez zakupu, hazard kończy < 30% runów hazardzisty, szansa w UI = kod ± 1 pp…); **kalibracja z playtestami** (dziennik zdarzeń z gry autora → porównanie z botami → „który bot gra jak autor”, wagi); **pełny Katalog kontroli** aktywny dla całej gry; pierwsza **runda strojenia balansu** z propozycjami zweryfikowanymi drugą symulacją → `DECYZJE.md` Propozycje → autor → mechanik/projektant zmieniają dane → regresja.

## 2. Zakres

**Wchodzi:**
- `tools/sim/` (Python 3.10+, PyYAML, bez ciężkich zależności; wykresy: własny SVG inline albo `matplotlib` jeśli dostępny – **ROBOCZE: SVG własny, zero zależności poza PyYAML**):
  - `sim_run.py` – wejście: `sim_run.py <scenariusz.yaml> [--mode szybki|dokladny] [--jobs N] [--estimate] [--report]`; buduje macierz przebiegów (postacie × boty × nadpisania × meta × seedy), pakuje po K sesji na proces (`--batch=path.json` dla runnera Godota: lista sesji), uruchamia pulę procesów (`cpu_count − 1`, max 10), pasek postępu, pierwsze wyniki na bieżąco, szacunek czasu po pierwszych 3 sesjach (> 10 min → zmniejsza liczbę sesji albo pyta), zbiera `summary` JSON i JSONL, zapisuje `sim/wyniki/<data>-<nazwa>/` (`scenariusz.yaml`, `dane.csv`, `zdarzenia/*.jsonl`, `podsumowanie.md`), porównuje z poprzednim wynikiem tej nazwy.
  - `metrics.py` – rejestr ~80 metryk (wszystkie z M1–M12) jako funkcje z dziennika i summary; `value_model.py` (przeliczniki wartości: 1 Krew = x s, 1 Dusza = y s, kryształ = z – **ROBOCZE, kalibrowane z symulacji** – do EV Kopert/Lady).
  - `boty/` – parametry profili `sim/boty/<profil>.json` (progi, preferencje, opóźnienia), `tuner.py` (ewolucja: populacja 8, 4 rundy × 10 sesji, mutacja ±20%, elitaryzm 2; limit 10 procesów; zapis najlepszych do `sim/boty/strojone/<profil>-<konfig>.json`).
  - `regresja.py` – `sim/stan_silnika.json` (commit, hashe `data/`, akcje, zdarzenia) vs stan gry → jeśli zmiana → uruchamia `sim/scenariusze/regresja/*.yaml` w trybie szybkim → różnice vs poprzedni wynik → alarmy wg `sim/KATALOG.md` progów → `docs/balans/LOG.md`.
  - `raport.py` – HTML jeden plik: werdykt (światła per system), co działa, co źle (z seedem do odtworzenia), czego więcej/mniej (tabela „element / teraz / propozycja / wynik po zmianie (zweryfikowany)”), wykresy SVG (krzywa długości życia z pasmem rozrzutu, Krew/Dusze/piasek/Lata w życiu, udział Maszyn/perków/schematów, mapa cieplna postać × bot, sweep, histogram hazardu), porównanie z poprzednim raportem, metodologia; `docs/balans/raporty/<data>-<nazwa>/raport.html`.
  - `kalibracja.py` – wczytuje dzienniki z gry autora (`user://logs/*.jsonl` z `Settings.debug_log = true` – **do M13 włączany w ustawieniach: „Log for balance”**), liczy te same metryki, porównuje z każdym botem (odległość w przestrzeni metryk), zapisuje wagi `sim/kalibracja.json` (który bot ≈ gracz; raporty ważą wyniki pod ten profil).
- `scripts/sim/` (GDScript, w projekcie; **runner i `bot_base.gd` – Mechanik, boty strategii `bot_*.gd` – Analityk** od M2, D50): `headless_runner.gd` rozszerzony o `--batch` (wiele sesji w procesie, reset między sesjami: `Meta.reset()` / `load_from_dict`, `Rng.set_seed`), `bots/` 9 profili (`bot_bloody.gd`, `bot_soulful.gd`, `bot_balanced.gd`, `bot_gambler.gd`, `bot_greedy.gd`, `bot_cautious.gd`, `bot_novice.gd`, `bot_random.gd`, `bot_optimizer.gd` – optymalizator = parametryzowany bot ogólny (`bot_param.gd`) z parametrami ze strojenia), wspólny `bot_param.gd` (wszystkie decyzje przez parametry: `reserve_sand_s`, `family_pref[3]`, `build_when`, `crystal_to_schematic_pref`, `survivor_policy`, `hang_vs_burn`, `crowd_vs_sieve`, `envelope_policy`, `black_threshold_s`, `sign_if_seals_le`, `upgrade_policy`, `shackle_pref`, `seal_at_pct`, `tribute_when`, `wager`, `perk_priority[]`, `delay_s`, `error_rate`); boty czytają wyłącznie `GameAPI.snapshot()` i `available_actions()`.
- Co **mechanik musi dostarczyć** (lista braków zebrana w M12 przez Analityka): (a) `GameAPI.snapshot()` kompletny i stabilny (wszystkie liczby potrzebne botom: ceny, szanse, stany Maszyn/ofiar/pomocników, oferta, Kajdany, profil), (b) `available_actions()` z `cost` w jednolitym formacie i `expected` (np. `p_survive` dla `place_victim` do Próby), (c) brakujące zdarzenia (lista w `KOLEJKA.md`: np. `machine_idle_s` agregat, `decision_latency`), (d) `--batch` i `Meta.reset()` bez wycieków stanu między sesjami (test), (e) wydajność: życie 20 min ≤ 2 s w headless (profilowanie: `available_actions` nie przeliczane co tick – cache z inwalidacją na zdarzeniach), (f) `--override` dla pól `.tres` wszystkich kategorii, (g) `Settings.debug_log` + ścieżka logów, (h) stabilność: 1000 sesji bez crasha.
- `sim/cele.yaml` – cele D7 (zatwierdzone 29.10 na teraz) jako liczby z tolerancją; `sim/KATALOG.md` pełny (każdy element kanonu: co, metryka, scenariusz, próg); `sim/scenariusze/` biblioteka (regresja ~15, sweepy/AB/macierze/kampanie/stres/eksploracja ~30); `sim/profile_meta/` (nowe, średnie, późne, z-pliku).
- **Pierwsza runda balansu**: Analityk przechodzi listę kontrolną (dominująca strategia, martwe elementy, obowiązkowe, skoki mocy, zastoje, nieskończone życie, hazard, postacie, Lata i finał, drzewa – w tym kalibracja wykładniczych cen drzewka Maszyny (D3) i **wzór Blizn** (D6: `scars_per_minute`, `scars_per_year`, premie, rzadkie `+1` z Trofeum/Alembiku) tak, by cele D7 się domykały, kryształy/części – liczby Złomu 3/6/10 (D14c), zniżka Warsztatu −15% piasku i czy wart klucza wobec `+1 SLOT` (D14b, D1), **cele schematów 30/60 (D5b – weryfikacja: tier II osiągalny przed 12:00 bez oferty w ≥ 30% żyć; sweep 20/30/40 i 45/60/75)**, A/B każdy Pakt vs `NO PACT` na Kręgu V (D13b)) → propozycje liczbowe zweryfikowane → raport → kustosz → autor → mechanik/projektant zmieniają `data/` → regresja → iteracja (2–3 rundy w ramach M13).
- Promotor: screeny wykresów nie – ale raport HTML może służyć w materiałach dev-log (opcjonalnie).

**NIE wchodzi:** osobny model w Pythonie (nigdy), zmiany kodu/danych przez Analityka (nigdy), ML poza prostą ewolucją, GUI symulatora, symulacja „czy jest zabawne”.

## 3. Zależności

M0–M12 (silnik rósł); szczególnie M12 (release `--sim`, zapis Run nie wpływa). Narzędzia: Python, PyYAML, Godot w PATH (`GODOT_BIN`).

## 4. Mechaniki

- `../DECYZJE.md`: F11, F12, A2, A3, D7 (cele balansu zatwierdzone na teraz), D6 (wzór Blizn – Analityk), H4, M9 (żaden styl > 60%), K-cele z Krew i Dusze 5.3 (35–45 min do Progu), Perki §4 (15–17 żyć), Lata §10 (40–50 min, 15–25 żyć).
- `Analityk_plan.md` §5–11 (pętla, silnik, scenariusze, boty, katalog, wyniki, fazy) – obowiązuje w całości.
- `mechaniki/symulacja.md` (M0) rozszerzony o `--batch`, format `summary`, listę zdarzeń.

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `tools/sim/sim_run.py`, `metrics.py`, `value_model.py`, `regresja.py`, `raport.py`, `kalibracja.py`, `tuner.py`, `common.py` (parsowanie YAML, macierz przebiegów, uruchamianie Godota, zbieranie wyników), `svg_charts.py` (linie z pasmem, słupki, mapa cieplna, histogram – piksel-art styl? nie: czytelne SVG w palecie gry) | analityk |
| `tools/sim/README.md` | jak uruchamiać, formaty, jak dodać metrykę/bota/scenariusz (dla przyszłego Analityka i mechanika) |
| `scripts/sim/headless_runner.gd` (zmiana) | `--batch=path.json` (`[{seed, lives, bot, params, overrides, meta, character, circle}]`), reset między sesjami, `summary` per sesja na stdout (JSONL), `--log-dir`, `--max-ticks`, `--profile` (czas na życie) |
| `scripts/sim/bot_param.gd` + `scripts/sim/bots/*.gd` (9) | profile jako zestawy parametrów + nadpisane heurystyki (nowicjusz: opóźnienia i błędy; losowy: bez parametrów; optymalizator: `bot_param` ze strojonymi) |
| `scripts/sim/snapshot_cache.gd`? – nie: w `GameAPI` (mechanik) | cache `available_actions` z inwalidacją na zdarzeniach |
| `sim/boty/<profil>.json` (9), `sim/boty/strojone/` | parametry |
| `sim/cele.yaml` | `life_1_s: [180, 240]`, `life_10_s: [600, 900]`, `win_life_s: [2400, 3000]`, `lives_to_first_win: [15, 25]`, `max_style_share: 0.60`, `max_power_jump: 1.8`, `max_lives_without_purchase: 2`, `gambler_runs_ended_by_gamble_max: 0.30`, `ui_vs_code_odds_pp: 1`, `character_delta_pct: 0.10`, `single_years_source_max_pct_of_threshold: 0.10`, `bloody_vs_soulful_time_to_threshold_s: [2100, 2700]` |
| `sim/KATALOG.md` (pełny) | ~40 wpisów aktywnych |
| `sim/scenariusze/regresja/*.yaml` (~15: m0…m12 + każda postać + każdy styl + konto wczesne/późne + krótka kampania), `sim/scenariusze/*.yaml` (~30 bibliotecznych) | analityk |
| `sim/profile_meta/*.json` (4) | analityk |
| `sim/kalibracja.json`, `sim/stan_silnika.json` | analityk |
| `docs/balans/LOG.md`, `docs/balans/raporty/`, `docs/balans/RUNDA_1.md` (propozycje zweryfikowane → Propozycje) | analityk |
| `scripts/autoload/game_api.gd`, `settings.gd` (zmiana) | snapshot pełny, `expected` w akcjach, cache, `debug_log`; `--override` dla `.tres` | mechanik |
| `scripts/systems/*` (zmiana) | brakujące zdarzenia z listy; profilowanie i optymalizacje (bez zmiany zasad) | mechanik |
| `data/*` (zmiany po rundzie balansu) | mechanik (balance/stats), projektant (treść) – **tylko po decyzji autora** |
| `tests/sim/test_batch_isolation.gd`, `test_perf_life.gd`, `test_bots_legal_only.gd`, `test_snapshot_schema.gd` | mechanik + analityk |
| `.claude/agents/analityk.md`, `.claude/skills/symulacja/`, `.claude/skills/raport/` (za zgodą autora – A1) | aktualizacja definicji pod istniejący silnik |

## 6. Dane

`sim/cele.yaml` (D7 – zatwierdzone 29.10 na teraz), `sim/boty/*.json` (parametry startowe per profil – tabela w `tools/sim/bots.md`), `value_model.yaml` (przeliczniki ROBOCZE: Krew 1 = 1,5 s piasku-ekwiwalentu (Upust), Dusza 1 = 1,2 s (Okup), Złom 1 = 5 s (jedyna część – D14), Kwarc 60 s, Granat 150 s, Onyks 400 s, Opal 900 s, rok 1 = 30 s – kalibrowane sweepem).

## 7. Logika krok po kroku (pętla Analityka)

1. **Start sesji Analityka:** `regresja.py --check` → porównuje commit i hashe `data/`, akcje/zdarzenia z `API.md`, „Zrobione” w `STAN.md` z `stan_silnika.json` → zmiana → regresja szybka (wszystkie `regresja/*.yaml`, ~15 scenariuszy × 30–50 sesji → kilka minut) → różnice i alarmy w konsoli → `LOG.md`. Nowy element → procedura §9 planu Analityka (Katalog, metryka, bot, pierwszy pomiar, regresja, zapis).
2. **Hipoteza** (z polecenia autora albo listy kontrolnej). **Scenariusz** YAML. **Strojenie** botów dla konfiguracji (jeśli `boty` zawiera `optymalizator` lub `strojenie: true`): `tuner.py` → 4 rundy. **Symulacja** (szacunek czasu; tryb szybki 30–50 sesji/wariant, dokładny 200+). **Analiza** vs `cele.yaml` i poprzednie wyniki. **Propozycja** liczbowa. **Weryfikacja** tym samym scenariuszem z nadpisaniem. **Wynik** w konsoli + `sim/wyniki/`; raport tylko na „+ stwórz raport”; prośby → `KOLEJKA.md`; propozycje → `DECYZJE.md` Propozycje (przez kustosza).
3. **Runner Godota:** `--batch` → dla każdej sesji: `Meta.reset()`/`load_from_dict(profile)`; `DB.reset_overrides()` + nadpisania; `Rng.set_seed`; bot z parametrami; pętla żyć (`start_life` → `advance(20)` + `bot.step()` → `life_settled` → `bot.on_life_settled` → `begin_life`… aż `lives` albo `game_won`); `summary` per życie i per sesja (JSON linia na stdout); dziennik JSONL per sesja (opcjonalnie `--log-level=events|summary`).
4. **Boty:** `bot_param.step()`: co `decision_every_ticks` (szybki: 20 = 1 s; nowicjusz: `delay_s` losowe 2–6 s): `actions = legal()`; priorytety: (1) `pick_shackle` / `continue_*` (wymuszone), (2) `place_victim` wg polityki (pasujące ofiary do preferowanych rodzin; nowicjusz `error_rate` do złej), (3) Ocaleni wg `survivor_policy`, (4) Trofea wg `hang_vs_burn`, (5) zakupy gdy `sand > reserve_sand_s` i waluta: Maszyny/schematy (rodzina pref), Lada (Upust gdy `sand < low_sand_s`, Okup wcześnie u dusznego), Zsyp (`crowd_vs_sieve`), Koperty (`envelope_policy`), drzewko Maszyny (`upgrade_policy`), Haki, miejsca Chóru, kotły, pomocnicy (`hire_when`, `recruit_when`), lata (`seal_at_pct`, `tribute_when`, `wager`, `last_chance`), (6) oferty (`take_offer_if`, `sign_if_seals_le`), (7) Ręka (graj od razu / trzymaj do warunku), (8) nic. Między życiami: perki wg `perk_priority` dopóki stać; reset drzewa nigdy (poza scenariuszem). Optymalizator = `bot_param` ze strojonymi parametrami.
5. **Strojenie:** `tuner.py` → populacja 8 zestawów parametrów (start: profil bazowy ± losowe), ocena = metryka celu scenariusza (domyślnie `life_length_s` albo `years_peak` / `win_rate` w kampanii) średnia z 10 sesji × 3 seedy; 4 rundy; elitaryzm; wynik → `strojone/`; raport pokazuje „bot zwykły” i „bot zestrojony”.
6. **Metryki** z dziennika (jednolite nazwy z M1–M12), agregaty: mediana, IQR, min/max, per życie i per sesja; `value_model` do EV.
7. **Katalog kontroli:** każdy wpis ma `check()` w `metrics.py` zwracający światło (zielone/żółte/czerwone) wg progu; regresja i raport używają tych samych.
8. **Kampanie:** `typ: kampania`, `zycia_na_sesje: do_finalu | N`; szacunek czasu obowiązkowy; wynik: `lives_to_win`, `time_to_win`, krzywa; porównanie botów i postaci.
9. **Kalibracja:** autor gra z `Settings.debug_log` → `user://logs/*.jsonl` → `kalibracja.py` → metryki gracza vs boty → `kalibracja.json` (`player_like: nowicjusz 0.6, krwawy 0.3…`) → raporty ważą pod profil gracza; po każdym playteście aktualizacja.
10. **Runda balansu 1:** lista kontrolna → ≥ 10 hipotez → propozycje zweryfikowane → `RUNDA_1.md` + raport HTML → kustosz → autor decyduje → mechanik/projektant zmieniają dane → regresja → `RUNDA_2.md`…

## 8. UI / ekrany

- Brak ekranów gry. Ustawienia: `LOG FOR BALANCE` (on/off) w zakładce GAME (grafik: jeden wiersz). Raport HTML: styl w palecie gry (czytelny, nie pixel-art; grafik daje CSS tokeny – jedyne miejsce, gdzie HTML jest dozwolony, bo to **narzędzie**, nie gra).
- Konsola: paski postępu, tabele (mediana/rozrzut), kolorowe ostrzeżenia.

## 9. Grafika i animacje

- Grafik: styl raportu HTML (CSS z tokenów – `tools/sim/raport.css`), ikony świateł; wiersz ustawień. Animator: nic.

## 10. Samouczek

Brak (bot `nowicjusz` odwzorowuje nowego gracza; Analityk mierzy liczbę dymków i długość pierwszego życia – `tutorial_flags_seen_by_life`, `first_life_s`).

## 11. Zadania per agent (kolejność w tym kamieniu: analityk → mechanik → analityk → …)

1. **Analityk (lista braków):** z M12 – precyzyjna lista do `KOLEJKA.md`: zdarzenia, pola snapshotu, `expected` w akcjach, wydajność, `--batch`, `--override` dla `.tres`, `debug_log`. Szkielet `tools/sim/` i `bot_param.gd` (interfejs).
2. **Mechanik:** dostarcza wszystko z §2 „co mechanik musi dostarczyć”; profilowanie (`--profile`), cache `available_actions`, testy izolacji batch i wydajności; `symulacja.md` aktualizacja; `API.md` pełne. **Nie zmienia balansu** w tym kroku.
3. **Projektant perków:** przygotowuje `value_model` propozycję (jak wyceniać treść), listę „elementów podejrzanych” do sprawdzenia (martwe perki/karty/węzły wg intuicji) jako hipotezy dla Analityka; po rundzie 1 – zmiany treści zatwierdzone przez autora.
4. **Grafik:** `raport.css`, ikony świateł, wiersz ustawień `LOG FOR BALANCE`.
5. **Animator:** nic (dostępny do poprawek dźwięku z playtestów).
6. **Recenzent:** przegląd `tools/sim/` (Analityk nie zmienia `data/` ani `scripts/` poza `scripts/sim/` – test w harnessie: diff ścieżek), boty używają tylko `GameAPI` (grep), determinizm z `--batch` (sesja N w batchu = sesja N solo), raport bez zależności sieciowych; `docs/recenzje/M13.md`.
7. **Kustosz:** `STAN.md`, `DECYZJE.md` (Propozycje z `RUNDA_1.md` w formie tabeli dla autora: element / teraz / propozycja / dowód / ryzyko), sesja decyzyjna z autorem, `KOLEJKA.md` (zmiany danych do mechanika/projektanta po decyzjach), `docs/balans/README.md` (jak czytać LOG i raporty), brief M14.
8. **Analityk (właściciel):** `sim_run.py`, `metrics.py` (~80), `value_model.py`, `regresja.py`, `raport.py` + SVG, `tuner.py`, `kalibracja.py`, 9 botów + parametry, `cele.yaml`, pełny `KATALOG.md` (~40 wpisów z progami), ~45 scenariuszy, profile meta, **pierwsza pełna regresja całej gry**, **kampanie** (nowe konto → wygrana; 3 boty × 5 seedów; szacunek czasu), **strojenie** dla 5 postaci × 3 style, **lista kontrolna** → `RUNDA_1.md` z ≥ 10 zweryfikowanymi propozycjami + raport HTML; po decyzjach autora i zmianach danych → `RUNDA_2.md`; **kalibracja** z dzienników testu #4 (M12) i kolejnych; aktualizacja `.claude/agents/analityk.md` i skilli (za zgodą autora) pod realny silnik; `LOG.md`. **Progi alarmu:** wszystkie z `cele.yaml` i `KATALOG.md`; dodatkowo techniczne: życie 20 min > 5 s headless (wydajność), crash w 1000 sesji, niedeterminizm batch vs solo, metryka bez danych (zdarzenie nie emitowane).

## 12. Testy

- `tests/sim/test_batch_isolation.gd`: `test_second_session_starts_clean` (Meta/Run/Rng/EffectSystem/DB overrides zresetowane), `test_batch_equals_solo` (hash dzienników).
- `tests/sim/test_perf_life.gd`: `test_20min_life_under_2s` (bot krwawy, konto średnie; próg w `balance.json → sim.perf_budget_s` – ROBOCZE 2 s; ostrzeżenie zamiast błędu na wolnym CI).
- `tests/sim/test_bots_legal_only.gd`: każdy z 9 botów × 3 seedy × 2 życia: 0 wywołań `decide` zwróciło `not_available` (bot nie oszukuje); `test_novice_delays`.
- `tests/sim/test_snapshot_schema.gd`: snapshot ma wszystkie pola z `API.md` (schemat JSON w `docs/mechaniki/snapshot_schema.json`).
- `tests/stats/` (istniejące 10 000 rzutów) – przechodzą po zmianach danych z rund balansu (progi w testach czytają dane, nie literały!).
- Python: `tools/sim/tests/test_metrics.py` (metryki na syntetycznym dzienniku), `test_yaml_matrix.py` (macierz przebiegów z YAML), `test_raport_offline.py` (HTML bez zewnętrznych URL), `test_regresja_diff.py`.

## 13. Kryteria akceptacji

- [ ] `python tools/sim/sim_run.py sim/scenariusze/regresja/m2_posadzka.yaml` → wynik w konsoli w < 2 min, `sim/wyniki/…` z `podsumowanie.md`, porównanie z poprzednim.
- [ ] `regresja.py` wykrywa zmianę w `data/` (test: zmiana liczby → alarm w konsoli) i nic nie robi bez zmian.
- [ ] 9 botów działa; `tuner.py` poprawia metrykę celu bota `optymalizator` między rundą 1 a 4 na ≥ 1 konfiguracji (albo raportuje plateau).
- [ ] Kampania „nowe konto → wygrana Kręgu I” kończy się dla ≥ 1 bota w ≤ 40 życiach (albo alarm „finał nieosiągalny” z dowodem) – z szacunkiem czasu podanym przed startem i dotrzymanym ±30%.
- [ ] `+ stwórz raport` → `raport.html` offline z wszystkimi 6 typami wykresów, werdyktem, propozycjami zweryfikowanymi i porównaniem.
- [ ] `KATALOG.md` ma wpis dla każdego elementu z `DECYZJE.md` §2 (poza „poza MVP”) ze statusem `aktywny` i progiem; `cele.yaml` kompletny (D7 zatwierdzone na teraz).
- [ ] `RUNDA_1.md`: ≥ 10 propozycji liczbowych z weryfikacją; sesja z autorem odbyta; zmiany danych po decyzjach wdrożone; regresja zielona; `RUNDA_2.md` rozpoczęta.
- [ ] Kalibracja z ≥ 1 dziennikiem autora: `kalibracja.json` wskazuje najbliższy profil.
- [ ] Testy GUT i Python zielone; wydajność: życie 20 min ≤ 2 s (lub udokumentowane); 1000 sesji bez crasha; batch = solo.
- [ ] Analityk nie zmienił żadnego pliku poza `tools/sim/`, `sim/`, `docs/balans/`, `scripts/sim/` (recenzent potwierdza diffem).

## 14. Ryzyka i pułapki

- **Wydajność headless** – `available_actions` z parami ofiara×Maszyna co tick jest kosztowne; cache z inwalidacją; boty decydują co 20 ticków.
- **Wycieki stanu między sesjami** – autoloady trzymają stan; `reset()` każdego; test izolacji.
- **Strojenie zużywa czas** – limit 10 procesów i szacunek; tryb dokładny tylko na prośbę.
- **`value_model` arbitralny** – EV Kopert/Lady zależy od przeliczników; kalibrować sweepem (ile piasku bot „kupuje” za 100 Krwi w praktyce) i oznaczać w raporcie jako założenie.
- **Przestrzelenie balansu** – Analityk proponuje, autor decyduje, zmiany małe i weryfikowane; każda runda = regresja.
- **Raport HTML** to jedyny HTML w repo – wyraźnie w `tools/`, nie w grze; recenzent pilnuje, by nikt nie „przeniósł” go do gry.

## 15. Co zostawiamy na później

Symulacja „zabawy” (niemożliwa), GUI symulatora, równoległość > 10, uczenie botów poza ewolucją, kalibracja z wielu graczy (po premierze – telemetria opt-in M14; demo poza MVP, D30), automatyczne proponowanie zmian treści (projektant perków z danymi Analityka – proces, nie narzędzie).
