# Pierwszy krok przystanku: dwoje malowanych drzwi w murze lochu – NIMB i Siarka. Wskazane uchylają się i widać za
# nimi kantorek z przedstawicielem. Na tabliczce: firma, czego się spodziewać, ile umów, ryzyko kontroli liczbą
# i przycisk; klik w same drzwi robi to samo. Zamknięte mają łańcuch z kłódką i mówią dlaczego.
# Wybór → `entered(firma)`. Dane: run.side_deals.doors; nic nie liczy.
extends Control

signal entered(firm: String)

const Bits := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const DOOR := Vector2(924, 850)
const AT: Array[Vector2] = [Vector2(24, 118), Vector2(972, 118)]
const FRAME := 8.0
const BOOTH_AT := {"nimbus": Vector2(230, 20), "sulphur": Vector2(-63, 20)}
const BOOTH := Vector2(1050, 810)
const REP := Rect2(254, 126, 416, 512)
const LEAF := Rect2(246, 40, 432, 600)
const LOCK := Rect2(182, 300, 560, 340)
const OPEN_FRAMES := 5
const FRAME_S := 0.05
const PLATE := Rect2(24, 646, 876, 190)
const BUTTON := Vector2(300, 64)
const TEXT_W := 520.0
const CALM := Color(0.82, 0.82, 0.86)
const SHUT := Color(0.42, 0.42, 0.47)

var buttons: Array[PlaqueButton] = []
var _doors: Array[Dictionary] = []  # {firm, room, view, rim, leaf, button, at, t}


func setup(doors: Array) -> void:
	name = "Doors"
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in mini(doors.size(), AT.size()):
		_door(doors[i], AT[i])


## Klatka skrzydła: 0 – zamknięte, ostatnia – otwarte na oścież (testy, sonda).
func leaf_frame(i: int) -> int:
	return int(_doors[i]["at"])


## Skrzydła i tabliczki na ekranie – tego nie zasłania okno samouczka (tutorial/targets.gd).
func keep_clear() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for d in _doors:
		var t := (d["room"] as Control).get_global_transform()
		out.append_array([t * LEAF, t * PLATE])
	return out


func _process(delta: float) -> void:
	for d in _doors:
		var b: PlaqueButton = d["button"]
		if not d["open"]:
			continue
		var room: Control = d["room"]
		var on := b.has_focus() or (room.is_visible_in_tree() and not b.disabled
			and Rect2(Vector2.ZERO, DOOR).has_point(room.get_local_mouse_position()))
		on = on or (b.disabled and int(d["at"]) > 0)  # po decyzji skrzydło zostaje, jak było
		(d["view"] as Control).modulate = Color.WHITE if on else CALM
		(d["rim"] as ColorRect).color = Bits.accent(str(d["firm"])) if on else Pal.ASH_LIGHT
		_swing(d, OPEN_FRAMES - 1 if on else 0, delta)


func _swing(d: Dictionary, to: int, delta: float) -> void:
	var at := int(d["at"])
	if at == to:
		d["t"] = 0.0
		return
	d["t"] = float(d["t"]) + delta
	if Settings.reduce_motion:
		at = to
	elif float(d["t"]) >= FRAME_S:
		at += signi(to - at)
		d["t"] = 0.0
	if at != int(d["at"]):
		d["at"] = at
		(d["leaf"] as TextureRect).texture = Bits.frame(Bits.art(str(d["firm"]), "door_leaf"), at)


