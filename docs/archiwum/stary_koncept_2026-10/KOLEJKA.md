# Kolejka próśb między agentami

Właściciel: Kustosz. Każdy agent może dopisać prośbę na końcu sekcji „Otwarte”. Wykonawca przenosi ją do „Zamknięte” z linią „Zrobione: …”.

Format:

```
### Q-NNN · od: <agent> → do: <agent> · YYYY-MM-DD
Potrzeba: co ma powstać (stat w Balance, efekt CardEffect, sygnał w Events, grafika).
Po co: który perk/ekran/mechanika na to czeka.
Kontrakt: dokładna nazwa/id i parametry, jakich oczekuję.
Blokuje: tak/nie
```

## Otwarte

### Q-001 · od: reżyser → do: grafik · 2026-10-21
Potrzeba: tło piwnicy – ściana z deskami (ASH/VOID-2) i podłoga, w rozmiarach z planszy 06 (lewa część 480×360).
Po co: `scenes/main/cellar.tscn` ma teraz gładkie prostokąty `Wall`/`Floor`.
Kontrakt: tekstury w `assets/sprites/cellar/`, wpisy w `art/manifest.json`; podmiana bez zmiany układu sceny.
Blokuje: nie.

### Q-002 · od: reżyser → do: grafik · 2026-10-21
Potrzeba: ikona `icon_perk_zapas_piasku` (z paczki agentów) po przemapowaniu na paletę 11 kolorów ma piasek w SAND i ramkę FLESH-DARK – sprawdzić czytelność i zgodność ze stylem planszy 02 (ikony zasobów 8–10 px vs ikona perka 16×16).
Po co: ekran Między życiami (M5).
Kontrakt: `art/src/icon_perk_zapas_piasku.json`.
Blokuje: nie.

### Q-004 · od: reżyser → do: grafik · 2026-10-21
Potrzeba: polskie litery w etykietach Silkscreen 8 px. Silkscreen ma z polskich tylko „Ó”; reszta idzie z fallbacku Pixelify Sans, w którym przy 8 px nie widać kropki nad „Ż” („ŻYCIE” wygląda jak „ZYCIE”).
Po co: AC M0 (polskie znaki w nagłówkach) i czytelność PL w całym UI.
Kontrakt: propozycja rozwiązania dla autora (np. własne glify ą ć ę ł ń ś ź ż w Silkscreen jako FontFile z dodatkowymi glifami / bitmap font, albo Pixelify Bold dla etykiet PL) – bez zmiany Theme przed decyzją.
Blokuje: nie.
Aktualizacja 2026-10-24 (kustosz): Grafik złoży osobną propozycję fontu (do `DECYZJE.md` -> Propozycje) po teście autora #2, gdy będą wrażenia z czytelności PL w ekranie 09.
### Q-007 · od: kustosz (z testu agentów) → do: reżyser/autor · 2026-10-23
Potrzeba: uprawnienia w `.claude/settings.json` dla `python3 tools/art/ds_sync.py`, `python3 tools/art/anim.py`, `python3 tools/art/anim_ds.py`, `python3 tools/promo/promo.py` i `ffmpeg`/`ffprobe`.
Po co: auto-mode zablokował agentom edycję ustawień; musi zrobić autor. Bez tego hook Stop i narzędzia pytają o zgodę.
Kontrakt: wpisy `permissions.allow` w `.claude/settings.json`.
Blokuje: nie (praca idzie po ręcznym zatwierdzaniu).

### Q-008 · od: promotor → do: reżyser/autor · 2026-10-23
Potrzeba: ffmpeg z freetype (filtr `drawtext`) albo oficjalny fallback Pillow w `promo.py`. Homebrew ffmpeg nie ma `drawtext`; napisy robione obejściem przez Pillow.
Po co: napisy w filmach devlog.
Kontrakt: `ffmpeg -filters | grep drawtext` zwraca filtr, albo `promo.py` ma wbudowany tryb Pillow.
Blokuje: nie.

### Q-010 · od: promotor → do: mechanik · 2026-10-23
Potrzeba: (a) dziennik zdarzeń do promo `promo/raw/<nazwa>.events.jsonl` (znaczniki: śmierć, zakup, alarm); (b) scena/seed do nagrań: krew ograniczona, bez nakładki debug, akcja w ~15 s.
Po co: powtarzalne nagrania devlogu bez ręcznego klikania.
Kontrakt: scena w `tests/scenes/` (folder wspólny) + seed przez `Rng`; format zdarzeń uzgodnić z Promotorem.
Blokuje: nie.

### Q-011 · od: promotor → do: grafik · 2026-10-23
Potrzeba: logo gry w PNG (paleta 11 kolorów) do plansz końcowych filmów.
Po co: planszy końcowe draftów promo; dziś brak.
Kontrakt: `assets/sprites/ui/logo.png` (lub inna ścieżka) + wpis w `art/manifest.json`.
Blokuje: nie.

### Q-013 · od: kustosz → do: grafik · 2026-10-23
Potrzeba: poprawić odwołania `scenes/ui/` w skillach `ekrany-ui` (wiersze Ruletka, Menu) i `system-designu` (krok 2) na rzeczywiste katalogi (`scenes/build/`, `scenes/main/`, a w przyszłości `scenes/trial/`...). Skille leżą w `.claude/` (domena Reżysera), więc zmianę zatwierdza Reżyser.
Po co: katalog `scenes/ui/` nie istnieje; porównanie „Ekrany” w systemie designu pominie realne sceny.
Kontrakt: ścieżki zgodne z drzewem `scenes/`.
Blokuje: nie.

### Q-014 · od: kustosz → do: grafik · 2026-10-23
Potrzeba: dopisać do „Do narysowania” w `docs/grafika/README.md` (plik Grafika, Kustosz nie edytuje): warianty `trap_pendulum_hd_gore` i `trap_pendulum_hd_gore_reduced` (krew pełna / ograniczona) oraz logo gry (Q-011).
Po co: lista braków musi nadążać za nowymi zasobami.
Kontrakt: wiersze w tabeli z kamieniem i statusem.
Blokuje: nie.

### Q-015 · od: kustosz → do: reżyser/autor · 2026-10-23
Potrzeba: (a) `.gitignore` dla mp4 – zrobione (`promo/.gitignore`: `clips/**/*.mp4`; prośba autora 2026-10-23: jeden folder na klip). (b) zacommitować pliki `.import` dla `assets/anim/` i `assets/sprites/traps/`.
Po co: repo nie powinno puchnąć od wideo; Godot potrzebuje `.import` przy klonowaniu.
Kontrakt: `.gitignore` (decyzja autora), commit Reżysera.
Blokuje: nie.

### Q-018 · od: kustosz (z rundy HD) → do: reżyser · 2026-10-23
Potrzeba: mapa nazw gra↔system designu w `tools/art/ds_sync.py palette` (np. `ash`→`panel`, `sand`→`flesh`, `void_2`→`void-2`, `grace_dark`→`grace-dark`). Dziś narzędzie fałszywie zgłasza niezgodność palety. `tools/` należy do Reżysera. Tabela nazw: `docs/SLOWNIK.md` (Paleta).
Po co: hook Stop i `ds_sync.py status` nie powinny blokować przez fałszywy alarm.
Kontrakt: `ds_sync.py palette` kończy się OK przy zgodnych wartościach hex.
Blokuje: nie.

### Q-023 · od: kustosz (z zamknięcia M3) → do: grafik · 2026-10-24
Potrzeba: finalne sprite'y (dziś placeholdery): `trap_scale_used`, `helper_confessor_icon`; ofiara i Waga w dużej skali na ekran 08 (dziś powiększenie ×N sprite'ów z `board/`); ogonek dymka demona.
Po co: wygląd ekranu 08 i Piwnicy po M3 (D-018: `*Used` bez wariantu `_reduced`).
Kontrakt: pliki w `assets/sprites/`, wpisy w `art/manifest.json` (placeholder → final po akceptacji autora).
Blokuje: nie.

### Q-024 · od: kustosz → do: animator · 2026-10-24
Potrzeba: animacja przechyłu Wagi przy rzucie (M9). Do podpięcia razem z sygnałem uderzenia/rozstrzygnięcia (Q-009, Q-017).
Po co: szlif Próby; dziś wynik z napięciem 0,5 s bez animacji pułapki.
Kontrakt: `art/anim/scale/`, `hit_frame` na moment wyniku, wariant `_reduced` nie jest potrzebny, jeśli brak krwi w animacji.
Blokuje: nie.

### Q-025 · od: kustosz → do: reżyser · 2026-10-24
Potrzeba: uwaga procesowa. Grafik dopisywał własne wpisy do `docs/STAN.md` (domena Kustosza). Skonsolidowano w STAN 2026-10-24. Prośba: przypomnieć w briefach Grafikowi, że wyniki zgłasza w raporcie (Kustosz je wpisuje), a własne specyfikacje trzyma w `docs/grafika/`.
Po co: jeden spójny STAN zamiast dopisków w kilku miejscach.
Kontrakt: zapis w skillu/definicji agenta (`.claude/` – domena Reżysera).
Blokuje: nie.

### Q-026 · od: badacz → do: projektant-perkow · 2026-10-24
Potrzeba: **propozycja** (wdrożenie po decyzji autora) – zaprojektować kanały pozyskiwania części jako perki za Blizny, Karty Losu, Koperty i poziomy Schematów na bazie katalogu K1–K20 (w tym „zmechanizowany demon”, warianty A–D) z `docs/research/tematy/czesci-materialy.md` §8; w M4 Karty Części wg P2/P6 (komponenty zamiast „2× Łańcuch”, bez części do nieznanych schematów).
Po co: autor chce nowych dróg zdobywania części; M4 (Karty Części, wagi Kopert), M5 (perki).
Kontrakt: partia pomysłów w `docs/perki/`; nowe staty i efekty zamawiane u Mechanika (kolumna „Od Mechanika” w katalogu); najpierw decyzje autora z §12 raportu (wariant A/B, naprawa, Serce maszyny → Dusza).
Blokuje: nie.

### Q-027 · od: badacz → do: mechanik · 2026-10-24
Potrzeba: **propozycja** (po decyzji autora) – ocenić koszt i wpływ: (a) rola części (paliwo/komponent/relikwia; komponent wraca w 100% przy rozbiórce), (b) naprawa jednym kliknięciem za piasek, (c) bezpiecznik przed martwym punktem w M4, jeśli zsyp wchodzi dopiero w M6 (np. Łańcuch za piasek w `DemonShop`), (d) Konstruktor (M6) bez zatrzymań – buduje najlepszy schemat, na który go stać.
Po co: rachunki w `docs/research/tematy/czesci-materialy.md` §2 (reguła `ceil`, martwy punkt, zalew pospolitych po M4) i propozycje P1, P3, P4; Q2 briefu M4.
Kontrakt: uwagi w `docs/mechaniki/` albo w planie plików M4; bez zmian w kodzie przed decyzją autora.
Blokuje: nie.

### Q-034 · od: mechanik → do: reżyser/autor · 2026-10-24
Potrzeba: decyzja balansowa po teście #2 – symulator (adapter P-008) daje życie 1 = 760 s przy celu 180–240 s (dochód z Dusz 40 s co 20 s > odpływ; życie kończą części). Szczegóły: `docs/balans/LOG.md` (2026-10-24).
Po co: cele PLAN M9 / `sim_targets.json`.
Kontrakt: jedna dźwignia naraz w `data/balance.tres` (`soul_sand_value`, `victim_interval_s`, `start_nests`, `start_parts`) – zmienia Mechanik po decyzji.
Blokuje: nie.
Stan 2026-10-24 (kustosz): otwarte do decyzji autora po teście #2 (jedna dźwignia naraz; zmienia Mechanik po decyzji).

