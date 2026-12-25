# MachinePermit – druk B-nn w spisie MASZYNY (autor 27.12.2026: „każda z Maszyn będzie dokumentem”): małe pozwolenie na
# budowę z rodziny druków firmy. Papier `mbuild_permit_1…4` (art/v3/gen_machine_permits.py – te same współrzędne),
# pismo DocFont. Od góry: pasek z numerem, wydarte zdjęcie (ta sama Maszyna, która stanie w Piwnicy), nazwa, linie
# informacji (INFO_ROWS, wolne czekają na przyszłe), koszt ikonami, pole stempla.
# Klik w cały druk = `build_pressed`; MachinesScreen woła `stamp()`: stempel spada, odcisk (BuildPermitStamp)
# w polu, a po chwili `stamped` – dopiero wtedy budowa. Stany: `ready`, `poor` (nie stać: czerwona liczba w cenie),
# `blocked` (inny powód z logiki: szare pole z jego napisem), `locked` (sylwetka, kłódka, BRAK SCHEMATU).
# Odmowa (`deny`): druk drga, a dookoła niego mruga czerwona obwódka (bez schematu – samo drgnięcie).
# Karteczka „stoi: n” na zdjęciu otwiera kartę stojącej sztuki (`card_pressed`): rysunek jedzie z papierem, ale obszar
# trafienia (TAG_HIT) leży na nieruchomym druku i mieści karteczkę opuszczoną i uniesioną. Kursor na niej – karteczka
# czerwona, a zapowiedź stempla znika (ten klik nie buduje).
# Najechanie: druk się prostuje i unosi (tylko rysunek `Body`; obszary trafienia stoją). „Ogranicz ruch” – druk leży
# bez ruchu, odcisk od razu, bez wstrząsu, obwódka bez mrugnięcia.
# Tylko wygląd: dane podaje MachinesScreen (`show_state`).
class_name MachinePermit
extends Control

signal build_pressed(machine: StringName)
signal card_pressed(machine: StringName)
signal pointed(machine: StringName, on: bool)
signal stamped(machine: StringName)

# układ papieru – te same liczby co w gen_machine_permits.py
const SIZE := Vector2(300, 568)
const PAPERS := 4
const PHOTO := Rect2(24, 52, 254, 160)
## Na zdjęciu wycinek tła Maszyny z jej karty (autor); `false` – pusta hala rodzaju.
const PHOTO_BACKDROP := true
const BACKDROP_PX := Vector2i(364, 254)  # całe tło 1548×1080 pomniejszone…
const BACKDROP_AT := Vector2(0, 46)  # …i róg wycinka wielkości zdjęcia
const FIELD := Rect2(28, 442, 246, 100)
const X := 28.0
const W := 246.0
const HEAD := Rect2(X, 19, W - 2, 24)
const HEAD_PX := 16
const TITLE := Rect2(X, 217, W, 32)
const TITLE_PX := 25
const TITLE_MIN_PX := 16
const INFO_Y := 252.0
const INFO_H := 22.0
const INFO_ROWS := 6  # tyle linii ma papier
const INFO_PX := 15
const INFO_MIN_PX := 11
const INFO_GAP := 10.0  # podpis → wartość
const COST := Rect2(X, 389, W, 38)
const COST_PX := 23
const COST_MIN_PX := 14
const COST_ICON := Vector2(24, 24)
const COST_GAP := 16.0
const COST_GAP_MIN := 7.0  # cztery waluty w wierszu
const DIGIT_MID := 0.35  # środek cyfry nad linią pisma (em)
const COST_PAD := 4.0  # ikona → liczba
const WHY_PX := 22
const WHY_MIN_PX := 16
const HINT_PX := 24
const ART_PX := 128.0
const ART_FOOT := Vector2(64, 126)  # podstawa bryły w płótnie
const FLOOR_Y := 199.0  # stopy Maszyny na zdjęciu
const ART_K := 4.0 / 3.0  # siatka Maszyny ×3 → ×4, jak na karcie
const ART_LIT := 1.4
const LOCK := Vector2(44, 54)
const TAG := Rect2(30, 178, 104, 28)  # „stoi: n” w rogu zdjęcia
const TAG_HIT := Rect2(20, 156, 126, 62)  # obszar trafienia, z zapasem na uniesienie
const TAG_PX := 18
const TILT: Array[float] = [-1.3, 0.9, -0.7, 1.4]
const LIFT := 10.0
const MOVE_S := 0.13
const SHADOW := Vector2(6, 8)
const SHADOW_UP := Vector2(10, 16)
const SHADOW_A := 0.6
const DIM := {&"ready": 0.10, &"poor": 0.10, &"blocked": 0.26, &"locked": 0.40}
const DIM_HOT := 0.10  # o tyle jaśniej pod kursorem
const FIELD_OFF := 0.30  # szarość nieczynnego pola
const BREATH := Vector2(2.4, 0.22)
const STAMP_DEG := -2.0
const GHOST_A := 0.22
const TOOL := Vector2(128, 176)
const TOOL_FOOT := 20.0
const TOOL_DROP := 210.0
const FALL_S := 0.15
const HOLD_S := 0.09
const LIFT_S := 0.2
const READ_S := 0.42  # po uderzeniu: chwila na przeczytanie odcisku, potem budowa
const SHAKE: Array[Vector2] = [Vector2(2, 4), Vector2(-2, -2), Vector2(1, 2), Vector2(-1, -1)]
const SHAKE_STEP_S := 0.034
const DENY_S := 0.55  # tyle świeci czerwona obwódka
const DENY_SHAKE_S := 0.28
const DENY_PX := 8.0
const DENY_BLINK := Vector2(0.14, 0.21)  # przerwa w świeceniu – jedno mrugnięcie
const DENY_FRAME := 6.0

