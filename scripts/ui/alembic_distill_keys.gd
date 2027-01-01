# AlembicDistillKeys – jedyne dwa przyciski panelu destylacji, obok siebie we wnęce pod zegarem (autor 24.12.2026:
# „takie same jak taby”): te same kamienne tabliczki co zakładki głównego panelu – arkusz `panel_tab_stones` i układ
# `_tab_stone` ze slotów ramy, wiersze i ruch jak w PanelTabButton. Ikony: dłoń (bierz; three.js →
# art/v3/three/alembic_distill/pack_icons.py) i kapsuła z demonem (destyluj;
# art/v3/three/alembik_naczynia/gen_icons.py); arkusz: kolumny = klatki, wiersze = spoczynek (szara), wskazana,
# niedostępna; kapsuła ma taką trójkę na każdy stopień naczynia (`level` – im dalej, tym demon większy i bliżej
# wyrwania). Odstęp i osadzenie we wnęce też jak w zakładkach (bez kolumny pośrodku). Wskazana ożywa: dłoń zaciska
# się, demon w kapsule się kołysze, mgła faluje, w rowku zapala się pasek. Bez napisów i bez dymków (autor
# 30.12.2026). W czasie losowania niedostępne. Klik, klawisze 1 / 2 albo strzałki i zatwierdzenie. Sam wygląd i wybór
# – decyzję wykonuje AlembicDistillFlow (`chosen`). „Ogranicz ruch” – bez unoszenia i klatek, zmienia się tylko kamień
# i kolor ikony.
class_name AlembicDistillKeys
extends Control

signal chosen(id: String)

const IDS: Array[String] = ["take", "more"]
const KEY_SIZE := Vector2(78, 120)  # lico tabliczki
const KEY_AT: Array[Vector2] = [Vector2(216, 765), Vector2(302, 765)]  # środki; odstęp 86 px jak w zakładkach
const ICONS: Array[StringName] = [&"distill_ico_take", &"distill_ico_go"]
const ICON_SIZE := Vector2(64, 72)
const ICON_Y := 52.0  # środek ikony od góry lica, jak w zakładkach
const STONE_COL: Array[int] = [0, 2]  # kafle arkusza zakładek
const BAR: Array[Color] = [Pal.BONE_SHADE, Pal.GRACE]  # pasek w rowku wskazanej
## ruch wskazanej ikony: kolejność klatek i klatki/s
const LOOPS: Array = [[0, 1, 2, 3, 4, 5, 5, 5, 5, 5, 5, 4, 3, 2, 1, 0, 0, 0], [0, 1, 2, 3, 4, 5, 6, 7]]
const LOOP_FPS: Array[float] = [14.0, 9.0]
const PRESS_S := 0.16
const GO_TIERS := 4  # stopnie kapsuły w arkuszu (`AlembicSlot.TIERS`)

var level := 0:  # udane ponowne destylacje – wygląd kapsuły
	set(v):
		level = v
		_keys[1].tier = clampi(v, 0, GO_TIERS - 1)

var _on := false
var _cursor := -1
var _keys: Array[Pad] = []


func _init() -> void:
	name = "Keys"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var pad := Pad.new()
		pad.setup(i)
		pad.position = KEY_AT[i] - KEY_SIZE * 0.5
		pad.pressed.connect(_on_key)
		pad.pointed.connect(func(k: Pad) -> void: _point(_keys.find(k)))
		add_child(pad)
		_keys.append(pad)


func is_open() -> bool:
	return _on


## Zapala klawisze i czeka na wybór.
func open() -> void:
	_on = true
	for k in _keys:
		k.on = true
	_point(-1)
	for i in _keys.size():  # kursor już stoi na tabliczce
		if is_visible_in_tree() and Rect2(Vector2.ZERO, KEY_SIZE).has_point(_keys[i].get_local_mouse_position()):
			_point(i)
	AudioHub.play("stone_press", {"pitch": 1.2, "volume_db": -4.0})


func close() -> void:
	_on = false
	for k in _keys:
		k.on = false


## Zatwierdzenie wskazanego klawisza.
func accept() -> void:
	if _on and _cursor >= 0:
		_keys[_cursor].press()


func key(id: String) -> Pad:
	return _keys[IDS.find(id)]


func _point(i: int) -> void:
	_cursor = i
	for k in _keys.size():
		_keys[k].lit = k == i


