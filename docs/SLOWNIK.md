# Słownik: nazwa w grze ↔ identyfikator w kodzie

Właściciel: Kustosz. Nowe pojęcie najpierw trafia tutaj, potem do kodu i danych. Recenzent sprawdza, czy w kodzie nie ma nazw spoza słownika. Nazwy klas i autoloadów: `docs/PLAN_IMPLEMENTACJI.md` §1.

## Zasoby i waluty

| W grze (PL) | W kodzie | Uwagi |
| --- | --- | --- |
| Klepsydra | `Hourglass` (autoload), `hourglass` | Upływ piasku, pauzy, alarm |
| Piasek | `sand` | Sekundy życia i waluta jednocześnie |
| Dusza / Dusze | `soul` / `souls` | Z zabitej ofiary |
| Krew | `blood` | Z zabitej ofiary, głównie na Koperty |
| Blizny | `scars` | Waluta meta (ROBOCZE, P-002) |
| Lata | `years` | Licznik misji 0/100 (ROBOCZE, P-004) |
| Balans / staty | `Balance` (`data/balance.tres`) | Rejestr statów modyfikowanych perkami |

## Pułapki i ofiary

| W grze (PL) | W kodzie | Uwagi |
| --- | --- | --- |
| Pułapka | `trap`, `TrapDef` | |
| Gniazdo | `nest` | Miejsce na pułapkę (`nest_id`) |
| Wyrok | `VERDICT` (`TrapDef.Kind`) | Zawsze śmierć |
| Próba | `TRIAL` | Szansa przetrwania |
| Ruletka | `ROULETTE` | Hazard |
| Odbicie | `backfire` | Ruletka zabiera piasek gracza |
| Schemat | `schematic`, `SchematicDef` | Przepis na pułapkę, trwały, poziomy 1–3 |
| Część | `part`, `PartDef` | Zużywa się przy budowie, rzadkość 1–5 |
| Trwałość | `durability` | Liczba użyć pułapki |
| Ofiara / Potępiony | `victim`, `VictimDef` | Twarz / maska / worek |
| Kolejka przy drzwiach | `queue` | DOOR QUEUE |
| Grzech | `sin`, `SinDef` | `greed`, `wrath`, `sloth`, `pride`, `envy`, `gluttony`, `lust` |
| Dopasowanie grzechu | `sin_match` | SIN MATCH |
| Ocalały | `survivor` | Ofiara, która przeżyła Próbę |
| Nawrócenie | `conversion` | Pasek do zostania pomocnikiem |
| Pomocnik | `helper`, `HelperDef` | |
| Kat | `EXECUTIONER`, `executioner` | |
| Spowiednik | `CONFESSOR`, `confessor` | |
| Mechanik (pomocnik) | `MECHANIC` | Naprawia pułapki (M6) |
| Nastrój Demona | `demon_mood` | `HUNGRY` ↔ `INTRIGUED` |
| Plama krwi | `stain`, warstwa `Decals` | Zostaje do końca życia |

## Karty, hazard, meta

| W grze (PL) | W kodzie | Uwagi |
| --- | --- | --- |
| Koperta | `envelope`, `EnvelopeDef` | `grey`, `red`, `black`, `wax` (Lakowa) |
| Karta Losu | `fate_card`, `FateCardDef` | Typy: `TIME`, `PARTS`, `SCHEMATIC`, `VICTIM`, `CURSE`, `PACT`, `KEY`; rzadkość 1–7 |
| Efekt karty | `CardEffect` + podklasy | Katalog: `docs/mechaniki/EFEKTY.md` |
| Ręka | `hand` | 3 sloty |
| Kronika | `chronicle` | Rejestr kart, trwały |
| Pakt | `pact` | |
| Klątwa / Przekleństwo | `curse` | |
| Zakład o Próbę | `trial_bet` | |
| Czarna Koperta | `black_envelope` | |
| Ostatnia Szansa | `last_chance` | |
| Gra z Demonem | `demon_game` | |
| Pokój Ofiary | `sacrifice_room` | P-010 |
| Między życiami | `between_lives` | Ekran po śmierci, sklep perków |
| Perk | `perk`, `PerkDef` | Gałęzie: `HOURGLASS`, `TRAPS`, `VICTIMS`, `HELPERS`, `ENVELOPES`, `GAMBLE`, `KEYS`; tier 1–3 |
| Klucz | `key` | Otwiera pomieszczenie |
| Życie | `life` | Jedna rozgrywka do wyczerpania piasku |
| Alarm | `alarm` | Poniżej `alarm_threshold` (30 s) |
| Pauza | `push_pause(reason)` / `pop_pause(reason)` | Stos powodów w `Hourglass` |
| Krew pełna / ograniczona | `Settings.blood_full` | |

## Pomieszczenia

| W grze (PL) | W kodzie |
| --- | --- |
| Piwnica | `cellar` |
| Warsztat | `workshop` |
| Kaplica | `chapel` |
| Sala Prób | `trial_hall` |
| Archiwum | `archive` |
