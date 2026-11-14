---
dokument: Instrukcja dla agenta (LLM) – Borrowed Time, zmiany po przeglądzie 10–13.11.2026
data: 2026-11-13
czytaj: najpierw ten plik, potem plan/borrowed-time-plan-zmian.md
---

# Instrukcja dla agenta – Borrowed Time

Ta paczka mówi, **co zmieniamy w grze** po przeglądzie z 10.11 i 13.11.2026, **jak to ma wyglądać** i **w jakiej kolejności to robić**. Gra powstaje w Godocie, 1920×1080. Wygląd opisuje system designu „Borrowed Time”.

## 1. Co jest w paczce

| Plik | Co to jest | Kiedy czytać |
| --- | --- | --- |
| `INSTRUKCJA_DLA_LLM.md` | Ten plik: zasady pracy, system designu, ekrany | Zawsze najpierw |
| `plan/borrowed-time-plan-zmian.md` | **Kanon zmian**: założenia, zmiany w `decyzje.md`, 26 zadań Z01–Z26 z krokami i warunkiem „gotowe, gdy” | Przed każdym zadaniem |
| `ekrany/ScreenCellar-v4.html` | Makieta nowej Piwnicy (propozycja 13.11), HTML z systemu designu | Przy Z05, Z06, Z10, Z11, Z22, Z24 |
| `ekrany/ScreenCellar-v4-podglad.png` | Zrzut tej makiety z grafikami | Gdy chcesz zobaczyć ekran bez otwierania systemu designu |
| `zrodla/uwagi-przeglad-10-11.txt` | Surowe notatki autora z przeglądu 10.11 | Tylko gdy plan jest niejasny |
| `zrodla/analiza-czasu-13-11.txt` | Analiza bilansu czasu z 13.11 | Przy Z26 i decyzjach z sekcji 10 planu |

Wersje online (żywe, mogą być nowsze od paczki):

| Co | Link |
| --- | --- |
| Plan zmian (dokument, statusy zadań) | https://claude.ai/artifact/NSy6S5RZA6Uqw28jVYyNsi |
| Przegląd 10.11 z pytaniami i propozycjami (archiwum) | https://claude.ai/artifact/PVwGKkAXwTFPz2B8geoZ3X |
| System designu „Borrowed Time” | https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K |

Jeśli paczka i wersja online się różnią, **obowiązuje wersja online**.

## 2. Zasady pracy

1. **Kanon = `plan/borrowed-time-plan-zmian.md`.** Nadpisuje starsze ustalenia wymienione w jego sekcji 6. Przed pierwszym zadaniem popraw `decyzje.md` i wskazane tam pliki.
2. **Kolejność:** P0 → P1 → P2 → P3. Nie zaczynaj zadania, dopóki zadania z pola „Zależy od” nie są gotowe.
3. **STOP:** w zadaniach Z09 i Z26 (oraz w uwadze przy Z12) najpierw pytasz autora. Bez odpowiedzi nie ruszasz tych danych.
4. **Nie zgaduj.** Brak liczby, zachowania albo wyglądu = pytanie do autora, odpowiedź zapisz w `decyzje.md`.
5. **Sekcja 10 planu („Analiza czasu”) to propozycje DO DECYZJI.** Nie wdrażaj ich.
6. **Zakres:** rób tylko to, co opisuje zadanie. Nie dodawaj elementów UI ani mechanik spoza planu.
7. **Po zadaniu:** spełniony warunek „gotowe, gdy”, zaktualizowana dokumentacja (mechaniki, grafika, system designu), status w dokumencie planu online.

Teksty w grze są po angielsku (`NEW LIFE`, `CONTINUE`, `PAY`). Dokumentacja jest po polsku.

## 3. System designu – jak z niego korzystać

System designu to **jedyne źródło prawdy o wyglądzie** gry. Nie zawiera zasad gry (te są w planie i w `decyzje.md`).

### 3.1 Co czytać i gdzie

Wszystkie ścieżki są w artefakcie systemu designu, pod `project/`:

