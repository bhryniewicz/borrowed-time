# Ekran: Drzewo Blizn (`scenes/screens/scar_tree/scar_tree.tscn`)
Źródło: 03_ekrany §13, makieta `ScreenScarTree` v2 (system designu, D56), zrzut `drzewo_blizn_hd_1920_1080.webp`, DECYZJE B1–B6, D17b, L5, API.md §2, §4.4.
Piasek: nie płynie (`between_lives`), bez pauzy. Skrypty: `scar_tree_screen.gd`, `scar_line.gd` (rany), `perk_tooltip.gd` (`scenes/ui/components/perk_tooltip.tscn`).

## Geometria świata
Świat 720×700 px grafiki ×3 = 2160×2100; środek (korzeń „First Scar”) 360,350. Pozycje węzłów = `PerkDef.pos` (= `mockup_pos` z `node_shapes.json`). Promienie makiety: gałęzie 66/110/154/198, zbiegi 176, Pakty 268, szczyt nad Klepsydrą na 268 (−90°). Kąty gałęzi: Klepsydra −90, Maszyny −30, Kreślarz 30, Ofiary 90, Pomocnicy 150, Hazard 210.
Widok: x 4…1916, y 4…1076 (wewnątrz ramy), przesunięcie skokami ×3, granice: x ∈ [1912−2160−90, 90], y ∈ [1072−2100−90, 194]; start/`C`: (956 − 1080, 720 − 1050) na siatce 3.

## Warstwy (od dołu)
`scar_tree_bg` ×3 → poświata `bulb-glow` (koło r+10, ×3) → rany (Image 720×700 odświeżany tylko przy zmianie stanu; kolejność: zablokowane, otwarte, wyryte) → kształty węzłów (`scar_tree_node_shapes`, komórka 56, kolumny owned/open/poor/locked) → narożniki `bone` → błysk `carve_flash` → ostrze `carve` → pęknięcia `seam_burst` → ikony ×2 (52 px, alfa 1 / 0,6 / 0,6 / 0,28; Pakt/szczyt zablokowany 0,5 – jedyny wyjątek alfy) → pigułki ceny (`PanelPill`/`PanelPillPoor`, y = (y+r+4)×3) → nazwy Paktów/szczytu (`PanelGoal`/`PanelGoalOn`).

Rany (`ScarLine`, port `stroke()`): z `requires` (gałąź I → korzeń); wygięcie: gałąź ±0,18 (naprzemiennie wg poziomu i gałęzi), zbieg ±0,16, Pakt 0/±0,2; łuki na okręgu Paktów: Pakt → szczyt (wymaganie, ≤ 90°) i ozdobne Pakt–Pakt (bez przejścia przez szczyt). Stan rany: wyryta (oba końce wyryte), otwarta (początek wyryty, koniec otwarty/za drogi), zablokowana.

## HUD
Górny pasek 104 (`PanelTopBarScab`): `< MENU` (`close_scar_tree`), `SCAR TREE` 32 + podtytuł 22 `flesh`, `PERKS n / max`, saldo (`PanelScoreScabSm`, `icon_scar` ×4, `SCARS` `alarm`), `RESET TREE` (`ButtonWarn`, wyłączony bez wyrytych). Dół-lewo: podpowiedzi `DRAG MOVE · CLICK CARVE · C CENTER`. Dół-prawo: minimapa 240×233 (1 px = 3 px świata; ramka widoku 2 px `bone`, klik = skok).

## Elementy
| Element | Dane | Akcja | Grafika |
| --- | --- | --- | --- |
| Węzeł | `scar_tree.nodes[]` (`state`, `price`, `pos`, `icon_id`, `name_key`) | klik (bez przeciągania) w stanie `open` → `buy_perk {perk}` | `scar_tree_node_shapes`, `icon_perk_<id>` |
| Tooltip 520 | węzeł (= `buy_perk.preview`): pasek kolorów gałęzi, ikona ×3, nazwa 32, rodzaj/poziom, efekt (`desc_key`), wymagania z kwadracikami (`PanelCheck`/`On`), koszt `base + carved · YOU HAVE n` / `PAID · BACK ON RESET`, pasek akcji, plakietka `NOT YET IN GAME · Mx` (`waiting`) | – | `PanelTooltip`, `PanelPriceScab` (gdy jest klucz `PERK_<ID>_PRICE`) |
| Okno resetu | `reset_tree.preview {count, refund}` | `KEEP` / `RESET ALL` → `reset_tree` | `PanelModalScab`, szachownica `9p_checker` ×3 |
| Kwestia demona | `tutorial_shown {target: scar_tree}` | klik zamyka | `PanelSpeech` (bez postaci – W2) |

## Stany i ruch
Wyrycie (`perk_carved`): 10 skoków rany + ostrze (`scar_tree_carve`), potem błysk węzła; reset (`tree_reset`): `seam_burst` (`_reduced` przy krwi ograniczonej). „Ogranicz ruch”: stan końcowy od razu, bez pęknięć. Krew ograniczona: rany bez `blood`/`alarm` (rdzeń `scab`). Klawisze: strzałki (72 px), `C`, Esc = `close_scar_tree` (w oknie resetu = KEEP).

## Brakujące API / grafika
Brak blokujących. Pakty mają cenę w opisie (`PERK_*_DESC`) – osobny klucz `PERK_<ID>_PRICE` pokaże ramkę „THE PRICE · ALWAYS ON” z makiety (propozycja dla Projektanta, nie blokuje).
