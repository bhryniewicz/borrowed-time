# TutorialModal – samouczek modalny (decyzja autora 14.11.2026, D240; spec docs/grafika/ekrany/tutorial_modal.md).
# „Cały ekran ciemnieje, jest jeden obiekt z czerwonym obramowaniem, demon ma dialog i tłumaczy; dalej tylko po
# kliknięciu DALEJ.” Warstwa nad ekranami gry i ekranami między życiami (main.tscn, CanvasLayer 20), pod przejściami
# (50) i debugiem; przy otwartym menu (Esc / menu główne) schowana – wraca po `menu_closed`.
#
# Kontrakt logiki (Mechanik): `EventBus.tutorial_step {flag, index (0-based), count, key, args, hint_target, target}`
# – pokaż/odśwież okno; `EventBus.tutorial_closed {flag, count}` – schowaj; DALEJ (też Enter/Spacja) →
# `GameAPI.decide({"id": "tutorial_next"})`; `GameAPI.tutorial_active()` – krok przy otwarciu/zmianie ekranu (pusty =
# brak). Pauzę piasku (`tutorial_modal`) robi logika – UI tylko pokazuje. Samouczek tylko po polsku (teksty kroków
# `TUT_*`, przyciski `UI_TUT_*` mają PL w obu kolumnach CSV).
#
# Wygląd (UI pikselowe, tylko Pal): przyciemnienie `void` α 0,72 (jak MenuBits.dim) z wyciętą dziurą wokół celu
# (4 prostokąty), w dziurze cel normalnie; ramka `blood` 3 px z obrysem `void` 1 px z obu stron, puls 2 klatki co
# 0,4 s (o 3 px dalej – wzór TutorialHint); reduce_motion – statyczna. Cel: pierwszy widoczny, nieprzykryty węzeł
# z grupy `hint_<hint_target>` (TutorialHint.tag); brak celu / pusty / przykryty – całe przyciemnione, okno na
# środku. Okno dialogu (J4Box: `ink` 4 + `scab` 3, wnętrze `void-2`, cień 6): portret demona v7 (miniatura fazy,
# filtr z manifestu), `DEMON` + licznik `2/5`, tekst Pixelify 22 literka po literce (`ui.demon_type_cps`; pierwszy
# DALEJ w trakcie pisania tylko dopisuje), przycisk DALEJ / ROZUMIEM (ostatni krok). Okno staje po przeciwnej
# stronie ekranu niż cel. Cała reszta ekranu łapie mysz (STOP) – działa tylko DALEJ.
class_name TutorialModal
extends CanvasLayer

const DIM_ALPHA := MenuBits.DIM_ALPHA
const PULSE_S := 0.4
const TALK_S := 0.25
const PAD := 8  # dziura = prostokąt celu + margines
const RING := 3  # ramka `blood`
const OUTLINE := 1  # obrys `void`
const WIN_W := 820
const PORTRAIT := 144
const MARGIN := 40  # okno od krawędzi ekranu
const GAP := 32  # okno od dziury
const CHAR_S := 0.03  # zapas, gdy brak `ui.demon_type_cps`
const SEEK_S := 0.25

var step: Dictionary = {}
var _root: Control
var _dims: Array[ColorRect] = []
var _frame: Control
var _win: J4Box
var _portrait: TextureRect
var _count: Label
var _line: Label
var _next: Button
var _target: Control = null
var _target_id := ""
var _hole := Rect2()
var _pulse_t := 0.0
var _pulse := 0
var _chars_t := 0.0
var _talk_t := 0.0
var _talk_frame := 0
var _phase := 1
var _hidden_by_menu := false
var _seek_t := 0.0


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.name = "Block"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP  # wszystko poza DALEJ zablokowane
	add_child(_root)
	for i in 4:
		var r := ColorRect.new()
		r.color = Color(Pal.VOID, DIM_ALPHA)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(r)
		_dims.append(r)
	_frame = Control.new()
	_frame.name = "Frame"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	_root.add_child(_frame)
	_build_window()
	visible = false
	if EventBus.has_signal(&"tutorial_step"):
		EventBus.connect(&"tutorial_step", _on_step)
	if EventBus.has_signal(&"tutorial_closed"):
		EventBus.connect(&"tutorial_closed", func(_p: Dictionary) -> void: close())
	EventBus.menu_opened.connect(func(_p: Dictionary) -> void:
		_hidden_by_menu = true
		visible = false)
	EventBus.menu_closed.connect(func(_p: Dictionary) -> void:
		_hidden_by_menu = false
		_resync.call_deferred())
	# zmiana ekranu (router, nakładki pola gry) – cel mógł zniknąć albo zostać przykryty; krok czyta się od nowa
	EventBus.screen_changed.connect(func(_p: Dictionary) -> void: _resync.call_deferred())
	EventBus.screen_opened.connect(func(_p: Dictionary) -> void: _resync.call_deferred())
	EventBus.screen_closed.connect(func(_p: Dictionary) -> void: _resync.call_deferred())
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _refresh_portrait())
	_resync.call_deferred()


