# MachinePanelSockets – gniazda kryształów na druku KARTY MASZYNY (autor 27.12.2026): 1–3 ośmiokątne oprawy
# (`mpanel_socket`) obok siebie, każda z czterema łapami i podpisem pod spodem (pismo DocFont). Kryształy wchodzą po
# kolei: `crystals[i]` siedzi w oprawie `i`. Pusta oprawa zaprasza mrugającym plusem, najechana dostaje obwódkę; klik
# w dowolną = `pressed` (panel otwiera zasobnik). `active` – oprawa, dla której zasobnik jest otwarty.
# `land()` – kryształ dotarł do oprawy: błysk (taśma `crystal_insert_<id>` od klatki uderzenia), łapy się zaciskają,
# na końcu `settled`; osadzony kamień mieni się (CrystalGlint); kruchy pęka i oprawa zostaje pusta.
# „Ogranicz ruch” – kamień przenika na miejsce, plus nie mruga. Nic nie zapisuje.
class_name MachinePanelSockets
extends Control

signal pressed(index: int)
signal settled

const SIZE := Vector2(474, 428)
const PX := Vector2(176, 176)
const GEM := Vector2(96, 96)  # kadr kamienia (ilustracja 128 px)
const FLASH := Vector2(144, 144)  # klatka taśmy błysku = 1,5 × pudełko kamienia
const CLAW := Vector2(40, 48)
const CLAW_IN := 14.0  # odsunięcie zamkniętej łapy od krawędzi kołnierza
const CLAW_OPEN := -10.0
const RING_R := 92.0
const CENTER_Y := 138.0
const SCALE_3 := 0.75  # trzy oprawy: siatka ×4 → ×3
const TEXT_Y := 244.0
const NAME_H := 30.0
const TEXT_W_MAX := 400.0
const FOOT := Rect2(0, 402, 474, 22)
const HEAD_PX := 23
const NAME_PX := 24
const NAME_MIN_PX := 14
const TEXT_PX := 21
const TEXT_MIN_PX := 14
const CAST := Vector2(5, 7)  # cień oprawy na papierze
const CAST_A := 0.4
const PLUS := 8.0  # ramię plusa: kwadraty 8 px (siatka oprawy ×4)
const BLINK_S := 0.7
const CLOSE_S := 0.12
const REST_S := 0.4  # taśma błysku dogrywa, zanim kamień przejdzie w refleks spoczynkowy
const FADE_S := 0.2
const POP_S := 0.22
const POP_STEP_S := 0.09

var busy := false  # trwa osadzanie – stan z gry nakłada się dopiero po nim
var active := -1:
	set(v):
		if v != active:
			active = v
			_redraw()

var _n := 0
var _crystals: Array[StringName] = []
var _family := &""
var _sig := ""
var _frames: Array[Control] = []
var _texts: Array[Control] = []
var _hot := -1
var _lit := true  # faza mrugania plusa
var _t := 0.0
var _broken := -1  # oprawa, w której pękł kruchy kryształ
var _off := false
var _tw: Tween


func _init() -> void:
	name = "Sockets"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `slots` – liczba opraw, `crystals` – osadzone, w kolejności opraw. Ten sam stan nic nie przebudowuje.
func setup(slots: int, crystals: Array, family: StringName) -> void:
	var sig := str([slots, crystals, family])
	if busy or sig == _sig:
		return
	_sig = sig
	_n = slots
	_family = family
	_crystals.clear()
	for c: Variant in crystals:
		_crystals.append(StringName(str(c)))
	_rebuild()


func _rebuild() -> void:
	if _tw != null:
		_tw.kill()
	busy = false
	UiBits.clear(self)
	_frames.clear()
	_texts.clear()
	visible = _n > 0
	_label(tr("UI_MSHEET_CRYSTAL" if _n == 1 else "UI_MSHEET_CRYSTALS"), HEAD_PX, true, Pal.INK,
		Rect2(0, 0, SIZE.x, NAME_H), self).name = "Head"
	for i in _n:
		_add_socket(i)
		_add_text(i)
	if not _crystals.is_empty():
		var foot := _label(tr("UI_MPANEL_LOST"), 16, false, Pal.SCAB_DARK, FOOT, self)
		foot.name = "Lost"
		foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _scale() -> float:
	return SCALE_3 if _n > 2 else 1.0


func _column() -> float:
	return SIZE.x / float(maxi(1, _n))


