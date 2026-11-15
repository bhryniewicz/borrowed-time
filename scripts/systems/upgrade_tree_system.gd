# Drzewko Maszyny (M10, U1, U2, D3; perki/02): ulepszenia NA TO ZYCIE kupowane za piasek, reset po smierci.
# Wezly = data/upgrade_nodes/*.tres (MachineNodeDef, generowane tools/data/gen_upgrade_nodes.py – D39). Hub (naped)
# zawsze zainstalowany. Wezel dostepny, gdy KTORYKOLWIEK sasiad po rurze jest zainstalowany (v2 §3; keystone –
# upgrade_tree.keystone_requires: any_lane_end | all_lane_ends); Z1 (decyzja autora 14.11.2026 feedback,
# upgrade_tree.join_rule requires_all): rura z sasiada n nie liczy sie, gdy n jest w one_way_to wezla (rury
# jednokierunkowe bok -> srodek, koniec toru -> keystone) i WSZYSTKIE z requires_all musza byc zainstalowane.
# Z2: przy zakupie oprocz modow (stat/extra) wykonywane sa MachineNodeDef.effects
# (EffectSystem.apply_effect). Cena (s piasku): upgrade_tree.price_mode formula –
# round(cost_base × cost_growth^k / cost_round) × cost_round, NOTABLE notable_cost, KEYSTONE keystone_cost (D3; nie
# droznieje z zakupem, premie nie rosna z czasem); node – MachineNodeDef.cost_sand_s. Zakup: piasek musi ZOSTAC
# (sand > cena – zakup nie zabija; ROBOCZE), Hourglass.remove_sand(cena, &"upgrade"), efekty wezla przez EffectSystem
# (typ upgrade_stat_mod, zrodlo node:<id>) -> upgrade_installed. RINGS dziala od razu (ChuteSystem.sync_rings).
# Reset: start_life() (nowe EffectSystem na zycie i tak nie ma modow node:) -> upgrade_tree_reset. Perki Drzewa Blizn
# nie zmieniaja cen ani dostepnosci (MVP). Nie tickuje (poza Run.systems), czysta logika bez wezlow i bez losowania.
# Specyfikacja: docs/mechaniki/03_maszyny.md §11, API.md §2.5. Instancja: Run.upgrades.
class_name UpgradeTreeSystem
extends RefCounted

const CATEGORY: StringName = &"upgrade_nodes"
const HUB: StringName = &"hub"
const SOURCE_PREFIX := "node:"
## Zrodlo odejmowania piasku (sand_removed.source).
const SAND_SOURCE: StringName = &"upgrade"
const EFFECT_TYPE := "upgrade_stat_mod"
const STATE_INSTALLED: StringName = &"installed"
const STATE_AVAILABLE: StringName = &"available"
const STATE_POOR: StringName = &"poor"
const STATE_LOCKED: StringName = &"locked"
const WHY_UNKNOWN: StringName = &"unknown"
const WHY_INSTALLED: StringName = &"installed"
const WHY_LOCKED: StringName = &"locked"
const WHY_NO_SAND: StringName = &"no_sand"
const KIND_NOTABLE: StringName = &"notable"
const KIND_KEYSTONE: StringName = &"keystone"
const MODE_NODE := "node"
const REQ_ALL := "all_lane_ends"
## Z1: upgrade_tree.join_rule – requires_all (kierunek rur + warunki) | any_neighbor (dawna regula v2, A/B).
const JOIN_LEGACY := "any_neighbor"

var effects: EffectSystem
## Zainstalowane wezly w kolejnosci zakupu; [0] = hub.
var installed: Array[StringName] = []
## Piasek wydany na drzewko w tym zyciu (ticki).
var spent_ticks: int = 0
## Zakupy w zyciu: [{id, cost, life_time_s}] (podsumowanie – Analityk).
var bought: Array[Dictionary] = []


func _init(effect_system: EffectSystem) -> void:
	effects = effect_system
	installed = [HUB]


func runs_in_pause() -> bool:
	return true


func dispose() -> void:
	pass


func tick(_ticks: int = 1) -> void:
	pass


## Start zycia (U1): tylko naped, mody node: zdjete -> upgrade_tree_reset.
func start_life() -> void:
	installed = [HUB]
	spent_ticks = 0
	bought = []
	effects.remove_all(SOURCE_PREFIX)
	EventBus.emit(&"upgrade_tree_reset", {"installed": installed.size(), "nodes": node_count()})


