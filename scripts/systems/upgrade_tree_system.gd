# Drzewko Maszyny (M10, U1, U2, D3; perki/02): ulepszenia NA TO ZYCIE, reset po smierci. D255 (decyzja autora
# 15.11.2026): ceny w walutach, piasek tylko doplata NOTABLE/KEYSTONE. D269 (21.11.2026): 4 galezie × 5 pierscieni ×
# 3 tory + KEYSTONE = 64, waluta PER WEZEL (MachineNodeDef.currency), wezly planowane (planned: widoczne, niekupowalne
# – stan i powod planned – i NIE blokuja toru: sasiad/wymaganie planowane liczy sie jak zainstalowane, gdy sam jest
# osiagalny), nodes[].active / .counter (etap 1: active = zainstalowany, counter -1; warunki – etap 2, N2).
# Wezly = data/upgrade_nodes/*.tres (MachineNodeDef, generowane tools/data/gen_upgrade_nodes.py – D39). Hub (naped)
# zawsze zainstalowany. Wezel dostepny, gdy KTORYKOLWIEK sasiad po rurze jest zainstalowany (v2 §3; keystone –
# upgrade_tree.keystone_requires: any_lane_end | all_lane_ends); Z1 (decyzja autora 14.11.2026 feedback,
# upgrade_tree.join_rule requires_all): rura z sasiada n nie liczy sie, gdy n jest w one_way_to wezla (rury
# jednokierunkowe bok -> srodek, koniec toru -> keystone) i WSZYSTKIE z requires_all musza byc zainstalowane.
# Z2: przy zakupie oprocz modow (stat/extra) wykonywane sa MachineNodeDef.effects
# (EffectSystem.apply_effect). Cena = cost(id) {blood, souls, sand_s} wg upgrade_tree.price_mode:
#   currency (D269) – waluta wezla (MachineNodeDef.currency), pierscien k = ring_cost_<waluta>[k], NOTABLE
#     notable_cost_<waluta> + notable_sand_s, KEYSTONE keystone_cost_<waluta> + keystone_sand_s; formula – dawna cena
#     w piasku (cost_base × cost_growth^k, notable_cost, keystone_cost – A/B Analityka);
#   node – pola MachineNodeDef (cost_blood, cost_souls, cost_sand_s). Ceny nie drozeja z zakupem.
# Zakup: waluta >= cena (need_blood / need_souls), piasek musi ZOSTAC (sand > doplata – zakup nie zabija; need_sand),
# Run.spend(waluta, &"upgrade") + Hourglass.remove_sand(doplata, &"upgrade"), efekty wezla przez EffectSystem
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
## D269: wezel [N] osiagalny, ale efekt jeszcze nie istnieje – widoczny, niekupowalny (why planned).
const STATE_PLANNED: StringName = &"planned"
const WHY_UNKNOWN: StringName = &"unknown"
const WHY_INSTALLED: StringName = &"installed"
const WHY_LOCKED: StringName = &"locked"
const WHY_PLANNED: StringName = &"planned"
## nodes[].counter, gdy wezel nie ma licznika (etap 1 – wszystkie).
const NO_COUNTER := -1
## D255: powody braku waluty (kolejnosc sprawdzania: Krew, Dusze, piasek). WHY_NO_SAND – alias dawnej nazwy.
const WHY_NEED_BLOOD: StringName = &"need_blood"
const WHY_NEED_SOULS: StringName = &"need_souls"
const WHY_NEED_SAND: StringName = &"need_sand"
const WHY_NO_SAND: StringName = WHY_NEED_SAND
const CUR_BLOOD: StringName = &"blood"
const CUR_SOULS: StringName = &"souls"
## Waluta „piasek” w polu currency (tryb formula – cena tylko w piasku).
const CUR_SAND: StringName = &"sand"
const KIND_NOTABLE: StringName = &"notable"
const KIND_KEYSTONE: StringName = &"keystone"
const MODE_NODE := "node"
const MODE_FORMULA := "formula"
const MODE_CURRENCY := "currency"
const REQ_ALL := "all_lane_ends"
## Z1: upgrade_tree.join_rule – requires_all (kierunek rur + warunki) | any_neighbor (dawna regula v2, A/B).
const JOIN_LEGACY := "any_neighbor"

var effects: EffectSystem
## Zainstalowane wezly w kolejnosci zakupu; [0] = hub.
var installed: Array[StringName] = []
## Piasek wydany na drzewko w tym zyciu (ticki).
var spent_ticks: int = 0
## D255: Krew i Dusze wydane na drzewko w tym zyciu.
var spent_blood: int = 0
var spent_souls: int = 0
## Zakupy w zyciu: [{id, cost, cost_blood, cost_souls, life_time_s}] (podsumowanie – Analityk).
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
	spent_blood = 0
	spent_souls = 0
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


