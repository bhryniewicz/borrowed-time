# Audyt ekranów M12 (Grafik, 08.11.2026)

Zakres: wszystkie ekrany i komponenty UI w grze (`scenes/cellar/`, `scenes/screens/*`, `scenes/ui/`) pod kątem: krew pełna / ograniczona (F4), „Ogranicz ruch”, PL bez obcięć i polskie znaki (Q-004), placeholdery „po MVP” (Q-146), kontrolki M12. Metoda: przegląd kodu (`blood_mode`, `reduce_motion`, `UiAnim`), automatyczne sprawdzenie sprite'ów z kolorem `blood` bez pary `_reduced`, zrzuty 1920×1080 EN/PL i krew pełna/ograniczona (`tests/scenes/m12_menu_probe.tscn`, wcześniejsze sondy `m3…m11_screens_probe`).

## 1. Krew pełna / ograniczona

| Ekran / element | Krew pełna | Ograniczona | Stan |
| --- | --- | --- | --- |
| Piwnica – ściana, Zsyp | `cellar_wall`, `cellar_chute` (zacieki `scab`, krew na blasze) | `_reduced` przez `UiAssets.blood_variant` | OK |
| Piwnica – posadzka, plamy | `stain_1..3` (BloodStain), rynny | plamy ukryte (`BloodStain.visible`), reakcja na `settings_changed` | OK |
| Maszyny – praca / wynik | taśmy `work`, `execute` | `work_reduced` / `execute_reduced` (Animator), rozbryzg `gore_splash` tylko pełna | OK; 5 Maszyn z `_reduced` jako kopia bez kropel – DO NARYSOWANIA ręcznie (04_assety, Animations) |
| Kaplica | ikony części ciała + `sacrifice_splash` | ikony `_reduced` (opatrunek), bez rozbryzgu | OK |
| Hakownia / Trofea | `trophy_*` | `trophy_*_reduced`; `bg_hooks_reduced`, `hooks_hook_reduced` | **DO NARYSOWANIA** (Q-146) – dziś haki z kroplami w obu trybach |
| Alembik | kotły z kroplami `blood` | – | **DO NARYSOWANIA** `alembic_*_reduced` (Q-146) |
| Postacie (wybór, odblokowanie, Pakt) | portrety, tła, pieczęcie | `_reduced` (M11, Q-208, Q-210) | OK |
| Koniec życia / koniec gry | tło `life_summary_bg` / `game_end_bg` (`blood` jako kolor tła, nie krew) | to samo | OK – nie krew (decyzja wyglądu M3) |
| Menu główne (M12) | plamy na posadzce | ukryte | OK |
| Ostrzeżenie (M12) | podgląd FULL z plamami (świadomy wybór) | podgląd REDUCED bez plam | OK |
| Intro (M12) | `intro_cellar` z plamami i krwią na Zsypie | `intro_cellar_reduced` | OK |

Automatyczne sprawdzenie: 93 sprite'y mają ≥ 3% pikseli `blood` bez pary `_reduced`; po przeglądzie to `blood` jako **kolor UI** (rodzina Wyrok, przycisk główny, Onyks/Granat, Legendarne, ikona Krwi waluty, grzechy), nie krew – bez zmian. Krew-gore: tylko `stain_*`, `gore_splash`, `sacrifice_splash` (wszystkie ukrywane w trybie ograniczonym).

## 2. „Ogranicz ruch”

- `UiAnim` (wszystkie animacje UI): pętle na klatce 0; **poprawka M12** – akcje jednorazowe od razu na ostatniej klatce i z `finished` (wcześniej stały na klatce 0 i nie kończyły się, np. `scar_pop`, `trophy_pop`, `parchment_burn` mogły zostać na ekranie). Dodatkowo `speed_scale` – hit-stop wizualny `ScreenFX` (grupa `hit_stop`).
- Typewriter (DemonSpeech, intro): pełny tekst od razu. Podświetlenie samouczka: ramka statyczna.
- Wstrząs: `ScreenFX` (cel = CanvasLayer ekranów, całe piksele, max 2 px) – wyłączony przy `reduce_motion` i `screen_shake = off`; własny wstrząs świata w Piwnicy tylko bez `ScreenFX` (sceny testowe).
- Ostatnia Szansa (puls), alarm (puls żarówek/ramy) – sprawdzają `reduce_motion` (M1/M9). Sand-flow shader drzewka Maszyny – uniform `frozen` (M10).
- Bez zastrzeżeń w: `alembic`, `chapel`, `counter`, zakładki panelu (statyczne).

## 3. PL – obcięcia i polskie znaki