static var photo_backdrop := PHOTO_BACKDROP  # inna wartość tylko z sondy

var def: MachineDef
var state := &"locked"
var costs: Array = []  # [klucz waluty, tekst, brakuje]
var info: Array = []  # [podpis, wartość]
var why := ""
var count := 0
var fresh := 0.0:
	set(v):
		if not is_equal_approx(v, fresh):
			fresh = v
			_light.self_modulate.a = 0.6 * v
			_mark.queue_redraw()
var hot := false:
	set(v):
		if v != hot:
			hot = v
			_apply(true)

var _title := ""
var _tilt := 0.0
var _body: Control
var _shadow: TextureRect
var _sheet: Control
var _light: TextureRect
var _art: TextureRect
var _anim: UiAnim
var _print: Control  # napisy i ceny – przebudowa przy zmianie stanu
var _tag: Button  # sam obszar trafienia
var _tag_art: Control  # rysunek na papierze
var _tag_hot := false
var _mark: Control
var _field: Control
var _stamp: BuildPermitStamp
var _frame: Control  # czerwona obwódka odmowy
var _tool: TextureRect
var _tw: Tween
var _t := -1.0  # czas stempla; < 0 – nie stempluje
var _hit := false
var _deny := DENY_S


## `no` – numer druku, `place` – miejsce w rzędzie (papier i przekrzywienie).
func _init(p_def: MachineDef, no: int, place: int) -> void:
	def = p_def
	name = "Hit_%s" % def.id
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_tilt = TILT[place % TILT.size()]
	mouse_entered.connect(func() -> void: pointed.emit(def.id, true))
	mouse_exited.connect(func() -> void: pointed.emit(def.id, false))
	_body = _layer(self, "Body")
	_body.pivot_offset = SIZE * 0.5
	_body.rotation_degrees = _tilt
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # przekrzywione napisy bez schodków
	var paper := UiAssets.texture(StringName("mbuild_permit_%d" % (place % PAPERS + 1)), Vector2i(SIZE))
	_shadow = LevelPaper.art(paper, Rect2(SHADOW, SIZE))
	_shadow.modulate = Color(Pal.VOID, SHADOW_A)
	_body.add_child(_shadow)
	_sheet = _layer(_body, "Sheet")
	_fill_photo()
	_sheet.add_child(LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE)))
	for h: Array in [["UI_FORM_COMPANY", HORIZONTAL_ALIGNMENT_LEFT], ["UI_PERMIT_NO_FMT", HORIZONTAL_ALIGNMENT_RIGHT]]:
		var l := LevelPaper.ink(tr(h[0]).format({"n": "%02d" % no}), HEAD_PX, Pal.BONE, HEAD, h[1])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_sheet.add_child(l)
	_print = _layer(_sheet, "Print")
	_mark = _layer(_sheet, "Mark")
	_mark.draw.connect(_draw_mark)
	_tag_art = _layer(_sheet, "TagArt")
	_tag_art.draw.connect(_draw_tag)
	_field = _layer(_sheet, "Field")
	_field.position = FIELD.position
	_field.size = FIELD.size
	_field.draw.connect(_draw_field)
	_stamp = BuildPermitStamp.new(FIELD.get_center(), STAMP_DEG)
	_sheet.add_child(_stamp)
	_frame = _layer(_body, "DenyFrame")
	_frame.visible = false
	_frame.draw.connect(func() -> void:
		_frame.draw_rect(Rect2(Vector2.ZERO, SIZE).grow(DENY_FRAME * 0.5), Pal.ALARM, false, DENY_FRAME))
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	_body.add_child(_tool)
	_make_tag()


