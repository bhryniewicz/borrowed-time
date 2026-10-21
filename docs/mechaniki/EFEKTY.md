# Katalog efektów (podklasy `CardEffect`)

Właściciel: Mechanik. Karty Losu (i inne zawartości z efektami) składają się wyłącznie z efektów z tej tabeli. Każdy efekt = klasa w `scripts/resources/effects/<snake>.gd`, `extends CardEffect`, metoda `apply(run)`, test w `tests/unit/test_effect_<snake>.gd`. Status `implemented` dopiero z kodem i testem.

| Klasa | Parametry | Opis | Kamień | Status |
| --- | --- | --- | --- | --- |
| AddSand | amount: float | natychmiast dodaje/zabiera piasek | M4 | planned |
| AddParts | part: PartDef, count: int | daje części od razu | M4 | planned |
| UnlockSchematic | schematic: SchematicDef | odblokowuje schemat na stałe (Meta) | M4 | planned |
| SummonVictim | victim: VictimDef | dokłada ofiarę do kolejki | M4 | planned |
| SandSpeedMult | mult: float, duration: float | klątwa: tempo piasku ×mult na czas | M4 | planned |
| NextTrialForceKill | – | następna Próba kończy się śmiercią | M4 | planned |
| UnlockKey | key_id: StringName | odblokowuje klucz | M4/M8 | planned |

Lista z PLAN §1. Perki nie używają efektów: mają `modifiers` (pola `Balance` → add/mult) – patrz `STATY.md`.
