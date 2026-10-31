# Hazard: Ruletka, Zakład o Próbę, Czarna Koperta, Gra z Demonem, Ostatnia Szansa (`gamble`)
Status: zaimplementowana (logika M7; UI po stronie Grafika, karty/schematy/perki po stronie Projektanta)
Zakłada: D-064 (trzy gry Ruletki, zasady przez akceptację autora – zaakceptowane 2026-10-27), D-065 (stawka może zabić, marża demona), D-066 (pauza `&"gamble"`), D-067 (Ostatnia Szansa wg KONCEPT §9), D-068 (Czarna skalowana, Gra z Demonem minimalna, Lakowa z Legendarną, zakład zamyka HELP/HINDER)
Źródło: KONCEPT §5 (Ruletka), §8 (Czarna, Lakowa), §9 (hazard), §10 (GAMBLE) · PLAN M7 (AC: każda stawka pokazuje szanse i wypłatę przed potwierdzeniem; EV z danych = symulacja)

## Decyzja gracza
Gracz wybiera, czy i ile piasku zaryzykować (do całego, D-065), bo wygrana wydłuża życie, a przegrana je skraca – czasem do zera. Przy Ruletce wybiera też ryzyko (liczba naboi, ile fiolek), przy Próbie stronę, przy Ostatniej Szansie nagrodę (Blizny albo czas).

## Jak działa (dla gracza)
Ruletka to trzecia pułapka. Ofiara gra o twój piasek: w Bębnie ładujesz 1, 3 albo 5 naboi do 6 komór, w Trzech Fiolkach ofiara pije po kolei, a ty mówisz „dość”, w Kole Demona decyduje igła. Jeśli ofiara przeżyje, odchodzi wolna, a demon płaci; jeśli zginie, dostajesz Duszę i Krew, a twoja stawka przepada (odbicie). W oknie Próby możesz postawić piasek na „przeżyje” albo „zginie”. Czarna Koperta to jedna karta: ogromny zysk albo ogromna kara. Czasem demon sam proponuje grę w kości. Gdy piasek się kończy, raz w życiu możesz postawić Blizny tego życia na Ostatnią Szansę. Zawsze widzisz szanse i wypłatę, zanim potwierdzisz, a w trakcie gry klepsydra stoi.

## Reguły (dla kodu)

### Wspólne (GambleMath, `scripts/systems/gamble_math.gd`)
1. Stawka w s piasku: `stake_min = min(gamble_stake_min, floor(piasek))`, `stake_max = floor(piasek × gamble_stake_max_ratio)`. Stawka > piasek albo > max → `no_sand` / `stake_high`; < min → `stake_low`. Przy `gamble_stake_max_ratio` = 1 stawka może zabić (D-065).
2. Mnożnik wygranej = `floor2((1 − marża) / p)` (gry z jedną wygraną) albo `floor2(fair_mult × (1 − marża))` (tabele). `floor2` = w dół do 0,01 – na korzyść demona; ta sama liczba w UI i przy wypłacie. EV ≤ 1 − marża < 1. Marże mają zakres od 0,01, więc perki zbliżają EV do 1, nigdy go nie przekraczają.
3. **Rozliczenie piasku przy zamknięciu okna** (zawsze): rzut i skutki dla ofiary od razu, `bet_resolved` od razu, a zmiana piasku (`stawka × mnożnik − stawka`) w `close_*`. Dzięki temu przegrana zabijająca pokazuje wynik przed końcem życia. Przegrana emituje `backfire(stawka)`. Zamknięcie przed rzutem = brak kosztu.
4. Każde okno hazardu pauzuje `Hourglass.push_pause(&"gamble")` (D-066), także Ostatnia Szansa i Zakład w Próbie Spowiednika (D-066 ma pierwszeństwo przed D-051). Koperta-hazard (Czarna) pauzuje tym samym powodem.
5. Koniec życia i `reset()` zamykają okna **bez** rozliczenia; rozliczenie po końcu życia jest ignorowane.
6. Automaty nigdy nie obstawiają. Kolejka (etap 7) może wprowadzić ofiarę do Ruletki – gniazdo czeka na gracza.

