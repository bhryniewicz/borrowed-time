# Ekran: Menu i samouczki HD (`scenes/screens/menu/`)

Źródło: 03_ekrany §16 (render 640×360 → HD), zrzuty `assets/Ekrany_zrzuty/menu_glowne_*.png`, `ustawienia.png`, `ostrzezenie_o_tresciach_*.png`, `plansza_3_*.png`, `menu_pauzy.png`; system designu – sekcja **Ekrany · Menu i samouczki** (HD od M12); DECYZJE F4, F13, T1, T2, D27, D29, D133; mechanika `mechaniki/ustawienia_i_zapis.md` §2–6, `API.md` §2.7, §3.m12, §4.10, `mechaniki/14_samouczki.md` §10.2; Q-222.
Piasek: menu główne/ostrzeżenie/intro – bez życia; menu pauzy – stoi (`open_menu` → `Hourglass.push_pause(&"menu")` w logice); ustawienia/credits – nad menu, stan jak pod spodem.

Wszystkie ekrany: `Control` 1920×1080 (kotwice pełne), budowane w kodzie (`scripts/ui/*_screen.gd`, klocki `MenuBits`). Przyciski = akcje z `GameAPI.available_actions()` (`enabled`, `why_disabled` → tooltip `WHY_*`), ustawienia – `Settings.set_value`. Teksty `tr()` (`UI_MENU_*`, `UI_PAUSE_*`, `UI_SETTINGS_*`, `UI_WARN_*`, `UI_INTRO_*`, `UI_CREDITS_*`, `UI_KEY_*`). Dźwięki UI: `AudioHub.play("ui_click" | "ui_hover" | "ui_back")`, blipy demona `demon_blip_low|mid|high` (MenuBits.blip – co drugi znak).

## 1. Ostrzeżenie o treściach (`content_warning.tscn`, `ContentWarningScreen`)

| Element | Położenie / styl | Dane / akcja |
| --- | --- | --- |
| Tło | `void` pełny ekran | – |
| Okno | `PanelMenuWindow` 1320 px, środek | – |
| Znak „18” | 96×96 `PanelMenuAlarm` (ink 4 + `alarm` 4), cyfry Silkscreen 32 `alarm` | treść dla dorosłych = zagrożenie |
| Tytuł / PEGI | `UI_WARN_TITLE` 32 `bone`, `PEGI 18` 24 `flesh` | – |
| Akapit | Pixelify 22 `bone-shade`, zawijanie | `UI_WARN_BODY` |
| Karty krwi | 2 × `PanelChoice` / `PanelChoiceOn` (wybrana: ramka `bone`), tytuł 24, opis 22, podgląd 186 px (`PanelSlotDark`): Łoże ×2 + ofiara ×3; FULL – plamy `stain_*` ×3, REDUCED – `machine_rack_reduced`, bez plam | klik / ← → → `Settings.set_value(&"blood_mode", …)` od razu |
| Stopka | `UI_WARN_LATER` 16 `flesh`; `CONTINUE` primary 320×64 – wyłączony do wyboru (`UI_WARN_PICK_FIRST`) | `Settings.set_value(&"content_warning_seen", true)` → `main.gd` idzie dalej |

## 2. Intro (`intro.tscn`, `IntroScreen`)

Plansze z `DB.intro` (`data/intro.json`, 5 × `{id, text_key, art_id, reduced}`).

| Element | Położenie | Uwagi |
| --- | --- | --- |
| Ilustracja | (120, 72), 560×200 ×3 = 1680×600, ramka `ink` 4 | `intro_pact`, `intro_hourglass`, `intro_cellar` (`_reduced` przy krwi ograniczonej), `intro_years`, `intro_scars` – placeholdery z istniejących sprite'ów |
| Licznik | `n / 5` Silkscreen 24 `flesh`, prawy górny róg | – |
| Awatar | `PanelAvatar` 120×120 (120, 716), `demon_portrait` ×4 | – |
| Dymek | `PanelSpeech` 1528×188 (272, 716): `THE DEMON` (LabelSpeechWho) + tekst LabelSpeech, literka po literce `1 / tutorial.blip_chars_per_s` s, blipy | `reduce_motion` – od razu cały tekst |
| Przyciski | `SKIP` (ButtonMenu 300, x 120), `NEXT` / `TO THE MENU` (primary 300, x 1500), y 960; podpowiedź `ENTER NEXT · ESC SKIP` | Enter/klik: najpierw dopisuje tekst, potem dalej; Esc / SKIP / koniec → `Settings.set_value(&"intro_seen", true)` |

