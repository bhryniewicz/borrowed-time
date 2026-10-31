# Koperty i Karty Losu (`envelopes`)
Status: zaimplementowana (logika M4; UI po stronie Grafika, dane po stronie Projektanta)
Zakłada: P-005 (rzadkość 1–7 i holo), decyzje autora z 2026-10-24 do briefu M4 (Q1–Q10)
Źródło: KONCEPT §8, §9 (uczciwość) · PLAN §1 (`EnvelopeDef`, `FateCardDef`, `CardEffect`, `EnvelopeSystem`), M4 (AC: rozkład rzadkości wg wag; „2× FALL” ×2 na 20 s; Karta Schematu na stałe)

## Decyzja gracza
Gracz wybiera, czy wydać Krew (albo dużo piasku) na Kopertę teraz, bo karty mogą dać czas, części, schemat lub cenną ofiarę – ale mogą też przeklinać; potem wybiera, kiedy użyć kart z ręki.

## Jak działa (dla gracza)
Demon sprzedaje zapieczętowane Koperty: Szara i Czerwona za Krew, Czarna za piasek. Kupiona Koperta otwiera się od razu, a klepsydra stoi. Karty odkrywasz po kolei; jeśli następna jest rzadka, widać zapowiedź. Karty natychmiastowe (czas, części, klątwy) działają od razu, schematy i klucze zostają na zawsze, a ofiary i pakty trafiają na rękę (3 sloty) – używasz ich, kiedy chcesz. Gdy ręka jest pełna, nowa karta na rękę przepada. Każda wylosowana karta trafia do Kroniki. Szanse rzadkości każdej Koperty są zawsze widoczne.

## Reguły (dla kodu)
1. `EnvelopeSystem.buy(id)`: blokady w kolejności `unknown`, `life_over`, `open`, `empty` (pusta pula), `event_only`, `no_blood` (`Run.blood < cena`), `no_sand` (`sand <= cena` – zakup nie kończy życia, jak HELP). Krew: `Run.blood -= cena`; piasek: `Hourglass.spend_sand(cena, &"envelope")`. Potem otwarcie (reguła 3).
2. Cena = `EnvelopeDef.price × Run.stat(&"envelope_cost_mult")`; dla Krwi zaokrąglona w górę do całych; EVENT = 0.
3. `open(id)` (darmowe, dla zdarzeń / Lakowej i po `buy`): losuje od razu `card_count` kart (reguła 5), `Hourglass.push_pause(&"envelope")`, `envelope_opened(id, n)`. Jedna Koperta naraz.
4. Pula Koperty = karty z `data/cards/` dozwolone przez `allowed_types` (puste = wszystkie) i (Q-051) przez `FateCardDef.envelopes` (puste = każda Koperta; niepuste = tylko wymienione id Kopert – `EnvelopeDef.allows` → `FateCardDef.fits_envelope`), z efektem, bez kart, których efekt `is_redundant()` (posiadany schemat/klucz).
5. Losowanie karty: rzadkość `Rng.pick_weighted(rarity_chances)`, potem karta równo spośród kart tej rzadkości w puli (`Rng.randi_range`). Ze zwracaniem, ale karta PERMANENT po wylosowaniu wypada z puli do końca tej Koperty.
6. `rarity_chances(id)` = wagi `rarity_weights`, z wagą 0 dla rzadkości bez żadnej karty w puli, znormalizowane do sumy 1. To jest liczba w UI i ta sama, z której losujemy (uczciwy hazard).
7. `reveal_next()`: zdejmuje pierwszą zakrytą kartę → `Meta.record_card` (Kronika, bez powtórzeń) → `card_drawn(id, index)` → rozpatrzenie: INSTANT i PERMANENT = `effect.apply(Run, &"card:<id>")`; HAND = na koniec `Run.hand`, jeśli `hand.size() < hand_size`, inaczej `card_lost(id)` (karta przepada, zostaje w Kronice).
8. `close()`: odkrywa resztę zakrytych kart (reguła 7), `pop_pause(&"envelope")`, `envelope_closed(id)`.
9. `use_card(slot)`: blokady `empty_slot`, `life_over`, potem `effect.block_reason()` (np. `queue_full`). `apply` = false → karta zostaje na ręce. Sukces → usunięta, `card_used`, `hand_changed`. `discard_card(slot)` usuwa bez efektu (`card_discarded`). Karty z ręki można używać/odrzucać także przy otwartej Kopercie.
10. Koniec życia (`life_ended`, np. klątwa `AddSand` ujemna) zamyka Kopertę: zakryte karty przepadają, pauza zdjęta.
11. Nowe życie: `LifeSystem.start_new_life()` woła `EnvelopeSystem.reset()` (zamyka bez odkrywania, zdejmuje wszystkie pauzy `&"envelope"`); `Run.reset_life()` czyści rękę i Pakty. `Meta.schematics/keys/chronicle` zostają (w pamięci procesu; plik w M5 przez `Meta.to_dict/from_dict`).
12. Klątwa czasu (`SandSpeedMult`) liczy czas gry bez pauz – w otwartej Kopercie nie biegnie. Ta sama karta drugi raz odnawia czas (źródło `&"card:<id>"`), różne karty się mnożą (do `time_mult_max`).
13. Pakt (`NextTrialForceKill`): `Run.forced_trial_kills > 0` → `ResolveSystem.trial_chance()` = 0 (poza `trial_chance_min`; UI pokazuje 0%), HELP zablokowany, rzut kończy się śmiercią, licznik −1 (`pact_changed`).

