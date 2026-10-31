---
name: katalog-efektow
description: "Kontrakt między mechaniką a zawartością w „Borrowed Time” – rejestr statów (pola klasy Balance, docs/mechaniki/STATY.md), katalog efektów (podklasy CardEffect, docs/mechaniki/EFEKTY.md), statusy planned/implemented, jak perki używają modifiers, jak karty używają efektów, procedura zamawiania i dodawania. Używaj przy pisaniu danych perków i kart oraz przy dodawaniu statów lub efektów w kodzie."
---

# Katalog efektów i rejestr statów

Perki, Karty Losu i Schematy nie mają własnego kodu. Składają się z klocków, które kod umie wykonać:

| Klocek | Gdzie w kodzie | Lista (kontrakt) | Kto używa |
| --- | --- | --- | --- |
| **Stat** | pole `@export_range` w `scripts/resources/balance.gd` (baza w `data/balance.tres`) | `docs/mechaniki/STATY.md` | perki (`PerkDef.modifiers`), efekty kart typu mnożnik |
| **Efekt** | podklasa `CardEffect` w `scripts/resources/effects/` | `docs/mechaniki/EFEKTY.md` | karty (`FateCardDef.effect`), później Pakty |

## Statusy

- `implemented` – kod i test istnieją; można używać w grze.
- `planned` – zaprojektowane, bez kodu. Zawartość może się na to powołać tylko w szkicu (`docs/perki/`); w `data/` wolno zapisać dopiero, gdy klasa istnieje (inaczej `.tres` się nie wczyta i harness zgłosi błąd).

## Perki – modyfikatory

```
modifiers = {"start_sand": {"add": 30.0}, "sand_rate": {"mult": 0.95}}
```
- Klucz = nazwa pola `Balance`. `add` dodaje przed mnożnikami, `mult` mnoży (1.0 nic nie robi – harness ostrzeże).
- Wartość końcowa: `(baza + Σ add) × Π mult`, przycięta do `@export_range`.
- `PerkDef._validate()` sprawdza, że każdy klucz to istniejące pole `Balance` – nieznany stat = błąd harnessu.

## Karty – efekty

```
[sub_resource type="Resource" id="eff"]
script = ExtResource("add_sand_gd")
amount = 45.0

[resource]
script = ExtResource("fate_card_def_gd")
effect = SubResource("eff")
```
Przykłady z PLAN: `AddSand(amount)`, `AddParts(part, count)`, `UnlockSchematic(schematic)`, `SummonVictim(victim)`, `SandSpeedMult(mult, duration)`, `NextTrialForceKill()`, `UnlockKey(key_id)`.

## Jak sprawdzić, czy coś istnieje

```
python3 tools/harness/harness.py dane
```
Plus `docs/mechaniki/STATY.md` i `EFEKTY.md`.

## Zamawianie (Projektant → Mechanik)

1. Sprawdź, czy da się złożyć z istniejących klocków (np. `SandSpeedMult` zamiast nowej klasy).
2. Jeśli nie – prośba w `docs/KOLEJKA.md` z kontraktem: nazwa pola/klasy, parametry z typami, kiedy działa, przykład `.tres`.
3. Projekt czeka w `docs/perki/` do czasu `implemented` (albo przynajmniej istniejącej klasy).

## Dodawanie (Mechanik)

1. Stat: pole w `Balance` z `@export_range(min, max)`, wartość w `data/balance.tres`, wiersz w `STATY.md`. Efekt: klasa `extends CardEffect` z `apply(run)` + wiersz w `EFEKTY.md` (`planned`).
2. Kod + test GUT (skill `implementacja-godot`).
3. Status → `implemented`; prośba w kolejce → „Zamknięte”.
4. Stat używany przez symulator → sprawdź adapter w `tools/harness/balance_sim.py`; rozjazd zgłoś Reżyserowi (P-008).

## Dobre nazwy

- Staty: `<rzecz>_<miara>` po angielsku: `start_sand`, `sand_rate`, `alarm_threshold`, `start_nests`, `queue_size`, mnożniki z końcówką `_mult`, premie z `_bonus`.
- Klasy efektów: czasownik + rzecz w PascalCase (`AddSand`, `UnlockKey`); plik `add_sand.gd`.
- Sygnały `Events`: `victim_died`, `card_drawn`, `envelope_opened`.
Każda nowa nazwa trafia do `docs/SLOWNIK.md` (przez Kustosza).
