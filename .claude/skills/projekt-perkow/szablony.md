# Szablony danych – zawartość ulepszeń

Pola klas ustala Mechanik (`docs/kamienie_milowe/00_przeglad.md` §3.4, pełne w kamieniu, który wprowadza klasę; `docs/perki/00` §6, `02` §4.1, `mechaniki/10` §5). **Przed zapisem sprawdź aktualną klasę w `scripts/resources/`** – ten plik to ściąga, nie kontrakt. Efekty: słowniki z typami z `data/effects_catalog.json` (`add`, `mult`, `flag`, `grant_on_life_start`, `instant`, `timed`, `charges`, `once_per_life`, `trigger`, `delayed`, `set`). Id po angielsku, `snake_case`. Liczby nieustalone → `# ROBOCZE` w `design_note`/`note`.

## Klasy i foldery

| Klasa | Folder | Kluczowe pola | Kamień |
| --- | --- | --- | --- |
| `PerkDef` | `data/perks/` | `id`, `branch` (hourglass/machines/draftsman/victims/helpers/gamble/junction/pact/capstone), `tier` (1–4; 0 dla zbiegu/Paktu/szczytu), `name_key`, `desc_key`, `base_cost`, `requires[]`, `requires_any`, `effects[]`, `price_effects[]` (tylko Pakty), `icon`, `tree_pos`, `status`, `design_note` | M3 |
| `MachineNodeDef` | `data/upgrade_nodes/` | `id`, `branch` (drive/spring/hook/floor), `lane` (0–2, −1 keystone), `ring` (k), `kind` (cog/notable/keystone), `rank` 1–5, `name_key`, `stat`, `op` (add/mult/pct), `value`, `cost_sand_s`, `neighbors[]`, `icon`, `status` (placeholder/draft/ready) | M10 |
| `FateCardDef` | `data/fate_cards/` | `id`, `name_key`, `kind` (11 rodzajów), `rarity` 1–7, `timing` (instant/hand/life), `effects[]`, `duration_s` / `charges`, `pool_tags[]` (grey/red/ash/black/fine_print), `is_bad`, `clause_ok`, `clause_effects[]`, `max_per_life`, `fallback_card`, `art` | M8 |
| `EnvelopeDef` | `data/envelopes/` | `id` (grey/red/ash/black/fine_print), `source`, `price` {blood, souls, sand}, `price_growth`, `price_round`, `card_count`, `pick` (all/one_of/blind/all_or_nothing), `rarity_weights`, `bad_chance`, `max_bad`, `pool_tags[]`, `clause_chance`, `seal_table` | M8 |
| `ShackleDef` | `data/shackles/` | `id`, `tag` (kill/spare/gamble/automation/time/economy), `is_final`, `effects[]`, `name_key`, `icon` | M9 |
| `SchematicDef` | `data/schematics/` | `id` (= id Maszyny), `machine`, `requires[]`, `goal` {kind, count}, `cost` {blood, souls, sand, scrap, crystal_any}, `offerable` | M5 |

Statusy: `PerkDef.status` – `draft | ready | waiting_for_effect | retired`; zębatki – `placeholder | draft | ready`.

## PerkDef – przykład

```
[gd_resource type="Resource" script_class="PerkDef" load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/resources/perk_def.gd" id="1"]

[resource]
script = ExtResource("1")
id = &"sand_reserve"
branch = &"hourglass"
tier = 1
name_key = "PERK_SAND_RESERVE_NAME"
desc_key = "PERK_SAND_RESERVE_DESC"
base_cost = 4
requires = Array[StringName]([])
requires_any = 0
effects = Array[Dictionary]([{"type": "add", "stat": "start_sand", "value": 30.0}])
price_effects = Array[Dictionary]([])
icon = &"icon_perk_sand_reserve"
tree_pos = Vector3(90, 90, 0)
status = &"ready"
design_note = "Kręgosłup Klepsydry, życie 1–3. ROBOCZE: +30 s."
```

Pakt: `branch = &"pact"`, `tier = 0`, `requires` = IV trzech sąsiednich gałęzi, cena w `price_effects` (np. `{"type": "add", "stat": "start_sand", "value": -60.0}`). Druga Szansa: `branch = &"capstone"`, `requires` = 3 Pakty, `requires_any = 2`.

## MachineNodeDef – przykład

```
[resource]
script = ExtResource("1")
id = &"drive_sp_2"
branch = &"drive"
lane = 1
ring = 2
kind = &"cog"
rank = 2
name_key = "NODE_DRIVE_SP_2_NAME"
stat = &"machine_cycle_mult"
op = &"pct"
value = -3.0
cost_sand_s = 25
neighbors = Array[StringName]([&"drive_sp_1", &"drive_sp_3", &"drive_hs_2", &"drive_dc_2"])
icon = &"icon_cog_oilcan"
status = &"draft"
```

Wartości i ceny z `perki/02` §2.1–§2.3; M10 przewiduje generator z tabeli markdown (`tools/data/gen_upgrade_nodes.py`) – `tools/` zmienia Reżyser za zgodą autora.

## FateCardDef – przykład

```
[resource]
script = ExtResource("1")
id = &"hardened_hearts"
name_key = "CARD_HARDENED_HEARTS_NAME"
kind = &"curse"
rarity = 3
timing = &"instant"
effects = Array[Dictionary]([{"type": "charges", "stat": "trial_survive_add", "op": "add", "value": -20.0, "charges": 3, "event_filter": "trial_resolved"}])
charges = 3
pool_tags = Array[StringName]([&"red", &"ash"])
is_bad = true
clause_ok = true
max_per_life = 0
```

## Teksty (`locale/strings.csv`, `key,en,pl`)

```
PERK_SAND_RESERVE_NAME,SAND RESERVE,ZAPAS PIASKU
PERK_SAND_RESERVE_DESC,Every life starts with +0:30 sand.,Każde życie zaczyna się z +0:30 piasku.
CARD_HARDENED_HEARTS_DESC,"Next 3 Trials: −20 pts survival.","Następne 3 Próby: −20 pkt przeżycia."
```

Prefiksy: `PERK_`, `NODE_`, `CARD_`, `ENV_` (`_NAME`, `_DESC`, `_SAY`), `SHACKLE_`, `PACT_`, `SCHEM_`.
