# Koperty i Karty Losu – zawartość (M8)

Zasady: `../mechaniki/10_koperty_i_karty.md` (§2.3 Koperty, §2.13 reguły kodu, §2.14 format danych). Kanon: E1–E7, **D106** (zawartość Kopert ukryta cały czas – Koperta pokazuje tylko cenę, kolor i nazwę; Drobny Druk nie zdradza rodzaju klątwy), **D107** (ok. 70 kart, reguła głębokości kubełków), **D109** (Lak). Dane: `data/envelopes/*.tres` (5 × `EnvelopeDef`), `data/fate_cards/*.tres` (74 × `FateCardDef`). **Wszystkie liczby ROBOCZE** (strojenie: Analityk, regresja `m8_koperty`, Q-155).

## 1. Zasady tekstów

- Liczby tylko przez `{x}` + `desc_args` (`TextFmt`): ścieżki `@effects.<i>.<pole>` do danych, które czyta kod; kary ujemne pokazane jako `@effects.0.value*-1`; `DB.desc_warnings()` = 0. Karty z katalogu 48 mają liczby w `balance.json → cards.*` (Mechanik, `--override` działa); **nowe karty D107 mają liczby wprost w `.tres`** (bez nowych kluczy w `balance.json` – `--override` przez `DB.override_def("fate_cards/<id>", "effects", …)`).
- Teksty Kopert (`ENV_<ID>_SHORT/_NAME/_DESC`, `ENV_SAY_<ID>`) mówią o regule otwierania i klimacie, **nigdy o zawartości, rodzajach ani szansach** (D106). `ENV_SAY_FINE_PRINT` = „Just a signature.” (jedna kwestia – `envelopes.fine_print_say_lines` 1).
- „Złom” (nie „części”/„Mechanizm”), `+1 SLOT` (nie „Gniazdo”) – D111. Rodzaje kart: `CARD_KIND_<KIND>` (rodzaj `parts` na karcie = `SCRAP` / `ZŁOM`).
- Złe karty: jednorazowo albo ≤ 1:00, piasek nie spada poniżej `curse_floor_s` (0:05), nigdy Kajdany (E2). Żadna karta nie rusza `trial_survive_cap` / `survivor_chance_cap` (Dwie Strony Monety i Ostatnia Próba to `trial_fixed_chance` z liczbą na karcie – F9).

## 2. Kubełki D107 (Koperta × rzadkość × dobre/złe)

Reguła (walidator `DB._validate_m8`, test `test_d107_depth_rule_on_game_data`): udział wagi **≥ 25% → ≥ 4 karty, 5–25% → ≥ 3, < 5% → ≥ 1**. Udział liczony w tabeli, z której kubełek jest losowany: Czarna – osobno w każdym wyniku `outcomes` (rz. 7 = 100% wyniku „Demoniczna” → 4 karty, choć to 10% Kopert); Drobny Druk zła – rzadkości z `seal_rarities` po równo (2/3/4/5 → po 25% → 4 karty).

