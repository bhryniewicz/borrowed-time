# Żelazna roleta – jedno przejście wszystkich pełnych scen trasy (01.01.2027, autor: „przejście między salami
# a eventami trzeba jakoś lepiej zrobić”): sala ↔ spotkanie, wybór drzwi, Sklep. Dwie płyty z listew paska trasy
# zjeżdżają się od góry i od dołu, składając pieczęć firmy; za nimi zmienia się scena; płyty się rozsuwają, sztandar
# wjeżdża z lewej, a druki z prawej, jeden po drugim. Wyjście: druki najpierw odjeżdżają w prawo.
# Pasek trasy jest cały czas nad płytami: kopia żywego paska (`RouteBar.mirror`), za zamkniętymi płytami przesuwa się
# na miejsce w nowej scenie, a wózek jedzie dalej.
# Dziecko TransitionLayer; wołają je PanelTabs i RoomChoiceScreen przez `TransitionLayer.play_full` / `enter_full`:
# `play(stara scena)` – scena przechodzi tutaj i znika za płytami (null = ostatnia klatka ekranu);
# `enter(nowa scena)` – jej sztandar i druki wjadą po otwarciu. Dwie zmiany pod rząd (spotkanie → drzwi) to jedno
# zamknięcie, sali między nimi nie widać. W trakcie nie działa mysz, klawiatura ani pad; nic nie wstrzymuje i nic nie
# zmienia w stanie gry. „Ogranicz ruch” – zamiast tego krótkie przenikanie (TransitionLayer).
# Nowa scena pokazuje druki metodą `stop_sheets() -> Array`; Sklep nie ma jej – jego kamienie stoją w `Row`.
# Czasy: `ui.stop_shutter`.
extends Control

const BAR := "res://scenes/ui/route/route_bar.tscn"  # bez preload: pasek → PanelTabs → przejście to pętla
const PATH := "ui.stop_shutter."
const ROUTE_GROUP := &"route_bar"
const SOUND_CLOSE := "trans_room_gate_slam"
const SOUND_OPEN := "trans_room_gate_open"
const SLAT_H := 90.0
const SLAT := Rect2(0, 25, 24, 141)  # ogniwo paska trasy bez pustych rzędów
const PLAIN := Rect2(1, 25, 2, 141)  # jego gładka część
const RIVET_W := 15.0
const RIVET_STEP := 320.0
const EDGE_H := 64.0  # gładka belka przy styku
const OVER := 12.0  # tyle płyta wystaje poza ekran (wstrząs)
const LIGHT := Vector2(0.62, 1.12)  # jasność listew: przy brzegu ekranu, przy styku
const SEAL := 620.0
const SEAL_A := 0.6
const SHADOW_H := 22.0
const SHAKE: Array[float] = [5.0, -3.0, 1.0]
const SHAKE_S := 0.033
const AWAY := 60.0  # druk czeka tyle za brzegiem ekranu


## Połowa rolety; `up` – górna. Rysuje się raz, potem tylko jeździ.
class Plate extends Control:
	var up := true

	func _draw() -> void:
		var tex := UiAssets.texture(&"route_link")
		draw_rect(Rect2(Vector2.ZERO, size), Pal.VOID_DEEP)  # szczeliny między listwami nie prześwitują
		var n := ceili((size.y - EDGE_H) / SLAT_H)
		for i in n:
			var k := lerpf(LIGHT.y, LIGHT.x, float(i) / maxf(1.0, n - 1.0))
			var tone := Color(k, k, k)
			var y := EDGE_H + SLAT_H * i
			if up:
				y = size.y - y - SLAT_H
			draw_texture_rect_region(tex, Rect2(0, y, size.x, SLAT_H), PLAIN, tone)
			var x := size.x * 0.5 - RIVET_STEP * (ceilf(size.x / RIVET_STEP * 0.5) + (0.5 if i % 2 == 0 else 0.0))
			while x < size.x:
				draw_texture_rect_region(tex, Rect2(x - RIVET_W * 0.5, y, RIVET_W, SLAT_H), SLAT, tone)
				x += RIVET_STEP
		var edge := size.y - EDGE_H if up else 0.0
		var lit := LIGHT.y * 1.15
		draw_texture_rect_region(tex, Rect2(0, edge, size.x, EDGE_H), PLAIN, Color(lit, lit, lit))
		var seal := Vector2.ONE * SEAL
		var at := Vector2((size.x - SEAL) * 0.5, (size.y if up else 0.0) - SEAL * 0.5)
		var stamp := UiAssets.texture(&"undevil_stamp")
		var half := Rect2(at if up else Vector2(at.x, 0), seal * Vector2(1, 0.5))
		var src := Rect2(Vector2(0, 0.0 if up else 0.5) * stamp.get_size(), stamp.get_size() * Vector2(1, 0.5))
		draw_texture_rect_region(stamp, half, src, Color(Pal.STEEL_DARK, SEAL_A))
		for i in int(SHADOW_H):  # cień płyty na scenie
			var sy := size.y + i if up else -1.0 - i
			draw_rect(Rect2(0, sy, size.x, 1), Color(Pal.VOID_DEEP, 0.7 * (1.0 - i / SHADOW_H)))


