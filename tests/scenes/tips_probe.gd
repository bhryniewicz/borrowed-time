# Sonda dymków Piwnicy i prawego panelu (Grafik, 24.12.2026): prawdziwa gra (main.tscn), mysz przez zdarzenia viewportu
# (dymki silnika z `tooltip_text` działają jak u gracza). Każdy kadr = plik PNG w `--shots`.
# Użycie: HOME=<scratch>/home xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/tips_probe.tscn -- --shots=<katalog> [--lang=en]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const TIP_WAIT_S := 1.1  # opóźnienie dymku silnika + zapas

var _shots := ""
var _lang := "pl"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a.begins_with("--lang="):
			_lang = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	TranslationServer.set_locale(_lang)
	Meta.perks_owned = [&"sand_reserve", &"slow_grains", &"borrowed_minute", &"steady_hand"]
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _act(id: StringName) -> void:
	for a in GameAPI.available_actions():
		if a["id"] == id and bool(a.get("enabled", false)):
			GameAPI.decide({"id": String(id), "params": a.get("params", {})})
			return


func _run() -> void:
	await _wait(0.3)
	GameAPI.start_life({"seed": 14, "character": "clockmaker"})
	Run.blood = 25400
	Run.souls = 1180
	for i in 4:
		_act(&"build_machine")
	Run.helpers.add(&"executioner", HelperSystem.ORIGIN_RECRUIT)
	EventBus.currency_changed.emit({})
	await _wait(2.5)
	for k: String in ["blood", "souls", "slots"]:
		await _hover("waluta_" + k, _by_name("Cur_" + k))
	await _hover("moc_klasy", _by_name("Crest"))
	await _hover("menu", _by_name("MenuCorner"))
	await _hover("maszyna", _first("MachineView"))
	await _hover("pomocnik", _helper_sprite())
	var strip := _by_name("PerkStrip") as PerkStrip
	if strip != null and not strip.tiles().is_empty():
		strip.hover_tile(0)
		await _wait(0.25)
		_shot("perk")
		strip.toggle_scroll(0)
		await _wait(1.6)
		_shot("perk_papirus")
		strip.scroll().close()
	_move(Vector2(700, 700))
	var cellar := _first("Cellar")
	if cellar != null and _first("HelperView") != null:
		cellar.call(&"_open_helper_popup", int(_first("HelperView").get("helper_id")))
		await _wait(0.4)
		_shot("okienko_pomocnika")
		cellar.call(&"_close_popup")
	var wall := _first("WallView")
	if wall != null:
		wall.call(&"_toggle_tip")
		await _wait(0.4)
		_shot("zsyp")
		wall.call(&"_toggle_tip")
	if cellar != null:
		cellar.call(&"_field_toast", tr("HUD_REEL_SURVIVOR_SOULS").format({"n": 12}), &"icon_soul")
		await _wait(0.2)
		_shot("komunikat_pola")
	get_tree().quit()


func _hover(shot: String, c: Control) -> void:
	if c == null:
		print("BRAK ", shot)
		return
	_move(Vector2(700, 700))
	await _wait(0.2)
	var at := (c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)).get_center()
	_move(at - Vector2(2, 0))
	await _wait(0.05)
	_move(at)
	await _wait(TIP_WAIT_S)
	_shot(shot)


func _move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	get_viewport().push_input(e)


func _by_name(n: String) -> Control:
	var f := get_tree().root.find_children(n, "Control", true, false)
	return f[0] as Control if not f.is_empty() else null


func _first(cls: String) -> Control:
	var f := get_tree().root.find_children("*", cls, true, false)
	if f.is_empty() and cls == "Cellar":
		return _by_name("Cellar")
	return f[0] as Control if not f.is_empty() else null


func _helper_sprite() -> Control:
	var h := _first("HelperView")
	return h.get("_sprite") as Control if h != null else null


func _shot(n: String) -> void:
	if _shots != "":
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, n])