func _door(d: Dictionary, at: Vector2) -> void:
	var firm := str(d["firm"])
	var open := bool(d["open"])
	add_child(LevelPaper.rect(Rect2(at, DOOR).grow(FRAME + 3.0), Pal.VOID))
	var rim := LevelPaper.rect(Rect2(at, DOOR).grow(FRAME), Pal.ASH_LIGHT)
	add_child(rim)
	var room := Control.new()
	room.name = "Room_%s" % firm
	room.position = at
	room.size = DOOR
	room.clip_contents = true
	room.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(room)
	var view := Control.new()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.modulate = CALM if open else SHUT
	room.add_child(view)
	view.add_child(LevelPaper.rect(Rect2(Vector2.ZERO, DOOR), Pal.VOID_DEEP))
	if open:
		view.add_child(LevelPaper.art(UiAssets.texture(Bits.art(firm, "booth")), Rect2(BOOTH_AT[firm], BOOTH)))
		view.add_child(LevelPaper.art(Bits.frame(Bits.art(firm, "rep"), Bits.POLITE), REP))
	var leaf := LevelPaper.art(Bits.frame(Bits.art(firm, "door_leaf"), 0), LEAF)
	leaf.name = "Leaf"
	view.add_child(leaf)
	view.add_child(LevelPaper.art(UiAssets.texture(Bits.art(firm, "door_frame")), Rect2(Vector2.ZERO, DOOR)))
	if not open:
		var lock := LevelPaper.art(UiAssets.texture(&"deal_door_lock"), LOCK)
		lock.name = "Lock"
		room.add_child(lock)
	var b := _plate(room, d, firm, open)
	_doors.append({"firm": firm, "open": open, "room": room, "view": view, "rim": rim, "leaf": leaf, "button": b,
		"at": 0, "t": 0.0})
	if open:
		room.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		room.gui_input.connect(_clicked.bind(room, b))


func _clicked(e: InputEvent, room: Control, b: PlaqueButton) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not b.disabled:
		room.accept_event()
		b.pressed.emit()


func _plate(room: Control, d: Dictionary, firm: String, open: bool) -> PlaqueButton:
	var plate := Control.new()
	plate.name = "Plate"
	plate.position = PLATE.position
	plate.size = PLATE.size
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(plate)
	plate.add_child(LevelPaper.rect(Rect2(Vector2(6, 6), PLATE.size), Pal.INK))
	plate.add_child(LevelPaper.rect(Rect2(Vector2.ZERO, PLATE.size), Pal.VOID))
	plate.add_child(LevelPaper.rect(Rect2(3, 3, PLATE.size.x - 6, PLATE.size.y - 6), Pal.BONE))
	plate.add_child(LevelPaper.rect(Rect2(3, 3, PLATE.size.x - 6, 12), Bits.accent(firm)))
	plate.add_child(Bits.typed(tr(str(d["name_key"])), 30, Pal.INK, Rect2(22, 26, PLATE.size.x - 44, 38), true, 20))
	plate.add_child(Bits.typed(tr("SIDE_DOOR_%s_HINT" % firm.to_upper()), 22, Pal.INK,
		Rect2(22, 66, PLATE.size.x - 44, 28)))
	var b := PlaqueButton.make_plain(tr("ACTION_CHOOSE_EVENT_DOOR"), BUTTON)
	b.name = "Open"
	b.position = Vector2(PLATE.size.x - 22 - BUTTON.x, 108)
	b.disabled = not open
	b.pressed.connect(func() -> void: entered.emit(firm))
	if open:
		plate.add_child(Bits.typed("%s   %s" % [Bits.risk(float(d["risk_pct"])),
			Bits.text("SIDE_DOOR_DEALS_FMT", {"n": int(d["deals"])})], 22, Pal.BLOOD, Rect2(22, 108, TEXT_W, 32), true))
		plate.add_child(Bits.typed(Bits.text("SIDE_DOOR_CHANCE_FMT", {"a": Bits.chance(float(d["chance_before"])),
			"b": Bits.chance(float(d["chance_after"]))}), 20, Pal.INK, Rect2(22, 142, TEXT_W, 28)))
	else:
		plate.add_child(Bits.typed(Bits.text("WHY_" + str(d["why"]).to_upper()), 28, Pal.BLOOD,
			Rect2(22, 116, TEXT_W, 40), true))
	plate.add_child(b)
	buttons.append(b)
	return b
