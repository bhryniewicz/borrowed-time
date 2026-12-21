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
| `automation` | `automation` | pomocnicy (Kat/Spowiednik) z Ocalonych i samoczynne Maszyny | `helpers.*` (`survivor_policy` = `survivor`, `assign_policy` = `assign`/`assign_families`, `leave`), `attention_s` | M6 | **działa** (M6 2026-11-04: `scripts/sim/bots/bot_automation.gd`, profil `automation.json` – trasa i budowy jak pol-na-pol, Ocaleni najpierw na Spowiednika i Kata, najem ×1,5, `leave: all`, gałąź Pomocnicy w `perk_priority`) |
| `hazardzista` | `gambler` | wszystko do Próby (jak `proba`), schematy tier II–III z bonusu: Słój Krwi → Cewka Losu (kręci często: `reels` co 10 s); Czarna Koperta zawsze, gdy piasek ≥ cena + `black_reserve_s` (60 s), potem Czerwona/Szara za Krew ×1,5; podpisuje każdy Drobny Druk (≤ 3 pieczęci); REROLL po złej karcie; gałąź Hazardu najpierw w `perk_priority` | `envelopes` (= `envelope_policy`), `black_reserve_s` (= `black_threshold_s`), `fine_print_max_seals` (= `sign_if_seals_le`) | M8 | **działa** (M8 2026-11-05: `scripts/sim/bots/bot_gambler.gd`, profil `hazardzista.json`) |
| `chciwy` | `greedy` | trasa i ekonomia krwawego; wydaje Lata: Pieczęć przed każdym etapem, Klucz na +1 rok, Ostatnia Szansa, Zerwanie Ciężkiego Piasku, rezerwa 0 | `years` (`seal_from_stage` = `seal_at_pct`, `prefer_tags` = `shackle_pref`, `key_year`, `break_ids`), `reels` (co 10 s, zapas 20 s) | M9 | **działa** (M9 2026-11-07: `scripts/sim/bots/bot_greedy.gd` – Mechanik, Q-179; profil `chciwy.json`) |
| `ostrozny` | `cautious` | kupuje tylko to, co bezpiecznie wydłuża życie: trasa pol-na-pol, w sklepie tylko Upust (bez kryształów, Złomowiska, automatu); Okup wypadł ze sklepu 21.12.2026 | `economy` (`sim/boty/ostrozny.json`), `reserve_sand_s` | M4 (M9–M13: Pieczęć, Ostatnia Szansa) | działa (M4) |
| `nowicjusz` | `novice` | sensownie (trasa i polityki pol-na-pol), ale z opóźnieniem i błędami | `novice.delay_min_s` 2, `delay_max_s` 6, `error_rate` 0,1 | M12 | działa (2026-11-09, Q-249) |
| `optymalizator` | `optimizer` | wszystkie `bot_param` zestrojone (`tuner.py`) – górna granica | pełny zestaw | M13 | czeka |

Wspólne parametry (`bot_param`, M13 §5): `reserve_sand_s`, `family_pref`, `build_when`, `survivor_policy`, `hang_vs_burn`, `crowd_policy`, `envelope_policy`, `black_threshold_s`, `sign_if_seals_le`, `upgrade_policy`, `shackle_pref`, `seal_at_pct`, `tribute_when`, `perk_priority[]`, `delay_s`, `error_rate`; od 21.12.2026 `reels` (polityka automatu – sekcja niżej).

Priorytety kroku (wszystkie boty strategii): wymuszone (Kajdany, ekrany) → `place_victim` → Ocaleni → Trofea → zakupy → oferty → Ręka → nic. Między życiami: `perk_carve` wg `perk_priority`.

Od M1 (Q-019b zamknięte): `BotBase.legal()` pomija akcje `kind: debug` – bot losowy nie ma czym ruszyć piasku i żyje dokładnie `start_sand` (180 s, `reason: sand_out`). To dolna granica „bez żadnej decyzji”. Z `pozwol_debug: true` (scenariusz `m1_debug_stres`) widzi `debug_add_sand`/`debug_remove_sand`/`debug_pause`/`debug_end_life` – tylko do kontroli metryk, nie do balansu.

## Boty strategii od M2 (`scripts/sim/bots/`, Analityk – D50)

- `bot_strategy.gd` – wspólna logika (`extends BotBase`); `bot_bloody.gd`, `bot_soulful.gd`, `bot_balanced.gd`, `bot_trial.gd` – cienkie podklasy, `load_profile("<profil PL>")` czyta `res://sim/boty/<profil>.json`, potem nadpisania z `BT_BOT_PARAMS` (klucze `bot.<param>` w scenariuszu).
- Krok (co 1 s gry): `[build_first → budowa]` → kładzenie ofiar w pętli (najlepsza para z `legal_of(place_victim)`: pozycja rodziny w `route[Ciężar]`, potem łup z `preview`, `sin_match_bonus`; pomija `preview.nothing`, chyba że `allow_nothing`) → budowa (`build_list`: docelowy skład bez Maszyny startowej; tylko gdy `sand_s ≥ koszt + reserve_sand_s` i `seconds ≤ build_before_s`).
- Zastępcza rodzina (`route[1:]`) dopiero po `fallback_after_s` od pojawienia się ofiary, jeśli Maszyna preferowanej rodziny stoi na posadzce; przy pełnym Zsypie (`chute.full`) od razu.
- `route` – Ciężar (`heavy`, `medium`, `light`, `hardened`, `contrite`, `innocent`, `default`) → lista rodzin (`verdict`, `penance`, `trial`, `flex` = Wyrok/Pokuta wg `profile.blood_share` vs `balance_target`).
- **Odstępstwo od M2 §11** (trasa „Lekki/Skruszony → Pokuta jeśli jest, reszta → Próba”): z nią krwawy miał 38% Krwi (seed 1) – Próba ×2 na Lekkim daje 30 Dusz – czyli nie spełniał progu ≥ 65% z tego samego §11. Boty M2 grają „czysto” swoją walutą; Próba tylko dla ofiar drugiej waluty.

