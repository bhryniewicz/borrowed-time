# Ekrany hazardu M7: Ruletka, Gra z Demonem, Ostatnia Szansa (`scenes/gamble/`)
Źródło: KONCEPT §5 (Ruletka), §9 (hazard, „demon nie oszukuje w liczbach”) · STYL §3, §8 „08”, §9 · plansze 04 (Ruletka), 08 (układ okna i ZAKŁAD), 09 · `docs/mechaniki/gamble.md` („Potrzeby UI”), `API.md` (ResolveSystem M7, GambleMath, GambleSystem) · decyzje D-064…D-072, Q-047, Q-049.
Pauza: tak – robią systemy (`&"gamble"`, D-066): `ResolveSystem.open_roulette`, `GambleSystem.open_demon_game`, `open_last_chance` = `push_pause` + `gamble_opened(kind, ctx)`; `close_roulette()` / `GambleSystem.close()` = rozliczenie piasku + `pop_pause` + `gamble_closed(kind)`. Okna tylko reagują na sygnały i wołają intencje.

## Zasada uczciwości (AC M7)
Przed przyciskiem potwierdzenia zawsze widać: szansę w % (`*_odds().chance` / `outcomes[].chance`), mnożnik (`mult`, już po marży i `floor2`) i kwotę przy bieżącej stawce (`GambleMath.sand_delta(stake, mult)`), średni zwrot (`ev`) i odbicie (`-stawka`, ALARM – D-070). UI nie liczy reguł.

## Pliki
| Plik | Co |
| --- | --- |
| `scripts/ui/gamble_window.gd` (`GambleWindow`) | szkielet okna 640×360 jak ekran 08: scena 462 px (pigułka CZAS STOI, tytuł/wynik, koło `PixelDisc` r=84, postacie, tabela szans 212 px), kolumna 178 px (ZAKŁAD, stawka, podsumowanie, blokada, przycisk), wstrząs, śmierć/uwolnienie ofiary |
| `scripts/ui/gamble_ui.gd` (`GambleUi`) | formaty: `pct` („83%”), `mult` („×1,90”, separator `DECIMAL_SEP`), `sand` („+12,6 S”), `block_text`, `outcome_label`; style przycisków; pigułka czasu; klatki kości |
| `scripts/ui/bet_option.gd` (`BetOption`) | komponent BetOption (D-072): TILE (kafelek, kurs Silkscreen 16) / ROW (wiersz) |
| `scripts/ui/stake_stepper.gd` (`StakeStepper`) | STAWKA – 0:10 + MAX (zakres i krok z `GambleMath.stake_min/max/step`) |
| `scripts/ui/drum_view.gd` (`DrumView`) | czoło Bębna: 6 komór `ui_icon_chamber_*` ×2, wskaźnik u góry, obrót skokowo |
| `scripts/ui/roulette_wheel.gd` (`RouletteWheel`) | Koło Demona liczone piksel po pikselu (r=15, ×3), pola = szanse z tabeli, obrót skokowo |
| `scenes/gamble/roulette_screen.tscn` + `scripts/ui/roulette_screen.gd` | okno Ruletki (Bęben / Trzy Fiolki / Koło) |
| `scenes/gamble/demon_offer.tscn` + `demon_offer.gd` | oferta Gry z Demonem w Piwnicy (warstwa 4, bez pauzy) |
| `scenes/gamble/demon_game_screen.tscn` + `demon_game_screen.gd` | okno Kości Demona k6 |
| `scenes/gamble/last_chance_button.tscn` + `last_chance_button.gd` | przycisk Ostatniej Szansy w Piwnicy (warstwa 4) |
| `scenes/gamble/last_chance_screen.tscn` + `last_chance_screen.gd` | okno Ostatniej Szansy |
Wszystkie nakładki dodaje `cellar.gd` (`GAMBLE_SCENES`); `cellar.tscn` bez zmian.

