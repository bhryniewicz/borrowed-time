# Makieta B „AKTA PRACOWNIKA” (21.12.2026, do decyzji autora): teczka Undevil Inc. na biurku; jeden arkusz mieści
# wszystkie ulepszenia: 6 rubryk-gałęzi po 4–5 wierszy, Aneksy (zbiegi), Umowy (Pakty) i ostatnia klauzula. Wiersz =
# kratka, ikona, nazwa, cena; klik = zatwierdzenie pieczątką firmy. Zakładki I–IX po prawej – karta na każdy Krąg
# (w makiecie działa tylko pierwsza: wszystkie obecne ulepszenia mieszczą się na niej).
# Stany: kupiony – pieczątka na wierszu; dostępny – pusta gruba kratka, cena czarna; za drogi – cienka kratka, cena
# `blood`-rodzina (`scab`) i „−n”; zablokowany – kratka w paski, blady tekst.
class_name ScarTreeMockB
extends ScarTreeMockBase

const SHEET := Rect2(368, 108, 1480, 920)
const PAGE := Vector2(446, 160)
const COL_W := 424
const COL_GAP := 34
const ROW_H := 42
const HEAD_H := 36
const INFO_W := 336.0

var _rows: Dictionary = {}  # id → Control wiersza
var _stamps: Dictionary = {}
var _heads: Array = []  # [Label, ids]
var _info: Control


func build() -> void:
	art(&"scar_mock_desk", Vector2(1920, 1080), Vector2.ZERO)
	_tabs()
	art(&"scar_mock_sheet", SHEET.size, SHEET.position)
	art(&"scar_mock_photo", Vector2(192, 237), Vector2(104, 150))
	ScreenBanner.attach(self, "UI_SCARMOCK_TITLE_B")
	var top := silk(tr("UI_SCARMOCK_FORM"), 24, Pal.VOID)
	top.position = PAGE
	stage.add_child(top)
	var y := PAGE.y + 46
	for k in BRANCHES.size():
		_section(BRANCHES[k], branch_ids(BRANCHES[k]), k % 3, y + (k / 3) * (HEAD_H + 4 * ROW_H + 8), 1)
	y += 2 * HEAD_H + 9 * ROW_H + 24
	_section(&"junction", branch_ids(&"junction"), 0, y, 3)
	y += HEAD_H + 2 * ROW_H + 10
	_section(&"pact", branch_ids(&"pact") + branch_ids(&"capstone"), 0, y, 3)


## Zakładki Kręgów wystające spod arkusza.
func _tabs() -> void:
	for k in 9:
		var t := CharBits.box(Pal.BONE_SHADE if k == 0 else Pal.SCAB_DARK, Pal.INK, 3, 0)
		t.size = Vector2(76, 78)
		t.position = Vector2(SHEET.end.x - 52, 176 + k * 86)
		stage.add_child(t)
		var l := silk(CharBits.roman(k + 1), 24, Pal.VOID if k == 0 else Pal.FLESH)
		l.position = t.position + Vector2(28, 0)
		l.size = Vector2(46, 78)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stage.add_child(l)


func _section(b: StringName, ids: Array[String], col: int, y: float, cols: int) -> void:
	var x := PAGE.x + col * (COL_W + COL_GAP)
	var w := COL_W * cols + COL_GAP * (cols - 1)
	var h := silk("", 16, Pal.SCAB)
	h.position = Vector2(x, y)
	stage.add_child(h)
	_heads.append([h, ids, b])
	var line := ColorRect.new()
	line.color = Pal.SCAB
	line.position = Vector2(x, y + 24)
	line.size = Vector2(w, 3)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(line)
	for i in ids.size():
		_row(ids[i], Vector2(x + (i % cols) * (COL_W + COL_GAP), y + HEAD_H + (i / cols) * ROW_H))


func _row(id: String, at: Vector2) -> void:
	var r := hot(id, Rect2(at, Vector2(COL_W, ROW_H - 2)))
	r.draw.connect(_draw_row.bind(r, id))
	stage.add_child(r)
	var ic := art(StringName(str((nodes[id] as Dictionary)["icon_id"])), Vector2(38, 38), Vector2(34, 1), r)
	ic.name = "Icon"
	var l := silk(title(id), 16, Pal.VOID)
	l.name = "Name"
	l.position = Vector2(82, 0)
	l.size = Vector2(250, ROW_H - 2)
	r.add_child(l)
	var p := silk("", 24, Pal.VOID)
	p.name = "Price"
	p.position = Vector2(COL_W - 92, 0)
	p.size = Vector2(56, ROW_H - 2)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(p)
	var pi := art(&"icon_scar", Vector2(27, 24), Vector2(COL_W - 32, 8), r)
	pi.name = "Coin"
	_rows[id] = r
	var s := art(&"scar_mock_stamp_box", Vector2(118, 54), at + Vector2(COL_W - 124, -8))
	s.rotation = deg_to_rad(float((_rows.size() * 37) % 9) - 4.0)
	s.pivot_offset = s.size * 0.5
	_stamps[id] = s


func _draw_row(r: Control, id: String) -> void:
	var st := state(id)
	if id == hover:
		r.draw_rect(Rect2(Vector2.ZERO, r.size), Pal.BONE_SHADE)
		r.draw_rect(Rect2(Vector2(-10, 0), Vector2(5, r.size.y)), Pal.SCAB)
	var box := Rect2(4, 10, 20, 20)
	if st == &"carved":
		r.draw_rect(box, Pal.VOID)
	elif st == &"locked":
		r.draw_rect(box.grow(-1), Pal.FLESH, false, 2.0)
		for k in 3:
			r.draw_line(box.position + Vector2(2, 6 + k * 6), box.position + Vector2(6 + k * 6, 2), Pal.FLESH, 2.0)
	else:
		r.draw_rect(box.grow(-2), Pal.VOID, false, 4.0 if st == &"open" else 2.0)
	r.draw_dashed_line(Vector2(82, r.size.y - 3), Vector2(r.size.x, r.size.y - 3), Pal.FLESH, 2.0, 4.0)


func sync() -> void:
	for id: String in _rows:
		var st := state(id)
		var r: Control = _rows[id]
		var own := st == &"carved"
		var col: Color = Pal.FLESH_DARK if st == &"locked" else Pal.VOID
		(r.get_node("Name") as Label).add_theme_color_override(&"font_color", col)
		var p: Label = r.get_node("Price")
		p.text = str(price(id))
		p.add_theme_color_override(&"font_color", Pal.SCAB if st == &"poor" else col)
		for nm: String in ["Price", "Coin"]:
			(r.get_node(nm) as Control).visible = not own
		(r.get_node("Icon") as Control).modulate.a = 0.55 if st == &"locked" else 1.0
		(r.get_node("Coin") as Control).modulate.a = 0.45 if st == &"locked" else 1.0
		(_stamps[id] as Control).visible = own
		r.queue_redraw()
	for h: Array in _heads:
		(h[0] as Label).text = "%s %d/%d" % [tr(branch_key(h[2])), owned_in(h[1]), (h[1] as Array).size()]
	if _info == null:
		show_info("")


func show_info(id: String) -> void:
	if _info != null:
		_info.queue_free()
	_info = info_card(id, INFO_W, "UI_SCARMOCK_IDLE_B")
	add_child(_info)
	_info.position = Vector2(MARGIN, 410)
	_info.reset_size()


func bought(id: String) -> void:
	slam(_stamps[id])


func spot(id: String) -> Vector2:
	var r: Control = _rows[id]
	return r.position + Vector2(150, r.size.y * 0.5)
