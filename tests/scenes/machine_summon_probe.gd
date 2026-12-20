# Sonda przywołania Maszyny (Grafik, 18.12.2026): prawdziwa gra (main.tscn), zakładka MASZYNY otwarta jak przyciskiem
# panelu (PanelTabs.open), zakup Maszyny przyciskiem BUILD ekranu (GameAPI.decide build_machine) → zakładka się
# zamyka, na ekranie głównym promień (MachineSummonFx): po kolei Wyrok (czerwony, pentagram), Pokuta (zielony,
# wieniec z krzyżem), Próba (biały, waga) w normalnym tempie. `--colors`: te trzy wprost przez decide.
# Kadry sekwencji i szczytów zapisuje do `--shots=<katalog>` (seq_<i>.png, peak_<rodzina>.png).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/machine_summon_probe.tscn --write-movie X.avi --fixed-fps 60 -- --lang=pl [--shots=<katalog>]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
## chwile sekwencji (s czasu efektu) do arkusza
const SEQ: Array[float] = [0.08, 0.2, 0.29, 0.34, 0.42, 0.6, 0.8, 1.0, 1.2, 1.45]
const PEAK_S := 0.6
const SIGN_S := 1.32  # kadr znaku na posadzce (kolumna już nitką, Maszyna stoi, znak stygnie)

var _shots := ""
var _quick := false  # --quick: tylko pierwszy zakup (szybki podgląd)
var _colors := false  # --colors: tylko kadry szczytu trzech barw (budowa wprost przez decide)
var _variants := false  # --variants: znaki wagi A/B/C na tej samej Maszynie Próby (kadry var_<znak>.png)
var _tabs: PanelTabs
var _host: Control


func _ready() -> void:
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	var lang := "pl"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a == "--quick":
			_quick = true
		elif a == "--colors":
			_colors = true
		elif a == "--variants":
			_variants = true
		elif a.begins_with("--lang="):
			lang = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Meta.tutorial_flags = {}
	Settings.set_value(&"tutorial_skip", true)
	TranslationServer.set_locale(lang)
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _process(_d: float) -> void:
	for n in find_children("*", "Control", true, false):
		if n is TutorialHint:
			(n as CanvasItem).visible = false


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _run() -> void:
	await _wait(0.3)
	GameAPI.start_life({"seed": 3})
	for a in GameAPI.available_actions():
		if a["id"] == &"skip_tutorial" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "skip_tutorial", "params": a.get("params", {})})
	Run.earn(&"blood", 2000, &"probe")
	Run.earn(&"souls", 2000, &"probe")
	Run.scrap = 60
	for i in 8:
		GameAPI.decide({"id": "debug_add_sand"})
	for m: StringName in [&"iron_maiden", &"glass_walk", &"key_chest"]:
		Run.schematics.grant(m, &"debug")
	var tl := find_children("*", "PanelTabs", true, false)
	_tabs = tl[0] as PanelTabs
	_host = find_child("SummonFx", true, false) as Control
	await _wait(1.2)
	if _variants:
		var mid := _build(&"key_chest")
		await _watch(mid, false, "")
		var fv := find_child("Floor", true, false) as FloorView
		for k: int in [MachineSummonFx.SIGN_SCALES, MachineSummonFx.SIGN_SCALES_B, MachineSummonFx.SIGN_SCALES_C]:
			var fx := MachineSummonFx.new()
			fx.sign_override = k
			_host.add_child(fx)
			fx.start(fv.view(mid), &"trial", get_viewport().get_visible_rect().position.y)
			while is_instance_valid(fx) and fx.elapsed() < SIGN_S:
				await get_tree().process_frame
			_shot("var_%d" % k)
			while is_instance_valid(fx):
				await get_tree().process_frame
		get_tree().quit()
		return
	if _colors:
		for m: StringName in [&"iron_maiden", &"glass_walk", &"key_chest"]:
			await _watch(_build(m), false, "peak_%s" % String((DB.machine(m) as MachineDef).family))
			await _wait(0.4)
		get_tree().quit()
		return
	# 1. czerwony – z sekwencją kadrów
	await _buy_in_tab(&"iron_maiden", true)
	await _wait(1.0)
	if _quick:
		get_tree().quit()
		return
	# 2. zielony i biały – w normalnym tempie, tą samą drogą (zakładka MASZYNY → BUILD)
	for m: StringName in [&"glass_walk", &"key_chest"]:
		await _buy_in_tab(m, false)
		await _wait(1.0)
	get_tree().quit()


func _buy_in_tab(m: StringName, seq: bool, slow := 1.0) -> void:
	_tabs.open(&"machines", {"machine": String(m)})
	await _wait(1.4)
	var ms := _tabs.find_child("MachinesScreen", true, false) as MachinesScreen
	if ms == null or not ms.can_build(m):
		push_error("machine_summon_probe: BUILD niedostępny dla %s" % m)
		return
	var before := Run.machines.instances.size()
	ms.press(m)  # 20.12.2026: klik w Maszynę buduje (bez przycisku BUILD)
	print("machine_summon_probe: zakładka po zakupie: '%s'" % _tabs.open_tab)
	if Run.machines.instances.size() == before:
		push_error("machine_summon_probe: zakup nie przeszedł")
		return
	var mid: int = Run.machines.instances[-1].id
	Engine.time_scale = slow
	await _watch(mid, seq, "peak_%s" % String((DB.machine(m) as MachineDef).family))
	Engine.time_scale = 1.0


func _build(m: StringName) -> int:
	var r := GameAPI.decide({"id": "build_machine", "params": {"machine": String(m)}})
	print("machine_summon_probe: build %s → %s" % [m, r])
	return int((r.get("result", {}) as Dictionary).get("machine", Run.machines.instances[-1].id))


## Czeka na koniec efektu Maszyny `mid`; zapisuje kadry sekwencji (seq) i szczytu (peak).
func _watch(mid: int, seq: bool, peak: String) -> void:
	var fx: MachineSummonFx = null
	var seen := false
	var next := 0
	var peak_done := peak == ""
	var sign_done := false
	for i in 600:
		await get_tree().process_frame
		if not seen:
			fx = _host.call(&"fx_for", mid) as MachineSummonFx
			seen = fx != null
			continue
		if not is_instance_valid(fx):
			break
		var t := fx.elapsed()
		if seq and next < SEQ.size() and t >= SEQ[next]:
			_shot("seq_%02d" % next)
			next += 1
		if not peak_done and t >= PEAK_S:
			_shot(peak)
			peak_done = true
		if peak != "" and not sign_done and t >= SIGN_S:
			_shot(peak.replace("peak_", "sign_"))
			sign_done = true


func _shot(n: String) -> void:
	if _shots == "":
		return
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, n])
