# Wezel (zebatka) drzewka Maszyny – data/upgrade_nodes/<id>.tres (M10, U1, D3, perki/02 §2, §4.1).
# Pliki GENEROWANE: tools/data/gen_upgrade_nodes.py z tabeli docs/perki/02_drzewko_maszyny.md (D39) – nie edytuj
# recznie (zmiana tabeli = regeneracja). Klasa – Mechanik; tresc (stat, wartosc, nazwa) – Projektant perkow.
# Kod nie zalezy od tresci: stat to StringName z data/stats.json, efekt nakladany przez EffectSystem (typ
# upgrade_stat_mod, zrodlo node:<id>). Stan wezla (installed/available/poor/locked) liczy UpgradeTreeSystem.
# Specyfikacja: docs/mechaniki/03_maszyny.md §11, docs/mechaniki/API.md §2.5.
class_name MachineNodeDef
extends Resource

const BRANCHES: Array[StringName] = [&"drive", &"spring", &"hook", &"floor"]
const KINDS: Array[StringName] = [&"hub", &"normal", &"notable", &"keystone"]
const OPS: Array[StringName] = [&"add", &"mult", &"set"]
const STATUSES: Array[StringName] = [&"placeholder", &"draft", &"ready"]
const MAX_RANK := 5
const LANES := 3

## drive_sp_3, drive_notable, hook_keystone, hub.
@export var id: StringName = &""
## drive | spring | hook | floor (hub: pusty).
@export var branch: StringName = &""
## Tor 0–2; -1 = keystone i hub.
@export var lane: int = -1
## Pierscien k (odleglosc od napedu, 0 = pierwszy); keystone = dlugosc galezi; hub = -1.
@export var ring: int = -1
## hub | normal | notable | keystone.
@export var kind: StringName = &"normal"
## Ranga I–V (kolor ramki: ash-light, flesh-dark, flesh, blood, alarm); hub 0.
@export_range(0, 5) var rank: int = 1
## Kod toru (hs, sp, dc, bc, bl, tt, rg, wv, so, tr, sv, at) albo keystone/notable – teksty STAT_<KOD>_*.
@export var code: StringName = &""
## D255 (15.11.2026): cena w walucie galezi (upgrade_tree.currency_by_branch: drive/floor Krew, spring/hook Dusze) –
## dokladnie jedno z cost_blood / cost_souls > 0; cost_sand_s = doplata piasku (NOTABLE 15 s, KEYSTONE 45 s, zwykle 0).
## Generator wpisuje wzor price_mode currency (balance.json → upgrade_tree); UpgradeTreeSystem bierze ceny z tych pol
## tylko przy price_mode = "node" – inaczej ze wzoru (currency; formula = dawna cena w piasku). # ROBOCZE
@export var cost_blood: int = 0
@export var cost_souls: int = 0
@export var cost_sand_s: int = 0
## Glowny efekt: stat z rejestru, op add|mult|set, wartosc w jednostkach statu (mult 0.98 = −2%). # ROBOCZE (D3)
@export var stat: StringName = &""
@export var op: StringName = &"add"
@export var value: float = 0.0
## Ta sama premia „po ludzku” (UI, tabela): shown −2 + unit "%" -> „−2%”. unit: % | pts | s | count | step | nth.
@export var shown: float = 0.0
@export var unit: String = ""
## Dodatkowe mody (wezel z kilkoma statami, D145 wariant B): [{stat, op, value, shown?, unit?}].
@export var extra: Array[Dictionary] = []
## Sasiedzi po rurach (wzdluz toru, poprzecznie co drugi pierscien, hub ↔ k=0, keystone ↔ konce torow). Lista
## symetryczna (rysunek rur, nawigacja klawiatura); kierunek – one_way_to, warunki – requires_all.
@export var neighbors: Array[StringName] = []
## Z1 (decyzja autora 14.11.2026 feedback): rury jednokierunkowe – sasiedzi, do ktorych piasek plynie TYLKO z tego
## wezla (wejscie do tego wezla od nich zablokowane): bok -> srodek na pierscieniach poprzecznych, koniec toru ->
## keystone. Podzbior neighbors.
@export var one_way_to: Array[StringName] = []
## Z1: wezel otwiera sie dopiero, gdy WSZYSTKIE z listy sa zainstalowane (oprocz rury z neighbors) – tor srodkowy
## na pierscieniach poprzecznych 2, 4, 6: poprzednik w torze + wezly tego pierscienia z obu torow bocznych.
@export var requires_all: Array[StringName] = []
## Z2: dowolne efekty z data/effects_catalog.json wykonywane przy zakupie (EffectSystem.apply_effect, zrodlo
## node:<id>) – obok modow stat/extra, np. [{"type": "counter_item_unlock", "item": "press"}].
@export var effects: Array[Dictionary] = []
@export var name_key: String = ""
## Ikona 16×16 w data/assets.json (Grafik).
@export var icon_id: StringName = &""
## Pozycja na rysunku 960×700 (×3 na ekranie; perki/02 §2.4) i rozmiar zebatki (16/24/32/48).
@export var pos: Vector2 = Vector2.ZERO
@export var gear_size: int = 24
## placeholder (kupuje sie i nic nie zmienia) | draft | ready.
@export var status: StringName = &"draft"
@export_multiline var note: String = ""