## Ścieżki perków w kampaniach (2026-11-16, autor: „wygrana dopiero po rozwinięciu Drzewa Blizn”)

- `tools/sim/perk_orders.py` buduje z `data/perks/*.tres` pełne listy `perk_priority` (wszystkie perki `implemented`, zgodnie z `requires`): `<gałąź>-first` (hourglass, machines, victims, helpers, gamble, draftsman – najpierw cała gałąź, potem reszta od najtańszego), `cheapest`, `random-<n>`. Listy profili w `sim/boty/*.json` są starsze (14–18 perków).
- Scenariusz `sim/scenariusze/kampanie/kampania_perki.yaml` (generowany): konto nowe → 25 żyć, styl × ścieżka perków × gra dziś / pakiet P-099; kontrola „wygrana w życiu 1–2” (`lives_to_win` ≥ 3).
- Czas: sesja 25 żyć ≈ 20–25 min procesu (późne życia > 10 min gry) – kampanie zawsze w tle, ≤ 10 procesów.

## Koryto (P-100, 2026-11-19)

- Bot (Mechanik 19.11, `bot_base.trough_step`): `params.trough = {pick: auto|time|frenzy|trophy, deepen, auto_time_below_s (120), deepen_blood_margin (50)}`; brak klucza = auto + deepen. Działa tylko przy `trough.enabled`. Konta syntetyczne macierzy: `sim/profile_meta/perki-<ścieżka>-<n>.json` (0/8/16/24/31 perków, bez Paktów).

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
| `scrapyard` | Złomowisko, gdy stać | BotBase |
| `scrapyard_when_tier23: true` | Złomowisko dopiero po schemacie tier II/III z bonusu (zamiast `scrapyard: true` od startu) | `bot_strategy.gd` |
| ~~`ransom`, `frenzy_min_blood`, `grace_min_souls`~~ | **usunięte 21.12.2026** – Okup, Szał i Łaska poza sklepem (7 towarów: discount, crowd, quartz, floor_slot, bloodletting, hour_vial, credit_hour) | – |
| `crystals: [id]`, `insert: [id]` | kupno z oferty (w sklepie tylko `quartz`), kolejność wkładania | BotBase |
| `keys: [cel]` | kolejność użycia Klucza | BotBase (+ start życia w `bot_strategy.gd`) |
| `debug_keys: n` | n Kluczy na start życia (`debug_add_key`, wymaga `pozwol_debug: true`) – zastępuje Kartę KEY do M8 | `bot_strategy.gd` (Analityk) |
| `sacrifice: [część]`, `sacrifice_below_sand_s`, `sacrifice_head` | Lombard Ciała (D249, otwarty od startu; Kaplica z Kluczem usunięta) – jedna sztuka na krok, w kolejności listy, gdy piasek < próg (9999 = od razu, 60 = „ostatnia szansa”, kolejne sztuki przy kolejnych spadkach). Części: `finger` ×4, `ear` ×2, `eye` ×2, `hand` ×2, `leg` ×2, `head`. Głowa tylko z `sacrifice_head: true` (`BotBase.allow_head`); Głowa jako ostatnia = śmierć `body_gone`. Domyślnie żaden profil nie sprzedaje (krwawy/duszny/pol-na-pol bez polityki; **losowy** sprzedaje części losowo od startu, bez Głowy) | `bot_strategy.gd` (Mechanik) |

Polityki pomiarowe M4 (scenariusze `m4/`): `domyslna` (DEFAULT_ECONOMY), `czas` = `{discount_below_sand_s: 60, discount_blood_mult: 2, ransom: true}` (historyczne – Okup poza sklepem) (obie waluty tylko na czas – porównanie stylów), `chciwy` = jak `czas`, ale `discount_blood_mult: 1`, `spam` = Upust zawsze, gdy stać (stres). Znane słabości DEFAULT_ECONOMY (Mechanik, informacyjnie): krwawy kupuje Kwarc ponad liczbę slotów (pula niewykorzystanych 0,475), oba boty stawiają Złomowisko, choć w M4 Złom nie ma ujścia.

## Schematy i automat od 21.12.2026 (`schematics`, `reels`)