| Koperta | rz. | waga | dobre (min) | dobre – karty | złe waga | złe (min) | złe – karty |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Szara | 1 | 60% | **4** / 4 | a_few_grains, scrap, blood_drops*, stray_soul* | 60% | **4** / 4 | loose_sand, nicked_blade*, damp_wicks*, dry_chute* |
| Szara | 2 | 30% | **7** / 4 | handful_of_sand, scrap_heap, oiled_gears, full_hands, shuffle_the_line, alms*, steady_candles* | 30% | **4** / 4 | jammed, rust*, shaking_hands*, leaking_glass* |
| Szara | 3 | 9% | **4** / 3 | scrap_handful, quartz, stroke_of_luck, wax | 10% | **3** / 3 | usury, clogged_chute*, pale_sinners* |
| Szara | 4 | 1% | **1** / 1 | scrap_crate (pula +Sz) | – | – | – |
| Czerwona | 1 | 20% | **3** / 3 | scrap (pula +Cz), blood_drops*, stray_soul* | – | – | – |
| Czerwona | 2 | 35% | **4** / 4 | handful_of_sand, blood_rush, alms*, steady_candles* | 35% | **4** / 4 | jammed, rust*, shaking_hands*, leaking_glass* |
| Czerwona | 3 | 30% | **5** / 4 | scrap_handful, butchers_hook, whetstone, wax, call_the_wicked | 45% | **4** / 4 | haste, hardened_hearts, clogged_chute*, pale_sinners* |
| Czerwona | 4 | 12% | **4** / 3 | scrap_crate, garnet, hot_streak, two_faced_coin | 20% | **3** / 3 | snuffed_candle, locked_blades*, choked_censers* |
| Czerwona | 5 | 3% | **2** / 1 | last_trial, blood_bond | – | – | – |
| Popielata | 3 | 50% | **4** / 4 | quartz, tithe, quiet_sand, candour | – | – | (klauzule: haste, hardened_hearts, snuffed_candle, clotting) |
| Popielata | 4 | 40% | **6** / 4 | garnet, warm_choir, mercy_of_trials, mourning_veil, call_the_innocent, censer_smoke* | – | – | – |
| Popielata | 5 | 10% | **3** / 3 | atonement, crimson_vow*, gentle_hands* | – | – | – |
| Czarna | 5 | 45% × ½ | **5** / 4 | borrowed_hour, onyx, blood_bond, demons_loan, year_reclaimed | 45% × ½ | **4** / 4 | brittle_crystal, demons_hunger, lost_year, cracked_glass* |
| Czarna | 6 | 45% × ½ | **4** / 4 | stilled_glass, opal, blood_tide*, soul_tide* | 45% × ½ | **4** / 4 | torn_down, demon_remembers, seized_gears*, bled_dry* |
| Czarna | 7 | 10% | **4** / 4 | the_key, decade_returned, stolen_evening*, crystal_hoard* | – | – | – |
| Drobny Druk | 3 | 40% | **4** / 4 | scrap_handful, tithe, stroke_of_luck, butchers_hook | 1 pieczęć | **4** / 4 | usury, haste, clogged_chute*, pale_sinners* |
| Drobny Druk | 4 | 40% | **4** / 4 | scrap_crate (pula +DD), garnet, hot_streak (pula +DD), censer_smoke* | 2 pieczęcie | **4** / 4 | snuffed_candle, clotting, locked_blades*, choked_censers* |
| Drobny Druk | 5 | 20% | **3** / 3 | blood_bond (pula +DD), year_reclaimed (pula +DD), held_breath* | 3 pieczęcie | **4** / 4 | brittle_crystal, demons_hunger, lost_year (pula +DD), cracked_glass* |
| Drobny Druk | 2 | – | – | – | 1 pieczęć | **4** / 4 | jammed, rust*, shaking_hands*, leaking_glass* |

Szansa złej karty na każdą kartę (`bad_chance`, ukryta – D106): Szara **0,1** (max 3), Czerwona **0,1** (max 1; **P-060 A**, D83, M9: 0,2 → 0,1 – Δ życia krwawego z Czerwoną −6,1% → 0,0%, kryterium D112 „Δ ≥ −3%”), Popielata / Czarna / Drobny Druk 0 (złe tylko przez klauzule, wyniki `outcomes`, pieczęcie). Czerwona różni się od Szarej ceną, liczbą kart i rzadkością.

`*` = nowa karta D107. Wynik: **74 karty** (49 dobrych, 25 złych; 48 z katalogu + Lak + 25 nowych), 11 rodzajów bez zmian, bez nowych typów efektów (wszystkie `implemented`). Poszerzone pule kart z katalogu (D107, zamiast nowych kart): `scrap` (+Cz), `scrap_crate` (+Sz, +DD), `hot_streak` (+DD), `blood_bond` (+DD), `year_reclaimed` (+DD), `lost_year` (+DD).