## Liczba wezli bez huba (64 – D269).
static func node_count() -> int:
	return all_defs().filter(func(d: MachineNodeDef) -> bool: return not d.is_hub()).size()


## Cena pierscienia k ze wzoru D3 (tryb formula – piasek): round(base × cost_growth^k / cost_round) × cost_round;
## base = upgrade_tree.<base_key> (cost_base).
static func ring_price(k: int, base_key: String = "cost_base") -> int:
	var b := DB.balance
	var g := float(b.get_value("upgrade_tree.cost_growth", 1.0))
	var v := float(b.get_value("upgrade_tree.%s" % base_key, 0.0)) * pow(g, maxi(0, k))
	var r := float(b.get_value("upgrade_tree.cost_round", 1.0))
	if r <= 0.0:
		return roundi(v)
	return roundi(v / r) * roundi(r)


## upgrade_tree.price_mode: currency (D255) | formula (piasek) | node (pola .tres).
static func price_mode() -> String:
	return str(DB.balance.get_value("upgrade_tree.price_mode", MODE_FORMULA))


## D269: cena pierscienia k w walucie (tryb currency) – upgrade_tree.ring_cost_<waluta>[k] (k ponad liste – ostatnia).
static func ring_cost(k: int, cur: String) -> int:
	var lst: Variant = DB.balance.get_value("upgrade_tree.ring_cost_%s" % cur, [])
	if not lst is Array or (lst as Array).is_empty():
		return 0
	return int((lst as Array)[clampi(k, 0, (lst as Array).size() - 1)])


## D269: waluta wezla (MachineNodeDef.currency) – blood | souls; hub/nieznany – &"".
static func node_currency(id: StringName) -> StringName:
	var d := def_of(id)
	if d == null or d.is_hub():
		return &""
	return d.currency


## Pelna cena wezla {blood, souls, sand_s} (int; hub/nieznany – zera). Perki, karty i Kajdany jej nie zmieniaja (MVP).
static func cost(id: StringName) -> Dictionary:
	return cost_in_mode(id, price_mode())


## Cena wezla w podanym trybie (DB.validate: pola .tres = wzor currency niezaleznie od aktywnego trybu).
static func cost_in_mode(id: StringName, mode: String) -> Dictionary:
	var out := {"blood": 0, "souls": 0, "sand_s": 0}
	var d := def_of(id)
	if d == null or d.is_hub():
		return out
	var b := DB.balance
	match mode:
		MODE_NODE:
			out["blood"] = d.cost_blood
			out["souls"] = d.cost_souls
			out["sand_s"] = d.cost_sand_s
		MODE_CURRENCY:
			var cur := String(d.currency)
			if cur != String(CUR_BLOOD) and cur != String(CUR_SOULS):
				push_error("UpgradeTreeSystem: wezel '%s' bez waluty (MachineNodeDef.currency)" % id)
				return out
			match d.kind:
				KIND_NOTABLE:
					out[cur] = int(b.get_value("upgrade_tree.notable_cost_%s" % cur, 0))
					out["sand_s"] = int(b.get_value("upgrade_tree.notable_sand_s", 0))
				KIND_KEYSTONE:
					out[cur] = int(b.get_value("upgrade_tree.keystone_cost_%s" % cur, 0))
					out["sand_s"] = int(b.get_value("upgrade_tree.keystone_sand_s", 0))
				_:
					out[cur] = ring_cost(d.ring, cur)
		_:
			match d.kind:
				KIND_NOTABLE:
					out["sand_s"] = int(b.get_value("upgrade_tree.notable_cost", 0))
				KIND_KEYSTONE:
					out["sand_s"] = int(b.get_value("upgrade_tree.keystone_cost", 0))
				_:
					out["sand_s"] = ring_price(d.ring)
	return out


## Koszt akcji buy_upgrade: tylko niezerowe skladniki (Krew/Dusze + doplata piasku), co najmniej {sand_s: 0}.
static func action_cost(id: StringName) -> Dictionary:
	var c := cost(id)
	var out := {}
	for k: String in ["blood", "souls", "sand_s"]:
		if int(c[k]) > 0:
			out[k] = int(c[k])
	if out.is_empty():
		out["sand_s"] = 0
	return out


## Glowna waluta ceny (UI: kolor ramki, chip): blood | souls | sand (tryb formula) | &"" (hub).
static func price_currency(id: StringName) -> StringName:
	return _currency_of(cost(id))


static func _currency_of(c: Dictionary) -> StringName:
	if int(c["blood"]) > 0:
		return CUR_BLOOD
	if int(c["souls"]) > 0:
		return CUR_SOULS
	return CUR_SAND if int(c["sand_s"]) > 0 else &""