Decyzje autora 21.12.2026: schematów się nie kupuje – tier I wszystkie od startu życia, tier II–III tylko z nagrody `schematic` maszyny bonusowej (`grant(id, "reels")`); Stół kreślarski, cele schematów, oferta demona i dawna Lada usunięte. `BotBase.schematic_step()` (runner woła po `economy_step()`, nazwa zostaje dla runnera i testów) = `reels_step()` (automat) + `_build_from()` (budowa tego, co bonus odblokował). Stary opis Stołu (oferta, `buy`, `offer`, `crystals`, `buy_reserve_sand_s`, `buy_from_s`, `max_tier`, `scrapyard_at_victims`) – w git (przed 2026-12-21).

`params.schematics` (budowa tier II/III po bonusie):

| Klucz | Co robi |
| --- | --- |
| `build: [id]` | po jednej sztuce każdej Maszyny tier II/III, gdy schemat zdobyty i stać (kolejność listy) |
| `make_room: true` | gdy budowa nie ma miejsca – rozbierz najniższy tier stojący bezczynnie (najpierw darmowa startowa) |
| `build_reserve_sand_s` | piasek zostawiany po budowie |
| `schematics_patch` / `economy_patch` (parametr bota) | klucze nakładane na politykę profilu – sweep jednego klucza (`bot.schematics_patch: {…}`) |
| `economy.scrapyard_when_tier23: true` | Złomowisko dopiero po schemacie tier II/III (`snapshot.schematics.nodes[]`: `bought`, tier ≥ 2, `source` ≠ `start`) |

`params.reels` (polityka automatu, `BotBase.reels_step`; tylko akcje `pull_lever`, `reels_survivor_pick`, `reels_class_power` z `available_actions()`; `allow_reels` zostaje false – dotyczy tylko bota losowego):

| Klucz | Znaczenie |
| --- | --- |
| `enabled` | false / brak klucza = bot nie rusza wajchy (`bot.reels: {}` w wariancie = bez automatu) |
| `every_s` | min. odstęp między zwykłymi spinami (sekundy życia) |
| `from_s`, `until_s` | okno życia, w którym bot kręci (domyślnie 0 … ∞) |
| `reserve_sand_s` | spin tylko, gdy po koszcie (5 s) zostaje tyle piasku |
| `max_spins` | limit zwykłych spinów w życiu (0 = bez limitu) |
| `survivor: [cel]` | kolejność wyboru Ocalonego z linii: `alembic`, `confessor`, `executioner` (pierwszy dostępny; bez wyboru wajcha stoi – `reels_survivor_pending`) |
| `class_power: bool` | użyj mocy klasy, gdy naładowana i uzbrajana (`free_spin`, `blood_x2`, `refund`) |
| – (zawsze) | spiny bonusu (darmowe) bot dokręca od razu; wybór Ocalonego przed kolejnym spinem |

Profile (2026-12-21, ROBOCZE): **krwawy / duszny / pol-na-pol / proba / automation** co 30 s od 0:30, zapas 60 s; **nowicjusz** co 45 s; **chciwy** co 10 s od 0:20, zapas 20 s; **hazardzista** co 10 s od 0:20, zapas 30 s; **ostrozny** bez automatu. Profile mają `schematics.build` (tier II/III), `make_room`, `build_reserve_sand_s` 30 i `economy.scrapyard_when_tier23`.

Pomiar: `sim/wyniki/2026-12-21-schematy-z-bonusu/` (scenariusze `sim/scenariusze/automat/`).

## Ocaleni i pomocnicy od M6 (`helpers`)

Polityka `params.helpers` profilu (BotBase.helper_step – Mechanik; dodatki w `bot_strategy.gd` – Analityk). Zawsze: odbiór gotowego Alembiku, przypisanie wolnego pomocnika do pierwszej dozwolonej Maszyny.

| Klucz | Znaczenie (parametr z M6 §11 p. 7) |
| --- | --- |
| `survivor: [opcja]` | `survivor_policy` – kolejność dla karty/Progu: `choir`, `alembic`, `recruit:<klasa>` (rekrutacja tylko przy wolnej Maszynie tej klasy, `recruit_min_machines`); pusta lista = bot nie decyduje (auto-trasa po 15 s) |
| `seats_mult`, `cauldrons_mult` | zakup miejsca Chóru / kotła, gdy Dusze ≥ cena × mult |
| `assign: best`, `assign_families` | `assign_policy` (Analityk) – pomocnik przenoszony do najlepszej wolnej Maszyny: rodzina wg listy, potem wyższy tier (auto-assign gry stawia go przy jedynej pasującej, często startowej Próbie – stamtąd zabiera ofiary lepszym Maszynom) |
| `leave` | co bot zostawia pomocnikom: `none` (gracz zabiera wszystko – pierwszeństwo), `fetch` (domyślnie: nie zabiera ofiary, po którą pomocnik idzie, i nie zajmuje jego Maszyny w drodze), `all` (+ nie kładzie do Maszyny z pomocnikiem ofiar z jego Wag) |
| `attention_s` (poziom profilu) | gracz kładzie ofiary najwyżej co tyle sekund (zajęty ekranami; pomocnik pracuje) – model „nieobecnego gracza” |
| `helpers_patch` (poziom profilu) | klucze nakładane na `helpers` (sweep jednego klucza dla każdego bota) |