static func _layer(parent: Node, id: String) -> Control:
	var c := Control.new()
	c.name = id
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


## Zdjęcie pod papierem: pusta hala, światło nowego schematu, Maszyna.
func _fill_photo() -> void:
	_sheet.add_child(LevelPaper.art(_photo_room(), PHOTO))
	_light = LevelPaper.art(TabBackdrop.soft_disc(), PHOTO.grow(-8))
	_light.self_modulate = Color(Pal.BONE, 0.0)
	_sheet.add_child(_light)
	var at := Vector2(PHOTO.get_center().x, FLOOR_Y)
	var tex := UiAssets.texture(def.art_id, Vector2i(int(ART_PX), int(ART_PX)))
	_art = LevelPaper.art(tex, UiAssets.canvas_rect(def.art_id, at, ART_FOOT, ART_K))
	_art.name = "Art"
	_sheet.add_child(_art)
	_anim = UiAnim.new(_art)
	_art.add_child(_anim)


func _photo_room() -> Texture2D:
	if not photo_backdrop:
		return UiAssets.texture(StringName("mbuild_permit_hall_%s" % def.family), Vector2i(PHOTO.size))
	var own := StringName("machine_backdrop_%s" % def.id)
	var cut := AtlasTexture.new()
	cut.atlas = LevelPaper.scaled(own if UiAssets.has_file(own) else MachinePanel.FALLBACK_BG, BACKDROP_PX)
	cut.region = Rect2(BACKDROP_AT, PHOTO.size)
	return cut


func _make_tag() -> void:
	_tag = Button.new()
	_tag.name = "Card_%s" % def.id
	_tag.position = TAG_HIT.position
	_tag.size = TAG_HIT.size
	_tag.focus_mode = Control.FOCUS_NONE
	_tag.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tag.tooltip_text = tr("UI_MACHINES_OPEN_HINT")
	for st: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		_tag.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_tag.mouse_entered.connect(_point_tag.bind(true))
	_tag.mouse_exited.connect(_point_tag.bind(false))
	_tag.pressed.connect(func() -> void: card_pressed.emit(def.id))
	add_child(_tag)


func _point_tag(on: bool) -> void:
	_tag_hot = on
	_tag_art.queue_redraw()
	_apply(true)
	pointed.emit(def.id, on)


## Karteczka „stoi: n” (wejście w kartę stojącej sztuki).
func card_button() -> Button:
	return _tag


## Pole stempla w px ekranu (sondy).
func field_rect() -> Rect2:
	return _sheet.get_global_transform() * FIELD


