# Ekran: Wybór postaci (`scenes/screens/character_select/character_select.tscn`, `scripts/ui/character_select_screen.gd`)
Źródło: 03_ekrany §10, makieta systemu `views/ScreenCharacterSelect.html` (komponenty Postacie: `CharacterPortrait`, `CharacterSidePanel`, `CharacterMod`, `UnlockGoal`, `CharacterThumbs`, `SelectArrow`), zrzut `assets/Ekrany_zrzuty/wybor_postaci_hd_1920_1080.webp`; DECYZJE H1–H4, D13 (pas `FREE SPACE · TBD` usunięty), D22b; `mechaniki/12_postacie.md`; API.md §2.6, §4.9.
Piasek: **nie istnieje** (między życiami) – bez `PausedBadge`. Bez demona (Postacie §4); kwestia samouczka `FIRST_CHARACTER_SELECT` jako tekst w górnym pasku (ROBOCZE, kamień §10).
Stan: **w grze M11 (08.11.2026)** – na prawdziwym stanie (`snapshot.characters[]`, `start_flow`); zrzuty z `tests/scenes/m11_screens_probe` (stany `select*`).

## Układ (px ekranu 1920×1080 – jak makieta)
| Strefa | Położenie | Treść |
| --- | --- | --- |
| Tło | cały ekran | tło zaznaczonej postaci `bg_char_<id>` ×3 (krew ograniczona: `_reduced`), zablokowanej `bg_char_locked`; nad nim dither `theme_9p_checker` ×3 (co drugi piksel gry `void`). Podmiana tekstury natychmiast – bez mignięcia |
| Górny pasek | (80, 24) 1816×80, `PanelContainer` | `CHOOSE YOUR CHARACTER` (Plaque 32 `bone`), kwestia samouczka (Body 22 `bone-shade`, przycięta), żetony `PanelChipScab`: `LIFE n` (klepsydra ×3), Blizny (×3), `BEST n YEARS` (Lata ×2) |
| Okno postaci | (80, 124) 1260×884, `PanelCharWin` (void-2, ink 4, panel 4, ink 4, cień 8) | wycinek tła 1236×860 (tło przesunięte o −346, −96 – bez ditheru), podest `PanelPlinth` 300×22 (60 px od dołu), postać `char_<id>` ×3 = 384×600 (zablokowana: `char_<id>_locked`), `CHARACTER n / 5` (`PanelCount`, 16 `flesh`, (24,22)), `NEW` (`PanelBadgeBone`, `LabelDark`, prawy górny róg – tylko `new`), `SelectArrow` 84×140 (`PanelArrow`, najechanie `PanelArrowHover`) z grotem ×4 i klawiszem Q / E, y 360 |
| Prawy panel | (1376, 124) 520×884, `PanelCharSide` | **odblokowana:** `CHARACTER` (16 flesh), nazwa 40 `bone` z cieniem `scab` 4 (PL – 32, gdy się nie mieści), motto (Body), tagi `PanelChipPanel` 34: styl z kropką rodziny Maszyny startowej (`Pal.FAMILY_FRAME`) + nazwa Maszyny startowej, `BoonCard` plus i minus; **zablokowana:** `LOCKED CHARACTER`, `???` 40, podpowiedź `CHAR_<ID>_LOCKED_HINT`, `UNLOCK` / `UNLOCK · ANY ONE OF` (mode `any` i ≥ 2 cele), `UnlockGoalRow` na cel. Stopka: ink 4 u góry, tło `void`, `STARTS LIFE n` / `MEET THE CONDITION TO PLAY` (16 flesh), przycisk 72 px `BEGIN` (`ButtonPrimary`) / `LOCKED` (nieaktywny) |
| Pod oknem | y 1024 | miniatury 48×48 (`PanelSlotDark`, wybrana `PanelThumbOn`) z `thumb_char_<id>(_locked)` 40×40 ×1; po prawej klawisze `PanelKeycap`: `Q E CHOOSE · ENTER BEGIN` |

Nieaktualne w makiecie: pas `FREE SPACE · TBD` (D13 – usunięty), stare ikony `mach*` przy plusie/minusie (gra: ikony `icon_boon/bane_<id>`, Q-205), nagłówek plusa 24 px (`VERDICTS −15% COST`) – gra pokazuje rodzaj `BOON`/`BANE` i jedno zdanie z danych (`CHAR_<ID>_BOON` + `boon_args`; brak krótkich tytułów w danych), `ESC BACK` (Esc = menu, M12).

## Elementy
| Element | Węzeł / komponent | Wariant Theme | Dane | Akcja `GameAPI.decide` | Grafika |
| --- | --- | --- | --- | --- | --- |
| Tło | `TextureRect` ×3 + dither | – | `characters[i].background_id`, `unlocked` | – | `bg_char_*`, `theme_9p_checker` |
| Postać | `TextureRect` ×3 | `PanelPlinth` | `portrait_id` / `silhouette_id` | – | `char_*`, `char_*_locked` |
| Licznik | `Label` w `PanelCount` | `LabelLabel` | indeks / `characters.size()` | – | – |
| Plus / minus | `BoonCard` (`scenes/ui/components/boon_card.tscn`) | `PanelCharMod`, `PanelSlotDark`, `PanelBoxBone` / `PanelBoxScab` | `boon_key`+`boon_args`, `boon_icon` (bane analog.) | – | `icon_boon_<id>`, `icon_bane_<id>` 24×24 ×2; krew ograniczona → `<id>_reduced`, gdy jest w manifeście (`UiAssets.blood_variant`; dziś `icon_bane_clockmaker_reduced`) |
| Warunek | `UnlockGoalRow` (`scenes/ui/components/unlock_goal_row.tscn`) | `PanelGoalRow`, `PanelSlotDark`/`PanelBoxBone`, `PanelMeterBox` + wypełnienie `flesh` | `goals[] {kind, current, target, met}` → `GOAL_*_FMT` (czas `m:ss`) | – | – |
| BEGIN / LOCKED | `Button` 72 | `ButtonPrimary` / `ButtonSecondary` (disabled) | `available_actions` `begin_life {character}` – enabled, `why_disabled` | `begin_life {character}` | – |

## Stany
domyślny (zaznaczona `start_flow.selected` / `args.selected` – ostatnia postać albo z `PLAY AS`) / zablokowana (sylwetka, `bg_char_locked`, `LOCKED` nieaktywny) / `NEW` (odblokowana, 0 żyć) / krew ograniczona (`_reduced` tła i postaci: Skazaniec, Rzeźnik, Pokutnik; tła celi i Rzeźni) / ogranicz ruch (ekran bez animacji – nic do zatrzymania; `idle` Animatora opcjonalny).

## Sterowanie
← → oraz Q / E – w kółko; klik w strzałkę lub miniaturę; Enter = BEGIN (tylko gdy akcja aktywna); Esc – nic (menu M12; ekran nie znika bez akcji logiki).

## Brakujące API i grafika
- Brak krótkiego tytułu plusa/minusa (`VERDICTS −15% COST`) – opcjonalnie klucze `CHAR_<ID>_BOON_SHORT` (Projektant) – nie blokuje.
- Grafiki postaci, teł i miniatur to **szkice** z systemu (`sketch: true`, status `placeholder` – harness nie zna statusu `sketch`, Q-207). Docelowe „o wiele dokładniejsze” – po MVP.
