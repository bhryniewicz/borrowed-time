# Boty Analityka – profile

Bot widzi grę **tylko** przez `GameAPI.available_actions()`, `GameAPI.snapshot()` i zdarzenia `EventBus`; decyduje przez `GameAPI.decide({id, params})`; losuje własnym `self.rng` (nie `Rng` gry). Krok bota: raz na sekundę gry (`docs/mechaniki/symulacja.md` §2).

Kod: `scripts/sim/bot_random.gd` i `bot_base.gd` – Mechanik; boty strategii `scripts/sim/bots/bot_<id>.gd` – Analityk od M2 (D50). Parametry strojone: `sim/boty/<profil>.json` (od M2), zestrojone: `sim/boty/strojone/` (M13). `tools/sim/sim_run.py` mapuje nazwę profilu (YAML `boty:`) na `--bot=<id>`.

| Profil (YAML) | `--bot=` | Jak gra | Parametry | Od | Status |
| --- | --- | --- | --- | --- | --- |
| `losowy` | `random` | z prawdopodobieństwem `act_chance` losowa legalna akcja – dolna granica | `act_chance` 0,3 (`# ROBOCZE`, w kodzie Mechanika) | M0 | **działa** (M1: akcje `noop`, `dismiss_speech`; akcje `kind: debug` tylko z `pozwol_debug: true` w scenariuszu → `--allow-debug`) |
| `bezczynny` | `idle` | nic nie robi – kontrola (życie kończy tylko gra albo `--max-ticks`) | – | M0 | **działa** |
| `krwawy` | `bloody` | Wyrok dla wszystkich z Krwią (Ciężki/Średni/Zatwardziały/Lekki/Niewinny), Skruszony do Próby; buduje 1 Klatkę z Piaskiem zanim położy pierwszą ofiarę; czeka na Wyrok do 8 s (pełny Zsyp → od razu Próba) | `route`, `build_list`, `build_first`, `reserve_sand_s` 60, `build_before_s`, `fallback_after_s` 8, `sin_match_bonus` | M2 | **działa** (M2: życie 189,5 s, 87% Krwi, zła waluta 5%) |
| `duszny` | `soulful` | Pokuta dla wszystkich z Duszami (Lekki/Średni/Skruszony/Ciężki/Niewinny), Zatwardziały do Próby; 1 Szklana Ścieżka; czeka na Pokutę do 20 s | jw.; `fallback_after_s` 20 | M2 | **działa** (M2: życie 161 s, 84% Dusz) |
| `pol-na-pol` | `balanced` | trzyma proporcję Krew/Dusze w środku, Próba | `family_pref`, `reserve_sand_s` | M2–M5 | **działa** (M2: kod gotowy, bez kontroli w regresji – profil `pol-na-pol.json`: Klatka + Ścieżka, Średni wg Wagi `flex`) |
| `proba` | `trial` | **bot kontrolny, nie styl gracza**: wszystko do Próby, 1 dodatkowa Skrzynia Kluczy (stres 10 000 rzutów: `bot.build_list` ×3) | `route.default`, `build_list`, `allow_nothing` | M2 | **działa** (`m2/m2_proba_10k`, `m2/m2_rodziny`) |
| `automation` | `automation` | pomocnicy (Kat/Spowiednik) i samoczynne Maszyny | `helpers.*` (`survivor_policy` = `survivor`, `hire_when` = `hire`/`hire_mult`, `assign_policy` = `assign`/`assign_families`, `leave`), `attention_s` | M6 | **działa** (M6 2026-11-04: `scripts/sim/bots/bot_automation.gd`, profil `automation.json` – trasa i budowy jak pol-na-pol, Ocaleni najpierw na Spowiednika i Kata, najem ×1,5, `leave: all`, gałąź Pomocnicy w `perk_priority`) |
| `hazardzista` | `gambler` | Próby, Słój Krwi, Cewka Losu, Czarna Koperta, Drobny Druk | `envelope_policy`, `black_threshold_s`, `sign_if_seals_le` | M8 | czeka |
| `chciwy` | `greedy` | odkłada Pieczęć/Okup, wydaje Lata na ryzyko, Ostatnia Szansa | `seal_at_pct`, `shackle_pref`, `tribute_when` | M9 | czeka |
| `ostrozny` | `cautious` | kupuje tylko to, co bezpiecznie wydłuża życie: trasa pol-na-pol, na Ladzie tylko Upust i Okup (bez kryształów, Złomowiska, Szału) | `economy` (`sim/boty/ostrozny.json`), `reserve_sand_s` | M4 (M9–M13: Pieczęć, Ostatnia Szansa) | działa (M4) |
| `nowicjusz` | `novice` | sensownie, ale z opóźnieniem i błędami | `delay_s` 2–6 s, `error_rate` | M12 | czeka |
| `optymalizator` | `optimizer` | wszystkie `bot_param` zestrojone (`tuner.py`) – górna granica | pełny zestaw | M13 | czeka |