Profile M6 (2026-11-04): **krwawy** Kat najpierw (`recruit:executioner`), najem Kata ×2, Chór, Alembik; **duszny** Chór → Alembik → Spowiednik, miejsca ×2, kotły ×3; **pol-na-pol** Chór → Alembik → Kat; **ostrozny** Chór → Alembik (bez rekrutacji – kosztuje piasek); **proba** pusta polityka (auto-trasa); **automation** Spowiednik → Kat → Chór → Alembik, najem obu ×1,5, `leave: all`. Wszystkie (poza proba) `assign: best`, `leave: fetch`. Regresje M2/M3 grają z `parametry_bota: {economy: {}, helpers: {}}` (systemy M2/M3 bez Lady i bez decyzji o Ocalonych). Wynik M6: decyzja o Ocalonym nie zmienia długości życia (Chór/Alembik/auto ±1%), rekrutacja skraca (−5…−23%) – polityki ROBOCZE, strojenie M13.

## Trofea, Haki, rzadcy i Tłum od M7 (Sito wypadło 21.12.2026) (`trophies`, `route.special`)

Polityka `params.trophies` profilu (BotBase.trophy_step – Mechanik; gdy profil nie ma klucza – `DEFAULT_TROPHIES` po nazwie bota: bloody/soulful). Rozszerzenia Analityka w `bot_strategy.gd` (gdy polityka ma któryś klucz z `TROPHY_EXT_KEYS`). Pusta polityka = bot nie zagląda do Hakowni (piąte Trofeum spala najstarsze – `trophy_auto_burnt`).

| Klucz | Znaczenie (parametr z M7 §11.7 / M13 §5) |
| --- | --- |
| `hang` | `hang_vs_burn` – true: wieszaj przy wolnym Haku, resztę pal; false: pal wszystko od razu |
| `hook_mult` | kup Hak, gdy Krew ≥ cena × mult (brak = nie kupuje) |
| `crowd_mult`, `crowd_min_helpers` | kup poziom Tłumu, gdy Krew ≥ cena × mult i ma ≥ n pomocników |
| `rosary_class` | klasa pomocnika z Różańca (`rosary_pick`) |
| `hang_before_s` (A) | wieszaj (i kupuj Haki) tylko do tej sekundy życia, potem pal – heurystyka H-M7-1 (c) |
| `burn_below_sand_s` (A) | przy piasku poniżej – pal wszystko z tacy, nie wieszaj |
| `hold` (A) | zwykłe Trofea czekają na tacy (bank czasu; spalane poniżej `burn_below_sand_s` albo same przy piątym) |
| `unhang_below_sand_s` (A) | przy piasku poniżej – zdejmij i spal jedno powieszone na krok (Hak przez życie + Piec na końcu) |
| `hang_specials` (A) | specjalne Trofea traktuj jak zwykłe (domyślnie przy rozszerzonej polityce – spal od razu; Klepsydry nie da się powiesić) |
| `trophies_patch` (poziom profilu, A) | klucze nakładane na `trophies` (sweep jednego klucza dla każdego bota) |
| `route.special` | `rare_policy` – trasa Szczególnych (weight `special_<zawód>`); brak = `route.default`; Niewinny – `route.innocent` jak od M2 |

(A) = dodatek Analityka w `bot_strategy.gd`. Znalezione 2026-11-04 (M7): profile bez `route.special` **nie kładły Szczególnych** – stali przy pierścieniu do końca życia (krwawy D7 seed 7: 7 Szczególnych, 0 położonych) – naprawione trasą `special` w każdym profilu.

Profile M7 (2026-11-04): **krwawy** Szczególni → Wyrok (Trofeum specjalne), wieszaj, Haki ×2, Tłum ×2 przy ≥ 1 pomocniku, Różaniec → Kat; **duszny** Szczególni → Pokuta (Chór), pal, Sito ×2, Różaniec → Spowiednik; **pol-na-pol** Szczególni → Pokuta, wieszaj, Haki ×3, Tłum ×2 (≥ 1 pomocnik) i Sito ×2; **automation** jak pol-na-pol, Różaniec → Kat; **ostrozny** Szczególni → Pokuta, pal (czas), bez Tłumu/Sita; **proba** Szczególni → Próba (route.default), polityka pusta (kontrolny – Piec sam). Regresje m2–m6 grają z `parametry_bota: {…, trophies: {}}` i `nadpisania_stale` (Piec 0 s: `trophies.burn_sand_s`, `trophies.special.clock_sand_s`, `trophies.special.rosary_fallback_sand_s`) – izolacja od reguły Pieca M7 (dekompozycja: bez Pieca życie = punkt m6 ± 6%); Trofea i Piec mierzy `regresja/m7_trofea`. Wynik M7: polityka Trofeów ma znaczenie tylko z Piecem – przy 20 s Tłum/Próba dają życie do 20:00 (P-044). Po D83 (Piec 5 s, 2026-11-04) izolacja zostaje: bez niej proba (bez polityki, auto-spalanie) +12…+17% życia (m6 życie 1 255 → 294 s, ALARM progu i okna 60 s > 0), reszta ≤ +6% (`sim/wyniki/2026-11-04-m7-bez-izolacji-m5/m6-*`). Q-140 zrobione – bot losowy 0 odrzuceń; `unhang_below_sand_s` daje `trophies.burn_sand_s` × `trophies.unhang_burn_mult`.

## Koperty, Ręka, Drobny Druk od M8 (`envelopes`)