### Ruletka (ResolveSystem, `TrapDef.Kind.ROULETTE`)
7. Okno: `open_roulette(nest)` – Ruletka z ofiarą, sprawna, po odnowieniu, brak okna Próby/Ruletki. `pull_lever` dla Ruletki zwraca false.
8. **Bęben** (`RouletteMode.DRUM`, `roulette_slots` = 6, `roulette_rounds` = [1, 3, 5]): opcja k naboi, `p = (6 − k)/6`, jeden `Rng.roll(p)`. Pusta komora = wygrana, ofiara odchodzi wolna (`victim_released`). Nabój = ofiara ginie (Dusza + Krew wg `TrapDef`, SIN MATCH Krwi), stawka przepada.
9. **Trzy Fiolki** (`VIALS`, 3 fiolki, `roulette_deadly` = 1, `roulette_rounds` = [1, 2] = punkty wypłaty): `roulette_spin` = stawka + pierwsza fiolka. Fiolka i (0..) przeżyta z szansą `(slots − deadly − i)/(slots − i)`. Po każdej przeżytej w punkcie wypłaty gracz wybiera `roulette_drink()` albo `roulette_cash_out()`; po najwyższym punkcie – wypłata automatyczna; trzeciej fiolki nie da się podać (pewna śmierć). Zamknięcie okna w trakcie serii = WYPŁAĆ. Trucizna = śmierć ofiary, stawka przepada. Cała seria = 1 użycie. Przycisk PIJ DALEJ pokazuje `vials_next_chance(nest)` – szansę przeżycia tego, co ryzykuje `roulette_drink()` (fiolki do następnego punktu wypłaty; przy [1, 2] = jedna fiolka, 1/2) – i `vials_next_mult(nest)` (Q-053; ta sama liczba, z którą rzuca `_drink`).
10. **Koło Demona** (`WHEEL`, `roulette_table` = `data/gamble/wheel.tres`): `Rng.pick_weighted` szans pól. KILL = śmierć ofiary, stawka przepada; BACKFIRE = ofiara wolna, stawka przepada; PAY = ofiara wolna, wypłata.
11. Każdy rzut zużywa 1 użycie pułapki (`TrapSystem.wear`). Ruletka nie daje Ocalałych (decyzja autora 2026-10-27 – ochrona Próby).

### Zakład o Próbę (ResolveSystem, okno Próby)
12. `trial_bet_odds(nest, side)`: `side` = `&"survives"` (p = `trial_chance`) albo `&"dies"` (p = 1 − `trial_chance`); mnożnik wg reguły 2 z `trial_bet_edge`. Kurs z **końcowej** szansy (HELP/HINDER, SIN MATCH, Spowiednik).
13. `place_trial_bet` zamraża szansę: HELP i HINDER zablokowane, Pakt (`NextTrialForceKill.block_reason` = `bet_placed`) zablokowany. Przy aktywnym Pakcie zakład zablokowany (`pact`). `cancel_trial_bet` przed rzutem – bez kosztu.
14. Rozstrzygnięcie w `pull_lever` (ten sam `Rng.roll(trial_chance)`), rozliczenie w `close_trial`. Zamknięcie bez rzutu = zakład wycofany.