func _on_key(id: String) -> void:
	if not _on:
		return
	close()
	AudioHub.play("ui_click")
	await get_tree().create_timer(PRESS_S).timeout
	chosen.emit(id)


func _unhandled_input(e: InputEvent) -> void:
	if not _on or not is_visible_in_tree():
		return
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode in [KEY_1, KEY_2]:
		_keys[k.keycode - KEY_1].press()
	elif e.is_action_pressed(&"ui_right") or e.is_action_pressed(&"ui_left"):
		_point(1 if e.is_action_pressed(&"ui_right") else 0)
	elif e.is_action_pressed(&"ui_accept") and _cursor >= 0:
		accept()
	else:
		return
	get_viewport().set_input_as_handled()


class Pad:
	extends Control

	signal pressed(id: String)
	signal pointed(pad: Pad)

	var on := false:
		set(v):
			on = v
			_look()
	var lit := false:
		set(v):
			lit = v
			_look()

	var tier := 0:
		set(v):
			tier = v
			_look()

	var _i := 0
	var _id := ""
	var _down := 0.0
	var _t := 0.0  # czas wskazania
	var _frame := 0
	var _stones: Texture2D
	var _icon: Texture2D

	func setup(i: int) -> void:
		_i = i
		_id = AlembicDistillKeys.IDS[i]
		name = "Key_%s" % _id
		size = AlembicDistillKeys.KEY_SIZE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_stones = UiAssets.texture(PanelTabButton.STONES)
		_icon = UiAssets.texture(AlembicDistillKeys.ICONS[i])
		mouse_entered.connect(func() -> void:
			if on:
				AudioHub.play("ui_hover")
				pointed.emit(self))
		mouse_exited.connect(func() -> void: lit = false)
		_look()

	func state() -> String:
		if _down > 0.0:
			return "down"
		return "off" if not on else ("hover" if lit else "idle")

	func _look() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
		queue_redraw()

	func press() -> void:
		if not on:
			return
		_down = AlembicDistillKeys.PRESS_S
		pressed.emit(_id)
		_look()

	func _process(delta: float) -> void:
		if _down > 0.0:
			_down -= delta
			if _down <= 0.0:
				_look()
		var f := 0
		if not Settings.reduce_motion:
			var loop: Array = AlembicDistillKeys.LOOPS[_i]
			_t = _t + delta if state() == "hover" else 0.0
			f = loop[int(_t * AlembicDistillKeys.LOOP_FPS[_i]) % loop.size()]
			if state() == "down":
				f = _frame if _i == 1 else loop.max()
		if f != _frame:
			_frame = f
			queue_redraw()

	func _draw() -> void:
		var st := state()
		var row: int = {"idle": PanelTabButton.ROW_IDLE, "hover": PanelTabButton.ROW_HOVER,
			"down": PanelTabButton.ROW_DOWN, "off": PanelTabButton.ROW_OFF}[st]
		var dy := 0.0
		if not Settings.reduce_motion:
			dy = PanelTabButton.SINK if st == "down" else (-PanelTabButton.LIFT if st == "hover" else 0.0)
		var m := SidePanelSlots.meta("_tab_stone", {}) as Dictionary
		if _stones != null and not m.is_empty():
			var cell := Vector2(float(m["cell"][0]), float(m["cell"][1]))
			var at := Vector2(-float(m["face"][0]), -float(m["face"][1]) + dy)
			draw_texture_rect_region(_stones, Rect2(at, cell),
				Rect2(Vector2(AlembicDistillKeys.STONE_COL[_i], row) * cell, cell))
			if st == "hover" or st == "down":
				var b: Array = m["bar"]
				var bar := Rect2(at + Vector2(float(b[0]), float(b[1])), Vector2(float(b[2]), float(b[3])))
				var col := AlembicDistillKeys.BAR[_i]
				for g in PanelTabButton.BAR_GLOW:
					draw_rect(bar.grow(g.x), Color(col, g.y))
				draw_rect(bar, col)
		if _icon == null:
			return
		var ic := AlembicDistillKeys.ICON_SIZE
		var from := Vector2(_frame, {"idle": 0, "hover": 1, "down": 1, "off": 2}[st] + tier * 3) * ic
		var pos := Vector2(size.x * 0.5, AlembicDistillKeys.ICON_Y + dy) - ic * 0.5
		draw_texture_rect_region(_icon, Rect2(pos.round(), ic), Rect2(from, ic))

	func _gui_input(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			press()
