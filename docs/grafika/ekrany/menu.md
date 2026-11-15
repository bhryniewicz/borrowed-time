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

## 3. Ekran startowy (`main_menu.tscn`, `MainMenuScreen`) – Z16, D211 (14.11.2026)

Plan przeglądu §2 (`docs/przeglad_13_11/plan/borrowed-time-plan-zmian.md`) – zastępuje układ M12/v3 (lewa kolumna, ilustracja z demonem, PEGI, CREDITS, SCAR TREE).

| Strefa | Zawartość |
| --- | --- |
| Tło (cały ekran, `MenuBackdrop`) | Piwnica z ilustracji v3 (`cellar_wall` + `cellar_floor` + `cellar_chute` w lewym górnym rogu, D222; „cover”, filtr liniowy, krew ograniczona – `_reduced`) → dalekie klepsydry (rozmyte) → shader `shaders/menu_backdrop.gdshader`: rozmycie (mipmapy ekranu + 9 próbek), przyciemnienie `void` 42 %, czerwony fad `blood` od dołu (dolne 50 % ekranu, do 55 %), zielona poświata Dusz `grace` nad Zsypem pulsująca co 4 s (0,16–0,42) → średnie i bliskie klepsydry. Klepsydry: taśmy Animatora `hourglass_rain_tumble_small_far` (6 × 64 px, 16 px/s), `…_big_mid` (3 × 112 px, 30 px/s, modulate `flesh`), `…_big_near` (2 × 150 px, 44 px/s, modulate `flesh-dark`) – opadają w dół i wracają na górę, lekkie wahanie. Fad i poświata to tło traktowane jak ilustracja v3 (D175) – UI nad nim zostaje płaskie. |
| Tytuł (`Title`) | `BORROWED TIME` – osobne litery na górnej połowie elipsy (środek 960, 372; ry 250; rx = ½ szer. napisu × 1,14), obrót = nachylenie stycznej („napis nad bramą”). Silkscreen **Bold** 96 (`assets/fonts/Silkscreen-Bold.ttf` – ta sama rodzina co nagłówki; system designu nie ma kroju blackletter – pytanie Q51), `bone`, obrys 4 px `bone` (pogrubienie), twardy cień 6 px `scab` z obrysem. „Oddycha” – jasność ±5 % sinusem 4 s (`modulate`). |
| Logo (`Title/LogoSlot`) | puste miejsce 176×176 pod szczytem łuku – logo powstanie w Z23 (Q42); obecne `logo_mark` nie jest używane. |
| Tabliczki (`Buttons`, środek, x 680…1240, od y 452, odstęp 20) | `PlaqueButton` 560×80 (Silkscreen 32): `CONTINUE` – tylko gdy akcja `continue_run` jest aktywna; 560×112, druga linia hd-label 16 `bone-shade`: `LIFE 7 · Watchmaker · 12:40 · 34 YEARS` (z `preview` akcji = `Save.run_info`; czas `m:ss` bez słowa „sand”; Lata – `UI_MENU_SAVE_YEARS_FMT`); wyróżniona przy zapisie. `NEW LIFE` (`next_life`; bez zapisu pierwsza i wyróżniona; przy zapisie okno ABANDON, przy > 1 Kręgu okno wyboru Kręgu – bez zmian). `SCAR TREE` (`open_scar_tree`; **runda 2 – decyzja autora 14.11, zmienia D211**: menu ma 5 tabliczek; przy zapisanym życiu Drzewo w podglądzie `LIFE IN PROGRESS`, `< MENU` wraca do menu). `SETTINGS` (`show_screen settings`). `QUIT` (`quit`). Kolumna od y 440, odstęp 18. Fokus startowy na pierwszej tabliczce. |
| Usunięte (D211) | PEGI (`UI_MENU_FOOTER`), numer buildu (jest na dole Ustawień), `CREDITS`, podtytuł, ilustracja `menu_cellar` z demonem i klepsydrą. |
| Okno ABANDON | jak w M12 (przyciemnienie `void`, ramka `blood`, tytuł `alarm`), przyciski – tabliczki `KEEP IT` (wyróżniona, fokus) / `ABANDON`. |

