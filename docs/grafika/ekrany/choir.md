# Ekran: Chór (`scenes/screens/choir/choir_screen.tscn`) + karta Ocalonego, Próg, pomocnicy, HELPERS
Źródło: M6 §2, §5, §8; makiety `ScreenChoir.html`, `ScreenCellar.html` (karta SURVIVOR), `ScreenBackroom.html` (Próg); zrzut `assets/Ekrany_zrzuty/chor_hd_1920_1080_v3.webp`; system designu (D56); DECYZJE P1–P8, D10, D16, D91 (±10), D89 (`FREE`); `mechaniki/06`, `07`; kontrakt `mechaniki/API.md` §2.1 (akcje M6), §3 (zdarzenia M6), §4.1 (`survivors`, `choir`, `helpers`, `machines[].helper*`).
Piasek: **płynie** – `open_room {room: choir}` bez pauzy (Zaplecze). Piwnica pokazuje ekran po `screen_opened {id: choir}` w `PlayField/RoomLayer` (stos jak Kaplica), zdejmuje po `screen_closed`. Esc: najpierw okno wyboru klasy, potem `close_screen`.

Odczyt stanu w jednym miejscu: `SurvivorBits` (`scripts/ui/survivor_bits.gd`) – `run.survivors.cards / threshold`, `run.choir`, `run.alembic`, `run.helpers.list`, akcje z `available_actions`. Faza B: tylko prawdziwy stan (`Run.snapshot()`, `available_actions`) – stan podstawiany usunięty; zrzuty `tests/scenes/m6_screens_probe.tscn` budują stan przez GameAPI (`buy_counter hire_*`, `survivor_*`, `advance`).

## Układ Chóru (px pola 1416×960)
- Tło `bg_choir` 472×320 ×3. Nagłówek (40,156) `PanelTagGrace` (ramka `grace`): `THE CHOIR` 24 + `SOULS ONLY · EACH SURVIVOR +5 SOULS / 20S` (liczby: `balance.survivors.choir_income`, `choir.every_s`).
- Nisze 44×60 ×3 = 132×180: kolumny x = 120 + i·168, rzędy y 232 i 424 (4 + 3 miejsca = `seats_max` 7) + miejsce Szczególnego w rzędzie 2, kolumnie 4. Śpiewający = ofiara 24×36 ×3 z opaską `survivor_band` w (30,63) niszy, krata `bay_open_front` na wierzchu. Plakietka na progu niszy (y +136): `EMPTY` (`PanelRingLock`), następne miejsce do kupienia `+1 PLACE · [dusza] 50` (`ButtonSecondary`, akcja `choir_buy_seat`, cena `cost.souls`; brak Dusz → cena `alarm`, przycisk `void-2`), dalsze `LOCKED` (`bay_locked_back`). Szczególny: `bay_special_back/front`, plakietka `SPECIAL 0 / 1` + `EMPTY` (`PanelTagMatch`, ramka `blood`) – efekty w M7, bez rekrutacji.
- Panel `THE CHOIR SINGS` (1060,232; 316): `2 / 3 VOICES`, `SOULS +10 / 20S` (`choir.income`, `every_s`), `NEXT IN 0:12` (`next_payment_s`), `HELPERS RECRUITED n`, notka Pixelify.
- Próg (40,650; 1010): `ThresholdPanel` (niżej). Plakietka `THE SAND STILL FALLS · n WAITING` (prawy górny róg). Pasek przejść (`M6Nav`, 22 od dołu; `THE CHOIR` bieżący).
- Klik śpiewającego → `ClassChoice` obok niszy: `RECRUIT · 0:15` (cena `cost.sand_s` akcji `choir_recruit {member, class}`, 0 → `FREE`), Kat / Spowiednik ×3 + rodziny (`preview.families`); zablokowane z powodem `WHY_*`.