### Czarna i Lakowa Koperta (EnvelopeSystem)
15. `EnvelopeDef.price_ratio > 0` (SAND): cena = `price_ratio × start_sand × envelope_cost_mult` (D-068). Zakup nie może zabić (reguła `no_sand` z `envelopes.md`), karta – tak.
16. `EnvelopeDef.gamble = true`: pauza `&"gamble"`; odkryta karta czeka (`awaiting_card`, `envelope_card_pending`) na `accept_card()` albo `redraw_card()`. Przelosowanie: `Run.stat(&"black_redraws") − Run.black_redraws_used` na życie (perk `second_draw` = +1). Przelosowana karta zostaje w Kronice bez efektu, nowa z tej samej puli i z tymi samymi szansami; `close()` przyjmuje czekającą kartę. **Przelosowanie jest płatne** (decyzja autora 2026-10-27, D-065): `redraw_cost()` s piasku przez `Hourglass.spend_sand(koszt, &"black_redraw")`, zablokowane przy piasku ≤ koszt (`redraw_block_reason` = `no_sand`).
16a. Koszt = ⌈max(`black_redraw_cost_ratio` × cena, podłoga)⌉. Podłoga = najmniejszy koszt c, przy którym EV Koperty przy optymalnej strategii z k = `black_redraws` przelosowań (V_0 = E[v], V_k = E[max(v, V_(k−1) − c)], v = `sand_value()` z `card_chances`) ≤ max((1 − `black_redraw_edge`) × cena, E[v]). Liczona na żywo, więc trzyma granicę przy każdym perku (`start_sand`, `envelope_cost_mult`, `curse_weight_mult`), posiadanych kluczach i zmianie puli. `outcome_chances`/`expected_sand` pokazują dalej jedno losowanie; `expected_sand_with_redraw` – wartość z opcją.
17. UI Czarnej: `rarity_chances`, `outcome_chances` (`good`/`bad` = karty Przekleństwa), `expected_sand` (Σ p × `CardEffect.sand_value()`), `card_chances`.
18. `EnvelopeDef.guaranteed_rarity` (Lakowa: 7): ostatnia karta losowana tylko z rzadkości ≥ gwarancji (wagi Koperty, waga 0 → 1); brak takich kart w puli → najwyższa dostępna (harness: UWAGA). UI: `guaranteed_chances`.

### Gra z Demonem (GambleSystem, minimalne zdarzenie)
19. Co `demon_game_interval_s` s czasu gry (bez pauz), od `demon_game_min_life_s` życia, do `demon_game_per_life` ofert: `Rng.roll(demon_game_chance)` → oferta (`demon_game_offered`) na `demon_game_offer_s` s czasu gry, bez pauzy. `open_demon_game` (pauza) albo `decline_demon_game` / wygaśnięcie (`demon_game_expired`). Przyjęcie tylko gdy `demon_offer_block_reason() == &""`: przy otwartym oknie decyzji (bramka `any_decision_window_open`) powód `window_open` (inne okno) / `open` (okno GambleSystem), oferta dalej odlicza (tylko w czasie gry) i wisi.
20. Kość Demona (`data/gamble/demon_game.tres`), marża `demon_game_edge`: PRZEKLEŃSTWO (stawka przepada + losowa karta CURSE z `data/cards`, równo), ODBICIE ×2, WYGRANA ×2, LAKOWA (wygrana + `EnvelopeSystem.open(&"wax")`). Przekleństwo i Lakowa działają przy zamknięciu okna, po rozliczeniu piasku. Tylko piasek (D-068); część ciała – M8.

### Ostatnia Szansa (GambleSystem)
21. Dostępna w alarmie, raz na życie (`Run.last_chance` puste), bez żadnego okna decyzji (`any_decision_window_open`: Budowa, Próba, Ruletka, Koperta, wybór klasy, okno GambleSystem; powód `window_open` / `open`); `last_chance_available(bool)` przy zmianie (także przy otwarciu/zamknięciu okien).
22. Stawka = Blizny tego życia (`LifeSystem.preview_scars()` – ta sama reguła co rozliczenie, bez mnożnika). Gracz wybiera nagrodę: `&"scars"` (wygrana: Blizny życia × `last_chance_win_scar_mult`) albo `&"sand"` (wygrana: + `last_chance_win_sand` s przy zamknięciu). Przegrana (obie): Blizny życia × `last_chance_loss_scar_mult`. Szansa `last_chance_win_chance`.
23. Mnożnik zapisany w `Run.last_chance.scar_mult` działa w `LifeSystem.settle_life` na całe Blizny życia (także zdobyte po zakładzie), **po** minimum `scars_min_per_life`, z zaokrągleniem w dół (przegrana może dać 0 Blizn; Lata zawsze). `last_settlement`: `last_chance_used`, `last_chance`, `scars_before_last_chance`.