„Ogranicz ruch”: tytuł nie oddycha, klepsydry stoją (klatka 0), poświata stała (0,3), tabliczki bez kropli i przesunięć. Krew ograniczona: tło `_reduced`.

Lata: z nagłówka zapisu (`Save.run_info().years`, Q-273 – zrobione 14.11).

## 4. Menu pauzy (`pause_menu.tscn`, `PauseMenuScreen`)

Szachownica 1 px `void` (×3) nad Piwnicą (z `PausedBadge` i paskami pauzy pod spodem), okno `PanelMenuWindow` 600: `PAUSED` 32 + kreska `blood`, `THE SAND STANDS · m:ss` 16 `flesh`, `RESUME` (primary, fokus), `SETTINGS`, `SAVE & MAIN MENU` (`main_menu`; pod spodem `YOUR LIFE WAITS FOR CONTINUE` albo powód `WHY_DECISION_OPEN`), `QUIT` (`quit`; przy zablokowanym zapisie akapit o ostatnim autozapisie), podpowiedź `ESC RESUME`. Esc = `resume` (main.gd).

## 5. Ustawienia (`settings.tscn`, `SettingsScreen`) – Z17, D211 (14.11.2026)

Przyciemnienie `void` + okno `PanelMenuWindow` 1040×960 (y 60…1020): tytuł `SETTINGS` + kreska `blood`, rząd zakładek-tabliczek (`PlaqueButton` 222×64 bez pieczęci, `toggle_mode`; wybrana – wciśnięta z obwódką `blood`), treść zakładki, stopka: `SAVED INSTANTLY` + **numer buildu** (`application/config/version`; brak – `WORKING BUILD`; jedyne miejsce buildu) i `BACK` (tabliczka 240×72, wyróżniona). Esc/BACK – `close_screen`.

| Zakładka | Wiersze (etykieta Silkscreen 24, 400 px + kontrolka) |
| --- | --- |
| AUDIO (Dźwięk) | MASTER / MUSIC / EFFECTS / CLOCK / DEMON'S VOICE – `ChainSlider` (łańcuch z ciężarkiem, 0–100 % krok 10, procent obok); CLOCK (Z18) = `Settings.volume_clock`, szyna `Clock` – tykanie zegara tylko w ostatnich 30 s piasku |
| VIDEO (Obraz) | FULLSCREEN, VSYNC, INTEGER SCALE (opis w tooltipie), REDUCE MOTION, SCREEN SHAKE – `LeverToggle` (dźwignia); WINDOW SIZE – `OptionButton` (wyłączony przy pełnym ekranie); BLOOD – para tabliczek `FULL` / `REDUCED` + opis |
| CONTROLS (Sterowanie) | klawisze (tylko odczyt, `PanelKeycap`), `UI_SETTINGS_CONTROLS_NOTE`, LANGUAGE (`OptionButton`), TUTORIAL – stan + tabliczki `TURN OFF` (`skip_tutorial`) / `RESET` (`reset_tutorial`) |
| CREDITS | lista twórców `CreditsScreen.fill` (ta sama co napisy końcowe) w `ScrollContainer` |

Zakładka GAME (M12) zniknęła – jej wiersze są w VIDEO (krew, ruch, wstrząsy) i CONTROLS (język, samouczek).

## 6. Credits (`credits.tscn`, `CreditsScreen`) i napisy końcowe (`CreditsRoll`) – Z17

