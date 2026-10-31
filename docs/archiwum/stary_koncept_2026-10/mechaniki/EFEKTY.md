# Katalog efektów (podklasy `CardEffect`)

Właściciel: Mechanik. Karty Losu (i inne zawartości z efektami) składają się wyłącznie z efektów z tej tabeli. Każdy efekt = klasa w `scripts/resources/effects/<snake>.gd`, `extends CardEffect`, metoda `apply(run)`, test w `tests/unit/test_effect_<snake>.gd`. Status `implemented` dopiero z kodem i testem.

| Klasa | Parametry | Opis | Kamień | Status |
| --- | --- | --- | --- | --- |
| AddSand | amount: float (−3600…3600) | natychmiast dodaje/zabiera piasek (`Hourglass.add_sand`); ujemny może zakończyć życie; 0 = błąd | M4 | implemented (`test_effect_add_sand.gd`) |
| AddParts | part: PartDef, count: int (1–20) | daje części od razu (`Run.add_parts`) | M4 | implemented (`test_effect_add_parts.gd`) |
| UnlockSchematic | schematic: SchematicDef | odblokowuje schemat na stałe (`Meta.unlock_schematic`); redundantny, gdy `starter` lub już odkryty (wypada z puli) | M4 | implemented (`test_effect_unlock_schematic.gd`) |
| SummonVictim | victim: VictimDef (null = losowy), sin: SinDef (null = losowy) | dokłada ofiarę na koniec kolejki; blokada `queue_full` | M4 | implemented (`test_effect_summon_victim.gd`) |
| SandSpeedMult | mult: float (0–10), duration: float (s, 0 = do końca życia) | tempo piasku ×mult przez duration s czasu gry bez pauz (`Hourglass.add_time_mult(&"card:<id>", …)`); ta sama karta odnawia, nie kumuluje | M4 | implemented (`test_effect_sand_speed_mult.gd`) |
| NextTrialForceKill | count: int (1–10) = 1 | następne count Prób kończy się śmiercią: `trial_chance` = 0, HELP zablokowany (`Run.forced_trial_kills`, `pact_changed`) | M4 | implemented (`test_effect_next_trial_force_kill.gd`) |
| UnlockKey | key_id: StringName | zapisuje klucz na stałe (`Meta.add_key`); `key_id` ∈ `Rooms.ROOMS` (`workshop`, `chapel`, `trial_room`, `archive`; `_validate`), działanie: `rooms.md`; redundantny, gdy posiadany | M4/M8 | implemented (`test_effect_unlock_key.gd`) |
| AddSandScaled | ratio: float (−5…5) | jak `AddSand`, ale kwota = `ratio × Run.stat(&"start_sand")` (skala długości życia – Czarna Koperta, D-068); ujemny może zabić; 0 = błąd | M7 | implemented (`test_effect_add_sand_scaled.gd`) |

Bazowa `CardEffect` (`scripts/resources/effects/card_effect.gd`): `apply(run: Node, source: StringName) -> bool` (true = zadziałał; z ręki karta znika tylko przy true), `can_apply() -> bool`, `block_reason() -> StringName` (`&""` = OK; tekst `tr("CARD_BLOCK_" + reason.to_upper())`), `is_redundant() -> bool`, `sand_value() -> float` (M7: zmiana piasku, jaką da efekt – `EnvelopeSystem.expected_sand`; `AddSand` = amount, `AddSandScaled` = kwota, reszta 0), `_validate()`. M7: `NextTrialForceKill.block_reason()` = `bet_placed`, gdy stoi Zakład o Próbę (Pakt zrobiłby pewniak). Efekty nie trzymają stanu (zasób jest współdzielony).

Wyłączność karty (Q-051, M7): `FateCardDef.envelopes: Array[StringName]` – puste = karta trafia do każdej Koperty, której `allowed_types` dopuszcza jej typ; niepuste = tylko do wymienionych Kopert (np. `envelopes = Array[StringName]([&"black"])`), nadal z warunkiem `allowed_types`. Szanse w UI liczą się z tej samej puli. Harness: UWAGA dla id spoza `data/envelopes/`.

Przykład karty w `.tres` (Projektant):

```
[gd_resource type="Resource" script_class="FateCardDef" load_steps=3 format=3]
[ext_resource type="Script" path="res://scripts/resources/fate_card_def.gd" id="1_card"]
[ext_resource type="Script" path="res://scripts/resources/effects/sand_speed_mult.gd" id="2_eff"]
[sub_resource type="Resource" id="eff"]
script = ExtResource("2_eff")
mult = 2.0
duration = 20.0
[resource]
script = ExtResource("1_card")
id = &"curse_double_fall"
name_key = "CARD_CURSE_DOUBLE_FALL"
desc_key = "CARD_CURSE_DOUBLE_FALL_DESC"
type = 4
rarity = 5
timing = 0
effect = SubResource("eff")
```
(`type`: 0 TIME, 1 PARTS, 2 SCHEMATIC, 3 VICTIM, 4 CURSE, 5 PACT, 6 KEY; `timing`: 0 INSTANT, 1 HAND, 2 PERMANENT.)

Planned (poza M4, Q4): „zepsuj pułapkę” (Przekleństwo), mnożnik Krwi Paktu – brak klas, nie używać w `data/`.

Lista z PLAN §1. Perki nie używają efektów: mają `modifiers` (pola `Balance` → add/mult) – patrz `STATY.md`.