func _build_window() -> void:
	_win = J4Box.make([[Pal.INK, 4], [Pal.SCAB, 3]], Pal.VOID_2, 6, Vector4(20, 18, 22, 20))
	_win.name = "Window"
	_win.mouse_filter = Control.MOUSE_FILTER_STOP
	_win.custom_minimum_size = Vector2(WIN_W, 0)
	var row := UiBits.hbox(24)
	var pbox := J4Box.make([[Pal.INK, 3], [Pal.SCAB, 2]], Pal.VOID, 0, Vector4.ZERO)
	pbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_portrait = UiAssets.boxed(J4Bits.demon_mini(1), Vector2(PORTRAIT, PORTRAIT))
	pbox.add_child(_portrait)
	row.add_child(pbox)
	var col := UiBits.vbox(12)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := UiBits.hbox(16)
	var who := J4Bits.label(tr("UI_TUT_WHO"), &"LabelLabel", Pal.BONE_SHADE)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(who)
	_count = J4Bits.label("", &"LabelLabel", Pal.FLESH)
	head.add_child(_count)
	col.add_child(head)
	_line = UiBits.label("", &"LabelBody", Pal.BONE)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_line.custom_minimum_size = Vector2(WIN_W - PORTRAIT - 100, 84)
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_line)
	var foot := UiBits.hbox(0)
	foot.alignment = BoxContainer.ALIGNMENT_END
	_next = MenuBits.button(tr("UI_TUT_NEXT"), &"ButtonPrimary", 240)
	_next.focus_mode = Control.FOCUS_NONE  # Enter/Spacja obsługuje _input (bez podwójnego kliknięcia)
	_next.pressed.connect(_on_next)
	foot.add_child(_next)
	col.add_child(foot)
	row.add_child(col)
	_win.add_child(row)
	_win.resized.connect(_place_window)
	_root.add_child(_win)


## Krok z logiki (zdarzenie `tutorial_step`). Pusty słownik = schowaj.
func show_step(p: Dictionary) -> void:
	if p.is_empty():
		close()
		return
	var same := not step.is_empty() and str(step.get("flag", "")) == str(p.get("flag", "")) \
			and int(step.get("index", -1)) == int(p.get("index", -2))
	step = p.duplicate()
	var idx := int(p.get("index", 0))
	var cnt := maxi(1, int(p.get("count", 1)))
	_count.text = tr("UI_TUT_COUNT_FMT").format({"i": idx + 1, "n": cnt})
	_count.visible = cnt > 1
	_next.text = tr("UI_TUT_DONE") if idx >= cnt - 1 else tr("UI_TUT_NEXT")
	var text := tr(str(p.get("key", ""))).format(p.get("args", {}))
	if not same or _line.text != text:
		_line.text = text
		_chars_t = 0.0
		_line.visible_characters = -1 if Settings.reduce_motion else 0
	_target_id = str(p.get("hint_target", ""))
	_phase = J4Bits.demon_phase(Run.snapshot()) if Run.is_alive else 1
	_refresh_portrait()
	_find_target()
	visible = not _hidden_by_menu
	_layout()


## Dziura wokół celu (px ekranu; pusty – brak celu) i prostokąt okna – odczyt dla testów i sond.
func hole() -> Rect2:
	return _hole


func window_rect() -> Rect2:
	return Rect2(_win.position, _win.size)


func close() -> void:
	step = {}
	_target = null
	visible = false


func _on_step(p: Dictionary) -> void:
	if _menu_up():
		_hidden_by_menu = true
	show_step(p)


## Stan od nowa z logiki (po menu, zmianie ekranu, przy starcie sceny).
func _resync() -> void:
	if _menu_up():
		visible = false
		return
	_hidden_by_menu = false
	if GameAPI.has_method(&"tutorial_active"):
		var p: Dictionary = GameAPI.call(&"tutorial_active")
		if p.is_empty():
			close()
			return
		show_step(p)
	elif not step.is_empty():
		show_step(step)