## Układ okna (wspólny)
```
+-------------------- Stage 462 (VOID-2, ramka VOID 2) --------------------+-- Side 178 (VOID) ------+
| [⧗ CZAS STOI · 06:50]                                              X     | ZAKŁAD                  |
|   ( koło ASH r=84 )            +- tabela 212 (VOID, ramka ASH) -+         | [opcje BetOption]       |
|    RULETKA · BĘBEN / wynik      | WYNIK        SZANSA   PIASEK  |         | [STAWKA - 0:40 + MAX]   |
|    ofiara ×3   gra (bęben/      | ■ PUSTA KOMORA ×1,90 50% +36 S|         | SZANSA WYGRANEJ   50%   |
|                koło/fiolki)     | ■ NABÓJ · ODBICIE    50% -40 S|         | WYGRANA  ×1,90 +36 S    |
|  [CHCIWOŚĆ] [RULETKA]           | ŚREDNI ZWROT ×0,95 ZA 1 S     |         | ODBICIE        -40 S    |
|  opis zadania (Pixelify BONE)   | WYNIKI: Ginie… / Przeżyje…    |         | (powód blokady)         |
|                                 +--------------------------------+         | SZANSE ZAWSZE JAWNE     |
|                                                                          | [STRZELAJ] (DangerButton)|
+--------------------------------------------------------------------------+-------------------------+
```
Tabela (`GambleWindow.table_row`, 220 px): kolumny bez zawijania liczb – wynik (łamany po słowach) | SZANSA 32 | KURS 34 | PIASEK 44; pola Koła z przedrostkiem „POLE ×1”; bez wierszy 0% (3. fiolka – notka `ROULETTE_VIALS_NOTE`); Kość Demona – notka, że Koperta Lakowa jest dodatkiem poza średnim zwrotem (`DEMON_GAME_WAX_EXTRA`). Font: w imporcie Pixelify Sans wyłączone ligatury `liga`/`clig` (glif „ﬁ” psuł „ofiara”). Kolory pól (próbka 6×6, sektory Koła): ŚMIERĆ i PRZEKLEŃSTWO `SCAB` (D-069 – także przy krwi ograniczonej), ODBICIE `ALARM` (D-070), LAKOWA `BLOOD`, wypłaty wg mnożnika: < 1,5 `ASH-LIGHT`, < 3 `SAND`, ≥ 3 `BONE`. Kwota ujemna przy wygranej (×0,95) `SAND`, przegrana `ALARM`.

## Ruletka (`roulette_screen`)
| Element | Dane | Akcja |
| --- | --- | --- |
| Wejście | Piwnica: klik w okno gotowej Ruletki albo przycisk `NEST_ROULETTE_OPEN` („ZAGRAJ”) gdy `can_open_roulette` | `ResolveSystem.open_roulette(nest)` (nie `pull_lever`) |
| Bęben: 3 wiersze `BetOption` ROW | `roulette_options` → `roulette_odds(nest, k)`: „NABOJE: k · 50% · ×1,90”; etykieta ALARM, gdy przegrana > 50% | wybór opcji, `DrumView.set_bullets(k)` |
| Fiolki: tabela 3 wierszy | `vials_survive_chance(t, i)` (od startu) + `roulette_odds(nest, i).mult` w punktach wypłaty; 3. fiolka „ŚMIERĆ” | – |
| Koło: tabela pól | `roulette_odds(nest, 0).outcomes` | – |
| Stawka / podsumowanie / blokada | `StakeStepper`, `roulette_odds`, `roulette_block_reason` | – |
| Potwierdzenie | STRZELAJ / PODAJ FIOLKĘ / ZAKRĘĆ KOŁEM | `roulette_spin(option, stake)` |
| Seria Fiolek | PIJ DO n. · x% ×m (DangerButton; `vials_next_chance` / `vials_next_mult` – szansa do następnego punktu wypłaty) / WYPŁAĆ +X S | `roulette_drink()` / `roulette_cash_out()` |
| Wynik | `ResolveSystem.roulette` (`done, won, paid_mult, outcome, victim`) po animacji i 0,5 s napięcia: „WOLNY +36 S” BONE / „ZGINĄŁ -40 S” / „ODBICIE -30 S” ALARM; opis w kolumnie; ostrzeżenie `GAMBLE_RESULT_FATAL`, gdy przegrana zabierze cały piasek | ZAMKNIJ I ROZLICZ = `close_roulette()` |
Animacje: Bęben i Koło obracają się skokowo o całe komory/pola (2 obroty + dojazd, zwalnia), Fiolka: wypita = sylwetka VOID-2/ASH-LIGHT, trucizna = SCAB/VOID. Śmierć: krew pełna – rozbryzg kwadratów BLOOD + wstrząs 2 px; ograniczona – sylwetka VOID. Odbicie: wstrząs 3 px sceny. Ofiara wolna: dwa rozbłyski BONE i znika. `reduce_motion`: bez obrotu, bez wstrząsu, wynik od razu.

