# Zrzut kontrolny Z01 (Grafik): dolna krawędź ekranów przy aspect=expand w różnych rozmiarach okna.
# Uruchamia istniejącą scenę-sondę (m3…m12) jako dziecko i po `--wait` sekundach zapisuje obraz okna
# (tekstura viewportu w PRAWDZIWYM rozmiarze okna – --write-movie zapisuje zawsze 1920×1080, więc tu go nie używamy).
# Użycie: HOME=<scratch>/home godot --path . --resolution 1280x800 res://tests/scenes/z01_capture.tscn \
#   -- --probe=m4 --state=cellar --out=<plik>.png [--wait=3.0]
extends Node

var _probe := "m4"
var _out := ""
var _wait := 3.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe="):
			_probe = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
		elif a.begins_with("--out="):
			_out = a.get_slice("=", 1)
		elif a.begins_with("--wait="):
			_wait = float(a.get_slice("=", 1))
	Settings.persist = false  # Q-266: sonda/test nie zapisuje pliku gracza
	Settings.content_warning_seen = true  # bez ostrzeżenia i intro nad ekranem (sondy m12 ustawiają swoje stany same)
	Settings.intro_seen = true
	if "--dump-hints" in OS.get_cmdline_user_args():  # D250: samouczek modalny blokowałby akcje sondy
		Settings.tutorial_skip = true
	if _probe == "life":  # Koniec życia: start, minuta piasku, debug_end_life → life_summary (wszystkie postacie
		# już odblokowane – bez planszy odblokowania)
		Save.enabled = false
		Meta.lives_played = 3
		Meta.characters_unlocked = [&"condemned", &"butcher", &"penitent", &"clockmaker", &"gambler"] as Array[StringName]
		add_child((load("res://scenes/main/main.tscn") as PackedScene).instantiate())
		_end_life.call_deferred()
		_shoot.call_deferred()
		return
	var path := "res://tests/scenes/%s_screens_probe.tscn" % _probe
	if not ResourceLoader.exists(path):
		path = "res://tests/scenes/%s_menu_probe.tscn" % _probe
	add_child((load(path) as PackedScene).instantiate())
	_shoot.call_deferred()


func _end_life() -> void:
	GameAPI.start_life({"seed": 3})
	GameAPI.advance(DB.balance.s_to_ticks(60.0))
	GameAPI.decide({"id": &"debug_end_life", "params": {}})


func _shoot() -> void:
	await get_tree().create_timer(_wait).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var vis := get_viewport().get_visible_rect().size
	print("Z01 window=%s visible=%s image=%s" % [DisplayServer.window_get_size(), vis, img.get_size()])
	if _out != "":
		img.save_png(_out)
	if "--dump-hints" in OS.get_cmdline_user_args():  # D250: widoczne cele samouczka `hint_<id>` z prostokątami
		_dump_hints()
	if "--dump-stop" in OS.get_cmdline_user_args():  # pełnoekranowe kontrolki łapiące mysz (STOP) – kurtyny przejść
		_dump(get_tree().root, vis)
	get_tree().quit()


func _dump(n: Node, vis: Vector2) -> void:
	if n is Control:
		var c := n as Control
		if c.is_visible_in_tree() and c.mouse_filter == Control.MOUSE_FILTER_STOP and c.size.x >= vis.x - 1.0 \
				and c.size.y >= vis.y - 1.0:
			var sc: Script = c.get_script()
			print("Z01 STOP %s %s script=%s" % [c.get_path(), c.size, sc.resource_path if sc != null else "-"])
	for ch in n.get_children():
		_dump(ch, vis)


func _dump_hints() -> void:
	var seen := {}
	for n: Node in get_tree().root.find_children("*", "", true, false):
		for g: StringName in n.get_groups():
			if String(g).begins_with("hint_") and n is Control and (n as Control).is_visible_in_tree():
				var k := String(g).substr(5)
				var r := TutorialModal.target_rect(n as Control)
				if not seen.has(k) and r.has_area():
					seen[k] = r
	var ids := seen.keys()
	ids.sort()
	for k: String in ids:
		print("HINT %s %s" % [k, seen[k]])
