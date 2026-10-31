# Ekran: Otwieranie Koperty (`envelope_screen`) + zakładka KOPERTY, ręka, Kronika (M4)
Źródło: KONCEPT §8–9, STYL §7 „Koperty i Karty Losu”, §9 (odkrywanie, holo), plansza 05, `docs/mechaniki/envelopes.md`, `API.md` → EnvelopeSystem
Pauza: tak – robi ją `EnvelopeSystem` (`buy`/`open` → `push_pause(&"envelope")`, `close` → `pop_pause`). Ekran tylko reaguje na sygnały.

Pliki: `scenes/envelope/envelope_screen.tscn` + `scripts/ui/envelope_screen.gd`; widżety `scripts/ui/fate_card_view.gd` (`FateCardView`), `hand_view.gd` (`HandView`), `rarity_odds.gd` (`RarityOdds`), `chronicle_panel.gd` (`ChroniclePanel`); wzór `PatternRect.HSTRIPES`. Piwnica (`scripts/ui/cellar.gd`): nowe węzły w istniejących panelach, układ `cellar.tscn` bez zmian.

## Układ nakładki (640×360)
```
+-----------------------------------------------------------------------+
| [koperta ×3]  CZERWONA KOPERTA (Heading)          [CZAS STOI · 18:00] |  Header 8..68
|               ODKRYTE 1 / 3 · KLIKNIJ KARTĘ, BY JĄ ODKRYĆ             |
+-----------------------------------------------------------------------+
|        [karta 64×96] [rewers + błysk] [rewers]   (odstęp 16, środek)  |  Cards 82..206
|            DZIAŁA     COŚ RZADKIEGO…                                  |
+-----------------------------------------------------------------------+
| TYTUŁ · TYP · CZAS DZIAŁANIA / pełny opis / RĘKA PEŁNA: … PRZEPADA    |  Detail 212..262
+------------------+ +----------------+             [ODKRYJ WSZYSTKIE]  |
| SZANSE RZADK.(%) | | RĘKA · 2 / 3   |             [ZABIERZ KARTY]     |  270..352
| 1 2 3 4 5 6 7    | | [k][k][- -]    |                                 |
| 25 30 22 13 7 3 -| |                |                                 |
| opis Koperty     | |                |                                 |
+------------------+ +----------------+
```

## Elementy
| Element | Węzeł | Wygląd | Dane | Akcja |
| --- | --- | --- | --- | --- |
| Koperta | `%Envelope` TextureRect | `EnvelopeDef.sprite` ×3 (72×48); drganie 1 px przy zapowiedzi rzadkiej | `envelope_def(id)` | – |
| Tytuł / postęp | `%Title` (Heading), `%Progress` (SAND) | „ODKRYTE n / m” | `revealed.size()`, `pending_count()` | – |
| Pigułka czasu | `%TimePill` | tło SAND, tekst VOID, `BUILD_TIME_PAUSED` | `Hourglass.sand` | – |
| Karty | `FateCardView` ×n w `%Cards` | rewers `card_back.png`; awers w kodzie (niżej) | `envelope_opened(id, n)`, `card_drawn(id, i)` | klik w zakrytą → `reveal_next()` |
| Zapowiedź rzadkiej | ramka 2 px wokół następnego rewersu, kolor `Pal.FATE_FRAME[next_rarity]`, miga ~4 FPS; napis „COŚ RZADKIEGO…”; drganie Koperty | – | `is_next_rare()`, `next_rarity()` | – |
| Wynik pod kartą | Caption | DZIAŁA (SAND) / NA RĘKĘ / NA ZAWSZE (BONE_SHADE) / PRZEPADA (FLESH_DARK) | `FateCardDef.timing`, `card_lost` | – |
| Szczegóły | `%Detail` | tytuł w kolorze tytułu karty, pełny opis Pixelify SAND, komunikat `card_lost` (BONE_SHADE) | ostatnia odkryta | – |
| Szanse | `RarityOdds` | 7 kolumn: numer, pasek 2 px `FATE_FRAME`, % bez znaku (nagłówek „(%)”), 0 = „-”, <1 = „<1” | `rarity_chances(id)` | – |
| Ręka | `HandView` | jak w Piwnicy | `Run.hand`, `hand_capacity()` | klik → okienko karty |
| ODKRYJ WSZYSTKIE | Button (ASH, tekst BONE) | wyłączony bez zakrytych | – | `reveal_next()` co 0,25 s (reduce_motion – od razu) |
| ZABIERZ KARTY | Button (domyślny) | – | – | `close()` (odkrywa resztę) |

## Awers Karty Losu 64×96 (`FateCardView`)
- Cień #000 2 px (jak Theme), kontur VOID 1 px, ramka rzadkości: 1–5 – 2 px `FATE_FRAME`; 6 – ALARM 2 px + BLOOD 1 px; 7 – BLOOD/BONE/ALARM po 1 px.
- Tło VOID-2 (1–4) / VOID (5–7); 7 – nowy `ShaderMaterial` z `demonic_holo.gdshader` (plik bez zmian; `c_void/c_void2/c_scab` z `Pal`, `node_size` = rozmiar tła, `speed = 0` przy `Settings.reduce_motion`).
- Etykieta „TYP · CZAS DZIAŁANIA” (Silkscreen 8 bez odstępu liter, do 2 wierszy; Klątwa – ALARM), okno ilustracji 32 px (Schemat – kratka GRID, Klątwa – SCAB, Pakt – `HSTRIPES` SCAB/BLOOD, reszta VOID; ramka 1 px w kolorze rzadkości, 7 – ALARM), ikona typu 16×16, tytuł (BONE; Klątwa/5/6 – ALARM), początek opisu (1 wiersz z „…”; pełny opis w panelu szczegółów i okienku karty).
- Odkrycie: obrót w osi X (`scale.x` 1→0→1, 2×0,08 s); `reduce_motion` – od razu.

