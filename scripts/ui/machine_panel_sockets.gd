# MachinePanelSockets – fizyczne oprawy kryształów przy Maszynie w panelu: ramię od bryły, kołnierz (`mpanel_socket`),
# cztery łapy zaciskające się na kamieniu i tabliczka pod spodem (co siedzi w oprawie i co robi). Tyle opraw, ile
# `crystal_slots`; Maszyna bez opraw (poziom I) – węzeł ukryty. `armed` – gracz trzyma kryształ, wolne oprawy świecą.
# `fly_in()` – kryształ leci z zasobnika, taśma `crystal_insert_<id>` (błysk), łapy się
# zamykają; osadzony kamień mieni się (CrystalGlint); kruchy kryształ pęka.
# „Ogranicz ruch” – od razu stan końcowy. Zapis tylko przez panel (`socket_pressed`).
class_name MachinePanelSockets
extends Control

signal socket_pressed(index: int)

const PX := Vector2(176, 176)
const GEM := Vector2(96, 96)  # ikona 32×32 komórki → 3 px na komórkę
const FLASH := Vector2(144, 144)  # klatka taśmy błysku = 1,5 × pudełko kamienia
const CLAW := Vector2(40, 48)
const CLAW_IN := 14.0  # odsunięcie zamkniętej łapy od krawędzi kołnierza
const CLAW_OPEN := -10.0
const ARM := Vector2(240, 48)
const GAP := 14.0
const PLATE_W := 272.0
const PLATE_H := 146.0
const FLY_S := 0.38
const FLY_ARC := 120.0
const CLOSE_S := 0.12
const REST_S := 0.4  # taśma błysku dogrywa, zanim kamień przejdzie w refleks spoczynkowy
const POP_S := 0.22
const POP_STEP_S := 0.09
const BLINK_S := 0.35

var armed := false:
	set(v):
		if v != armed:
			armed = v
			_t = 0.0
			_redraw()
			_fill_plate()
var busy := false  # trwa osadzanie – stan z gry nakłada się dopiero po nim

var arm_dy := 0.0  # o ile ramię schodzi niżej, żeby trafiło w niską Maszynę
var _n := 0
var _crystal := &""
var _built := false
var _family := &""
var _frames: Array[Control] = []
var _plate: Panel
var _hot := -1
var _t := 0.0
var _note := ""
var _tw: Tween


func _init() -> void:
	name = "Sockets"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `slots` – liczba opraw, `crystal` – osadzony (w pierwszej), `built` – Maszyna stoi w Piwnicy.
func setup(slots: int, crystal: StringName, built: bool, family: StringName) -> void:
	if _tw != null:
		_tw.kill()
	busy = false
	armed = false
	_n = slots
	_crystal = crystal
	_built = built
	_family = family
	_note = ""
	UiBits.clear(self)
	_frames.clear()
	visible = slots > 0
	for i in maxi(1, slots):
		_add_socket(i)
	_plate = Panel.new()
	_plate.name = "Plate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 4, Vector4.ZERO, Pal.INK))
	_plate.position = Vector2(-PLATE_W * 0.5, _bottom() + GAP).round()
	_plate.size = Vector2(PLATE_W, PLATE_H)
	add_child(_plate)
	_fill_plate()


func _bottom() -> float:
	return PX.y * 0.5 + (PX.y + GAP) * (_frames.size() - 1)


## Dolna krawędź całości (px lokalne) – panel stawia pod nią przycisk rozbiórki.
func bottom() -> float:
	return _bottom() + GAP + PLATE_H


