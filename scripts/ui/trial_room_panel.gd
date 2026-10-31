# Sala Prob (M8, D-040, docs/mechaniki/rooms.md) – nakladka nad scena Piwnicy (lewa czesc 480 px), bez pauzy
# (tylko wiedza, jak Kronika). Tablica Proba × grzech z Rooms.trial_room_rows() (szansa przed HELP/HINDER,
# SIN MATCH jak tabliczka grzechu: BLOOD + obrys ALARM) i podglad kolejki Rooms.queue_trial_preview().
# Zaokraglenie jak ResolveSystem.trial_chance_percent (roundi(p × 100)). UI niczego nie liczy.
# Specyfikacja: docs/grafika/ekrany/rooms.md.
class_name TrialRoomPanel
extends CanvasLayer

const LABEL_W := 92
const CELL := Vector2(48, 18)
const CELL_STEP := 50
const ROW_STEP := 20
## Kolumna Proby w tablicy (ikona + nazwa nad komorka).
const COL_W := 88
const TIGHT := preload("res://assets/fonts/silkscreen_tight.tres")

var _panel: Panel
var _body: Control


func _init() -> void:
	layer = 15
	visible = false


func _ready() -> void:
	_panel = Panel.new()
	_panel.name = "Panel"
	_panel.position = Vector2(8, 8)
	_panel.size = Vector2(464, 344)
	add_child(_panel)
	var title := Label.new()
	title.theme_type_variation = &"Heading"
	title.text = "TRIALROOM_TITLE"
	title.position = Vector2(10, 7)
	_panel.add_child(title)
	_body = Control.new()
	_body.name = "Body"
	_body.position = Vector2(10, 28)
	_body.size = Vector2(444, 284)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_body)
	var close := Button.new()
	close.name = "Close"
	close.text = "CHRONICLE_CLOSE"
	close.focus_mode = Control.FOCUS_NONE
	close.position = Vector2(364, 318)
	close.size = Vector2(90, 16)
	close.add_theme_stylebox_override(&"normal", UiUtil.box(Pal.ASH, Pal.VOID, 2, 2))
	close.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 2, 2))
	close.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.ASH, Pal.BONE, 2, 2))
	for st: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		close.add_theme_color_override(st, Pal.BONE)
	close.pressed.connect(hide_panel)
	_panel.add_child(close)
	Events.queue_changed.connect(refresh)
	Events.nest_changed.connect(func(_n: int) -> void: refresh())
	Events.key_unlocked.connect(func(_k: StringName) -> void: refresh())
	Events.life_started.connect(hide_panel)
	Events.envelope_opened.connect(func(_id: StringName, _n: int) -> void: hide_panel())


## Bez Klucza do Sali Prob panel sie nie otwiera (Rooms.is_unlocked).
func show_panel() -> bool:
	if not Rooms.is_unlocked(Rooms.TRIAL_ROOM):
		return false
	visible = true
	refresh()
	return true


func hide_panel() -> void:
	visible = false


func refresh() -> void:
	if _body == null or not visible:
		return
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var cap := UiUtil.caption(tr("TRIALROOM_TABLE"), Pal.FLESH_DARK)
	cap.position = Vector2(0, 0)
	_body.add_child(cap)
	var rows := Rooms.trial_room_rows()
	var sins: Array[StringName] = []
	var traps: Array[StringName] = []
	for r: Dictionary in rows:
		if not sins.has(r.sin_id):
			sins.append(r.sin_id)
		if not traps.has(r.trap_id):
			traps.append(r.trap_id)
	if rows.is_empty():
		var none := UiUtil.body(tr("TRIALROOM_NO_TRIALS"), Pal.SAND)
		none.position = Vector2(0, 12)
		_body.add_child(none)
		return
	# Naglowek kolumn: Proby (ikona + nazwa); wiersze: grzechy (tabliczka) – 7 wierszy miesci sie w pionie.
	for j in traps.size():
		var t := DB.trap(traps[j])
		var hx := LABEL_W + j * COL_W
		if t != null and t.sprite_idle != null:
			var ic := UiUtil.sprite(t.sprite_idle, 1)
			ic.position = Vector2(hx, 26 - t.sprite_idle.get_height())
			_body.add_child(ic)
		var nm := UiUtil.caption(tr(t.name_key) if t != null else String(traps[j]), Pal.BONE)
		nm.add_theme_font_override(&"font", TIGHT)
		nm.position = Vector2(hx + 20, 17)
		nm.size = Vector2(COL_W - 22, 8)
		nm.clip_text = true
		_body.add_child(nm)
	var y := 30
	for sid in sins:
		var s := DB.get_def(&"sins", sid) as SinDef
		var plate := UiUtil.sin_plate(tr(s.name_key) if s != null else String(sid), false)
		if plate != null:
			plate.position = Vector2(0, y + 4)
			_body.add_child(plate)
		for r: Dictionary in rows:
			if r.sin_id != sid:
				continue
			var cell := _cell(float(r.chance), bool(r.sin_match))
			cell.position = Vector2(LABEL_W + traps.find(r.trap_id) * COL_W, y)
			_body.add_child(cell)
		y += ROW_STEP
	# Kolejka: kazda ofiara × zbudowane Proby.
	y += 10
	var qcap := UiUtil.caption(tr("TRIALROOM_QUEUE"), Pal.FLESH_DARK)
	qcap.position = Vector2(0, y)
	_body.add_child(qcap)
	y += 12
	var preview := Rooms.queue_trial_preview()
	if preview.is_empty():
		var e := UiUtil.body(tr("TRIALROOM_QUEUE_EMPTY"), Pal.SAND)
		e.position = Vector2(0, y - 2)
		_body.add_child(e)
		return
	var by_victim: Dictionary = {}
	var order: Array[StringName] = []
	for p: Dictionary in preview:
		var vid := StringName(p.victim_id)
		if not by_victim.has(vid):
			by_victim[vid] = []
			order.append(vid)
		(by_victim[vid] as Array).append(p)
	for vid in order:
		if y > 270:
			break
		var entries: Array = by_victim[vid]
		var s := DB.get_def(&"sins", StringName(entries[0].sin_id)) as SinDef
		var plate := UiUtil.sin_plate(tr(s.name_key) if s != null else "?", false)
		if plate != null:
			plate.position = Vector2(0, y + 4)
			_body.add_child(plate)
		var x := LABEL_W
		for p: Dictionary in entries:
			if x + 96 > 444:
				break
			var lab := UiUtil.caption(tr("TRIALROOM_NEST") % (int(p.nest_id) + 1), Pal.SAND)
			lab.add_theme_font_override(&"font", TIGHT)
			lab.position = Vector2(x, y + 5)
			_body.add_child(lab)
			var cell := _cell(float(p.chance), bool(p.sin_match))
			cell.position = Vector2(x + 34, y)
			_body.add_child(cell)
			x += 34 + CELL_STEP + 8
		y += ROW_STEP


## Komorka szansy: VOID-2 + ramka ASH, tekst BONE-SHADE; SIN MATCH: BLOOD + obrys ALARM, tekst BONE.
func _cell(chance: float, sin_match: bool) -> Panel:
	var p := Panel.new()
	p.size = CELL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.BLOOD if sin_match else Pal.VOID_2, Pal.ALARM if sin_match else Pal.ASH, 1))
	var l := UiUtil.caption("%d%%" % roundi(clampf(chance, 0.0, 1.0) * 100.0), Pal.BONE if sin_match else Pal.BONE_SHADE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 5)
	l.size = Vector2(CELL.x, 8)
	p.add_child(l)
	return p
