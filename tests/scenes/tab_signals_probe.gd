# Sonda sygnałów na zakładkach prawego panelu (Grafik, 24.12.2026): prawdziwa gra (main.tscn), każda sytuacja na
# świeżym życiu i PRAWDZIWYM stanie (naczynie gotowe, schemat z `grant`, sklep nieodwiedzony) – kadr 1920×1080.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/tab_signals_probe.tscn -- --shots=<katalog> [--rm]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
## [nazwa, naczynie gotowe, nowy schemat, nowy sklep, wariant sklepu]
const CASES := [["zwykle", false, false, false, 1], ["alembik", true, false, false, 1],
	["schemat", false, true, false, 1], ["sklep1", false, false, true, 1], ["sklep2", false, false, true, 2],
	["wszystko1", true, true, true, 1], ["wszystko2", true, true, true, 2], ["otwarty", true, true, true, 1]]

var _shots := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a == "--rm":
			Settings.reduce_motion = true
	Save.enabled = false
	Settings.persist = false
	TranslationServer.set_locale("pl")
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	await _wait(0.3)
	for c: Array in CASES:
		GameAPI.start_life({"seed": 2})
		await _wait(0.8)
		var tabs := find_children("*", "PanelTabs", true, false)[0] as PanelTabs
		TabSignal.shop_variant = int(c[4])
		if not c[3]:  # sklep już obejrzany
			tabs.open(&"shop")
			await _wait(0.2)
			tabs.close()
		if c[1]:
			var sv := Run.survivors
			sv.brew(sv.spawn(15))
			sv.cauldrons[0].left_ticks = 1
			sv.tick(1)
		if c[2]:
			_grant()
		if c[0] == "otwarty":
			tabs.open(&"shop")
		tabs.refresh()
		await _wait(1.8)  # po wejściu / podskoku, szczyt pulsu
		for id: StringName in [&"machines", &"shop", &"alembic"]:
			print("PROBE %s %s fresh=%s" % [c[0], id, tabs.button(id).fresh])
		_shot(str(c[0]))
	get_tree().quit()


func _grant() -> void:
	for n: Dictionary in (Run.snapshot().get("schematics", {}) as Dictionary).get("nodes", []):
		if str(n.get("state", "")) != "bought" and str(n.get("machine", "")) != "":
			Run.schematics.grant(StringName(str(n["id"])), SchematicSystem.SOURCE_DEBUG)
			return


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png(_shots.path_join(n + ".png"))