## 3. Menu główne (`main_menu.tscn`, `MainMenuScreen`)

| Strefa | Zawartość |
| --- | --- |
| Lewa kolumna x 120, od y 96 | znak `logo_mark` ×3 (144×144) + `BORROWED TIME` LabelTimer 64 `bone` z kreską `blood` 6 px; podtytuł `UI_MENU_TAGLINE` Pixelify 22 `flesh`; przyciski 468×64 (odstęp 16): `CONTINUE` (`continue_run`; primary, gdy jest zapis, pod nim `LIFE n · POSTAĆ · CIRCLE r · m:ss` 16 `bone-shade` z `menu.run`), `BEGIN` (`next_life`; primary bez zapisu), `SCAR TREE` (`open_scar_tree`), (zakładki CIRCLE usunięte – D177, okno wyboru Kręgu niżej), `SETTINGS`, `CREDITS` (`show_screen`), `QUIT` (`quit`); stopka `PEGI 18 · WORKING BUILD` 16 `flesh` (y 1016) |
| Prawa część x 960… | tło `menu_cellar` ×3 (ściana, posadzka od y 792, łańcuchy, rura z mocowaniami), 6 żarówek `bulb_on` ×3 z `bulb-glow`, demon za ladą `demon_counter_centre` ×3, klepsydra `ui_hourglass` ×10, plamy `stain_*` ×3 (tylko krew pełna – reakcja na `settings_changed`). Przy `aspect=expand` część prawa rośnie w prawo. |
| Okno ABANDON | BEGIN przy zapisanym życiu (porzucenie bez rozliczenia, ROBOCZE Q-224 b): szachownica + `PanelMenuWindow` 720, tytuł `alarm` (utrata postępu), `KEEP IT` (fokus) / `ABANDON` (`ButtonWarn`) |

Hooki Animatora: `menu_bulb_flicker` (żarówki), `menu_hourglass_idle` (klepsydra) – `UiAnim`, gdy wpis istnieje w `assets.json`.

## 4. Menu pauzy (`pause_menu.tscn`, `PauseMenuScreen`)

Szachownica 1 px `void` (×3) nad Piwnicą (z `PausedBadge` i paskami pauzy pod spodem), okno `PanelMenuWindow` 600: `PAUSED` 32 + kreska `blood`, `THE SAND STANDS · m:ss` 16 `flesh`, `RESUME` (primary, fokus), `SETTINGS`, `SAVE & MAIN MENU` (`main_menu`; pod spodem `YOUR LIFE WAITS FOR CONTINUE` albo powód `WHY_DECISION_OPEN`), `QUIT` (`quit`; przy zablokowanym zapisie akapit o ostatnim autozapisie), podpowiedź `ESC RESUME`. Esc = `resume` (main.gd).

## 5. Ustawienia (`settings.tscn`, `SettingsScreen`)

Szachownica + okno 960 (ok. 700 px wys.): tytuł, zakładki `GAME · VIDEO · AUDIO · CONTROLS` (TabButton, aktywna `blood`), wiersze etykieta 24 (380 px, zawijanie PL) + kontrolka, stopka `SAVED INSTANTLY` + `BACK` (primary). Esc/BACK – `close_screen`.