Wspólne parametry (`bot_param`, M13 §5): `reserve_sand_s`, `family_pref`, `build_when`, `crystal_to_schematic_pref`, `survivor_policy`, `hang_vs_burn`, `crowd_vs_sieve`, `envelope_policy`, `black_threshold_s`, `sign_if_seals_le`, `upgrade_policy`, `shackle_pref`, `seal_at_pct`, `tribute_when`, `perk_priority[]`, `delay_s`, `error_rate`.

Priorytety kroku (wszystkie boty strategii): wymuszone (Kajdany, ekrany) → `place_victim` → Ocaleni → Trofea → zakupy → oferty → Ręka → nic. Między życiami: `perk_carve` wg `perk_priority`.

Od M1 (Q-019b zamknięte): `BotBase.legal()` pomija akcje `kind: debug` – bot losowy nie ma czym ruszyć piasku i żyje dokładnie `start_sand` (180 s, `reason: sand_out`). To dolna granica „bez żadnej decyzji”. Z `pozwol_debug: true` (scenariusz `m1_debug_stres`) widzi `debug_add_sand`/`debug_remove_sand`/`debug_pause`/`debug_end_life` – tylko do kontroli metryk, nie do balansu.

## Boty strategii od M2 (`scripts/sim/bots/`, Analityk – D50)

- `bot_strategy.gd` – wspólna logika (`extends BotBase`); `bot_bloody.gd`, `bot_soulful.gd`, `bot_balanced.gd`, `bot_trial.gd` – cienkie podklasy, `load_profile("<profil PL>")` czyta `res://sim/boty/<profil>.json`, potem nadpisania z `BT_BOT_PARAMS` (klucze `bot.<param>` w scenariuszu).
- Krok (co 1 s gry): `[build_first → budowa]` → kładzenie ofiar w pętli (najlepsza para z `legal_of(place_victim)`: pozycja rodziny w `route[Ciężar]`, potem łup z `preview`, `sin_match_bonus`; pomija `preview.nothing`, chyba że `allow_nothing`) → budowa (`build_list`: docelowy skład bez Maszyny startowej; tylko gdy `sand_s ≥ koszt + reserve_sand_s` i `seconds ≤ build_before_s`).
- Zastępcza rodzina (`route[1:]`) dopiero po `fallback_after_s` od pojawienia się ofiary, jeśli Maszyna preferowanej rodziny stoi na posadzce; przy pełnym Zsypie (`chute.full`) od razu.
- `route` – Ciężar (`heavy`, `medium`, `light`, `hardened`, `contrite`, `innocent`, `default`) → lista rodzin (`verdict`, `penance`, `trial`, `flex` = Wyrok/Pokuta wg `profile.blood_share` vs `balance_target`).
- **Odstępstwo od M2 §11** (trasa „Lekki/Skruszony → Pokuta jeśli jest, reszta → Próba”): z nią krwawy miał 38% Krwi (seed 1) – Próba ×2 na Lekkim daje 30 Dusz – czyli nie spełniał progu ≥ 65% z tego samego §11. Boty M2 grają „czysto” swoją walutą; Próba tylko dla ofiar drugiej waluty.

## Drzewo Blizn od M3 (`perk_priority`)

- `BotBase.on_life_settled` (runner, po każdym życiu, także ostatnim) → `buy_perks(perk_priority)`: idzie po liście; wyryty / zablokowany – pomija; `no_scars` – przerywa (oszczędza na następny z listy). Pole `perk_priority` w `sim/boty/<profil>.json`, sweep: `bot.perk_priority` w scenariuszu.
- Listy (M3, Q-064 – propozycja Projektanta + wymagania): **krwawy** sand_reserve → longer_queue → fifth_slot → chalk_outline → slow_grains → scrap_stash → ripe_sinners → borrowed_minute → richer_damned → deep_reserve → open_door → quartz_seed → clockwork_heart → careful_hands → gałąź Hazardu → turned_glass; **duszny** jw. z quick_recruit/steady_hand/one_stays/mercy_ledger; **pol-na-pol** Klepsydra wcześniej; **proba** Hazard (cheap_envelopes → deeper_pockets → free_reroll → turned_glass). Perki `waiting_for_effect` tylko jako droga do wyższych węzłów.
- Bot nie resetuje drzewa (`reset_tree`) – do M13 (`optymalizator`).
- Ograniczenie M3: boty budują 1 Maszynę (+ startowa) – Fifth Slot, Longer Queue, Careful Hands nic im nie dają (`m3-perki-wartosc`); przy M4–M5 `build_list` rośnie z ujściem walut.



