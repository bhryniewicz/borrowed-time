# Trofea, Haki i Piec (M7 – Z1, Z2, O6; mechaniki/08 §2.1, §2.7). Trofeum z zabojstwa (ResolveSystem: rzut
# MachineDef.trophy_chance strumieniem loot, zawsze specjalne za Szczegolnego, Klepsydra za Naznaczonego w Wyroku
# tier >= trophies.marked_min_tier) trafia na tace (stat tray_max, 4). Pelna taca + nowe -> najstarsze spala sie
# samo z efektem (trophy_auto_burnt + trophy_burnt {auto: true}). Gracz: powies (wolny Hak; rodzaj z hang true) ->
# +stat hook_bonus_each Krwi z kazdego zabojstwa (ResolveSystem – do sumy premii), spal (efekty z data/trophies.json
# kinds.<rodzaj>.burn, zrodlo trophy:<rodzaj>), zdejmij i spal (jedna akcja). Haki: trophies.hooks_start (2)
# + kupione trophies.hook_costs (50/100/150 Krwi) do trophies.hooks_max (5). Wszystko na jedno zycie.
# Rozaniec: efekt choir_to_helper_free -> rosary_pending wyborow (akcja rosary_pick {member, class} – czlonek Choru
# zostaje pomocnikiem za darmo); pusty Chor -> fallback_sand_s piasku od razu (ROBOCZE).
# Plakietka ROOMS: unseen (nowe od ostatniej wizyty) i unseen_special – zerowane, gdy otwarto ekran Hakowni.
# Czas plynie (Hakownia bez pauzy). Specyfikacja: docs/mechaniki/08 §2.1, §2.7, API.md. Instancja: Run.trophies.
class_name TrophySystem
extends RefCounted

const KIND_COMMON: StringName = &"common"
const KIND_MARKED: StringName = &"marked_hourglass"
const SCREEN_HOOKS: StringName = &"hooks"
const WHY_NO_HOOK: StringName = &"no_hook"
const WHY_CANT_HANG: StringName = &"cant_hang"
const WHY_MAX_HOOKS: StringName = &"max_hooks"
const WHY_NO_BLOOD: StringName = &"no_blood"
const WHY_NO_ROSARY: StringName = &"no_rosary"
const SOURCE_PREFIX := "trophy:"
## D256 T7: zrodlo piasku Klepsydry z Popiolu (sand_added.source).
const SOURCE_ASH: StringName = &"ash_hourglass"


## Trofeum na tacy albo na Haku.
class TrophyInst:
	extends RefCounted
	var id: int = 0
	var kind: StringName = &"common"
	var victim: int = -1
	var weight: StringName = &""
	var special_id: StringName = &""
	var look: StringName = &"plain"
	var machine: int = -1
	## Definicja Maszyny (UI: from_machine_key – Q-135).
	var machine_def: StringName = &""
	var created_tick: int = 0
	## Indeks Haka (−1 = na tacy).
	var hook: int = -1


var effects: EffectSystem
var next_id: int = 1
var tray: Array[TrophyInst] = []
var hung: Array[TrophyInst] = []
var hooks_bought: int = 0
var unseen: int = 0
var unseen_special: int = 0
var rosary_pending: int = 0
## Liczniki do metryk (podsumowanie).
var total: int = 0
var hung_total: int = 0
var burnt_total: int = 0
var auto_burnt_total: int = 0
## D256 T7 Klepsydra z Popiolu: wlewy piasku za spalenie w zyciu (limit stat trophy_burn_bonus_uses) i suma (ticki).
var ash_uses: int = 0
var ash_sand_ticks: int = 0
var by_kind: Dictionary = {}
var _connections: Array[Dictionary] = []


func _init(effect_system: EffectSystem) -> void:
	effects = effect_system
	_listen(&"screen_opened", _on_screen_opened)


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	for c in _connections:
		if EventBus.is_connected(c["signal"], c["callable"]):
			EventBus.disconnect(c["signal"], c["callable"])
	_connections.clear()


## Nie tickuje (Trofea nie maja timerow).
func tick(_ticks: int = 1) -> void:
	pass


# --- Haki -------------------------------------------------------------------------------------------------------

