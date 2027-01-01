# Wskazywanie gniazda (autor 27.12.2026: „klikamy Maszynę, wychodzimy na ekran główny i pokazujemy, na który slot
# chcemy ją kupić”). `build(machine)` – po pieczątce w spisie, `move(inst)` – z druku stojącej Maszyny. Wolne gniazda
# mają białą poświatę (01.01.2027), duch Maszyny skacze do gniazda pod kursorem, wokół niego koło zasięgu
# (`range_px`, 0 = cała sala), nad nim karteczka z kosztem. Klik w gniazdo = `build_machine` / `move_machine` ze `slot`;
# odmowa pokazuje powód z logiki.
# Rezygnacja bez kosztu: Esc, prawy przycisk, klik obok gniazda (także w panel), start fali, inny ekran, koniec życia.
# Strzałki wskazują gniazdo, Enter stawia; Enter, Spacja i PLAY nie ruszają w tym czasie fali ani automatu, bo węzeł
# leży na całym ekranie i sam bierze klawisze. Zegara nie zatrzymuje.
# Logika nie zna tego trybu – jest tylko tutaj (`placing()` dla zakładek, dróg i samouczka).
extends Control

const VIEW := preload("res://scripts/ui/nests/nest_view.gd")
const RANGE := preload("res://shaders/nest_range.gdshader")
const BUILD := &"build_machine"
const MOVE := &"move_machine"
const POLL_S := 0.2
const GRAB := Rect2(-78, -132, 156, 166)  # pole gniazda względem jego punktu: obręcz i bryła nad nią (px świata)
## w tej fazie nie wolno stawiać – wskazywanie się kończy
const PHASE_WHY: Array[String] = [String(PhaseSystem.WHY_WRONG_PHASE), String(BattleReelSystem.WHY_BATTLE_MODE)]
const PAD := Rect2(-66, -24, 132, 48)
const FOOT := Vector2(64, 126)  # podstawa bryły w płótnie 128 px (MachineView.V6_FOOT)
const BODY_H := 124.0
const GHOST_ON := 0.86
const GHOST_OFF := 0.62  # poza gniazdem duch idzie za kursorem
const SOURCE_A := 0.35  # przenoszona Maszyna w starym miejscu
const JUMP := 22.0  # 1/s – skok ducha do gniazda
const FADE_S := 0.16
const RANGE_S := 0.18  # koło rośnie do pełnego promienia
const WHY_S := 1.6
const SLIP_GAP := 12.0
const SLIP_SEP := -2  # nisko: pod instrukcją wiszą tabliczki górnych wejść
const TIP_GAP := 8.0
const UNDER := 34.0  # karteczka pod gniazdem
const BESIDE := 82.0  # i obok bryły (Maszyny mają do 157 px)
const HARD := 1000.0  # tabliczka i instrukcja ważą tyle razy więcej niż Maszyna
const ICON := Vector2(26, 26)

static var _current: Control  # czynne wskazywanie

var _nests: VIEW
var _ground: FloorView
var _kind := &""  # BUILD albo MOVE; pusty – nieczynne
var _def: MachineDef
var _inst := -1
var _action: Dictionary = {}
var _entry: Dictionary = {}  # wpis przenoszonej Maszyny ze snapshotu
var _over := -1
var _from := -1
var _poll := 0.0
var _why := ""
var _why_t := 0.0
var _power := 0.0
var _grow := 0.0

var _range := ColorRect.new()
var _mat := ShaderMaterial.new()
var _ghost := TextureRect.new()
var _anim := UiAnim.new()
var _at := Vector2.ZERO  # podstawa ducha w układzie posadzki
var keep_clear: Array[Rect2] = []  # tabliczki zapowiedzi (px ekranu): karteczka ich nie zakrywa

var _slip: PanelContainer
var _tip: PanelContainer
var _tip_sig := ""


static func placing() -> bool:
	return is_instance_valid(_current)