func is_stamping() -> bool:
	return _t >= 0.0


## `d`: state, title, count (ile stoi), why (napis stanu `blocked`), info [[podpis, wartość]],
## costs [[klucz waluty, tekst, brakuje]].
func show_state(d: Dictionary) -> void:
	if is_stamping():  # druk już podbity – stan sprzed budowy
		return
	state = d["state"]
	_title = d["title"]
	count = d["count"]
	why = d["why"]
	costs = d["costs"]
	info = d["info"]
	var locked := state == &"locked"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if state in [&"ready", &"poor"] \
		else Control.CURSOR_FORBIDDEN
	_art.modulate = Pal.VOID_DEEP if locked else Color(ART_LIT, ART_LIT, ART_LIT)
	if locked:
		_anim.stop()
	else:
		_anim.play(def.art_id, &"idle")
	_tag.visible = count > 0
	_tag_art.visible = count > 0
	_tag_hot = _tag_hot and count > 0
	_tag_art.queue_redraw()
	_mark.queue_redraw()
	_fill_print()
	_apply(false)


# --- stempel -------------------------------------------------------------------------------------------------------

func stamp() -> void:
	if is_stamping():
		return
	_t = 0.0
	_hit = false
	if Settings.reduce_motion:
		_t = FALL_S
		_land()
	_apply(false)
	_place_tool()


## Odcisk znika (logika jednak odmówiła).
func unstamp() -> void:
	_t = -1.0
	_hit = false
	_tool.visible = false
	_sheet.position = Vector2.ZERO
	_apply(false)


func _land() -> void:
	_hit = true
	AudioHub.play("stamp_hit")
	_apply(false)


## Odmowa: czerwona obwódka i drgnięcie druku; bez schematu – samo drgnięcie.
func deny() -> void:
	AudioHub.play("ui_error" if state != &"locked" else "ui_lock")
	_deny = 0.0
	_frame.visible = state != &"locked"


func _step_deny(delta: float) -> void:
	_deny = minf(DENY_S, _deny + delta)
	var calm := Settings.reduce_motion
	var blink := not calm and _deny >= DENY_BLINK.x and _deny < DENY_BLINK.y
	_frame.visible = state != &"locked" and _deny < DENY_S and not blink
	var k := 0.0 if calm else maxf(0.0, 1.0 - _deny / DENY_SHAKE_S)
	_sheet.position = Vector2(DENY_PX * k * sin(_deny * 60.0), 0)
	_frame.position = _sheet.position


func _process(delta: float) -> void:
	if _deny < DENY_S:
		_step_deny(delta)
	if not is_stamping():
		return
	_t += delta
	if not _hit and _t >= FALL_S:
		_land()
	if _hit and not Settings.reduce_motion:
		var i := int((_t - FALL_S) / SHAKE_STEP_S)
		_sheet.position = SHAKE[i] if i < SHAKE.size() else Vector2.ZERO
	_place_tool()
	if _t >= FALL_S + READ_S:
		stamped.emit(def.id)


## Stempel spada na pole (przyspieszając), stoi HOLD_S, odskakuje w górę i znika.
func _place_tool() -> void:
	_tool.visible = is_stamping() and not Settings.reduce_motion and _t < FALL_S + HOLD_S + LIFT_S
	var dy := 0.0
	var a := 1.0
	if _t < FALL_S:
		dy = -TOOL_DROP * (1.0 - pow(maxf(_t, 0.0) / FALL_S, 2.0))
		a = clampf(_t / (FALL_S * 0.4), 0.0, 1.0)
	elif _t > FALL_S + HOLD_S:
		var g := (_t - FALL_S - HOLD_S) / LIFT_S
		dy = -TOOL_DROP * 0.7 * g
		a = clampf(1.0 - g * g, 0.0, 1.0)
	_tool.position = (FIELD.get_center() - Vector2(TOOL.x * 0.5, TOOL.y - TOOL_FOOT) + Vector2(0, dy)).round()
	_tool.modulate.a = a


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		build_pressed.emit(def.id)


