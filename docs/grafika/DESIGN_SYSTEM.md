# Rejestr systemu designu

Właściciel: grafik. Ten plik mówi każdej sesji Grafika, gdzie jest system designu i co w nim aktualizować.

## Link

| Co | Link |
| --- | --- |
| System designu „Borrowed Time” (typ Design System, źródło prawdy o wyglądzie) | https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K |
| Stary eksport Concept V2 (archiwum, nie edytować) | https://claude.ai/artifact/CKiZToX9ct7hXaTB7vgb43 |
| Projekt w samodzielnym Claude Design (archiwum, zamykany 14.12.2026) | https://claude.ai/design/p/931671a9-eb1f-4d5c-a94f-b51bdaf406cd |

Makiety ekranów robione później przez `/design …` dopisuj w tabeli „Makiety” niżej.

## Mapa: gra → system designu

| Zmiana w grze | Kategoria w systemie | Pliki w systemie (`project/…`) |
| --- | --- | --- |
| Paleta `art/palette.json` | Kolor (tokeny) | `tokens.json` → `color.tokens` (te same nazwy i wartości) |
| Czcionka, rozmiary tekstu | Typografia | `tokens.json` → `type` |
| Sprite zasobu (Piasek, Dusze, Krew, Blizny, Lata) | Zasoby | asset w grupie `Resources` + siatka w `components/bundle.js` (`GRIDS`) + `ResourceTile`/`ResourceCounter` |
| Sprite części / przedmiotu | Przedmioty | asset `Parts` + `GRIDS` + przykład w `components/PartTile/preview.html` |
| Postać, ofiara, pomocnik | Postacie | asset `Characters` + `GRIDS` + `CharacterCard` / `Damned` |
| Pułapka (bezczynna i użyta) | Pułapki | asset `Traps` + `GRIDS` + `TrapCard` / `Nest` / `SchematicRow` |
| Plama krwi, efekt gore | Pułapki | asset `Gore` + `GRIDS` + `BloodStain` |
| Koperta, Karta Losu, ramka rzadkości | Koperty i karty | `Envelope` / `FateCard` / `HandSlot` w `bundle.js` i ich `preview.html` |
| Element UI (HUD, przycisk, sklep, perki, zakład) | Interfejs | komponent w `bundle.js` + `bundle.css` + `preview.html` + `README.md` |
| Ekran (nowy albo zmieniony) | Ekrany | jedno miejsce: karta `components/Screen<Nazwa>/preview.html` (`page`, `width=960`) + `README.md` z opisem układu; obraz = render makiety `views/<Nazwa>.html` w ×2 i ×3 (headless Chrome, okno 1280×720, `device-scale-factor` 1 i 1,5), PNG jako data: URI; klik = pełny ekran (czarne tło, największa całkowita skala 640×360, Esc zamyka). `Views.md` ma tylko zasady i spis – bez obrazków; fragmentów ekranów nie powielamy w innych kartach |

Każdy wpis w `art/manifest.json` ma pole `category` z wartością z kolumny „Kategoria w systemie” (`Zasoby`, `Przedmioty`, `Postacie`, `Pułapki`, `Interfejs`, `Ekrany`).

## Makiety

| Ekran / temat | Link | Status |
| --- | --- | --- |
| (brak) | | |

## Dziennik synchronizacji