## Stany
`CLOSED → (buy/open) → OPEN[pending > 0] → (reveal_next…) → OPEN[pending = 0] → (close) → CLOSED`; z każdego OPEN: `life_ended` / `reset()` → CLOSED (zakryte przepadają).

## Wzory
- cena = `price × envelope_cost_mult` (Krew: `ceil`)
- P(rzadkość r) = `w_r · [pula ma kartę r] / Σ w_i · [pula ma kartę i]`
- P(karta c) = P(rzadkość c.rarity) / liczba kart tej rzadkości w puli
- zapowiedź rzadkiej: `next_rarity() >= card_rare_threshold`

## Parametry
| Parametr | Wartość | Gdzie | Perki? |
| --- | --- | --- | --- |
| hand_size | 3 | Balance | tak |
| envelope_cost_mult | 1.0 | Balance | tak |
| card_rare_threshold | 4 | Balance | nie |
| price, price_type, card_count, rarity_weights[7], allowed_types | ROBOCZE | EnvelopeDef (`data/envelopes/`) | nie (cena przez `envelope_cost_mult`) |
| envelopes (wyłączność karty, Q-051) | [] = każda Koperta | FateCardDef (`data/cards/`) | nie |
| rarity, type, timing, parametry efektu (np. 2× / 20 s) | ROBOCZE | FateCardDef + CardEffect (`data/cards/`) | nie |

## Zdarzenia i sygnały
Patrz `API.md` → Events (M4): `envelope_opened`, `envelope_closed`, `card_drawn`, `card_lost`, `card_used`, `card_discarded`, `hand_changed`, `chronicle_changed`, `schematic_unlocked`, `key_unlocked`, `pact_changed`.

## Interakcje
Klepsydra (pauza `&"envelope"`, `add_sand`, `spend_sand`, `add_time_mult`), Krew (`Run.blood`), TrapSystem (`Meta.schematics` → `available_schematics`), VictimSystem (kolejka – Karta Ofiary), ResolveSystem (Pakt), Meta (Kronika, klucze). Automatyzacja (M7+) woła te same metody. Krew ograniczona – po stronie UI kart.

## Przypadki brzegowe
- Pusta pula (brak kart / wszystkie redundantne) → `empty`, kupno zablokowane.
- Klątwa `AddSand` ujemna zabija w trakcie odkrywania → reguła 10.
- Pełna ręka → reguła 7 (bez zwrotu ceny, Q7).
- Karta Ofiary przy pełnej kolejce → `queue_full`, karta zostaje.
- Schemat startowy w karcie → zawsze redundantny (harness: `UWAGA`).
- Rzadkość z wagą > 0 bez karty w `data/cards/` → harness `UWAGA` przy `EnvelopeDef`, szansa 0 w UI.
- Koperta EVENT z ceną > 0 → `UWAGA`, cena ignorowana.

## Potrzeby UI (dla Grafika)
Lista ofert z ceną i blokadą, tabela szans rzadkości z `rarity_chances()` (zawsze widoczna), nakładka otwierania (zakryte karty, zapowiedź rzadkiej przed odkryciem, odkrycie po kliknięciu, zamknięcie), ręka `hand_capacity()` slotów (puste = przerywana ramka), komunikat `card_lost`, wskaźnik Paktu (`pact_changed`), Kronika (`Meta.chronicle`). Karta 64×96, ramka `Pal.FATE_FRAME[rarity]`, holo dla 7.

## Testy
- [x] 10 000 losowań, wagi [50,25,12,6,4,2,1] → każda rzadkość ±1% (`test_envelope_rarity.gd`, AC1)
- [x] pusta rzadkość → szansa 0, renormalizacja; równe szanse w obrębie rzadkości; `allowed_types`; determinizm
- [x] Q-051 `FateCardDef.envelopes`: karta wyłączna tylko w puli wymienionej Koperty, nadal z `allowed_types`; `rarity_chances` / `card_chances` / `outcome_chances` bez kart cudzych Kopert; `_validate` – UWAGA dla nieznanego id i dubla (`test_card_envelopes.gd`)
- [x] Lakowa – fallback gwarancji na najwyższą dostępną rzadkość, pula z kart fixture niezależna od `data/cards/` (Q-050, `test_black_envelope.gd`)
- [x] „2× FALL”: `effective_rate` = 2× przez 20 s czasu gry, potem 1×, spadek 40 s; pauza nie zjada czasu (`test_effect_sand_speed_mult.gd`, AC2)
- [x] Karta Schematu → `Meta.schematics`, dostępny w Budowie, przeżywa `start_new_life` (`test_effect_unlock_schematic.gd`, AC3)
- [x] kupno Krew/piasek/EVENT, cena × mnożnik, pauza, kolejność, Kronika, zapowiedź, ręka, przepadanie, użycie, odrzucenie, koniec życia, reset (`test_envelope_flow.gd`)
- [x] po teście na każdy efekt (`test_effect_*.gd`), `Meta` (`test_meta_chronicle.gd`), walidacja (`test_envelope_defs.gd`)

## Otwarte pytania
- Bonus za komplet Kroniki (KONCEPT §8) – poza M4, najwcześniej M5.
- Efekty „jedna pułapka się psuje” i „Pakt ×3 Krwi” – poza katalogiem (Q4), do ewentualnej propozycji.
- Gwarantowana Legendarna w Lakowej – zrobione w M7 (`EnvelopeDef.guaranteed_rarity`, `gamble.md` reguła 18). Czarna Koperta jako hazard (cena × `start_sand`, PRZYJMIJ / PRZELOSUJ, pauza `&"gamble"`) – `gamble.md` reguły 15–17 (przelosowanie płatne: reguła 16a, `redraw_cost`). M7: wydatki Krwi przez `Run.spend_blood`.