| Ścieżka | Zawartość |
| --- | --- |
| `project/README.md` | Brand book: styl v3 „tusz”, kolor, typografia, kształt, spis komponentów i sekcji. **Czytaj pierwszy.** |
| `project/tokens.json`, `project/api/tokens.md` | Paleta, kroje, rozmiary, odstępy, cienie |
| `project/01-*-Ekrany*.md` | Sekcje z opisami ekranów i zrzutami (np. `01-1-Ekrany.md` – Piwnica J4) |
| `project/views/*.html` | Makiety ekranów 1920×1080 (HTML). Obecna Piwnica: `ScreenCellar.html`. Nowa propozycja: `ScreenCellar-v4.html` |
| `project/components/<Comp>/README.md`, `preview.html` | Karty komponentów |
| `project/api/assets/<Group>.md` | Spis grafik w grupach (Machines, Cast, UI, Resources, Demon…) |

### 3.2 Zasady wyglądu (skrót z README systemu)

- **Rozdzielczość:** HD 1920×1080, UI rysowane natywnie.
- **Ilustracje v3 „tusz”:** gładkie, łukowate kontury, duże czarne masy cienia, kreskowanie, światło z lewej-góry, ziarno farby. Wygładzanie i przezroczystość w ilustracjach dozwolone.
- **UI płaskie:** ramki `ink` 3–4 px, **bez zaokrągleń i bez gradientów w UI**, twardy cień w prawo w dół (4–6 px), nity w rogach tylko jako akcent.
- **Kolory – tylko z tokenów.** Tło `void`, panele `void-2`/`panel`, tekst `bone`, drugorzędny `flesh`/`bone-shade`. `alarm` tylko na zagrożenie (alarm klepsydry, Danina, brak środków). `grace` (zieleń) tylko dla łaski i ocalenia. Piasek rysowany kolorem `flesh`.
- **Typografia:** Silkscreen (nagłówki, liczby, przyciski, WIELKIE LITERY) w 16 / 24 / 32 / 64 px; Pixelify Sans 22 px (opisy, kwestie demona). Fonty pikselowe bez wygładzania.
- **Nowy kolor, krój albo rozmiar = decyzja autora**, nie agenta.

### 3.3 Grafiki

Grafiki (tło Piwnicy, Maszyny, ofiary, klepsydra, ikony) siedzą w magazynie zasobów systemu designu i ładują się adresem `/_blob/<id>` **tylko na stronie systemu designu**. Poza nim (lokalnie, w innym artefakcie) makiety HTML pokazują się bez grafik – dlatego paczka ma zrzut PNG. W Godocie korzystaj z plików gry (`art/…`) o tych samych nazwach, które podaje `project/api/assets/<Group>.md`.

### 3.4 Dodawanie i zmiana ekranów w systemie designu

- Nowy ekran = plik `project/views/<Nazwa>.html`, pierwsza linia: `<!-- @dsCard group="Ekrany" height=1080 width=1920 subtitle="…" page -->`. Zrzut ekranu i opis układu idą do odpowiedniej sekcji `project/01-*-Ekrany*.md`.
- Widoki z `views/` nie renderują się na żywo na stronie. Żeby zobaczyć ekran z grafikami, dodaje się kartę `project/components/<Nazwa>/preview.html` (ten sam HTML, `@dsCard` z grupą). Tak powstała karta **`CellarV4Proposal`** w grupie „Propozycje” – podgląd na żywo `ScreenCellar-v4`.
- Każda zmiana: aktualizacja `lastChange` w `project/design-system.json` (w ostatnim zapisie), opis w README / sekcji. Nie usuwaj cudzych plików ani zasobów bez zgody autora.
- Paleta w grze (`art/palette.json`) i tokeny systemu muszą być identyczne.

## 4. Ekrany – co się zmienia

### 4.1 Piwnica: obecna J4 → propozycja v4

Plik obecny: `project/views/ScreenCellar.html`. Propozycja: `ekrany/ScreenCellar-v4.html` (= `project/views/ScreenCellar-v4.html`). Zrzut: `ekrany/ScreenCellar-v4-podglad.png`.