| Miejsce | Problem | Działanie |
| --- | --- | --- |
| Piwnica – mocowania pierścieni | `PIERŚCIEŃ` + ikona + cena nie mieści się w 140 px (cena ucięta) | **poprawione**: w PL sama ikona + cena (nazwa w tooltipie `UI_RING_LATER`) |
| Piwnica – pasek fali | `NASTĘPNA FALA 0:10` wychodzi poza panel | **poprawione**: PL `FALA ZA` |
| Menu, ustawienia, pauza, ostrzeżenie, intro (M12) | – | zawijanie (`AUTOWRAP_WORD_SMART`), etykiety ustawień 380 px z zawijaniem; zrzuty PL bez obcięć |
| Silkscreen – ą ć ę ł ń ś ź ż (Q-004) | glify z fallbacku Pixelify: znaki diakrytyczne „pływają” nad linią w 24/32 px (`WRÓĆ`, `WYJDŹ`, `DŹWIĘK`), w 16 px `Ż` czytelne | **poprawione** (D83, wariant A): font „BT Silkscreen PL” – Silkscreen + własne glify Ą Ć Ę Ł Ń Ś Ź Ż (`art/fonts/gen_silkscreen_pl.py`, `typografia.md`); Q-004 zamknięte; zrzuty `m12/q004/*_pl_before|after.png` |
| Drzewo Blizn – tooltip | surowe `{s}`, `{pct}` przy opisach z liczbą (Q-218) | **poprawione**: `CharBits.tr_key(desc_key, desc_args)` dla opisu i ceny Paktu |
| Wybór Paktu | fallback dzielący opis po „; price:” (Q-219) | **usunięty** – `PERK_PACT_*_GIVES` / `_PRICE` |
| `.tscn` – literały (Q-221 b) | `main.tscn` „tick: 0”, `tag.tscn` „TAG”, `hourglass_hud.tscn` „1.0 S / S · LIFE 1” | **usunięte** (tekst ustawia skrypt) |

## 4. Ceny i liczby (F9)

- Q-214: `FREE` przy cenie 0 – już było (`SchemBits.price_short` / `is_free`, oferta i Stół kreślarski – Q-116). Bez zmian.

## 5. Placeholdery „po MVP” (lista dla autora, Q-146)

Stan `data/assets.json` (08.11): 959 `placeholder`, 27 `missing`, 9 `ok`, 31 szkiców (`sketch`, M11). Wszystkie grafiki są robocze; nic nie blokuje gry (brak pliku = placeholder w kolorach `Pal`).

| Kategoria | placeholder | missing | Najważniejsze do narysowania po MVP |
| --- | --- | --- | --- |
| Koperty i karty | 116 | 27 | ilustracje 26 kart (`card_art_*` – `missing`), przerysowanie `scrap_handful/crate`, `warm_choir`, własne żetony M8 |
| Animacje | 223 | – | `_reduced` ręczne 5 Maszyn, `furnace_flare`, `trophy_pop`, `parchment_burn`, idle/work podestów (Q-138), menu: `menu_bulb_flicker`, `menu_hourglass_idle`, `hint_pulse` |
| Interfejs | 190 | – | docelowe ikony 18 Kajdan, Pieczęć na kresce progu, ikona Tłumu, Różaniec, Theme (wszystkie 9-patche robocze) |
| Drzewka | 115 | – | ikony perków 24×24 i premii 16×16 (`icon_cog_*` nowe M10) |
| Zaplecze | 101 | – | `bg_hooks_reduced`, `hooks_hook_reduced`, `map_hooks_0..2`, `alembic_*_reduced`, finalne 5 Trofeów specjalnych |
| Postacie | 78 | – | 5 postaci grywalnych + 6 teł (szkice M11), Naznaczony z klepsydrą, ikony zawodów Szczególnych |
| Maszyny | 54 | – | finalne podesty 2/4 Gniazd |
| Ekrany | 25 | – | logo i ikona aplikacji (Q-005, M14), 5 ilustracji intro (dziś złożenia), tło menu, tło końca gry |
| Lada / Zasoby | 25 / 31 | – | wg `04_assety.md` |

## 6. Kontrolki M12 (Theme)

`OptionButton`, `PopupMenu`, `HSlider`, `CheckBox`, `PanelMenuWindow`, `PanelMenuAlarm`, `PanelChoice(On)`, `ButtonMenu` – tylko tokeny (generator `art/theme/gen_theme.py`), fokus ramką `bone` 3 px. Zrzut ustawień EN/PL – bez obcięć.

## 7. Otwarte (dla autora / innych agentów)

- Q-004 – decyzja o polskich znakach w Silkscreen (propozycja wyżej).
- Podświetlenie samouczka: 20 z ~43 celów `hint_target` ma tag; reszta (`currency`, `slots`, `streak`, `perk_root`, `counter_item`, `room_map`, `room_workshop`, `chapel_altar`, `keys`, `schematic_row`, `drafting_button`, `build_button`, `sin_match`, `choir`, `alembic`, `trophy_tray`, `hooks`, `victim`, `chute_mounts`, `envelope_table`, `seal_icon`, `upgrade_hub`, `character_arrows`, `pact_cards`) – kwestia pada bez ramki; do dopisania przy kolejnym szlifie (TutorialHint.tag).