# --- definicje ---------------------------------------------------------------------------------------------------

static func def_of(id: StringName) -> MachineNodeDef:
	return DB.get_def(CATEGORY, id) as MachineNodeDef


## Wszystkie wezly (z hubem) w kolejnosci plikow (posortowane id – DB.scan).
static func all_defs() -> Array[MachineNodeDef]:
	var out: Array[MachineNodeDef] = []
	for r: Resource in DB.all(CATEGORY):
		var d := r as MachineNodeDef
		if d != null:
			out.append(d)
	return out


## Liczba wezli bez huba (70 w MVP).
static func node_count() -> int:
	return all_defs().filter(func(d: MachineNodeDef) -> bool: return not d.is_hub()).size()


## Cena pierscienia k ze wzoru D3: round(cost_base × cost_growth^k / cost_round) × cost_round.
static func ring_price(k: int) -> int:
	var b := DB.balance
	var v := float(b.get_value("upgrade_tree.cost_base", 0.0)) * pow(float(b.get_value("upgrade_tree.cost_growth", 1.0)),
		maxi(0, k))
	var r := float(b.get_value("upgrade_tree.cost_round", 1.0))
	if r <= 0.0:
		return roundi(v)
	return roundi(v / r) * roundi(r)


## Cena wezla w s piasku (0 = hub/nieznany). Perki, karty i Kajdany jej nie zmieniaja (MVP).
static func price(id: StringName) -> int:
	var d := def_of(id)
	if d == null or d.is_hub():
		return 0
	if str(DB.balance.get_value("upgrade_tree.price_mode", "formula")) == MODE_NODE:
		return d.cost_sand_s
	match d.kind:
		KIND_NOTABLE:
			return int(DB.balance.get_value("upgrade_tree.notable_cost", 0))
		KIND_KEYSTONE:
			return int(DB.balance.get_value("upgrade_tree.keystone_cost", 0))
	return ring_price(d.ring)


# --- stan --------------------------------------------------------------------------------------------------------

func is_installed(id: StringName) -> bool:
	return installed.has(id)


## Z1: kierunek rur i warunki wlaczone (upgrade_tree.join_rule != any_neighbor).
static func join_rule_on() -> bool:
	return str(DB.balance.get_value("upgrade_tree.join_rule", "")) != JOIN_LEGACY


## Rura n -> d przewodzi (Z1: n nie jest w d.one_way_to – rura jednokierunkowa z d do n).
static func pipe_enters(d: MachineNodeDef, n: StringName) -> bool:
	return not (join_rule_on() and d.one_way_to.has(n))


## Rury: wezel podlaczony do zainstalowanego sasiada (keystone przy all_lane_ends – wszystkie konce torow);
## Z1: rura musi wchodzic do wezla (one_way_to) i wszystkie requires_all zainstalowane.
func reachable(d: MachineNodeDef) -> bool:
	if join_rule_on() and not d.requires_all.all(func(n: StringName) -> bool: return installed.has(n)):
		return false
	if d.kind == KIND_KEYSTONE and str(DB.balance.get_value("upgrade_tree.keystone_requires", "")) == REQ_ALL:
		return d.neighbors.all(func(n: StringName) -> bool: return installed.has(n))
	return d.neighbors.any(func(n: StringName) -> bool: return installed.has(n) and pipe_enters(d, n))


## Z1: brakujace wymagania wezla (tooltip – kwadraciki jak w Drzewie Blizn): [{id, installed}].
func requirements(d: MachineNodeDef) -> Array:
	var out: Array = []
	for n in d.requires_all:
		out.append({"id": String(n), "installed": installed.has(n)})
	return out


## installed | available (rura + piasek > cena) | poor (rura, za malo piasku) | locked.
func state(id: StringName) -> StringName:
	if installed.has(id):
		return STATE_INSTALLED
	var d := def_of(id)
	if d == null or not reachable(d):
		return STATE_LOCKED
	return STATE_AVAILABLE if Run.sand_ticks > DB.balance.s_to_ticks(float(price(id))) else STATE_POOR