func _add_socket(i: int) -> void:
	var s := Control.new()
	s.name = "Socket_%d" % i
	s.size = PX
	s.pivot_offset = PX * 0.5
	s.scale = Vector2.ONE * _scale()
	s.position = Vector2(roundf(_column() * (i + 0.5)), CENTER_Y) - PX * 0.5
	var cast := UiAssets.boxed(&"mpanel_socket", PX, false)
	cast.position = CAST
	cast.modulate = Color(Pal.VOID, CAST_A)
	s.add_child(cast)
	s.add_child(UiAssets.boxed(&"mpanel_socket", PX, false))
	add_child(s)
	_frames.append(s)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE if _off else Control.MOUSE_FILTER_STOP
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var full := i < _crystals.size()
	if full:
		s.add_child(_gem(_crystals[i], i))
	else:
		var plus := Control.new()
		plus.name = "Plus"
		plus.size = PX
		plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plus.draw.connect(_draw_plus.bind(plus, i))
		s.add_child(plus)
	for k in 4:
		var hinge := Control.new()
		hinge.name = "Claw_%d" % k
		hinge.position = PX * 0.5
		hinge.rotation_degrees = 90.0 * k
		hinge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var c := UiAssets.boxed(&"mpanel_claw", CLAW, false)
		c.position = _claw_at(full)
		hinge.add_child(c)
		s.add_child(hinge)
	var ring := Control.new()  # na wierzchu: obwódka najechania i otwartego zasobnika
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
			pressed.emit(i))


func _claw_at(closed: bool) -> Vector2:
	return Vector2(-CLAW.x * 0.5, -PX.y * 0.5 + (CLAW_IN if closed else CLAW_OPEN))


func _gem(id: StringName, i: int) -> TextureRect:
	var g := UiAssets.boxed(StringName("icon_crystal_%s" % id), GEM)
	g.name = "Gem"
	g.position = (PX - GEM) * 0.5
	var anim := CrystalGlint.new(g)
	g.add_child(anim)
	anim.start(id, GEM.x, i)  # mieni się co kilka sekund; klatka = kadr ikony
	return g


# --- podpisy --------------------------------------------------------------------------------------------------------

## Pod oprawą: nazwa kryształu i jego działanie w tej Maszynie; pusta – zaproszenie.
func _add_text(i: int) -> void:
	var w := minf(_column() - 10.0, TEXT_W_MAX)
	var box := Control.new()
	box.name = "Text_%d" % i
	box.position = Vector2(roundf(_column() * (i + 0.5) - w * 0.5), TEXT_Y)
	box.size = Vector2(w, FOOT.position.y - TEXT_Y)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_texts.append(box)
	var full := i < _crystals.size()
	var head := MachinePanelTray.name_of(_crystals[i]) if full else tr("UI_MPANEL_SOCKET_EMPTY")
	var text := tr("UI_MPANEL_SOCKET_OPEN")
	if full:
		text = short_effect(_crystals[i], _family)
	elif i == _broken:
		text = tr("UI_MPANEL_BROKE")
	var px := NAME_PX
	while px > NAME_MIN_PX and DocFont.BOLD.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		px -= 1
	_label(head, px, true, Pal.BLOOD if full else Pal.INK, Rect2(0, 0, w, NAME_H), box)
	var l := LevelPaper.body(text, Pal.INK if full else Pal.SCAB_DEEP, Rect2(0, NAME_H, w, box.size.y - NAME_H - 4))
	l.name = "Effect"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MachineSheet.fit(l, text, TEXT_PX, TEXT_MIN_PX, false)
	box.add_child(l)
	for c: Label in box.get_children():
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func _label(s: String, px: int, bold: bool, col: Color, r: Rect2, to: Control) -> Label:
	var l := LevelPaper.ink(s, px, col, r)
	DocFont.apply(l, px, bold)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	to.add_child(l)
	return l


## Działanie kryształu bez nazwy rodzaju na początku („Wyrok: +20% Krwi.” → „+20% Krwi.”) – rodzaj stoi na druku.
static func short_effect(id: StringName, family: StringName) -> String:
	var s := MachinePanelTray.effect_of(id, family)
	var k := s.find(": ")
	if k < 0:
		return s
	s = s.substr(k + 2)
	return s.left(1).to_upper() + s.substr(1)


# --- stan -----------------------------------------------------------------------------------------------------------

## Pierwsza pusta oprawa (−1 – wszystkie zajęte); następny kryształ trafi właśnie do niej.
func next_free() -> int:
	return _crystals.size() if _crystals.size() < _n else -1


func occupied(i: int) -> bool:
	return i < _crystals.size()


## Karta schodzi pod następną – gniazda już nie reagują.
func retire() -> void:
	_off = true
	active = -1
	_hot = -1
	for f in _frames:
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Miejsce kamienia w oprawie `i` (px ekranu).
func gem_rect(i: int) -> Rect2:
	var s := GEM * _scale()
	var at := get_global_transform() * Vector2(roundf(_column() * (i + 0.5)), CENTER_Y)
	return Rect2(at - s * 0.5, s)