| Zakładka | Wiersze (klucz `Settings` / akcja) |
| --- | --- |
| GAME | BLOOD – para `FULL`/`REDUCED` (`blood_mode`) + opis; REDUCE MOTION (`reduce_motion`, CheckBox); SCREEN SHAKE (`screen_shake`); LANGUAGE (`locale`, OptionButton `ENGLISH`/`POLSKI`); TUTORIAL – stan `ON/OFF` + `TURN OFF` (`skip_tutorial`) + `RESET` (`reset_tutorial`) |
| VIDEO | FULLSCREEN (`fullscreen`); WINDOW SIZE (`window_size`, `Settings.WINDOW_SIZES`; wyłączone przy pełnym ekranie); VSYNC (`vsync`); INTEGER SCALE (`scale_mode` integer/fractional, D27) + opis |
| AUDIO | MASTER / MUSIC / EFFECTS / DEMON'S VOICE – HSlider 0–100% krok 10 (`volume_*`), procent obok |
| CONTROLS | tylko odczyt: ESC, F11, M, LPM, PPM, ENTER, < > – klawisze `PanelKeycap`; rebinding poza MVP |

Theme M12: `OptionButton` (styl `ButtonSecondary`, strzałka `option_arrow` 14×8), `PopupMenu` (`popup`: ink 4 + `panel` 3, `void-2`, cień 6; wiersz pod kursorem `popup_hover`), `HSlider` (tor `slider_track` ink 3 / `void`, wypełnienie `slider_fill` `bone-shade` – celowo nie piasek, uchwyt `slider_grabber` 16×32 `bone`, hover z ramką `scab`), `CheckBox` (`check_box` / `check_box_on` 28×28, ptaszek schodkami), panele `PanelMenuWindow`, `PanelMenuAlarm`, `PanelChoice(On)`, przycisk `ButtonMenu`.

## 6. Credits (`credits.tscn`, `CreditsScreen`)

Szachownica + okno 960, lista w `ScrollContainer` 880×560 z `data/credits.json` (`sections[] {title_key|title, lines[]}` – plik Kustosza, format ROBOCZY), brak pliku → `UI_CREDITS_EMPTY`; zawsze sekcja `FONTS` (Silkscreen, Pixelify Sans – SIL OFL 1.1). `BACK`.

## 7. Samouczek – dymek i podświetlenie

- Kwestie samouczka mówi demon na dolnym pasku (`DemonSpeech`, literka po literce + blipy) – bez osobnego okna i bez pauzy (T1–T2; stare okno z makiety 640×360 nieaktualne).
- `TutorialHint` (`scripts/ui/tutorial_hint.gd`, węzeł `Main/Overlay/TutorialHint`): na `tutorial_hint {target, ttl_s}` obrysowuje element z grupy `hint_<target>` ramką `bone` 3 px; puls 2 klatki co 0,4 s (ramka 6 px / 9 px od krawędzi), `reduce_motion` – statyczna; znika po `ttl_s`, po kliknięciu w cel, przy menu i zmianie ekranu.
- Zapisane cele (M12): `hourglass`, `chute`, `machine`, `tab_machines`, `tab_crystals`, `tab_helpers`, `tab_envelopes`, `tab_rooms`, `tab_demon`, `hand_button`, `fine_print_button`, `offer_button`, `last_chance_button`, `effect_chips`, `threshold`, `survivor_card`, `helper_card`, `shackles`, `years`, `scar_tree_button`. Pozostałe id z `mechaniki/14` §10.2 (np. `currency`, `slots`, `streak`, `perk_root`, `counter_item`, `room_map`, `chapel_altar`, `schematic_row`, `upgrade_hub`, `pact_cards`, `character_arrows`…) – bez podświetlenia do czasu tagu (lista w `audyt_M12.md`).

## Stany

domyślny · z zapisem (CONTINUE primary) · bez zapisu (CONTINUE wyłączone, `NO SAVED LIFE`) · Kręgi > 1 · pauza z decyzją (MAIN MENU wyłączone) · krew ograniczona (bez plam, plansza 3 `_reduced`, podgląd karty) · ogranicz ruch (tekst od razu, ramka podpowiedzi statyczna) · PL (zawijanie etykiet, Q-004).

## Zrzuty (M12, 1920×1080)