## Gra z Demonem
- Oferta (`demon_offer`): pasek 248×34 pod dymkiem demona (VOID-2, ramka BLOOD, cień `#000`), kość k6, „DEMON: GRA W KOŚCI”, licznik `offer_left` (piasek leci!), „SZANSA 50% · DO ×1,80” z `demon_game_odds`, ZAGRAJ (`open_demon_game`) / ODRZUĆ (`decline_demon_game`). Znika na `demon_game_expired` i przy oknie samego GambleSystem. Bramka `demon_offer_block_reason()`: przy innym oknie decyzji oferta wisi z licznikiem (stoi, bo piasek stoi), ZAGRAJ wyszarzone, w miejscu tytułu powód („NAJPIERW DOKOŃCZ DECYZJĘ”, `window_open`); nad oknem Ruletki/Próby pasek przechodzi na warstwę 12 w lewy dolny róg sceny (14, 318), pod innymi oknami zostaje przykryty. Zrzut `m7_offer_blocked`.
- Okno (`demon_game_screen`): demon ×3 + kość ×4 na kole; tabela z kolumną ścian K6 (ściany przypisane kolejno: szansa × 6 – tylko obraz), stawka, podsumowanie, RZUĆ KOŚCIĄ → `play_demon_game(stake)`; kość „turla się” 8 klatek po 0,08 s i staje na ścianie wyniku; wynik WYGRANA / ODBICIE / PRZEKLEŃSTWO (nazwa karty z `result.curse_card`) / LAKOWA; ZAMKNIJ I ROZLICZ = `GambleSystem.close()`.

## Ostatnia Szansa
- Przycisk (`last_chance_button`): 146×30 na podłodze Piwnicy przy prawej kolumnie (330, 252) – u góry obok HUD stoi panel AUTOMATYZACJA. DangerButton z pulsem ALARM/BLOOD co 0,25 s (`reduce_motion` – bez pulsu), „OSTATNIA SZANSA / 30% · STAWKA 14 BLIZN”. Widoczny = `GambleSystem.last_chance_block_reason() == &""` (alarm, raz na życie, brak okna decyzji); odświeżany na `last_chance_available` (system przelicza go przy każdym oknie), alarm, życie.
- Okno: klepsydra alarmowa ×4; kafelki NAGRODA (`BetOption` TILE): BLIZNY ×2,00 → 28 / PIASEK 5:00; tabela TERAZ / WYGRANA (obie nagrody) / PRZEGRANA (ALARM) z `last_chance_odds()`, średnio ×0,95 Blizn; WSZYSTKO ALBO NIC → `play_last_chance(reward)`; wynik „WYGRANA · 28 BLIZN” / „PRZEGRANA · 7 BLIZN” (wstrząs 3 px).

## Juice odbicia w Piwnicy (`cellar.gd`, `Events.backfire`)
Przy rozliczeniu przegranej (zamknięcie okna): plakietka „-40 S” Silkscreen 16 ALARM na VOID z ramką ALARM pod czasem w HUD, unosi się 12 px przez 0,6 s; klepsydra HUD i ramka mrugają ALARM 3× (co 0,125 s); wstrząs 3 px sceny i prawego panelu. `reduce_motion`: bez wstrząsu i ruchu napisu, klepsydra ALARM przytrzymana 0,6 s. Wygrane rozliczane przy zamknięciu: zwykłe „+X S” (BONE) – powody `roulette`, `trial_bet`, `demon_game`, `last_chance`.

## Stany
przed rzutem (szanse + wypłata) / w trakcie (napięcie, przyciski zablokowane, X nieaktywne) / seria Fiolek / wynik (wygrana, odbicie, śmierć) / blokada (`GAMBLE_BLOCK_*`) / krew ograniczona / reduce_motion.

## Zrzuty (`tests/scenes/m7_*_shot.tscn`, `m7_shot.gd`)
`drum`, `drum_win`, `drum_died`, `drum_died_limited`, `vials`, `vials_mid`, `wheel`, `wheel_win`, `wheel_backfire`, `trial_bet`, `trial_bet_placed`, `trial_bet_won`, `black`, `envelopes_tab`, `demon_offer`, `demon_game`, `demon_curse`, `last_chance_button`, `last_chance`, `last_chance_lost`, `between_used`, `backfire`. Wynik rzutu wymuszony doborem ziarna `Rng` (ten sam rzut co w grze).

## Brakujące API
- (brak) – Q-053 zamknięte: przycisk serii Fiolek „PIJ DO n. · 50% ×2,85” czyta `ResolveSystem.vials_next_chance(nest)` (szansa przeżycia wszystkich fiolek do następnego punktu wypłaty) i `vials_next_mult(nest)`.
