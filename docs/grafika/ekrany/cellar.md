# Ekran: Piwnica (`scenes/cellar/cellar.tscn`)

Źródło (D56 – system designu wygrywa): system v121, `views/ScreenCellar.html` (HD v4, wariant D – demon na dolnym pasku; kopia `makiety_html/ScreenCellar.html`), sekcja `01-1-Ekrany.md` „Piwnica”, zrzut `assets/Ekrany_zrzuty/piwnica_hd_1920_1080_v4_zsyp_i_demon_na_dolnym_pasku.webp` (zrzut sprzed v120: `RING 60/120` i `CELL` – nieaktualne), DECYZJE W1–W3, D27, D28, D56; `mechaniki/13_piwnica_hud_demon.md`, `mechaniki/API.md`.
Piasek: płynie. Pauza tylko przez `Hourglass.push_pause` (akcja/system) – UI pokazuje stan (`pause_changed`).
Stan: **M1** – rama z rurami i żarówkami, tablica, prawy panel HUD, dymek demona, `LAST CHANCE` (zaślepka), `TIME PAUSED`. Ściana, posadzka, Maszyny, Ręka – M2+.
Skrypty: `scripts/ui/cellar.gd` (korzeń), komponenty same czytają stan (`Run`, `Hourglass`, `Settings`, `Meta`) i słuchają `EventBus`; jedyna akcja: `GameAPI.decide({"id": "dismiss_speech"})`.

## Układ (px ekranu 1920×1080; makieta: pozycje względem wnętrza ramy = +16 px)

| Strefa | Węzeł | Pozycja / rozmiar | Kotwice (aspect=expand, D27) |
| --- | --- | --- | --- |
| Tło | `Background` (`ColorRect` `void`) | cały ekran | pełne |
| Lewa strefa | `PlayField` (`Control`) | (12, 12), 1512×1056 | pełne; prawa −396, dół −12 |
| Rama | `PlayField/Frame` (`Panel`, `PanelFrame` / `PanelFrameAlarm`) | cała `PlayField`; ink 4 (alarm: `alarm` 4), blik `ash-light` 4 u góry, **pas `void-2` 4 u dołu**, `panel`, cień 6 | pełne |
| Rury, złączki, żarówki | `PlayField/FrameDeco` (`cellar_frame.gd`) | rury 10 px (`PipeH`/`PipeV`): góra (36, 36) dł. 1454, dół y 1026, lewa x 36 wys. 1000, prawa x 1480 (dół i prawa w większości pod polem); złączki 22×22: (30, 30), (1474, 30), (30, 1020), (1474, 1020), (30, 518), (1474, 518); żarówki 18×18 (środki): góra y 46 co 120 od x 46 (bez tych pod tablicą), dół y 1036 co 120, lewa x 46 co 125 od y 171 (bez y ≈ 546 przy złączce), prawa x 1492 co 125; poświata `bulb-glow` 34×34 + 54×54 | pełne; przy szerszym oknie rury się wydłużają, żarówki dochodzą co 120 / 125 |
| Pole gry | `PlayField/Field` (`Panel`, `PanelField`) | (72, 72)…(1496, 1040) | pełne |
| Tablica stanu | `PlayField/Plaque` (`plaque.tscn`) | **(462, 16), 620×76** (abs. x 462…1082) | góra-środek (offset −306 / +314 od środka `PlayField`) |
| `PausedBadge` | `PlayField/PausedBadge` (`paused_badge.tscn`) | pod tablicą, góra y 102, środek x ≈ 784 (środek pola) | góra-środek |
| `LastChanceButton` | `PlayField/LastChance` (`last_chance_button.tscn`) | (1034, 852), 440×86 – prawy dolny róg pola nad dolnym paskiem (system v121) | prawa-dół |
| Dolny pasek | `PlayField/BottomBar` (`Control`) | x 40…1496, y 960…1040 | dół, rozciąga się w poziomie |
| Awatar demona | `BottomBar/DemonSpeech/Avatar` (`PanelAvatar`) | **(264, 962), 84×84**: `void`, ink 4, ramka `scab` 3, cień 4, portret demona 20×20 ×3 | z paskiem |
| Dymek | `BottomBar/DemonSpeech/Bubble` (`PanelSpeech`) | **(368, 966), szer. 700**, rośnie w górę od y ≈ 1044; ogon 16×20 `ink` przy (352, 994) | z paskiem |
| Prawy panel | `RightPanel` (`right_panel.tscn`, `PanelSide`) | (1536, 12), 372×1056; ink 4, ramka `panel` 3, `void-2`, cień 6; treść od (1540, 16), szer. 364 | prawa krawędź, pełna wysokość |