`BotBase.envelope_step()` (Mechanik) – runner woła zaraz po `step()`: domyka otwartą sesję stołu (stół pauzuje grę: odsłania wszystko, w Popielatej bierze najwyższą rzadkość, przy pełnej Ręce pali nową kartę, TAKE), Drobny Druk (SIGN/REFUSE), zagranie Ręki, darmowa z Talii, zakup (najwyżej 1 Koperta na krok). Polityka = pole `envelopes` profilu, a gdy go brak – `DEFAULT_ENVELOPES` (bloody, soulful). Pusta (`{}`) = bez zakupów i bez podpisu (oferta wygasa), stół i tak domykany. Bot widzi tylko snapshot (zakryte karty bez id/rzadkości – D106); zawartość z `envelope_torn.cards` czytają wyłącznie metryki.

| Klucz | Znaczenie (parametr M13 §5) |
| --- | --- |
| `buy: [[id, mult], …]` | `envelope_policy` – kolejność zakupu: Krew/Dusze ≥ cena × mult; Czarna (piasek) – piasek ≥ cena + `black_reserve_s` (gra pilnuje marginesu `envelopes.sand_margin_s`) |
| `black_reserve_s` | `black_threshold_s` – ile piasku ma zostać po Czarnej |
| `free` | darmowa Koperta z Talii (`grey`/`red`; `""` = nie bierze) |
| `fine_print_max_seals` | `sign_if_seals_le` – SIGN, gdy pieczęci ≤ próg (0 = tylko bez pieczęci, −1 = zawsze REFUSE, 3 = zawsze SIGN) |
| `play_hand` | zagraj karty z Ręki od razu (kamień §7 p. 11 ROBOCZE) |
| `reroll` | `after_bad` (BotBase: przelosuj po odsłonięciu, gdy jest zła karta), `before` (A: przelosuj w ciemno zaraz po rozerwaniu – wariant reguły D110), `""` – nigdy |
| `envelopes_patch` (poziom profilu, A) | klucze nakładane na `envelopes` (sweep jednego klucza dla każdego bota, np. `bot.envelopes_patch: {reroll: before}`) |

(A) = dodatek Analityka w `bot_strategy.gd` (`_session_step`, `envelope_policy`).

Profile M8 (2026-11-05): **krwawy** Czerwona ×2 → Szara ×2, Talia → Czerwona; **duszny** Popielata ×1,5 → Szara ×3, Talia → Szara; **pol-na-pol** Szara ×2 → Popielata ×2 → Czerwona ×3; **automation** Szara ×2 → Popielata ×2; **proba** jak krwawy; **ostrozny** tylko Szara ×3, Drobny Druk tylko bez pieczęci (0); **hazardzista** Czarna (rezerwa 60 s) → Czerwona ×1,5 → Szara ×1,5, każdy Drobny Druk. Wszyscy (poza ostrożnym i hazardzistą) podpisują Drobny Druk z 1 pieczęcią, grają Rękę od razu, REROLL `after_bad`. Regresje m2–m7 grają z `parametry_bota: {…, envelopes: {}}` – izolacja od Kopert (wpływ mierzy `m8/m8_ab_d7`, `m8/m8_ab_l1`: te same seedy, profil vs `envelopes: {}`).


## Lata, Kajdany, Scena, wygrana od M9 (`years`)

`BotBase.years_step()` (Mechanik, Q-175) – runner woła go **pierwszego** po `advance` (nakładka Lat pauzuje grę i blokuje inne akcje). Zawsze (także przy pustej polityce) domyka nakładkę: wybór Kajdan (`pick_shackle` – karta z tagiem najwcześniej na liście `prefer_tags`; brak = `DEFAULT_PREFER_TAGS` economy → time → automation → spare → gamble → kill), `seal_pick` (wymagany albo `seal_first`), `continue_scene`, `continue_end`. Potem wg polityki: Ostatnia Szansa, Danina, Pieczęć, Zerwanie. Polityka = pole `years` profilu, a gdy go brak – `DEFAULT_YEARS` (bloody, soulful). Bot nie kupuje Lat kartą Klucza (`use_key year`) – Klucze idą wg `economy.keys`.

| Klucz | Znaczenie |
| --- | --- |
| `last_chance: bool` | `use_last_chance` przy alarmie, gdy stać (12 lat) – uzbrojenie, działa przy 0:00 |
| `seal_from_stage: n` | Pieczęć (5 lat), gdy najbliższy niezaliczony etap ≥ n (1–4) |
| `years_reserve: n` | tyle lat zostaje po Pieczęci/Zerwaniu |
| `break_tags: [tag]` | Zerwanie (12 lat) noszonych Kajdan tych tagów |
| `prefer_tags: [tag]` | kolejność tagów przy wyborze Kajdan (`shackle_pref`) |
| `break_ids: [shackle]` | Zerwanie noszonych Kajdan po id (przed `break_tags`; Q-179) |
| `key_year: bool` | Klucz na +1 rok, gdy żaden cel z `economy.keys` nie jest dostępny (Q-179) |
| `seal_first: bool` | przy Pieczęci na etapie 2 Kajdan – najpierw `seal_pick` |