func _set_hot(i: int) -> void:
	_hot = i
	if i >= 0 and not busy:
		AudioHub.play("ui_hover")
	_redraw()


func _redraw() -> void:
	for f in _frames:
		for id: String in ["Ring", "Plus"]:
			var c := f.get_node_or_null(id) as Control
			if c != null:
				c.queue_redraw()


## Obwódka na papierze: krwista; otwarty zasobnik – grubsza.
func _draw_ring(ci: Control, i: int) -> void:
	if i != active and (i != _hot or busy or _off):
		return
	var w := 6.0 if i == active else 4.0
	for ring: Array in [[Pal.INK, w + 4.0], [Pal.BLOOD, w]]:
		var pts := PackedVector2Array()
		for k in 9:
			pts.append(PX * 0.5 + Vector2.from_angle(TAU / 8.0 * k + TAU / 16.0) * RING_R / cos(TAU / 16.0))
		ci.draw_polyline(pts, ring[0], ring[1])


## Plus w pierwszej pustej oprawie mruga; w dalszych stoi przygaszony.
func _draw_plus(ci: Control, i: int) -> void:
	if busy and i == active:
		return
	var col := Pal.FLESH_DARK
	if i == active or i == _hot:
		col = Pal.BONE
	elif i == next_free() and _lit:
		col = Pal.FLESH
	var c := PX * 0.5
	for d: Vector2 in [Vector2(PLUS * 5.0, PLUS), Vector2(PLUS, PLUS * 5.0)]:
		ci.draw_rect(Rect2(c - d * 0.5, d), col)


func _process(delta: float) -> void:
	if Settings.reduce_motion or busy or next_free() < 0:
		return
	_t += delta
	var lit := fmod(_t, BLINK_S * 2.0) < BLINK_S
	if lit != _lit:
		_lit = lit
		_redraw()


# --- ruch -----------------------------------------------------------------------------------------------------------

## Oprawy wyskakują po kolei, za nimi podpisy.
func enter(delay: float) -> void:
	if Settings.reduce_motion:
		return
	for i in _frames.size():
		var f := _frames[i]
		var t0 := delay + POP_STEP_S * i
		f.scale = Vector2.ZERO
		var tw := f.create_tween()
		tw.tween_interval(t0)
		tw.tween_callback(AudioHub.play.bind("ui_lock"))
		tw.tween_property(f, "scale", Vector2.ONE * _scale(), POP_S).set_trans(Tween.TRANS_BACK) \
			.set_ease(Tween.EASE_OUT)
		_texts[i].modulate.a = 0.0
		_texts[i].create_tween().tween_property(_texts[i], "modulate:a", 1.0, POP_S * 0.5).set_delay(t0 + POP_S * 0.5)


func deny(i: int) -> void:
	if i >= 0 and i < _frames.size():
		LevelPaper.jolt(_frames[i])


## Kryształ `id` jest już w oprawie `i` (zapisany w grze): błysk i zacisk łap. `broke` – kruchy, pękł.
func land(i: int, id: StringName, broke: bool) -> void:
	busy = true
	_redraw()
	_texts[i].visible = false  # „pusta oprawa” znika od razu, podpis kryształu przychodzi z `_settle()`
	var s := _frames[i]
	var g := _gem(id, i)
	s.add_child(g)
	s.move_child(g, 2)  # na oprawie, pod łapami
	_tw = create_tween()
	if Settings.reduce_motion:
		g.modulate.a = 0.0
		_tw.tween_property(g, "modulate:a", 1.0, FADE_S)
		_tw.tween_callback(_settle.bind(i, id, broke))
		return
	_flash(s, id, g)
	if not broke:
		for k in 4:
			var c := s.get_node("Claw_%d" % k).get_child(0) as Control
			var step := _tw.parallel() if k > 0 else _tw
			step.tween_property(c, "position", _claw_at(true), CLOSE_S).set_trans(Tween.TRANS_QUAD) \
				.set_ease(Tween.EASE_IN)
		for d: float in [4.0, -3.0, 0.0]:
			_tw.tween_property(s, "position:y", s.position.y + d, 0.035)
	_tw.tween_interval(REST_S)
	_tw.tween_callback(_settle.bind(i, id, broke))


## Błysk osadzenia: taśma Animatora w miejscu kamienia (bez taśmy – jasna tarcza).
func _flash(s: Control, id: StringName, g: TextureRect) -> void:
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
	_broken = i if broke else -1
	if broke:
		AudioHub.play("ui_error")
	else:
		_crystals.append(id)
	active = -1
	_sig = str([_n, _crystals.map(func(c: StringName) -> String: return String(c)), _family])
	_rebuild()
	settled.emit()
