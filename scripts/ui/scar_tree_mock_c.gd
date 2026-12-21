# Makieta C „ZEJŚCIE” (21.12.2026, do decyzji autora – rekomendacja Grafika): jeden Krąg = jedna półka = jeden rząd
# najwyżej 7 ulepszeń (jak w sklepie). Dziewięć Kręgów na szynie po lewej; tło = mini art Kręgu (gen_circle_arts.py).
# Rozkład obecnych 35 ulepszeń bez zmiany danych: Kręgi I–IV = poziomy 1–4 sześciu gałęzi, V–VI = zbiegi, VII–IX =
# Pakty, na dnie dodatkowo Jeszcze jedna szansa. Krąg jeszcze nieosiągnięty – półka zamknięta.
# Stany: kupiony – kolor, pieczątka firmy, OWNED; dostępny – przygaszony rysunek, cena `bone`, jasny obrys; za drogi –
# cena `alarm`; zablokowany – ciemny rysunek, kłódka. Zakup: szeroki ruch pędzla nadaje kolor, potem pieczątka.
class_name ScarTreeMockC
extends ScarTreeMockBase

const RAIL := Rect2(MARGIN, 144, 232, 88)
const STONE := Vector2(200, 232)
const GAP := 22
const ROW_C := Vector2(1090, 706)
const SCROLL := Rect2(470, 912, 1240, 160)
const ICON := 112.0
const BG_Y := -150.0  # obraz podniesiony: motyw Kręgu nad półką, dół w mroku
const DEEP: Array[Array] = [  # Kręgi V–IX (I–IV z poziomów gałęzi)
	["clockwork_heart", "masters_workshop", "chapel_key"], ["mercy_ledger", "prayer_bones", "turned_glass"],
	["pact_of_flesh"], ["pact_of_hours"], ["pact_of_the_flock", "one_more_chance"],
]

var _sel := 0
var _bg: TextureRect
var _bg_old: TextureRect
var _banner: ScreenBanner
var _rail: Array[Control] = []
var _row: Control
var _tiles: Dictionary = {}  # id → {root, icon, mat, stamp, lock, foot}
var _paper: Control


func setup(args: Dictionary) -> void:
	super(args)
	_sel = clampi(int(args.get("shelf", 1)) - 1, 0, 8)


func build() -> void:
	_bg_old = art(_circle_art(_sel), Vector2(1920, 1080), Vector2(0, BG_Y))
	_bg = art(_circle_art(_sel), Vector2(1920, 1080), Vector2(0, BG_Y))
	art(&"scar_mock_shade", Vector2(1920, 720), Vector2(0, 360))  # mrok pod półką – czytelność cen
	_banner = ScreenBanner.attach(self, _circle_key(_sel))
	for k in 9:
		_rail.append(_rail_item(k))
	_build_paper()
	_build_row()


func ids_of(k: int) -> Array[String]:
	var out: Array[String] = []
	if k >= 4:
		for id: String in DEEP[k - 4]:
			if nodes.has(id):
				out.append(id)
		return out
	for b in BRANCHES:
		for id in branch_ids(b):
			if int((nodes[id] as Dictionary)["tier"]) == k + 1:
				out.append(id)
	return out


func _circle_key(k: int) -> String:
	return "UI_SCARMOCK_CIRCLE_%d" % (k + 1)


func _circle_art(k: int) -> StringName:
	var id := StringName("circle_art_%d" % (k + 1))
	return id if UiAssets.has(id) else &"level_select_bg"


## Zjazd na Krąg `k`: obrazy się przenikają, stary podjeżdża w górę, rząd wjeżdża od dołu.
func go(k: int) -> void:
	k = clampi(k, 0, 8)
	if k == _sel:
		return
	var down := 1.0 if k > _sel else -1.0
	_bg_old.texture = _bg.texture
	_sel = k
	_bg.texture = UiAssets.texture(_circle_art(k))
	_banner.set_title(_circle_key(k))
	hover = ""
	_build_row()
	sync()
	if Settings.reduce_motion:
		return
	_bg.modulate.a = 0.0
	_bg.position.y = BG_Y + 120.0 * down
	_row.position.y += 90.0 * down
	_row.modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bg, "modulate:a", 1.0, 0.4)
	tw.tween_property(_bg, "position:y", BG_Y, 0.4)
	tw.tween_property(_row, "position:y", _row.position.y - 90.0 * down, 0.4)
	tw.tween_property(_row, "modulate:a", 1.0, 0.3)


