# Ekran: Wybór postaci v6 (`scenes/screens/character_select/character_select.tscn`, `scripts/ui/character_select_screen.gd`)
Źródło: decyzja autora 14.11.2026 – paczka `borrowed-time-postacie-v6` (`INSTRUKCJA_DLA_LLM.md` §0–5, §7; makiety 1:1 `ScreenCharacterSelect.html`, `ScreenCharacterSelectLocked.html`; wzorce `podglad/wybor-v6-odblokowana.png`, `wybor-v6-zablokowana.png`); w systemie designu widoki `project/views/ScreenCharacterSelect*.html`, grupa Characters (system wstrzymany, D235 – tylko odczyt). DECYZJE H1–H4, D13, D22b; `mechaniki/12_postacie.md`; API.md §2.6, §4.9.
Piasek: **nie istnieje** (między życiami) – bez `PausedBadge`. **Bez demona.** Kwestia samouczka `FIRST_CHARACTER_SELECT` – wiersz Pixelify 22 `bone-shade` pod tytułem (56, 120), przycięty do 1178 px.
Stan: **v6 w grze (14.11.2026)**, postacie v4d. Zrzuty: `tests/scenes/m11_screens_probe` (stany `select*`).

## Warstwy i układ (px 1920×1080, wartości 1:1 z makiety)
| # | Element | Położenie | Treść |
| --- | --- | --- | --- |
| 1 | Tło | cały ekran | `bg_char_<id>` (1920×1080, liniowo; krew ograniczona `_reduced`), zablokowana `bg_char_locked` |
| 2 | Przyciemnienie | cały ekran | `ColorRect` + shader `shaders/char_select_dim.gdshader` (kolor = `Pal.INK` z uniformu): winieta – elipsa 42 %×62 % ze środkiem (33 %, 56 %), przezroczysta do 35 %, krycie 0,6 na brzegu; pod nią gradient pionowy 0,35 → 0 (18 %), 0 do 78 %, 0,7 na dole. To element ilustracji (tło), nie chrome UI |
| 3 | Postać | (421, 196) 448×700 | `char_<id>` 256×400 ×1,75, filtr liniowy, bez mipmap; cień: ta sama tekstura `ink` ×0,6 przesunięta o 10 px w dół. Zablokowana: `char_<id>_locked` z `modulate = ink` (jasność 0), krycie całości 0,94 |
| 4 | Tytuł | (56, 48) | `CHOOSE YOUR CHARACTER` Silkscreen 48, `bone`, twardy cień 5,5 `ink` – na ścianie, bez panelu |
| 5 | Chevrony | lewy (300, 470), prawy (934, 470), 56×112 | `Line2D` z antyaliasem (gładkie – ilustracja), linia 14, narożnik ostry, końce kwadratowe; punkty jak SVG makiety (`M44 10 L14 56 L44 102` / `M12 10 L42 56 L12 102`); `blood`, hover `alarm`; cień – druga linia `ink` przesunięta 5,5. Klik = poprzednia / następna (w kółko, także zablokowane) |
| 6 | Pasek miniatur | y 924, wyśrodkowany w x 0…1290, odstęp 22 | kafel 112×112: cień 4,4 `ink`, ramka 2 `panel` (wybrany: `alarm`), tło `void` (zablokowana `panel`), głowa `head_char_<id>` 108×108 (zablokowana `head_char_<id>_locked`, czarna + kłódka `icon_lock_closed` 22×22, 4 px od prawego górnego rogu); podpis Silkscreen 16 pod kaflem (+10): wybrana `bone`, odblokowana `bone-shade`, zablokowana `???` `flesh-dark`. Klik = wybór |
| 7 | Prawy panel | (1290, 0) 630×1080 | tło `void-2` ×0,97, lewa krawędź 4 `ink` + linia 3 `panel`, cień 8 px w lewo `ink` ×0,35. Treść od (1342, 56), szerokość 530; przycisk 48 px od dołu i boków |

### Prawy panel – odblokowana
1. Imię Silkscreen 56 (gdy nie mieści się w 530 – 48 / 40 / 32), `bone`, cienie 5 `scab` + 9 `ink`; odstęp 22.
2. Opis Pixelify 22 / linia 30, `bone-shade`: `CHAR_<ID>_DESC` (2–3 zdania; dziś tylko Pokutnik), brak klucza → `CHAR_<ID>_MOTTO`. Odstęp 34.
3. **BOON** – kafel (`void`, ramka 3 `ink`, linia 2 `panel`, pasek 4 `grace` z lewej, wcięcie 14/16): pole ikony 112 (`void-2`, ramka 3 `ink`, obrys 2 `panel`) z ilustracją 94 i znaczkiem `+` 32×32 (`bone`, znak `void`, ramka 3 i cień 3 `ink`) wystającym 12 px za róg; obok `BOON` 16 `flesh-dark`, tytuł 24 `bone` (`CHAR_<ID>_BOON_TITLE` + `boon_args`, jeśli jest), zdanie Pixelify 22 `bone-shade` (`CHAR_<ID>_BOON_DESC`, jeśli jest, inaczej `CHAR_<ID>_BOON` + `boon_args`). Odstęp 18.
4. **BANE** – to samo z paskiem `alarm` i znaczkiem `-` (`bone` na `blood`). Postać bez efektu (Skazaniec) – kafel bez ikony: `BOON` / `BANE` + `NONE` 24 `flesh-dark`.
5. `■ STARTS WITH ────` (kwadrat `blood` 10 z obrysem `ink` 2, Silkscreen 16 `bone-shade`, linia 3 `panel`; 34 nad, 12 pod) i kafel bez paska: ikona Maszyny startowej (`icon_machine_<id>`), nazwa 24, zdanie `UI_STARTS_WITH_DESC_FMT` z rodziną Maszyny.
6. Przycisk 530×84 przy dole: `BEGIN LIFE <n>` (`UI_BEGIN_LIFE_FMT`, n = `meta.lives_played + 1` cyframi rzymskimi – `CharBits.to_roman`), Silkscreen 32 `bone`, tło `blood`, blik 4 `alarm` u góry, 4 `scab` u dołu, ramka 4 `ink`, cień 6,6 `ink`.

