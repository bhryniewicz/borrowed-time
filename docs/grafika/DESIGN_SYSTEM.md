# Rejestr systemu designu

Właściciel: Grafik (sekcje i grupa Animacje – Animator). Ten plik mówi każdej sesji Grafika, gdzie jest system designu, jak gra mapuje się na jego kategorie i kiedy był synchronizowany. Odtworzony w M0 (31.10.2026) po pivocie – stara wersja (13 kolorów, 640×360) jest w `docs/archiwum/stary_koncept_2026-10/grafika/` i nie obowiązuje.

## Link

| Co | Link |
| --- | --- |
| System designu „Borrowed Time” (typ Design System, źródło prawdy o wyglądzie) | https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K |
| Kopia w repo | `docs/grafika/` z 28.10.2026 (`tokens.json`, `makiety_html/`, `assets/`, opisy `00–05`) |
| Stary eksport Concept V2 (archiwum, nie edytować) | https://claude.ai/artifact/CKiZToX9ct7hXaTB7vgb43 |

Do systemu trafiają grafiki, komponenty i makiety – **ustalenia mechaniczne nie (A4)**. Przy sprzeczności makiety z mechaniką obowiązuje `docs/DECYZJE.md`.

## Kategorie systemu (stan indeksu 29.10.2026)

Grupy podglądów / assetów w `project/design-system.json`: `Resources`, `Characters`, `Backgrounds`, `Gore`, `Cards`, `Rooms`, `Counter`, `Backroom`, `Machine`, `Animations`. Fundamenty (tokeny, typografia, krawędzie, cienie) żyją w `project/tokens.json`; komponenty i ekrany w `components/`.

## Mapa: gra → system designu

Pole `category` w `data/assets.json` przyjmuje wartości z pierwszej kolumny; `tools/art/ds_sync.py` grupuje według niej zmiany (dla plików spoza manifestu – według ścieżki, `PATH_CATEGORY`).

| Kategoria (`category`) | Ścieżki w grze | Grupa assetów w systemie | Komponent / plik systemu |
| --- | --- | --- | --- |
| Fundamenty | `art/palette.json`, `assets/palette/`, `assets/theme/main_theme.tres`, `assets/fonts/` | – | `project/tokens.json` (`color.tokens`, `type`, `border`, `shadow`) |
| Interfejs | `assets/theme/9p_*.png`, `art/src/theme_9p_*.json`, `assets/sprites/ui/`, `scenes/ui/`, `shaders/` | – | komponenty w `components/bundle.js` + `bundle.css` + `preview.html` (`Panel`, `Button`, `Tag`, `Meter`, HUD…) |
| Zasoby | `assets/sprites/resources/` | `Resources` | `ResourceTile`, `ResourceCounter` |
| Maszyny | `assets/sprites/machines/`, `assets/sprites/gore/` | `Machine`, `Gore` | `MachineSprite`, `MachineCard`, `MachinePanel`, `MachineListItem`, `BloodStain` |
| Postacie | `assets/sprites/victims/`, `helpers/`, `characters/`, `backgrounds/` | `Characters`, `Backgrounds` | `Damned`, `HelperStatus`, `CharacterCard` |
| Zaplecze | `assets/sprites/backroom/`, `rooms/`, `trophies/` | `Backroom`, `Rooms` | ekrany Zaplecza |
| Lada | `assets/sprites/counter/` | `Counter` | `ScreenDemonCounter` |
| Koperty i karty | `assets/cards/hd/` | `Cards` | `FateCard`, `HandSlot`, `Envelope`, `EnvelopeRow`, `EffectChip` |
| Drzewka | ikony perków i premii | `Machine` (rendery) | `ScreenScarTree`, `ScreenUpgradeTree`, `ScreenSchematics` |
| Ekrany | `scenes/cellar/`, `scenes/screens/`, `scenes/main/` | zrzuty | `components/Screen<Nazwa>/preview.html` |
| Animacje (Animator) | `art/anim/`, `assets/anim/` | `Animations` | sekcje tematyczne (D42) |

Poza synchronizacją: `tests/scenes/`, `scenes/game/` (sceny testowe), `data/assets.json` (manifest – zmiana wpisu nie zmienia wyglądu sama w sobie).

## Makiety

| Ekran | Makieta | Stan | W Godocie |
| --- | --- | --- | --- |
| Piwnica | `components/ScreenCellar` / `makiety_html/ScreenCellar.html`, zrzut `assets/Ekrany_zrzuty/piwnica_hd_1920_1080_v4_zsyp_i_demon_na_dolnym_pasku.webp` | HD v4 | M0: rama (`scenes/cellar/cellar.tscn`, spec `ekrany/cellar.md`) |
| Pozostałe ekrany | `makiety_html/Screen*.html` | wg `03_ekrany.md` | nie |

## Rozjazdy systemu z kanonem (Q-002, do poprawki tylko na prośbę autora)

- `ScreenCellar`: puste mocowania `RING 60 / RING 120` → kanon `RING 40 / 80 / 160 / 320` Krwi (D28).
- Wspólny bundle makiet: pozycja `SEAL` (cena w Latach, `SEALED`) → kanon: Pieczęć 5 lat (D24) – sprawdzić liczbę w bundlu przy poprawce.
- Sekcja „Pułapki (02-Pulapki.md)” → przemianować na „Maszyny” (w indeksie 29.10 brak tej nazwy w `sections`/grupach – do potwierdzenia przy następnej publikacji).

## Dziennik synchronizacji

| Data | Co zsynchronizowano | Kto |
| --- | --- | --- |
| 2026-10-31 | bez zmian w systemie: sceny Mechanika (boot/main) i scena testowa Animatora (3 plików) | grafik |
| 2026-10-31 | pierwsza synchronizacja po pivocie (M0): 17 tokenów = project/tokens.json systemu, Theme HD i 9-patche z tokenów, rama Piwnicy v4 z prostokątów – bez publikacji (45 plików) | grafik |