func _init() -> void:
	name = "PlaceMode"
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func setup(nests: VIEW, world: Control, ground: FloorView) -> void:
	_nests = nests
	_ground = ground
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat.shader = RANGE
	_range.name = "Range"
	_range.material = _mat
	_range.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_range.visible = false
	_mat.set_shader_parameter(&"shade", Pal.VOID_DEEP)
	_mat.set_shader_parameter(&"rim", Pal.GOLD)
	ground.add_child(_range)
	ground.move_child(_range, nests.get_index())  # nad drogami, pod gniazdami
	_ghost.name = "Ghost"
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ghost.visible = false
	world.add_child(_ghost)
	_anim.target = _ghost
	_ghost.add_child(_anim)
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded, EventBus.screen_opened,
			EventBus.wave_started]:
		s.connect(func(_p: Dictionary) -> void: cancel())
	EventBus.phase_changed.connect(func(_p: Dictionary) -> void: _poll = 0.0)


func _exit_tree() -> void:
	if _current == self:
		_current = null


# --- początek i koniec ---------------------------------------------------------------------------------------------

func active() -> bool:
	return _kind != &""


## Pieczątka na druku już jest, teraz miejsce; płaci się dopiero przy kliknięciu gniazda.
func build(machine: StringName) -> void:
	_start(BUILD, DB.machine(machine) as MachineDef, -1)


func move(inst_id: int) -> void:
	for m: Dictionary in Run.snapshot().get("machines", []):
		if int(m["id"]) == inst_id:
			_entry = m
			_start(MOVE, DB.machine(StringName(str(m["def"]))) as MachineDef, inst_id)
			return


func _start(kind: StringName, def: MachineDef, inst_id: int) -> void:
	_stop()
	if def == null:
		return
	_kind = kind
	_def = def
	_inst = inst_id
	_from = int((_entry["cells"] as Array)[0]) if kind == MOVE else -1
	_read()
	if _action.is_empty():
		_stop()
		return
	_current = self
	visible = true
	_ghost.texture = UiAssets.texture(def.art_id, Vector2i(128, 128))
	_ghost.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR \
		if str(UiAssets.entry(def.art_id).get("floor_filter", "")) == "linear" else CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.play(def.art_id, &"idle")
	_power = 0.0
	_over = -1
	_at = _mouse()
	_make_slip()
	_place_slip()
	_mark()


## Rezygnacja: nic nie zapłacone, Maszyna zostaje tam, gdzie stała.
func cancel(sound := false) -> void:
	if not active():
		return
	if sound:
		AudioHub.play("ui_back")
	_stop()


func _stop() -> void:
	if _inst >= 0 and _ground.view(_inst) != null:
		_ground.view(_inst).modulate.a = 1.0
	_kind = &""
	_inst = -1
	_from = -1
	_action = {}
	_why = ""
	if _current == self:
		_current = null
	visible = false
	_ghost.visible = false
	_range.visible = false
	if _nests != null:
		_nests.mode = {}
		_ground.set_aided([])
	for p: PanelContainer in [_slip, _tip]:
		if is_instance_valid(p):
			p.queue_free()
	_slip = null
	_tip = null
	_tip_sig = ""


## Akcja z listy gry: koszt, dostępność i zasięg.
func _read() -> void:
	_poll = POLL_S
	_action = {}
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == _kind and (int(a["params"]["machine"]) == _inst if _kind == MOVE
				else str(a["params"]["machine"]) == String(_def.id)):
			_action = a
			return


## Koło ma promień z logiki; 0 = pułapka działa na całą salę.
func radius() -> float:
	var src: Dictionary = _entry if _kind == MOVE else _action.get("preview", {})
	return float(src.get("range_px", 0.0))


func over() -> int:
	return _over


# --- co klatkę -----------------------------------------------------------------------------------------------------