| Element | J4 (dziś) | v4 (propozycja 13.11) | Zadanie |
| --- | --- | --- | --- |
| Pole gry | Kończy się nad szarym paskiem | Do samego dołu ekranu, szary pasek usunięty | Z01, Z05 |
| Schody na poziom 2 | Grafika z podpisem `LEVEL 2 · YEAR 20` | Usunięte razem z grafiką | Z06 |
| Tabliczka strefy | `+ HUNGRY · BLOOD ×1.2 +` u góry pola | Usunięta | Z06 |
| Fala | Panel `NEXT WAVE 0:06` z paskiem | Sam czerwony timer nad Zsypem + szary licznik straconych `−N` | Z06, Z07 |
| Pierścienie | Ceny `RING 60`, `RING 120` przy ścianie | Usunięte (kucie w Ladzie Demona) | Z08 |
| Wycena ofiary | Krew/Dusze 16 px | Tylko Krew i Dusze, 24 px, Szczególni z tą samą ramką | Z09 |
| Paski pracy Maszyn | 12 px | 6 px | Z12 |
| Ręka | Okrągły przycisk w lewym dolnym rogu | Bez zmian, zostaje po lewej (`HAND n`) | Z10 |
| Demon | Portret 96 px + dymek, `CLICK HIM · COUNTER` | Mała ikona (animacja `demon_avatar_talk`) + dymek na środku dołu, tylko gdy mówi; bez `CLICK HIM` | Z11 |
| Danina | – | Dymek: `THE DEMON · TRIBUTE`, odliczanie, `PAY · 60` (Krew), `PAY · 35` (Dusze), pasek `alarm` | Z24 |
| Prawy panel | Osobny pulpit z ramkami w ramce | Ta sama kamienna ściana co Piwnica, oddzielona drewnianym słupem z łańcuchem | Z22 |
| Waluty w panelu | Krew/Dusze z paskiem proporcji, rząd `11/12`, `5` | Krew i Dusze duże (32 px); małe waluty w rzędzie (Lata, Blizny i inne) z tooltipem pokazującym **tylko nazwę** | Z22 |
| Klepsydra i timer piasku | Nisza z klepsydrą + tabliczka `2:47` | Bez zmian | – |
| Kategorie (BUILD…PERK TREE) | 6 kart 2×3 | Bez zmian | – |
| Drzwi na Zaplecze | Drzwi z plakietką `BACKROOM 4` | Bez zmian, `Tab` przełącza | Z14 |

**Do potwierdzenia przez autora przed wdrożeniem v4:** dokładne miejsce Zsypu (timer stoi w lewym górnym rogu ściany), nazwy dwóch małych walut `11/12` i `5` (potrzebne do tooltipów), szerokość słupa (32 px), czytelność ikony demona.

### 4.2 Pozostałe ekrany z planu

Nie mają jeszcze nowych makiet. Opis jest w planie:
- **Ekran startowy** (sekcja 2 planu, Z15–Z17): tytuł na łuku, przyciski-tabliczki na środku, `NEW LIFE` / `CONTINUE` ze stanem zapisu, tło z Piwnicą. Baza: `project/01-7-Ekrany-Menu.md`.
- **Drzewo Blizn** (sekcja 3 planu, Z04, Z13, Z19): baza makieta `project/views/ScreenScarTree.html`; zmiany: korytarze krwi zamiast szwów, okrągłe ramki, kupno przytrzymaniem 0,6 s, bez minimapy i legendy.
- **Widok szczegółów Maszyny** (Z12): baza `project/views/ScreenMachineDetail.html`; układ, kryształ, zwrot i pauza – do ustalenia z autorem.

## 5. Kolejność pracy w skrócie

1. Przeczytaj ten plik i `plan/borrowed-time-plan-zmian.md`.
2. Przeczytaj `project/README.md` systemu designu i tokeny.
3. Popraw kanon (`decyzje.md`) wg sekcji 6 planu.
4. P0: Z01 → Z02 → Z03 → Z04.
5. Z26 (liczby Daniny i skalowania) – STOP, zatwierdza autor.
6. P1 wg tabeli zależności, potem P2, P3.
7. Przy zadaniach z Piwnicą trzymaj się makiety v4 i tabeli z punktu 4.1, a wątpliwości z punktu „Do potwierdzenia” zgłoś autorowi.
