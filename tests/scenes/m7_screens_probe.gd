# Zrzuty kontrolne M7 (Grafik, faza B): Hakownia z Piecem, TrophyPop, tooltip Zsypu, rzadcy z poświatą, Naznaczony,
# `YEARS n` w HUD, dymek Próby ze Szczególnym (−15), wybór Różańca, bryły 2/4 Gniazd, Stół płonie przed Końcem
# życia, Chór ze Szczególnym – w prawdziwej grze (main.tscn) na PRAWDZIWYM stanie: akcje przez GameAPI.decide
# (buy_hook, trophy_hang, trophy_burn, buy_crowd, open_room…), a to, czego gracz nie wywołuje akcją (Trofeum z
# zabójstwa, ofiara przy pierścieniu, lata Naznaczonego), tą samą funkcją systemu co w grze (jak testy GUT) – tylko
# w tej scenie testowej.
# Użycie: godot --path . res://tests/scenes/m7_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 10 -- --state=<stan> [--locale=pl] [--motion=reduced]
# Stany: hooks, hooks_sel, hooks_empty, hooks_burn, reduced, cellar, cellar_rings, trial, trial5,
#   rosary, plinth, burn, choir, hooks_cap (limit zabójstw zużyty do 0:07 – Piec ucięty: `+0:07 · CAP`, Q-143)
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "hooks"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
		elif a == "--motion=reduced":
			Settings.persist = false  # Q-266: sonda/test nie zapisuje pliku gracza
			Settings.reduce_motion = true
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.blood_mode = &"reduced" if _state == "reduced" else &"full"
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Meta.tutorial_flags = {}
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"souls", 400, &"probe")
	Run.scrap = 40
	for i in 8:
		_decide(&"debug_add_sand")
	await _frames(3)
	var m0 := _first_machine()
	match _state:
		"hooks", "hooks_sel", "hooks_burn", "reduced", "hooks_cap":
			_decide(&"buy_hook")  # 3. Hak (prawdziwa akcja; 50 Krwi)
			_decide(&"trophy_hang", {"trophy": _trophy(&"common", &"heavy", &"sack", m0)})
			_decide(&"trophy_hang", {"trophy": _trophy(&"hammer", &"medium", &"plain", m0, &"smith")})
			_trophy(&"common", &"medium", &"plain", m0)
			_trophy(&"common", &"heavy", &"mask", m0)
			var clock := _trophy(&"clock", &"medium", &"plain", m0, &"clockmaker")
			_trophy(&"marked_hourglass", &"light", &"plain", m0)
			await _open_hooks()
			var hs := _find(get_tree().root, "HooksScreen")
			if hs != null and _state == "hooks_sel":
				hs.call(&"_select", {"src": "tray", "id": clock})
			if hs != null and _state == "hooks_cap":
				Hourglass.add_kill_sand(8.0, Hourglass.SOURCE_KILL)  # jak zabójstwa z perków – reszta limitu 0:07
				hs.call(&"_select", {"src": "tray", "id": _tray_ids()[0]})
			if hs != null and _state == "hooks_burn":
				hs.call(&"_select", {"src": "tray", "id": _tray_ids()[0]})
				hs.call(&"_on_furnace")  # klik Pieca → trophy_burn, `furnace_flare` i plakietka `+0:20`
		"hooks_empty":
			await _open_hooks()
		"cellar", "cellar_rings":
			_cellar_samples(m0)
			var wall := _find(get_tree().root, "Wall")
			if wall != null and _state == "cellar":
				wall.call(&"_toggle_tip")
		"trial":  # Szczególny zaznaczony – dymek Próby na key_chest: `n% LIVE −15` + znak zawodu
			_ring(0, &"special_smith", &"wrath")
			_decide(&"debug_buy_schematics")
			_decide(&"build_machine", {"machine": "key_chest"})
			await _frames(2)
			var cellar := _find(get_tree().root, "Cellar")
			cellar.call(&"_select", _ring_id(0))
		"trial5":  # recenzja M7: Tłum (5 pierścieni), 5 Prób obok siebie, Szczególni – dymki nie mogą się nakładać
			_decide(&"buy_counter", {"item": "crowd"})
			var sp := [&"special_smith", &"special_clockmaker", &"special_priest", &"special_smith", &"innocent"]
			for i in sp.size():
				_ring(i, sp[i], &"wrath")
			Run.slots_total = 15
			_decide(&"debug_buy_schematics")
			for i in 4:
				_decide(&"build_machine", {"machine": "key_chest"})
			await _frames(2)
			_find(get_tree().root, "Cellar").call(&"_select", _ring_id(0))
		"rosary":  # Chór z dwoma śpiewakami, spalony Różaniec → wybór (rosary_offered)
			for w in [&"light", &"heavy"]:
				_decide(&"survivor_choir", {"survivor": _spawn(m0, w).id})
			var r := _trophy(&"rosary", &"medium", &"plain", m0, &"priest")
			_decide(&"trophy_burn", {"trophy": r})
		"plinth":  # bryły 2 i 4 Gniazd na posadzce
			Run.slots_total = 8
			_decide(&"debug_buy_schematics")
			_decide(&"build_machine", {"machine": "acid_vat"})
			_decide(&"build_machine", {"machine": "great_wheel"})
		"burn":  # koniec życia → Stół płonie (ParchmentBurn) przed podsumowaniem
			_decide(&"debug_end_life")
		"choir":  # Q-132: demon ze stałym miejscem i tekst Szczególnego na ekranie Chóru
			_decide(&"open_backroom")
			await _frames(2)
			_decide(&"open_room", {"room": "choir"})
	await _frames(2)