Profile M9 (2026-11-07, `sim/boty/*.json` → `years`): **krwawy** Ostatnia Szansa, Danina ×2, Pieczęć od etapu 3, rezerwa 12 (= `DEFAULT_YEARS.bloody`); **duszny** Ostatnia Szansa, Pieczęć od 3, rezerwa 12 (= `DEFAULT_YEARS.soulful`); **pol-na-pol** jak krwawy, Danina ×3; **proba**, **automation** Ostatnia Szansa, Pieczęć od 3; **hazardzista** tylko Ostatnia Szansa (rezerwa 0); **ostrozny** Pieczęć od etapu 1, Ostatnia Szansa. Wszyscy: `prefer_tags` domyślne (ogólne Kajdany najpierw – oferta zawsze ma 1 kartę ogólną, więc bot nigdy nie bierze karty w swój styl; koszt kart: `m9/m9_kajdany_koszt`). Regresje m2–m8 grają z `parametry_bota: {…, years: {}}` i `nadpisania_stale: {circles.1.threshold: 100000}` – izolacja od polityki Lat i Kajdan/Sceny (wpływ mierzą `regresja/m9_lata` i `m9/*`). **chciwy** (Q-179, `chciwy.json`): trasa/Lada/Koperty/perki krwawego, `years` = Ostatnia Szansa, Danina ×1,5, Pieczęć od etapu 1, rezerwa 0, reroll oferty ≤ 3, Klucz na rok, Zerwanie `heavy_sand`.


## Drzewko Maszyny od M10 (`upgrades`)

`BotBase.upgrade_step()` (Mechanik, Q-192) – runner woła go po `trophy_step()`: najwyżej `max_per_step` zakupów `buy_upgrade` na krok, bez otwierania ekranu (akcje `kind: upgrade` w `available_actions`, stan `poor` = `enabled: false`). Budżet kroku = (piasek − `reserve_s`) × `spend_pct`; wybór: najpierw `nodes` (pierwszy z listy dostępny w budżecie), potem `branches` (w gałęzi najtańszy dostępny, remis – mniejsze id); brak `branches` = wszystkie. Polityka = pole `upgrades` profilu, a gdy go brak – `DEFAULT_UPGRADES` (bloody, soulful, automation); pusta (`{}`) = bez zębatek. Bot losowy kupuje losowo (kind `upgrade` w puli akcji) – izolacja: `upgrade_tree.cost_base: 1000000` (zębatki poza zasięgiem, także dla losowego); od D255/D269 (tryb `currency`) koniecznie razem z `upgrade_tree.price_mode: formula` – sam `cost_base` nie działa (regresje m2–m9 + v3 poprawione 21.11).

| Klucz | Znaczenie (parametr M13 §5 `upgrade_policy`) |
| --- | --- |
| `nodes: [id]` | ścieżka po kolei – pierwszy dostępny w budżecie (np. do węzłów D145: `hook_rg_0…2 → hook_rc_3`, `spring_bc_0…6`) |
| `branches: [drive\|spring\|hook\|floor]` | kolejność gałęzi po wyczerpaniu `nodes`; w gałęzi najtańszy dostępny |
| `reserve_s` | piasek nietykalny (budżet = nadwyżka) |
| `spend_pct` | 0–1, jaka część nadwyżki idzie w jednym kroku |
| `max_per_step` | zakupów na krok (domyślnie 1) |

Profile M10 (2026-11-07, `sim/boty/*.json` → `upgrades`, ROBOCZE): **krwawy** SPRING → DRIVE, **duszny** HOOK → FLOOR, **automation** DRIVE (= `DEFAULT_UPGRADES`, rezerwa 120 s, 50%); **pol-na-pol** DRIVE → SPRING → HOOK; **proba** SPRING → DRIVE; **hazardzista** DRIVE (DOUBLE) → SPRING; **chciwy** prosto po torze BUILD k 0–6 (do 07.11 kończył na RACHUNKU RZEŹNIKA `spring_kc_6`; od P-068 A to `spring_bc_6` BUILD −5 s – oba limity D145 są w `hook_rc_3`), rezerwa 60 s, 100% nadwyżki; **ostrozny** HOOK → DRIVE, rezerwa 240 s, 30%. Regresje m2–m9 grają z `parametry_bota: {…, upgrades: {}}` i `nadpisania_stale: {…, upgrade_tree.cost_base: 1000000}` – izolacja od drzewka (wpływ mierzą `regresja/m10_drzewko` i `m10/*`).


### Bramki drzewka (P-070 A, D83 08.11 – Q-199, w kodzie od 08.11)

| Klucz `upgrades` | Działanie | Profile |
| --- | --- | --- |
| `rings_gate: {chute_full_n: 1, crowd_level: 1}` | RINGS (`rings_start`, `hook_rg_*`) dopiero po 1. `chute_full` w życiu albo przy Tłumie ≥ 1 (Q-198: pierścienie 5–6 stoją puste przy podaży 10 ofiar/min) | duszny, pol-na-pol, ostrozny (gałąź HOOK) |
| `path_whole: true` | lista `nodes` kupowana dopiero, gdy budżet ≥ suma ścieżki (D145: 90 s), potem naraz; węzły `nodes` zwolnione z `rings_gate` | ścieżka D145 w scenariuszach `m10/*` |