Obie ścieżki wśród nowych dobrych: Krew – blood_drops, crimson_vow, blood_tide; Dusze – stray_soul, alms, censer_smoke, gentle_hands, soul_tide; neutralne – steady_candles (Pokuta), held_breath, stolen_evening, crystal_hoard. Nowe złe karty uderzają w obie rodziny po równo (nicked_blade ↔ damp_wicks, locked_blades ↔ choked_censers, pale_sinners/bled_dry – Krew i Dusze naraz).

## 3. Katalog (74)

Tekst efektu = to, co gracz widzi (EN, liczby z danych po `TextFmt`). PL w `locale/strings.csv`.

| id | EN / PL | rodzaj | rz. | timing | Koperty | efekt (EN, liczby z danych) | uwagi |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `a_few_grains` | A FEW GRAINS / ZIARENKA | time | 1 | instant | Sz | +0:10 sand. |  |
| `blood_drops` | A FEW DROPS / KILKA KROPEL | currency | 1 | instant | Sz, Cz | +15 Blood. | **NOWA** (D107): Szara rz. 1, Czerwona rz. 1 |
| `scrap` | SCRAP / ZŁOM | parts | 1 | instant | Sz, Cz | +3 Scrap. | pula +red (D107: Czerwona rz. 1) |
| `stray_soul` | STRAY SOUL / ZBŁĄKANA DUSZA | currency | 1 | instant | Sz, Cz | +15 Souls. | **NOWA** (D107): Szara rz. 1, Czerwona rz. 1 |
| `alms` | ALMS / JAŁMUŻNA | currency | 2 | instant | Sz, Cz | +30 Souls. | **NOWA** (D107): Czerwona rz. 2 (para do BLOOD RUSH) |
| `blood_rush` | BLOOD RUSH / KRWAWY ZASTRZYK | currency | 2 | instant | Cz | +40 Blood. |  |
| `full_hands` | FULL HANDS / PEŁNA GARŚĆ | boon | 2 | instant | Sz | Next 5 loots: +25% each. |  |
| `handful_of_sand` | HANDFUL OF SAND / GARŚĆ PIASKU | time | 2 | instant | Sz, Cz, DD | +0:30 sand. |  |
| `oiled_gears` | OILED GEARS / NAOLIWIONE TRYBY | boon | 2 | instant | Sz | All Machines work 20% faster for 0:20. |  |
| `scrap_heap` | SCRAP HEAP / KUPKA ZŁOMU | parts | 2 | instant | Sz, DD | +6 Scrap. |  |
| `shuffle_the_line` | SHUFFLE THE LINE / PRZETASUJ KOLEJKĘ | summon | 2 | hand | Sz | The Damned on the rings are dragged off; a fresh one drops onto every ring. (D220, 14.11: przetasowanie na pierścieniach; do 14.11: „…go back up the Chute; a new wave falls at once”) |  |
| `steady_candles` | STEADY CANDLES / RÓWNE ŚWIECE | boon | 2 | instant | Sz, Cz | Penance works 25% faster for 0:20. | **NOWA** (D107): Czerwona rz. 2 (Pokuta – para do WHETSTONE) |
| `butchers_hook` | BUTCHER'S HOOK / RZEŹNICKI HAK | boon | 3 | instant | Cz, DD | Next 5 Verdict kills: +50% Blood. |  |
| `call_the_wicked` | CALL THE WICKED / WEZWIJ CIĘŻKIEGO | summon | 3 | hand | Cz | The next Damned from the Chute is Heavy, worth ×1.5. |  |
| `candour` | CANDOUR / SZCZEROŚĆ | blessing | 3 | life | Po | Recruiting costs 20% less for the rest of this life. | klauzula OK |
| `quartz` | QUARTZ / KWARC | crystal | 3 | instant | Sz, Po | +1 Quartz. |  |
| `quiet_sand` | QUIET SAND / CICHY PIASEK | blessing | 3 | life | Po | Sand falls 2% slower for the rest of this life. | klauzula OK |
| `scrap_handful` | SCRAP HANDFUL / GARŚĆ ZŁOMU | parts | 3 | instant | Sz, Cz, DD | +4 Scrap. |  |
| `stroke_of_luck` | STROKE OF LUCK / ŁUT SZCZĘŚCIA | boon | 3 | instant | Sz, DD | Next Trial: +20 pts to survive. |  |
| `tithe` | TITHE / DZIESIĘCINA | currency | 3 | instant | Po, DD | +60 Souls. |  |
| `wax` | WAX / LAK | boon | 3 | instant | Sz, Cz | Shields you from the next bad card. |  |
| `whetstone` | WHETSTONE / OSTRZAŁKA | boon | 3 | instant | Cz | Verdicts work 25% faster for 0:30. |  |
| `call_the_innocent` | CALL THE INNOCENT / WEZWIJ NIEWINNEGO | summon | 4 | hand | Po | The next Damned from the Chute is Innocent. |  |
| `censer_smoke` | CENSER SMOKE / DYM KADZIDŁA | boon | 4 | instant | Po, DD | Next 6 Penance loots: +50% Souls. | **NOWA** (D107): Drobny Druk rz. 4 (para do BUTCHER'S HOOK) |
| `garnet` | GARNET / GRANAT | crystal | 4 | instant | Cz, Po, DD | +1 Garnet. |  |
| `hot_streak` | HOT STREAK / GORĄCA PASSA | boon | 4 | instant | Cz, DD | Your Streak cannot fade for 0:30. | pula +fine_print (Drobny Druk rz. 4) |
| `mercy_of_trials` | MERCY OF TRIALS / ŁASKA PRÓB | blessing | 4 | life | Po | All Trials: +5 pts to survive for the rest of this life. | klauzula OK |
| `mourning_veil` | MOURNING VEIL / ŻAŁOBNY WELON | blessing | 4 | life | Po | Penance gives 10% more Souls for the rest of this life. |  |
| `scrap_crate` | SCRAP CRATE / SKRZYNIA ZŁOMU | parts | 4 | instant | Sz, Cz, DD | +12 Scrap. | pula +grey (D107: Szara rz. 4), fine_print (Drobny Druk rz. 4) |
| `two_faced_coin` | TWO-FACED COIN / DWIE STRONY MONETY | pact | 4 | hand | Cz | Next 3 Trials: exactly 50% to survive, loot ×2. |  |
| `warm_choir` | WARM CHOIR / CIEPŁY CHÓR | blessing | 4 | life | Po | +1 Choir seat for the rest of this life. | klauzula OK |
| `atonement` | ATONEMENT / ODKUPIENIE | blessing | 5 | life | Po | Every Survivor gives 0:03 sand for the rest of this life. |  |
| `blood_bond` | BLOOD BOND / KRWAWY WEKSEL | pact | 5 | hand | Cz, Ca, DD | +120 Blood now; Penance Machines stop for 0:45. | pula +fine_print (Drobny Druk rz. 5) |
| `borrowed_hour` | BORROWED HOUR / POŻYCZONA GODZINA | time | 5 | instant | Ca | +3:00 sand. |  |
| `crimson_vow` | CRIMSON VOW / KRWAWE ŚLUBY | blessing | 5 | life | Po | Verdicts give 15% more Blood for the rest of this life. | **NOWA** (D107): Popielata rz. 5; klauzula OK |
| `demons_loan` | DEMON'S LOAN / POŻYCZKA U DEMONA | pact | 5 | hand | Ca | +2:00 sand now; after 3:00 the demon takes 2:30. |  |
| `gentle_hands` | GENTLE HANDS / ŁAGODNE DŁONIE | blessing | 5 | life | Po | +5 pts chance for a Survivor for the rest of this life. | **NOWA** (D107): Popielata rz. 5; klauzula OK |
| `held_breath` | HELD BREATH / WSTRZYMANY ODDECH | time | 5 | instant | DD | The sand stops for 0:30; Machines keep working. | **NOWA** (D107): Drobny Druk rz. 5 |
| `last_trial` | LAST TRIAL / OSTATNIA PRÓBA | pact | 5 | hand | Cz | Next Trial pays ×3 Blood, but the Damned always dies – no Survivor. |  |
| `onyx` | ONYX / ONYKS | crystal | 5 | instant | Ca | +1 Onyx. |  |
| `year_reclaimed` | YEAR RECLAIMED / ODZYSKANY ROK | years | 5 | instant | Ca, DD | Years +2. | pula +fine_print (Drobny Druk rz. 5) |
| `blood_tide` | BLOOD TIDE / KRWAWY PRZYPŁYW | currency | 6 | instant | Ca | +150 Blood. | **NOWA** (D107): Czarna rz. 6 |
| `opal` | OPAL / OPAL | crystal | 6 | instant | Ca | +1 Opal. |  |
| `soul_tide` | SOUL TIDE / PRZYPŁYW DUSZ | currency | 6 | instant | Ca | +150 Souls. | **NOWA** (D107): Czarna rz. 6 |
| `stilled_glass` | STILLED GLASS / ZATRZYMANA KLEPSYDRA | time | 6 | instant | Ca | The sand stops for 0:45; Machines keep working. |  |
| `crystal_hoard` | CRYSTAL HOARD / SKARBIEC KRYSZTAŁÓW | crystal | 7 | instant | Ca | +1 Onyx and +1 Opal. | **NOWA** (D107): Czarna rz. 7 |
| `decade_returned` | DECADE RETURNED / ZWRÓCONA DEKADA | years | 7 | instant | Ca | Years +10. |  |
| `stolen_evening` | STOLEN EVENING / SKRADZIONY WIECZÓR | time | 7 | instant | Ca | +4:00 sand. | **NOWA** (D107): Czarna rz. 7 |
| `the_key` | THE KEY / KLUCZ | key | 7 | instant | Ca | +1 KEY · open a room or +1 SLOT. |  |
| `damp_wicks` | DAMP WICKS / WILGOTNE KNOTY | curse | 1 | instant | Sz | Penance works 25% slower for 0:20. | **NOWA** (D107): Szara złe rz. 1 |
| `dry_chute` | DRY CHUTE / SUCHY ZSYP | curse | 1 | instant | Sz | Waves take 25% longer for 0:20. | **NOWA** (D107): Szara złe rz. 1 |
| `loose_sand` | LOOSE SAND / SYPKI PIASEK | curse | 1 | instant | Sz, DD | −0:10 sand. |  |
| `nicked_blade` | NICKED BLADE / SZCZERBATE OSTRZE | curse | 1 | instant | Sz | Verdicts work 25% slower for 0:20. | **NOWA** (D107): Szara złe rz. 1 |
| `jammed` | JAMMED / ZACIĘCIE | curse | 2 | instant | Sz, Cz, DD | A working Machine stops for 0:20. |  |
| `leaking_glass` | LEAKING GLASS / CIEKNĄCE SZKŁO | curse | 2 | instant | Sz, Cz, DD | −0:20 sand. | **NOWA** (D107): złe rz. 2 (Szara, Czerwona, Drobny Druk) |
| `rust` | RUST / RDZA | curse | 2 | instant | Sz, Cz, DD | All Machines work 20% slower for 0:20. | **NOWA** (D107): złe rz. 2 (Szara, Czerwona, Drobny Druk) |
| `shaking_hands` | SHAKING HANDS / DRŻĄCE RĘCE | curse | 2 | instant | Sz, Cz, DD | Next 2 Trials: −10 pts to survive. | **NOWA** (D107): złe rz. 2 (Szara, Czerwona, Drobny Druk) |
| `clogged_chute` | CLOGGED CHUTE / ZAPCHANY ZSYP | curse | 3 | instant | Sz, Cz, DD | Waves take 50% longer for 0:30. | **NOWA** (D107): złe rz. 3 (Szara, Czerwona, Drobny Druk) |
| `hardened_hearts` | HARDENED HEARTS / ZATWARDZIAŁOŚĆ | curse | 3 | instant | Cz | Next 3 Trials: −20 pts to survive. |  |
| `haste` | HASTE / POŚPIECH | curse | 3 | instant | Cz, DD | The sand falls ×2 faster for 0:15. |  |
| `pale_sinners` | PALE SINNERS / BLADZI GRZESZNICY | curse | 3 | instant | Sz, Cz, DD | Machines give 20% less Blood and Souls for 0:30. | **NOWA** (D107): złe rz. 3 (Szara, Czerwona, Drobny Druk) |
| `usury` | PRICE GOUGE / ZDZIERSTWO | curse | 3 | instant | Sz, DD | Your next Envelope costs 50% more. | D83: nowa nazwa (d. USURY / LICHWA – nazwa zostaje dla Kajdan, D31); id bez zmian |
| `choked_censers` | CHOKED CENSERS / ZDŁAWIONE KADZIDŁA | curse | 4 | instant | Cz, DD | All Penance Machines stop for 0:20. | **NOWA** (D107): złe rz. 4 (Czerwona, Drobny Druk) |
| `clotting` | CLOTTING / KRZEPNIĘCIE | curse | 4 | instant | DD | Your Streak drops to zero. |  |
| `locked_blades` | LOCKED BLADES / ZABLOKOWANE OSTRZA | curse | 4 | instant | Cz, DD | All Verdict Machines stop for 0:20. | **NOWA** (D107): złe rz. 4 (Czerwona, Drobny Druk) |
| `snuffed_candle` | SNUFFED CANDLE / ZGASZONA ŚWIECA | curse | 4 | instant | Cz, DD | One Choir singer flees (empty Choir: LOOSE SAND). | fallback loose_sand |
| `brittle_crystal` | BRITTLE CRYSTAL / KRUCHY KRYSZTAŁ | curse | 5 | instant | Ca, DD | The next crystal you set into a Machine shatters. |  |
| `cracked_glass` | CRACKED GLASS / PĘKNIĘTE SZKŁO | curse | 5 | instant | Ca, DD | The sand falls ×2 faster for 0:45. | **NOWA** (D107): złe rz. 5 (Czarna, Drobny Druk) |
| `demons_hunger` | DEMON'S HUNGER / GŁÓD DEMONA | curse | 5 | instant | Ca, DD | −1:00 sand (never below 0:05). |  |
| `lost_year` | LOST YEAR / UTRACONY ROK | curse | 5 | instant | Ca, DD | Years −3. | pula +fine_print (Drobny Druk rz. 5) |
| `bled_dry` | BLED DRY / WYKRWAWIENIE | curse | 6 | instant | Ca | Machines give 50% less Blood and Souls for 0:45. | **NOWA** (D107): Czarna złe rz. 6 |
| `demon_remembers` | DEMON REMEMBERS / DEMON PAMIĘTA | curse | 6 | instant | Ca | All prices +25% for 1:00. |  |
| `seized_gears` | SEIZED GEARS / ZATARTE TRYBY | curse | 6 | instant | Ca | All Machines stop for 0:30. | **NOWA** (D107): Czarna złe rz. 6 |
| `torn_down` | TORN DOWN / ROZBIÓRKA | curse | 6 | instant | Ca | Your weakest tier II+ Machine is torn down: no refund, its crystal is lost (none: DEMON'S HUNGER). | fallback demons_hunger |

## 4. Koperty (`data/envelopes/`)

| id | EN (SHORT / NAME) | PL | Cena 1. (E1) | Wzrost | Karty | Otwarcie | Kwestia demona (`ENV_SAY_<ID>`) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `grey` | GREY / THE GREY ENVELOPE | SZARA / SZARA KOPERTA | 25 Krwi + 0:05 | ×1,25 | 3 | wszystkie | Small change, small surprises. |
| `red` | RED / THE RED ENVELOPE | CZERWONA / CZERWONA KOPERTA | 60 Krwi + 0:05 (D83/P-055: było 0:10, ROBOCZE) | ×1,25 | 3 | wszystkie | Red suits you. Tear it. |
| `ash` | ASH / THE ASH ENVELOPE | POPIELATA / POPIELATA KOPERTA | 120 Dusz + 0:10 | ×1,5 | 3 | 1 z 3 (klauzule 30%) | Choose. The other two never existed. |
| `black` | BLACK / THE BLACK ENVELOPE | CZARNA / CZARNA KOPERTA | 2:00 piasku | +0:30 | 1 | w ciemno | No peeking. That's the whole fun. |
| `fine_print` | FINE PRINT / FINE PRINT | DROBNY DRUK | darmowa (demon, 5:00, co 10:00) | – | 2 | SIGN / REFUSE | Just a signature. |

Liczby Kopert przepisane 1:1 z fixture Mechanika (`tests/fixtures/envelopes/`, E1 + kamień M8 §6); `art_id = env_<id>`, `icon_id = env_<id>_small` (istnieją w `data/assets.json`).

## 5. Ikony i żetony

- Ilustracje: UI czyta `card_art_<id>` (`fate_card.gd`), brak → `card_art_missing`. Do dopisania przez Grafika (status `missing`): 25 nowych kart D107 + `card_art_wax` + 3 karty, których atlas ma stare id (`card_art_mechanism` → `scrap_handful`, `card_art_tinkers_crate` → `scrap_crate`, `card_art_warm_cell` → `warm_choir`).
- Żetony (`chip_icon`): karty z katalogu mają istniejące `chip_*` (oil, hands, luck, hook, whetstone, streak, quiet, candour, cell, mercy, veil, atonement, stilled, wax, loan); warianty D107 dzielą ikony z pierwowzorem (steady_candles → `chip_whetstone`, censer_smoke → `chip_veil`, held_breath → `chip_stilled`). Nowe wspólne id (brak w `assets.json` – prośba do Grafika): `chip_stall` (jammed, locked_blades, choked_censers, seized_gears), `chip_slow_machines` (rust, nicked_blade, damp_wicks), `chip_slow_chute` (dry_chute, clogged_chute), `chip_thin_loot` (pale_sinners, bled_dry), `chip_haste` (haste, cracked_glass), `chip_hardened` (hardened_hearts, shaking_hands), `chip_usury`, `chip_brittle`, `chip_remembers`; bez `chip_icon` (domyślne `chip_<id>`): two_faced_coin, last_trial, blood_bond, crimson_vow, gentle_hands.

## 6. Do zmierzenia (Analityk, Q-155)

- Rozkład wyniku Koperty po rozbudowie (Krew/Dusze/piasek na Kopertę wg rodzaju) – czy Szara i Czerwona nie straciły wartości przez cegły rz. 1 (`blood_drops`/`stray_soul` +15, `scrap` +3 w Czerwonej).
- Czarna rz. 7: `stolen_evening` +4:00 i `crystal_hoard` (Onyks + Opal) obok Klucza i Dekady – wartość Czarnej (2:00) vs zysk; alarm „nieskończone życie” przy serii Czarnych.
- Złe karty nowe (rdza, zastoje rodzin, Krew/Dusze ×0,8 / ×0,5) – czy „Hazard kończy runy hazardzisty” < 30%.
- Łaski rz. 5 (`crimson_vow` Wyroki +15% Krwi do końca życia, z klauzulą ×2 = +30%; `gentle_hands` +5 pkt Ocalonego) – udział w wyborze 1 z 3 w Popielatej.