func source() -> StringName:
	return StringName("node:%s" % id)


func is_hub() -> bool:
	return kind == &"hub"


## Wszystkie mody wezla: glowny + extra (bez glownego przy pustym stat).
func mods() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if stat != &"":
		out.append({"stat": stat, "op": op, "value": value, "shown": shown, "unit": unit})
	for e in extra:
		out.append({"stat": StringName(str(e.get("stat", ""))), "op": StringName(str(e.get("op", "add"))),
			"value": float(e.get("value", 0.0)), "shown": float(e.get("shown", 0.0)), "unit": str(e.get("unit", ""))})
	return out


func to_json() -> Dictionary:
	return {
		"id": String(id), "branch": String(branch), "lane": lane, "ring": ring, "kind": String(kind), "rank": rank,
		"code": String(code), "stat": String(stat), "op": String(op), "value": value, "shown": shown, "unit": unit,
		"extra": extra.duplicate(true), "neighbors": neighbors.map(func(n: StringName) -> String: return String(n)),
		"one_way_to": one_way_to.map(func(n: StringName) -> String: return String(n)),
		"requires_all": requires_all.map(func(n: StringName) -> String: return String(n)),
		"effects": effects.duplicate(true),
		"name_key": name_key, "icon_id": String(icon_id), "pos": [pos.x, pos.y], "gear_size": gear_size,
		"status": String(status), "cost_blood": cost_blood, "cost_souls": cost_souls, "cost_sand_s": cost_sand_s,
	}


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if not KINDS.has(kind):
		out.append("kind '%s' spoza %s" % [kind, KINDS])
	if not STATUSES.has(status):
		out.append("status '%s' spoza %s" % [status, STATUSES])
	if kind == &"hub":
		if branch != &"" or stat != &"" or cost_sand_s != 0 or cost_blood != 0 or cost_souls != 0:
			out.append("hub bez galezi, statu i ceny")
		return out
	if not BRANCHES.has(branch):
		out.append("branch '%s' spoza %s" % [branch, BRANCHES])
	if kind == &"keystone":
		if lane != -1:
			out.append("keystone ma lane -1")
	elif lane < 0 or lane >= LANES:
		out.append("lane %d poza 0–%d" % [lane, LANES - 1])
	if ring < 0:
		out.append("ring < 0")
	if rank < 1 or rank > MAX_RANK:
		out.append("rank %d poza 1–%d" % [rank, MAX_RANK])
	if cost_blood < 0 or cost_souls < 0 or cost_sand_s < 0:
		out.append("ujemna cena")
	if (cost_blood > 0) == (cost_souls > 0):
		out.append("cena w dokladnie jednej walucie (cost_blood albo cost_souls > 0 – D255)")
	if neighbors.is_empty():
		out.append("brak sasiadow")
	if neighbors.has(id):
		out.append("wezel sasiaduje sam ze soba")
	for n in one_way_to:
		if not neighbors.has(n):
			out.append("one_way_to '%s' spoza neighbors" % n)
	if requires_all.has(id):
		out.append("wezel wymaga sam siebie (requires_all)")
	for e in effects:
		if str(e.get("type", "")) == "":
			out.append("efekt bez type")
	for m in mods():
		if not OPS.has(StringName(str(m["op"]))):
			out.append("op '%s' spoza %s" % [m["op"], OPS])
	if status != &"placeholder" and stat == &"" and effects.is_empty():
		out.append("wezel %s bez statu i efektow (status placeholder albo stat/effects)" % status)
	if name_key == "":
		out.append("brak name_key")
	return out
