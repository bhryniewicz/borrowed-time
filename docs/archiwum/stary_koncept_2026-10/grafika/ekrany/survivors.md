# Piwnica: Ocaleni, pomocnicy i wybór klasy (M3)
Źródło: KONCEPT §6 (Ocalały, Nawrócenie, Kat/Spowiednik) · STYL §7 (postacie), §8 „06” · `docs/mechaniki/trap_trial.md` (reguła 9), `API.md` → ConversionSystem · D-009/D-010 (HD, Spowiednik z księgą)
Skrypty: `scripts/ui/cellar.gd` (panel HELPERS, zakładka POMOCNICY), `scripts/ui/class_choice.gd` + `scenes/ui/class_choice.tscn` (CanvasLayer `layer = 11`). Bez automatyki (M6).

## Panel `Scene/Helpers` (132×56, układ bez zmian – nowe dziecko `People`)
- Tytuł `HELPERS` % [`Run.helpers.size()`, `ConversionSystem.helper_capacity()`] (było na sztywno 0).
- Ikony pomocników `HelperDef.icon` (Kat `helpers/helper_executioner_icon.png` 16×16, Spowiednik `helpers/helper_confessor_icon.png` 16×16) – stopy na linii 18 px.
- Kreska ASH 1 px, potem Ocaleni: sprite ofiary ×1 + pasek nawrócenia 16×4 (`progress/required_steps`); pełny pasek → kropka BONE 2×2 pod spodem. Klik: pełny pasek → okno wyboru, inaczej zakładka POMOCNICY. Tooltip: `SURVIVOR` · grzech.
- Odświeżanie: `survivor_added`, `conversion_progressed`, `helper_joined`, `life_started`.

## Zakładka POMOCNICY (`Side/Tabs/Helpers`, odblokowana w M3)
| Wiersz | Zawartość | Akcja |
| --- | --- | --- |
| Ocalały (136×48) | slot ze sprite'em, `SURVIVOR`, `n / m`, nazwa grzechu (SAND), pasek `ProgressBar` (VOID+SAND); ramka BONE przy pełnym pasku | `SURVIVOR_TALK` % `format_time(step_cost())` → `convert_step(id)` (wyłączony przy `!can_convert_step`); pełny pasek: `SURVIVOR_CHOOSE` → okno wyboru (wyłączony bez wolnego miejsca) |
| Pomocnik (136×32) | ikona, `tr(HelperDef.name_key)`, `HELPER_IDLE`, tabliczka grzechu | – (działanie M6) |

## Okno wyboru klasy (`ClassChoice`)
- Tło: kreskowanie VOID/VOID-2; okno 380×256 (Panel), tytuł `CLASS_TITLE`, podtytuł `CLASS_SUBTITLE` % [grzech, podpowiedź], X/Esc zamyka.
- Dwie karty 176×196: Kat (lewa), Spowiednik (prawa): `Heading` z `name_key`, sprite HD `HelperDef.sprite` ×2 (`char_executioner_hd.png`, `char_confessor_hd.png`; **nie** `board/confessor.png`), opis `CLASS_*_DESC`, przycisk `CLASS_CHOOSE` → `choose_class(survivor, helper)` (wyłączony przy `!can_choose_class`).
- Podpowiedź `suggested_class` (z `SinDef.helper_class`): ramka karty BONE 2 px + tabliczka `CLASS_SUGGESTED`.
- Brak miejsca: `CLASS_NO_SLOT` % capacity, przyciski wyłączone.
- Zamyka się na `class_choice_closed`. Dymek demona `DEMON_CONVERT_*` przychodzi z systemu.

## Stany
brak Ocalałych (zakładka pusta – `SHOP_EMPTY`) / pasek w toku / pasek pełny / brak miejsca / brak piasku na rozmowę.

## Zrzuty
`tests/scenes/m3_survivor_shot.tscn` (Ocalały 1/3 + Kat, zakładka POMOCNICY), `m3_choice_shot.tscn` (okno wyboru, podpowiedź Kat dla Gniewu).

## Pauza (Q-022 zamknięte)
Okno otwiera `ConversionSystem.open_choice(survivor_id)` (pauza `&"convert"` robi system); UI pokazuje je na `Events.class_choice_opened`, chowa na `class_choice_closed` (też po `choose_class` i końcu życia). X/Esc → `close_choice()`. Nad oknem pigułka `BUILD_TIME_PAUSED` (DemonBubble) – czas stoi.