## Stany
- Ruletka: `CLOSED → (open_roulette) → OPEN → (roulette_spin) → SPUN[Fiolki: drink/cash_out…] → DONE → (close_roulette: rozliczenie) → CLOSED`; `reset`/`life_ended` → CLOSED bez rozliczenia.
- Zakład: `NONE → (place) → PLACED → (pull_lever) → RESOLVED → (close_trial: rozliczenie) → NONE`; `PLACED → (cancel / close bez rzutu) → NONE`.
- Gra z Demonem: `IDLE → (tick, Rng) → OFFER → (open) → OPEN → (play) → PLAYED → (close) → IDLE`; `OFFER → (decline / wygaśnięcie) → IDLE`.
- Ostatnia Szansa: `UNAVAILABLE ↔ AVAILABLE (alarm, nieużyta) → (open) → OPEN → (play) → USED`.

## Wzory i liczby (ROBOCZE, marża 5% / 10%)

| Gra | Opcja | p wygranej | Uczciwie | Mnożnik | EV |
| --- | --- | --- | --- | --- | --- |
| Bęben | 1 nabój | 5/6 = 83,3% | ×1,2 | ×1,14 | 0,950 |
| Bęben | 3 naboje | 1/2 | ×2,0 | ×1,90 | 0,950 |
| Bęben | 5 naboi | 1/6 = 16,7% | ×6,0 | ×5,70 | 0,950 |
| Fiolki | wypłata po 1 | 2/3 | ×1,5 | ×1,42 | 0,947 |
| Fiolki | wypłata po 2 | 1/3 | ×3,0 | ×2,85 | 0,950 |
| Koło | 12 pól: ŚMIERĆ 5, ODBICIE 1, ×1 3, ×2 2, ×5 1 | 50% | EV 1,0 | ×0,95 / ×1,90 / ×4,75 | 0,950 |
| Zakład | przeżyje / zginie przy 40% | 40% / 60% | ×2,5 / ×1,67 | ×2,37 / ×1,58 | 0,948 |
| Kość Demona | PRZEKLEŃSTWO 1, ODBICIE 2, WYGRANA 2, LAKOWA 1 (k6) | 50% | ×2 | ×1,80 | 0,900 (piasek) |
| Ostatnia Szansa | ×2 / ×0,5 Blizn | 30% | 1/3 | ×2 / ×0,5 | 0,950 (Blizny) |
| Czarna Koperta | cena 0,5 × `start_sand` = 90 s | z tabeli rzadkości | – | karta | `expected_sand` |

**Odstępstwo od PLAN M7 (zatwierdzone przez autora 2026-10-27):** PLAN/STYL podają Bęben „3 ×2,5”. Przy 3 nabojach w 6 komorach p = 50%, więc ×2,5 daje EV 1,25 – sprzeczne z D-065 (EV < 1). Uczciwy kurs to ×2,0, w grze ×1,90 po marży. Tryby 1 (×1,2) i 5 (×6) zgadzają się z PLAN jako kursy uczciwe (w grze ×1,14 i ×5,70).

## Parametry

| Parametr | Wartość | Gdzie | Perki? |
| --- | --- | --- | --- |
| roulette_edge | 0,05 (0,01–0,3) | Balance | tak |
| trial_bet_edge | 0,05 (0,01–0,3) | Balance | tak („lepsze kursy w Zakładzie”) |
| demon_game_edge | 0,10 (0,01–0,5) | Balance | tak |
| gamble_stake_min | 10 s | Balance | tak |
| gamble_stake_max_ratio | 1,0 | Balance | nie |
| gamble_stake_step | 5 s | Balance | nie (UI) |
| black_redraws | 0 | Balance | tak (`second_draw` +1) |
| black_redraw_cost_ratio | 1,5 × cena Czarnej (ROBOCZE) | Balance | tak (min 0,5; podłoga i tak obowiązuje) |
| black_redraw_edge | 0,05 (ROBOCZE) | Balance | tak (min 0,01) |
| demon_game_interval_s / chance / offer_s / min_life_s / per_life | 60 s / 0,35 / 15 s / 45 s / 2 | Balance | tak |
| last_chance_win_chance | 0,30 (0,05–0,33) | Balance | tak (max 0,33 → EV ≤ 1) |
| last_chance_win_scar_mult / loss_scar_mult | 2,0 / 0,5 | Balance | nie |
| last_chance_win_sand | 300 s | Balance | tak |
| roulette_mode, roulette_slots, roulette_deadly, roulette_rounds, roulette_table | patrz reguły 8–10 | TrapDef (`data/traps/drum.tres`, `vials.tres`, `wheel.tres`) | nie |
| soul_yield / blood_yield / base_durability / operate_time Ruletki | 1 / 5 / 4 / 4 s | TrapDef | nie |
| outcomes (id, kind, weight, fair_mult, envelope_id) | jw. | GambleTableDef (`data/gamble/wheel.tres`, `demon_game.tres`) | nie |
| price_ratio, gamble, guaranteed_rarity | Czarna 0,5 / true / 0; Lakowa – / – / 7 | EnvelopeDef (`data/envelopes/`, Projektant) | nie |