Nieaktualne w makiecie: `+1 PLACE · 60` (P2: 50/100/150/200 – cena z akcji), ławy zamiast nisz (system: nisze `bay-*`), `CELL +15/20S` na kaflu Dusz (Ciepła Cela – M8). **M7 (Q-132):** (a) demon w rogu jest – `RoomDemon` (portret ×5 w ramce 132×132 na ramie + dymek `UI_DEMON_SAY_CHOIR`; to samo w Alembiku i Kaplicy; bez przycisku `COUNTER` – W2); (b) panel `THE CHOIR SINGS`: wiersz `SPECIAL 1 / 1 · CLOCKMAKER` (ikona `icon_special_<id>`) i tekst efektu Szczególnego `TextFmt.text(choir_specials.json)` (Pixelify `bone`), puste miejsce `SPECIAL 0 / 1 · EMPTY`.

## Karta Ocalonego przy Maszynie (`scenes/ui/components/survivor_card.tscn`, `SurvivorCard`)
- Warstwa `Walkers` (nad ścianą), dolna krawędź 40 px nad płytą Maszyny, środkiem nad Maszyną; nie blokuje Maszyny.
- Rozwinięta (jedyna karta albo kliknięta – jedna naraz), 300 px, `PanelSurvivor` (ramka `grace`): ofiara z opaską ×2, `SURVIVOR · LIGHT`, przyciski 36 px: `CHOIR +5/20S` (`preview.income`, `every_s` akcji `survivor_choir`), `ALEMBIC · 3:00` (`preview.time_s`; tooltip = `preview.table` `SOULS ×3 45% · QUARTZ 30% …`), `RECRUIT · 0:15` → `ClassChoice` (nad kartą, przy braku miejsca pod nią). Pasek `MeterGrace` (`left_s / total_s`) + `TO THE CHOIR IN 0:12`.
- Rzadki (Niewinny, Szczególny): `PanelSurvivorRare` (ramka `alarm`) ↔ `PanelPermanent` (scab) co 0,5 s, pasek `MeterStreak`, `DECIDE · 0:27`. „Ogranicz ruch” → stale `alarm` (kształt + tekst niosą stan, nie tylko kolor).
- Zwinięta (kilka kart): 150 px – ofiara, rodzaj, pasek, `0:12`; klik → rozwinięcie.
- Zablokowane: `CHOIR FULL` / `NO FREE KETTLE` / `RECRUIT · HELPERS FULL` (`why_disabled`).

## Pomocnik przy Maszynie (`scenes/ui/components/helper_view.tscn`, `HelperView`) i dymek (`HelperPopup`)
- Sprite `helper_executioner` / `helper_confessor` 32×48 ×2 przy lewej krawędzi płyty (stopy na linii stóp Maszyny, siatka ×2), warstwa `Helpers` Posadzki. Animacje Animatora po id `<sprite>_idle/_execute/_execute_reduced/_spare/_walk` (brak → sprite statyczny; krew ograniczona → `_reduced`; „Ogranicz ruch” → klatka 0).
- Plakietka nad głową: `WAITING` (`PanelPull`, tekst `void`) / `UNPAID` (`PanelPenalty` scab + ⊘ Krwi) – stan z `helper.state` / `unpaid`.
- Klik → `HelperPopup` (300, `PanelTip`): klasa, Maszyna · stan, utrzymanie (`-5 BLOOD / 30S`, `-0:03 SAND / 30S` z `upkeep {currency, amount, every_s}`), premie (`TRIAL -10 · BLOOD +15%` z `trial_pts`, `blood_bonus_pct`), `ASSIGN · <Maszyna>` (każda akcja `helper_assign` pomocnika), `UNASSIGN`, `DISMISS`.
- Popup Próby: przy zaznaczonej ofierze podświetlenie Maszyny Próby `50% LIVE +10 [ikona klasy]` (`p_survive` z akcji – punkty już wliczone; `machines[].helper_pts`, `helper_class`); dymek Maszyny – `+10 CONFESSOR`.