## Piwnica
- **Zakładka KOPERTY** (odblokowana): wiersz 136×62 na `available_envelopes()` – ikona Koperty 24×16, nazwa, „KARTY: n”, przycisk ceny (Krew: liczba + ikona krwi; piasek: m:ss) wyszarzony wg `buy_block_reason`, w 3. wierszu powód (`ENVELOPE_BLOCK_*`, BONE_SHADE) albo „SZANSE (%)”, pod spodem **zawsze** `RarityOdds`. Na dole przycisk „KRONIKA · n / N”. Lista przebudowuje się przy zmianie Krwi, Kroniki, otwarciu/zamknięciu Koperty i zmianie blokad (piasek vs cena Czarnej).
- **Ręka** (`Scene/Hand`): `HandView` – `hand_capacity()` slotów 44×34; karta = ramka 2 px w kolorze rzadkości + ikona (7 – holo), pusty = przerywana ramka FLESH-DARK. Tytuł `HAND` % [ręka, pojemność]. Klik → okienko (karta 64×96, typ, tytuł, pełny opis, powód blokady `CARD_BLOCK_*`, UŻYJ → `use_card`, ODRZUĆ → `discard_card`, WRÓĆ).
- **Pakt**: znacznik „PAKT ×n” (SCAB, BONE) w prawym górnym rogu panelu RĘKA, gdy `Run.forced_trial_kills > 0` (`pact_changed`).
- **Klątwa tempa**: znacznik (SCAB, ALARM) wyrównany do prawej krawędzi HUD i tempo „2 S/S” w ALARM; pokazywany/chowany na `Events.time_mult_changed(mult)` (mult > 1). Odliczanie „×2 0:14” z `Hourglass.active_time_mults()` (tylko mult > 1, najdłuższy `remaining`); mnożnik bez limitu albo remaining 0 → sam „×2” (Q-031).
- **Kronika**: `ChroniclePanel` (CanvasLayer 15) nad lewą częścią 480 px, bez pauzy; wszystkie karty z `data/cards/` po typie i rzadkości – znane (pasek rzadkości, ikona, nazwa, „TYP · RZADKOŚĆ”), nieznane „???” w przerywanej ramce; licznik „WYLOSOWANE n / N”; odświeżanie na `chronicle_changed`; chowa się przy otwarciu Koperty.

## Stany
zakryte karty / zapowiedź rzadkiej / odkryte (wszystkie timingi) / ręka pełna → `card_lost` / koniec życia (`envelope_closed` – nakładka znika) / `reduce_motion` (bez obrotu, błysku, drgania, holo stoi).

## Krew ograniczona
Nowe elementy nie zawierają krwi rozlanej (kropla na ikonie Paktu to symbol). Nic do wyłączania.

## Zrzuty (regresja)
`tests/scenes/m4_{tab,rare,frames,lost,hand,chronicle}_shot.tscn` (skrypt `tests/scenes/m4_shot.gd`).

## Brakujące API
- brak (Q-031 zamknięte: `time_mult_changed`, `active_time_mults()`).

## M7: Koperta-hazard (Czarna, `EnvelopeDef.gamble`)
- Ekran otwierania: panel HAZARD · 1 LOSOWANIE (124×82 na (348, 270), VOID-2, ramka BLOOD; tworzony w `envelope_screen.gd`): DOBRA x% (BONE) / ZŁA y% (ALARM) z `outcome_chances`, ŚREDNIO ±X S z `expected_sand`; „Z PRZELOS.: ±X S” z `expected_sand_with_redraw` (gdy `redraws_left() > 0`); po odkryciu karty (`envelope_card_pending`) przyciski na całą szerokość: PRZYJMIJ (ASH) i PRZELOSUJ (n) · -m:ss (BLOOD, koszt `redraw_cost()`); wyłączony – na przycisku powód z `redraw_block_reason()` (`ENVELOPE_BLOCK_*`). Przed odkryciem „PRZELOSOWANIA: n”. Wynik pod kartą „DECYZJA” do czasu wyboru; nagłówek „PRZYJMIJ KARTĘ ALBO JĄ PRZELOSUJ”. Przelosowanie: obrót karty na nową, komunikat „Przelosowana: … – przepada bez efektu (zostaje w Kronice)”. ZABIERZ KARTY = przyjęcie (system).
- Zakładka KOPERTY: wiersz Koperty-hazardu 82 px – pod tabelą rzadkości „DOBRA 62% ZŁA 38%” i „ŚREDNIO +31,5 S” (te same liczby co w oknie).
Zrzuty: `m7_black`, `m7_envelopes_tab`.