### Q-035 · od: kustosz (z zamknięcia M5) → do: grafik · 2026-10-24
Potrzeba: 21 ikon perków 16×16 `assets/sprites/icons/icon_perk_<id>.png` (id z `data/perks/`, lista w `docs/perki/perki_m5.md`) oraz wpisy w `art/manifest.json`; potem pole `PerkDef.icon` (Mechanik/Projektant) albo ładowanie po nazwie. `spare_sand` ma alias `icon_perk_zapas_piasku` (Q-002).
Po co: kafelki drzewka na ekranie 09 mają dziś placeholder (SCAB + kreski BONE); wygląd po teście #2.
Kontrakt: paleta 13 kolorów, kontur 1 px VOID, status `placeholder` do akceptacji autora; priorytet po teście #2, bez blokady.
Blokuje: nie.

### Q-039 · od: kustosz (z testu autora #2) → do: projektant-perkow · 2026-10-24
Potrzeba: więcej Kart Losu. Autor: „same karty na razie nie za dobrze działają, bo trzeba ich więcej”. Obecnie 19 kart w `data/cards/`; cel orientacyjnie 35-50, więcej na typ i rzadkość (1-7), większa różnorodność efektów w ramach katalogu `docs/mechaniki/EFEKTY.md`. Nowe efekty, których brakuje w katalogu - zamówić u Mechanika (osobna prośba).
Po co: kopertowa pętla (Krew -> Koperta -> Karta) jest po teście #2 oceniona jako uboga; wrażenie dotyczy ilości, nie ekranu.
Kontrakt: pliki `data/cards/*.tres` + wiersze `CARD_*` w `localization/strings.csv` (PL+EN), `_validate()` przechodzi w harnessie; wagi rzadkości ROBOCZE.
Blokuje: nie.

### Q-046 · od: kustosz (z zamknięcia M6) → do: grafik · 2026-10-24
Potrzeba: ikony etapów automatyzacji 4-7 (Mechanik, Warsztat, Konstruktor, Kolejka), ikona zsypu (zastępuje tymczasowe `board/cog`, D-063) oraz 24 ikony perków 16 x 16 (21 z Q-035 + 3 z gałęzi AUTOMATION: `rusted_mechanic`, `bone_constructor`, `chain_queue`); wpisy w `art/manifest.json`.
Po co: panel AUTOMATYZACJA i ekran 09 używają dziś placeholderów; `board/cog` jest tymczasowy.
Kontrakt: paleta 13 kolorów, kontur 1 px VOID, status `placeholder` do akceptacji autora. Q-035 zostaje jako lista perków M5 (łączyć z tą prośbą).
Blokuje: nie.





### Q-062 · od: recenzent (przez kustosza, zamknięcie M8) → do: grafik · 2026-10-27
Potrzeba: lista KOPERT ma być widoczna pod zakładką (dziś zasłonięta/źle ułożona po dodaniu zakładki POMIESZCZENIA).
Po co: uwaga Recenzenta M8 (UI).
Kontrakt: bez zmiany Theme; zrzut `tests/scenes/m8_*` po poprawce.
Blokuje: nie.
Status: **w toku (Grafik, 2026-10-27)**.

### Q-063 · od: recenzent (przez kustosza, zamknięcie M8) → do: grafik · 2026-10-27
Potrzeba: ucięty opis kary oka w Kaplicy (przycisk części).
Po co: skutki kary muszą być w całości widoczne przed decyzją (D-084).
Kontrakt: klucz `SACRIFICE_*` bez zmiany treści reguły; zrzut `m8_chapel_*`.
Blokuje: nie.
Status: **w toku (Grafik, 2026-10-27)**.

### Q-064 · od: recenzent (przez kustosza, zamknięcie M8) → do: grafik · 2026-10-27
Potrzeba: linia kary w wersji EN (Kaplica / plakietki) - sprawdzić zawijanie i ucięcie (`m8_chapel_after_en`).
Po co: czytelność EN przy teście i M9 (lokalizacja).
Kontrakt: brak zmian logiki; zrzut EN po poprawce.
Blokuje: nie.
Status: **w toku (Grafik, 2026-10-27)**.

### Q-066 · od: kustosz (z zamknięcia M9) → do: mechanik · 2026-10-28
Potrzeba: czysty log w `test_unknown_key_rejected` (oczekiwany błąd przez `assert_push_error` albo ignorowanie), bez zmiany logiki.
Po co: uwaga Recenzenta M9; konsola testów ma być bez szumu.
Kontrakt: `tests/unit/`; harness all bez ostrzeżeń.
Blokuje: nie.

### Q-067 · od: kustosz (z zamknięcia M9) → do: grafik · 2026-10-28
Potrzeba: zrzut z liczeniem kolorów, czy cień paneli w Theme (`assets/theme/main_theme.tres`) daje kolory spoza 13 z palety. Raport z wynikiem; Theme nie zmieniać bez zgody autora (P-058).
Po co: CLAUDE.md – tylko kolory z palety.
Kontrakt: raport + ewentualna propozycja poprawki.
Blokuje: nie.

### Q-068 · od: kustosz (z zamknięcia M9) → do: grafik · 2026-10-28
Potrzeba: sprawdzić stopkę menu „PEGI 18 · WERSJA ROBOCZA” (`MENU_FOOTER`, `scripts/ui/main_menu.gd` już używa `tr()`) – potwierdzić wersję EN i zawijanie.
Po co: uwaga M9 (teksty przez `tr()`).
Kontrakt: zrzut PL/EN.
Blokuje: nie.

### Q-069 · od: kustosz (z zamknięcia M9) → do: grafik · 2026-10-28
Potrzeba: ikona i logo gry (powiązane z Q-011) oraz ilustracje do menu i plansz intro.
Po co: menu i intro są dziś bez grafik; logo potrzebne też Promotorowi.
Kontrakt: `assets/sprites/ui/`, wpisy w `art/manifest.json`, paleta 13 kolorów.
Blokuje: nie.

### Q-070 · od: kustosz (z zamknięcia M9) → do: reżyser (dźwiękowiec) · 2026-10-28
Potrzeba: przekodować OGG lepszym koderem Vorbis przed wydaniem (dziś `tools/audio/`, prosty koder).
Po co: jakość i rozmiar muzyki w buildzie.
Kontrakt: `assets/music/*.ogg` bez zmiany nazw i pętli (`audio_map.tres`).
Blokuje: nie (przed wydaniem).

### Q-071 · od: reżyser (Analityk, faza 0) → do: mechanik · 2026-10-28
Potrzeba: „gotowość do symulacji” – 8 wymagań z `docs/agenci/Analityk – plan.md` §6 (i skill `symulacja`) dopisać do `.claude/agents/mechanik.md` i specyfikacji w `docs/mechaniki/`, a w kodzie sprawdzić, co już jest: (1) logika bez scen UI, (2) stały krok czasu w `Hourglass`, (3) `Rng` z osobnym strumieniem na system (dziś jeden seed), (4) jedno wywołanie na decyzję gracza (np. `GameAPI.decide`), (5) `available_actions()`, (6) zapis zdarzeń `Events` do JSONL, (7) nadpisywanie pól `Balance`/danych na starcie bez edycji plików, (8) stan `Meta` z wejścia (`Meta.from_dict`).
Po co: silnik Analityka (`tools/sim/`, Godot headless) po MVP – bez tego część systemów trzeba będzie przepisać.
Kontrakt: lista luk + propozycja API do `docs/mechaniki/API.md`; zmiany w `mechanik.md` tylko za zgodą autora (`.claude/` = Reżyser).
Blokuje: nie (silnik po MVP; najlepiej przed przeróbką mechanik).

## Zamknięte

### Q-065 · od: grafik → do: mechanik · 2026-10-28
Potrzeba: intencja pauzy dla menu pauzy w Piwnicy – `GameFlow.open_pause_menu()` / `close_pause_menu()` (push/pop `&"menu"`) albo potwierdzenie w `API.md`, że UI może samo wołać `Hourglass.push_pause(&"menu")` / `pop_pause(&"menu")`.
Po co: `scenes/menu/pause_menu.tscn` (M9). Dziś `FlowUi.push_menu_pause()` woła `GameFlow.open_pause_menu`, jeśli istnieje, inaczej `Hourglass` bezpośrednio (`# TODO(Q-065)` w `scripts/ui/flow_ui.gd`).
Kontrakt: powód pauzy `&"menu"`; zamknięcie przy `quit_to_menu()` nie może zostawić pauzy na stosie (dziś UI zdejmuje ją przed wywołaniem).
Blokuje: nie.
Zamknięte 2026-10-28 (mechanik): `GameFlow.open_pause_menu() -> bool` / `close_pause_menu()` / `is_pause_menu_open()` + `Events.pause_menu_toggled(open)` (`API.md`, `game_flow.md` reguła 9, `test_pause_menu.gd`). Pauzę `&"menu"` GameFlow zdejmuje sam przy `quit_to_menu`, `new_game`, `quit_game`, `life_started/ended/abandoned`. **Dla Grafika** (`scripts/ui/flow_ui.gd`): usunąć `TODO(Q-065)` i fallback na `Hourglass`; `push_menu_pause()` → `return GameFlow.open_pause_menu()` (zmienić na `-> bool`, menu pokazywać tylko przy true), `pop_menu_pause()` → `GameFlow.close_pause_menu()`; przed `quit_to_menu()` nie trzeba już zdejmować pauzy; menu pauzy chować na `Events.pause_menu_toggled(false)` (zamknięcie przez śmierć/porzucenie). `PAUSE_REASON` w UI zbędne (`GameFlow.PAUSE_MENU_REASON`).

### Q-057 · od: recenzent (przez kustosza) → do: grafik · 2026-10-27
Potrzeba: tabela Fiolek/Bębna w oknie Ruletki – mnożnik zawija się do kolejnej linii, a wiersz „3. FIOLKA: ŚMIERĆ 0%” myli (trzeciej fiolki nie da się podać, `gamble.md` reguła 9). Zmieścić mnożnik w wierszu; wiersz 3. fiolki usunąć lub opisać jako pewną śmierć.
Po co: AC M7 – szanse i wypłata czytelne przed potwierdzeniem.
Kontrakt: dane wyłącznie z `roulette_odds()`; zrzut `tests/scenes/m7_*` po poprawce.
Blokuje: nie.
Zamknięte 2026-10-27 (grafik): `GambleWindow.table_row` ze stałymi kolumnami SZANSA/KURS/PIASEK, notka „3. FIOLKI NIE PODASZ”.

### Q-056 · od: recenzent (przez kustosza) → do: grafik · 2026-10-27
Potrzeba: w oknie Bębna `ROULETTE_INFO_DIED` wyświetla „ofiara” jako „oñara” – ligatura „fi” w foncie Pixelify Sans 11 px. Naprawić (np. obejście glifu lub zmiana słowa) i sprawdzić inne teksty z sekwencją „fi” w `localization/strings.csv`.
Po co: czytelność PL (Q-004 pokrewne).
Kontrakt: bez zmiany Theme bez zgody; wynik w raporcie z listą sprawdzonych słów.
Blokuje: nie.
Zamknięte 2026-10-27 (grafik): ligatury `liga`/`clig` wyłączone w `assets/fonts/PixelifySans-Variable.ttf.import`.