## Zdarzenia i sygnały
Patrz `API.md` → Events (M7): `gamble_opened`, `gamble_closed`, `bet_placed`, `bet_resolved`, `backfire`, `victim_released`, `vial_drunk`, `trial_bet_changed`, `demon_game_offered`, `demon_game_expired`, `last_chance_available`, `last_chance_used`, `envelope_card_pending`, `black_redraw_used`, `blood_spent` (Q-044).

## Interakcje
Klepsydra (pauza `&"gamble"`, `add_sand`, alarm), TrapSystem (`wear`), ResolveSystem (`_kill`, SIN MATCH Krwi, nastrój demona przy śmierci), LifeSystem (`preview_scars`, `settle_life`), EnvelopeSystem (Lakowa z Gry z Demonem), Meta (Kronika), Run (`last_chance`, `black_redraws_used`). Krew ograniczona – po stronie UI (śmierć ofiary w Ruletce = te same efekty co w Wyroku).

## Przypadki brzegowe
- Przegrana całego piasku: wynik widać, życie kończy się przy zamknięciu okna.
- Piasek < `gamble_stake_min`: minimum = cały piasek.
- HELP/HINDER/Pakt po zakładzie – zablokowane (pewniak). Zakład przy Pakcie – zablokowany.
- Fiolki zamknięte w trakcie serii – wypłata za wypite.
- Gra z Demonem: oferta tylko poza pauzą i oknami; Lakowa po zamknięciu (jedna Koperta naraz – gdy inna otwarta, Lakowa przepada; zdarza się tylko przy ręcznym otwarciu Koperty w tym samym kadrze).
- Lakowa bez kart rzadkości ≥ 7 w puli (np. posiadany klucz) – najwyższa dostępna.
- Otwarte okno decyzji (Budowa, Próba – też prowadzona przez Spowiednika bez pauzy, Ruletka, Koperta, wybór klasy): oferty Gry z Demonem nie da się przyjąć (`window_open`), Ostatniej Szansy nie da się otworzyć; po zamknięciu okna oba wracają.
- Ostatnia Szansa przy 0–1 Bliznach – przegrana może dać 0 Blizn (minimum przed mnożnikiem).
- Wyjście z gry w oknie: zapis biegu nie istnieje, stawka nie była pobrana.

## Potrzeby UI (dla Grafika)
- Przed przyciskiem potwierdzenia **zawsze**: szansa w % (z `*_odds().chance` / `outcomes[].chance`) i wypłata (mnożnik + kwota `stawka × mult`), suwak stawki `GambleMath.stake_min/max/step`, powód blokady `tr("GAMBLE_BLOCK_" + reason.to_upper())`. Przycisk przyjęcia oferty: `demon_offer_block_reason()`; przycisk Ostatniej Szansy: `last_chance_block_reason()` (nowy powód `window_open`).
- Bęben: 3 tryby z szansą/mnożnikiem, komory (`ui_icon_chamber_*`); Fiolki: lista punktów wypłaty, po każdej fiolce PIJ / WYPŁAĆ; Koło: pola z `outcomes` (waga = liczba pól); wynik → ofiara ginie (krew ograniczona) albo odchodzi.
- Ekran 08: panel PLACE A BET (strona, stawka, kurs obu stron), stan zablokowanego HELP/HINDER po zakładzie.
- Czarna: tabela rzadkości + DOBRA/ZŁA + EV piasku, PRZYJMIJ / PRZELOSUJ (`redraws_left`); na PRZELOSUJ koszt `redraw_cost()` i blokada `redraw_block_reason()`; opcjonalnie EV z opcją `expected_sand_with_redraw`.
- Oferta Gry z Demonem (licznik `offer_left`), okno Kości z tabelą; Ostatnia Szansa w HUD w alarmie (`last_chance_available`), okno z `scars_now/win/lose`, `sand_win`; ekran 09 „UŻYTA” z `last_settlement.last_chance`.