func _menu_up() -> bool:
	return GameAPI.menu_open or GameAPI.state == GameAPI.STATE_MENU


func _on_next() -> void:
	if step.is_empty():
		return
	AudioHub.play("ui_click")
	if _line.visible_characters >= 0:  # pierwszy klik w trakcie pisania – tylko dopisuje do końca
		_line.visible_characters = -1
		return
	GameAPI.decide({"id": &"tutorial_next", "params": {}})


func _input(event: InputEvent) -> void:
	if not visible or step.is_empty():
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_on_next()


func _process(delta: float) -> void:
	if not visible:
		return
	# cel znika (ekran przebudował węzły) albo jeszcze go nie ma (ekran dopiero się układa) – szukaj co 0,25 s
	_seek_t -= delta
	if (_target != null and (not is_instance_valid(_target) or not _target.is_visible_in_tree())) \
			or (_target == null and _target_id != "" and _seek_t <= 0.0):
		_seek_t = SEEK_S
		_find_target()
	if Settings.reduce_motion:
		_pulse = 0
	else:
		_pulse_t += delta
		if _pulse_t >= PULSE_S:
			_pulse_t -= PULSE_S
			_pulse = 1 - _pulse
	var typing := _line.visible_characters >= 0
	if typing:
		if Settings.reduce_motion:
			_line.visible_characters = -1
		else:
			_chars_t += delta
			var cs := _char_s()
			while _chars_t >= cs and _line.visible_characters >= 0:
				_chars_t -= cs
				MenuBits.blip(_line.text, _line.visible_characters)
				_line.visible_characters += 1
				if _line.visible_characters >= _line.get_total_character_count():
					_line.visible_characters = -1
	_animate_portrait(typing, delta)
	_layout()


static func _char_s() -> float:
	var cps := float(DB.balance.get_value("ui.demon_type_cps", 0.0))
	return 1.0 / cps if cps > 0.0 else CHAR_S


## Portret: miniatura demona v7 wg fazy; w trakcie pisania podmiana neutral/speaking co 0,25 s (ruch tylko
## klatkami); reduce_motion – bez podmiany. Krew ograniczona – wariant `_reduced` (J4Bits.demon_mini).
func _animate_portrait(typing: bool, delta: float) -> void:
	var f := 0
	if typing and not Settings.reduce_motion:
		_talk_t += delta
		if _talk_t >= TALK_S:
			_talk_t -= TALK_S
			_talk_frame = 1 - _talk_frame
		f = _talk_frame
	if f != int(_portrait.get_meta(&"f", -1)):
		_portrait.set_meta(&"f", f)
		_refresh_portrait(f == 1)


func _refresh_portrait(speaking := false) -> void:
	if _portrait == null:
		return
	UiAssets.fit(_portrait, J4Bits.demon_mini(_phase, speaking), Vector2(PORTRAIT, PORTRAIT))


## Cel: pierwszy widoczny węzeł z grupy `hint_<id>` o niepustym prostokącie, nieprzykryty ekranem-nakładką.
func _find_target() -> void:
	_target = null
	if _target_id == "":
		return
	for n: Node in get_tree().get_nodes_in_group(StringName("hint_" + _target_id)):
		if n is Control and (n as Control).is_visible_in_tree() and target_rect(n as Control).has_area() \
				and not _covered(n as Control):
			_target = n as Control
			return


## Cel przykryty otwartym ekranem z `scenes/screens/` (nie przodkiem celu), którego obszar obejmuje środek celu
## i który leży nad celem w kolejności rysowania (później w drzewie) – tylko odczyt drzewa węzłów.
func _covered(n: Control) -> bool:
	var c := target_rect(n).get_center()
	for root: Control in TutorialHint._screen_roots(get_tree().root, []):
		# tylko ekran rysowany NAD celem (później w drzewie) – np. Drzewo Blizn nad Podsumowaniem nie przykrywa
		# samego siebie, a Podsumowanie pod spodem nie przykrywa Drzewa
		if root.is_ancestor_of(n) or not root.is_visible_in_tree() or n.is_ancestor_of(root) \
				or not root.is_greater_than(n):
			continue
		if TutorialHint._drawn_rect(root).has_point(c):
			return true
	return false