## {ok, why}: unknown, installed, locked, no_sand.
func can_buy(id: StringName) -> Dictionary:
	var d := def_of(id)
	if d == null or d.is_hub():
		return {"ok": false, "why": WHY_UNKNOWN}
	match state(id):
		STATE_INSTALLED:
			return {"ok": false, "why": WHY_INSTALLED}
		STATE_LOCKED:
			return {"ok": false, "why": WHY_LOCKED}
		STATE_POOR:
			return {"ok": false, "why": WHY_NO_SAND}
	return {"ok": true, "why": &""}


## Zakup (sprawdz can_buy wczesniej): piasek, instalacja, efekty, pierscienie od razu -> upgrade_installed.
func buy(id: StringName) -> Dictionary:
	var d := def_of(id)
	var cost := price(id)
	var ticks := Hourglass.remove_sand(DB.balance.s_to_ticks(float(cost)), SAND_SOURCE)
	spent_ticks += ticks
	installed.append(id)
	for m in d.mods():
		effects.apply_effect({"type": EFFECT_TYPE, "stat": String(m["stat"]), "op": String(m["op"]),
			"value": m["value"]}, d.source())
	# Z2: efekty dowolnego typu z katalogu (pomocnik, odblokowanie Lady, efekt cykliczny…).
	var applied: Array = []
	for e in d.effects:
		applied.append({"type": str(e.get("type", "")), "ok": effects.apply_effect(e, d.source())})
	if Run.chute != null:
		Run.chute.sync_rings()
	var life_s := DB.balance.ticks_to_s(Run.life_time_ticks)
	bought.append({"id": String(id), "cost": cost, "life_time_s": life_s})
	var p := {
		"id": String(id), "cost": cost, "stat": String(d.stat), "op": String(d.op), "value": d.value,
		"total": effects.source_total(SOURCE_PREFIX, d.stat) if d.stat != &"" else 0.0,
		"stat_value": effects.stat(d.stat) if d.stat != &"" else 0.0,
		"shown": d.shown, "unit": d.unit, "code": String(d.code), "kind": String(d.kind), "branch": String(d.branch),
		"lane": d.lane, "ring": d.ring, "rank": d.rank, "extra": d.extra.duplicate(true),
		"extra_totals": _extra_totals(d), "effects": applied,
		"installed": installed.size() - 1, "spent_s": DB.balance.ticks_to_s(spent_ticks), "sand_s": Hourglass.sand_s(),
		"life_time_s": life_s,
	}
	EventBus.emit(&"upgrade_installed", p)
	return p


## Po zakupie: suma wkladu drzewka i biezaca wartosc statu dla kazdego modu z `extra` – [{stat, total, stat_value}].
func _extra_totals(d: MachineNodeDef) -> Array:
	var out: Array = []
	for e in d.extra:
		var st := StringName(str(e.get("stat", "")))
		out.append({"stat": String(st), "total": effects.source_total(SOURCE_PREFIX, st),
			"stat_value": effects.stat(st)})
	return out


## Sumy premii z drzewka: {stat: wklad} – mult jako odchylenie (−0.07 = −7%), add w jednostkach statu (UI: TOTAL).
func totals() -> Dictionary:
	var out := {}
	for id in installed:
		var d := def_of(id)
		if d == null:
			continue
		for m in d.mods():
			var st := StringName(str(m["stat"]))
			out[String(st)] = effects.source_total(SOURCE_PREFIX, st)
	return out


## Wiersz TOTAL panelu (F9 – UI nie liczy): {stat, unit, code, from, to, shown_from, shown_to, extra_totals}.
## from/to w jednostkach wkladu (jak totals()), shown_* – w jednostkach tabeli (shown wezla; „+4% → +7%”).
## extra_totals (Q-196, P-068 A): ten sam podglad dla kazdego modu z `extra` – [{stat, unit, from, to, shown_from,
## shown_to}] (drugi limit ŁAŃCUCHA OKUPU). Wezel bez glownego statu = {}.
func total_preview(id: StringName) -> Dictionary:
	var d := def_of(id)
	if d == null or d.stat == &"":
		return {}
	var mods := d.mods()
	var out := _mod_preview(mods[0])
	out["code"] = String(d.code)
	var extra_rows: Array = []
	for i in range(1, mods.size()):
		extra_rows.append(_mod_preview(mods[i]))
	out["extra_totals"] = extra_rows
	return out


