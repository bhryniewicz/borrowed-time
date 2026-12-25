# MachineSheet – KARTA MASZYNY M-nn: druk stojącej Maszyny w panelu (autor 27.12.2026: „tylko widok wejścia, jeżeli ją
# otwieramy faktycznie zbudowaną”; budowanie jest w spisie). Arkusz `machine_sheet_<rodzina>`
# (art/v3/gen_machine_sheet.py – te same współrzędne), pismo DocFont. Od góry: pasek z numerem; małe zdjęcie (Maszyna
# z manifestu w taśmie `work`), obok nazwa, rodzaj (dawna Maszyna: z walutą) i poziom; opis; do sześciu parametrów
# w dwóch kolumnach (pułapka: TrapInfo – tylko te, które ma);
# w dolnej części gniazda kryształów (`sockets` – MachinePanelSockets), na samym dole ROZBIÓRKA (`dismantle`).
# Liczby tylko z definicji Maszyny, `DB.balance` (TextFmt) i wpisu snapshotu – nic nie liczy. `update()` podmienia same
# parametry, gniazda i rozbiórkę, bez przebudowy druku. „Ogranicz ruch” – arkusz przenika zamiast jechać, bez taśmy.
class_name MachineSheet
extends Control

# układ arkusza – te same liczby co w gen_machine_sheet.py
const SIZE := Vector2(540, 1030)
const PHOTO := Rect2(28, 70, 196, 192)
const FLOOR_Y := 236.0  # stopy Maszyny na zdjęciu
const X := 36.0
const W := 474.0
const HEAD_Y := 31.0
const SIDE_X := 236.0  # kolumna obok zdjęcia
const SIDE_W := 274.0
const TITLE := Rect2(SIDE_X, 74, SIDE_W, 92)
const TITLE_PX := 40
const TITLE_MIN_PX := 24
const KIND_Y := 176.0  # rodzaj i waluta, niżej poziom
const KIND_H := 36.0
const KIND_PX := 25
const DESC := Rect2(36, 274, 474, 98)
const DESC_PX := 22
const DESC_MIN_PX := 16
const TABLE_Y := 386.0  # parametry między kreskami działów
const CELL_W := 225.0
const CELL_STEP := Vector2(249, 53)
const CAP_H := 22.0
const CAP_PX := 17
const VAL_PX := 24
const VAL_MIN_PX := 16
const SOCKETS_Y := 560.0
const DISMANTLE_Y := 922.0
const ICON := Vector2(28, 32)
const ICON_CELL := Vector2(24, 28)
const ART_LIT := 1.4  # ciemne żelazo na ciemnym zdjęciu – odbitka jaśniejsza niż bryła w Piwnicy
const ART_K := 4.0 / 3.0  # siatka Maszyny ×3 → ×4
const ART_FOOT := Vector2(64, 126)  # podstawa bryły w płótnie (MachineView.V6_FOOT)
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const OUT_S := 0.16  # zmiana Maszyny: stara zjeżdża w dół…
const IN_AT_S := 0.1  # …a następna już wsuwa się z prawej
const IN_S := 0.22
const FADE_S := 0.2  # „Ogranicz ruch”
const SIDE_DX := 600.0  # poza prawą krawędź pola gry

var def: MachineDef
var sockets: MachinePanelSockets
var dismantle: MachineSheetDismantle
var _inst: Dictionary = {}  # wpis `machines` snapshotu
var _body: Control
var _sheet: Control
var _table: Control
var _table_sig := ""
var _tw: Tween


## `no` – numer karty, `inst` – stojąca sztuka (wpis snapshotu), `act` – jej akcja `dismantle`.
func setup(p_def: MachineDef, no: int, inst: Dictionary, act: Dictionary = {}) -> void:
	def = p_def
	name = "MachineSheet"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_body = _layer(self, "Body")
	var paper := UiAssets.texture(StringName("machine_sheet_%s" % def.family), Vector2i(SIZE))
	var sh := LevelPaper.art(paper, Rect2(SHADOW, SIZE))
	sh.modulate = Color(Pal.VOID, SHADOW_A)
	_body.add_child(sh)
	_sheet = _layer(_body, "Sheet")
	_sheet.add_child(LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE)))
	_fill_head(no)
	_fill_photo()
	_fill_text()
	_table = _layer(_sheet, "Table")
	sockets = MachinePanelSockets.new()
	sockets.position = Vector2(X, SOCKETS_Y)
	_sheet.add_child(sockets)
	dismantle = MachineSheetDismantle.new()
	dismantle.position = Vector2(X, DISMANTLE_Y)
	_sheet.add_child(dismantle)
	update(inst, act)