func hooks() -> int:
	# Z6 (feedback 14.11.2026): + stat hooks_add (wezel SPARE HOOK) – w limicie hooks_max.
	var add := maxi(0, int(effects.stat(&"hooks_add"))) if effects != null else 0
	return mini(int(DB.balance.get_value("trophies.hooks_start", 0)) + add + hooks_bought, hooks_max())


func hooks_max() -> int:
	return int(DB.balance.get_value("trophies.hooks_max", 0))


## Cena nastepnego Haka w Krwi (−1 = limit).
func next_hook_cost() -> int:
	var costs: Array = DB.balance.get_value("trophies.hook_costs", [])
	if hooks() >= hooks_max() or hooks_bought >= costs.size():
		return -1
	return int(costs[hooks_bought])


func can_buy_hook() -> Dictionary:
	var price := next_hook_cost()
	if price < 0:
		return _no(WHY_MAX_HOOKS)
	if Run.blood < price:
		return _no(WHY_NO_BLOOD)
	return _ok()


func buy_hook() -> Dictionary:
	var price := next_hook_cost()
	Run.spend(&"blood", price, &"hook")
	hooks_bought += 1
	var p := {"count": hooks(), "max": hooks_max(), "price": price, "bought": hooks_bought}
	EventBus.emit(&"hook_bought", p)
	return p


## Premia Krwi z powieszonych Trofeow (do sumy premii – ResolveSystem): stat hook_bonus_each × powieszone.
func hooks_bonus() -> float:
	return effects.stat(&"hook_bonus_each") * hung.size() if effects != null else 0.0


# --- taca -------------------------------------------------------------------------------------------------------

func tray_max() -> int:
	return maxi(1, int(effects.stat(&"tray_max"))) if effects != null else 1


## Nowe Trofeum (ResolveSystem). Pelna taca -> najstarsze spala sie samo (z efektem). Zwraca Trofeum.
func add(kind: StringName, v: VictimSystem.VictimInst = null, machine: int = -1) -> TrophyInst:
	if DB.trophy_kind(kind).is_empty():
		push_error("TrophySystem.add: nieznany rodzaj Trofeum '%s' (data/trophies.json)" % kind)
		kind = KIND_COMMON
	var t := TrophyInst.new()
	t.id = next_id
	next_id += 1
	t.kind = kind
	t.machine = machine
	var mi := Run.machines.get_inst(machine) if Run.machines != null and machine >= 0 else null
	if mi != null:
		t.machine_def = mi.def_id
	t.created_tick = Run.life_time_ticks
	if v != null:
		t.victim = v.id
		t.weight = v.weight_id
		t.special_id = v.special_id
		t.look = v.look
	total += 1
	by_kind[String(kind)] = int(by_kind.get(String(kind), 0)) + 1
	while tray.size() >= tray_max():
		var oldest := tray[0]
		_burn(oldest, true)
	tray.append(t)
	unseen += 1
	var sp := is_special(t)
	if sp:
		unseen_special += 1
	EventBus.emit(&"trophy_added", {
		"trophy": trophy_json(t), "trophy_id": t.id, "kind": String(kind), "special": sp, "victim": t.victim,
		"weight": String(t.weight),
		"special_id": String(t.special_id), "machine": machine, "tray": tray.size(), "tray_max": tray_max(),
	})
	_emit_unseen()
	return t


func get_tray(id: int) -> TrophyInst:
	for t in tray:
		if t.id == id:
			return t
	return null


func get_hung(id: int) -> TrophyInst:
	for t in hung:
		if t.id == id:
			return t
	return null


static func is_special(t: TrophyInst) -> bool:
	return bool(DB.trophy_kind(t.kind).get("special", false))


static func can_hang_kind(kind: StringName) -> bool:
	return bool(DB.trophy_kind(kind).get("hang", false))


func can_hang(t: TrophyInst) -> Dictionary:
	if t == null or not can_hang_kind(t.kind):
		return _no(WHY_CANT_HANG)
	if hung.size() >= hooks():
		return _no(WHY_NO_HOOK)
	return _ok()