### Q-055 · od: recenzent (przez kustosza) → do: grafik · 2026-10-27
Potrzeba: po Q-054 podpiąć bramkę w `scripts/ui/demon_offer.gd` i `scripts/ui/last_chance_button.gd` (oferta Gry z Demonem i przycisk Ostatniej Szansy otwierają okno tylko, gdy bramka pozwala; inaczej oferta czeka/wygasa wg logiki, przycisk wyszarzony z powodem).
Po co: nakładanie okien hazardu (Recenzent M7).
Kontrakt: metoda z Q-054; teksty blokad przez `tr("GAMBLE_BLOCK_…")`.
Blokuje: tak (po Q-054; przed testem #3).
Zamknięte 2026-10-27 (grafik): bramka podpięta w `scripts/ui/demon_offer.gd` i `last_chance_button.gd`; zrzut `m7_offer_blocked_shot`.

### Q-054 · od: recenzent (przez kustosza, zamknięcie M7) → do: mechanik · 2026-10-27
Potrzeba: bramka okien hazardu – jedno miejsce w logice (`GambleSystem`/`ResolveSystem`), które mówi, czy można otworzyć okno gry (Ruletka, Zakład, Czarna, Gra z Demonem, Ostatnia Szansa) przy już otwartym innym oknie (Próba, Budowa, Koperta, wybór klasy, inne okno hazardu) i w trakcie końca życia; UI ma tylko pytać, nie zgadywać.
Po co: uwaga Recenzenta M7 – nakładanie okien i koniec życia przy otwartym oknie to pozycje listy testu autora #3; UI nie powinno samo decydować.
Kontrakt: metoda/powód blokady w `API.md` (np. `can_open_gamble_window(kind) -> String`, pusty = wolno; powody jak `GAMBLE_BLOCK_*`), test GUT na nakładanie okien.
Blokuje: nie (ale przed testem #3, razem z Q-055).
Zamknięte 2026-10-27 (mechanik): `GambleSystem.any_decision_window_open()`, `demon_offer_block_reason()`, `last_chance_block_reason()` (powód `window_open`); test `tests/unit/test_gamble_windows.gd`.

### Q-061 · od: mechanik → do: grafik · 2026-10-27
Potrzeba (M8, `docs/mechaniki/rooms.md`, `API.md` sekcje Rooms / SacrificeSystem):
1. Jedna zakładka POMIESZCZENIA w Piwnicy: 4 wiersze `Rooms.ROOMS` (`Rooms.name_key/desc_key`, ikony `ui_icon_room_*`), kłódka wg `Rooms.is_unlocked`, „SKĄD KLUCZ” (`ROOM_KEY_FROM`) z `Rooms.key_sources`; odświeżanie na `Events.key_unlocked`.
2. Kaplica: `SacrificeSystem.open_room()` / `close_room()` (pauza `&"sacrifice"`); 4 przyciski: `sand_for(id)`, kara `penalty_key` + `penalty_of(id)` (before → after), stan `SACRIFICE_TAKEN` / powód `SACRIFICE_BLOCK_<WIELKIE(block_reason)>`; ikona `SacrificeDef.icon_for(Settings.blood_full)`; po `part_sacrificed` – rozbryzg tylko przy krwi pełnej, przy ograniczonej opatrunek i napis. Zrzut pełna vs ograniczona do AC M8.
3. Plakietki kar w HUD z `Run.sacrificed` (`penalty_key`, ikona), odświeżanie na `Events.sacrifice_changed`.
4. Sala Prób: tablica `Rooms.trial_room_rows()` (Próba × grzech, %, wyróżnienie `sin_match`) + `queue_trial_preview()`; zaokrąglenie jak `trial_chance_percent`.
5. Archiwum: przycisk Kroniki tylko gdy `Rooms.is_unlocked(Rooms.ARCHIVE)` (dziś otwarty zawsze).
6. Warsztat: wiersz prowadzi do istniejącego panelu AUTOMATYZACJA (etap 5).
7. Ekran 09: nowy stan `LifeSystem.PerkState.KEY_OWNED` („MASZ KLUCZ”) w `perk_cell.gd`; odnogi `LifeSystem.perk_extras(parent_id)` pod rodzicem (np. pod `chapel_key`) – `perks_in_branch` ich nie zwraca.
Po co: AC M8 (oba), UI pomieszczeń.
Kontrakt: tylko metody i sygnały z `API.md`; teksty `ROOM_*`, `SACRIFICE_*` już są w `strings.csv`.
Blokuje: nie (logika i testy gotowe).
Zamknięte 2026-10-27 (grafik): zakładka POMIESZCZENIA, Kaplica (krew pełna/ograniczona), Sala Prób, Archiwum za kluczem, plakietki kar w HUD, KEY_OWNED i odnogi na ekranie 09 – `docs/grafika/ekrany/rooms.md`, zrzuty `tests/scenes/m8_*`.

### Q-060 · od: mechanik → do: projektant-perkow · 2026-10-27
Potrzeba (M8, `docs/mechaniki/rooms.md`): perki KEYS z kluczami zamiast statów.
1. `data/perks/workshop_key.tres`: usunąć `modifiers` (`automation_workshop`), dodać `grants_keys = Array[StringName]([&"workshop"])`. **Pilne:** do tej zmiany kupno `workshop_key` nie otwiera Warsztatu (etap 5 czyta już tylko `Meta.has_key(&"workshop")`); starsze zapisy dostaną klucz automatycznie w `apply_perks` po zmianie pliku.
2. `archive_key.tres`: `grants_keys = [&"archive"]`, `chapel_key.tres`: `grants_keys = [&"chapel"]`; oba bez `coming_soon`. Opisy `PERK_*_DESC` PL/EN (co otwiera pomieszczenie).
3. Karta `key_trial_room` (typ KLUCZ, rzadkość ok. 6, `UnlockKey` z `key_id = &"trial_room"`) – jedyne źródło Sali Prób (D-040). Opcjonalnie `key_chapel` (Q-039). `CARD_*` PL/EN.
4. Perk „Okaleczony zysk” – odnoga spoza siatki: `branch = 6`, `requires_perk = &"chapel_key"` (tier tylko do opisu), np. `modifiers = {&"sacrifice_sand_per_part": {"add": 0.25}}` (zakres 0–1; liczba i cena Twoje). Test `test_data_perks_tree_complete` pomija odnogi.
5. Q-059 (`second_draw`) – przy okazji.
Po co: AC M8 (każdy klucz coś odblokowuje, podwójne źródło perk + karta).
Kontrakt: `PerkDef.grants_keys: Array[StringName]` (id z `Rooms.ROOMS`: `workshop`, `chapel`, `trial_room`, `archive`), `PerkDef.requires_perk: StringName`; staty `sacrifice_sand_mult`, `sacrifice_sand_per_part` (STATY.md). Gdy klucz jest już z karty, perk ma stan `KEY_OWNED` (nie kupuje się, liczy się do tieru).
Blokuje: tak (Warsztat z perka do czasu pkt 1). Po pkt 1 Mechanik usuwa stat `automation_workshop`.
Zrobione 2026-10-27 (projektant-perkow): `workshop_key` – `grants_keys = [workshop]`, bez `automation_workshop` (Mechanik może usunąć stat); `archive_key` / `chapel_key` – `grants_keys`, bez `coming_soon`; nowe karty `key_trial_room` (KEY, rz. 6) i `key_chapel` (KEY, rz. 7) – trafiają do Czarnej i Lakowej (tylko one dopuszczają typ 6); perk-odnoga `maimed_profit` („Okaleczony zysk”, `requires_perk = chapel_key`, `sacrifice_sand_per_part` +0,2, 35 Blizn, ROBOCZE); teksty PL/EN. Szczegóły: `docs/perki/klucze_m8.md`. Dla Mechanika (P-008): symulator nie czyta `requires_perk` (kupuje odnogę przed rodzicem). Dla Grafika: `icon_perk_maimed_profit` `missing`.

### Q-059 · od: kustosz (D-082) → do: projektant-perkow · 2026-10-27
Potrzeba: perk `second_draw`: `modifiers` `black_redraws` `add` z 1.0 na 2.0 (cena 45 Blizn bez zmian) oraz opis `PERK_SECOND_DRAW_DESC` PL/EN i `docs/perki/hazard_m7.md` (2 przelosowania na życie, każde płatne piaskiem, koszt widoczny przed decyzją).
Po co: autor przyjął D-081/D-082 po teście #3; opis musi zgadzać się ze stanem.
Kontrakt: `data/perks/second_draw.tres`; `Balance.black_redraws` (max 3 w `@export_range`, więc bez zmian w kodzie). Do zrobienia w M8 lub przy przeróbce mechanik.
Blokuje: nie.
Zrobione 2026-10-27 (projektant-perkow): `second_draw` `black_redraws` add 2.0 (45 Blizn bez zmian), `PERK_SECOND_DRAW_DESC` PL/EN „2 razy na życie…”, `docs/perki/hazard_m7.md`.

### Q-058 · od: recenzent (przez kustosza) → do: projektant-perkow · 2026-10-27
Potrzeba: doprecyzować opis perka `second_draw` (tekst `PERK_SECOND_DRAW_*` PL/EN) i `docs/perki/hazard_m7.md` o wartości przelosowania: przelosowana karta zostaje w Kronice bez efektu, nowa z tej samej puli i tych samych szans (`gamble.md` reguła 16); 1 przelosowanie na życie.
Po co: gracz musi wiedzieć, co kupuje (hazard bez pewniaka).
Kontrakt: tylko tekst i dokument, bez zmiany wartości `black_redraws`.
Blokuje: nie.
Wynik (projektant-perkow, 2026-10-27, po D-065 – przelosowanie płatne): `PERK_SECOND_DRAW_DESC` PL/EN mówi o płatności piaskiem (koszt widoczny, min. 1,5× ceny), odrzuceniu bez efektu, tych samych szansach, raz na życie i obowiązku przyjęcia drugiej karty; `docs/perki/hazard_m7.md` → „Wartość przelosowania”: koszt 135 s / 338 s (z kluczami), optymalnie przelosować tylko −300/−270, EV 38 → 80 s (z kluczami 78 → 85,5 s) – zawsze < 90 s. Rekomendacja ceny perka w raporcie. `black_redraws` bez zmian.

### Q-053 · od: grafik → do: mechanik · 2026-10-27
Potrzeba: `ResolveSystem.vials_next_chance() -> float` – szansa, że ofiara przeżyje NASTĘPNĄ fiolkę w trwającej serii Trzech Fiolek (ta sama liczba co rzut w `_drink`: `(slots − deadly − i) / (slots − i)`), 0 gdy brak serii.
Po co: przycisk „PIJ DALEJ · PRZEŻYJE x%” w oknie Ruletki – dziś UI liczy iloraz `vials_survive_chance(t, d+1) / vials_survive_chance(t, d)` (`scripts/ui/roulette_screen.gd::_vials_next_chance`, `# TODO(Q-053)`); zasada „UI nie liczy reguł”.
Kontrakt: metoda w `API.md` (ResolveSystem M7), test zgodności z `_drink`.
Blokuje: nie (wynik dziś ten sam).
Zrobione 2026-10-27 (mechanik): `ResolveSystem.vials_next_chance(nest_id) -> float` (szansa PIJ DALEJ = to, co ryzykuje `roulette_drink`: fiolki do następnego punktu wypłaty; ten sam iloczyn `vial_chance`, którym rzuca `_drink`; 0 = brak serii) i `ResolveSystem.vials_next_mult(nest_id) -> float`; test `test_gamble_roulette.gd` (10 000 serii ±1%); `API.md`, `gamble.md`. Dla Grafika: w `scripts/ui/roulette_screen.gd` usunąć `_vials_next_chance` z `# TODO(Q-053)` i w etykiecie PIJ użyć `ResolveSystem.vials_next_chance(<gniazdo okna>)`; jeśli UI pokazuje mnożnik po następnym łyku – `ResolveSystem.vials_next_mult(<gniazdo>)`.

### Q-049 · od: mechanik → do: grafik · 2026-10-27
Potrzeba: UI M7 wg `docs/mechaniki/gamble.md` („Potrzeby UI”) i `API.md` (ResolveSystem M7, EnvelopeSystem M7, GambleMath, GambleSystem): okno Ruletki (Bęben: 3 tryby; Fiolki: PIJ / WYPŁAĆ; Koło: pola z `roulette_odds().outcomes`), panel PLACE A BET na ekranie 08 (`trial_bet_odds`, `place_trial_bet`, `cancel_trial_bet`, HELP/HINDER wyłączone przy zakładzie), Czarna: PRZYJMIJ / PRZELOSUJ (`envelope_card_pending`, `accept_card`, `redraw_card`, `redraws_left`) + `outcome_chances`, `expected_sand`; oferta i okno Gry z Demonem (`demon_game_offered`, `offer_left`, `demon_game_odds`), przycisk Ostatniej Szansy w HUD przy alarmie (`last_chance_available`, `last_chance_odds`), ekran 09 „UŻYTA” (`last_settlement.last_chance`). W Piwnicy klik w gotową Ruletkę = `ResolveSystem.open_roulette(nest)` (nie `pull_lever`). Ofiara, która odeszła: `victim_released`. Odbicie: `backfire(amount)`. Szansa i wypłata (mnożnik + kwota `GambleMath.sand_delta`) zawsze przed przyciskiem potwierdzenia; blokady `tr("GAMBLE_BLOCK_" + reason.to_upper())` (klucze już w `strings.csv`).
Po co: AC M7 (szanse i wypłata widoczne przed potwierdzeniem – zrzuty okien).
Kontrakt: nazwy z `API.md`; podpięte sprite'y pułapek: `trap_vials*.png`, `trap_wheel*.png`, `trap_drum_used.png`, `board/drum.png`; części `board/clockwork.png`, `board/vial.png`.
Blokuje: tak (AC M7).
Zamknięte 2026-10-27 (grafik): nakładki `scenes/gamble/` (spec `docs/grafika/ekrany/gamble.md`): okno Ruletki (`roulette_screen` – Bęben: 3 opcje `BetOption` z `roulette_odds`, komory na kole, obrót skokowo; Fiolki: tabela szans od startu + PIJ DALEJ / WYPŁAĆ; Koło: pola z `outcomes` rysowane pikselami, SCAB/ALARM wg D-069/D-070), klik w gotową Ruletkę = `open_roulette` (Piwnica + przycisk ZAGRAJ w gnieździe), wynik z `ResolveSystem.roulette` (śmierć: krew pełna/ograniczona; ofiara wolna; odbicie), `close_roulette`; panel ZAKŁAD na ekranie 08 (`TrialBetPanel`, kursy `trial_bet_odds`, blokady `GAMBLE_BLOCK_*`, HELP/HINDER wyszarzone, wynik po napięciu); Czarna: panel HAZARD z PRZYJMIJ / PRZELOSUJ + DOBRA/ZŁA i ŚREDNIO w oknie i w zakładce KOPERTY; oferta Gry z Demonem (`demon_offer`, licznik `offer_left`, bez pauzy) i okno Kości k6 (`demon_game_screen`); Ostatnia Szansa – przycisk w Piwnicy (puls, `can_last_chance`) i okno (`last_chance_odds`, nagroda ×2 Blizn / +piasek); ekran 09 „UŻYTA”; juice odbicia (`backfire`: plakietka „-X S”, mruganie klepsydry ALARM, wstrząs 3 px, `reduce_motion`). Klucze UI PL+EN w `strings.csv`. Zrzuty `tests/scenes/m7_*_shot.tscn`. Nowa prośba: Q-053.

### Q-047 · od: kustosz (z decyzji autora M7) → do: grafik · 2026-10-27
Potrzeba: ikona kości k6 (16 x 16, paleta 13 kolorów, kontur 1 px VOID, wpis w `art/manifest.json`, status `placeholder`).
Po co: Gra z Demonem to rzut k6 (D-068); ikona potrzebna w scenach M7.
Kontrakt: wykonać przy scenach M7.
Blokuje: nie.
Zamknięte 2026-10-27 (grafik): `assets/sprites/ui/ui_icon_die_d6.png` (16×16, 6 klatek = ściany 1–6, oczka VOID, jedynka BLOOD), źródło `art/src/ui_icon_die_d6.json`, manifest `placeholder` (Interfejs). Użyta w ofercie i oknie Gry z Demonem (rzut klatkami).

### Q-052 · od: mechanik → do: projektant-perkow · 2026-10-27
Potrzeba: ustawić `envelopes = Array[StringName]([&"black"])` w kartach przeznaczonych tylko do Czarnej (`docs/perki/hazard_m7.md`): `time_sand_from_below`, `curse_demon_debt`, `time_second_glass`, `curse_debt_collected`; potem przeliczyć szanse Czerwonej/Lakowej w `hazard_m7.md` (karty wypadną z ich pul).
Po co: Q-051 – wyłączność kart Czarnej.
Kontrakt: pole `FateCardDef.envelopes` (`EFEKTY.md`, `API.md`); harness ostrzeże przy złym id.
Blokuje: nie.
Zrobione 2026-10-27 (projektant-perkow): `envelopes = [&"black"]` w `time_sand_from_below`, `curse_demon_debt`, `time_second_glass`, `curse_debt_collected` (`time_demon_hourglass`, `time_stilled_sand` celowo Czarna + Lakowa); szanse przeliczone w Godocie – Czarna DOBRA 61,7% / ZŁA 38,3%, Czerwona klątwy 19,3%, Lakowa rz. 7 gwarantowana; `docs/perki/hazard_m7.md`.

### Q-050 · od: projektant-perkow → do: mechanik · 2026-10-27
Potrzeba: poprawić `tests/unit/test_black_envelope.gd::test_wax_falls_back_to_highest_when_no_legendary` – zakłada, że jedyną kartą rzadkości 7 w `data/cards/` dozwoloną przez `test_wax` jest `key_workshop`. Q-048 dodało karty CZAS rz. 7 (`time_demon_hourglass`, `time_stilled_sand`), więc fallback nie zachodzi (`top` = 6, oczekiwane 5).
Po co: `harness.py all` (GUT 348/349) – reszta zielona.
Kontrakt: test niezależny od zawartości, np. fixture `envelope_test_wax_keys.tres` z `allowed_types = [6]` (tylko klucze) albo wyliczenie oczekiwanej rzadkości z `card_pool`.
Blokuje: tak (zielony harness przed testem autora #3).
Zrobione 2026-10-27 (mechanik): test przepisany na karty fixture (rejestr `cards` w DB podmieniony w teście, `DB.reload` w `restore`) – fallback rz. 7 → 6 sprawdzony przez `guaranteed_chances` i 200 otwarć; niezależny od `data/cards/`.

### Q-051 · od: projektant-perkow → do: mechanik · 2026-10-27
Potrzeba: wyłączność karty dla Koperty, np. `FateCardDef.envelopes: Array[StringName]` (puste = wszystkie dozwolone typem) sprawdzane w `EnvelopeSystem.card_pool` i `EnvelopeDef._check_cards`.
Po co: karty Czarnej (`time_sand_from_below`, `curse_demon_debt`, `time_second_glass`) przez `allowed_types` trafiają też do Czerwonej i Lakowej (`docs/perki/hazard_m7.md`).
Kontrakt: `@export var envelopes: Array[StringName] = []`; harness: UWAGA, gdy id nie istnieje w `data/envelopes/`.
Blokuje: nie.
Zrobione 2026-10-27 (mechanik): `FateCardDef.envelopes: Array[StringName]` + `fits_envelope(id)`, sprawdzane w `EnvelopeDef.allows` (pula, wszystkie szanse, `_check_cards`); `_validate`: UWAGA dla id spoza `data/envelopes/` i dubli; test `tests/unit/test_card_envelopes.gd`; `API.md`, `EFEKTY.md`, `envelopes.md`. Dane – Q-052.

### Q-048 · od: mechanik → do: projektant-perkow · 2026-10-27
Potrzeba: dane M7 do zawartości (decyzje autora 2026-10-27, `docs/mechaniki/gamble.md`):
1. Schematy Ruletki w `data/schematics/`: `drum_1` (`trap` = `data/traps/drum.tres`, `starter = true`, jak Waga), `vials_1` (`data/traps/vials.tres`), `wheel_1` (`data/traps/wheel.tres`) – części rzadkie (`clockwork`, `vial`, nowe w `data/parts/`), teksty `SCHEM_*`.
2. Karty Schematu `UnlockSchematic` na `vials_1` i `wheel_1` (Fiolki i Koło odkrywane kartami).
3. `data/envelopes/black.tres`: `price_ratio = 0.5` (cena = 0,5 × `start_sand`, pole `price` przestaje działać), `gamble = true`; karty tylko do Czarnej z efektem `AddSandScaled(ratio)` (np. +1,0 rzadkość 6, +0,5 rzadkość 5, −0,33 rzadkość 4 Przekleństwo) – `allowed_types` tak, żeby trafiały do Czarnej.
4. `data/envelopes/wax.tres`: `guaranteed_rarity = 7` + karty rzadkości 6–7 (Q-039), żeby gwarancja nie spadała do fallbacku (harness: UWAGA, gdy brak kart ≥ 7).
5. Perk `second_draw`: zdjąć `coming_soon`, `modifiers = {&"black_redraws": {"add": 1.0}}`.
6. Opcjonalnie perki GAMBLE „lepsze kursy”: `trial_bet_edge` / `roulette_edge` / `demon_game_edge` (add ujemny; zakres od 0,01 – nigdy pewniak), `last_chance_win_chance` (max 0,33).
Po co: Ruletka, Czarna i Lakowa działają w logice, ale bez schematów i danych Koperty gracz ich nie zobaczy w teście autora #3.
Kontrakt: pola `EnvelopeDef.price_ratio`, `gamble`, `guaranteed_rarity`; efekt `AddSandScaled(ratio: float)`; staty w `STATY.md`. Tabele `data/gamble/wheel.tres` i `demon_game.tres` robi mechanik (decyzja Reżysera: dane reguł).
Blokuje: tak (test autora #3).
Zrobione 2026-10-27 (projektant-perkow): schematy `drum_1` (startowy: łańcuch, sprężyna, drut, 30 s), `vials_1` (łańcuch, fiolka, drut, 35 s), `wheel_1` (2 łańcuchy, mechanizm, drut, 40 s); karty `schem_vials_1` (rz. 3), `schem_wheel_1` (rz. 4); Czarna: `price_ratio 0.5`, `gamble`, typy CZAS/KLĄTWA/KLUCZ, wagi rz. 5/6/7 = 50/30/20, nowe karty `AddSandScaled` (+0,5 / −0,33 / +1,0 / +2,0 / −1,5) + `time_stilled_sand` → DOBRA 60% / ZŁA 40%; Lakowa: `guaranteed_rarity 7` (rz. 7: `key_workshop`, `time_demon_hourglass`, `time_stilled_sand`); `second_draw` bez `coming_soon`, `black_redraws +1`; teksty PL/EN; opis `docs/perki/hazard_m7.md`. Perki „lepsze kursy” – tylko propozycja (drzewko pełne). Test `test_wax_falls_back_to_highest_when_no_legendary` zakłada jedyną kartę rz. 7 – Q-050.

### Q-044 · od: kustosz (z zamknięcia M6) → do: mechanik · 2026-10-24
Potrzeba: `Run.spend_blood(n, reason)` (odpowiednik `spend_sand`) i użycie go zamiast bezpośrednich `Run.blood -=` w `scripts/systems/helper_system.gd:183` (utrzymanie Kata) i `scripts/systems/automation_system.gd:142` (Warsztat).
Po co: jeden punkt wydawania Krwi (sygnał, log, przyszłe perki i Ostatnia Szansa/hazard w M7 też wydają Krew); uwaga Recenzenta M6.
Kontrakt: `Run.spend_blood(n: int, reason: StringName) -> bool`, emisja istniejącego sygnału zmiany Krwi; testy GUT bez zmian zachowania.
Blokuje: nie (najlepiej przed M7, bo hazard doda kolejne wydatki Krwi).
Zrobione 2026-10-27 (mechanik): `Run.spend_blood(n: int, reason: StringName) -> bool` + sygnał `Events.blood_spent(amount, reason)`; użyte w `helper_system.gd` (utrzymanie, `&"upkeep"`), `automation_system.gd` (Warsztat, `&"craft"`), `resolve_system.gd` (HINDER, `&"hinder"`), `envelope_system.gd` (Koperty, `&"envelope"`); test `tests/unit/test_spend_blood.gd`; `API.md`.

### Q-045 · od: kustosz (z zamknięcia M6) → do: mechanik · 2026-10-24
Potrzeba: stała `UPKEEP_UNIT` z `helper_system.gd` do `Balance` (CLAUDE.md: żadnych liczb balansu w skryptach); wpis w `docs/mechaniki/STATY.md`.
Po co: uwaga Recenzenta M6; symulator ma ją widzieć jak resztę liczb utrzymania (D-055).
Kontrakt: pole `@export_range` w `scripts/resources/balance.gd` + `data/balance.tres`, ROBOCZE.
Blokuje: nie.
Zrobione 2026-10-27 (mechanik): `Balance.upkeep_unit` (1, zakres 1–10, krok 1, ROBOCZE, poza perkami – `NON_PERKABLE`), `helper_system.gd` czyta `Run.stat(&"upkeep_unit")`; `STATY.md`, `helpers.md`.

### Q-043 · od: mechanik → do: grafik · 2026-10-24
Potrzeba: przełącznik wł./wył. Warsztatu w panelu AUTOMATYZACJA (wiersz etapu 5), widoczny przy odblokowanym etapie (`AutomationSystem.is_stage_unlocked(STAGE_WORKSHOP)`).
Po co: decyzja autora 2026-10-24 – Warsztat nie może zjadać Krwi zbieranej na Koperty.
Kontrakt: stan `AutomationSystem.is_workshop_enabled()`, kliknięcie → `AutomationSystem.set_workshop_enabled(not enabled)`, odświeżenie na `Events.workshop_toggled(enabled: bool)`. Przy wył. licznik `time_to_craft()` stoi (pokazać zamrożony/wyszarzony). Etykiety (np. WŁ./WYŁ.) dopisuje Grafik w `strings.csv` po skończeniu edycji Projektanta. Opis: `docs/mechaniki/API.md` (AutomationSystem), `automation.md` reguła 4.
Blokuje: nie (logika gotowa).
Zamknięte 2026-10-24 (grafik): przycisk WŁ./WYŁ. w wierszu Warsztatu panelu AUTOMATYZACJA (`scripts/ui/automation_panel.gd`, widoczny zawsze – także przy zablokowanym etapie 5), klik → `set_workshop_enabled(not is_workshop_enabled())`, odświeżenie na `workshop_toggled`; przy wył. licznik zamiast czasu pokazuje „WARSZTAT · WYŁ.” (ASH-LIGHT, bez ikony części). WŁ. = VOID-2/ramka SAND/BONE, WYŁ. = VOID/ramka ASH/ASH-LIGHT. Klucze `WORKSHOP_ON/OFF/OFF_LINE/TOGGLE_TIP` (PL+EN). Zrzuty `tests/scenes/m6_cellar_shot.tscn` (wł.) i `m6_workshop_off_shot.tscn` (wył.).


### Q-042 · od: grafik → do: projektant-perkow · 2026-10-24
Potrzeba: krótsze nazwy 2 perków AUTOMATY – w kafelku ekranu 09 (54 px, 8 kolumn) „KOŚCIANY KONSTRUKTOR” (słowo KONSTRUKTOR = 65 px) i „KOLEJKA NA ŁAŃCUCHU” (3 linie) są ucinane wielokropkiem.
Po co: czytelność drzewka perków (ekran 09, M6).
Kontrakt: `PERK_BONE_CONSTRUCTOR`, `PERK_CHAIN_QUEUE` w `localization/strings.csv` – maks. 2 linie, każde słowo ≤ 52 px w Silkscreen tight 8 (ok. 9 liter; np. WARSZTATU = 52 px). EN „CONSTRUCTOR” też > 52 px. Alternatywa (decyzja autora): zostawić nazwy, kafelek pokaże wielokropek, pełna nazwa jest w panelu szczegółów.
Blokuje: nie.
Rozwiązanie (projektant-perkow, 2026-10-24): KOŚCIANY MURARZ / BONE MASON, SZEREG SKUTYCH / CHAINED QUEUE (EN bez zmian, mieści się); przy przeglądzie wszystkich `PERK_*` także KUTA STAL (było HARTOWANA, 55 px), EN: LASTING SCARS, FLAYER'S LEDGER, DOOR WHISPERS, HARD BARGAIN (słowa > 52 px albo 3 linie). Wszystkie nazwy perków: słowo ≤ 52 px, ≤ 2 linie. Nagłówki gałęzi `PERK_BRANCH_*` (KLEPSYDRA 53, POMOCNICY 54, HOURGLASS 53, AUTOMATION 57) nie są w kafelku – bez zmian. Tabela: `docs/perki/perki_m6.md` → „Nazwy pod kafelek”.

### Q-041 · od: mechanik → do: grafik · 2026-10-24
Potrzeba: UI pomocników i automatyzacji (M6). Kontrakt w `docs/mechaniki/API.md` (Events M6, HelperSystem, AutomationSystem, TrapSystem.repair*, ResolveSystem.is_trial_led), spec `docs/mechaniki/helpers.md` i `automation.md` → „Potrzeby UI”.
Po co: AC M6 (obejrzenie w grze) – dziś logika działa bez widoku.
Kontrakt:
- pomocnicy przy gniazdach (ikony/HD placeholder) z reakcją na `helper_acted(helper_id, action, nest_id)`; stan `helper_state_changed` / `HelperSystem.helper_state(id)` (`idle` = szary + ikona braku Krwi/piasku);
- utrzymanie w HUD: `HelperSystem.total_upkeep()` → `{"blood", "sand"}` na minutę;
- wskaźnik nierównowagi przy pasku nastroju: `HelperSystem.imbalance()` / `imbalance_changed` (`bored`: Dusze ×`imbalance_bored_soul_mult`, `angry`: Przekleństwa ×`imbalance_angry_curse_mult`);
- Próba prowadzona: `ResolveSystem.is_trial_led(nest_id)` → oznaczenie „PIASEK LECI” w oknie Próby (bez pauzy, D-051); szansa jak dotąd z `trial_chance` (bonus już w środku);
- przycisk REPAIR na zepsutej pułapce: `TrapSystem.repair_cost(nest_id)` (części + s), `can_repair`, klik → `repair(nest_id)`; `trap_repaired`;
- panel etapów 1–7: `AutomationSystem.is_stage_unlocked(stage)`, stałe `STAGE_*`, toast na `automation_unlocked(stage)`;
- wybór celu Konstruktora przy gnieździe: `set_auto_build(nest_id, schematic_id)` / `auto_build_target(nest_id)` / `auto_build_changed`;
- zsyp: `time_to_chute()`, szanse `chute_parts()` + `chute_chance(id)`, toast `chute_dropped(part_id, count)`; Warsztat: `time_to_craft()`, `workshop_target()`, ręczny wyrób `craft_part(id)` (koszt `craft_cost`), toast `part_crafted`;
- `trap_hit(nest_id)` pod animacje uderzenia (M9, Q-009/Q-017);
- ósma kolumna drzewka na ekranie 09 (`PerkDef.Branch.AUTOMATION`; `between_lives.gd` ma dziś 7 `BRANCH_ICONS`) – po danych z Q-040;
- teksty etykiet w `strings.csv`; krew ograniczona; brakujące grafiki (ikony etapów, zsyp, Warsztat) zgłosić w manifeście jako `missing`.
Blokuje: nie (AC sprawdza też test GUT `test_full_automation.gd`).
Zamknięte 2026-10-24 (grafik): pomocnicy HD na podłodze pod gniazdem ostatniej akcji (`scripts/ui/helper_floor.gd`, podskok + błysk ramki na `helper_acted`, `reduce_motion`), idle = sylwetka + „BRAK KRWI/PIASKU”; utrzymanie w panelu POMOCNICY (`total_upkeep`, nowa ikona `ui_icon_sand_small`); nierównowaga obok paska nastroju (`imbalance_changed`); „PIASEK LECI” w gnieździe i na ekranie 08 (+ tag „SPOWIEDNIK +10%”); NAPRAW + koszt obok ROZBIERZ; panel AUTOMATYZACJA (`scripts/ui/automation_panel.gd`: etapy 1–7, zsyp z szansami, Warsztat, komunikaty); cel Konstruktora pod gniazdem (klik = kolejny schemat); `trap_hit` – błysk + wstrząs 1 px przy Wyroku; ekran 09 z 8 kolumnami (kafelek 54×56). Ręczny wyrób `craft_part` – nie w M6. Specyfikacje: `docs/grafika/ekrany/cellar_helpers.md`, `cellar_automation.md`. Zrzuty `tests/scenes/m6_*`.


### Q-040 · od: mechanik → do: projektant perków · 2026-10-24
Potrzeba: perki etapów automatyzacji (M6, D-050) – nowa, ósma gałąź `PerkDef.Branch.AUTOMATION` (= 7 w `.tres`) oraz zmiana `workshop_key`.
Po co: AC M6 (etapy 4–7 odblokowane perkami); test `tests/unit/test_perk_def.gd::test_data_perks_tree_complete` czeka na pełne drzewko 8 × 3 (dziś `pending`).
Kontrakt (pola `PerkDef`, liczby ROBOCZE do decyzji Projektanta):
- `data/perks/<id>.tres`, `branch = 7`, `tier = 1`: `modifiers = {&"automation_repair": {"add": 1.0}}` – etap 4 Mechanik (auto-naprawa).
- `branch = 7`, `tier = 2`: `modifiers = {&"automation_build": {"add": 1.0}}` – etap 6 Konstruktor (auto-budowa wg celu gniazda).
- `branch = 7`, `tier = 3`: `modifiers = {&"automation_queue": {"add": 1.0}}` – etap 7 Kolejka (ofiary same do pasującej pułapki).
- `data/perks/workshop_key.tres` (KEYS T1): `coming_soon = false`, `modifiers = {&"automation_workshop": {"add": 1.0}}` – etap 5 Warsztat (w M8 klucz przejmie odblokowanie bez zmiany perka/systemu).
- Teksty `PERK_<ID>_NAME` / `_DESC` (PL+EN) + `PERK_BRANCH_AUTOMATION` (nagłówek kolumny ekranu 09).
- Opcjonalnie dodatkowe modyfikatory do tych samych perków (ulepszenia pomocników, staty w `STATY.md`): `executioner_action_s` (mult < 1), `confessor_action_s` (mult < 1), `confessor_survival_bonus` (add), `helper_upkeep_mult` (mult < 1), `imbalance_threshold` (add 1).
Symulator: `automation_repair` jest modelowany (`balance_sim.py`), pozostałe flagi – nie (pokażą „nie modelowany”).
Blokuje: nie (kod gotowy; drzewko 7 × 3 przechodzi).
Zamknięte 2026-10-24 (projektant-perkow): `rusted_mechanic` (T1, 8, `automation_repair`), `bone_constructor` (T2, 20, `automation_build`), `chain_queue` (T3, 40, `automation_queue`), `workshop_key` bez `coming_soon`, `automation_workshop` +1; teksty PL/EN + `PERK_BRANCH_AUTOMATION`; `test_data_perks_tree_complete` zielony (8 × 3); opis i symulator: `docs/perki/perki_m6.md`. Ikony 3 × `missing` w manifeście (Grafik, w ramach Q-041).

### Q-009 · od: animator → do: mechanik · 2026-10-23
Potrzeba: sygnał uderzenia Wahadła. Animacje `pendulum_strike` i `pendulum_strike_reduced` mają `hit_frame` 4 (`frame_changed` na klatce 4) → moment śmierci ofiary, hit-stop, shake, plama krwi. Przy krwi ograniczonej gra wybiera `pendulum_strike_reduced`.
Po co: podpięcie animacji pułapek w Wyroku (M2/M9); dziś rozbryzg cząsteczek.
Kontrakt: wpis w `docs/mechaniki/API.md` (np. `Events.trap_hit(nest_id)` wołany z klatki uderzenia); zasoby `assets/anim/pendulum/pendulum.tres`. Wspólny model dla `executioner_execute(_reduced)`. Rozszerzenie o animacje HD: Q-017.
Blokuje: nie.
Zamknięte 2026-10-24 (mechanik, M6): `Events.trap_hit(nest_id)` – emituje logika (`ResolveSystem._kill`) w chwili śmierci ofiary (Wyrok i Próba), tuż przed `victim_died`; wpis w `API.md`. Kierunek: logika → UI (automatyzacja nie może czekać na klatkę animacji). Animacja startuje na `trap_hit`, a hit-stop/shake/plamę UI odpala na swojej `hit_frame`; wynik (Dusze, Krew) jest już naliczony.

### Q-017 · od: kustosz (z rundy HD) → do: mechanik · 2026-10-23
Potrzeba: rozszerzenie Q-009 o animacje HD. Wspólny model: `AnimatedSprite2D.frame_changed` + `frame == hit_frame` woła zdarzenie w logice. Mapa: Wahadło HD `pendulum_strike`/`_reduced` klatka 4; Kat HD `executioner_hd_execute`/`_reduced` klatka 5 (śmierć ofiary, hit-stop, shake, plama `BloodStain`); Spowiednik HD `confessor_hd_spare` klatka 4 (moment ocalenia). Przy „Krew: ograniczona” wariant `_reduced`.
Po co: podpięcie animacji HD w Wyroku i Próbie (M3/M9); dziś placeholdery bez podpięcia.
Kontrakt: wpis w `docs/mechaniki/API.md` (np. `Events.trap_hit(nest_id)` oraz sygnał ocalenia); zasoby `assets/anim/executioner_hd/executioner_hd.tres`, `assets/anim/confessor_hd/confessor_hd.tres`, `assets/anim/pendulum/pendulum.tres`. Pozycje ofiary względem kata: P-022.
Blokuje: nie.
Zamknięte 2026-10-24 (mechanik, M6): to samo `Events.trap_hit(nest_id)` (Kat HD `executioner_hd_execute`); moment ocalenia = istniejący `Events.victim_survived(victim_id, nest_id)` (Spowiednik HD `confessor_hd_spare`). Kat/Spowiednik przy gnieździe: `Events.helper_acted(helper_id, action, nest_id)` (`API.md` → HelperSystem).

### Q-038 · od: mechanik → do: grafik · 2026-10-24
Potrzeba: przepiąć kosmetyczną losowość UI na strumień kosmetyczny `Rng` (P-044): w `scripts/ui/cellar.gd:332-335` (losowanie plamy krwi: `tex`, `rot`, `flip`, `pos`) zamienić `Rng.randi_range(...)` → `Rng.fx_randi_range(...)` (5 wywołań; w razie potrzeby `Rng.fx_randf()`, `Rng.fx_roll(p)`). Poprawić też komentarz w linii 327.
Po co: kosmetyka nie może zużywać zapisywanego strumienia `Rng` (powtarzalność symulacji i stanu z `Save`).
Kontrakt: `Rng.fx_randf() -> float`, `Rng.fx_randi_range(from, to) -> int`, `Rng.fx_roll(p) -> bool` (`API.md` → Rng). Grep `Rng.` w `scripts/ui/`: inne miejsca nie używają `Rng`. Sceny `tests/scenes/m2..m5_shot.gd` wołają tylko `Rng.set_seed` – zostają (set_seed ustawia też seed kosmetyczny, zrzuty pozostaną powtarzalne).
Blokuje: nie.
Zamknięte 2026-10-24 (grafik): `_add_stain` w `scripts/ui/cellar.gd` – 5× `Rng.fx_randi_range`, komentarz poprawiony; zrzuty `m2_kill_shot` (plama widoczna) i `m2_limited_shot` (bez plamy) obejrzane. Przy okazji `tests/scenes/m2_shot.gd`: czeka klatkę na odroczony `LifeSystem.start_new_life` (M5) i dokłada brakujące części Wahadła (start_parts ma 1 sprężynę) – inaczej zrzuty M2 pokazywały pustą Piwnicę.

### Q-036 · od: kustosz → do: grafik · 2026-10-24
Potrzeba: pieczęć Lakowej Koperty (`wax`) w kolorze BLOOD zamiast ALARM (D-045); po zmianie sprite'a Grafik/Reżyser zaktualizuje opis w `docs/STYL_GRAFICZNY.md` l. ok. 120 (plik autora, ALARM -> BLOOD), manifest i system designu.
Po co: ALARM tylko dla zagrożenia (STYL §3), spójność z Czerwoną (D-028).
Kontrakt: `art/src/envelope_wax.json` -> `assets/sprites/envelopes/`, wpis w `art/manifest.json` (placeholder).
Blokuje: nie.
Zamknięte 2026-10-24 (grafik): pieczęć `envelope_wax` BLOOD z wnętrzem SCAB (P-043), PNG 24×16 przegenerowany, notka w manifeście, system designu (Envelope, asset envelope-wax.svg). Linię o Lakowej w `docs/STYL_GRAFICZNY.md` aktualizuje Reżyser.

### Q-037 · od: kustosz → do: mechanik · 2026-10-24
Potrzeba: osobny strumień `Rng` dla kosmetyki (D-046), np. `Rng.cosmetic_*`, niezapisywany w `save.json` i niezależny od strumienia gry; wpis w `docs/mechaniki/API.md`. Potem Grafik podmienia losowanie plam krwi w `scripts/ui/cellar.gd` (i innych miejscach kosmetyki) na ten strumień.
Po co: kosmetyka zużywa dziś zapisywany strumień i zmienia przebieg gry po seedzie.
Kontrakt: metoda(y) w `scripts/autoload/rng.gd` + test, że losowanie kosmetyczne nie zmienia sekwencji gry.
Blokuje: nie.
Zamknięte 2026-10-24 (mechanik): `Rng.fx_randf()`, `Rng.fx_randi_range(from, to)`, `Rng.fx_roll(p)` – osobny `RandomNumberGenerator` z seedem pochodnym w `set_seed`, poza `Save`; test `tests/unit/test_rng_fx.gd`; `API.md`. Podmiana w `cellar.gd` → Q-038 (grafik).

### Q-033 · od: mechanik → do: grafik · 2026-10-24
Potrzeba: ekran 09 „Między życiami” (nakładka) + drobne zmiany w Piwnicy po M5.
Po co: pętla życie → śmierć → perki → życie (AC M5, test autora #2).
Kontrakt (`docs/mechaniki/API.md` → Events M5, LifeSystem, Save, Meta; spec `docs/mechaniki/between_lives.md` → „Potrzeby UI”): pokaż na `Events.life_settled(summary)` (dane też w `LifeSystem.last_settlement`): „THE SAND RAN OUT”, przeżyty czas `seconds`, `minutes × scars_per_minute × scar_mult` → `scars_from_time`, premie `bonuses[i].key` (`tr()`) + `scars`, `min_applied` → `tr("LIFE_SCARS_MIN")`, razem `scars_gained`; pasek YEARS RECLAIMED `years_after` / `years_goal` (+`years_gained`); Ostatnia Szansa i Pokój Ofiary tylko zablokowane (`last_chance_used` zawsze false). Drzewko: 7 kolumn `PerkDef.Branch`, `LifeSystem.perks_in_branch(b)`, stan `LifeSystem.perk_state(id)` (`OWNED` / `AVAILABLE` / `TOO_EXPENSIVE` / `LOCKED` / `COMING_SOON`), koszt `PerkDef.cost_scars`, klik → `LifeSystem.buy_perk(id)`, odświeżenie na `perk_bought` / `scars_changed` / `meta_loaded`; przycisk BEGIN LIFE `Meta.current_life()` → `LifeSystem.start_new_life()` (nakładka znika na `life_started`). Piwnica: (a) podgląd grzechów `VictimSystem.upcoming_sins()` przy kolejce (pusta bez perka), (b) koszt budowy z `TrapSystem.build_cost(id)` zamiast `SchematicDef.sand_cost` – dziś `scripts/ui/cellar.gd:596` (napis „-20 S”) i ekran Budowy, jeśli czyta `sand_cost`. Ikony perków 16×16 ×21 (missing), krew ograniczona. Debug: F10 zeruje postęp (Save), F4 zajęte przez krew.
Blokuje: tak (DoD M5: zrzuty ekranu 09).
Zamknięte 2026-10-24 (grafik): Zrobione – nakładka `scenes/between_lives/between_lives.tscn` + `scripts/ui/between_lives.gd` (instancjonowana w `cellar.gd`, warstwa 30), kafelek `scripts/ui/perk_cell.gd` (5 stanów: tło/ramka/dolna linia, AVAILABLE z pigułką kosztu BLOOD), szczegóły perka po najechaniu, klik → `buy_perk`, BEGIN LIFE → `start_new_life`; Ostatnia Szansa i Pokój Ofiary zablokowane. Piwnica: pasek „ZA DRZWIAMI:” z `upcoming_sins()` (tylko przy `sin_preview_count > 0`), „-n S” po budowie z `TrapSystem.build_cost`. Ekran Budowy już czytał `build_cost`. Spec `docs/grafika/ekrany/between_lives.md`, zrzuty `tests/scenes/m5_*_shot.tscn`. Ikony perków: 20 × `missing` + alias `spare_sand` → `icon_perk_zapas_piasku`.

### Q-032 · od: mechanik → do: projektant-perkow · 2026-10-24
Potrzeba: 21 perków M5 w `data/perks/<id>.tres` (7 gałęzi × 3 tiery, KONCEPT §10, bez „widocznego grzechu” – D-016) + teksty `PERK_<ID>`, `PERK_<ID>_DESC` i nazwy gałęzi `PERK_BRANCH_<GAŁĄŹ>` (PL/EN), opis w `docs/perki/`.
Po co: drzewko na ekranie 09, AC M5, pełny przebieg symulatora (dziś liczy na `tests/fixtures/perks`).
Kontrakt: klasa `PerkDef` (`scripts/resources/perk_def.gd`): `id`, `name_key`, `desc_key`, `branch` (int: 0 HOURGLASS, 1 TRAPS, 2 VICTIMS, 3 HELPERS, 4 ENVELOPES, 5 GAMBLE, 6 KEYS), `tier` 1–3 (kupno tieru n wymaga tieru n-1 w gałęzi), `cost_scars` ≥ 1 (ROBOCZE; życie 1 daje dziś ok. 6–25 Blizn zależnie od długości: `floor(min × 2)` + premie 3/2), `modifiers = Dictionary[StringName, Dictionary]({&"start_sand": {"add": 30.0}})` – tylko staty z `docs/mechaniki/STATY.md` → „Perki a staty” (lista niemodyfikowalnych = błąd harnessu), opcjonalnie `grants_schematics: Array[StringName]` (np. `pendulum_2`), `coming_soon = true` (KEYS I–III, GAMBLE III), `icon` (null do Grafika). Dokładnie jedna para (branch, tier) – test `test_data_perks_tree_complete`. GAMBLE I–II na statach Próby: `trial_help_bonus`, `trial_help_cost_s`, `trial_hinder_cost_blood`, `sin_match_survival`. Wzór pliku: `tests/fixtures/perks/test_sand_1.tres`. Po dodaniu: `python3 tools/harness/harness.py all` (symulator pokaże siłę perków i zastój).
Blokuje: tak (dane M5, ekran 09).
Zamknięte 2026-10-24 (projektant-perkow): 21 plików `data/perks/` (7 × 3, GAMBLE III i KEYS `coming_soon`), teksty `PERK_*` i `PERK_BRANCH_*` PL/EN, opis i symulator w `docs/perki/perki_m5.md`; `test_data_perks_tree_complete` zielony. Ikony puste (Q-033).

### Q-030 · od: mechanik → do: reżyser · 2026-10-24
Potrzeba: wpis autoloadu w `project.godot` po `ConversionSystem`: `EnvelopeSystem="*res://scripts/systems/envelope_system.gd"` (zgoda autora Q5).
Po co: gra używa EnvelopeSystem; `LifeSystem` woła `reset()` przez `/root/EnvelopeSystem` (bez wpisu – pomija). Testy działają z wpisem i bez (`tests/fixtures/m4_cards.gd`).
Blokuje: tak (UI Grafika).
Zamknięte 2026-10-24 (kustosz): Zrobione - `project.godot` ma `EnvelopeSystem` (linia 28), zatwierdzone M4.

### Q-031 · od: grafik → do: mechanik · 2026-10-24
Potrzeba: pozostały czas mnożnika tempa piasku, np. `Hourglass.time_mult_remaining(source: StringName) -> float` (0 = bez limitu/brak) albo `Hourglass.active_time_mults() -> Array[Dictionary]` (`{"source", "mult", "remaining"}`).
Po co: znacznik klątwy „×2” w HUD Piwnicy (M4) – dziś pokazuje tylko mnożnik z `time_mult()`, bez odliczania „×2 · 14 S”. Atrapa: `scripts/ui/cellar.gd` `_update_curse_tag()` z `# TODO(Q-031)`.
Kontrakt: jak wyżej; wpis w `docs/mechaniki/API.md`.
Blokuje: nie.
Zamknięte 2026-10-24 (mechanik): Zrobione w `Hourglass`: `time_mult_remaining(source) -> float` (0 = brak/bez limitu), `time_mult_sources() -> Array[StringName]`, `active_time_mults() -> Array[Dictionary]` (`{"source", "mult", "remaining"}`), `longest_time_mult_remaining() -> float` (najdłuższy wśród mnożników z limitem; 0 = brak), `has_unlimited_time_mult() -> bool`; sygnał `Events.time_mult_changed(mult: float)` (add/remove/wygaśnięcie/`start_life`). Kontrakt w `docs/mechaniki/API.md`, testy `tests/unit/test_hourglass.gd`. **Grafik:** w `scripts/ui/cellar.gd` `_update_curse_tag()` podmienić `# TODO(Q-031)`: widoczność/mnożnik na `Events.time_mult_changed` (lub dalej `time_mult()`), odliczanie co klatkę (np. przy `sand_changed`) z `Hourglass.longest_time_mult_remaining()` → „×2 · 0:14”; gdy wynik 0 albo `has_unlimited_time_mult()` – sam „×2” bez czasu. Uwaga: znacznik pokazuje tylko `time_mult() > 1`, a `longest_…` liczy wszystkie mnożniki z limitem – jeśli trzeba tylko przyspieszeń, filtruj `active_time_mults()` po `mult > 1`.

### Q-029 · od: mechanik → do: grafik · 2026-10-24
Potrzeba: UI Kopert i Kart Losu M4.
Po co: ekran otwierania Koperty, zakładka ENVELOPES, ręka, Kronika (brief M4 §3).
Kontrakt (`docs/mechaniki/API.md` → EnvelopeSystem, Events M4; spec `envelopes.md`): oferta `EnvelopeSystem.available_envelopes()`, cena `price(id)`, blokada `buy_block_reason(id)` → `tr("ENVELOPE_BLOCK_" + r.to_upper())`, **szanse `rarity_chances(id)` zawsze widoczne**; kupno `buy(id)`. Nakładka: `envelope_opened(id, n)` / `envelope_closed(id)`, zakryte `pending_count()`, zapowiedź `is_next_rare()` / `next_rarity()` przed odkryciem, klik → `reveal_next()`, odkrycie `card_drawn(card_id, index)`, `card_lost(card_id)`, przycisk → `close()`. Ręka: `hand_capacity()`, `Run.hand`, `hand_card(slot)`, `hand_changed`, `use_card(slot)` (blokada `use_block_reason(slot)` → `tr("CARD_BLOCK_" + r.to_upper())`), `discard_card(slot)`. Pakt: `pact_changed(n)` (Waga pokazuje 0% z `trial_chance`). Kronika: `Meta.chronicle`, `chronicle_changed`. Do czasu wpisu autoloadu w `project.godot` (Reżyser) węzeł to `/root/EnvelopeSystem` po wpisie. Teksty `ENVELOPE_BLOCK_*`, `CARD_BLOCK_*` już w `strings.csv`.
Blokuje: nie (dla logiki); tak dla DoD M4 (zrzuty).
Zamknięte 2026-10-24 (grafik): nakładka `scenes/envelope/envelope_screen.tscn` (+ `scripts/ui/envelope_screen.gd`): karty zakryte wg `envelope_opened`, klik/ODKRYJ WSZYSTKIE → `reveal_next()`, zapowiedź rzadkiej przed odkryciem (`is_next_rare`/`next_rarity`: migająca ramka rewersu w `FATE_FRAME`, „COŚ RZADKIEGO…”, drganie Koperty), awers 64×96 `FateCardView` (ramki 1–7, holo dla 7 – nowy ShaderMaterial, okno Paktu `PatternRect.HSTRIPES`), pigułka CZAS STOI, `card_lost`, ZABIERZ KARTY → `close()`, szanse `rarity_chances`. Piwnica: zakładka KOPERTY odblokowana (oferty, `price`, `buy` wg `buy_block_reason`, zawsze widoczne szanse, przycisk Kroniki), ręka `HandView` (`hand_capacity`, `hand_changed`, okienko UŻYJ/ODRZUĆ z `use_block_reason`), znacznik Paktu (`pact_changed`), znacznik klątwy tempa (`Hourglass.time_mult()`; odliczanie → Q-031), Kronika `ChroniclePanel` (`Meta.chronicle`, `chronicle_changed`). Spec: `docs/grafika/ekrany/envelope_screen.md`; zrzuty `tests/scenes/m4_*_shot.tscn`.


### Q-028 · od: mechanik → do: projektant-perkow · 2026-10-24
Potrzeba: dane M4 – `data/envelopes/` (`grey`, `red`, `black`; `wax` z `price_type` EVENT, otwierana darmowo, bez gwarancji Legendarnej) i `data/cards/` 14–21 kart (2–3 na każdy z 7 typów), teksty `ENV_*`, `CARD_*` (+ `_DESC`) PL/EN.
Po co: AC M4 i ekran Kopert (Grafik).
Kontrakt: `EnvelopeDef`: `id`, `name_key`, `desc_key`, `price_type` (0 BLOOD, 1 SAND, 2 EVENT), `price` (Krew całkowita / s piasku), `card_count` 1–9, `rarity_weights: Array[float]` – dokładnie 7 wag (rzadkość 1..7), `allowed_types: Array[int]` (puste = wszystkie), `sprite` (null do czasu Grafika). `FateCardDef`: `id`, `name_key`, `desc_key`, `type` (0 TIME, 1 PARTS, 2 SCHEMATIC, 3 VICTIM, 4 CURSE, 5 PACT, 6 KEY), `rarity` 1–7, `timing` (0 INSTANT, 1 HAND, 2 PERMANENT – domyślnie wg typu: SCHEMATIC/KEY → 2, VICTIM/PACT → 1, reszta → 0), `effect` (sub_resource wyłącznie z 7 klas `implemented` w `docs/mechaniki/EFEKTY.md`), `icon` (null). Wzory plików: `tests/fixtures/card_test_curse.tres`, `tests/fixtures/envelope_test_grey.tres`, przykład w `EFEKTY.md`. Obowiązkowo „2× FALL” (CURSE, `SandSpeedMult` mult 2.0, duration 20.0). Każda rzadkość z wagą > 0 w danej Kopercie potrzebuje co najmniej jednej dozwolonej karty (inaczej `UWAGA` harnessu i szansa 0). Uwaga: wszystkie obecne schematy (`pendulum_1`, `trapdoor_1`, `scale_1`) mają `starter = true`, więc karta `UnlockSchematic` na nie jest zawsze redundantna (wypada z puli). Karty Schematu potrzebują nowych `SchematicDef` z `starter = false` w `data/schematics/` (np. poziom 2 istniejących pułapek – Twoja domena).
Blokuje: tak (dane M4).
Zamknięte 2026-10-24 (projektant-perkow): Zrobione: `data/envelopes/` grey (Krew 8, 3 karty), red (Krew 30, 3), black (piasek 180 s, 1), wax (EVENT, 0, 5, bez klątw, bez gwarancji Legendarnej); `data/cards/` 19 kart (TIME 3, PARTS 3, SCHEMATIC 3, VICTIM 3, CURSE 3, PACT 2, KEY 2), w tym `curse_double_fall` (SandSpeedMult 2.0 / 20 s); nowe `data/schematics/pendulum_2`, `trapdoor_2`, `scale_2` (`starter = false`, poziom 2) pod Karty Schematu; klucze `archive`, `workshop` (nazwy z SLOWNIK → Pomieszczenia); teksty `ENV_*`, `CARD_*`, `SCHEM_*_2` PL/EN; każda rzadkość z wagą > 0 ma kartę w każdej Kopercie. Liczby ROBOCZE. Opis zestawu: `docs/perki/karty_m4.md`.

### Q-022 · od: grafik → do: mechanik · 2026-10-23
Potrzeba: (a) `ConversionSystem.required_steps_for(victim: Dictionary) -> int` – liczba kroków nawrócenia dla ofiary, która dopiero może zostać Ocalałym (panel OUTCOMES ekranu 08: „nawrócenie 0 / n”); (b) pauza na czas okna wyboru klasy, np. `ConversionSystem.open_choice(survivor_id)` / `close_choice()` z `push_pause(&"convert")` + sygnały `choice_opened/closed` (KONCEPT: piasek staje przy decyzjach) – albo decyzja, że wybór klasy nie pauzuje.
Po co: ekran Próby i okno wyboru Kat/Spowiednik (M3). Dziś: (a) atrapa w `scripts/ui/trial_screen.gd` powtarza wzór `conversion_steps + VictimDef.convert_extra_steps`; (b) okno nie pauzuje (`scripts/ui/class_choice.gd`). Oba miejsca: `# TODO(Q-022)`.
Kontrakt: jak wyżej; wpis w `docs/mechaniki/API.md`.
Blokuje: nie.
Zamknięte 2026-10-23 (mechanik): Zrobione: (a) `ConversionSystem.required_steps_for(victim: Dictionary) -> int` (`required_steps` używa tej samej funkcji); (b) `ConversionSystem.open_choice(survivor_id) -> bool` (`push_pause(&"convert")`, tylko gdy `is_ready`), `close_choice()`, `is_choice_open()`; `choose_class`, `life_ended` i nowe życie (`ConversionSystem.reset` w `LifeSystem`) zamykają okno; sygnały `Events.class_choice_opened(survivor_id)` / `Events.class_choice_closed`. Kontrakt w `docs/mechaniki/API.md`, testy `tests/unit/test_conversion.gd`. **Grafik:** podmienić `# TODO(Q-022)` – `scripts/ui/trial_screen.gd` (`_required_steps()` → `ConversionSystem.required_steps_for(_victim)`) oraz `scripts/ui/class_choice.gd`/`cellar.gd` (otwarcie okna przez `open_choice`, anulowanie przez `close_choice`; po `choose_class` okno już zamknięte – można chować na `class_choice_closed`).

### Q-020 · od: mechanik → do: grafik · 2026-10-23
Potrzeba: UI M3 według `docs/mechaniki/trap_trial.md` → „Potrzeby UI”: ekran 08 (`ResolveSystem.open_trial`/`trial_*`/`pull_lever`/`close_trial`), klik dźwigni w gnieździe Próby → `open_trial` (`can_pull` zostaje tylko dla Wyroku), tabliczka grzechu z `VictimSystem.sin_def(v).name_key` pod każdą ofiarą, SIN MATCH (`is_sin_match`, `would_sin_match`), dymek (`Events.demon_spoke`), pasek nastroju (`demon_mood_changed`, `DemonShop.mood_key`), panel Ocalałych i wybór klasy (`ConversionSystem.*`), HELPERS `%d/%d` z `ConversionSystem.helper_capacity()` (dziś `cellar.gd:95` ma na sztywno 0).
Po co: AC i zrzuty M3.
Kontrakt: `docs/mechaniki/API.md` (sekcje Events, ResolveSystem, VictimSystem, DemonShop, ConversionSystem).
Blokuje: tak (UI M3).
Zamknięte 2026-10-23 (grafik): ekran 08 `scenes/trial/trial_screen.tscn` (+ `scripts/ui/trial_screen.gd`, `pixel_disc.gd`): szansa tylko z `trial_chance`/`trial_chance_percent`, HELP/HINDER, OUTCOMES, PULL, wynik z `trial_resolved` (0,5 s napięcia, rozbłysk/rozbryzg/wyciemnienie), `close_trial`; bez PLACE A BET. Piwnica: klik/„OSĄDŹ” w gnieździe Próby → `open_trial`; tabliczki grzechu w kolejce i gnieździe (+ SIN MATCH, podgląd `would_sin_match`); dymek literka po literce i pasek nastroju; HELPERS x / `helper_capacity()`; zakładka POMOCNICY (Ocaleni: rozmowa, pasek; pomocnicy); okno wyboru Kat/Spowiednik `scenes/ui/class_choice.tscn` (HD sprite'y z `HelperDef`). Specyfikacje: `docs/grafika/ekrany/trial_screen.md`, `survivors.md`, `cellar_demon.md`. Brakujące API → Q-022.

### Q-021 · od: animator → do: grafik · 2026-10-23
Potrzeba: w systemie designu usunąć pozostałość starego Kata: `components/bundle.js` → `ANIM_GRIDS` (`executionerIdle`, `executionerExecute`, `executionerExecuteReduced`) i `components/index.d.ts` → typ `AnimationName` (te same trzy nazwy). Animator nie zmienia bundla ani typów.
Po co: stary Kat i Spowiednik są już usunięci z sekcji Animacje i grupy Animations (zostają tylko wersje HD); te wpisy wskazują nieistniejące animacje.
Kontrakt: `ANIM_GRIDS` pusty albo usunięty razem z kodem, który go czyta (bundle.js ~l. 299–302), `AnimationName` bez tych nazw.
Blokuje: nie.
Zamknięte 2026-10-23 (grafik): system designu wersja 1792767850-6782 – `ANIM_GRIDS` w `components/bundle.js` pusty (`{}`; kod `Animation`/`AnimationStrip` zostaje, dla nieznanej nazwy zwraca znacznik/nic), `AnimationName` w `index.d.ts` = `string` bez starych nazw; żaden podgląd ani komponent nie używał tych animacji.

### Q-019 · od: mechanik → do: projektant-perkow · 2026-10-23
Potrzeba: schemat Wagi `data/schematics/scale_1.tres` + wiersz `SCHEM_SCALE_1` (PL/EN).
Po co: M3, Waga budowalna od startu (D-015).
Kontrakt: `id = &"scale_1"`, `name_key = "SCHEM_SCALE_1"`, `trap` = `res://data/traps/scale.tres`, `level` 1, `parts = {&"chain": 2, &"wire": 1}`, `sand_cost` 25, `durability_bonus` 0, `yield_mult` 1.0, `starter = true`. `wire.tres` i `start_parts` wire 2 już są.
Blokuje: tak (Waga w grze; testy używają fixture `tests/fixtures/schematic_test_scale.tres`).
Zamknięte 2026-10-23 (projektant-perkow): Zrobione: `data/schematics/scale_1.tres` według kontraktu (starter = true, spójne z `pendulum_1`/`trapdoor_1`; liczby ROBOCZE) + wiersz `SCHEM_SCALE_1` (WAGA I / SCALE I) w `localization/strings.csv`.

### Q-016 · od: kustosz → do: grafik · 2026-10-23
Potrzeba: (a) dopisać `grace` `#9ad37f` i `grace_dark` `#4f8a4c` do `art/palette.json` i `scripts/autoload/pal.gd` (D-008) oraz potwierdzić mapowanie nazw w `docs/SLOWNIK.md`; (b) narysować HD Spowiednika z dużą czarno-czerwoną księgą (D-010) i HD Kata, jako nowe pliki obok `board/` (D-009).
Po co: paleta 13 kolorów musi być w harnessie; animator potem robi animacje HD tych postaci.
Kontrakt: `art/palette.json`, `pal.gd`, wpisy w `art/manifest.json`; światło Spowiednika: G/g w siatkach.
Blokuje: tak (animacje HD Spowiednika i Kata).
Zamknięte 2026-10-23 (grafik): `grace`/`grace_dark` w `art/palette.json` (`extended`) i `pal.gd`, klucz `letters` (G/g); Kat HD `char_executioner_hd.png` i Spowiednik HD `char_confessor_hd.png` (32×48, księga czarno-czerwona, ognik grace), wpisy w manifeście (placeholder); nazwa systemowa `ash-light` potwierdzona.

### Q-012 · od: kustosz → do: grafik · 2026-10-23
Potrzeba: zatwierdzić/zsynchronizować zmianę `art/manifest.json` (wpisy `missing` z M2 w working tree), żeby hook Stop nie blokował.
Po co: manifest jest współdzielony z Animatorem; niezsynchronizowana zmiana blokuje hook.
Kontrakt: `python3 tools/art/ds_sync.py status` czysty.
Blokuje: nie.
Zamknięte 2026-10-23 (grafik): system designu ma już `grace`/`grace-dark` (wartości 13 kolorów zgodne); wpisy `missing` nie wymagają odpowiednika; snapshot zapisany, `ds_sync.py status` czysty.

### Q-006 · od: grafik → do: mechanik · 2026-10-21
Potrzeba: sygnał początku życia `Events.life_started` (po `Run.reset_life()` + `Hourglass.start_life()`).
Po co: Piwnica czyści plamy krwi (`Decals`) i stan widoków na nowe życie; dziś `cellar.gd` sprawdza `Hourglass.last_change_reason == &"start_life"` w `sand_changed`.
Kontrakt: `life_started()` bez parametrów, wpis w `API.md`.
Blokuje: nie (przed M5).
Zrobione: `Events.life_started()` emitowany na końcu `LifeSystem.start_new_life()` (nowy autoload `LifeSystem`) i raz po starcie gry (odroczony); testy `tests/unit/test_life_cycle.gd`, `API.md`.

### Q-005 · od: grafik → do: mechanik · 2026-10-21
Potrzeba: podgląd wydajności schematu przed budową – `ResolveSystem.schematic_yield(schematic_id: StringName) -> Dictionary` (`{"souls": int, "blood": int, "sand": float}`, ta sama reguła co `verdict_yield`, z perkami).
Po co: ekran Budowy (07), wiersz „Wydajność”; `verdict_yield(nest)` działa tylko dla zbudowanej pułapki.
Kontrakt: jak wyżej + wpis w `API.md`. Dziś atrapa `TrapDef.*_yield × yield_mult` w `scripts/ui/build_screen.gd` (`# TODO(Q-005)`).
Blokuje: nie.
Zrobione: `ResolveSystem.schematic_yield(schematic_id) -> Dictionary` (`{souls:int, blood:int, sand:float}`, wspólna reguła `_yield_of` z `verdict_yield`), testy w `tests/unit/test_verdict_and_shop.gd`, `API.md`. Atrapę w `build_screen.gd` (`TODO(Q-005)`) podmienił Reżyser na wywołanie `ResolveSystem.schematic_yield`.

### Q-003 · od: grafik → do: mechanik · 2026-10-21
Potrzeba: sygnały zmiany zasobów w `Events`: `souls_changed(souls: int)`, `blood_changed(blood: int)`, `scars_changed(scars: int)` (albo jeden `resources_changed`).
Po co: liczniki Dusze/Krew/Blizny w HUD piwnicy (`scripts/ui/cellar.gd`, `docs/grafika/ekrany/cellar_hud.md`); dziś odświeżane tylko przy starcie i zmianie stanu HUD (`# TODO(Q-003)`).
Kontrakt: emisja przy każdej zmianie `Run.souls`, `Run.blood`, `Meta.scars`; wpis w `docs/mechaniki/API.md`.
Blokuje: nie (w M1 wartości stoją na 0).
Zrobione: Mechanik, M2 (2026-10-21) – `Events.souls_changed(souls: int)`, `blood_changed(blood: int)`, `scars_changed(scars: int)`, emitowane z setterów `Run.souls`, `Run.blood`, `Meta.scars`; wpis w `docs/mechaniki/API.md`. Grafik: podpiąć liczniki i usunąć `TODO(Q-003)` w `scripts/ui/cellar.gd`. Zrobione (grafik, M2): liczniki na sygnałach, TODO usunięte.