## Ekonomia od M4 (`economy`)

`BotBase.economy_step()` (Mechanik) – runner woła po `step()`. Polityka = pole `economy` w `sim/boty/<profil>.json`, a gdy go brak – `BotBase.DEFAULT_ECONOMY` (`bloody`, `soulful`). Nadpisanie: `bot.economy` w wariancie (cały słownik) albo `parametry_bota: {economy: …}` dla całego scenariusza (bez zmiany etykiety; `{}` = bez Lady – regresje M2/M3).

| Klucz | Co robi | Źródło |
| --- | --- | --- |
| `discount_below_sand_s`, `discount_blood_mult` | Upust, gdy piasek < próg i Krew ≥ cena × mnożnik | BotBase |
| `ransom` | Okup jak najwcześniej | BotBase |
| `scrapyard` | Złomowisko, gdy stać | BotBase |
| `frenzy_min_blood`, `grace_min_souls` | Szał na pracującą Maszynę / Łaska przy Próbie | BotBase |
| `crystals: [id]`, `insert: [id]` | kupno z oferty, kolejność wkładania | BotBase |
| `keys: [cel]` | kolejność użycia Klucza | BotBase (+ start życia w `bot_strategy.gd`) |
| `debug_keys: n` | n Kluczy na start życia (`debug_add_key`, wymaga `pozwol_debug: true`) – zastępuje Kartę KEY do M8 | `bot_strategy.gd` (Analityk) |
| `sacrifice: [część]`, `sacrifice_below_sand_s` | Kaplica (gdy otwarta) w kolejności listy, gdy piasek < próg | `bot_strategy.gd` (Analityk) |

Polityki pomiarowe M4 (scenariusze `m4/`): `domyslna` (DEFAULT_ECONOMY), `czas` = `{discount_below_sand_s: 60, discount_blood_mult: 2, ransom: true}` (obie waluty tylko na czas – porównanie stylów), `chciwy` = jak `czas`, ale `discount_blood_mult: 1`, `spam` = Upust zawsze, gdy stać (stres). Znane słabości DEFAULT_ECONOMY (Mechanik, informacyjnie): krwawy kupuje Kwarc ponad liczbę slotów (pula niewykorzystanych 0,475), oba boty stawiają Złomowisko, choć w M4 Złom nie ma ujścia.

## Stół kreślarski od M5 (`schematics`)

`BotBase.schematic_step()` (Mechanik) – runner woła po `economy_step()`: oferta (`offer` = kolejność rodzin; pusta = `decline_offer`), zakup schematów (`buy` po kolei, gdy `enabled`; brak kryształu → kup z Lady wg `crystals` i od razu wydaj), budowa po jednej sztuce z `build` (z `build_reserve_sand_s`; `make_room` = rozbiórka najniższego tieru bezczynnej). Polityka = pole `schematics` profilu, a gdy go brak – `DEFAULT_SCHEMATICS` (`bloody`, `soulful`; kupują wszystko z listy, gdy tylko stać – także 2 schematy tier II naraz).

Dodatki Analityka (`bot_strategy.gd`):

| Klucz | Co robi |
| --- | --- |
| `schematics.buy_reserve_sand_s` | schemat z `buy` tylko, gdy po zapłacie zostaje tyle piasku (profile: 30 s = próg alarmu) |
| `schematics.buy_from_s` | tier II+ dopiero od tej sekundy życia |
| `schematics.max_tier` | najwyżej ten tier (kontrola „tylko tier I”: `{max_tier: 1, offer: []}`) |
| `schematics_patch` / `economy_patch` (parametr bota) | klucze nakładane na politykę profilu – sweep jednego klucza dla wszystkich botów (`bot.schematics_patch: {…}`) |
| `economy.scrapyard_at_victims: n` | Złomowisko dopiero przy n ofiarach którejś rodziny (`snapshot.schematics.progress`) – zamiast `scrapyard: true` od startu |
| — | `_build` nie odbudowuje Maszyny rozebranej w tym życiu przez `make_room` (pętla rozbiórka ↔ budowa, 15 s piasku na obrót – znalezione 2026-11-03) |

