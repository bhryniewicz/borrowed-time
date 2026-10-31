# Setup – narzędzia i pierwsze uruchomienie

> Stan na 31.10.2026 (pivot). Projekt: Full HD 1920×1080, 17 tokenów palety, dane `.tres` + `.json`. Stary układ (640×360, `gen_board_sprites.py`, `PLAN_IMPLEMENTACJI.md`) nie obowiązuje.

## Instalacja
1. **Godot 4.x** (wersja standardowa, nie .NET) – godotengine.org. Najlepiej najnowsza stabilna 4.x. **Używana wersja: 4.7.2.stable.**
2. **VS Code** + rozszerzenie **godot-tools** (Editor Settings → Text Editor → External: użyj VS Code; w VS Code ustaw ścieżkę do Godota).
3. **Claude Code** w VS Code (rozszerzenie) albo w terminalu w folderze projektu.
4. **Git** (+ GitHub jako kopia). W `.gitignore` wpisz `.godot/`; pliki `*.import` commitujemy. Praca na gałęziach kamieni (`m00-szkielet`, `m01-…`), merge do `main` po akceptacji autora (D34).
5. **Python 3 + Pillow + PyYAML + gdtoolkit** (`python3 -m pip install --user pillow pyyaml gdtoolkit`) – harness, `tools/sync_palette.py`, narzędzia graficzne (`tools/art/`), silnik symulacji (`tools/sim/`). Zalecany Python 3.10+; **na 3.9.6 wszystko działa** (sprawdzone w M0: Pillow, PyYAML 6, gdtoolkit 4.5 z `--user`). `gdlint` nie jest w PATH po instalacji `--user` – harness woła `python3 -m gdtoolkit.linter`.
6. **GUT 9.7.1** (testy) – w `addons/gut` (dla Godota 4.7).
7. **Pixel art:** Aseprite (płatny) albo LibreSprite / Pixelorama (darmowe). Paleta: 17 tokenów z `docs/grafika/tokens.json` (plik `.gpl`/`.hex` generuje `tools/sync_palette.py` w M0).
8. **Dźwięk:** generatory w `tools/audio/` (`sfx.py`, `music.py`); jsfxr / ChipTone, BeepBox. Assety zewnętrzne tylko z licencją pozwalającą na sprzedaż.
9. **ffmpeg** (opcjonalnie, materiały promo; patrz `KOLEJKA.md` Q-006).

## Pierwsze uruchomienie (M0 – zrobione, gałąź `m00-szkielet`)
1. Repo ma już nową dokumentację w `docs/` (pivot 31.10.2026). Stary kod: gałąź `archiwum/stary-koncept`.
2. Otwórz folder w VS Code, uruchom Claude Code i wpisz:
   > Przeczytaj CLAUDE.md, docs/README.md, docs/DECYZJE.md i docs/kamienie_milowe/M0_szkielet_projektu.md. Wypisz pliki, które utworzysz, i poczekaj na akceptację.
3. Po M0: otwórz `project.godot` w Godocie, F5 (okno 1920×1080, `stretch/mode=canvas_items`, `aspect=expand`; F11 pełny ekran; sondy: `tests/scenes/cellar_aspect_probe.tscn`, `tests/scenes/cellar_font_probe.tscn`).
4. Szybka kontrola: `python3 tools/harness/harness.py all -q` (dane, grafika, gd, testy GUT, sym).

## Polecenia (z `CLAUDE.md`; część powstaje w M0)
- `python3 tools/harness/harness.py all` – pełne sprawdzenie (dane, paleta 17 tokenów, gd-lint, testy GUT, headless życie).
- `godot --headless -s tests/run.gd` – same testy GUT.
- `godot --headless --path . -s scripts/sim/headless_runner.gd -- --sim --seed=1 --lives=1 --bot=random` – headless życie.
- `python3 tools/sync_palette.py docs/grafika/tokens.json` – `Pal` i palety z tokenów.
- `godot --path . --write-movie <scratch>/shot.png --fixed-fps 5 --quit-after 3` – zrzut klatki 1920×1080.

## Steam (później, M14)
Steamworks + Steam Direct (100 USD za grę, zwrot po 1000 USD przychodu), GodotSteam do osiągnięć i chmury, oznaczenie treści „Frequent Violence or Gore”. Szczegóły: `kamienie_milowe/M14_steam.md`.
