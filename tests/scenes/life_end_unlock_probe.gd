# Sonda nagrania końca życia z odblokowaniem postaci (Grafik, 21.12.2026): prawdziwy boot.tscn → menu → NEW LIFE →
# Piwnica z kilkoma sekundami piasku → śmierć → plansza odblokowania (malowanie) → podsumowanie → następne życie.
# Klika myszą jak gracz. Skróty: Meta.lives_played = 1 (Rzeźnik odblokowuje się po 2. życiu), samouczek wyłączony,
# piasek po starcie obcięty do --sand s. Zapis gracza chroni osobny XDG_DATA_HOME. Log kroków: linie `LEU t=…`.
# Użycie: XDG_DATA_HOME=<pusty> xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/life_end_unlock_probe.tscn --write-movie X.avi --fixed-fps 30 \
#   [-- --sand=9 --paint=e4a --locale=pl]
extends Node

const BOOT := "res://scenes/main/boot.tscn"

var _t := 0.0
var _sand := 9.0
var _cursor: Polygon2D


func _ready() -> void:
	_start.call_deferred()  # sonda musi przeżyć change_scene_to_file (boot → main)


func _process(delta: float) -> void:
	_t += delta


func _start() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	Settings.content_warning_seen = true
	Settings.intro_seen = true
	Settings.tutorial_skip = true
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--sand="):
			_sand = float(v)
		elif a.begins_with("--paint="):
			CharPaintStage.variant = v
		elif a.begins_with("--locale="):
			Settings.locale = v
	_make_cursor()
	for sig: StringName in [&"screen_changed", &"life_started", &"life_settled", &"character_unlocked"]:
		EventBus.connect(sig, func(p: Dictionary) -> void:
			_log("event %s %s" % [sig, {"id": p.get("id", ""), "from": p.get("from", ""), "char": p.get("character", "")}]))
	tree.change_scene_to_file(BOOT)
	_run.call_deferred()


func _run() -> void:
	var menu := await _wait_for(MainMenuScreen, 8.0) as MainMenuScreen
	if menu == null:
		_log("BRAK menu głównego")
		get_tree().quit(1)
		return
	Meta.lives_played = 1
	Settings.tutorial_skip = true
	await _wait(2.5)  # animacja nabicia logo połyka pierwszy klik
	await _press(menu._buttons.get_node_or_null("NewLife") as Control)
	var guard := 0.0
	while not Run.is_alive and guard < 10.0:
		await _wait(0.1)
		guard += 0.1
	if not Run.is_alive:
		_log("STOP: życie nie ruszyło po NEW LIFE (ekran %s) – zmienił się przepływ menu" % GameAPI.between_screen)
		get_tree().quit(1)
		return
	var cut := Hourglass.sand_s() - _sand
	if cut > 0.0:
		Hourglass.remove_sand(DB.balance.s_to_ticks(cut), &"debug")
	_log("życie trwa, piasek %.1f s" % Hourglass.sand_s())
	while Run.is_alive and guard < 60.0:
		await _wait(0.1)
		guard += 0.1
	_log("ŚMIERĆ (piasek 0)")
	var unlock := await _wait_for(CharacterUnlockScreen, 12.0) as CharacterUnlockScreen
	if unlock != null:
		_log("EKRAN odblokowania – malowanie start")
		while is_instance_valid(unlock) and unlock._art.busy():
			await _wait(0.05)
		_log("malowanie gotowe")
		await _wait(2.0)
		await _press(unlock.get_node_or_null("Continue") as Control)
		_log("klik CONTINUE")
	var summ := await _wait_for(LifeSummaryScreen, 6.0) as LifeSummaryScreen
	if summ != null:
		_log("EKRAN podsumowania na wierzchu")
		while _curtain(summ) != "":
			var c := _curtain(summ)
			_log("kurtyna: %s" % c)
			while _curtain(summ) == c:
				await _wait(0.05)
		_log("podsumowanie widoczne")
		await _wait(4.0)
		await _press(_begin_button(summ))
		_log("klik BEGIN LIFE")
	await _wait(4.0)
	_log("KONIEC ekran=%s stan=%s" % [GameAPI.between_screen, GameAPI.state])
	get_tree().quit()


## Warstwa zasłaniająca podsumowanie (animacja śmierci / płonący Stół) albo "".
func _curtain(summ: LifeSummaryScreen) -> String:
	if not is_instance_valid(summ):
		return ""
	for c in summ.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is ParchmentBurn:
			return "ParchmentBurn"
		if c is LifeSummaryScreen.DemonDeath:
			return "DemonDeath"
	return ""


## Główny przycisk ekranu (BEGIN LIFE n) – ostatnia tabliczka PlaqueButton.
func _begin_button(root: Node) -> Control:
	var out: Control = null
	for n in root.find_children("*", "BaseButton", true, false):
		if n is PlaqueButton and (n as Control).is_visible_in_tree():
			out = n as Control
	return out


func _make_cursor() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_cursor = Polygon2D.new()
	_cursor.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(8, 23), Vector2(14, 36),
		Vector2(19, 34), Vector2(13, 21), Vector2(23, 21)])
	_cursor.color = Pal.BONE
	_cursor.position = Vector2(1500, 900)
	layer.add_child(_cursor)


func _wait_for(cls: Variant, max_s: float) -> Node:
	var t := 0.0
	while t < max_s:
		for n in get_tree().root.find_children("*", "", true, false):
			if is_instance_of(n, cls) and not n.is_queued_for_deletion() and n.is_node_ready():
				return n
		await _wait(0.05)
		t += 0.05
	return null


func _press(c: Control) -> void:
	if c == null or not is_instance_valid(c):
		_log("press: brak przycisku")
		return
	var at := c.get_global_rect().get_center()
	var from := _cursor.position
	for i in 14:
		_cursor.position = from.lerp(at, smoothstep(0.0, 1.0, (i + 1) / 14.0))
		var m := InputEventMouseMotion.new()
		m.position = _cursor.position
		m.global_position = _cursor.position
		get_tree().root.push_input(m)
		await get_tree().process_frame
	await _wait(0.2)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = at
		e.global_position = at
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		get_tree().root.push_input(e)
		await _wait(0.08)


func _log(s: String) -> void:
	print("LEU t=%.2f %s" % [_t, s])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