`tests/scenes/m12_menu_probe.tscn` – stany `warning`, `warning_pick`, `intro`, `intro3`, `menu`, `menu_save`, `confirm`, `settings_game|video|audio|controls`, `pause`, `pause_decision`, `credits`, `hint`; `--locale=pl`, `--blood=reduced`, `--motion=reduced`. Kopie w systemie designu: `Menu/screens/m12-*.png`.

## Brakujące API i grafika

- API: brak (Q-222 zrealizowane). Krąg: zasady z `snapshot().circle_rules`.
- Grafika docelowa (po MVP, `04_assety.md`): logo i ikona aplikacji (Q-005, M14), 5 ilustracji intro HD rysowanych ręcznie, tło menu; animacje Animatora (`menu_bulb_flicker`, `menu_hourglass_idle`, `hint_pulse`).

## Wybór Kręgu (E7, D177, 09.11.2026)

- `BEGIN` przy `menu.circles_unlocked > 1` otwiera okno `CHOOSE YOUR CIRCLE` (PanelMenuWindow 1080×824, ramka `panel` 4 px, przyciemnienie `void` 0,72); przy 1 Kręgu `BEGIN` startuje od razu (jak dotąd).
- Rząd 3 kafli 240×300 (odstęp 24) z `menu.circles` [{circle, unlocked, chosen, threshold, stage_pcts, rule_key, rule_args}]: medalion v3 `icon_circle` 168×168 (liniowo), `CIRCLE n` LabelTitle 24, `THRESHOLD n YEARS` LabelLabel 16. Wybrany – ramka `blood` 4 px; odblokowany – `panel` (hover `ash-light`); zablokowany – tło `void`, ramka `void-2`, medalion alfa 0,35 + kłódka `icon_lock_closed` 56×64 na środku, `LOCKED` `flesh-dark`, bez kliku.
- Strzałki `<` `>` (56×64) przewijają okno o 1, gdy Kręgów w danych jest > 3; na start wybrany Krąg na środku.
- Klik kafla = `select_circle {circle}` (zdarzenie `circle_selected` → odświeżenie okna).
- Pod rzędem (F9): `CIRCLE n · THRESHOLD n YEARS` 24 `bone`, zasada (Pixelify 22, `rule_key` + `rule_args`), `SHACKLES AT 25 · 50 · 75 · 90% OF THE THRESHOLD` 16 `flesh` (stage_pcts × 100 – tylko formatowanie).
- `BACK` (Esc) zamyka okno; `DESCEND` (ButtonPrimary 360) = start: przy zapisanym życiu najpierw ABANDON, potem `next_life` bez `circle`.
- Klucze: `UI_MENU_CIRCLE_TITLE`, `UI_MENU_CIRCLE_START`, `UI_MENU_CIRCLE_LOCKED`, `UI_MENU_CIRCLE_STAGES_FMT` (`art/v3/strings_E7.csv`).
- Zrzut: `~/Downloads/v3-zrzuty/13_ekrany_1do1/menu_kregi_porownanie.png`; sonda e7 usunięta 10.11.2026 (sprzątanie po v3) – zrzuty menu: `tests/scenes/m12_menu_probe.tscn`.

## Przejścia ekranów (E7, D185)

`scenes/ui/transition_layer.tscn` (`TransitionLayer`, CanvasLayer 50, dziecko `ScreenRouter` w `main.tscn`) słucha `screen_opened/closed` i gra taśmę Animatora `assets/anim/transition/transition.tres` przykrytą do okna (640×360 × skala okna, LINEAR): `sand` – build, upgrade_tree; `ink` – drafting, scar_tree; `hourglass` – counter; `veil` – envelope, backroom i pomieszczenia; `veil` ×1,5 – hand, offer. Stary ekran (zrzut ostatniej klatki) trzyma się pod taśmą do `hit_frame`, potem widać nowy. Blokada myszy najwyżej przez czas taśmy (+50 ms); w trakcie przejścia kolejne zdarzenia bez nowej taśmy; `reduce_motion` i headless – bez nakładki; pauza piasku bez zmian. GIF-y przed/po: `13_ekrany_1do1/przejscia/`.