func _add_socket(i: int) -> void:
	var s := Control.new()
	s.name = "Socket_%d" % i
	s.position = Vector2(-PX.x * 0.5, -PX.y * 0.5 + (PX.y + GAP) * i)
	s.size = PX
	s.pivot_offset = PX * 0.5
	var arm := UiAssets.boxed(&"mpanel_arm", ARM, false)
	arm.name = "Arm"
	arm.position = Vector2(16 - ARM.x, (PX.y - ARM.y) * 0.5 + arm_dy)
	s.add_child(arm)
	s.add_child(UiAssets.boxed(&"mpanel_socket", PX, false))
	add_child(s)
	_frames.append(s)
	if _n <= 0:
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if i == 0 and _crystal != &"":
		s.add_child(_gem(_crystal, PX * 0.5, i))
	for k in 4:
		var hinge := Control.new()
		hinge.name = "Claw_%d" % k
		hinge.position = PX * 0.5
		hinge.rotation_degrees = 90.0 * k
		hinge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var c := UiAssets.boxed(&"mpanel_claw", CLAW, false)
		c.position = _claw_at(i == 0 and _crystal != &"")
		hinge.add_child(c)
		s.add_child(hinge)
	var ring := Control.new()  # na wierzchu: obwódka zaproszenia i najechania
	ring.name = "Ring"
	ring.size = PX
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(_draw_ring.bind(ring, i))
	s.add_child(ring)
	s.mouse_entered.connect(_set_hot.bind(i))
	s.mouse_exited.connect(_set_hot.bind(-1))
	s.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			socket_pressed.emit(i))


func _claw_at(closed: bool) -> Vector2:
	return Vector2(-CLAW.x * 0.5, -PX.y * 0.5 + (CLAW_IN if closed else CLAW_OPEN))


func _gem(id: StringName, at: Vector2, i: int) -> TextureRect:
	var g := UiAssets.boxed(StringName("icon_crystal_%s" % id), GEM)
	g.name = "Gem"
	g.position = at - GEM * 0.5
	var anim := CrystalGlint.new(g)
	g.add_child(anim)
	anim.start(id, GEM.x, i)  # mieni się co kilka sekund; klatka = kadr ikony
	return g


func free_socket(i: int) -> bool:
	return i < _n and _built and not (i == 0 and _crystal != &"")


func _set_hot(i: int) -> void:
	_hot = i
	if i >= 0 and free_socket(i):
		AudioHub.play("ui_hover")
	_redraw()


func _redraw() -> void:
	for f in _frames:
		var r := f.get_node_or_null("Ring") as Control
		if r != null:
			r.queue_redraw()


## Zaproszenie: ośmiokątna obwódka `bone`, miga, dopóki gracz trzyma kryształ; najechanie – pełna.
func _draw_ring(ci: Control, i: int) -> void:
	if busy or not free_socket(i):
		return
	var on := armed and (Settings.reduce_motion or fmod(_t, BLINK_S * 2.0) < BLINK_S)
	if not on and _hot != i:
		return
	var col := Pal.BONE if armed else Pal.FLESH
	var c := PX * 0.5
	for ring: Array in [[92.0, Pal.INK, 10.0], [92.0, col, 5.0]]:
		var pts := PackedVector2Array()
		for k in 9:
			pts.append(c + Vector2.from_angle(TAU / 8.0 * k + TAU / 16.0) * float(ring[0]) / cos(TAU / 16.0))
		ci.draw_polyline(pts, ring[1], ring[2])


func _process(delta: float) -> void:
	if not armed or Settings.reduce_motion:
		return
	var was := int(_t / BLINK_S)
	_t += delta
	if int(_t / BLINK_S) != was:
		_redraw()


# --- tabliczka ------------------------------------------------------------------------------------------------------

func _fill_plate() -> void:
	if _plate == null:
		return
	UiBits.clear(_plate)
	var head := tr("UI_MPANEL_SOCKET_EMPTY")
	var text := tr("UI_MPANEL_SOCKET_PLACE" if armed else "UI_MPANEL_SOCKET_PICK")
	var foot := ""
	if not _built:
		text = tr("UI_MPANEL_SOCKET_LATER")
	elif _crystal != &"":
		head = MachinePanelTray.name_of(_crystal)
		text = MachinePanelTray.effect_of(_crystal, _family)
		foot = tr("UI_MPANEL_LOST")
	elif _note != "":
		text = _note
	var h := UiBits.label(head, &"LabelTitle", Pal.BONE)
	h.uppercase = true
	h.position = Vector2(14, 8)
	_plate.add_child(h)
	_plate.add_child(MachinePanelTray.fitted(text, Pal.BONE_SHADE,
		Rect2(14, 40, PLATE_W - 28, PLATE_H - (68.0 if foot != "" else 46.0))))
	if foot != "":
		var l := UiBits.label(foot, &"LabelLabel", Pal.FLESH)
		l.position = Vector2(14, PLATE_H - 28)
		_plate.add_child(l)


