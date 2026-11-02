# Ekran: Koniec życia (`scenes/screens/life_summary/life_summary.tscn`)
Źródło: 03_ekrany §12, makieta `ScreenLifeSummary` (system designu, D56), zrzut `koniec_zycia_hd_1920_1080.webp`, DECYZJE B1, B4, D6, mechaniki/00 §7, API.md §4.5.
Piasek: nie płynie (życie skończone, stan `between_lives`). Skrypt: `scripts/ui/life_summary_screen.gd`; tło ruchome `scripts/ui/hourglass_rain.gd`.

## Układ (px ekranu 1920×1080, kotwica środek – aspect `expand`)
- Tło `life_summary_bg` 640×360 ×3 + `HourglassRain` (3 warstwy, 40 ziaren); rama 4 px `ink`.
- Karta `PanelCardSummary` (9p `card_summary`) x 244, y 96, 1424×880, padding 44/52/40; kolumny 340 · 472 · 420, odstęp 40, wiersze 28.
- Góra: `LIFE n · ENDED` (24 `flesh`, + `· NEW BEST` `bone` przy `new_best`), `THE SAND RAN OUT` 64 `alarm` cień 6 `scab` (inny powód końca: `LIFE CUT SHORT`); ramka czasu `PanelInsetTime`: `ui_hourglass_alarm` ×2, `TIME SURVIVED` 16, `m:ss` 64. Linia 4 `panel`.
- Lewa: `demon_portrait` ×10 (200 px), dymek `PanelSpeech` (`DEMON` 16 `scab`, kwestia 22) z ogonkiem.
- Środek: `WHERE THE SCARS CAME FROM`, `PanelInset` z wierszami `summary.scar_rows` (ikona 56, tekst `label_key`.format(args) 22, podpis 16, wartość 32), linie 3 `void-2`, suma `TOTAL +n` `alarm` po linii 4 `panel`.
- Prawa: `THIS LIFE`, `PanelScoreScab` (`SCARS EARNED` `alarm`, `icon_scar` ×6 + `+n` 64 `alarm`, `SCARS a > b`), 4 kafle `PanelInsetStat` 2×2 z kwadratem koloru (`blood`, `grace`, `grace-dark`, `ash-light`).
- Stopka po linii 4 `panel`: tekst 22 `bone-shade`, `SCAR TREE · n TO SPEND` (`ButtonSecondary`), `BEGIN LIFE n` (`ButtonPrimary`), wys. 76.

Nieaktualne w makiecie: wiersze „Trials won 3 × 3”, „Risks taken / bets” (D2) – w grze tylko `scar_rows` (minuty, lata > 0 – M9, premie `life.first_bonuses`, `Found in the cellar`).

## Elementy
| Element | Węzeł | Wariant Theme | Dane | Akcja | Grafika |
| --- | --- | --- | --- | --- | --- |
| Tło | TextureRect + HourglassRain | – | – | – | `life_summary_bg`, `hourglass_rain_tumble_*` |
| Wiersze Blizn | HBox ×n | `PanelInset`, `LabelBody`, `LabelMuted`, `LabelPlaque` | `summary.scar_rows` | – | `ui_hourglass_small`, `icon_helper`, `icon_soul`, `icon_slot`, `icon_scar` |
| Wynik, saldo | VBox | `PanelScoreScab`, `LabelTimer` | `scars_total`, `scars_before/after` | – | `icon_scar` |
| Kafle | GridContainer | `PanelInsetStat` | `kills`, `spared`, `survivors`, `machines_built` | – | – |
| Kwestia demona | PanelSpeech | `LabelSpeech` | `demon_key` (pierwsze: `TUT_FIRST_SUMMARY`) | – | `demon_portrait` |
| SCAR TREE | Button | `ButtonSecondary` | `Meta.scars` (`scars_changed`) | `open_scar_tree` | – |
| BEGIN LIFE n | Button | `ButtonPrimary` | `Meta.lives_played + 1` | `begin_life` | – |

## Stany
Domyślny; `new_best`; Esc nic nie robi (tylko przyciski). „Ogranicz ruch”: deszcz stoi na klatce 0. Krew ograniczona: bez zmian (ekran bez krwi poza tłem-strupem).

## Przepływ
`life_settled` → `main.gd` → `ScreenRouter.show(&"life_summary", summary)`; `SCAR TREE` → `open_scar_tree` → `screen_opened {scar_tree}` → Drzewo na wierzchu; `BEGIN LIFE` → `begin_life` → `life_started` zdejmuje ekrany do Piwnicy.

## Brakujące API / grafika
Brak. Ikony premii (`first_survivor`, `no_wrong_currency`, `three_machines`) – zastępcze z zestawu UI (ROBOCZE).
