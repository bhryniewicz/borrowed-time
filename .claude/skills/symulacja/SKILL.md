---
name: symulacja
description: "Proces pracy Analityka „Borrowed Time” na prawdziwej logice Godota headless (scripts/sim/headless_runner.gd, GameAPI.available_actions/decide/snapshot/advance, dziennik EventBus JSONL, --override, --meta) – pętla regresja → hipoteza → scenariusz → symulacja (≤ 10 procesów) → analiza → propozycja → weryfikacja; 8 wymagań gotowości do symulacji, format scenariusza YAML, typy scenariuszy, 9 botów i strojenie, metryki, katalog kontroli, obowiązkowe rozszerzenie silnika po każdym kamieniu (sim/KATALOG.md, sim/stan_silnika.json, regresja). Używaj na starcie każdej sesji Analityka i przy każdym pytaniu o balans, strategie, hazard, progresję."
---

# Symulacja

## Pętla pracy

```
regresja (gdy gra się zmieniła) → hipoteza → scenariusz → symulacja (≤ 10 procesów)
  → analiza → propozycja → symulacja weryfikująca → wynik w konsoli (+ raport tylko na prośbę)
```

1. **Regresja na start.** `sim/stan_silnika.json` vs gra: `git rev-parse HEAD` + `git status`, `shasum` plików `data/**`, akcje i zdarzenia w `docs/mechaniki/API.md` (i `SLOWNIK.md` §9–10), „Zrobione” w `docs/STAN.md`. Zmiana → wszystkie `sim/scenariusze/regresja/*.yaml` w trybie szybkim; w konsoli tylko różnice i nowe alarmy. Nowy element → „Rozwój silnika” niżej. Bez zmian → pomiń. (Od M13: `python3 tools/sim/regresja.py --check`.)
2. **Hipoteza** z polecenia autora albo z listy kontrolnej, z kryterium sukcesu.
3. **Scenariusz** YAML (format niżej) – piszesz sam.
4. **Symulacja**: `python3 tools/sim/sim_run.py sim/scenariusze/<plik>.yaml [--mode szybki|dokladny] [--jobs N] [--estimate]`.
5. **Analiza** vs cele D7 (skill `balans`, od M13 `sim/cele.yaml`), progi z `sim/KATALOG.md` i poprzedni wynik tej samej nazwy.
6. **Propozycja** – plik, pole, teraz → proponowane.
7. **Weryfikacja** – ten sam scenariusz z nadpisaniem; zostaje, gdy wynik lepszy i regresja bez nowych alarmów.
8. **Wynik** – konsola + `sim/wyniki/<YYYY-MM-DD>-<nazwa>/`; prośby → `KOLEJKA.md`, propozycje → `DECYZJE.md` „Propozycje”, linia w `docs/balans/LOG.md`.

Nigdy nie edytujesz `data/`, `scripts/`, `scenes/`, `tests/`, `tools/harness/`.

## Silnik

Prawdziwa logika gry w `godot --headless`. **Żadnego modelu zasad w Pythonie** – Python tylko buduje przebiegi, uruchamia Godota i liczy metryki z dziennika. Każda zmiana w grze od razu jest w symulacji.

**Runner** (Mechanik, `scripts/sim/headless_runner.gd`):
```
godot --headless --path . -s scripts/sim/headless_runner.gd -- --sim --seed=42 --lives=3 \
  --bot=random --log-events=out.jsonl --override=hourglass.start_sand=200 \
  --overrides=plik.json --meta=sim/profile_meta/nowe.json --character=condemned --circle=1
```
Pętla: `GameAPI.start_life({seed, character, circle})` → `GameAPI.advance(20)` + `bot.step()` → `life_settled`; summary JSON na stdout, kod 0. `--max-ticks` (domyślnie 24 000 = 20 min) kończy życie `max_ticks`. Od M13: `--batch=plik.json` (wiele sesji w jednym procesie, reset `Meta`/`DB`/`Rng` między nimi), `--profile`.

**Twoja część** (`tools/sim/`):