## Prostokąt celu na ekranie: własny, a gdy węzeł nie ma rozmiaru (kontener z dziećmi ustawianymi ręcznie, np.
## półka Chóru, kotły Alembiku, haki) – suma widocznych dzieci (do 3 poziomów). Tylko odczyt drzewa węzłów.
static func target_rect(c: Control, depth := 3) -> Rect2:
	var r := c.get_global_rect()
	if r.has_area() or depth <= 0:
		return r
	var out := Rect2()
	for ch: Node in c.get_children():
		if ch is Control and (ch as Control).visible:
			var cr := target_rect(ch as Control, depth - 1)
			if cr.has_area():
				out = cr if not out.has_area() else out.merge(cr)
	return out


func _layout() -> void:
	var vp := _root.size
	if _target != null and is_instance_valid(_target):
		var r := target_rect(_target).grow(PAD)
		r.position = r.position.floor()
		r.size = r.size.ceil()
		_hole = r.intersection(Rect2(Vector2.ZERO, vp))
	else:
		_hole = Rect2()
	if not _hole.has_area():
		_set_dim(0, Rect2(Vector2.ZERO, vp))
		for i in range(1, 4):
			_set_dim(i, Rect2())
	else:
		var h := _hole
		_set_dim(0, Rect2(0, 0, vp.x, h.position.y))  # nad
		_set_dim(1, Rect2(0, h.end.y, vp.x, vp.y - h.end.y))  # pod
		_set_dim(2, Rect2(0, h.position.y, h.position.x, h.size.y))  # lewo
		_set_dim(3, Rect2(h.end.x, h.position.y, vp.x - h.end.x, h.size.y))  # prawo
	_frame.position = Vector2.ZERO
	_frame.size = vp
	_frame.queue_redraw()
	_place_window()


func _set_dim(i: int, r: Rect2) -> void:
	_dims[i].position = r.position
	_dims[i].size = r.size.max(Vector2.ZERO)


## Ramka wokół dziury: obrys `void` 1 + `blood` 3 + obrys `void` 1; klatka 2 pulsu – o 3 px dalej.
func _draw_frame() -> void:
	if not _hole.has_area():
		return
	# przy krawędzi ekranu ramka zostaje w środku (cel przy brzegu – np. karta THE MACHINE)
	var r := _hole.grow(OUTLINE + RING + OUTLINE + _pulse * RING).intersection(Rect2(Vector2.ZERO, _root.size))
	_ring(r, OUTLINE, Pal.VOID)
	_ring(r.grow(-OUTLINE), RING, Pal.BLOOD)
	_ring(r.grow(-OUTLINE - RING), OUTLINE, Pal.VOID)


func _ring(r: Rect2, w: int, c: Color) -> void:
	_frame.draw_rect(Rect2(r.position, Vector2(r.size.x, w)), c)
	_frame.draw_rect(Rect2(Vector2(r.position.x, r.end.y - w), Vector2(r.size.x, w)), c)
	_frame.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), c)
	_frame.draw_rect(Rect2(Vector2(r.end.x - w, r.position.y), Vector2(w, r.size.y)), c)


## Okno po przeciwnej stronie ekranu niż cel: najpierw pion (cel w górnej połowie → okno na dole), potem poziom,
## potem rogi; pierwsze miejsce, które nie nachodzi na dziurę. Bez celu – środek ekranu.
func _place_window() -> void:
	if _win == null or _root == null:
		return
	var vp := _root.size
	var ws := _win.get_combined_minimum_size().max(_win.size)
	var center := ((vp - ws) / 2.0).floor()
	if not _hole.has_area():
		_win.position = center
		return
	var keep := _hole.grow(GAP)
	var c := _hole.get_center()
	var left := float(MARGIN)
	var right := vp.x - ws.x - MARGIN
	var top := float(MARGIN)
	var bottom := vp.y - ws.y - MARGIN
	var far_y: float = bottom if c.y < vp.y / 2.0 else top
	var far_x: float = right if c.x < vp.x / 2.0 else left
	var near_y: float = top if far_y == bottom else bottom
	var cands: Array[Vector2] = [
		Vector2(center.x, far_y), Vector2(far_x, far_y), Vector2(far_x, center.y),
		Vector2(far_x, near_y), Vector2(center.x, near_y),
		Vector2(right if far_x == left else left, far_y),
	]
	for p: Vector2 in cands:
		var wr := Rect2(p.floor(), ws)
		if not wr.intersects(keep):
			_win.position = wr.position
			return
	_win.position = Vector2(center.x, far_y).floor()