## Nowy wpis tej samej sztuki: parametry, gniazda i rozbiórka, gdy coś się zmieniło.
func update(inst: Dictionary, act: Dictionary) -> void:
	_inst = inst
	var sig := str([inst.get("cycles", 0), inst.get("last_loot", {}), inst.get("p_survive", 0.0)])
	if def.is_trap():
		sig = str(_cells())
	if sig != _table_sig:
		_table_sig = sig
		_fill_table()
	sockets.setup(int(inst.get("crystal_slots", def.crystal_slots)), inst.get("crystals", []), def.family)
	dismantle.setup(act, (inst.get("crystals", []) as Array).size())


## Karta zeszła pod następną: zostaje sam obraz.
func retire() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sockets.retire()
	dismantle.retire()


# --- treść ---------------------------------------------------------------------------------------------------------

static func _layer(parent: Node, id: String) -> Control:
	var c := Control.new()
	c.name = id
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _fill_head(no: int) -> void:
	for h: Array in [[tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT],
			[tr("UI_MSHEET_NO_FMT").format({"n": "%02d" % no}), HORIZONTAL_ALIGNMENT_RIGHT]]:
		var l := LevelPaper.ink(h[0], 16, Pal.BONE, Rect2(X, HEAD_Y, W, 24), h[1])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_sheet.add_child(l)


## Maszyna na zdjęciu: taśma pracy z ofiarą (pokazuje, jak działa).
func _fill_photo() -> void:
	var at := Vector2(PHOTO.get_center().x, FLOOR_Y)
	var disc := LevelPaper.art(TabBackdrop.soft_disc(), Rect2(at - Vector2(80, 12), Vector2(160, 24)))
	disc.modulate = Color(Pal.VOID_DEEP, 0.85)
	_sheet.add_child(disc)
	var tex := UiAssets.texture(def.art_id, Vector2i(128, 128))
	var art := LevelPaper.art(tex, UiAssets.canvas_rect(def.art_id, at, ART_FOOT, ART_K))
	art.name = "Machine"
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.modulate = Color(ART_LIT, ART_LIT, ART_LIT)
	_sheet.add_child(art)
	var anim := UiAnim.new(art)
	_sheet.add_child(anim)
	anim.play(def.art_id, &"work")


func _fill_text() -> void:
	var title := tr(def.name_key).to_upper()
	var t := LevelPaper.ink(title, TITLE_PX, Pal.INK, TITLE)
	t.name = "Title"
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.uppercase = false
	fit(t, title, TITLE_PX, TITLE_MIN_PX, false)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(t)
	var row := Control.new()
	row.name = "Kind"
	row.position = Vector2(SIDE_X, KIND_Y)
	row.size = Vector2(SIDE_W, KIND_H * 2.0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	row.draw.connect(_draw_kind.bind(row))
	_sheet.add_child(row)
	var text := TextFmt.desc(def.desc_key, def.desc_args, def)
	if def.rule_key != "":
		text += " " + TextFmt.text(def, "rule_key")
	var l := LevelPaper.body(text, Pal.SCAB_DEEP, DESC)
	l.name = "Desc"
	fit(l, text, DESC_PX, DESC_MIN_PX, false)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)