Do wdrożenia `path_whole` emulowane w scenariuszach cenami w pamięci: `upgrade_tree.price_mode: node`, `upgrade_nodes/hook_rg_0.cost_sand_s` 90, `hook_rg_1/2`, `hook_rc_3` 0 (`m10/m10_kampania_dane_3`). Metryki kontroli: `ring_max_used` (najwyższy `victim_arrived.ring`), `chute_full_n`.

### Drzewko v2 (D269, 21.11.2026 – etap 1)

- 64 węzły `<gałąź>_<tor>_<k>` (k 0–4) + `<gałąź>_keystone`; 40 kupowalnych, 24 `planned` (na liście akcji z `enabled: false`, `why_disabled: planned` – bot ich nie kupi; **nie wpisywać ich do `nodes`**, bo `path_whole` by się nie domknęło). Planowany osiągalny węzeł liczy się jak zainstalowany dla sąsiadów/`requires_all` (przelotowy).
- Waluta per węzeł (`MachineNodeDef.currency`): budżet kroku liczony per waluta, więc polityka „tylko Krew” = `reserve_souls: 1000000000`, „tylko Dusze” = `reserve_blood: 1000000000` (warianty `krew` / `dusze` w `macierz/macierz_perki_drzewko`). „Najtańszy w gałęzi” = najmniejsza suma składników ceny – przy równym dostępie Dusze (35/60/100…) wygrywają z Krwią (60/100/165…).
- Mapa id dla list `nodes`: `spring_bc_0…5` → `drive_bs_0` (MOCNA DŹWIGNIA −10 s), `spring_bc_6` → `drive_bs_1` (PIERWSZY ODLEW), `hook_rc_3` → `hook_dr_3` (ŁAŃCUCH OKUPU), `hook_rg_0` → `hook_dr_0`; reszta: propozycja `docs/perki/propozycja_2026-11-21_drzewko_w_runie.md` §4. Chciwy: `nodes: [drive_bs_0, drive_bs_1]`, potem DRIVE → SPRING.
- Dźwignie cen (sweep): `upgrade_tree.ring_cost_blood` / `ring_cost_souls` (listy 5), `notable_cost_blood`, `keystone_cost_blood` / `_souls`; `cost_blood_base`, `cost_souls_base`, `currency_by_branch` już nie działają. Izolacja od drzewka: `upgrade_tree.price_mode: formula` + `cost_base: 1000000` albo listy 10^6.

## Postacie i wybór Paktu od M11 (`--character`, `params.pact`, `use_start_machine`)

- **Postać = oś scenariusza** (`postacie: [condemned, butcher, penitent, gambler, clockmaker]`), nie parametr bota: runner gra całą sesję jedną postacią (`begin_life {character}`); `sim_run.py` dokłada `--allow-locked`, gdy postać ≠ `condemned` (klucz scenariusza `pozwol_zablokowane` – jawnie `false` w kampanii odblokowań, gdzie gra Skazaniec i zablokowana postać ma dać kod 2). Ten sam profil bota dla każdej postaci (H4: „ten sam bot”).
- **Między życiami** (`BotBase.between_step`, Mechanik, Q-203): plansze odblokowania – `continue_unlock` (bot ich nie ogląda; `play_as` nieużywane), na Kręgu V+ ekran Paktu – `pact_choose` wg `params.pact`: `"none"` (domyślnie, NO PACT – jak przed M11), `"first"` (pierwszy wyryty w kolejności kart), `"<id Paktu>"` (niewyryty → NO PACT). W scenariuszu: `bot.pact: first` w wariancie albo `parametry_bota: {pact: …}`; Krąg w wariancie: `_krag: 5` (`sim_run.py`, M11). Wybór raz na sesję (Krąg) – kolejne życia bez ekranu (`pact_choices_n` = 1).
- **`use_start_machine`** (domyślnie `true`, `bot_strategy.gd → _route_for`, Analityk 08.11): rodzina darmowej Maszyny startowej (`machines[].free`) dopisana na koniec trasy, gdy jej w trasie nie ma – bot nie zostawia darmowej Klatki Rzeźnika / Ścieżki Pokutnika pustej (przed poprawką: krwawy Pokutnik i duszny Rzeźnik nie kładli nikogo – 0 Krwi i 0 Dusz w D7). Skazaniec, Hazardzista i Zegarmistrz startują ze Skrzynią Kluczy (Próba), a Próba jest w każdej niepustej trasie profili → **bez zmian dla Skazańca** (macierz v1 = v2 co do sekundy u tych trzech postaci; regresja m0–m10). Pusta trasa (bot celowo nie kładzie) – bez zmian. `false` = stare zachowanie („bot sztywny”, `sim/wyniki/2026-11-08-m11-macierz/`).
- **Budowa a schematy** (pułapka, 08.11): `_build` bierze pierwszą niespełnioną pozycję `build_list`; gdy jej schemat nie jest kupiony i nie da się go kupić (Pokutnik bez Krwi → Klatka za 15 Krwi), bot stoi na niej do końca życia i nie buduje dalszych pozycji. Scenariusze „bot dostosowany do postaci” (`m11/m11_adapt_*`) wstawiają `key_chest` **na początek** listy (`bot.build_list` w wariancie).
- **Po P-072 (D83, Skrzynia za 0)** zwykłe profile nadal nie kupują Skrzyni Pokutnikiem/Rzeźnikiem (stała lista; dla Skazańca ta sama lista = druga Skrzynia) – macierz mierzy więc Pokutnika „bez Próby” (−18 / −26%). Pomiar z botem znającym postać: `m11/m11_adapt4_<bot>` (dane bez nadpisań, `adapt` = Skrzynia na początku `build_list` i `schematics.buy`) i `m11/m11_stres_odplyw_adapt_{kc,auto}`. Docelowo klucz `params.character_patch` (Q-213) w `sim/boty/<profil>.json`.
- Metryki po P-073: `exec_upkeep_amount` (Zegarmistrz 15, reszta 5), `exec_upkeep_n`, `exec_upkeep_blood`, `exec_unpaid_n`, `exec_unpaid_share` (z `helper_upkeep` Kata); `key_chest_buy_currency` (Krew + Dusze przy kupnie schematu Skrzyni; P-072 = 0). `manual_mult` = 1,0 u wszystkich (stat zostaje jako dźwignia).
- Metryki M11 (`metrics.py`): na życie `character_onehot`, `start_machine`, `character_effects_n`, `character_helpers_n`, `manual_mult`, `manual_cycle_share`, `manual_extra_work_s`, `clockmaker_helper_share`, `family_built_n`, `pacts_active(_n)`, `unlocks_in_life`; na sesję (słownikowe → `nazwa.klucz`) `unlock_life_index`, `character_pick_share`, `pact_pick_share`, `pact_choices_n`, `unlocked_final_n`. H4: klucz scenariusza `delta_postaci: {metryka, odniesienie, prog, zycie, alarm}` → `wynik.json → delta_postaci` (mediana ilorazów par tego samego seeda vs Skazaniec) + tabela w `podsumowanie.md`.