## Cena w s piasku (tryb formula – cala cena; currency – doplata NOTABLE/KEYSTONE, zwykle 0). Pelna cena: cost().
static func price(id: StringName) -> int:
	return int(cost(id)["sand_s"])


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
## Z1: rura musi wchodzic do wezla (one_way_to) i wszystkie requires_all zainstalowane. D269: sasiad / wymaganie
## planowane (planned) liczy sie jak zainstalowane, gdy samo jest osiagalne (nie blokuje toru).
func reachable(d: MachineNodeDef) -> bool:
	return _reachable(d, {d.id: true})


func _reachable(d: MachineNodeDef, seen: Dictionary) -> bool:
	if join_rule_on() and not d.requires_all.all(func(n: StringName) -> bool: return _satisfied(n, seen)):
		return false
	if d.kind == KIND_KEYSTONE and str(DB.balance.get_value("upgrade_tree.keystone_requires", "")) == REQ_ALL:
		return d.neighbors.all(func(n: StringName) -> bool: return _satisfied(n, seen))
	return d.neighbors.any(func(n: StringName) -> bool: return pipe_enters(d, n) and _satisfied(n, seen))


## Zainstalowany albo (D269) planowany i sam osiagalny – seen chroni przed petla miedzy sasiednimi planowanymi.
func _satisfied(n: StringName, seen: Dictionary) -> bool:
	if installed.has(n):
		return true
	if seen.has(n):
		return false
	var nd := def_of(n)
	if nd == null or not is_planned(nd):
		return false
	var next := seen.duplicate()
	next[n] = true
	return _reachable(nd, next)


## D269: wezel planowany i osiagalny – przepuszcza piasek w rurach (flow, path_from_hub) jak zainstalowany.
func _passes(n: StringName) -> bool:
	if installed.has(n):
		return true
	var nd := def_of(n)
	return nd != null and is_planned(nd) and reachable(nd)


## Wezel niekupowalny: planned w danych (D269) albo tylko martwe efekty (Chor, Okup – "dead" w stats.json, 21.12.2026).
static func is_planned(d: MachineNodeDef) -> bool:
	if d.planned:
		return true
	return d.effects.is_empty() and d.stat != &"" and EffectSystem.is_dead_stat(d.stat)


## Z1: brakujace wymagania wezla (tooltip – kwadraciki jak w Drzewie Blizn): [{id, installed, planned}]; D269:
## planned = wymaganie planowane (spelnione, gdy osiagalne – UI moze je pokazac inaczej).
func requirements(d: MachineNodeDef) -> Array:
	var out: Array = []
	for n in d.requires_all:
		var nd := def_of(n)
		out.append({"id": String(n), "installed": installed.has(n), "planned": nd != null and is_planned(nd)})
	return out


## installed | available (rura + stac: waluty >= cena, piasek > doplata) | poor (rura, brak waluty) | locked |
## planned (D269: rura jest, efekt zamowiony – niekupowalny).
func state(id: StringName) -> StringName:
	return _state_of(id, def_of(id), {})


## state() z gotowa cena `c` (pusta = policz) – to_json liczy cene wezla raz.
func _state_of(id: StringName, d: MachineNodeDef, c: Dictionary) -> StringName:
	if installed.has(id):
		return STATE_INSTALLED
	if d == null or not reachable(d):
		return STATE_LOCKED
	if is_planned(d):
		return STATE_PLANNED
	return STATE_AVAILABLE if _poor_why(c if not c.is_empty() else cost(id)) == &"" else STATE_POOR


## Brakujaca waluta: need_blood, need_souls, need_sand (piasek musi zostac > doplata) albo &"".
static func _poor_why(c: Dictionary) -> StringName:
	if Run.blood < int(c["blood"]):
		return WHY_NEED_BLOOD
	if Run.souls < int(c["souls"]):
		return WHY_NEED_SOULS
	if int(c["sand_s"]) > 0 and Run.sand_ticks <= DB.balance.s_to_ticks(float(c["sand_s"])):
		return WHY_NEED_SAND
	return &""


## {ok, why}: unknown, installed, locked, planned (D269), need_blood, need_souls, need_sand.
func can_buy(id: StringName) -> Dictionary:
	var d := def_of(id)
	if d == null or d.is_hub():
		return {"ok": false, "why": WHY_UNKNOWN}
	match state(id):
		STATE_INSTALLED:
			return {"ok": false, "why": WHY_INSTALLED}
		STATE_LOCKED:
			return {"ok": false, "why": WHY_LOCKED}
		STATE_PLANNED:
			return {"ok": false, "why": WHY_PLANNED}
		STATE_POOR:
			return {"ok": false, "why": _poor_why(cost(id))}
	return {"ok": true, "why": &""}