### Prawy panel – zablokowana (`ScreenCharacterSelectLocked`)
Imię `???`, zagadka `CHAR_<ID>_LOCKED_HINT`, nagłówek `UNLOCK · ANY ONE OF` (`mode = any`) / `UNLOCK · ALL OF` (`all`) – przy jednym celu samo `UNLOCK`; kafle warunków: nazwa 24 `bone` (`UI_GOAL_*_NAME` z `target`) + postęp po prawej 24 `flesh` (`current / target`; czas przeżycia – samo `m:ss` jak w makiecie), pasek 12 (tło `ink`, wypełnienie `flesh`, obrys 2 `panel`); odstęp 12. Plus, minus i Maszyna startowa ukryte. Przycisk `LOCKED` nieaktywny (`panel`, blik `ash-light`, dół `void-2`, tekst `flesh-dark`).

### Ikony plus / minus (wygląd, `MOD_ICONS` w skrypcie)
| Postać | Plus | Minus | Start |
| --- | --- | --- | --- |
| Skazaniec | – (`NONE`) | – (`NONE`) | `icon_machine_key_chest` |
| Rzeźnik | `icon_machine_sand_cage` (Wyrok taniej) | `icon_machine_glass_walk` (Pokuta drożej) | `icon_machine_sand_cage` |
| Pokutnik | `icon_machine_glass_walk` (makieta) | `icon_machine_sand_cage` (makieta) | `icon_machine_glass_walk` (makieta) |
| Hazardzista | `icon_boon_gambler` (z danych – kość) | `icon_bane_gambler` (z danych – klepsydra) | `icon_machine_key_chest` |
| Zegarmistrz | `icon_executioner` (Kat na start) | `icon_bane_clockmaker` (z danych; `_reduced`) | `icon_machine_key_chest` |

Usunięte względem E4 (paczka §2): licznik `n OF 5 UNLOCKED`, okno sceny 1232×762, `CHARACTER n / 5`, `NEW`, podest, `FREE SPACE`, strzałki pikselowe z Q/E, ramka `ROSTER`, żetony LIFE / SCARS / YEARS, napis `CHARACTER`, plakietki stylu i Maszyny, `STARTS LIFE n`, legenda klawiszy.

## Elementy
| Element | Węzeł | Dane (odczyt) | Akcja `GameAPI.decide` | Grafika (`id`) |
| --- | --- | --- | --- | --- |
| Tło | `TextureRect` + `ColorRect` z shaderem | `characters[i].background_id`, `unlocked` | – | `bg_char_*`, `bg_char_locked` |
| Postać | `Control` z 2× `TextureRect` | `portrait_id` / `silhouette_id` | – | `char_*`, `char_*_locked`, `char_*_reduced` |
| Chevrony | `Control` + 2× `Line2D` | – | – | – |
| Miniatury | `Control` (ColorRect + `TextureRect`) | `portrait_id` → `head_<portrait_id>`, `unlocked`, nazwa | – | `head_char_*`, `head_char_*_locked`, `head_char_penitent_reduced`, `icon_lock_closed` |
| Plus / minus / start | `PanelContainer` ×2 (StyleBoxFlat) | `boon_key`/`bane_key` + `_args`, `boon_icon`/`bane_icon`, `start_machine` | – | patrz tabela ikon |
| Warunki | `PanelContainer` + pasek z `ColorRect` | `goals[] {kind, current, target, met}`, `mode` | – | – |
| BEGIN / LOCKED | `Control` (ColorRect) + przezroczysty `Button` | `available_actions` `begin_life {character}` – enabled, `why_disabled` (tooltip) | `begin_life {character}` | – |

## Stany
domyślny (zaznaczona `start_flow.selected` / `args.selected`) / zablokowana (sylwetka, `bg_char_locked`, `LOCKED`) / krew ograniczona (`_reduced`: tła, postacie Skazaniec / Rzeźnik / Pokutnik, głowa Pokutnika, ikony z `_reduced` w manifeście) / ogranicz ruch (ekran bez animacji). Inne proporcje (aspect `expand`): `ScreenFit` – tło i przyciemnienie rozciągnięte, panel przy prawej krawędzi na całą wysokość, pasek miniatur przy dole.

## Sterowanie
Klik w chevron lub miniaturę. Klawiatura działa, ale nie jest pokazana: ← → / Q E w kółko, Enter = BEGIN (gdy akcja aktywna), Esc – nic (menu M12).

## Otwarte
- Długie opisy `CHAR_<ID>_DESC` i krótkie tytuły plusa/minusa (`CHAR_<ID>_BOON_TITLE` / `_DESC`, `_BANE_*`) są tylko dla Pokutnika (z makiety) – pozostałe postacie pokazują motto i zdanie z danych; teksty dopisze Projektant.
- Plansza odblokowania (`character_unlock`) i jej miniatury `thumb_char_*` – stary układ i stare wycinki (paczka §6: następna iteracja).