| Plik | Od | Co |
| --- | --- | --- |
| `sim_run.py` | M0 | YAML → macierz przebiegów (postać × bot × nadpisania × meta × seedy) → pula procesów → `sim/wyniki/`; porównanie z poprzednim wynikiem |
| `metrics.py` | M0 | rejestr metryk: nazwa → funkcja(dziennik, summary); od M13 też `check()` → światło wg progu z katalogu |
| `bots.md` | M0 | 9 profili: zachowanie, parametry, status |
| `regresja.py`, `tuner.py`, `raport.py`, `svg_charts.py`, `value_model.py`, `kalibracja.py`, `common.py` | M13 | regresja automatyczna, strojenie, raport, przeliczniki wartości, kalibracja z dzienników autora |

Szybkość: bez klatek; boty decydują co 20 ticków; procesów `min(10, cpu_count − 1)`; profil meta z pliku zamiast grania 20 żyć; pasek postępu i ETA. Szacunek: zmierz 3–5 pierwszych sesji, ekstrapoluj; > 10 min → mniej sesji albo pytanie do autora. Kampanie zawsze z szacunkiem przed startem. Cel wydajności (M13): życie 20 min ≤ 2 s headless.

| Tryb | Sesji na wariant | Kiedy |
| --- | --- | --- |
| szybki (domyślny) | 30–50 | regresja, duże problemy |
| dokładny | 200+ | małe różnice, hazard; tylko na prośbę |

### 8 wymagań „gotowości do symulacji” (00_przeglad §4, F12)

Obowiązują od M0. Złamane → prośba do Mechanika w `KOLEJKA.md`, element `nie do zmierzenia`.

| # | Wymaganie | Jak sprawdzasz |
| --- | --- | --- |
| 1 | Logika bez ekranu (systemy `RefCounted`) | życie headless bez żadnej sceny |
| 2 | Stały krok `TICK` z danych, `GameAPI.advance(n)` | ten sam seed + decyzje = ten sam snapshot |
| 3 | `Rng` z master seedem, strumień per system | dwa przebiegi seed 42 → identyczny dziennik; różne seedy → różne |
| 4 | Każda decyzja przez `GameAPI.decide()` | bot nie woła systemów |
| 5 | `available_actions()` z `cost`, `enabled`, `reason` | 0 odpowiedzi `not_available` dla bota |
| 6 | `EventBus.emit()` → JSONL `{t_tick, t_sand, life, name, payload}` | każde zdarzenie z `API.md` pojawia się w dzienniku |
| 7 | Nadpisania w pamięci: `--override=a.b=v`, `--overrides=json`, `DB.override_def("machines/<id>", "pole", v)` | wynik się zmienia, hashe `data/` nie |
| 8 | Meta z wejścia: `--meta=json` → `Meta.load_from_dict()` | round-trip `to_dict` |

## Scenariusze

Plik `sim/scenariusze/<nazwa>.yaml`, szablon `sim/scenariusze/_szablon.yaml`.

```yaml
nazwa: cele-schematow-sweep
hipoteza: "Cel tier II = 30 ofiar jest osiągalny przed 12:00 bez oferty w ≥ 30% żyć"
kryterium: "schematic_t2_before_720s_share >= 0.30 i life_length_s w celu D7"
typ: sweep                  # sweep | ab | macierz | kampania | stres | regresja | eksploracja
nadpisania:                 # bez '/': ścieżka w balance.json; z '/': <kategoria>/<id>.<pole> z .tres
  schematics/<id>.goal_victims: [20, 30, 40]
postacie: [condemned]
boty: [krwawy, duszny, pol-na-pol]
meta: { profil: konto-srednie }   # nowe | konto-srednie | konto-pozne | z-pliku: sim/profile_meta/<x>.json
krag: 1
tryb: szybki
seedy: auto                 # auto | [lista]
zycia_na_sesje: 1           # kampania: do_finalu | N
metryki: [life_length_s, schematic_goal_met_s]
cele: [life_length_s]
```

Ścieżki nadpisań, id postaci i elementów bierz z `docs/SLOWNIK.md` i `data/`, nie z przykładu (format kluczy potwierdź przy `sim_run.py`).