## Taca -> wolny Hak (sprawdz can_hang wczesniej).
func hang(id: int) -> Dictionary:
	var t := get_tray(id)
	tray.erase(t)
	t.hook = _free_hook_index()
	hung.append(t)
	hung_total += 1
	var p := {
		"trophy": t.id, "kind": String(t.kind), "special": is_special(t), "hook": t.hook, "hung": hung.size(),
		"hooks": hooks(), "bonus_pct": hooks_bonus(), "waited_s": DB.balance.ticks_to_s(Run.life_time_ticks - t.created_tick),
	}
	EventBus.emit(&"trophy_hung", p)
	return p


## Taca -> Piec.
func burn(id: int) -> Dictionary:
	return _burn(get_tray(id), false)


## Hak -> Piec (traci premie). Liczby efektu × trophies.unhang_burn_mult (Q-139 b, domyslnie 1.0).
func unhang_burn(id: int) -> Dictionary:
	var t := get_hung(id)
	hung.erase(t)
	t.hook = -1
	tray.append(t)
	return _burn(t, false, true)


## Spalenie. Payload trophy_burnt: from_special (Trofeum Szczegolnego – zrodlo Blizny P-049), unhung (Q-139 c).
## trophies.burn_kill_capped (Q-139 a): piasek z Pieca liczy sie do limitu C3 zabojstw.
func _burn(t: TrophyInst, auto: bool, unhung: bool = false) -> Dictionary:
	tray.erase(t)
	burnt_total += 1
	if auto:
		auto_burnt_total += 1
	var source := StringName(SOURCE_PREFIX + String(t.kind))
	var kdef := DB.trophy_kind(t.kind)
	var applied: Array = burn_effects(t.kind, unhung)
	var pv := burn_preview(t.kind, unhung)
	for eff: Dictionary in applied:
		effects.apply_effect(eff.duplicate(), source)
	var ash_s := _ash_hourglass()
	var p := {
		"sand_s": pv["sand_s"], "sand_requested_s": pv["sand_requested_s"], "sand_capped": pv["sand_capped"],
		"trophy": t.id, "kind": String(t.kind), "special": is_special(t), "auto": auto, "effect": applied,
		"source": String(source), "waited_s": DB.balance.ticks_to_s(Run.life_time_ticks - t.created_tick),
		"bonus_pct": hooks_bonus(), "unhung": unhung, "from_special": str(kdef.get("from_special", "")) != "",
		"ash_sand_s": ash_s, "ash_uses": ash_uses,
	}
	if auto:
		EventBus.emit(&"trophy_auto_burnt", p.duplicate(true))
	EventBus.emit(&"trophy_burnt", p.duplicate(true))
	return p


## D256 T7 (decyzja autora 15.11.2026): +trophy_burn_bonus_sand_s piasku za spalone Trofeum, najwyzej
## trophy_burn_bonus_uses razy w zyciu – Hourglass.add_sand zrodlem ash_hourglass (poza limitem zabojstw). Zwraca s.
func _ash_hourglass() -> float:
	var v := effects.stat(&"trophy_burn_bonus_sand_s")
	if v <= 0.0 or ash_uses >= roundi(effects.stat(&"trophy_burn_bonus_uses")):
		return 0.0
	ash_uses += 1
	var before := Run.sand_ticks
	Hourglass.add_sand(DB.balance.s_to_ticks(v), SOURCE_ASH)
	ash_sand_ticks += Run.sand_ticks - before
	return DB.balance.ticks_to_s(Run.sand_ticks - before)


## Efekty spalenia z liczbami (te same w podgladzie akcji i w wykonaniu – F9). unhung: liczby
## × trophies.unhang_burn_mult (Q-139 b); trophies.burn_kill_capped: add_sand_instant z kill_capped (Q-139 a).
static func burn_effects(kind: StringName, unhung: bool = false) -> Array:
	var mult := float(DB.balance.get_value("trophies.unhang_burn_mult", 1.0)) if unhung else 1.0
	var capped := bool(DB.balance.get_value("trophies.burn_kill_capped", false))
	var out: Array = []
	for e: Variant in DB.trophy_kind(kind).get("burn", []):
		if not e is Dictionary:
			continue
		var eff := _resolved(e as Dictionary)
		if mult != 1.0:
			for k: Variant in eff.keys():
				if k != "type" and (eff[k] is float or eff[k] is int):
					eff[k] = float(eff[k]) * mult
		if capped and str(eff.get("type", "")) == "add_sand_instant":
			eff["kill_capped"] = true
		out.append(eff)
	return out


