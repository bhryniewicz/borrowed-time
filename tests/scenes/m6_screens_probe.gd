# Zrzuty kontrolne M6 faza B (Grafik) na PRAWDZIWYM stanie: karta Ocalonego przy Maszynie (zwykły i rzadki),
# okno klasy, pomocnicy przy Maszynach (kadr taśm, WAITING / UNPAID, droga po ofiarę), popup Próby z punktami
# pomocnika, ekrany Chóru i Alembiku, Próg na mapie Zaplecza i okno Progu, zakładka HELPERS, kafel Dusz
# `CHOIR n/3+1`, `!n` na ROOMS – w prawdziwej grze (main.tscn). Stan przez GameAPI (start_life, decide, advance);
# Ocaleni powstają tą samą funkcją systemu co po ocaleniu w Maszynie (`SurvivorSystem.on_survivor`, jak testy GUT),
# zasoby wpisane tylko w tej scenie (jak Run.earn w m5_screens_probe). Bez zapisu Meta.
# Użycie: godot --path . res://tests/scenes/m6_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 30 -- --state=cellar|choice|choir|alembic|backroom|threshold|helpers|reduced|walk [--locale=pl]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "cellar"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false  # Q-266: sonda/test nie zapisuje pliku gracza
	Settings.tutorial_skip = true  # samouczek modalny (D250) nie zasłania ekranu sondy
	Settings.blood_mode = &"reduced" if _state == "reduced" else &"full"
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Meta.tutorial_flags = {}
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"souls", 900, &"probe")
	Run.scrap = 40
	for i in 12:
		_decide(&"debug_add_sand")
	_decide(&"debug_buy_schematics")
	_decide(&"build_machine", {"machine": "sand_cage"})
	_decide(&"build_machine", {"machine": "glass_walk"})
	var trial := _mid("key_chest")
	var verdict := _mid("sand_cage")
	var penance := _mid("glass_walk")
	# pomocnicy z Lady (najem – prawdziwa ścieżka), przypisani: Kat → Wyrok, Spowiednik → Próba
	_decide(&"buy_counter", {"item": "hire_executioner"})
	if _state != "choice":  # okno klasy z wolnym miejscem pomocnika
		_decide(&"buy_counter", {"item": "hire_confessor"})
	for h: Dictionary in _helpers():
		var to := verdict if str(h["class"]) == "executioner" else trial
		if int(h["machine"]) != to:
			_decide(&"helper_assign", {"helper": int(h["id"]), "machine": to})
	# Chór: dwóch zwykłych; Alembik: zwykły (gotowy po 3:00) + Szczególny w drugim kotle (w połowie)
	for w in [&"light", &"heavy"]:
		_decide(&"survivor_choir", {"survivor": _spawn(verdict, w).id})
	_decide(&"survivor_alembic", {"survivor": _spawn(penance, &"light").id})
	await _advance(90.0)
	_decide(&"alembic_buy_cauldron")
	_decide(&"survivor_alembic", {"survivor": _spawn(trial, &"medium", &"smith").id})
	await _advance(92.0)
	# Próg: Niewinny i Szczególny po 30 s karty (rare_timeout)
	_spawn(penance, &"innocent")
	_spawn(trial, &"medium", &"usurer")
	await _advance(31.0)
	if _state == "reduced":  # Kat bez Krwi w chwili pobrania utrzymania → UNPAID (nikt w tym czasie nie zarabia)
		var back := {}
		for h: Dictionary in _helpers():
			back[int(h["id"])] = int(h["machine"])
			_decide(&"helper_unassign", {"helper": int(h["id"])})
		for h: Dictionary in _helpers():
			if str(h["class"]) == "executioner":
				Run.blood = 0
				await _advance(float((h["upkeep"] as Dictionary)["next_s"]) + 0.05)
		for hid: int in back:
			_decide(&"helper_assign", {"helper": hid, "machine": back[hid]})
	if _state != "cellar":  # wolne miejsce w Chórze – przycisk CHOIR aktywny
		_decide(&"choir_buy_seat")
	if _state == "cellar":  # ofiara przy pierścieniu do podświetlenia Prób
		for i in 40:
			if _ring_victims() > 0:
				break
			await _advance(0.5)
	# karty przy Maszynach: zwykły (15 s) i rzadki Niewinny (30 s)
	var card := _spawn(verdict, &"light")
	if _state in ["choice", "choir", "alembic", "backroom", "threshold"]:
		_spawn(penance, &"innocent")
	await _frames(3)
	var cellar := _find(get_tree().root, "Cellar")
	var rp := _find(get_tree().root, "SidePanel")
	match _state:
		"choice":
			var fl := _find(get_tree().root, "Floor")
			fl.set(&"_expanded", card.id)
			fl.call(&"sync_m6")
			await _frames(2)
			var c: Node = (fl.get(&"_cards") as Dictionary).get(card.id)
			if c != null:
				c.call(&"_open_choice")
		"choir", "alembic":
			_decide(&"open_backroom")
			await _frames(2)
			_decide(&"open_room", {"room": _state})
		"backroom", "threshold":
			_decide(&"open_backroom")
			await _frames(2)
			if _state == "threshold":
				var b := _find(get_tree().root, "BackroomScreen")
				if b != null:
					b.call(&"open_threshold")
		"helpers":
			if rp != null:
				rp.call(&"open_category", &"helpers")
				var tab := _find(rp, "HelpersTab")
				if tab != null:
					tab.set(&"selected", 1)
		"walk":  # droga Kata po ofiarę – w środku `fetch_s`
			var fl2 := _find(get_tree().root, "Floor")
			for h: Dictionary in _helpers():
				if str(h["class"]) == "executioner":
					fl2.call(&"helper_walk", int(h["id"]), _ring_feet(), 6.0)
		"cellar", "reduced":
			_select_trial_victim(cellar)
	await _frames(1)
	if rp != null:
		rp.call(&"refresh_status")


