# Ekran: Między życiami (`between_lives`)
Źródło: KONCEPT §1, §3, §10 · STYL §8 „09” · plansza `design/styl/plansza/09_screen_between_lives.png` · `docs/mechaniki/between_lives.md` (Q-033) · D-037
Scena: `scenes/between_lives/between_lives.tscn` (CanvasLayer, warstwa 30), skrypt `scripts/ui/between_lives.gd`, kafelek `scripts/ui/perk_cell.gd`. Instancjonuje ją `scripts/ui/cellar.gd` (nowy węzeł, układ Piwnicy bez zmian).
Pauza: brak (życie już się skończyło, piasek stoi).
Pokaz: `Events.life_settled(summary)` (także przy `_ready`, gdy `LifeSystem.is_settled()`). Ukrycie: `Events.life_started`; debug F1 (piasek znów > 0).

## Układ (640×360, plansza /2)

```
+-- Left 170 (VOID-2) --------+-- Right 470 (VOID) -------------------------------------------+
| ŻYCIE n · KONIEC  (Caption) | STAŁE PERKI                                        [scar 28]  |
| PIASEK SIĘ / SKOŃCZYŁ (H16, | [HOURGLASS][TRAPS][VICTIMS][HELPERS][ENVELOPES][GAMBLE][KEYS] |  nagłówki 60×34
|  ALARM)  [klepsydra][demon] | [tier I  ×8 kafelków 54×56, krok 56]                          |  y 40
| +-Summary (VOID, ramka ASH)-| [tier II ×7]                                                  |  y 100
| | Przeżyty czas       7:42 || [tier III ×7]                                                 |  y 160
| | Minuty × 2            15 || +-Detail (VOID-2): ikona, NAZWA · POZIOM II, koszt, opis,     |  y 254
| | premie (tr(key))      +3 || |  stan (KLIKNIJ: KUP / ZA MAŁO BLIZN / NAJPIERW…/ WKRÓTCE)    |
| | Zabici / ocaleni   4 / 2 || +-------------------------------------------------------------+
| | BLIZNY (ALARM)  [s] +30  || +-Pokój Ofiary (VOID, ramka SCAB) – ZABLOKOWANY, Palec/Oko -+  |  y 308
| |        BLIZNY 24 > 54    || +-------------------------------------------------------------+
| LATA ODZYSKANE   (Years)    |
| [pasek BLOOD + BONE-SHADE]  |
| +4 W TYM ŻYCIU    58 / 100  |
| [Ostatnia Szansa – zabl.]   |
| [ROZPOCZNIJ ŻYCIE n] Button |
+-----------------------------+---------------------------------------------------------------+
```
Lata i Ostatnia Szansa przesuwają się w dół, gdy podsumowanie ma więcej wierszy (min. y 170).

## Elementy
| Element | Węzeł | Wariant / kolory | Dane (skąd) | Akcja |
| --- | --- | --- | --- | --- |
| Nagłówek życia | `%LifeCaption` | Caption, FLESH-DARK | `summary.life` | – |
| Tytuł | `%Title` | Heading 16, ALARM (jak plansza) | `BETWEEN_TITLE` | – |
| Wiersze rozliczenia | `%Rows` (VBox w `%Summary`) | Pixelify 11: etykieta SAND, wartość BONE | `seconds`, `Run.stat(scars_per_minute)` × `scar_mult`, `scars_from_time`, `bonuses[i].key/scars`, `min_applied`, `kills`/`saved` | – |
| BLIZNY +n | `ScarsTotal` | Caption ALARM + `board/scar` | `scars_gained`, `scars_before` > `scars_after` | – |
| Pasek Lat | `%Years/Bar` (`YearsBar`) | VOID, ramka ASH; BLOOD do stanu sprzed życia, BONE-SHADE – odzyskane teraz (min 1 px) | `years_before`, `years_after`, `years_goal` | – |
| Ostatnia Szansa | `%LastChance` | VOID, ramka ASH, tekst FLESH-DARK/ASH-LIGHT – zablokowana (D-037) | – (`last_chance_used` – M7) | – |
| BEGIN LIFE n | `%Begin` | Button (BLOOD) | `Meta.current_life()` | `LifeSystem.start_new_life()` |
| Licznik Blizn | `%ScarBox` | VOID-2, ramka ASH-LIGHT | `Meta.scars` (`scars_changed`) | – |
| Nagłówek gałęzi | `Branch0..6` | VOID-2, ramka ASH; ikona istniejąca (`board/hourglass`, `board/pendulum`, `board/victimMask`, `helper_executioner_icon`, `envelope_red`, `board/drum`, `card_icon_key`); `PERK_BRANCH_*` Silkscreen bez odstępu | `PerkDef.Branch` | – |
| Kafelek perka | `PerkCell` | wg stanu (niżej) | `LifeSystem.perks_in_branch(b)`, `perk_state(id)`, `cost_scars`, `name_key` | najechanie → szczegóły; klik → `LifeSystem.buy_perk(id)` (tylko `can_buy_perk`) |
| Szczegóły | `%Detail` | VOID-2, ramka ASH; nazwa BONE, opis SAND (2 linie), stan wg koloru stanu | `name_key`, `desc_key`, `tier`, `cost_scars`, `perk_state` | – |
| Pokój Ofiary | `%Sacrifice` | VOID, ramka SCAB, `board/heart`, nagłówek BLOOD, pigułki ASH (zablokowane) | – (M8) | – |