## Klawisze i pad w trakcie przejścia przepadają. Ostatni węzeł drzewa: dostaje zdarzenia przed ekranami gry.
class Lock extends Node:
	var owner_view: Control

	func _input(e: InputEvent) -> void:
		if is_instance_valid(owner_view) and owner_view.visible and not e is InputEventMouse \
				and not e.is_action(&"toggle_fullscreen"):
			get_viewport().set_input_as_handled()


var _t := 0.0
var _lead := 0.0  # odjazd druków przed ruszeniem płyt
var _old := Control.new()  # stara scena pod płytami
var _shot := TextureRect.new()
var _top := Plate.new()
var _low := Plate.new()
var _bar: Control
var _bar_from := Vector2.ZERO
var _bar_k := Vector2.ONE
var _leaving: Control
var _scene: Control
var _hit := false
var _opened := false
var _lock := Lock.new()


func _ready() -> void:
	name = "StopShutter"
	process_priority = 1  # po żywym pasku: kopia ma wózek z tej samej klatki
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_low.up = false
	_bar = (load(BAR) as PackedScene).instantiate()
	for c: Control in [_old, _top, _low, _bar]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	for c: Control in [_old, _shot]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_old.add_child(_shot)
	_old.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED  # starej sceny nie da się już kliknąć
	_old.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_bar.remove_from_group(ROUTE_GROUP)
	_bar.gate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.gate.focus_mode = Control.FOCUS_NONE
	_lock.name = "StopShutterLock"
	_lock.owner_view = self
	get_tree().root.add_child.call_deferred(_lock)
	hide()
	for s: Signal in [EventBus.life_started, EventBus.life_ended]:
		s.connect(func(_p: Dictionary) -> void: finish())


func _exit_tree() -> void:
	if is_instance_valid(_lock):
		_lock.queue_free()


static func s_of(key: String) -> float:
	return float(DB.balance.get_value(PATH + key, 0.0))


func active() -> bool:
	return visible


## Płyty jeszcze się nie rozsuwają – scenę pod nimi można zmienić.
func closing() -> bool:
	return visible and not _opened


func play(leaving: Control) -> void:
	if closing():
		_scene = null
		_drop_old_scene(leaving)
		return
	finish()
	var was := _live_bar(true)
	_bar_from = was.get_global_transform().origin if was != null else Vector2.ZERO
	_bar_k = was.scale if was != null else Vector2.ONE
	_bar.visible = was != null
	if was != null:
		_bar.mirror(was)
	_lead = 0.0
	_shot.texture = null
	if leaving != null:
		_take(leaving)
		_lead = s_of("lead_s")
	else:
		var img := get_viewport().get_texture().get_image()
		if img != null and not img.is_empty():
			_shot.texture = ImageTexture.create_from_image(img)
	_old.visible = true
	_t = 0.0
	_hit = false
	_opened = false
	visible = true
	_layout()
	_apply()


## Scena, która stoi za płytami.
func enter(scene: Control) -> void:
	if visible:
		_scene = scene


func finish() -> void:
	if not visible:
		return
	visible = false
	_move_cast(1.0e6)
	_scene = null
	_drop_old()
	_shot.texture = null


## Stara scena pod płyty: nie działa, pasek trasy rysuje już kopia.
func _take(scene: Control) -> void:
	var stop := scene.get_node_or_null(^"RouteStop")
	if stop != null:
		stop.visible = false
		stop.queue_free()
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	scene.reparent(_old, false)
	scene.name = "Leaving"
	_leaving = scene


func _drop_old() -> void:
	_old.visible = false
	_drop_old_scene(_leaving)
	_leaving = null


static func _drop_old_scene(scene: Control) -> void:
	if scene != null and is_instance_valid(scene) and not scene.is_queued_for_deletion():
		scene.queue_free()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if GameAPI.menu_open or _t >= _end_s():
		finish()
		return
	_apply()


func _shut_at() -> float:
	return _lead + s_of("close_s")


func _open_at() -> float:
	return _shut_at() + s_of("hold_s")


func _cast_at() -> float:
	return _open_at() + s_of("cast_after_s")


func _end_s() -> float:
	var open := _open_at() + s_of("open_s")
	var n := sheets(_scene).size()
	return maxf(open, _cast_at() + s_of("sheet_s") + s_of("sheet_gap_s") * (n - 1)) if n > 0 else open


func _layout() -> void:
	var h := ceilf(size.y * 0.5) + OVER
	for p: Plate in [_top, _low]:
		if p.size != Vector2(size.x, h):
			p.size = Vector2(size.x, h)
			p.queue_redraw()


