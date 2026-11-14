# Ekran: Budowa Maszyny (`scenes/screens/build/build_screen.tscn`)
> **D237 (14.11.2026):** Budowa nie pauzuje piasku – pigułka w górnym pasku pokazuje sam licznik `m:ss` (bez `TIME PAUSED`), odświeżany co klatkę; `PausedBadge` sam znika (`Hourglass.is_paused()`). Zapisy o pauzie niżej są nieaktualne.
Źródło: M2 §8, makieta systemu `views/ScreenBuildMachine.html` (v127; zastępuje wzór okna `ScreenBuildTrap`), `03_ekrany.md` §15, DECYZJE D14 (tier I tylko piasek), D57 (paski pauzy), `mechaniki/API.md` §2 (Q-043).
Piasek: **płynie** (D237, 14.11.2026) – `GameAPI.decide({id: "open_build", params: {machine?}})` otwiera ekran, `close_screen` zamyka; bez `push_pause`.

## Układ (px pola gry; pole = PlayField 1512×1056 przy 1920×1080)
- Tło: kafel `theme_9p_stripes_pause` (Tile) na całym polu (tablica i dolny pasek zostają nad nakładką; tło nieaktualne – ekran v3 w `build_screen.gd`).
- Okno: (60, 150), 1392×790, `PanelContainer` (void-2, ink 4, ramka `panel` 3, cień 6).
- Nagłówek: pas `panel`, padding 16/10: `BUILD A MACHINE` (24), `SLOTS 1 / 4` (16 `flesh`), `CLOSE` (`ButtonSecondary`).
- Treść (padding 16, odstęp 16): lewa kolumna 360 – `MachineRow` (kolejność Wyrok, Pokuta, Próba), środek – podgląd `PanelDark`: Maszyna w spoczynku ×4, Tagi rodzina+tier (`PanelFam*`), `CYCLE 6S`, `1 SLOT`, nazwa 32, opis `MACHINE_*_DESC` (Pixelify 22, 560 px); prawa 300 – `COST` + koszt (klepsydra + m:ss 32 `flesh`, Krew/Dusze/Złom gdy są), `SLOTS n / m` + pipsy Gniazd 16×16 (`PanelPip`/`PanelPipOn`), przycisk `ButtonLg` na dole.

## Elementy
| Element | Węzeł / komponent | Wariant Theme | Dane | Akcja | Grafika |
| --- | --- | --- | --- | --- | --- |
| Lista | `MachineRow` | `ButtonMachine` + `PanelTip` / zaznaczona `PanelMCardVerdict`, ikona `PanelMCard<Rodzina>` | akcje `build_machine` (`cost`, `enabled`, `why_disabled`, `preview`), liczba zbudowanych ze snapshotu | klik → podgląd | `icon_machine_<id>` (alias spoczynku) |
| Podgląd | `PanelDark` | `LabelPlaque`, `LabelBody`, `PanelFam*`, `PanelTagSin` | `MachineDef` (nazwa, opis, rodzina, tier, `work_time_s`, `slot_size`) | – | `MachineDef.art_id` ×4 |
| Koszt | `MachineRow.cost_row` | `LabelPlaque` `flesh`, brak środków `alarm` | `action.cost` | – | `ui_hourglass_small`, `icon_blood/soul/scrap` |
| Przycisk | `Button` `ButtonLg` | disabled = `void-2` + tekst `flesh-dark` | `enabled` / `why_disabled` → `BUILD` / `NO SLOTS` / `MISSING n SCRAP` / `NO SAND` / `FLOOR FULL` | `build_machine {machine}` → `close_screen` | – |
| Zamknięcie | `CLOSE`, Esc | `ButtonSecondary` | – | `close_screen` | – |

## Stany
domyślny (pierwsza Maszyna albo `machine` z `open_build`) / brak środków (koszt `alarm`, przycisk disabled z powodem) / brak Gniazd (`NO SLOTS`) / krew ograniczona – bez zmian (podgląd w spoczynku) / ogranicz ruch – bez zmian (ekran statyczny).

## Brakujące API i grafika
Brak. Złom tier II+ i schematy – M5 (zakładka schematów w tym oknie).

## M5 (03.11.2026, faza B)
- Lista tylko Maszyn z **kupionym schematem** (także tier I – od M5 każda Maszyna wymaga schematu; schematy kupuje się na Stole kreślarskim, `drafting.md`); do 12 pozycji w `ScrollContainer`, okno `clip_contents`.
- Podgląd: plakietki `CYCLE`, `n SLOT(S)` (`UI_SLOTS_FMT`/`UI_SLOTS_PL_FMT`), `SERIES n`, `SIN · PRIDE` (`PanelTagSinMatch`), `CRYSTAL SLOT` (z `preview`: `series_size`, `sin`, `crystal_slots`); opis `tr(desc_key).format(preview.desc_args)` + reguła `TextFmt.text(def, "rule_key")` (Q-095), `n BUILT` (`preview.built`).
- Koszt pełny: tier I waluta + piasek, tier II/III + Złom; `MISSING n SCRAP` = cena − Złom w zapasie (Q-104).