Przyszłe strefy dolnego paska (M5/M8, makieta): przycisk Ręki (44, 974), przycisk oferty `FINE PRINT` (1094, 958).

### Prawy panel (od góry, makieta `.cl-side`)

| Blok | Węzeł | Wygląd | Dane |
| --- | --- | --- | --- |
| Klepsydra + KILLS | `HourglassHud` (`PanelHudHead`) | `panel`, blik `ash-light` 4, dół ink 4; klepsydra 14×21 ×5 (70×105), `SAND LEFT` 16 `flesh`, timer `hd-timer` 64, `1.0 S / S · LIFE n` 16 `flesh`; `KILLS` + pasek 10 px (`MeterThin`) + `+0:00 / 0:15` | `Hourglass.format_mmss(Run.sand_ticks)`, `Hourglass.rate()`, `Run.life_index`, `Hourglass.kill_bonus_given_s()`, stat `kill_bonus_cap_s_per_min` |
| Waluty | `Currency` (`PanelSectionVoid`) | kafle 2 kol.: Krew (`PanelTileScab`, ikona ×3, liczba 32, `STREAK ×1.00`, pasek 8 px `MeterStreak`), Dusze (`PanelTileAsh`, `CHOIR +0`) | `Run.blood`, `Run.souls`; Passa i Chór – zaślepki (M2/M6) |
| Zasoby | `Resources` (3 kol., `ResourceCounter` 34 px) | Gniazda `0/0`, Złom, Trofea `0/0`, Szczególni `0/0`, Blizny (`PanelTilePerm`) | `Run.slots_used/slots_total`, `Run.scrap`, `Meta.scars`; Trofea i Szczególni – zaślepki (M7/M2) |
| Waga | `Scales` (`PanelSectionDark`) | `THE SCALES` 16 `flesh`, kwadracik strefy + `50 / 50` 24; pasek 20 px, 3 strefy, znacznik `bone` 8×32 | zaślepka (M2/M9) |
| Zakładki | `Tabs` (6 × `TabButton` 50×50, odstęp 7) | ikony: Gniazdo ×3, Granat, Kat, Koperta, Klucz, Pakt ×2; aktywna `panel` + ramka `blood` | MACHINES aktywna; reszta disabled, podpowiedź `… · NOT YET` |
| Lista | `ListHead` + `List` | `MACHINES` 24 + `SLOTS 0 / 0` 16 `flesh`; `NO SCHEMATICS YET` (`LabelBody`) | M2: `MachineListItem` |

### Nieaktualne w makiecie / świadome różnice (nie przenosić)
- Makieta pokazuje timer `02:47`; w grze `m:ss` (`2:47`) – AC M1 i `Hourglass.format_mmss`.
- Kafel Dusz: pipsy Chóru (4 kwadraciki) – dopiero z liczbą miejsc w Chórze (M6); `· −10%` przy KILLS (Okup) – M4; `NEXT SHACKLES` i rozkład KILL/GAMBLE/SPARE pod Wagą – M9/M2.
- Tablica w makiecie jest 4 px na prawo od środka ramy (x 462); w grze offset trzyma tę wartość przy 1920, przy innych proporcjach tablica jest na środku ramy +4.
- Ściana, Zsyp, pierścienie, posadzka, Maszyny, Ręka, `FINE PRINT` – M2+.

## Elementy

