# CLAUDE.md – „Borrowed Time” (robocza nazwa)

Ten plik czyta Claude Code na starcie każdej sesji. Szczegóły są w `docs/` (start: `docs/README.md`).

> **Twarde zasady:**
> - Gra powstaje wyłącznie w **Godocie 4** (standard, nie .NET) w **GDScript**, tylko **2D**. Sceny `.tscn`, skrypty `.gd`, zasoby `.tres`, shadery `.gdshader`, dane `.tres` + `.json` w `data/`. **Żadnego HTML, CSS ani JavaScriptu w grze.** Makiety HTML w `docs/grafika/makiety_html/` to tylko referencja wyglądu.
> - **`docs/DECYZJE.md` jest kanonem.** Gdy cokolwiek (kod, stary dokument, makieta) mówi inaczej – obowiązuje `DECYZJE.md`. Otwarte kwestie: wartość robocza + `# ROBOCZE` + wpis w `docs/KOLEJKA.md`. Rzeczy z `docs/POZA_MVP.md` nie implementujemy bez decyzji autora.
> - **Full HD 1920×1080. Wygląd v3 (decyzja autora 09.11.2026):** świat (Maszyny, postacie, pomieszczenia, karty, demon, tła) to **ilustracja tuszem** z paczki v3 / systemu designu – gładkie formy, przezroczystość, filtr **liniowy** na węźle (`filter: "linear"`, `display_scale` w `data/assets.json`). **Pixel art zostaje tylko w UI** (fonty pikselowe, płaskie ramki, Nearest). Obecne grafiki v3 w grze są akceptowane jako kanon. **640×360 i „dziel przez 2” nie obowiązują.**
> - **UI i kolory w kodzie: tylko 21 tokenów palety** z `docs/grafika/tokens.json` (`Pal.*`, generowany `tools/sync_palette.py` – nie wpisuj kolorów ręcznie); w UI bez gradientów i zaokrągleń, obrys 1 px `void` `#1b1a1d`. Ilustracje v3 (pliki z `filter: "linear"`) nie podlegają limitowi 21 tokenów ani zakazowi przezroczystości/antyaliasingu.
> - **Wszystkie grafiki, assety i liczby są robocze.** Kod bierze teksturę z `data/assets.json` po `id`, liczbę z `DB.balance` – podmiana grafiki lub balansu nie rusza kodu.
> - Przed większą zmianą wypisz plan plików i poczekaj na akceptację; małe poprawki rób od razu. Kamień milowy ma listę plików w swoim pliku – wystarczy ją potwierdzić.

## O grze

Inkrementalna gra 2D (ilustracja tuszem v3, UI pikselowe), klimat **gore** (PEGI 18), na Steam (najpierw Windows). Gracz żyje na **Klepsydrze**: piasek (= czas = waluta) ciągle spada, stoi przy decyzjach. Przez **Zsyp** spadają falami **Potępieni** i stają przy **pierścieniach**; gracz kładzie ich na **Maszynach** (Wyrok → **Krew**, Pokuta → **Dusze**, Próba → los 50/50 ×2). Krew kupuje „teraz” (Koperty, boosty, czas), Dusze „później” (Chór, pomocnicy, Okup). **Ocaleni** idą do Chóru, Alembiku albo zostają pomocnikami (**Kat** / **Spowiednik**). **Trofea** wiszą na Hakach albo płoną w Piecu. Schematy z drzewka na Stole kreślarskim. **Lata** zbierane w życiu – demon zakłada **Kajdany** przy 25/50/75/90% Progu, przy 100% Scena Demona, drugie 100% kończy grę. Po śmierci **Blizny** kupują perki na **Drzewie Blizn**; kolejne życia innymi postaciami. Pełna wersja: `docs/KONCEPT.md`.

## Dokumenty (kolejność ważności)

| Plik | Co zawiera |
| --- | --- |
| `docs/DECYZJE.md` | **Kanon**: fundamenty, decyzje wg obszaru, co zastąpiło co, odrzucone + sekcja „Propozycje” |
| `docs/README.md` | Mapa paczki, zasady dla agentów, jak zacząć |
| `docs/KONCEPT.md` | Cała gra w 15 minut |
| `docs/kamienie_milowe/` | **Plan M0–M14**: `00_przeglad.md` (architektura, autoloady, systemy, 8 wymagań symulacji, kto co robi w każdym kamieniu) + plik na kamień z kryteriami akceptacji |
| `docs/mechaniki/00–16_*.md` | Każda mechanika od góry do dołu (zasady, brzegi, ekran, dane, co mierzy Analityk) |
| `docs/perki/` | Drzewo Blizn (34), drzewko Maszyny (70), Łaski/Pakty/Kajdany/modyfikatory |
| `docs/balans.md` | Wszystkie liczby (robocze) |
| `docs/SLOWNIK.md` | PL ↔ EN ↔ id w kodzie, klasy, sygnały `EventBus`, akcje `GameAPI`, nazwy zakazane |
| `docs/STYL_GRAFICZNY.md`, `docs/grafika/` | Wygląd: 21 tokenów, typografia HD, komponenty, ekrany, 231 assetów, animacje, makiety |
| `docs/STAN.md`, `docs/KOLEJKA.md` | Stan kamieni, prośby między agentami |
| `docs/POZA_MVP.md`, `docs/PYTANIA_DO_AUTORA.md` | Odłożone rzeczy, otwarte pytania |
| `docs/zrodla/` | Oryginalne dokumenty – tylko do wglądu, **nie są źródłem prawdy** |
| `docs/archiwum/` | Stary koncept (pułapki, 640×360, Ruletka, zakłady) – **nieaktualny**, nie implementuj. Stary kod: gałąź `archiwum/stary-koncept` |