## `WYROK → [krew] KREW`, pod spodem poziom Maszyny. Strzałki nie ma w kroju maszyny – jest rysowana.
func _draw_kind(ci: Control) -> void:
	var f := DocFont.BOLD
	var y := roundf((KIND_H + f.get_ascent(KIND_PX) - f.get_descent(KIND_PX)) * 0.5)
	var fam := tr("UI_FAMILY_%s" % String(def.family).to_upper())
	ci.draw_string(f, Vector2(0, y), fam, HORIZONTAL_ALIGNMENT_LEFT, -1, KIND_PX, Pal.BLOOD)
	if def.is_trap():  # niczym nie płaci – sam rodzaj; rola jest w parametrach
		_draw_tier(ci, y + KIND_H)
		return
	var x := _text_w(fam, KIND_PX) + 12.0
	var cy := y - roundf(KIND_PX * 0.34)
	ci.draw_rect(Rect2(x, cy - 1.5, 20, 3), Pal.BLOOD)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 17, cy - 7), Vector2(x + 28, cy), Vector2(x + 17, cy + 7)]),
		Pal.BLOOD)
	x += 40.0
	var both := _currencies()
	for cur: Array in both:
		var r := Rect2(x, KIND_H * 0.5 - ICON.y * 0.5, ICON.x, ICON.y)
		ci.draw_texture_rect(UiAssets.texture(cur[0]), _fit_rect(UiAssets.texture(cur[0]), r), false)
		if both.size() > 1:  # Próba płaci jednym albo drugim – same ikony
			x += ICON.x + 10.0
			continue
		var word := tr(cur[1])
		ci.draw_string(f, Vector2(x + ICON.x + 6, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, KIND_PX, Pal.INK)
		x += ICON.x + 20.0 + _text_w(word, KIND_PX)
	_draw_tier(ci, y + KIND_H)


func _draw_tier(ci: Control, y: float) -> void:
	var tier := tr("UI_SCHEM_TIER_FMT").format({"t": tr("UI_TIER_%d" % def.tier)})
	ci.draw_string(DocFont.BOLD, Vector2(0, y), tier, HORIZONTAL_ALIGNMENT_LEFT, -1, KIND_PX, Pal.SCAB_DEEP)


## Czym płaci rodzaj: [ikona, nazwa, waluta].
func _currencies() -> Array:
	var blood := [CurrencySkin.icon(&"icon_blood"), CurrencySkin.NAME_KEY, "blood"]
	var souls := [&"icon_soul", "HUD_SOULS", "souls"]
	match def.family:
		&"verdict":
			return [blood]
		&"penance":
			return [souls]
	return [blood, souls]


# --- parametry -----------------------------------------------------------------------------------------------------

## Pola [podpis, wartość, ikony przed wartością], po dwa w wierszu. Pułapka – tylko te, które ma (TrapInfo).
func _cells() -> Array:
	if def.is_trap():
		return TrapInfo.rows(def, _inst)
	var p := float(_inst.get("p_survive", float(def.trial_base_survive) / TextFmt.PCT))
	var icons: Array = _currencies().map(func(c: Array) -> StringName: return c[0])
	return [
		[tr("UI_MSHEET_CYCLE"), tr("UI_MSHEET_SECONDS_FMT").format({"s": TextFmt.fmt(def.work_time_s, "num")}), []],
		[tr("UI_MSHEET_AT_ONCE"), at_once_text(def), []],
		[tr("UI_MSHEET_SURVIVAL"), survival_text(def, p), []],
		[tr("UI_MSHEET_LOOT"), loot_text(def), icons],
		[tr("UI_MSHEET_CYCLES"), str(int(_inst.get("cycles", 0))), []],
		_last_loot(),
	]


func _last_loot() -> Array:
	var last: Dictionary = _inst.get("last_loot", {})
	var icons: Array = []
	var nums := PackedStringArray()
	for c: Array in _currencies():
		var n := int(last.get(c[2], 0))
		if n > 0:
			icons.append(c[0])
			nums.append("+%d" % n)
	return [tr("UI_MSHEET_LAST_LOOT"), " / ".join(nums) if not nums.is_empty() else tr("UI_MSHEET_NONE"), icons]


## Ile ofiar naraz; Maszyna seryjna – ile czeka na komplet.
static func at_once_text(d: MachineDef) -> String:
	if d.series_size < 2:
		return str(d.series_size)
	return _t("UI_MSHEET_SERIES_FMT").format({"n": d.series_size,
		"t": TextFmt.fmt(TextFmt.value("machines.series_wait_s"), "mmss")})


## Szansa przeżycia: Wyrok i Pokuta są pewne, Próba w procentach (Cewka – kolejno dla każdej ofiary, Słój – z odbiciem).
static func survival_text(d: MachineDef, p: float) -> String:
	match d.family:
		&"verdict":
			return _t("UI_MSHEET_ALWAYS_DIE")
		&"penance":
			return _t("UI_MSHEET_ALWAYS_LIVE")
	var pct := TextFmt.fmt(p, "pct") + "%"
	match d.special_rule:
		ResolveSystem.RULE_COIL:
			var out: Array[String] = []
			for i in d.series_size:
				match ResolveSystem.coil_role(i, d.series_size):
					ResolveSystem.ROLE_DIE:
						out.append(_t("UI_MSHEET_ROLE_DIE"))
					ResolveSystem.ROLE_LIVE:
						out.append(_t("UI_MSHEET_ROLE_LIVE"))
					_:
						out.append(pct)
			return " / ".join(out)
		ResolveSystem.RULE_JAR:
			return _t("UI_MSHEET_BACKFIRE_FMT").format({"p": pct,
				"b": TextFmt.fmt(TextFmt.value("resolve.jar_backfire_pct"), "int")})
	return pct


## Mnożnik łupu za ofiarę i stała premia Maszyny.
static func loot_text(d: MachineDef) -> String:
	var src := "@loot_mult*resolve.trial_mult" if d.family == &"trial" else "@loot_mult"
	var out := TextFmt.fmt(TextFmt.value(src, d), "mult")
	if d.loot_bonus_pct > 0.0:
		out += "  +%s%%" % TextFmt.fmt(d.loot_bonus_pct, "pct")
	return out


static func _t(key: String) -> String:
	return TranslationServer.translate(key)


func _fill_table() -> void:
	UiBits.clear(_table)
	var cells := _cells()
	for i in cells.size():
		@warning_ignore("integer_division")
		var at := Vector2(X + CELL_STEP.x * (i % 2), TABLE_Y + CELL_STEP.y * (i / 2))
		_put(str(cells[i][0]), CAP_PX, false, Pal.SCAB_DEEP, Rect2(at, Vector2(CELL_W, CAP_H)))
		var x := 0.0
		for id: StringName in cells[i][2]:
			var ic := UiAssets.boxed(id, ICON_CELL)
			ic.position = at + Vector2(x, CAP_H - 1.0)
			_table.add_child(ic)
			x += ICON_CELL.x + 6.0
		var val := str(cells[i][1])
		var px := VAL_PX
		while px > VAL_MIN_PX and _text_w(val, px) > CELL_W - x:
			px -= 1
		var v := _put(val, px, true, Pal.INK, Rect2(at + Vector2(x, CAP_H - 2.0), Vector2(CELL_W - x, 30)))
		v.name = "Value_%d" % i


func _put(s: String, px: int, bold: bool, col: Color, r: Rect2) -> Label:
	var l := LevelPaper.ink(s, px, col, r)
	DocFont.apply(l, px, bold)
	l.uppercase = false
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_table.add_child(l)
	return l


static func _fit_rect(tex: Texture2D, r: Rect2) -> Rect2:
	var ts := tex.get_size()
	var sz := ts * minf(r.size.x / ts.x, r.size.y / ts.y)
	return Rect2(r.position + (r.size - sz) * 0.5, sz)


static func _text_w(s: String, px: int, bold := true) -> float:
	var f: Font = DocFont.BOLD if bold else DocFont.REGULAR
	return ceilf(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)


## Tekst zawijany: największy stopień od `px` w dół, przy którym całość i każde słowo mieszczą się w polu etykiety.
static func fit(l: Label, s: String, px: int, min_px: int, bold: bool) -> void:
	var box := l.size
	var f := DocFont.apply(l, px, bold)
	while px > min_px:
		var ok := f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, box.x, px).y <= box.y
		for word in s.split(" "):
			ok = ok and _text_w(word, px, bold) <= box.x
		if ok:
			break
		px -= 1
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_constant_override(&"line_spacing", 0)
	l.size = box