## Zakup (sprawdz can_buy wczesniej): Krew/Dusze (Run.spend), doplata piasku, instalacja, efekty, pierscienie od razu
## -> upgrade_installed.
func buy(id: StringName) -> Dictionary:
	var d := def_of(id)
	var c := cost(id)
	var sand_cost := int(c["sand_s"])
	Run.spend(CUR_BLOOD, int(c["blood"]), SAND_SOURCE)
	Run.spend(CUR_SOULS, int(c["souls"]), SAND_SOURCE)
	spent_blood += int(c["blood"])
	spent_souls += int(c["souls"])
	var ticks := Hourglass.remove_sand(DB.balance.s_to_ticks(float(sand_cost)), SAND_SOURCE)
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
	bought.append({"id": String(id), "cost": sand_cost, "cost_blood": int(c["blood"]), "cost_souls": int(c["souls"]),
		"life_time_s": life_s})
	var p := {
		"id": String(id), "cost": sand_cost, "cost_blood": int(c["blood"]), "cost_souls": int(c["souls"]),
		"cost_sand_s": sand_cost, "currency": String(price_currency(id)), "price_mode": price_mode(),
		"spent_blood": spent_blood, "spent_souls": spent_souls, "blood": Run.blood, "souls": Run.souls,
		"stat": String(d.stat), "op": String(d.op), "value": d.value,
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
	var delta := value - 1.0 if op == &"mult" or op == &"layer" else value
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


## Rodzic kazdego zainstalowanego wezla w drzewie BFS od napedu: {id: rodzic} (rury z piaskiem – UI). D269: wezly
## planowane osiagalne sa przelotowe (tez w mapie – inaczej wezel za nimi nie mialby rodzica).
func flow_json() -> Dictionary:
	var parent := {String(HUB): ""}
	var queue: Array[StringName] = [HUB]
	while not queue.is_empty():
		var cur: StringName = queue.pop_front()
		var d := def_of(cur)
		if d == null:
			continue
		for n in d.neighbors:
			if not parent.has(String(n)) and _flows(cur, n) and _passes(n):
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
			if through_installed and n != target and not _passes(n):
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
	j["cost"] = cost(d.id)
	j["currency"] = String(price_currency(d.id))
	j["why"] = String(can_buy(d.id)["why"]) if not d.is_hub() else ""
	j["total"] = total_preview(d.id)
	j["requirements"] = requirements(d)
	j["active"] = active(d)
	j["counter"] = counter(d)
	return j


## D269 (N12): czy efekt wezla dziala teraz (zeton stanu w drzewku i w Piwnicy). Etap 1: true = zainstalowany
## (warunki cond_stat_mod nie sa jeszcze liczone – etap 2, N2 – wezly cond z istniejacymi statami dzialaja zawsze).
func active(d: MachineNodeDef) -> bool:
	return not d.is_hub() and installed.has(d.id)


## D269 (N12): licznik warunku (np. 4 z 5 zabojstw RYTMU KATA); -1 = wezel bez licznika (etap 1 – wszystkie).
func counter(_d: MachineNodeDef) -> int:
	return NO_COUNTER


func keystones() -> int:
	return installed.filter(func(n: StringName) -> bool:
		var d := def_of(n)
		return d != null and d.kind == KIND_KEYSTONE).size()


## Snapshot (API.md §4.8): installed, totals, stany wezlow (+ cena cost {blood, souls, sand_s}, currency; D269 style,
## planned, active, counter), rury.
func to_json() -> Dictionary:
	var nodes: Array = []
	for d in all_defs():
		var c := cost(d.id)  # raz na wezel (snapshot co krok bota) – state, price, currency z tej samej ceny
		nodes.append({"id": String(d.id), "state": String(_state_of(d.id, d, c)), "price": int(c["sand_s"]),
			"cost": c, "currency": String(_currency_of(c)), "style": String(d.style), "planned": is_planned(d),
			"active": active(d), "counter": counter(d)})
	return {
		"installed": installed.map(func(n: StringName) -> String: return String(n)),
		"count": installed.size() - 1, "total": node_count(), "totals": totals(), "keystones": keystones(),
		"spent_s": DB.balance.ticks_to_s(spent_ticks), "spent_blood": spent_blood, "spent_souls": spent_souls,
		"price_mode": price_mode(), "nodes": nodes, "flow": flow_json(),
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
	summary["upgrade_blood_spent"] = spent_blood
	summary["upgrade_souls_spent"] = spent_souls
	summary["upgrades_installed"] = installed.slice(1).map(func(n: StringName) -> String: return String(n))
	summary["upgrade_totals"] = totals()
	summary["upgrade_keystones"] = keystones()
	summary["upgrade_by_branch"] = by_branch
	summary["upgrade_first_at_s"] = float(bought[0]["life_time_s"]) if not bought.is_empty() else -1.0