Profile M5 (2026-11-03): **krwawy** `buy [sand_cage, iron_maiden, great_wheel]`, `build [iron_maiden, great_wheel]`, oferta Wyrok → Próba → Pokuta; **duszny** `glass_walk, needle_chair, breath_chamber`; **pol-na-pol** `sand_cage, glass_walk, iron_maiden, needle_chair`; **proba** `clock_collar, coil_of_fate`; **ostrozny** tylko tier I, oferty odrzuca. Wszystkie: rezerwa 30 s, Złomowisko przy 10 ofiarach rodziny, `make_room`. Parametry z M5 §11 p. 7: `family_pref` = kolejność `offer`/`buy`, `take_offer_if` = `offer` (pusta = nigdy), `crystal_to_schematic_pref` = `crystals` (kryształ na schemat tylko, gdy jest jedynym brakiem).

„Życie D7” (scenariusze `m5/`): konto-srednie + `hourglass.start_sand: 400` (z perkami 490 s startu → życie 10–13 min ≈ D7 życie 10) – do pomiaru cen przy długości życia z celu, dopóki krzywa życia jest poniżej D7.

## Ocaleni i pomocnicy od M6 (`helpers`)

Polityka `params.helpers` profilu (BotBase.helper_step – Mechanik; dodatki w `bot_strategy.gd` – Analityk). Zawsze: odbiór gotowego Alembiku, przypisanie wolnego pomocnika do pierwszej dozwolonej Maszyny.

| Klucz | Znaczenie (parametr z M6 §11 p. 7) |
| --- | --- |
| `survivor: [opcja]` | `survivor_policy` – kolejność dla karty/Progu: `choir`, `alembic`, `recruit:<klasa>` (rekrutacja tylko przy wolnej Maszynie tej klasy, `recruit_min_machines`); pusta lista = bot nie decyduje (auto-trasa po 15 s) |
| `hire: [klasa]`, `hire_mult` | `hire_when` – najem na Ladzie, gdy waluta ≥ cena × mult i jest wolna Maszyna klasy |
| `seats_mult`, `cauldrons_mult` | zakup miejsca Chóru / kotła, gdy Dusze ≥ cena × mult |
| `assign: best`, `assign_families` | `assign_policy` (Analityk) – pomocnik przenoszony do najlepszej wolnej Maszyny: rodzina wg listy, potem wyższy tier (auto-assign gry stawia go przy jedynej pasującej, często startowej Próbie – stamtąd zabiera ofiary lepszym Maszynom) |
| `leave` | co bot zostawia pomocnikom: `none` (gracz zabiera wszystko – pierwszeństwo), `fetch` (domyślnie: nie zabiera ofiary, po którą pomocnik idzie, i nie zajmuje jego Maszyny w drodze), `all` (+ nie kładzie do Maszyny z pomocnikiem ofiar z jego Wag) |
| `attention_s` (poziom profilu) | gracz kładzie ofiary najwyżej co tyle sekund (zajęty ekranami; pomocnik pracuje) – model „nieobecnego gracza” |
| `helpers_patch` (poziom profilu) | klucze nakładane na `helpers` (sweep jednego klucza dla każdego bota) |

Profile M6 (2026-11-04): **krwawy** Kat najpierw (`recruit:executioner`), najem Kata ×2, Chór, Alembik; **duszny** Chór → Alembik → Spowiednik, miejsca ×2, kotły ×3; **pol-na-pol** Chór → Alembik → Kat; **ostrozny** Chór → Alembik (bez rekrutacji – kosztuje piasek); **proba** pusta polityka (auto-trasa); **automation** Spowiednik → Kat → Chór → Alembik, najem obu ×1,5, `leave: all`. Wszystkie (poza proba) `assign: best`, `leave: fetch`. Regresje M2/M3 grają z `parametry_bota: {economy: {}, helpers: {}}` (systemy M2/M3 bez Lady i bez decyzji o Ocalonych). Wynik M6: decyzja o Ocalonym nie zmienia długości życia (Chór/Alembik/auto ±1%), rekrutacja skraca (−5…−23%) – polityki ROBOCZE, strojenie M13.