func _input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		go(_sel + (1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))


# --- szyna Kręgów ---

func _rail_item(k: int) -> Control:
	var c := Control.new()
	c.name = "Circle_%d" % (k + 1)
	c.position = RAIL.position + Vector2(0, k * RAIL.size.y)
	c.size = RAIL.size - Vector2(0, 8)
	c.clip_contents = true
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	stage.add_child(c)
	var a := art(_circle_art(k), Vector2(232, 130), Vector2(0, -26), c)
	a.name = "Art"
	var num := silk(CharBits.roman(k + 1), 32, Pal.BONE, true)
	num.name = "Num"
	num.position = Vector2(14, 0)
	num.size = Vector2(110, c.size.y)
	c.add_child(num)
	var cnt := silk("", 16, Pal.BONE, true)
	cnt.name = "Count"
	cnt.position = Vector2(120, 0)
	cnt.size = Vector2(98, c.size.y)
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	c.add_child(cnt)
	var top := Control.new()
	top.name = "Frame"
	top.size = c.size
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.draw.connect(func() -> void:
		var on := k == _sel
		top.draw_rect(Rect2(Vector2.ZERO, top.size).grow(-2), Pal.BONE if on else Pal.INK, false, 4.0)
		if on:
			top.draw_rect(Rect2(0, 0, 8, top.size.y), Pal.BONE))
	c.add_child(top)
	c.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			go(k))
	return c


# --- rząd ulepszeń ---

func _build_row() -> void:
	if _row != null:
		_row.queue_free()
	_tiles.clear()
	_row = Control.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_row)
	var ids := ids_of(_sel)
	var w := ids.size() * STONE.x + (ids.size() - 1) * GAP
	_row.position = Vector2(ROW_C.x - w * 0.5, ROW_C.y - STONE.y * 0.5).round()
	for i in ids.size():
		_tile(ids[i], Vector2(i * (STONE.x + GAP), 0))


func _tile(id: String, at: Vector2) -> void:
	var root := hot(id, Rect2(at, STONE + Vector2(0, 50)))
	_row.add_child(root)
	root.draw.connect(func() -> void:
		var st := state(id)
		root.draw_rect(Rect2(Vector2(8, 8), STONE), Pal.INK)
		if id == hover or (st == &"open" and _reached()):
			root.draw_rect(Rect2(Vector2.ZERO, STONE).grow(3), Pal.BONE if id == hover else Pal.FLESH_DARK, false, 4.0))
	var head := silk(tr(branch_key(StringName(str((nodes[id] as Dictionary)["branch"])))), 16, Pal.BONE_SHADE, true)
	head.position = Vector2(0, -34)
	head.size = Vector2(STONE.x, 24)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(head)
	var niche := art(&"scar_mock_niche", STONE, Vector2.ZERO, root)
	var ic := art(StringName(str((nodes[id] as Dictionary)["icon_id"])), Vector2(ICON, ICON), Vector2(44, 66), root)
	ic.material = ScarTreeMockBrush.recolor(0.0, 1.0, Pal.BONE)
	var st := art(&"scar_mock_stamp_round", Vector2(92, 92), Vector2(120, 146), root)
	st.rotation = deg_to_rad(-14)
	st.pivot_offset = st.size * 0.5
	var lk := art(&"level_glyph_locked", Vector2(56, 56), Vector2(72, 96), root)
	var foot := CharBits.box(Pal.VOID, Pal.INK, 3, 0)
	foot.position = Vector2(20, STONE.y + 10)
	foot.size = Vector2(STONE.x - 40, 40)
	root.add_child(foot)
	_tiles[id] = {"root": root, "icon": ic, "stamp": st, "lock": lk, "foot": foot, "niche": niche}


## Zamknięta półka nic nie sprzedaje (w makiecie pilnuje tego tylko UI – docelowo reguła w logice).
func buy(id: String) -> void:
	if _reached():
		super(id)
	else:
		_deny()