# --- ruch -----------------------------------------------------------------------------------------------------------

## Oprawy wyskakują po kolei, na końcu tabliczka.
func enter(delay: float) -> void:
	if Settings.reduce_motion:
		return
	var i := 0
	for f in _frames:
		f.scale = Vector2.ZERO
		_pop(f, delay + POP_STEP_S * i)
		i += 1
	_plate.modulate.a = 0.0
	var tw := _plate.create_tween()
	tw.tween_property(_plate, "modulate:a", 1.0, POP_S * 0.5).set_delay(delay + POP_STEP_S * i + POP_S * 0.5)


func _pop(f: Control, delay: float) -> void:
	var tw := f.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(AudioHub.play.bind("ui_lock"))
	tw.tween_property(f, "scale", Vector2.ONE, POP_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func deny(i: int) -> void:
	if i < _frames.size():
		LevelPaper.jolt(_frames[i])


## Kryształ `id` leci z `from` (px ekranu) do oprawy `i`. `broke` – kruchy: rozpada się, oprawa zostaje pusta.
func fly_in(i: int, id: StringName, from: Vector2, broke: bool) -> void:
	armed = false
	var s := _frames[i]
	if Settings.reduce_motion:
		_settle(i, id, broke)
		return
	busy = true
	_redraw()
	var g := _gem(id, from - s.get_global_rect().position, i)
	g.z_index = 5
	s.add_child(g)
	var a := g.position
	var b := (PX - GEM) * 0.5
	_tw = create_tween()
	_tw.tween_method(func(k: float) -> void:
		g.position = (a.lerp(b, k) - Vector2(0, sin(k * PI) * FLY_ARC)).round(), 0.0, 1.0, FLY_S) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tw.tween_callback(_flash.bind(s, id, g))
	_tw.tween_interval(CLOSE_S)
	if not broke:
		for k in 4:
			var c := s.get_node("Claw_%d" % k).get_child(0) as Control
			var step := _tw.parallel() if k > 0 else _tw
			step.tween_property(c, "position", _claw_at(true), CLOSE_S).set_trans(Tween.TRANS_QUAD) \
				.set_ease(Tween.EASE_IN)
		_tw.tween_callback(AudioHub.play.bind("ui_lock"))
		for d: float in [4.0, -3.0, 0.0]:
			_tw.tween_property(s, "position:y", s.position.y + d, 0.035)
	_tw.tween_interval(REST_S)
	_tw.tween_callback(_settle.bind(i, id, broke))


## Błysk osadzenia: taśma Animatora w miejscu kamienia (bez taśmy – jasna tarcza).
func _flash(s: Control, id: StringName, g: TextureRect) -> void:
	g.z_index = 0
	s.move_child(g, 2)  # pod łapami
	var strip := StringName("crystal_insert_%s" % id)
	var anim := g.get_child(0) as UiAnim
	if UiAssets.sprite_frames(strip) == null:
		var glow := LevelPaper.art(TabBackdrop.soft_disc(), Rect2(PX * 0.5 - PX * 0.75, PX * 1.5))
		glow.modulate = Color(Pal.BONE, 0.9)
		s.add_child(glow)
		var tw := glow.create_tween()
		tw.tween_property(glow, "modulate:a", 0.0, 0.4)
		tw.tween_callback(glow.queue_free)
		return
	UiAssets.show_in(g, anim, strip, FLASH)
	g.position = (PX - FLASH) * 0.5
	anim.show_frame(anim.hit_frame() - 1)  # opadanie zrobił lot – od klatki uderzenia


func _settle(i: int, id: StringName, broke: bool) -> void:
	var on := armed
	setup(_n, &"" if broke else (id if i == 0 else _crystal), _built, _family)
	armed = on
	if broke:
		_note = tr("UI_MPANEL_BROKE")
		_fill_plate()
		AudioHub.play("ui_error")


## Oprawa numer `i` (px ekranu).
func socket_rect(i: int) -> Rect2:
	return _frames[i].get_global_rect() if i < _frames.size() else Rect2()
