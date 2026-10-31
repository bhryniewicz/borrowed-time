# Karty Losu, Koperty i Schematy II – zestaw M4

Właściciel: Projektant perków · 2026-10-24 · Kontrakt: Q-028, `docs/mechaniki/envelopes.md`, `EFEKTY.md` · Decyzje: D-022, D-023, D-025, P-005 (zakładane).
**Wszystkie liczby są ROBOCZE** (balans w M5, symulator nie modeluje Kopert).

## Luka
Po M3 Krew nie ma na co iść, a części kończą się po kilku budowach (D-023: Koperty to główne źródło części do M6).

## Koperty (`data/envelopes/`)

| id | Nazwa PL | Cena | Kart | Wagi rzadkości 1–7 | Typy | Udział typów (pełna pula) |
| --- | --- | --- | --- | --- | --- | --- |
| `grey` | SZARA KOPERTA | 8 Krwi | 3 | 50 / 30 / 14 / 6 / 0 / 0 / 0 | TIME, PARTS, VICTIM, CURSE | części 32%, czas 24%, klątwy 24%, ofiary 21% |
| `red` | CZERWONA KOPERTA | 30 Krwi | 3 | 25 / 30 / 22 / 13 / 7 / 3 / 0 | wszystkie poza KEY | części 23%, klątwy 19%, ofiary 17%, czas 17%, schematy 15%, pakty 8% |
| `black` | CZARNA KOPERTA | 180 s piasku | 1 | 0 / 0 / 10 / 20 / 35 / 25 / 10 | TIME, SCHEMATIC, CURSE, PACT, KEY | pakty 28%, klucze 23%, klątwy 18% (w tym −5 min), schematy 17%, czas 16% (w tym +10 min 13%) |
| `wax` | LAKOWA KOPERTA | EVENT (0) | 5 | 0 / 0 / 30 / 30 / 20 / 14 / 6 | TIME, SCHEMATIC, VICTIM, PACT, KEY (bez klątw) | pakty 30%, schematy 25%, ofiary 18%, czas 15%, klucze 13% |

- Udziały liczone wzorem z `envelopes.md` (rzadkość wg wag, w obrębie rzadkości równo); po odkryciu schematu/klucza karta wypada z puli i szanse się renormalizują (UI pokazuje `rarity_chances`).
- Klątwy w Szarej i Czerwonej 19–24% (zasada skilla 15–25%). Szara nie ma klątwy −5 min (waga rzadkości 5 = 0).
- Lakowa bez gwarantowanej Legendarnej (M7), bez części (żadna karta części nie ma rzadkości ≥ 3).
- Każda rzadkość z wagą > 0 ma w każdej Kopercie co najmniej jedną dozwoloną kartę (harness bez UWAG).

## Karty (`data/cards/`, 19)