func _reached() -> bool:
	return _sel < circle


func sync() -> void:
	for id: String in _tiles:
		var t: Dictionary = _tiles[id]
		var st := state(id) if _reached() else &"locked"
		var own := st == &"carved"
		var m: ShaderMaterial = (t["icon"] as TextureRect).material
		m.set_shader_parameter(&"t", 1.0 if own else 0.0)
		m.set_shader_parameter(&"dim", 1.15 if own or st == &"open" else (0.75 if st == &"poor" else 0.32))
		(t["stamp"] as Control).visible = own
		(t["lock"] as Control).visible = st == &"locked"
		(t["niche"] as Control).modulate = Color.WHITE.darkened(0.5 if st == &"locked" else 0.15)
		var foot: PanelContainer = t["foot"]
		UiBits.clear(foot)
		if own:
			var l := silk(tr("UI_SCARMOCK_OWNED_TAG"), 16, Pal.FLESH)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			foot.add_child(l)
		else:
			var c: Color = Pal.BONE if st == &"open" else (Pal.ALARM if st == &"poor" else Pal.FLESH_DARK)
			foot.add_child(price_row(price(id), c))
		(t["root"] as Control).queue_redraw()
	for k in _rail.size():
		var ids := ids_of(k)
		var open := k < circle
		(_rail[k].get_node("Count") as Label).text = "%d/%d" % [owned_in(ids), ids.size()] if open else tr("UI_LOCKED")
		(_rail[k].get_node("Art") as Control).modulate = Color.WHITE if k == _sel else (
			Color(0.6, 0.6, 0.6) if open else Color(0.16, 0.16, 0.18))
		(_rail[k].get_node("Num") as Label).add_theme_color_override(&"font_color", Pal.BONE if open else Pal.FLESH_DARK)
		(_rail[k].get_node("Count") as Label).add_theme_color_override(&"font_color", Pal.BONE if open else Pal.FLESH_DARK)
		(_rail[k].get_node("Frame") as Control).queue_redraw()
	show_info(hover)


# --- papirus opisu ---

func _build_paper() -> void:
	_paper = Control.new()
	_paper.position = SCROLL.position
	_paper.size = SCROLL.size
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_paper)


func show_info(id: String) -> void:
	if _paper == null:
		return
	UiBits.clear(_paper)
	art(&"ui_wide_scroll", SCROLL.size, Vector2.ZERO, _paper)
	var w := SCROLL.size.x - 160
	var col := UiBits.vbox(4)
	col.position = Vector2(80, 26)
	col.size = Vector2(w, SCROLL.size.y - 52)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_paper.add_child(col)
	var head := tr(_circle_key(_sel))
	var txt := tr("UI_SCARMOCK_IDLE_C") if _reached() else \
		tr("UI_SCARMOCK_REACH_FMT").format({"n": CharBits.roman(_sel + 1)})
	var foot := ""
	if id != "" and _tiles.has(id):
		head = title(id)
		txt = desc(id)
		foot = status_line(id) if _reached() else tr("UI_SCARMOCK_REACH_FMT").format({"n": CharBits.roman(_sel + 1)})
	var parts: Array[Label] = [silk(head, 24, Pal.VOID), body(txt, Pal.SCAB_DARK, w)]
	if foot != "":
		parts.append(silk(foot, 16, Pal.SCAB))
	for l in parts:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)


func bought(id: String) -> void:
	var t: Dictionary = _tiles[id]
	ScarTreeMockBrush.paint(self, (t["icon"] as TextureRect).material as ShaderMaterial, 0.08)
	ScarTreeMockBrush.swipe(t["root"], Vector2(100, 122), Vector2(300, 190), deg_to_rad(-18), Pal.BLOOD)
	var s: Control = t["stamp"]
	s.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.0 if Settings.reduce_motion else 0.45)
	tw.tween_callback(func() -> void:
		if is_instance_valid(s):
			slam(s))


func spot(id: String) -> Vector2:
	if not _tiles.has(id):
		return Vector2.ZERO
	return _row.position + (_tiles[id]["root"] as Control).position + STONE * 0.5


func rail_spot(n: int) -> Vector2:
	return _rail[n - 1].position + _rail[n - 1].size * 0.5