# --- wygląd --------------------------------------------------------------------------------------------------------

func _apply(animate: bool) -> void:
	var calm := Settings.reduce_motion
	var up := (hot or is_stamping()) and not calm
	var lit := hot or is_stamping()
	_sheet.modulate = LevelPaper.shade(maxf(0.0, float(DIM[state]) - (DIM_HOT if lit else 0.0)))
	_stamp.visible = _hit or (hot and not _tag_hot and state == &"ready" and not is_stamping())
	_stamp.fade(1.0 if _hit else GHOST_A)
	_field.queue_redraw()
	if _tw != null:
		_tw.kill()
	var goal := {^"position:y": -LIFT if up else 0.0, ^"rotation_degrees": 0.0 if up else _tilt}
	var shade := SHADOW_UP if up else SHADOW
	if not animate or calm or not is_inside_tree():
		for p: NodePath in goal:
			_body.set_indexed(p, goal[p])
		_shadow.position = shade
		return
	_tw = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for p: NodePath in goal:
		_tw.tween_property(_body, p, goal[p], MOVE_S)
	_tw.tween_property(_shadow, ^"position", shade, MOVE_S)


func _fill_print() -> void:
	UiBits.clear(_print)
	_line(_title.to_upper(), TITLE, TITLE_PX, TITLE_MIN_PX, false, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT)
	for i in mini(info.size(), INFO_ROWS):
		_fill_info(str(info[i][0]), str(info[i][1]), Rect2(X, INFO_Y + INFO_H * i, W, INFO_H))
	if state == &"locked":
		_line(tr("UI_NO_SCHEMATIC"), COST, COST_PX, COST_MIN_PX, true, Pal.SCAB_DEEP, HORIZONTAL_ALIGNMENT_CENTER)
	elif costs.is_empty():
		_line(tr("UI_PRICE_FREE"), COST, COST_PX, COST_MIN_PX, true, Pal.INK, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_fill_costs()


func _line(s: String, r: Rect2, px: int, min_px: int, bold: bool, col: Color, align: HorizontalAlignment) -> Label:
	while px > min_px and _text_w(s, px, bold) > r.size.x:
		px -= 1
	var l := LevelPaper.ink(s, px, col, r, align)
	DocFont.apply(l, px, bold)
	l.uppercase = false
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_print.add_child(l)
	return l


## Linia informacji: podpis z lewej, wartość z prawej; długa para – oba mniejszym stopniem.
func _fill_info(label: String, value: String, r: Rect2) -> void:
	var px := INFO_PX
	while px > INFO_MIN_PX and _text_w(label, px, false) + INFO_GAP + _text_w(value, px) > r.size.x:
		px -= 1
	_line(label, r, px, px, false, Pal.SCAB_DEEP, HORIZONTAL_ALIGNMENT_LEFT)
	_line(value, r, px, px, true, Pal.INK, HORIZONTAL_ALIGNMENT_RIGHT)


## Koszt w jednym wierszu na środku druku: ikona i liczba w jednej osi; zasób, którego brakuje – liczba czerwona.
func _fill_costs() -> void:
	var px := COST_PX
	var gap := COST_GAP
	while _costs_w(px, gap) > W and (px > COST_MIN_PX or gap > COST_GAP_MIN):
		px = maxi(COST_MIN_PX, px - 1)
		gap = maxf(COST_GAP_MIN, gap - 1.0)
	var x := roundf((W - _costs_w(px, gap)) * 0.5)
	var dy := digits_dy(px)
	for c: Array in costs:
		var ic := UiAssets.boxed(_cost_icon(str(c[0])), COST_ICON)
		ic.position = COST.position + Vector2(x, (COST.size.y - COST_ICON.y) * 0.5)
		var w := _text_w(str(c[1]), px)
		var r := Rect2(COST.position + Vector2(x + COST_ICON.x + COST_PAD, dy), Vector2(w, COST.size.y))
		_print.add_child(ic)
		_line(str(c[1]), r, px, px, true, Pal.BLOOD if bool(c[2]) else Pal.INK, HORIZONTAL_ALIGNMENT_LEFT)
		x += COST_ICON.x + COST_PAD + w + gap


## O ile przesunąć etykietę, żeby środek samych cyfr (nie wiersza z ogonkami) wypadł w połowie pola.
static func digits_dy(px: int) -> float:
	var f := DocFont.BOLD
	return roundf(DIGIT_MID * px - (f.get_ascent(px) - f.get_descent(px)) * 0.5)


func _costs_w(px: int, gap: float) -> float:
	var total := gap * (costs.size() - 1)
	for c: Array in costs:
		total += COST_ICON.x + COST_PAD + _text_w(str(c[1]), px)
	return total


static func _cost_icon(key: String) -> StringName:
	return {"sand_s": &"form_time_icon", "souls": &"icon_soul", "scrap": &"icon_scrap"}.get(key,
		CurrencySkin.icon(&"icon_blood"))


static func _text_w(s: String, px: int, bold := true) -> float:
	var f: Font = DocFont.BOLD if bold else DocFont.REGULAR
	return ceilf(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)


func _draw_mark() -> void:
	if state == &"locked":
		_mark.draw_texture_rect(UiAssets.texture(&"mbuild_permit_lock"),
			Rect2((PHOTO.get_center() - LOCK * 0.5).round(), LOCK), false)
	if fresh > 0.0:
		var c := Vector2(PHOTO.end.x - 24, PHOTO.position.y + 26)
		diamond(_mark, c, 12, Pal.INK)
		diamond(_mark, c, 9, Pal.BONE)


func _draw_tag() -> void:
	_tag_art.draw_rect(Rect2(TAG.position + Vector2(2, 3), TAG.size), Color(Pal.VOID, SHADOW_A))
	_tag_art.draw_rect(TAG, Pal.BLOOD if _tag_hot else Pal.BONE_SHADE)
	_tag_art.draw_rect(TAG.grow(-1), Pal.BONE if _tag_hot else Pal.FLESH_DARK, false, 2.0)
	var f := DocFont.BOLD
	var s := tr("UI_PERMIT_STANDS_FMT").format({"n": count})
	var at := TAG.position + Vector2((TAG.size.x - _text_w(s, TAG_PX)) * 0.5,
		(TAG.size.y + f.get_ascent(TAG_PX) - f.get_descent(TAG_PX)) * 0.5)
	_tag_art.draw_string(f, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_PX, Pal.BONE if _tag_hot else Pal.INK)


func _draw_field() -> void:
	var r := Rect2(Vector2.ZERO, FIELD.size)
	if state == &"ready" or state == &"poor":
		if _hit or is_stamping():
			return
		if state == &"ready" and hot and not _tag_hot:
			SurvivorForm.draw_field(_field)
		else:
			_field_text(tr("UI_BUILD"), HINT_PX, Pal.FLESH_DARK)
		return
	_field.draw_rect(r.grow(-2), Color(Pal.ASH_LIGHT, FIELD_OFF))
	if why != "":
		_field_text(why, WHY_PX, Pal.BLOOD)


func _field_text(s: String, px: int, col: Color) -> void:
	var f := DocFont.BOLD
	while px > WHY_MIN_PX and _text_w(s, px) > FIELD.size.x - 16.0:
		px -= 1
	var at := Vector2((FIELD.size.x - _text_w(s, px)) * 0.5,
		(FIELD.size.y + f.get_ascent(px) - f.get_descent(px)) * 0.5).round()
	_field.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


static func diamond(ci: CanvasItem, c: Vector2, n: int, col: Color) -> void:
	for y in range(-n, n + 1):  # schodki po pikselu – bez antyaliasingu
		var w := n - absi(y)
		ci.draw_rect(Rect2(roundf(c.x) - w, roundf(c.y) + y, w * 2 + 1, 1), col)