## Ocalony na karcie przy Maszynie – ta sama funkcja systemu co po ocaleniu (ResolveSystem → on_survivor).
func _spawn(machine: int, weight: StringName, special := &"") -> SurvivorSystem.SurvivorInst:
	var v := Run.victims.make_victim(weight, weight)
	v.special_id = special
	return Run.survivors.on_survivor(Run.machines.get_inst(machine), v)


## Czas życia płynie (GameAPI.advance – build debug), potem klatki dla UI.
func _advance(s: float) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(s))
	await _frames(2)


func _helpers() -> Array:
	return (Run.snapshot().get("helpers", {}) as Dictionary).get("list", [])


## Zaznacza ofiarę przy pierścieniu → podświetlenie Maszyn z `50% LIVE · +10 CONFESSOR` na Próbie.
func _select_trial_victim(cellar: Node) -> void:
	for r: Variant in (Run.snapshot().get("chute", {}) as Dictionary).get("rings", []):
		if r is Dictionary:
			cellar.call(&"_select", int((r as Dictionary)["id"]))
			return


func _ring_victims() -> int:
	var n := 0
	for r: Variant in (Run.snapshot().get("chute", {}) as Dictionary).get("rings", []):
		if r is Dictionary:
			n += 1
	return n


func _ring_feet() -> Vector2:
	var wall := _find(get_tree().root, "Wall")
	for r: Variant in (Run.snapshot().get("chute", {}) as Dictionary).get("rings", []):
		if r is Dictionary and wall != null:
			var p: Variant = wall.call(&"victim_feet", int((r as Dictionary)["id"]))
			if p is Vector2 and p != Vector2.INF:
				return p
	return Vector2(400, 200)


func _mid(def: String) -> int:
	for m: Dictionary in Run.snapshot().get("machines", []):
		if str(m["def"]) == def:
			return int(m["id"])
	return -1


## Akcja z available_actions o tym id i pasujących params.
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
				push_warning("m6_screens_probe: %s %s – %s" % [id, params, r.get("reason", r.get("why", ""))])
			return
	push_warning("m6_screens_probe: brak akcji %s %s" % [id, params])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _find(n: Node, name: String) -> Node:
	return n.find_child(name, true, false)