Gdy zapadnie decyzja projektowa – Kustosz zapisuje ją w `docs/DECYZJE.md` i aktualizuje `docs/KONCEPT.md` / odpowiedni plik `mechaniki/`.

## Ustawienia projektu

- Okno **1920×1080**, `stretch/mode="canvas_items"`, `aspect="expand"` (pełny ekran bez obcinania i bez pasów, D27); integer scale jako opcja w ustawieniach.
- Filtr tekstur domyślnie **Nearest** (UI pikselowe), fonty bez antyaliasingu; ilustracje v3 – `texture_filter = LINEAR` na węźle (z manifestu), dopuszczalne mipmapy. Animacje v3 buduje `tools/art/anim_v3.py`; stary `anim.py` (pixel art) w archiwum.
- Fonty: **Silkscreen** (nagłówki/etykiety/liczby, WIELKIE LITERY) + **Pixelify Sans** (tekst). Silkscreen nie ma polskich znaków → fallback na Pixelify Sans. Style HD: `hd-timer` 64, `hd-plaque` 32, `hd-title` 24, `hd-label` 16, `hd-body` 22/28.

## Architektura i konwencje kodu (szczegóły: `docs/kamienie_milowe/00_przeglad.md` §3–5)

- Autoloady: `Pal`, `Rng`, `EventBus`, `DB`, `Settings`, `Meta`, `Run`, `Hourglass`, `Save`, `GameAPI`.
- **Gotowość do symulacji od M0** (8 wymagań): systemy to `RefCounted` bez węzłów, stały krok `TICK` z danych, `Rng` ze strumieniem per system (zakaz `randi/randf/shuffle` poza `rng.gd`), każda decyzja przez `GameAPI.decide()`, `GameAPI.available_actions()`, dziennik zdarzeń `EventBus.emit()` → JSONL, nadpisywanie wartości w pamięci, stan meta z wejścia, tryb headless.
- **UI tylko czyta stan i woła `GameAPI.decide()`** – pomocnicy, boty i samouczek używają tych samych akcji co gracz.
- Nazwy w kodzie po **angielsku** wg `docs/SLOWNIK.md` (`machine`, `chute`, `ring`, `choir`, `alembic`, `trophy`, `scar`, `years`, `shackle`…), `snake_case` pliki/funkcje, `PascalCase` klasy; komentarze mogą być po polsku; typowanie statyczne.
- Teksty dla gracza przez `tr()` + `locale/strings.csv` (`key,en,pl`); na ekranie po angielsku, PL jako tłumaczenie.
- **Dane osobno od logiki:** definicje w `data/<rodzaj>/*.tres` (klasy z `_validate()`), parametry w `data/balance.json`, kontrakty w `data/stats.json` (rejestr statów), `data/effects_catalog.json` (efekty `planned`/`implemented`), `data/assets.json` (manifest grafik). Żadnych liczb balansu w skryptach.
- Stan: `Run` (bieżące życie) i `Meta` (trwały). Zapis `user://save.json`.
- Każda pauza piasku przez `Hourglass.push_pause(reason)` / `pop_pause(reason)`.

## Zespół agentów

@docs/agenci/ZESPOL.md

Pracę prowadzi główna sesja skillem `orkiestracja`, kamień po kamieniu z `docs/kamienie_milowe/`. Stały ciąg: Kustosz (brief) → Mechanik → Projektant perków → Grafik → Animator → Recenzent → Kustosz (zamknięcie) → **Analityk (obowiązkowo po każdym kamieniu z nową mechaniką)**. Test z autorem po **M2, M5, M8**. Commit na gałęzi kamienia (`m00-szkielet`, `m01-…`) po zamknięciu, merge do `main` po akceptacji autora.

## Polecenia

- `python3 tools/harness/harness.py all` – pełne sprawdzenie (dane `.tres`/`.json`, grafika/paleta 21 tokenów, gd-lint z zakazanymi wywołaniami, testy GUT, headless życie).
- `godot --headless -s tests/run.gd` – same testy GUT.
- `godot --headless --path . -s scripts/sim/headless_runner.gd -- --sim --seed=1 --lives=1 --bot=random` – headless życie.
- `python3 tools/sync_palette.py docs/grafika/tokens.json` – `Pal` i palety z tokenów.
- `godot --path . --write-movie <scratch>/shot.png --fixed-fps 5 --quit-after 3` – zrzut klatki 1920×1080 do obejrzenia.

(Narzędzia powstają/przechodzą na nowy układ w M0 – do tego czasu część poleceń może nie działać.)

## Treści

- Gore wprost; krew zawsze pełna – bez trybu ograniczonego i bez wariantów `_reduced` (D270). Zabójstwo pod Maszyną = ikona `icon_kill` w dymku łupu, bez plam i rozbryzgu. „Ogranicz ruch” zatrzymuje animacje na pierwszej klatce.
- Nie kopiuj znaków „Piły” (lalka, maska świni, „I want to play a game”). Bez prawdziwych marek i osób.
- Hazard bez prawdziwych pieniędzy i mikropłatności. Ceny i szanse decyzji zawsze widoczne liczbami („demon oszukuje w słowach, nigdy w liczbach”); wyjątek: zawartość Kopert (E2).

## Bieżący status

**Pivot 2026-10-31:** projekt przeszedł na nową dokumentację (`docs/`). Stary kod i dokumenty (M0–M9 starego planu) – gałąź `archiwum/stary-koncept` i `docs/archiwum/stary_koncept_2026-10/`. **Następny krok: M0 – szkielet projektu** (`docs/kamienie_milowe/M0_szkielet_projektu.md`), kod od zera z odzyskiem pasujących elementów. Szczegóły: `docs/STAN.md`.