func sync(snap: Dictionary, delta: float) -> void:
	if not active():
		return
	_poll -= delta
	if _poll <= 0.0:
		_read()
		if _action.is_empty() or str(_action.get("why_disabled", "")) in PHASE_WHY \
				or _kind == MOVE and not (snap.get("machines", []) as Array).any(
					func(m: Dictionary) -> bool: return int(m["id"]) == _inst):
			cancel()
			return
	if _nests.cells.is_empty():
		cancel()
		return
	var still := Settings.reduce_motion
	_power = 1.0 if still else minf(1.0, _power + delta / FADE_S)
	_grow = 1.0 if still else minf(1.0, _grow + delta / RANGE_S)
	if _why_t > 0.0:
		_why_t -= delta
		if _why_t <= 0.0:
			_why = ""
	var free := _over >= 0 and (_nests.is_free(_over) or _over == _from)
	var to := _nests.base(_over) if _over >= 0 else _mouse() + Vector2(0, BODY_H * 0.5)
	_at = to if still or _over < 0 else _at.lerp(to, minf(1.0, delta * JUMP))
	var k := float(UiAssets.entry(_def.art_id).get("floor_scale", 1.0))
	var r := _body(k)
	_ghost.position = r.position
	_ghost.size = r.size
	_ghost.visible = _over < 0 or free
	_ghost.modulate = Color(Pal.BONE.lerp(Color.WHITE, 0.6), (GHOST_ON if free else GHOST_OFF) * _power)
	if _inst >= 0 and _ground.view(_inst) != null:
		_ground.view(_inst).modulate.a = SOURCE_A
	_sync_range(free)
	_place_slip()
	_sync_tip(free)


func _body(k: float) -> Rect2:
	var unit := float(UiAssets.entry(_def.art_id).get("display_scale", 1.0))
	var px := Vector2(_ghost.texture.get_size()) * unit * k
	return Rect2((_at - Vector2(0, 2) - FOOT * k).round(), px)


func _sync_range(free: bool) -> void:
	var far := radius()
	_range.visible = free and far > 0.0
	if not _range.visible:
		return
	var bg := _ground.bg_rect()
	_range.position = bg.position
	_range.size = bg.size
	_mat.set_shader_parameter(&"rect_px", bg.size)
	_mat.set_shader_parameter(&"center_px", _nests.base(_over) - bg.position)
	_mat.set_shader_parameter(&"radius", far * lerpf(0.8, 1.0, 1.0 - pow(1.0 - _grow, 3.0)))
	_mat.set_shader_parameter(&"power", _power * _grow)


## Wskazane gniazdo: dźwięk, złoty obrys Maszyn w zasięgu wspierającej, koło rośnie od nowa.
func _point(i: int) -> void:
	if i == _over:
		return
	_over = i
	_grow = 0.0
	if i >= 0:
		AudioHub.play("ui_hover")
	mouse_default_cursor_shape = Control.CURSOR_ARROW if i < 0 else (
		Control.CURSOR_POINTING_HAND if _nests.is_free(i) else Control.CURSOR_FORBIDDEN)
	_mark()


func _mark() -> void:
	var near := _near() if _supports() else []
	_nests.mode = {"on": true, "over": _over, "from": _from, "near": near}
	_ground.set_aided(near.filter(func(i: int) -> bool: return i != _from).map(
		func(i: int) -> int: return int(_nests.cells[i]["machine"])))


## Pułapka działa na Maszyny w zasięgu, nie na stwory.
func _supports() -> bool:
	return TrapSystem.NEIGHBOR_EFFECTS.has(_def.effect)


## Gniazda w zasięgu wskazanego.
func _near() -> Array:
	return range(_nests.cells.size()).filter(func(i: int) -> bool:
		return _over >= 0 and i != _over and Run.floor_sys.nest_px(_over, i) <= radius())


# --- wejście -------------------------------------------------------------------------------------------------------

## Mysz w układzie posadzki.
func _mouse() -> Vector2:
	return _ground.get_global_transform().affine_inverse() * get_global_mouse_position()


## Gniazdo pod punktem posadzki (−1 – obok).
func nest_at(p: Vector2) -> int:
	var best := -1
	for i in _nests.cells.size():
		var b := _nests.base(i)
		if Rect2(b + GRAB.position, GRAB.size).has_point(p) \
				and (best < 0 or b.distance_squared_to(p) < _nests.base(best).distance_squared_to(p)):
			best = i
	return best


## Prostokąt gniazda `i` na ekranie (samouczek, testy, sonda).
func nest_rect(i: int) -> Rect2:
	return _ground.get_global_transform() * Rect2(_nests.base(i) + GRAB.position, GRAB.size)


## Sama obręcz gniazda na ekranie (obrys samouczka).
func pad_rect(i: int) -> Rect2:
	return _ground.get_global_transform() * Rect2(_nests.base(i) + PAD.position, PAD.size)


## Karteczka z instrukcją na ekranie.
func slip_rect() -> Rect2:
	return _slip.get_global_rect() if _slip != null else Rect2()