### Stany kafelka (kolor nie jest jedynym nośnikiem)
| Stan | Tło | Ramka | Nazwa | Dolna linia | Ikona |
| --- | --- | --- | --- | --- | --- |
| OWNED | BLOOD | ALARM | BONE | „POSIADANY” | pełna (placeholder: SCAB + kreski BONE) |
| AVAILABLE | VOID-2 | SAND | BONE | pigułka kosztu BLOOD z konturem VOID + ikona Blizny; kursor ręki | pełna |
| TOO_EXPENSIVE | VOID-2 | FLESH-DARK | SAND | koszt bez pigułki, FLESH-DARK | pełna |
| LOCKED | VOID | ASH | ASH-LIGHT | sam koszt ASH-LIGHT | sylwetka ASH/VOID |
| COMING_SOON | VOID + kreskowanie VOID-2 co 4 px | ASH | ASH-LIGHT | „WKRÓTCE” FLESH-DARK | sylwetka |
Najechany / wybrany: ramka BONE. Nazwa: Silkscreen 8 bez odstępu między znakami (`assets/fonts/silkscreen_tight.tres`), do 3 linii (najdłuższe słowo „REMEMBERED” = 58 px, kafelek 60 px – mieści się w PL i EN).

## Stany ekranu
- po 1. życiu: tier I dostępne / za drogie, tier II–III zablokowane, KEYS + GAMBLE III wkrótce (`m5_first_shot`),
- po zakupie: kafelek OWNED, następny tier dostępny lub za drogi (`m5_bought_shot`),
- późne życie z premiami, pasek Lat 54 > 58 / 100 (`m5_years_shot`),
- krew ograniczona: ekran nie ma plam ani rozprysków – wygląd bez zmian.

## Momenty i juice
- Zakup perka: ramka BONE miga (4 kroki po 0,08 s) + 3 klatki iskier BONE wokół ikony; `Settings.reduce_motion` – tylko mignięcie.

## Piwnica (Q-033)
- Pasek „ZA DRZWIAMI:” nad panelem kolejki (`Scene/UpcomingSins`, x 12..300, y 283): tabliczki grzechów z `VictimSystem.upcoming_sins()`; tylko gdy `Run.stat(&"sin_preview_count") > 0`; za szeroko → 3 litery + tooltip (`m5_sins_shot`).
- Wyskakujące „-n S” po budowie: `TrapSystem.build_cost(schematic_id)`.
- Zakładka KOPERTY: nazwa Koperty szersza niż 100 px → Silkscreen bez odstępu (poprawka „CZERWONA KOPERTA” wychodzącej poza ramkę).

## Brakujące grafiki
- 21 ikon perków `assets/sprites/icons/icon_perk_<id>.png` (manifest `missing`, `spare_sand` → alias `icon_perk_zapas_piasku`). Plik o tej nazwie ładuje się sam; docelowo pole `PerkDef.icon`.

## Brakujące API
- brak (wariant „Ostatnia Szansa · UŻYTA” czeka na M7: `last_settlement.last_chance_used`).


## M6: ósma gałąź AUTOMATY
8 kolumn (ikona `board/cog`): kafelek 54×56 (`PerkCell.set_cell_size`), krok 56, drzewko x 10..456 – szczegóły w `cellar_automation.md` („Ekran 09”). Zrzut: `tests/scenes/m6_between_shot.tscn`.

## M7: Ostatnia Szansa na ekranie 09
Panel `%LastChance` (bez zmian położenia): nieużyta – ramka ASH, podpis FLESH-DARK, „Nieużyta. W alarmie: Blizny tego życia na jeden rzut.” (ASH-LIGHT); użyta (`last_settlement.last_chance_used` + `last_chance`) – ramka ALARM, „OSTATNIA SZANSA · UŻYTA” (ALARM), opis BONE-SHADE: „Przegrana: Blizny tego życia ×0,5 (16 > 8).” / „Wygrana: … ×2 (…)” / „Wygrana: dodatkowy piasek. Blizny ×1 (…)” – liczby `scars_before_last_chance` > `scars_gained`. Zrzut: `m7_between_used`, regresja `m5_years`.