## Podglad piasku ze spalenia PO limicie C3 (F9 – UI = kod; P-050 A): sumuje add_sand_instant z burn_effects;
## efekty z kill_capped dostaja min(v, reszta limitu) kolejno jak Hourglass.add_kill_sand w tym samym ticku.
## {sand_s (faktycznie wejdzie), sand_requested_s (przed limitem), sand_capped (bool – ucięte), sand_capped_s
## (ile ucięte), kill_capped (bool – Piec w limicie), kill_cap_left_s (reszta limitu przed spaleniem)}.
static func burn_preview(kind: StringName, unhung: bool = false) -> Dictionary:
	var left := Hourglass.kill_cap_left_s() if Run.is_alive else 0.0
	var left_before := left
	var req := 0.0
	var got := 0.0
	var any_capped := false
	for eff: Dictionary in burn_effects(kind, unhung):
		if str(eff.get("type", "")) != "add_sand_instant":
			continue
		var v := float(eff.get("value", 0.0))
		if v <= 0.0:
			continue
		req += v
		if bool(eff.get("kill_capped", false)):
			any_capped = true
			var g := minf(v, left)
			left -= g
			got += g
		else:
			got += v
	return {
		"sand_s": got, "sand_requested_s": req, "sand_capped": got < req, "sand_capped_s": req - got,
		"kill_capped": any_capped, "kill_cap_left_s": left_before,
	}


## Efekt z liczbami: wartosci tekstowe = sciezki balance.json (--override dziala).
static func _resolved(e: Dictionary) -> Dictionary:
	var out := e.duplicate(true)
	for k: Variant in out.keys():
		if k != "type" and out[k] is String:
			out[k] = DB.balance.resolve_num(out[k])
	return out


func _free_hook_index() -> int:
	for i in hooks():
		var taken := false
		for t in hung:
			if t.hook == i:
				taken = true
				break
		if not taken:
			return i
	return hung.size()


# --- Rozaniec ---------------------------------------------------------------------------------------------------

## Efekt choir_to_helper_free (EffectSystem): +n wyborow albo, przy pustym Chorze, piasek od razu. true = wybor.
func offer_rosary(n: int, fallback_sand_s: float, source: StringName) -> bool:
	var members := rosary_members()
	if members.is_empty():
		if fallback_sand_s > 0.0:
			Hourglass.add_sand(DB.balance.s_to_ticks(fallback_sand_s), source)
		EventBus.emit(&"rosary_offered", {"pending": rosary_pending, "fallback_s": fallback_sand_s, "members": 0})
		return false
	rosary_pending += maxi(1, n)
	EventBus.emit(&"rosary_offered", {"pending": rosary_pending, "fallback_s": 0.0, "members": members.size()})
	return true


## Czlonkowie Choru, ktorych Rozaniec moze uwolnic (miejsca zwykle – Szczegolny nie, P5).
func rosary_members() -> Array:
	return Run.survivors.choir.duplicate() if Run.survivors != null else []


## cls – klasa (feedback 14.11.2026: wolna Maszyna rodziny klasy – HelperSystem.can_add_class); &"" – bez klasy.
func can_rosary_pick(cls: StringName = &"") -> Dictionary:
	if rosary_pending <= 0:
		return _no(WHY_NO_ROSARY)
	if Run.helpers == null:
		return _no(HelperSystem.WHY_HELPERS_FULL)
	if cls != &"":
		return Run.helpers.can_add_class(cls)
	if not Run.helpers.can_add():
		return _no(HelperSystem.WHY_HELPERS_FULL)
	return _ok()


## Czlonek Choru -> pomocnik za darmo (HelperSystem.recruit free).
func rosary_pick(member: int, cls: StringName) -> Dictionary:
	rosary_pending -= 1
	var r := Run.helpers.recruit(member, true, cls, -1, true)
	EventBus.emit(&"rosary_used", {"member": member, "class": String(cls), "helper": int(r.get("helper", -1)),
		"pending": rosary_pending})
	return r


# --- plakietka i stan -------------------------------------------------------------------------------------------

func _on_screen_opened(p: Dictionary) -> void:
	if not Run.is_alive or StringName(str(p.get("id", ""))) != SCREEN_HOOKS:
		return
	if unseen == 0 and unseen_special == 0:
		return
	unseen = 0
	unseen_special = 0
	_emit_unseen()