## Próg (`ThresholdPanel` – Chór, Alembik, okno na mapie Zaplecza)
- `PanelDark`: `THE THRESHOLD` 24 + `n WAITING · RARE ONES NEVER JOIN BY THEMSELVES` (Alembik: `CLICK, THEN AN EMPTY KETTLE`); karty 312 px (`PanelSurvivorRare` dla rzadkich, bez pulsu): ofiara z opaską ×3, rodzaj 24, `[dusza] 60`, trzy przyciski-ikony 52×48 (`icon_room_choir`, `icon_room_alembic`, `icon_executioner_32`) → `survivor_choir` / `survivor_alembic` / `ClassChoice` (`survivor_recruit`); tooltip = nazwa + powód blokady. Do 3 kart + `+n MORE`.
- Mapa Zaplecza: drzwi `map_door` ×3 (84,150), czekający (do 4) z opaską ×3 (stopy 250 + i·150, 336) z plakietką `INNOCENT · [dusza] 60` (`PanelTagMatch` dla rzadkich), plakietka `THE THRESHOLD · n WAITING` (200,360); klik → okno Progu (`PanelOffer` z `ThresholdPanel` + `BACK`, y 260). Mapa: Chór `2 / 3 · +10 / 20S`, Alembik `1 / 2 KETTLES BUSY · READY`.
- Prawy panel: `!n` na zakładce ROOMS (`PanelTagSinMatch`, n = `survivors.threshold`), wiersz `2 AT THE THRESHOLD · DECIDE` na górze listy ROOMS.

## Zakładka HELPERS (`scenes/ui/hud/tabs/helpers_tab.tscn`, `HelpersTab`)
Nagłówek `HELPERS n / max` (`helpers.slots`). Wiersz (`PanelMapLabel`): ikona klasy ×2, klasa, Maszyna, stan (`WAITING` / `UNPAID` / `NO MACHINE` – `flesh`; `WORKING` / `READY` / `FETCHING` – `bone-shade`), utrzymanie. Klik rozwija: premie, `ASSIGN · <Maszyna>`, `UNASSIGN`, `DISMISS`. Pod listą `HIRE AT THE COUNTER >` (`open_counter`). Pusto: notka Pixelify.

## Kafel Dusz
`CHOIR 2/3+1` (`choir.count` / `seats` + `special_seats`) i `+10 / 20S` (`income`, `every_s`).

## Stany
domyślny / brak środków (cena `alarm`, przycisk `void-2`) / Chór pełny (`CHOIR FULL`) / rzadki (puls) / `UNPAID` / krew ograniczona (sprite'y bez krwi; taśmy `_reduced` – Animator) / ogranicz ruch (puls stoi, klatka 0).

## Juice
Puls karty rzadkiego 2 kl. 0,5 s (UI). Animator: `survivor_pulse`, `choir_sing` (2 kl.), `walk` pomocnika, `execute`/`spare` w takt Maszyny.

## Brakujące API i grafika
- Faza B (04.11): zrzuty na prawdziwym stanie. Trasa karty po czasie (`TO THE CHOIR IN` / `TO THE ALEMBIC IN` / `TO THE THRESHOLD IN`) – z pola `surv.route` (Q-128). Dochód członka – plakietka `+5 / 20S` na progu niszy z `members[].income` (Q-128 b), nagłówek z `choir.income_per_member`. `HELPERS RECRUITED n` = `survivors.choices.recruit`. Nuta `choir_sing` nad każdą zajętą niszą. Próg: rzadcy pierwsi (tylko kolejność pokazania).
- Teksty M6 wg systemu designu: `+1 PLACE`, `KETTLE`, `NO FREE SLOT` (`WHY_HELPERS_FULL`, ClassChoice), `SPECIAL PLACE TAKEN`, `NO MORE PLACES/KETTLES`, `STILL DRIPPING`; cena zerowa rekrutacji `FREE` = `UI_PRICE_FREE` (D89).
- Grafika: opaska `survivor_band` (placeholder), nazwy Szczególnych `SPECIAL_<ID>` (M7 – dziś `SPECIAL`), taśmy pomocników i Chóru (Animator).