| Typ | Pytanie | Przykład |
| --- | --- | --- |
| sweep | Jak zmienia się gra, gdy jedna liczba rośnie? | Złom tier II 2/3/4/6 |
| ab | Czy zmiana pomaga? | wzór Blizn A vs B |
| macierz | Czy wszystkie kombinacje są grywalne? | postać × bot × Krąg |
| kampania | Jak wygląda cała gra? | nowe konto → wygrana Kręgu I |
| stres | Czy da się grę zepsuć? | same Wyroki, 0 ocaleń, sama Czarna Koperta |
| regresja | Czy coś się popsuło? | `sim/scenariusze/regresja/` |
| eksploracja | Czego nie przewidzieliśmy? | losowe wartości w zakresach z `data/stats.json` |

**Zestaw regresji** (`sim/scenariusze/regresja/`): po jednym małym scenariuszu na kamień (`m0_pusty`, `m2_posadzka`, …), od M11 każda postać i styl, konto wczesne i późne, krótka kampania. Zawsze szybki, całość w kilka minut.

## Boty

Boty czytają tylko `GameAPI.snapshot()` i `available_actions()`. Kod GDScript w `scripts/sim/` (domena Mechanika – zamawiasz go w `KOLEJKA.md`); Ty prowadzisz zachowanie i parametry w `tools/sim/bots.md` i `sim/boty/<profil>.json`.

| Bot | Jak gra | Od |
| --- | --- | --- |
| losowy | losowa legalna akcja (`act_chance` 0,3) – dolna granica | M0 |
| krwawy | zabija, Wyrok, buduje pod Krew i Passę | M2 |
| duszny | ocala, Pokuta, Chór, pomocnicy, Okup | M2 |
| pol-na-pol | trzyma proporcję Krew/Dusze w środku, Próba | M2–M5 |
| automation | stawia na pomocników (Kat/Spowiednik) i samoczynne Maszyny | M6 |
| hazardzista | Próby, Słój Krwi, Cewka Losu, Czarna Koperta, Drobny Druk | M8 |
| chciwy | odkłada Pieczęć/Okup, wydaje Lata na ryzyko, Ostatnia Szansa | M9 |
| ostrozny | kupuje tylko to, co bezpiecznie wydłuża życie | M9–M13 |
| nowicjusz | sensownie, ale z opóźnieniami (`delay_s` 2–6 s) i błędami (`error_rate`) | M12 |
| optymalizator | `bot_param` ze strojonymi parametrami – górna granica | M13 |

Wspólne parametry (`bot_param`, M13 §5): `reserve_sand_s`, `family_pref`, `build_when`, `crystal_to_schematic_pref`, `survivor_policy`, `hang_vs_burn`, `crowd_vs_sieve`, `envelope_policy`, `black_threshold_s`, `sign_if_seals_le`, `upgrade_policy`, `shackle_pref`, `seal_at_pct`, `tribute_when`, `perk_priority[]`, `delay_s`, `error_rate`. Priorytety kroku: wymuszone (Kajdany, ekrany) → `place_victim` → Ocaleni → Trofea → zakupy → oferty → Ręka → nic. Między życiami: `perk_carve` wg `perk_priority`.

**Strojenie** (M13, `tuner.py`): populacja 8, 4 rundy × 10 sesji, mutacja ±20%, elitaryzm 2 → `sim/boty/strojone/`. Styl, który po zestrojeniu wyraźnie bije resztę, gracze znajdą i będą grać tylko nim.

## Metryki (z dziennika JSONL)

Nazwy po angielsku, jednolite od M0 do M13; nowa metryka → tu i w `tools/sim/metrics.py`.

| Kamień | Metryki |
| --- | --- |
| M0 | `life_length_ticks`, `events_total`, `lives_ok` |
| M1 | `life_length_s`, `alarm_time_s`, `pause_time_s` |
| M2 | `blood_total`, `souls_total`, `blood_souls_ratio`, `streak_max`, `trial_survive_rate`, `machine_idle_share`, `income_per_machine_min` |
| M3 | `scars_per_life`, `lives_without_purchase`, `power_jump` (życie po/przed zakupem), `perk_share` |
| M4–M5 | `scrap_wait_share`, `crystal_choice_share`, `machine_purchase_share`, `family_share`, `schematic_goal_met_s`, `payback_s`, `workshop_saved_s` |
| M6–M7 | `survivor_choice_share`, `helper_uptime`, `alembic_dist`, `trophy_hang_vs_burn`, `crowd_vs_sieve` |
| M8 | `envelope_rarity_dist`, `envelope_value_per_currency`, `gamble_ev`, `gamble_variance`, `lives_ended_by_gamble` |
| M9 | `years_per_min`, `years_source_share`, `lives_to_win`, `time_to_win`, `unrest_stage_dist` |
| M10–M12 | `node_purchase_share`, `character_delta_pct`, `tutorial_flags_seen`, `first_life_s` |