func _emit_unseen() -> void:
	EventBus.emit(&"trophy_special_unseen", {"n": unseen_special, "unseen": unseen})


func settle(summary: Dictionary) -> void:
	summary["trophies_total"] = total
	summary["trophies_hung"] = hung_total
	summary["trophies_burnt"] = burnt_total
	summary["trophies_auto_burnt"] = auto_burnt_total
	summary["trophy_ash_uses"] = ash_uses
	summary["trophy_ash_sand_s"] = DB.balance.ticks_to_s(ash_sand_ticks)
	summary["trophies_by_kind"] = by_kind.duplicate()
	summary["hooks_end"] = hooks()
	summary["hooks_bought"] = hooks_bought
	summary["hooks_hung_end"] = hung.size()
	summary["hooks_bonus_end"] = hooks_bonus()
	summary["free_envelopes"] = Run.free_envelopes


func trophy_json(t: TrophyInst) -> Dictionary:
	var k := DB.trophy_kind(t.kind)
	var art := str(k.get("art_id", ""))
	var by_look: Variant = k.get("art_by_look", {})
	if by_look is Dictionary and (by_look as Dictionary).has(String(t.look)):
		art = str(by_look[String(t.look)])
	var burn: Array = []
	for e: Variant in k.get("burn", []):
		if e is Dictionary:
			burn.append(_resolved(e))
	var vd := DB.victim(t.weight)
	var md := DB.machine(t.machine_def)
	return {
		"id": t.id, "kind": String(t.kind), "special": is_special(t), "can_hang": can_hang_kind(t.kind),
		"hang": can_hang_kind(t.kind), "from_victim_key": str(vd.get(&"name_key")) if vd != null else "",
		"from_machine_key": str(md.get(&"name_key")) if md != null else "", "machine_def": String(t.machine_def),
		"victim": t.victim, "weight": String(t.weight), "special_id": String(t.special_id), "look": String(t.look),
		"machine": t.machine, "hook": t.hook, "age_s": DB.balance.ticks_to_s(Run.life_time_ticks - t.created_tick),
		"art_id": art, "name_key": str(k.get("name_key", "")), "desc_key": str(k.get("desc_key", "")),
		"desc_args": TextFmt.args(k.get("desc_args", {}), k), "burn": burn,
		"burn_preview": burn_preview(t.kind, t.hook >= 0),
	}


## Haki po indeksie (Q-135): trophy albo null dla kazdego Haka 0..hooks()-1.
func hooks_json() -> Array:
	var out: Array = []
	out.resize(hooks())
	for t in hung:
		if t.hook >= 0 and t.hook < out.size():
			out[t.hook] = trophy_json(t)
	return out


## Snapshot run.trophies (API.md §4.1 M7).
func to_json() -> Dictionary:
	return {
		"tray": tray.map(trophy_json), "tray_count": tray.size(), "tray_max": tray_max(),
		"hung": hooks_json(), "hung_list": hung.map(trophy_json), "hooks": hooks(), "hooks_max": hooks_max(),
		"hooks_bought": hooks_bought,
		"next_hook_cost": next_hook_cost(), "hook_bonus_each": effects.stat(&"hook_bonus_each"),
		"hooks_bonus": hooks_bonus(), "bonus": hooks_bonus(), "unseen": unseen, "unseen_special": unseen_special,
		"ash_sand_s": effects.stat(&"trophy_burn_bonus_sand_s"), "ash_uses": ash_uses,
		"ash_uses_max": roundi(effects.stat(&"trophy_burn_bonus_uses")),
		"rosary_pending": rosary_pending, "total": total,
		"burn_kill_capped": bool(DB.balance.get_value("trophies.burn_kill_capped", false)),
		"kill_cap_s": Hourglass.kill_cap_s(), "kill_cap_left_s": Hourglass.kill_cap_left_s(),
	}


func _listen(event: StringName, c: Callable) -> void:
	EventBus.connect(event, c)
	_connections.append({"signal": event, "callable": c})


static func _ok() -> Dictionary:
	return {"ok": true, "why": &""}


static func _no(why: StringName) -> Dictionary:
	return {"ok": false, "why": why}