## Nowicjusz od M12 (`novice`, Q-134, Q-225 – 2026-11-09)

`scripts/sim/bots/bot_novice.gd` (Analityk) + `sim/boty/nowicjusz.json` (= `pol-na-pol.json` + klucz `novice`).

| Klucz | Teraz | Co robi |
| --- | --- | --- |
| `novice.delay_min_s`, `delay_max_s` | 2 / 6 | po każdej „turze” (wszystkie kroki: kładzenie ofiar, Lada, Stół, Ocaleni, Trofea, Koperty, drzewko) bot czeka losowo 2–6 kroków pętli (1 krok = 1 s). Liczone krokami, nie czasem życia – w pauzie (Koperta, oferta) też mija, więc bot nie utyka |
| `novice.error_rate` | 0,1 | szansa na turę, że jedna ofiara trafi na losową legalną Maszynę (zła trasa / zła waluta) |

Nakładki Lat (Kajdany, Scena, koniec gry) – bez opóźnienia (gra stoi). Między życiami – zakupy perków jak pol-na-pol. Kalibracja z dziennikami autora – faza 3 (`kalibracja.json`). Metryki: `first_life_s` (sesja), `tutorial_shown_n`, `tutorial_queued_n`, `tutorial_dropped_n`, `tutorial_lost_share`, `tutorial_drop_reasons`. Scenariusz: `regresja/m12_samouczek`.

Pomiar 2026-11-10 (Q-249): `regresja/m12_samouczek` – pierwsze życie 200 s (159–247), 0 odrzuceń, zła waluta 0–4%; `m12/m12_nowicjusz_pomocnicy` – nowicjusz żyje dłużej niż pol-na-pol bez pomocnika (398 vs 353 s, konto średnie, start 400): opóźnienia hamują zakupy za piasek. Zamkniętą Kopertę rozrywa w turze zakupu (0 ticków – sesja Koperty kończy się w jednym `envelope_step`); czasu człowieka na ekranach (pauza) bot nie odtwarza – pauza nie kosztuje piasku, ale kolejka samouczka liczy czas także w pauzie (mechaniki/14 §6), więc liczba przepadłych kwestii u człowieka może być większa.

## v3 (Q-249 – 2026-11-10): nowe akcje i odczyty

| Akcja / pole | Jak używają boty | Metryka |
| --- | --- | --- |
| `tear_envelope` (stan sesji `closed`, `envelopes.open_sealed` true) | `BotBase._session_step` (Mechanik): `closed` → rozerwij od razu; karty wylosowane przy zakupie – wynik = M8 | `envelope_closed_n`, `envelope_tear_delay_s` |
| `continue_end` (nakładka `game_end`, D196 – plansza Kręgu przed CONTINUE) | `BotBase.years_step`: `game_won` → `continue_end` (od M9) | `game_end_settled_ok` (1 = wygrana zakończona `continue_end` z reason `game_won`) |
| `run.demon_phase` (snapshot, bez zdarzenia) | boty nie czytają (wygląd) | `demon_phase_max`, `demon_phase_time_s` – z `unrest_stage` + Progu przez `demon.phase_by_stage` (`data/balance.json`, tylko odczyt) |

Metryki M12 (sesja): `first_life_s`, `tutorial_never_shown_n` (flagi z `data/tutorial.json`); życie: `life_bought_machine_envelope` (mechaniki/14 §7 `life1_actions`). `sim_run.py`: `kontrole` na metrykach sesji (`metrics.SESSION_METRICS`) liczą się per sesja („n/N sesji OK”).