func _gui_input(e: InputEvent) -> void:
	if not active():
		return
	accept_event()
	var m := e as InputEventMouse
	if m == null:
		return
	var at := _ground.get_global_transform().affine_inverse() * (get_global_transform() * m.position)
	if m is InputEventMouseMotion:
		_point(nest_at(at))
	var b := m as InputEventMouseButton
	if b == null or not b.pressed:
		return
	if b.button_index == MOUSE_BUTTON_RIGHT:
		cancel(true)
	elif b.button_index == MOUSE_BUTTON_LEFT:
		_point(nest_at(at))
		confirm()


## Klik albo Enter: gniazdo bierze Maszynę, obok – rezygnacja.
func confirm() -> void:
	if _over < 0 or _over == _from:
		cancel(true)
		return
	var machine: Variant = _inst if _kind == MOVE else String(_def.id)
	var moving := _kind == MOVE
	var r := GameAPI.decide({"id": String(_kind), "params": {"machine": machine, "slot": _over}})
	if bool(r.get("ok", false)):
		if moving:  # budowa ma swój dźwięk (`machine_built`)
			AudioHub.play("stone_press")
		_stop()
		return
	_why = tr("WHY_%s" % str((r["result"] as Dictionary).get("why_disabled", "")).to_upper())
	_why_t = WHY_S
	AudioHub.play("ui_error")


## Klawisze należą do wskazywania: Enter i Spacja nie puszczają fali ani automatu pod spodem.
func _input(e: InputEvent) -> void:
	if not active() or GameAPI.menu_open or not (e is InputEventKey or e is InputEventJoypadButton):
		return
	var k := e as InputEventKey
	var ok := e.is_action(&"ui_accept") or k != null and k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	var dir := Vector2(float(e.is_action_pressed(&"ui_right")) - float(e.is_action_pressed(&"ui_left")),
		float(e.is_action_pressed(&"ui_down")) - float(e.is_action_pressed(&"ui_up")))
	if e.is_action(&"ui_cancel"):
		if e.is_pressed() and not e.is_echo():
			cancel(true)
	elif dir != Vector2.ZERO:
		_step(dir)
	elif ok:
		if e.is_pressed() and not e.is_echo() and (k == null or k.keycode != KEY_SPACE) and _over >= 0:
			confirm()
	else:
		return
	get_viewport().set_input_as_handled()


## Najbliższe wolne gniazdo w stronę `dir`; na początek – pierwsze wolne.
func _step(dir: Vector2) -> void:
	var best := -1
	var cost := INF
	for i in _nests.cells.size():
		if i == _over or not _nests.is_free(i):
			continue
		var d := _nests.base(i) - (_nests.base(_over) if _over >= 0 else _nests.base(i) - dir)
		var along := d.dot(dir)
		var c := along + 2.0 * absf(d.dot(dir.orthogonal()))
		if along > 0.0 and c < cost:
			best = i
			cost = c
	if best >= 0:
		_point(best)


# --- karteczki -----------------------------------------------------------------------------------------------------

## Instrukcja u dołu pola: u góry zakrywała tabliczki zapowiedzi przy wejściach.
func _make_slip() -> void:
	_slip = _paper("Slip")
	var box := UiBits.vbox(SLIP_SEP)
	box.add_child(UiTip.head(tr("UI_NEST_PICK_FMT" if _kind == BUILD else "UI_NEST_MOVE_FMT").format(
		{"name": tr(_def.name_key)})))
	box.add_child(UiTip.text(tr("UI_NEST_HELP")))
	for l: Label in box.get_children():
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slip.add_child(box)
	_slip.reset_size()


func _place_slip() -> void:
	var room := get_viewport_rect().size - Vector2(SidePanelJ4.frame_width(), SLIP_GAP)
	_slip.modulate.a = _power
	_slip.position = Vector2((room.x - _slip.size.x) * 0.5, room.y - _slip.size.y).round()


func _paper(id: String) -> PanelContainer:
	var p := UiTip.panel()
	p.name = id
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p


