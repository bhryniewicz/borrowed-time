# Ekran: Samouczek modalny (`Main/TutorialModal`)

Źródło: decyzja autora 14.11.2026 (D250 – zapis Kustosza): „Cały ekran ciemnieje, jest jeden obiekt, który ma czerwone obramowanie, i demon ma dialog i tłumaczy; aby przejść dalej, gracz musi kliknąć DALEJ, a nie że automatycznie idzie dalej.” Samouczek tylko po polsku. Zastępuje okno z makiety 640×360 (03_ekrany „Dymek samouczka” – nieaktualne) i dymek samouczka na dolnym pasku (menu.md §7 – zostaje tylko niemodalna ramka `TutorialHint`).
Piasek: **stoi** – pauzę `tutorial_modal` robi logika (TutorialSystem), UI tylko pokazuje.
Skrypt: `scripts/ui/tutorial_modal.gd` (`class_name TutorialModal`, CanvasLayer 20 w `scenes/main/main.tscn`, `process_mode = ALWAYS`). Rejestr celów: `docs/grafika/hint_targets.md`.

## Kontrakt (Mechanik – `docs/mechaniki/API.md`)

| Kierunek | Nazwa | Pola / użycie |
| --- | --- | --- |
| zdarzenie | `EventBus.tutorial_step` | `{flag, index (0-based), count, key, args, hint_target, target}` – pokaż/odśwież okno; tekst `tr(key).format(args)`; cel = grupa `hint_<hint_target>`; `target` niepusty = ekran między życiami (okno działa tak samo) |
| zdarzenie | `EventBus.tutorial_closed` | `{flag, count}` – schowaj okno |
| akcja | `GameAPI.decide({"id": "tutorial_next"})` | klik DALEJ / ROZUMIEM, Enter, Spacja (gdy tekst już dopisany) |
| odczyt | `GameAPI.tutorial_active() -> Dictionary` | krok przy starcie sceny, po zamknięciu menu i przy każdej zmianie ekranu (pusty = brak) |

## Układ (px ekranu 1920×1080; przy `aspect=expand` – rozmiar okna gry)

| Warstwa | Węzeł | Opis |
| --- | --- | --- |
| Blokada | `Block` (Control, pełny ekran, `MOUSE_FILTER_STOP`) | łapie całą mysz – poza przyciskiem nic nie działa (też w dziurze) |
| Przyciemnienie | 4 × `ColorRect` `Color(Pal.VOID, 0,72)` (= `MenuBits.DIM_ALPHA`) | nad / pod / lewo / prawo od dziury; bez celu – jeden na cały ekran |
| Dziura | – | prostokąt celu + 8 px, przycięty do ekranu; cel widoczny normalnie |
| Ramka | `Frame` (Control, `_draw`) | od zewnątrz: `void` 1 px, `blood` 3 px, `void` 1 px; klatka 2 pulsu – o 3 px dalej (co 0,4 s); przy krawędzi ekranu ramka zostaje w środku |
| Okno | `Window` (`J4Box`: `ink` 4 + `scab` 3, wnętrze `void-2`, twardy cień 6 `ink`, wnętrze 20/18/22/20) | szer. 820, wys. wg tekstu (min. ok. 236) |
| Portret | `J4Box` `ink` 3 + `scab` 2 + `TextureRect` 144×144 | miniatura demona v7 `j4f_demon_mini_<neutral|speaking>_p<faza>` (faza z `run.demon_phase`, `_reduced` przy krwi ograniczonej – `J4Bits.demon_mini`), filtr liniowy z manifestu |
| Nagłówek | `DEMON` (LabelLabel 16 `bone-shade`, WIELKIE) + licznik `2/5` (LabelLabel 16 `flesh`) | licznik ukryty przy `count` = 1 |
| Tekst | Label `LabelBody` (Pixelify 22) `bone`, zawijanie słów, szer. 576 | literka po literce `1 / ui.demon_type_cps` s + blipy (`MenuBits.blip`) |
| Przycisk | `ButtonPrimary` 240×64, wyrównany do prawej | `DALEJ` (`UI_TUT_NEXT`), w ostatnim kroku `ROZUMIEM` (`UI_TUT_DONE`); bez fokusu (Enter/Spacja obsługuje `_input`) |

**Położenie okna** (margines 40 od krawędzi, 32 od dziury): cel w górnej połowie → okno na dole (wyśrodkowane), w dolnej → u góry; jeśli zachodzi na dziurę – róg po przeciwnej stronie w poziomie, potem bok, potem pozostałe rogi. Bez celu – środek ekranu.

## Cel

- Pierwszy węzeł z grupy `hint_<hint_target>`: widoczny, o niepustym prostokącie (kontener bez rozmiaru = suma widocznych dzieci, do 3 poziomów – `TutorialModal.target_rect`) i **nieprzykryty** ekranem z `scenes/screens/` leżącym nad nim (później w drzewie, bez wspólnego przodka; np. cel w Piwnicy przy otwartej Ladzie = przykryty).
- Brak celu, pusty `hint_target` albo cel przykryty → całe przyciemnione, okno na środku. Cel szukany ponownie co 0,25 s (ekran dopiero się układa, przebudował węzły) i po każdej zmianie ekranu.
- Cel przesuwa się (przewijanie, animacja) – dziura i ramka idą za nim co klatkę.

## Stany

| Stan | Wygląd |
| --- | --- |
| krok z celem | dziura + ramka `blood`, okno po przeciwnej stronie |
| krok bez celu | całe przyciemnione, okno na środku |
| pisanie | tekst rośnie; pierwszy DALEJ / Enter tylko dopisuje do końca, drugi woła `tutorial_next` |
| ostatni krok | przycisk `ROZUMIEM` |
| menu (Esc / menu główne) | okno schowane (`menu_opened`), wraca po `menu_closed` (odczyt `tutorial_active`) |
| krew ograniczona | portret `_reduced` (fazy 2–3) |
| ogranicz ruch | tekst od razu, ramka statyczna (klatka 1), portret bez podmiany |

## Teksty

`UI_TUT_NEXT` `DALEJ`, `UI_TUT_DONE` `ROZUMIEM`, `UI_TUT_COUNT_FMT` `{i}/{n}`, `UI_TUT_WHO` `DEMON` – w `locale/strings.csv` z polskim tekstem w obu kolumnach (samouczek tylko po polsku). Teksty kroków `TUT_*` – fala 2.

## Weryfikacja

- Sonda `tests/scenes/tut_screens_probe.tscn` przez `z01_capture.tscn`: `godot --path . --resolution 1920x1080 res://tests/scenes/z01_capture.tscn -- --probe=tut --state=<tl|br|none|years|last|counter|scar> --out=<plik>.png --wait=3.0` (krok wysyłany `EventBus.tutorial_step`; prawdziwy samouczek wyłączony `tutorial_skip`). Zrzuty: `~/Downloads/v3-zrzuty/samouczek_{tl,br,none,years,counter,scar}.png`.
- Test GUT `tests/scenes/test_tutorial_modal_ui.gd` (dziura wokół celu, okno poza dziurą, środek bez celu, licznik, ROZUMIEM, pierwszy klik dopisuje, `tutorial_closed`, blokada myszy).
- Lista widocznych celów na dowolnym stanie sondy: dodaj `--dump-hints` do `z01_capture` (wypisuje `HINT <id> <prostokąt>`).

## Otwarte

- Po fali 2 (teksty kroków PL) – zrzut z prawdziwego przebiegu samouczka (wtedy też sprawdzić długie kwestie: okno rośnie w dół, przy celu na dole ekranu okno idzie do góry).
