# CLAUDE.md – „Borrowed Time” (robocza nazwa)

Ten plik czyta Claude Code na starcie każdej sesji. Szczegóły są w `docs/`.

> **Twarde zasady:**
> - Gra powstaje wyłącznie w **Godocie 4** (standard, nie .NET) w **GDScript**, tylko **2D**. Sceny `.tscn`, skrypty `.gd`, zasoby `.tres`, shadery `.gdshader`. **Żadnego HTML, CSS ani JavaScriptu.** Pliki w `design/` to tylko referencja wyglądu.
> - **Tylko 11 kolorów z palety** (`scripts/autoload/pal.gd`, `docs/STYL_GRAFICZNY.md` §2). Bez gradientów, bez zaokrągleń, bez antyaliasingu, kontur 1 px `#1b1a1d`.
> - **Nie zmieniaj istniejącej warstwy graficznej** (PNG, Theme, układ scen). Efekty dodawaj jako nowe materiały/nakładki. Brakującą grafikę zgłaszaj w podsumowaniu.
> - Przed większą zmianą wypisz plan plików i poczekaj na akceptację; małe poprawki rób od razu.

## O grze

Inkrementalna gra 2D w pixel arcie, klimat **gore** (PEGI 18), na Steam (najpierw Windows). Gracz sprzedał duszę demonowi czasu i żyje na **klepsydrze**: piasek (= czas = waluta) ciągle spada, zatrzymuje się przy decyzjach. Gracz buduje **pułapki** (Wyrok, Próba, Ruletka) w **gniazdach**, wprowadza do nich **potępionych** (maski/worki, 7 grzechów) i decyduje: **zabić** (Dusze + Krew) albo **ocalić** (Ocalały → nawrócenie → pomocnik Kat/Spowiednik). Krew kupuje **Koperty** z **Kartami Losu**. Gdy piasek się skończy – **Między życiami**: **Blizny** kupują stałe perki, **Lata** liczą misję (odzyskać 100 lat). Hazard w 5 miejscach, szanse zawsze widoczne. Automatyzacja aż do pułapek, które budują się same.

## Dokumenty (kolejność ważności)

| Plik | Co zawiera |
| --- | --- |
| `docs/KONCEPT.md` | **Źródło prawdy o mechanikach** (czas, pułapki, ofiary, części, koperty, hazard, perki, otwarte pytania) |
| `docs/STYL_GRAFICZNY.md` | **Źródło prawdy o wyglądzie**: ustawienia pixel-perfect, paleta, fonty, Theme, sprite'y, specyfikacja ekranów i animacji |
| `docs/PLAN_IMPLEMENTACJI.md` | Architektura (autoloady, klasy Resource, systemy), **kamienie milowe M0–M10 z kryteriami akceptacji**, gotowe polecenia |
| `docs/SETUP.md` | Instalacja narzędzi i pierwsze uruchomienie |
| `design/styl/plansza/*.png` | Rendery planszy stylu: paleta, zasoby, postacie, pułapki, koperty/karty, 4 ekrany |
| `design/styl/zrodlo/` | Źródło planszy (HTML – tylko do odczytu) i `sprites_board.json` z mapami pikseli |
| `assets/sprites/board/` | 28 gotowych sprite'ów z planszy (generuje `tools/gen_board_sprites.py`) |
| `docs/archiwum/` | Stary koncept (karty kolekcjonerskie) – **nieaktualny**, nie implementuj |

Jeśli kod przeczy dokumentom – zapytaj. Gdy zapadnie decyzja projektowa, zaktualizuj `docs/KONCEPT.md`.

## Ustawienia projektu

- Rozdzielczość bazowa **640×360**, okno 1280×720, `stretch/mode="viewport"`, `scale_mode="integer"`.
- Filtr tekstur **Nearest**, snap 2D do pikseli, fonty bez antyaliasingu.
- Fonty: **Silkscreen** (nagłówki/etykiety/liczby, WIELKIE LITERY) + **Pixelify Sans** (tekst). Silkscreen nie ma polskich znaków → fallback na Pixelify Sans.
- Plansze ekranów są ×2 (1280×720): wymiary dziel przez 2.

## Konwencje kodu

- Nazwy w kodzie po **angielsku**, `snake_case` pliki/funkcje, `PascalCase` klasy/węzły; komentarze mogą być po polsku; typowanie statyczne.
- Teksty dla gracza przez `tr()` + `localization/strings.csv` (PL + EN).
- **Dane osobno od logiki:** pułapki, części, grzechy, karty, koperty, perki, balans w `data/*.tres`. Żadnych liczb balansu w skryptach.
- Losowość tylko przez autoload `Rng` (seed).
- Stan: `Run` (bieżące życie) i `Meta` (trwały). Zapis `user://save.json`.
- UI emituje intencje, logika w systemach – automatyzacja używa tych samych funkcji co gracz.
- Każda pauza piasku przez `Hourglass.push_pause(reason)` / `pop_pause(reason)`.

## Treści

- Gore wprost, ale pikselowo; opcja „Krew: pełna / ograniczona” musi działać w każdym nowym elemencie.
- Nie kopiuj znaków „Piły” (lalka, maska świni, „I want to play a game”). Bez prawdziwych marek i osób.
- Hazard bez prawdziwych pieniędzy i mikropłatności; szanse zawsze widoczne.

## Bieżący status

Faza: **M0 gotowe** (szkielet projektu, Godot 4.7.2). **Następny krok: M1** z `docs/PLAN_IMPLEMENTACJI.md`.