## Testy
- [x] Bęben 1/3/5, Fiolki 1/2, Koło (każde pole): 10 000 rzutów pełnym przepływem, częstość ±1% od szansy z danych; EV symulacji = EV z danych (±1% albo 3 SE przy wysokiej wariancji); EV < 1 (`test_gamble_roulette.gd`)
- [x] Q-053: `vials_next_chance` = częstość przeżycia PIJ DALEJ w 10 000 serii ±1%; `vials_next_mult` = `vials_mult` następnego punktu; seria do punktu co 2 fiolki = iloczyn szans (`test_gamble_roulette.gd`)
- [x] pauza, jedno okno, piasek przy zamknięciu, odbicie, ofiara wolna / martwa, brak Ocalałych, limity stawki, all-in zabija po zamknięciu, Fiolki: zamknięcie = wypłata, auto-wypłata, reset bez rozliczenia, dane pułapek i tabel
- [x] Zakład: kurs z końcowej szansy (×2,37 / ×1,58 przy 40%), HELP/HINDER/Pakt zablokowane, stawka > piasek, rozliczenie przy zamknięciu, Spowiednik → pauza `&"gamble"`, 10 000 rzutów na stronę (`test_trial_bet.gd`)
- [x] Czarna: cena × `start_sand`, pauza `&"gamble"`, PRZYJMIJ / PRZELOSUJ raz na życie, szansa złej karty i EV piasku vs 10 000 losowań; Lakowa: 1000 otwarć zawsze z Legendarną, fallback (`test_black_envelope.gd`)
- [x] Płatne przelosowanie: koszt ≥ ratio × cena (pełne s), pobranie z powodem `&"black_redraw"`, blokada przy piasku ≤ koszt (nic nie pobrane, nie zużyte), kolejność powodów, `outcome_chances`/`expected_sand` bez zmian; EV z optymalnym przelosowaniem ≤ granicy w 36 stanach (perki, klucze, k = 1–3, minimalne ratio/marża); symulacja 10 000 pełnym przepływem = EV analityczne i ≤ (1 − marża) × cena (`test_black_redraw_cost.gd`)
- [x] Gra z Demonem: oferta po min. czasie, wygaśnięcie, limit; 10 000 rzutów ±1% na ścianę; skutki przy zamknięciu. Ostatnia Szansa: tylko alarm, raz na życie, 10 000 rzutów ±1%, +300 s, ×2 / ×0,5 w `settle_life` (`test_gamble_system.gd`)
- [x] Bramka okien: każde okno (Budowa, Próba, Ruletka, Koperta, wybór klasy, okno GambleSystem) × oferta Gry z Demonem / Ostatnia Szansa → `window_open`/`open`, oferta wisi, po zamknięciu OK; `last_chance_available` przy Budowie (`test_gamble_windows.gd`)
- [x] `AddSandScaled` (`test_effect_add_sand_scaled.gd`), `Run.spend_blood` (`test_spend_blood.gd`)

Testy GambleSystem działają z autoloadem i bez niego (`tests/fixtures/m7_world.gd` dopina instancję skryptu jako `/root/GambleSystem`).

## Otwarte pytania
- Wartości ROBOCZE (marże, interwał ofert, +300 s) – do testu autora #3 i M9.
- Warsztat (M6) wyrabia część o najmniejszym zapasie; nowe części `clockwork`/`vial` (0 na starcie) wygrywają remis z `wire` – Warsztat zacznie od rzadkich części. Do oceny w teście #3 (dźwignia: `PartDef.craft_blood` albo reguła wyboru).
