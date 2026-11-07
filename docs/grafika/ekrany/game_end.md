# Ekran: Koniec gry + NEW CIRCLE UNLOCKED (`scenes/screens/game_end/game_end.tscn`)
Źródło: 03_ekrany §18 („w stylu Końca życia”), §12 (Koniec życia – wzór karty i tła); DECYZJE D11 (krótka scenka, zdenerwowany demon, 2 kwestie, `NEW CIRCLE UNLOCKED`), L1, L5 (Kręgi), D83 (Krąg po wygranej automatycznie najwyższy – bez menu do M12); kamień M9 §8.
Piasek: **stoi** – stan `game_won` (życie zakończone).
Stan: **faza B (07.11.2026) – na prawdziwym stanie** (`run.years_state`, akcje `GameAPI`, API.md §2.4/§3 M9/§4.7); zrzuty `art/previews/m9_faza_b/` (probe `tests/scenes/m9_screens_probe` – stany `live_*`; stany bez prefiksu = widoki przykładowe z fazy A).

## Układ (px ekranu 1920×1080, kotwice do środka – aspect `expand`)
**Część 1 – scenka**
| Strefa | Położenie (od środka ekranu) | Treść |
| --- | --- | --- |
| Tło | środek | `ink` + `game_end_bg` 640×360 ×3 (robocze = `life_summary_bg`: `blood` z ditherem `scab`/`ink`) |
| Tytuł | y 48, cała szerokość | `THE DEMON IS FURIOUS` (`LabelTimer` 64 `bone`, cień `scab`) |
| Demon | (−148, −420) | `demon_counter_angry` 74×80 ×4 = 296×320 (brwi w dół, oczy `alarm`, wyszczerzone zęby) |
| Dymek | (−500, −60) szer. 1000 | `PanelSpeech`: `THE DEMON` + `1 / 2 · CLICK · NEXT`, kwestia `DEMON_END_n` – klik = następna (prezentacja, bez akcji) |
| Przycisk | (−260, 140) 520×88 | `A DEAL IS A DEAL` (`ButtonLg`) – po drugiej kwestii → część 2 |

**Część 2 – NEW CIRCLE UNLOCKED** (karta `PanelCardSummary` 1424×880 jak Koniec życia, (−716, −444))
| Strefa | Treść |
| --- | --- |
| Tytuł | `NEW CIRCLE UNLOCKED` (`LabelTimer` 64 `alarm`, cień `scab`; na karcie `void-2`) |
| Lewa kolumna 420 | ramka `scab` 4 na `void`: znak Kręgu `icon_circle` 24×24 ×4, `CIRCLE II` (`LabelPlaque` 32), `THRESHOLD 125 YEARS` (16 `flesh`), zasada `CIRCLE_<n>_RULE` (Pixelify 22 `bone-shade`) |
| Środek | 4 kafle 240×150 (krawędź 4 w kolorze kafla): `TIME THIS LIFE` (`flesh`), `YEARS GATHERED` (`scab`), `SHACKLES WORN` (`blood`), `LIFE` (`ash-light`) – liczba `LabelPlaque` 32 |
| Prawa | `CREDITS` (24) + prosta lista Pixelify 22 `flesh` (`UI_END_CREDITS_LINES`) |
| Stopka | `CONTINUE` (`ButtonLg` 420×88) → `continue_end` → podsumowanie życia (Blizny za lata) → `begin_life` na nowym Kręgu |

## Elementy
| Element | Węzeł | Dane (payload `game_won` + kwestie) | Akcja | Grafika |
| --- | --- | --- | --- | --- |
| Ekran | `GameEndScreen` (`scripts/ui/game_end_screen.gd`) | payload `game_won` (Piwnica zapamiętuje go i podaje w `setup()` przy `screen_opened {game_end}`): `lines` [klucze], `circle`, `next_circle`, `unlocked` (false → tytuł `CIRCLE n AWAITS`), `threshold_next`, `rule_key` + `rule_args` (TextFmt: liczby, lista progów `20 / 45 / 70 / 85`), `time_s`, `years_peak`, `shackles`, `life` | `continue_end` | `game_end_bg`, `demon_counter_angry`, `icon_circle`, `icon_years`, `icon_shackle_heavy_sand` (kafel), `icon_scar`, `ui_hourglass_small` |

## Stany
scenka 1/2, 2/2 (+ przycisk; demon mówi `demon_counter_angry_talk` w czasie pisania, klik w pisany dymek – cały tekst) / Krąg odblokowany / Krąg nie nowy (`unlocked: false`, np. Krąg VII – `CIRCLE VII AWAITS`) / ogranicz ruch – bez typewritera i ust / krew ograniczona – tło bez zmian (to tło ekranu, bez krwi w postaci). Po `CONTINUE` → podsumowanie życia z tytułem `THE DEAL IS PAID` (`reason: game_won`) i wierszem lat (ikona Lat) → `BEGIN LIFE` na najwyższym odblokowanym Kręgu (`begin_life` bez Kręgu = `Meta.circle_unlocked`).

## Brakujące API i grafika
API – brak (Q-170 zamknięte); `demon_counter_angry_talk` podłączone. DO NARYSOWANIA: własne tło końca gry (dziś tło Końca życia), napisy w docelowej formie, zakończenia narracyjne – po MVP (D11).