# --- ruch ----------------------------------------------------------------------------------------------------------

## Karta wsuwa się z prawej krawędzi: wejście do karty i zmiana Maszyny (`delay` – gdy stara zjeżdża).
func enter_side(delay := 0.0) -> void:
	_tw = create_tween()
	if Settings.reduce_motion:
		_body.modulate.a = 0.0
		_tw.tween_property(_body, "modulate:a", 1.0, FADE_S)
		return
	_body.position.x = SIDE_DX
	_tw.tween_property(_body, "position:x", 0.0, IN_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT) \
		.set_delay(delay)


## Druk poprzedniej Maszyny zjeżdża pod dolną krawędź i znika („Ogranicz ruch” – przykrywa go nowy).
func swap_out() -> void:
	retire()
	if _tw != null:
		_tw.kill()
	_tw = create_tween()
	if Settings.reduce_motion:
		_tw.tween_interval(FADE_S)  # leży pod nową, aż ta się pokaże
	else:
		_tw.tween_property(_body, "position:y", SIZE.y + SHADOW.y * 4.0, OUT_S).set_trans(Tween.TRANS_QUAD) \
			.set_ease(Tween.EASE_IN)
	_tw.tween_callback(queue_free)


## Zamknięcie panelu: karta wysuwa się w prawo.
func leave_side(s: float) -> void:
	retire()
	if _tw != null:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(_body, "position:x", SIDE_DX, s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