Agregaty: mediana, IQR, min/max – per życie i per sesja.

## Lista kontrolna (gdy autor nie poda tematu)

- **Dominacja** – styl lub rodzina (Wyrok/Pokuta/Próba) wygrywa > 60%?
- **Martwe elementy** – Maszyny, perki, schematy, węzły, postacie, których zestrojony bot nie bierze (< 5%).
- **Obowiązkowe** – coś, co każdy dobry bot kupuje zawsze i najpierw.
- **Skoki mocy** – jeden zakup > 1,8× długości życia.
- **Zastoje** – > 2 życia bez zakupu perka; okresy bez sensownej decyzji.
- **Nieskończone życie** – dochód piasku ≥ odpływ przez > 60 s.
- **Hazard** – EV i rozrzut; hazard kończy < 30% runów hazardzisty; UI = kod ± 1 pp.
- **Wybory** – kryształ na schemat vs do Maszyny, Chór/Alembik/Rekrutuj, powieś/spal, Tłum/Sito, Klucz pomieszczenie/Gniazdo: żadna opcja > 80%.
- **Lata i finał** – życia do finału 15–25, udane życie 40–50 min; Kajdany odczuwalne, nie blokujące.
- **Postacie** – każda ma styl, w którym jest najlepsza; żadna najlepsza we wszystkim.
- Pełna lista alarmów: `docs/balans.md` §8.

## Rozwój silnika razem z grą (obowiązkowy po każdym kamieniu)

Co robisz po kamieniu – tabela w definicji agenta. Dla każdego nowego elementu:

1. Specyfikacja: `docs/mechaniki/<plik>.md` (sekcja „co mierzy Analityk”), `docs/perki/`, plik kamienia.
2. Wiersz w `sim/KATALOG.md`: element, co sprawdzać, metryka, scenariusz, próg alarmu, kamień, status.
3. Brak zdarzenia/akcji/pola snapshotu → Q do Mechanika, status `nie do zmierzenia`.
4. Boty: jak każdy profil używa nowej akcji z `available_actions()`; nowe parametry do strojenia (`bots.md`, `sim/boty/`).
5. Metryka w `metrics.py`.
6. Pierwszy pomiar: sweep głównej liczby + A/B z najbliższym odpowiednikiem → punkt odniesienia.
7. Mały scenariusz w `sim/scenariusze/regresja/`.
8. `sim/stan_silnika.json` (commit, `data_hashes`, `actions_known`, `events_known`, `elements`), linia w `docs/balans/LOG.md`, linia w `STAN.md`.

Element tylko w dokumentach → `czeka` (z numerem kamienia). Zasady elementu się zmieniły → kontrole `nieaktualne`, pomiar od nowa, starych wyników nie kasujesz.

Statusy: `czeka` · `papier` · `nie do zmierzenia` · `aktywne` · `nieaktualne`.

## Faza 0: papier

Dopóki runner nie działa: rachunek z `docs/balans.md`, `docs/mechaniki/`, `docs/perki/`, danych (`data/balance.json`, `data/*.tres`). Przykłady: Blizny na życie vs ceny Drzewa Blizn (772 bazowo, ≈ 1333 z dopłatami), tempo łupu tier I vs ceny Maszyn, osiągalność celów schematów, EV Kopert z wag. Rachunek krok po kroku w `podsumowanie.md`, wynik `[papier]`.

## Wynik w konsoli

```
== cele-schematow-sweep · szybki · 40 sesji/wariant · seedy 1000–1039 · commit abc123 ==
wariant      t2 przed 12:00 (udział)   life_length_s (med ± IQR)   alarmy
goal 20      0,71                      610 ± 90                    –
goal 30      0,34                      590 ± 85                    –
goal 40      0,12                      585 ± 80                    ⚠ cel tier II nieosiągalny
Werdykt: 30 zostaje (weryfikacja: 0,34 ≥ 0,30).
```

Oznaczaj źródło: `[papier]` albo `[sim]`.
