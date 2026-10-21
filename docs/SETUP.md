# Setup – narzędzia i pierwsze uruchomienie

## Instalacja
1. **Godot 4.x** (wersja standardowa, nie .NET) – godotengine.org. Najlepiej najnowsza stabilna 4.x; zapisz numer wersji w tym pliku po instalacji. **Używana wersja: 4.7.2.stable.**
2. **VS Code** + rozszerzenie **godot-tools** (Editor Settings → Text Editor → External: użyj VS Code; w VS Code ustaw ścieżkę do Godota).
3. **Claude Code** w VS Code (rozszerzenie) albo w terminalu w folderze projektu.
4. **Git** (+ GitHub jako kopia). W `.gitignore` wpisz `.godot/`; pliki `*.import` commitujemy.
5. **Python 3 + Pillow** (`python3 -m pip install --user pillow`) – `tools/gen_board_sprites.py`, generator sprite'ów z siatki i harness.
6. **GUT 9.7.1** (testy) – już w `addons/gut` (dla Godota 4.7).
6. **Pixel art:** Aseprite (płatny) albo LibreSprite / Pixelorama (darmowe). Załaduj paletę `assets/palette/borrowed_time.gpl`.
7. **Dźwięk:** jsfxr / ChipTone (efekty), BeepBox (muzyka). Assety zewnętrzne (Kenney, itch.io) tylko z licencją pozwalającą na sprzedaż.

## Pierwsze uruchomienie (M0)
1. Rozpakuj paczkę do pustego folderu repozytorium.
2. `python3 tools/gen_board_sprites.py` → `assets/sprites/board/*.png` (już są w paczce; skrypt jest do regeneracji).
3. Otwórz folder w VS Code, uruchom Claude Code i wpisz:
   > Przeczytaj CLAUDE.md i docs/PLAN_IMPLEMENTACJI.md. Zrób M0: utwórz projekt Godot 4 w tym folderze z ustawieniami z docs/STYL_GRAFICZNY.md §1 i §5. Najpierw wypisz pliki, które utworzysz.
4. Otwórz `project.godot` w Godocie, F5.

## Steam (później, M10)
Steamworks + Steam Direct (100 USD za grę, zwrot po 1000 USD przychodu), GodotSteam do osiągnięć i chmury, oznaczenie treści „Frequent Violence or Gore”.