| id | Nazwa PL | Typ | Rz. | Timing | Efekt | Koperty |
| --- | --- | --- | --- | --- | --- | --- |
| `time_handful` | GARŚĆ PIASKU | TIME | 1 | INSTANT | `AddSand(45)` | grey, red |
| `time_thick_sand` | GĘSTY PIASEK | TIME | 3 | INSTANT | `SandSpeedMult(0.5, 120 s)` ≈ +60 s | grey, red, black, wax |
| `time_stolen` | CUDZY CZAS | TIME | 6 | INSTANT | `AddSand(600)` | red, black, wax |
| `parts_two_chains` | DWA ŁAŃCUCHY | PARTS | 1 | INSTANT | `AddParts(chain, 2)` | grey, red |
| `parts_mattress_springs` | SPRĘŻYNY Z MATERACA | PARTS | 2 | INSTANT | `AddParts(rusty_spring, 2)` | grey, red |
| `parts_wire_coil` | KŁĘBEK DRUTU | PARTS | 2 | INSTANT | `AddParts(wire, 2)` | grey, red |
| `schem_trapdoor_2` | SCHEMAT: ZAPADNIA II | SCHEMATIC | 3 | PERMANENT | `UnlockSchematic(trapdoor_2)` | red, black, wax |
| `schem_pendulum_2` | SCHEMAT: WAHADŁO II | SCHEMATIC | 3 | PERMANENT | `UnlockSchematic(pendulum_2)` | red, black, wax |
| `schem_scale_2` | SCHEMAT: WAGA II | SCHEMATIC | 4 | PERMANENT | `UnlockSchematic(scale_2)` | red, black, wax |
| `victim_wrathful` | GNIEWNY RZEŹNIK | VICTIM | 2 | HAND | `SummonVictim(face, wrath)` – pasuje do Wahadła | grey, red |
| `victim_greedy` | CHCIWY BANKIER | VICTIM | 3 | HAND | `SummonVictim(mask, greed)` – pasuje do Zapadni | grey, red, wax |
| `victim_glutton` | OBŻARTUCH W WORKU | VICTIM | 4 | HAND | `SummonVictim(bag, gluttony)` – pasuje do Wagi | grey, red, wax |
| `curse_cracked_glass` | PĘKNIĘTE SZKŁO | CURSE | 1 | INSTANT | `AddSand(-30)` | grey, red |
| `curse_double_fall` | 2× SPADEK | CURSE | 2 | INSTANT | `SandSpeedMult(2.0, 20 s)` (AC M4) | grey, red |
| `curse_bleeding_glass` | KRWAWIĄCA KLEPSYDRA | CURSE | 5 | INSTANT | `AddSand(-300)`, może zakończyć życie | red, black |
| `pact_blood_oath` | KRWAWA PRZYSIĘGA | PACT | 4 | HAND | `NextTrialForceKill(1)` | red, black, wax |
| `pact_three_verdicts` | TRZY WYROKI | PACT | 5 | HAND | `NextTrialForceKill(3)` | red, black, wax |
| `key_archive` | KLUCZ DO ARCHIWUM | KEY | 6 | PERMANENT | `UnlockKey(archive)` | black, wax |
| `key_workshop` | KLUCZ DO WARSZTATU | KEY | 7 | PERMANENT | `UnlockKey(workshop)` | black, wax |

Rzadkość jest niezależna od typu (brief: ramki z planszy 05 to przykład). Ikony: `assets/sprites/cards/card_icon_<typ>.png`.

## Schematy poziomu II (`data/schematics/`, `starter = false`)

| id | Nazwa PL | Części | Piasek | Trwałość | Łup (`yield_mult`) | Wydajność (round) |
| --- | --- | --- | --- | --- | --- | --- |
| `pendulum_2` | WAHADŁO II | 2 Łańcuch, 2 Sprężyna | 35 s (plansza 07: 0:35) | 5 + 2 = 7 | ×1,25 | 1 Dusza, 5 Krwi (było 4) |
| `trapdoor_2` | ZAPADNIA II | 3 Łańcuch, 1 Drut | 25 s | 4 + 2 = 6 | ×1,35 | 1 Dusza, 4 Krwi (było 3) |
| `scale_2` | WAGA II | 2 Łańcuch, 2 Drut | 35 s | 5 + 2 = 7 | ×1,25 | 1 Dusza, 23 Krwi (było 18) |

`yield_mult` dobrany tak, żeby Dusza zostawała 1 (round(1,5) dałoby 2 Dusze = +40 s piasku z każdej śmierci, za mocne). Poziom II jest droższy w częściach i piasku, ale ma +40% użyć – opłaca się przy pełnej kolejce.

## Odrzucone / odłożone
- „Jedna pułapka się psuje”, „Pakt ×3 Krwi” – brak efektu w katalogu (D-025), czekają na propozycję autora.
- Karty Schematu na poziom I – zawsze redundantne (`starter = true`, D-022).
- Duża paczka części (np. 6 Łańcuchów w Czerwonej) i Rdzawa Koperta za piasek (C06 z `kanaly_czesci.md`) – odłożone do decyzji autora o kanałach części (Q-026).
- Karta Ofiary bez grzechu (`SummonVictim` bez parametrów) – harness ostrzega, a losowa ofiara nie różni się od zwykłej.

## Pytania do autora
- Klucze z kart (`archive`, `workshop`) do M8 tylko zapisują się w `Meta.keys` – opis mówi „na stałe”, ale drzwi jeszcze nic nie robią.
- Czarna: 18% klątwy (−5 min przy cenie 3 min) i 13% +10 min – czy ryzyko ma być wyższe (KONCEPT: „ogromny efekt dodatni albo ujemny”)?
- Wszystkie typy ofiar mają `blood_mult`/`soul_mult` 1,0 – „cenna ofiara” z KONCEPT §8 działa w M4 tylko przez dopasowanie grzechu.