| Element | Węzeł / komponent | Wariant Theme | Dane (odczyt / zdarzenie) | Akcja `GameAPI.decide` | Grafika (`id` z assets.json) |
| --- | --- | --- | --- | --- | --- |
| Rama | `Frame` | `PanelFrame` / `PanelFrameAlarm` | `Hourglass.alarm`, `alarm_started/ended` | – | `theme_9p_frame`, `theme_9p_frame_alarm` |
| Rury | `FrameDeco` | `PipeH`, `PipeV` | – | – | `theme_9p_pipe_h`, `theme_9p_pipe_v` |
| Złączki | `FrameDeco` | – | – | – | `frame_joint` |
| Żarówki | `FrameDeco` | – | alarm, `Settings.reduce_motion` | – | `bulb_on`, `bulb_alarm_0`, `bulb_alarm_1` |
| Tablica | `Plaque` | `PanelPlaque`, `LabelPlaque` | `Run.demon.mood()` → `HUD_PLAQUE_DEFAULT`; alarm → `HUD_PLAQUE_ALARM` (`alarm`) | – | `theme_9p_plaque` |
| Klepsydra HUD | `HourglassHud` | `PanelHudHead`, `LabelTimer`, `LabelMuted`, `MeterThin` | `sand_changed`, `sand_rate_changed`, `alarm_*`, `pause_changed`, `life_started` | – | `ui_hourglass`, `ui_hourglass_alarm`, `theme_9p_hud_head`, `theme_9p_stripes_pause`, `theme_9p_meter_thin` |
| `TIME PAUSED` | `PausedBadge` | `PausedBadge`, `LabelBadge` | `Hourglass.is_paused()`, `pause_changed` | – | `ui_hourglass_small`, `theme_9p_plaque_bone` |
| `LAST CHANCE` | `LastChance` | `ButtonLastChance` (disabled = `dim`) | widoczny przy `Hourglass.alarm`; tooltip `UI_NOT_YET` | – (M9: akcja z `available_actions`) | `theme_9p_last_chance`, `theme_9p_last_chance_dim` |
| Dymek demona | `DemonSpeech` | `PanelAvatar`, `PanelSpeech`, `LabelSpeechWho`, `LabelSpeech` | `demon_speech {key, args}` → `tr(key).format(args)`, `demon_speech_ended`, start: `Run.demon.current_json()` | klik (2.) → `dismiss_speech` | `demon_portrait`, `speech_tail`, `theme_9p_avatar`, `theme_9p_speech` |
| Prawy panel | `RightPanel` | `PanelSide`, `PanelSectionVoid/Dark`, `PanelTile*`, `TabButton` | `Run.*`, `Meta.scars`, `sand_changed`, `life_started/settled` | – | `icon_blood`, `icon_soul`, `icon_slot`, `icon_scrap`, `icon_trophy`, `icon_victim_mask`, `icon_scar`, `icon_crystal_garnet`, `icon_helper`, `icon_envelope_red`, `icon_key`, `icon_pact`, `theme_9p_*` |

## Stany

- **Domyślny:** tablica `+ THE DEMON +` (nastrój `neutral`), żarówki `bone` z poświatą, timer `bone`.
- **Alarm** (`alarm_started` … `alarm_ended`, histereza w `Hourglass`): rama `alarm`, żarówki `alarm` migają 2 kl./s (`bulb_alarm_0` zapalona / `bulb_alarm_1` `scab`, co 0,5 s; bez poświaty), klepsydra i timer `alarm`, tablica `LAST GRAINS` (`alarm`), `LAST CHANCE` widoczny (disabled), blok klepsydry drga o 1 px co 0,5 s (ROBOCZE).
- **Pauza** (`Hourglass.is_paused()`): blok klepsydry w paski 45° (`9p_stripes_pause`), podpis `SAND · PAUSED`, `PausedBadge` `TIME PAUSED · m:ss` pod tablicą. Dymek demona dalej znika po czasie (DemonSystem tickuje w pauzie).
- **Krew ograniczona:** w M1 brak elementów krwawych (ikona Krwi to waluta, nie gore).
- **Ogranicz ruch:** żarówki stale `alarm` (klatka 0), bez drgania HUD (także gdy `Settings.screen_shake = false`), dymek – pełny tekst od razu, awatar bez wsuwania.

## Juice
Typewriter dymka +1 znak / 30 ms (pierwszy klik dopisuje, drugi zamyka); wsunięcie awatara od dołu w 3 klatkach po 0,05 s (56 → 28 → 0 px); miganie żarówek 2 kl./s; drganie HUD w alarmie 1 px / 0,5 s.

## Brakujące API (atrapy w skryptach) i grafika
- `TODO(M2)` Passa (`STREAK ×n`, pasek) i strefa Wagi; `TODO(M6)` dochód Chóru; `TODO(M7)` Trofea / Haki; `TODO(M2)` Szczególni / miejsca; `TODO(M9)` `LAST CHANCE` – akcja z `available_actions()` (koszt w Latach, `why_disabled`). Pola dojdą z kamieniami – teraz bez prośby.
- Animacje (Animator): klepsydra `hourglass` (`flow` / `alarm_flow` / `empty`), żarówki jako `SpriteFrames` (dziś podmiana tekstur w `cellar_frame.gd`), awatar `talk`.
- Zrzuty kontrolne: `tests/scenes/cellar_state_probe.tscn` (`-- --state=normal|alarm|pause|reduced`), `tests/scenes/cellar_aspect_probe.tscn` (21:9, 16:10).