## Karteczka nad duchem: koszt liczbą (przeniesienie – za darmo), u wspierającej ile Maszyn obejmie, przy całej sali
## napis zamiast koła, po odmowie powód.
func _sync_tip(free: bool) -> void:
	var lines: Array = []  # [tekst, ostrzeżenie]
	if _why != "":
		lines.append([_why, true])
	elif _over >= 0 and not free:
		lines.append([tr("WHY_NEST_TAKEN" if _nests.is_taken(_over) else "WHY_NEST_BLOCKED"), true])
	elif _over >= 0 and _supports():
		var n := _near().filter(func(i: int) -> bool: return i != _from and _nests.is_taken(i)).size()
		lines.append([tr("UI_NEST_NEAR_FMT").format({"n": n}), n == 0])
	elif _over >= 0 and radius() <= 0.0:
		lines.append([tr("UI_NEST_WHOLE_ROOM"), false])
	var cost: Dictionary = _action.get("cost", {})
	var sig := str([lines, cost, bool(_action["enabled"]), _over >= 0])
	if sig != _tip_sig:
		_tip_sig = sig
		if is_instance_valid(_tip):
			_tip.queue_free()
		_tip = _paper("Tip")
		var box := UiBits.vbox(2)
		box.add_child(_price(cost))
		for l: Array in lines:
			var t := UiTip.text(l[0])
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if bool(l[1]):
				t.add_theme_color_override(&"font_color", Pal.BLOOD)
			box.add_child(t)
		_tip.add_child(box)
		_tip.reset_size()
	var room := Vector2(get_viewport_rect().size.x - SidePanelJ4.frame_width(), get_viewport_rect().size.y)
	_tip.modulate.a = _power
	_tip.position = _tip_spot(Rect2(Vector2.ONE * TIP_GAP, room - Vector2.ONE * TIP_GAP * 2.0 - _tip.size))


## Miejsce karteczki: nad gniazdem, pod nim, z boku albo na skos – pierwsze, na którym nic nie zakrywa, a gdy takiego
## nie ma, to, na którym zakrywa najmniej (tabliczki zapowiedzi i instrukcja przed Maszynami i gniazdami).
func _tip_spot(field: Rect2) -> Vector2:
	var t := _ground.get_global_transform()
	var head := t * (_at if _over < 0 else _nests.base(_over))
	var s := _tip.size
	var up := -BODY_H - TIP_GAP - s.y
	var mid := -(BODY_H + s.y) * 0.5
	var hard: Array[Rect2] = keep_clear.duplicate()
	hard.append(Rect2(_slip.position, _slip.size))
	var best := head
	var least := INF
	for at: Vector2 in [Vector2(-s.x * 0.5, up), Vector2(-s.x * 0.5, UNDER), Vector2(BESIDE, mid),
			Vector2(-BESIDE - s.x, mid), Vector2(-s.x, up), Vector2(0, up), Vector2(-s.x, UNDER), Vector2(0, UNDER)]:
		var spot := Rect2((head + at).clamp(field.position, field.end).round(), s)
		var cost := 0.0
		for r in hard:
			cost += spot.intersection(r).get_area() * HARD
		if _over >= 0:  # nad pustą posadzką karteczka idzie za myszą i nie skacze po Maszynach
			cost += _covered(spot)
		if cost < least:
			least = cost
			best = spot.position
	return best


## Ile Maszyn (cała bryła) i wolnych gniazd (obręcz) zakrywa `spot`; wskazane gniazdo liczy się jak zajęte.
func _covered(spot: Rect2) -> float:
	var out := 0.0
	for i in _nests.cells.size():
		var body := i == _over or not _nests.is_free(i)
		out += spot.intersection(nest_rect(i) if body else pad_rect(i)).get_area()
	return out


func _price(cost: Dictionary) -> Control:
	var row := UiBits.hbox(5)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var have := MachinesScreen.wallet()
	for key in MachinesScreen.COSTS:
		var v := float(cost.get(key, 0.0))
		if v <= 0.0:
			continue
		row.add_child(UiAssets.boxed(MachinePermit.cost_icon(key), ICON))
		var l := UiTip.head(Hourglass.format_seconds(ceili(v)) if key == "sand_s" else str(int(v)))
		if float(have[key]) < v:
			l.add_theme_color_override(&"font_color", Pal.BLOOD)
		row.add_child(l)
	if row.get_child_count() == 0:
		row.add_child(UiTip.head(tr("UI_NEST_FREE")))
	return row