- Przycisku `CREDITS` nie ma w menu głównym (D211). Lista żyje w zakładce CREDITS Ustawień i w napisach końcowych; ekran `credits.tscn` zostaje dla `show_screen credits` (okno 960, lista `CreditsScreen.fill`, `BACK` – tabliczka; bez `logo_mark`).
- Lista: `data/credits.json` (`sections[] {title_key|title, lines[]}` – plik Kustosza, format ROBOCZY; brak pliku → `UI_CREDITS_EMPTY`) + zawsze sekcja `FONTS`.
- **Napisy końcowe** (`scripts/ui/credits_roll.gd`): po planszy `NEW CIRCLE UNLOCKED` przycisk `CONTINUE · DESCEND` otwiera pełnoekranową nakładkę – tło `void`, kolumna 960 px na środku: `CREDITS` (LabelPlaque + kreska `blood`), lista wyśrodkowana, na końcu `THE CIRCLE TURNS AGAIN`; przewijanie w górę 48 px/s; tabliczka `CONTINUE` (300×72) w prawym dolnym rogu przez cały czas. Koniec przewijania, CONTINUE, Enter albo Esc → `continue_end`. „Ogranicz ruch” – lista stoi na środku.

## 7. Samouczek – dymek i podświetlenie

> **Od 14.11.2026 (D250) samouczek jest modalny** – okno demona z DALEJ nad przyciemnionym ekranem z czerwoną ramką wokół celu: spec `ekrany/tutorial_modal.md`, rejestr celów `hint_targets.md`. Poniższy opis dotyczy niemodalnych podpowiedzi (`TutorialHint`), które zostają.

- Kwestie samouczka mówi demon na dolnym pasku (`DemonSpeech`, literka po literce + blipy) – bez osobnego okna i bez pauzy (T1–T2; stare okno z makiety 640×360 nieaktualne).
- `TutorialHint` (`scripts/ui/tutorial_hint.gd`, węzeł `Main/Overlay/TutorialHint`): na `tutorial_hint {target, ttl_s}` obrysowuje element z grupy `hint_<target>` ramką `bone` 3 px; puls 2 klatki co 0,4 s (ramka 6 px / 9 px od krawędzi), `reduce_motion` – statyczna; znika po `ttl_s`, po kliknięciu w cel, przy menu i zmianie ekranu.
- Zapisane cele (M12): `hourglass`, `chute`, `machine`, `tab_machines`, `tab_crystals`, `tab_helpers`, `tab_envelopes`, `tab_rooms`, `tab_demon`, `hand_button`, `fine_print_button`, `offer_button`, `last_chance_button`, `effect_chips`, `threshold`, `survivor_card`, `helper_card`, `shackles`, `years`, `scar_tree_button`. Pozostałe id z `mechaniki/14` §10.2 (np. `currency`, `slots`, `streak`, `perk_root`, `counter_item`, `room_map`, `chapel_altar`, `schematic_row`, `upgrade_hub`, `pact_cards`, `character_arrows`…) – bez podświetlenia do czasu tagu (lista w `audyt_M12.md`).

## Stany

domyślny · z zapisem (CONTINUE primary) · bez zapisu (CONTINUE wyłączone, `NO SAVED LIFE`) · Kręgi > 1 · pauza z decyzją (MAIN MENU wyłączone) · krew ograniczona (bez plam, plansza 3 `_reduced`, podgląd karty) · ogranicz ruch (tekst od razu, ramka podpowiedzi statyczna) · PL (zawijanie etykiet, Q-004).

## Zrzuty (M12, 1920×1080)

`tests/scenes/m12_menu_probe.tscn` – stany `warning`, `warning_pick`, `intro`, `intro3`, `menu`, `menu_save`, `confirm`, `settings_game|video|audio|controls`, `pause`, `pause_decision`, `credits`, `hint`; `--locale=pl`, `--blood=reduced`, `--motion=reduced`. Kopie w systemie designu: `Menu/screens/m12-*.png`.

## Zrzuty Z15–Z17 (14.11.2026)

`tests/scenes/z16_menu_probe.tscn` – stany `menu`, `menu_save`, `settings_audio|video|controls|credits`, `roll`, `plaque` (arkusz stanów tabliczki, łańcucha i dźwigni); `--locale=pl`, `--motion=reduced`, `--blood=reduced`. Kopie: `~/Downloads/v3-zrzuty/14_przeglad/z16/`. Test: `tests/scenes/test_main_menu_continue.gd` (CONTINUE ukryte bez zapisu, linia zapisu z `Save.run_info`).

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