## Ofiary rzadkie i Naznaczony przy pierścieniach, Trofea z zabójstw (TrophyPop), Tłum 1 (mocowanie `RING`), lata.
func _cellar_samples(m0: int) -> void:
	_decide(&"buy_counter", {"item": "crowd"})
	var rare := [[&"innocent", &"pride"], [&"special_clockmaker", &"greed"], [&"special_smith", &"wrath"],
		[&"special_priest", &"pride"]]
	for i in rare.size():
		_ring(i, rare[i][0], rare[i][1])
	var marked := _ring(rare.size(), &"medium", &"lust")
	if marked != null:
		marked.marked = true
	Run.years_sys.add_years(4.0, &"marked_kill")
	Run.years_sys.add_stream(1.0, 22.0, 6, &"marked_spare")
	_trophy(&"purse", &"medium", &"plain", m0, &"usurer")


## Trofeum z zabójstwa – ta sama funkcja systemu co ResolveSystem (`trophies.add`), emituje `trophy_added`.
func _trophy(kind: StringName, weight: StringName, look: StringName, machine: int, special := &"") -> int:
	var v := Run.victims.make_victim(weight, look)
	v.special_id = special
	var t := Run.trophies.add(kind, v, machine)
	return t.id if t != null else -1


## Ofiara przy pierścieniu i (jak po fali z Zsypu).
## _sin: dawny grzech (Z09 – usuniety), argument ignorowany.
func _ring(i: int, weight: StringName, _sin: StringName = &"") -> VictimSystem.VictimInst:
	if i >= Run.chute.rings.size():
		return null
	var v := Run.victims.make_victim(weight, &"plain")
	Run.chute.rings[i] = v
	return v


func _ring_id(i: int) -> int:
	var v: Variant = Run.chute.rings[i] if i < Run.chute.rings.size() else null
	return (v as VictimSystem.VictimInst).id if v != null else -1


## Ocalony na karcie przy Maszynie (SurvivorSystem.on_survivor – jak po ocaleniu w Maszynie).
func _spawn(machine: int, weight: StringName) -> SurvivorSystem.SurvivorInst:
	var v := Run.victims.make_victim(weight, &"plain")
	return Run.survivors.on_survivor(Run.machines.get_inst(machine), v)


func _open_hooks() -> void:
	_decide(&"open_backroom")
	await _frames(2)
	_decide(&"open_room", {"room": "hooks"})
	await _frames(2)


func _tray_ids() -> Array:
	var out: Array = []
	for t: Dictionary in (Run.snapshot().get("trophies", {}) as Dictionary).get("tray", []):
		out.append(int(t["id"]))
	return out


func _first_machine() -> int:
	var ms: Array = Run.snapshot().get("machines", [])
	return int(ms[0]["id"]) if not ms.is_empty() else -1


## Akcja z available_actions o tym id i pasujących params (jak gracz – tylko włączona).
func _decide(id: StringName, params: Dictionary = {}) -> void:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] != id:
			continue
		var ok := true
		for k: String in params:
			if str(a["params"].get(k, "")) != str(params[k]):
				ok = false
		if ok:
			var r := GameAPI.decide({"id": id, "params": a["params"]})
			if not bool(r.get("ok", false)):
				push_warning("m7_screens_probe: %s %s – %s" % [id, params, r])
			return
	push_warning("m7_screens_probe: brak akcji %s %s" % [id, params])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _find(n: Node, name: String) -> Node:
	return n.find_child(name, true, false)