func _mod_preview(m: Dictionary) -> Dictionary:
	var st := StringName(str(m["stat"]))
	var op := StringName(str(m["op"]))
	var value := float(m["value"])
	var shown := float(m["shown"])
	var from := effects.source_total(SOURCE_PREFIX, st)
	var delta := value - 1.0 if op == &"mult" else value
	var to := delta if op == &"set" else from + delta
	var scale := shown / delta if not is_zero_approx(delta) else 1.0
	return {"stat": String(st), "unit": str(m["unit"]), "from": from, "to": to,
		"shown_from": from * scale, "shown_to": to * scale}


## Sciezka od napedu do wezla (BFS po zainstalowanych; ostatni krok moze byc niezainstalowany) – kierunek piasku
## w rurach (UI). Brak polaczenia przez zainstalowane – najkrotsza w calym grafie. [] = nieznany wezel.
func path_from_hub(id: StringName) -> Array[StringName]:
	if def_of(id) == null:
		return []
	var p := _bfs(id, true)
	return p if not p.is_empty() else _bfs(id, false)


## Rodzic kazdego zainstalowanego wezla w drzewie BFS od napedu: {id: rodzic} (rury z piaskiem – UI).
func flow_json() -> Dictionary:
	var parent := {String(HUB): ""}
	var queue: Array[StringName] = [HUB]
	while not queue.is_empty():
		var cur: StringName = queue.pop_front()
		var d := def_of(cur)
		if d == null:
			continue
		for n in d.neighbors:
			if installed.has(n) and not parent.has(String(n)) and _flows(cur, n):
				parent[String(n)] = String(cur)
				queue.append(n)
	return parent


## Piasek moze plynac z a do b (Z1: b nie ma a w one_way_to).
static func _flows(a: StringName, b: StringName) -> bool:
	var db := def_of(b)
	return db == null or pipe_enters(db, a)


func _bfs(target: StringName, through_installed: bool) -> Array[StringName]:
	var parent := {HUB: &""}
	var queue: Array[StringName] = [HUB]
	while not queue.is_empty():
		var cur: StringName = queue.pop_front()
		if cur == target:
			break
		var d := def_of(cur)
		if d == null:
			continue
		for n in d.neighbors:
			if parent.has(n) or not _flows(cur, n):
				continue
			if through_installed and n != target and not installed.has(n):
				continue
			parent[n] = cur
			queue.append(n)
	if not parent.has(target):
		return []
	var out: Array[StringName] = []
	var at := target
	while at != &"":
		out.push_front(at)
		at = parent[at]
	return out


## Wezel dla UI i botow: definicja + state, price, total (preview).
func node_json(d: MachineNodeDef) -> Dictionary:
	var j := d.to_json()
	j["state"] = String(state(d.id))
	j["price"] = price(d.id)
	j["total"] = total_preview(d.id)
	j["requirements"] = requirements(d)
	return j


func keystones() -> int:
	return installed.filter(func(n: StringName) -> bool:
		var d := def_of(n)
		return d != null and d.kind == KIND_KEYSTONE).size()


## Snapshot (API.md §4.8): installed, totals, stany wezlow, rury.
func to_json() -> Dictionary:
	var nodes: Array = []
	for d in all_defs():
		nodes.append({"id": String(d.id), "state": String(state(d.id)), "price": price(d.id)})
	return {
		"installed": installed.map(func(n: StringName) -> String: return String(n)),
		"count": installed.size() - 1, "total": node_count(), "totals": totals(), "keystones": keystones(),
		"spent_s": DB.balance.ticks_to_s(spent_ticks), "nodes": nodes, "flow": flow_json(),
	}


## Pola podsumowania zycia (API.md §4.5 M10) – stan w chwili smierci (przed resetem nastepnego zycia).
func settle(summary: Dictionary) -> void:
	var by_branch := {}
	for id in installed:
		var d := def_of(id)
		if d != null and not d.is_hub():
			by_branch[String(d.branch)] = int(by_branch.get(String(d.branch), 0)) + 1
	summary["upgrades_bought"] = installed.size() - 1
	summary["upgrade_sand_spent_s"] = DB.balance.ticks_to_s(spent_ticks)
	summary["upgrades_installed"] = installed.slice(1).map(func(n: StringName) -> String: return String(n))
	summary["upgrade_totals"] = totals()
	summary["upgrade_keystones"] = keystones()
	summary["upgrade_by_branch"] = by_branch
	summary["upgrade_first_at_s"] = float(bought[0]["life_time_s"]) if not bought.is_empty() else -1.0