| Data | Co zsynchronizowano | Kto |
| --- | --- | --- |
| 2026-10-21 | Utworzenie systemu z eksportu Concept V2: 15 kolorów, 14 stylów tekstu, 28 sprite'ów, 27 komponentów, 4 ekrany | Claude |
| 2026-10-23 | pierwsza synchronizacja + Pułapki: Wahadło HD (44 plików) | grafik |
| 2026-10-23 | pierwsza synchronizacja + Wahadło: swing, strike, strike_reduced (14 plików) | animator |
| 2026-10-23 | bez zmian w systemie: paleta grace/grace_dark (D-008) już w tokens.json (wartości 13 kolorów zgodne, różnice tylko w nazwach wg SLOWNIK); manifest – wpisy missing z M2 (blueprinty, ui_nest_locked_plus) bez odpowiednika w systemie, trap_pendulum_hd już zsynchronizowany, animacje – zakres animatora (2 plików) | grafik |
| 2026-10-23 | Postacie: Kat HD + Spowiednik HD z księgą (32×48), GRIDS executionerHd/confessorHd, assety Characters/*-hd.svg, CharacterCard; paleta: grace/grace_dark (P-014) + letters; manifest M2 (Q-012) (5 plików) | grafik |
| 2026-10-23 | bez zmian w systemie: odnośniki do decyzji D-008/D-010 w notatkach palette.json i manifestu (2 plików) | grafik |
| 2026-10-23 | Ekrany: duże podglądy ×3 (1920×1080, klik = 1:1) jako karty Screen* w grupie Ekrany; Między życiami z drzewkiem perków ×3 1:1; README/Views: okno gry ×3 zamiast ×2 (0 plików) | grafik |
| 2026-10-23 | Ekrany: klik = pełny ekran (czarne tło, całkowita skala, Esc); bez duplikatów – usunięte wycinki perków z ScreenBetweenLives, miniatury z Views.md (opis układu w kartach), archived/components/Screen* (1 plików) | grafik |
| 2026-10-23 | Animacje HD: executioner_hd (idle, execute, execute_reduced) i confessor_hd (idle, spare) – sekcje Animacje-executioner_hd.md i Animacje-confessor_hd.md, zasoby Animations/executioner_hd/ i confessor_hd/, wersja 1792759334-c3e6 (12 plików) | animator |
| 2026-10-23 | Pułapki: Waga zużyta scaleUsed 17×11 (GRIDS.scaleUsed, the-scale-used.svg, TrapCard); Postacie: ikona Spowiednika z księgą 16×14 (GRIDS.confessorIcon, confessor-icon.svg, CharacterCard); manifest: category dla wpisów missing M2; wersja 1792766640-927a (5 plików) | grafik |
| 2026-10-23 | Postacie: ikona Spowiednika 16×16 (wcześniej 16×14) – miniatura Spowiednika HD: GRIDS.confessorIcon, nowy asset confessor-icon.svg, CharacterCard, README Characters; manifest; wersja 1792767120-6c73 (3 plików) | grafik |
| 2026-10-23 | Postacie: usunięty stary Kat (executioner.svg, GRIDS.executioner) i stary Spowiednik (GRIDS.confessor) – zostają wersje HD; makiety ScreenCellar/ScreenBetweenLives/ScreenKillOrSpare przepięte na executionerHd/confessorIcon i karty Screen* wyrenderowane od nowa; ShopItem, CharacterCard, index.d.ts; wersja 1792767624-e2a6 (0 plików gry – zmiana tylko w systemie) | grafik |
| 2026-10-23 | System designu: usunięty stary Kat (executioner/) i stary Spowiednik (confessor/) z sekcji Animacje i grupy Animations; zostają executioner_hd/ i confessor_hd/ (0 plików) | animator |
| 2026-10-23 | M3 UI: Interfejs – SurvivorRow, ClassChoice (nowe), Tag i MoodMeter (wersja z gry); Ekrany – ScreenKillOrSpare: sekcja W grze (M3, bez PLACE A BET); wersja 1792768052-c79b (2 plików) | grafik |
| 2026-10-24 | Usunięte stare animacje Kata (art/anim/executioner, assets/anim/executioner) i 10 blobów starego Kata/Spowiednika z magazynu (7 plików) | animator |
| 2026-10-24 | Postacie: ikona Kata 16×16 helper_executioner_icon (GRIDS.executionerIcon, asset executioner-icon.svg, CharacterCard, ShopItem, README Characters, index.d.ts); Ekrany: ScreenCellar HELPERS na ikonach Kata i Spowiednika, karta wyrenderowana od nowa; magazyn: usunięty osierocony executioner.svg; wersja 1792835032-ea6f (3 plików) | grafik |
| 2026-10-24 | Koperty i karty (M4): koperty 24×16 ×4, ikony 7 typów kart 16×16, rewers 64×96 – GRIDS, grupa assetów Cards, Envelope/FateCard; wersja 1792835850-108b (25 plików) | grafik |
| 2026-10-24 | Ekrany: ScreenKillOrSpare – ikona Kata (executionerIcon) w OUTCOMES przy „Dies”, karta wyrenderowana od nowa (wersja 1792836605-250b); gra: ExecutionerIcon w %Outcomes trial_screen.tscn; usunięty board/kat.png + wpis board_kat (bez odpowiednika w systemie – stary Kat usunięty wcześniej) (3 plików) | grafik |
| 2026-10-24 | UI M4 (Q-029): Ekrany – nowa karta ScreenOpenEnvelope (render z gry, scenes/envelope/envelope_screen.tscn); Koperty i karty – README FateCard/HandSlot/Envelope (awers w kodzie, HSTRIPES, holo, ręka, zakładka KOPERTY z szansami, Kronika); Views.md – spis (1 plików) | grafik |
| 2026-10-24 | Poprawka M4: opisy Pixelify w natywnym 11 px (assets/fonts/pixelify_body.tres, spacja +2) – FateCard README, ScreenOpenEnvelope (README + nowy render) (2 plików) | grafik |
| 2026-10-24 | P-031/P-032: Typografia – Pixelify Sans 11 px w całej grze (Theme default_font = pixelify_body.tres, styl game-body w tokens.json, README); Koperty i karty – pieczęć Czerwonej Koperty blood (GRIDS.envelopeRed, envelope-red.svg, Envelope bez nazwy alarm); Ekrany – ScreenOpenEnvelope wyrenderowany z gry; wersja 1792855888-6101 (4 plików) | grafik |
| 2026-10-24 | M5: Ekrany – ScreenBetweenLives render z gry (ekran 09); Interfejs – PerkNode 5 stanów; Typografia – game-label-tight (silkscreen_tight.tres); manifest – 20 ikon perków missing (3 plików) | grafik |
| 2026-10-24 | Koperty i karty: pieczęć Lakowej ALARM → BLOOD/SCAB (P-043) – envelopeWax, envelope-wax.svg, README Envelope (3 plików) | grafik |
| 2026-10-24 | M6 Interfejs: AutomationPanel, UpkeepRow, HelperStatus, Nest (SAND FLOWS, REPAIR, cel Konstruktora), Tag flow/bored/angry; Zasoby: hourglassSmall (ui_icon_sand_small). Ekran 09 i Piwnica w Godocie – karty ScreenCellar/ScreenBetweenLives nie przerenderowane. (3 plików) | grafik |
| 2026-10-24 | Interfejs: AutomationPanel – przełącznik Warsztatu ON/OFF (Q-043) (0 plików) | grafik |
| 2026-10-27 | M7 Pułapki: Trzy Fiolki, Koło Demona (idle/used), Bęben zużyty; ikony hazardu (komory, nabój, wskaźnik Koła, odbicie) – grupa Traps + GRIDS + TrapCard (21 plików) | grafik |
| 2026-10-27 | M7 hazard – Interfejs: BetOption (tile/row, szansa, wyłączona), StakeStepper, OddsTable, DemonOffer, LastChanceButton, Kość Demona k6 (GRIDS dieD6/dieD1, asset Traps/demon-die.svg, Q-047); Ekrany: ScreenGamble (9 renderów z gry: Bęben, Fiolki, Koło, ZAKŁAD 08, Czarna, oferta i Kość Demona, Ostatnia Szansa, 09 UŻYTA), ScreenKillOrSpare README M7; wersja 1793097289-1497 (8 plików) | grafik |
| 2026-10-27 | Poprawki po recenzji M7: OddsTable z kolumną kursu (bez zawijania), ScreenGamble przerenderowany; w grze Pixelify bez ligatur liga/clig (import), tabela 220 px; wersja 1793101066-6642 (0 plików) | grafik |
| 2026-10-27 | M8 Interfejs: nowa grupa Rooms – kłódka zamknięta/otwarta, ikony pomieszczeń (Warsztat, Kaplica, Sala Prób, Archiwum), części ciała Pokoju Ofiary palec/oko/ucho/dłoń + *_reduced; GRIDS; wersja 1793107724-8d93 (29 plików) | grafik |
| 2026-10-27 | M8 UI: Interfejs – komponent RoomsPanel (zakładka POMIESZCZENIA, karta Pokoju Ofiary krew pełna/ograniczona, kary w HUD); Rooms: mini ikony kar 8×8 ×4, rozbryzg 32×20; GRIDS; wersja 1793110542-f297 (11 plików) | grafik |
| 2026-10-28 | M9 Ekrany: nowa sekcja Ekrany · Menu i samouczki (menu główne z zapisem/bez, potwierdzenie, ustawienia, drzewko z menu, intro ostrzeżenie + plansza krew pełna/ograniczona, dymek samouczka w Piwnicy i na 09, pauza + potwierdzenie) – rendery z gry 640×360; Spis w Ekrany, README; wersja 1793143498-632c (5 plików) | grafik |