func _apply() -> void:
	_layout()
	var p := clampf((_t - _lead) / maxf(0.01, s_of("close_s")), 0.0, 1.0)
	var shut := p * p
	var bump := 0.0
	if _t >= _shut_at():
		if not _hit:
			_hit = true
			_drop_old()
			AudioHub.play(SOUND_CLOSE)
		var i := int((_t - _shut_at()) / SHAKE_S)
		bump = SHAKE[i] if i < SHAKE.size() else 0.0
	if _t >= _open_at():
		if not _opened:
			_opened = true
			AudioHub.play(SOUND_OPEN)
		shut = 1.0 - smoothstep(0.0, 1.0, (_t - _open_at()) / maxf(0.01, s_of("open_s")))
	var mid := size.y * 0.5
	var away := (mid + SHADOW_H) * (1.0 - shut)
	_top.position = Vector2(0, roundf(mid - _top.size.y - away + bump))
	_low.position = Vector2(0, roundf(mid + away + bump))
	_move_leaving()
	_move_cast(_t - _cast_at())
	_move_bar()


## Kopia paska: stan z żywego paska, miejsce – ze starego na nowe za zamkniętymi płytami.
func _move_bar() -> void:
	var live := _live_bar()
	if live == null:
		_bar.visible = _bar.visible and not _opened
		return
	_bar.visible = true
	_bar.mirror(live)
	var k := smoothstep(_shut_at() - s_of("close_s") * 0.25, _open_at() + s_of("open_s") * 0.5, _t)
	_bar.scale = _bar_k.lerp(live.scale, k)
	_bar.position = Vector2(roundf(lerpf(_bar_from.x, live.get_global_transform().origin.x, k)), live.TOP)


## Pasek widoczny na ekranie: z pełnej sceny, a bez niej – z sali. `leaving` – także z drzwi, które właśnie zniknęły.
func _live_bar(leaving := false) -> Control:
	var out: Control = null
	for b: Control in get_tree().get_nodes_in_group(ROUTE_GROUP):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and (out == null or b.on_stop or not out.on_stop):
			out = b
	if out == null and leaving:
		for b: Control in get_tree().get_nodes_in_group(ROUTE_GROUP):
			if b.on_stop:
				out = b
	return out


## Druki sceny od lewej.
static func sheets(scene: Variant) -> Array:
	if not is_instance_valid(scene):
		return []
	var s := scene as Control
	if s.has_method(&"stop_sheets"):
		return s.call(&"stop_sheets")
	var row := s.get_node_or_null(^"Field/Stage/Row")
	var out: Array = row.get_children() if row != null else []
	var reset := s.get_node_or_null(^"Field/Stage/Reset") as Control
	return out + [reset] if reset != null and reset.visible else out


static func _banner(scene: Control) -> Control:
	return scene.get_node_or_null(^"Field/ScreenBanner") as Control


static func shift(c: Control, x: float) -> void:
	c.offset_transform_enabled = x != 0.0
	c.offset_transform_position = Vector2(roundf(x), 0)


## Wjazd: sztandar z lewej, druki z prawej; `t` < 0 – jeszcze za brzegiem.
func _move_cast(t: float) -> void:
	if not is_instance_valid(_scene) or not _scene.is_inside_tree():
		return
	var banner := _banner(_scene)
	if banner != null:
		shift(banner, -banner.size.x * pow(1.0 - clampf(t / maxf(0.01, s_of("banner_s")), 0.0, 1.0), 3.0))
	var list := sheets(_scene)
	for i in list.size():
		var k := clampf((t - s_of("sheet_gap_s") * i) / maxf(0.01, s_of("sheet_s")), 0.0, 1.0)
		shift(list[i], _way(list[i], size.x) * pow(1.0 - k, 3.0))


func _move_leaving() -> void:
	if not is_instance_valid(_leaving):
		return
	slide_out(_leaving, _t, size.x)


## Odjazd ze sceny: sztandar w lewo, druki w prawo, od prawego; `t` – s od początku.
static func slide_out(scene: Control, t: float, width: float) -> void:
	var banner := _banner(scene)
	if banner != null:
		shift(banner, -banner.size.x * pow(clampf(t / maxf(0.01, s_of("out_s")), 0.0, 1.0), 2.0))
	var list := sheets(scene)
	for i in list.size():
		var wait := s_of("out_gap_s") * (list.size() - 1 - i)
		var k := clampf((t - wait) / maxf(0.01, s_of("out_s")), 0.0, 1.0)
		shift(list[i], _way(list[i], width) * k * k)


## Od miejsca druku do zupełnego zniknięcia za prawym brzegiem.
static func _way(c: Control, width: float) -> float:
	return width - c.get_global_transform().origin.x + c.offset_transform_position.x + AWAY
