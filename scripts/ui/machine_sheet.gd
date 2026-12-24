# MachineSheet – KARTA MASZYNY M-nn (autor 22.12.2026: „żeby papirus się pojawiał i dawał informacje, co dana Maszyna
# robi, jak działa”), wygląd druków poziomów: arkusz `machine_sheet_<rodzina>` (art/v3/gen_machine_sheet.py – te same
# współrzędne), pismo DocFont. Od góry: pasek z numerem, wydarte zdjęcie (Maszyna z manifestu – ta sama co w Piwnicy –
# w taśmie `work`), nazwa, rodzaj i waluta, opis z regułą, tabela „jak działa”, stopka. Stopka zależnie od stanu:
#   do budowy     – koszt z ikonami i pole pieczątki `Build` (klik / Enter = stempel, na końcu sygnał `stamped`),
#   niedostępna   – koszt i czerwony odcisk z powodem (`Why`), bez schematu zamiast kosztu zdanie, skąd się go bierze,
#   zbudowana     – licznik cykli i ostatni łup tej sztuki, w polu odcisk UNDEVIL.
# Liczby tylko z definicji Maszyny, `DB.balance` (TextFmt), akcji `build_machine` i wpisu snapshotu – nic nie liczy.
# „Ogranicz ruch” – bez jazdy arkusza, taśmy, stempla i wstrząsu (odcisk od razu).
class_name MachineSheet
extends Control

## Stempel przyłożony i podniesiony – można budować.
signal stamped

# układ arkusza – te same liczby co w gen_machine_sheet.py
const SIZE := Vector2(540, 1030)
const PHOTO := Rect2(28, 70, 490, 286)
const FLOOR_Y := 330.0  # stopy Maszyny na zdjęciu
const FIELD := Rect2(292, 872, 208, 114)
const X := 36.0
const W := 474.0
const HEAD_Y := 31.0
const TITLE := Rect2(36, 364, 474, 54)
const TITLE_PX := 46
const TITLE_MIN_PX := 28
const KIND_Y := 418.0  # wiersz rodzaju i waluty
const KIND_H := 36.0
const KIND_PX := 25
const DESC := Rect2(36, 458, 474, 134)
const DESC_PX := 23
const DESC_MIN_PX := 17
const ROWS_Y := 608.0  # tabela między kreskami działów
const ROW_H := 36.0
const ROW_PX := 23
const ROW_MIN_PX := 17
const FOOT_Y := 842.0
const COST_Y := 880.0
const COST_W := 126.0
const COST_H := 44.0
const COST_PX := 30
const ICON := Vector2(28, 32)
const ART_LIT := 1.4  # ciemne żelazo na ciemnym zdjęciu – odbitka jaśniejsza niż bryła w Piwnicy
const ART_K := 2.0  # Maszyna 128 px → 256
const ART_FOOT := Vector2(64, 126)  # podstawa bryły w płótnie (MachineView.V6_FOOT)
const STAMP_PAD := 7.0
const STAMP_DEG := -5.0
const GHOST_A := 0.16
const GHOST_HOT_A := 0.45
const WHY_PX := 24
const WHY_MIN_PX := 13
const TOOL := Vector2(170, 234)
const TOOL_FOOT := 26.0
const TOOL_DROP := 230.0
const FALL_S := 0.15
const HOLD_S := 0.09
const LIFT_S := 0.2
const REST_S := 0.25  # odcisk widać, zanim ekran się zamknie
const SHAKE: Array[Vector2] = [Vector2(3, 6), Vector2(-3, -3), Vector2(2, 3), Vector2(-1, -2), Vector2.ZERO]
const SHAKE_STEP_S := 0.034
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const DIM_OFF := 0.24  # karta bez schematu
const ENTER_S := 0.34  # pierwsza karta wjeżdża spod ekranu
const SWAP_S := 0.16  # następna wsuwa się na poprzednią
const SWAP_DY := 46.0
const SIDE_DX := 600.0  # poza prawą krawędź pola gry

var def: MachineDef
var stamping := false
var _act: Dictionary = {}  # akcja build_machine ({} – bez schematu)
var _inst: Dictionary = {}  # wpis `machines` snapshotu ({} – karta rodzaju)
var _known := true
var _body: Control
var _sheet: Control
var _print: TextureRect
var _tool: TextureRect
var _hot := false
var _tw: Tween


## `no` – numer karty; `act` – akcja `build_machine`; `inst` – stojąca sztuka; `known` – wiadomo, co to za Maszyna.
func setup(p_def: MachineDef, no: int, act: Dictionary, inst: Dictionary, known: bool) -> void:
	def = p_def
	_act = act
	_inst = inst
	_known = known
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
	_fill_table()
	_fill_foot()
	if locked():
		_sheet.modulate = LevelPaper.shade(DIM_OFF)


func built() -> bool:
	return not _inst.is_empty()


func locked() -> bool:
	return _act.is_empty() and not built()


## Karta zeszła pod następną: zostaje sam obraz, bez pola pieczątki (klawiatura nie podbije przykrytej karty).
func retire() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := _sheet.get_node_or_null("Build")
	if b != null:
		_sheet.remove_child(b)
		b.queue_free()


func can_stamp() -> bool:
	return not built() and bool(_act.get("enabled", false))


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


## Maszyna na zdjęciu: taśma pracy z ofiarą (pokazuje, jak działa); bez schematu – sama sylwetka i kłódka.
func _fill_photo() -> void:
	var at := Vector2(PHOTO.get_center().x, FLOOR_Y)
	var disc := LevelPaper.art(TabBackdrop.soft_disc(), Rect2(at - Vector2(130, 18), Vector2(260, 36)))
	disc.modulate = Color(Pal.VOID_DEEP, 0.85)
	_sheet.add_child(disc)
	var tex := UiAssets.texture(def.art_id, Vector2i(128, 128))
	var art := LevelPaper.art(tex, Rect2((at - ART_FOOT * ART_K).round(), tex.get_size() * ART_K))
	art.name = "Machine"
	art.modulate = Color(ART_LIT, ART_LIT, ART_LIT)
	_sheet.add_child(art)
	if locked():
		art.modulate = Pal.VOID_2
		var lock := UiAssets.boxed(&"icon_lock_closed", Vector2(70, 80))
		lock.position = at - Vector2(35, 150)
		_sheet.add_child(lock)
		return
	var anim := UiAnim.new(art)
	_sheet.add_child(anim)
	anim.play(def.art_id, &"work")


func _fill_text() -> void:
	var title := (tr(def.name_key) if _known else "???").to_upper()
	var px := TITLE_PX
	while px > TITLE_MIN_PX and _text_w(title, px, false) > TITLE.size.x:
		px -= 2
	_put(title, px, false, Pal.INK, TITLE)
	var row := Control.new()
	row.name = "Kind"
	row.position = Vector2(X, KIND_Y)
	row.size = Vector2(W, KIND_H)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	row.draw.connect(_draw_kind.bind(row))
	_sheet.add_child(row)
	var text := tr("UI_MACHINES_SCHEM_FROM_BONUS")
	if _known:
		var prev: Dictionary = _act.get("preview", {})
		text = tr(def.desc_key).format(prev["desc_args"]) if prev.has("desc_args") \
			else TextFmt.desc(def.desc_key, def.desc_args, def)
		if def.rule_key != "":
			text += " " + TextFmt.text(def, "rule_key")
	var l := LevelPaper.body(text, Pal.SCAB_DEEP, DESC)
	l.name = "Desc"
	_fit(l, text, DESC_PX, DESC_MIN_PX, false)
	_sheet.add_child(l)


## `WYROK → [krew] KREW` po lewej, poziom Maszyny po prawej. Strzałki nie ma w kroju maszyny – jest rysowana.
func _draw_kind(ci: Control) -> void:
	var f := DocFont.BOLD
	var y := roundf((KIND_H + f.get_ascent(KIND_PX) - f.get_descent(KIND_PX)) * 0.5)
	var fam := tr("UI_FAMILY_%s" % String(def.family).to_upper())
	ci.draw_string(f, Vector2(0, y), fam, HORIZONTAL_ALIGNMENT_LEFT, -1, KIND_PX, Pal.BLOOD)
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
		if both.size() > 1:  # Próba płaci jednym albo drugim – same ikony, obok mieści się poziom
			x += ICON.x + 10.0
			continue
		var word := tr(cur[1])
		ci.draw_string(f, Vector2(x + ICON.x + 6, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, KIND_PX, Pal.INK)
		x += ICON.x + 20.0 + _text_w(word, KIND_PX)
	var tier := tr("UI_SCHEM_TIER_FMT").format({"t": tr("UI_TIER_%d" % def.tier)})
	ci.draw_string(f, Vector2(W - _text_w(tier, KIND_PX), y), tier, HORIZONTAL_ALIGNMENT_LEFT, -1, KIND_PX,
		Pal.SCAB_DEEP)


## Czym płaci rodzaj: [ikona, nazwa, waluta].
func _currencies() -> Array:
	var blood := [&"icon_blood", "HUD_BLOOD", "blood"]
	var souls := [&"icon_soul", "HUD_SOULS", "souls"]
	match def.family:
		&"verdict":
			return [blood]
		&"penance":
			return [souls]
	return [blood, souls]


# --- tabela „jak działa” --------------------------------------------------------------------------------------------

## Wiersze [podpis, tekst, ikony walut przed tekstem].
func _rows() -> Array:
	var none := "???"
	var slots := str(def.slot_size)
	if not _known:
		return [[tr("UI_MSHEET_CYCLE"), none, false], [tr("UI_MSHEET_AT_ONCE"), none, false],
			[tr("UI_MSHEET_LOOT"), none, false], [tr("UI_MSHEET_SLOTS"), slots, false]]
	var once := str(def.series_size)
	if def.series_size > 1:
		once = tr("UI_MSHEET_SERIES_FMT").format({"n": def.series_size,
			"t": TextFmt.fmt(TextFmt.value("machines.series_wait_s"), "mmss")})
	var gem := tr("UI_MSHEET_NONE")
	if def.crystal_slots > 0:
		gem = str(def.crystal_slots)
		var c := DB.crystal(StringName(str(_inst.get("crystal", ""))))
		if c != null:
			gem = tr(str(c.get(&"name_key")))
	return [
		[tr("UI_MSHEET_CYCLE"), tr("UI_MSHEET_SECONDS_FMT").format({"s": TextFmt.fmt(def.work_time_s, "num")}), false],
		[tr("UI_MSHEET_AT_ONCE"), once, false],
		[tr("UI_MSHEET_SURVIVAL"), _survival(), false],
		[tr("UI_MSHEET_LOOT"), _loot(), true],
		[tr("UI_MSHEET_SLOTS"), slots, false],
		[tr("UI_MSHEET_CRYSTAL"), gem, false],
	]


## Szansa przeżycia: Wyrok i Pokuta są pewne, Próba w procentach (Cewka – kolejno dla każdej ofiary, Słój – z odbiciem).
func _survival() -> String:
	match def.family:
		&"verdict":
			return tr("UI_MSHEET_ALWAYS_DIE")
		&"penance":
			return tr("UI_MSHEET_ALWAYS_LIVE")
	var p := float(_inst.get("p_survive", float(def.trial_base_survive) / TextFmt.PCT))
	var pct := TextFmt.fmt(p, "pct") + "%"
	match def.special_rule:
		ResolveSystem.RULE_COIL:
			var out: Array[String] = []
			for i in def.series_size:
				match ResolveSystem.coil_role(i, def.series_size):
					ResolveSystem.ROLE_DIE:
						out.append(tr("UI_MSHEET_ROLE_DIE"))
					ResolveSystem.ROLE_LIVE:
						out.append(tr("UI_MSHEET_ROLE_LIVE"))
					_:
						out.append(pct)
			return " / ".join(out)
		ResolveSystem.RULE_JAR:
			return tr("UI_MSHEET_BACKFIRE_FMT").format({"p": pct,
				"b": TextFmt.fmt(TextFmt.value("resolve.jar_backfire_pct"), "int")})
	return pct


## Mnożnik łupu za ofiarę i stała premia Maszyny.
func _loot() -> String:
	var src := "@loot_mult*resolve.trial_mult" if def.family == &"trial" else "@loot_mult"
	var out := TextFmt.fmt(TextFmt.value(src, def), "mult")
	if def.loot_bonus_pct > 0.0:
		out += "  +%s%%" % TextFmt.fmt(def.loot_bonus_pct, "pct")
	return out


func _fill_table() -> void:
	var rows := _rows()
	for i in rows.size():
		var r := Rect2(X, ROWS_Y + ROW_H * i, W, ROW_H)
		var name_s := str(rows[i][0])
		var val := str(rows[i][1])
		_put(name_s, ROW_PX, false, Pal.SCAB_DEEP, r)
		var px := ROW_PX
		var free := W - _text_w(name_s, ROW_PX, false) - 40.0
		while px > ROW_MIN_PX and _text_w(val, px) > free:
			px -= 1
		var v := _put(val, px, true, Pal.INK, r)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var right := X + W - _text_w(val, px) - 10.0
		if bool(rows[i][2]):
			var cur := _currencies()
			cur.reverse()
			for c: Array in cur:
				right -= ICON.x
				_icon(c[0], Rect2(right, r.position.y + (ROW_H - ICON.y) * 0.5, ICON.x, ICON.y))
				right -= 6.0
		_dots(X + _text_w(name_s, ROW_PX, false) + 10.0, right, r.position.y + ROW_H * 0.5 + 7.0)


## Kropki prowadzące od podpisu do wartości.
func _dots(from: float, to: float, y: float) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var x := ceilf(from / 8.0) * 8.0
		while x < to:
			c.draw_rect(Rect2(x, y, 2, 2), Color(Pal.SCAB_DARK, 0.55))
			x += 8.0)
	_sheet.add_child(c)


# --- stopka --------------------------------------------------------------------------------------------------------

func _fill_foot() -> void:
	if built():
		_fill_built()
		return
	if locked():
		_put(tr("UI_MACHINES_SCHEMATIC"), ROW_PX, true, Pal.INK, Rect2(X, FOOT_Y, 240, 30))
		var s := tr("UI_MSHEET_FROM_BONUS")
		var l := LevelPaper.body(s, Pal.SCAB_DEEP, Rect2(X, COST_Y - 2, 236, 112))
		l.name = "FromBonus"
		_fit(l, s, ROW_PX, ROW_MIN_PX, false)
		_sheet.add_child(l)
		_why_mark(tr("UI_NO_SCHEMATIC"))
		return
	_put(tr("UI_MSHEET_COST"), ROW_PX, true, Pal.INK, Rect2(X, FOOT_Y, 240, 30))
	_fill_cost()
	if not can_stamp():
		_why_mark(why_text(_act))
		return
	var cap := _put(tr("UI_BUILD"), ROW_PX, true, Pal.BLOOD, Rect2(FIELD.position.x, FOOT_Y, FIELD.size.x, 26))
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add_print(GHOST_A)
	var b := Button.new()
	b.name = "Build"
	b.position = FIELD.position
	b.size = FIELD.size
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = tr("UI_BUILD")
	for st: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.draw.connect(_draw_field.bind(b))
	b.mouse_entered.connect(_set_hot.bind(true))
	b.mouse_exited.connect(_set_hot.bind(false))
	b.focus_entered.connect(_set_hot.bind(true))
	b.focus_exited.connect(_set_hot.bind(false))
	b.pressed.connect(stamp)
	_sheet.add_child(b)
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	_body.add_child(_tool)


## Koszt w dwóch kolumnach (do sześciu pozycji); brakująca waluta – krwistą czerwienią.
func _fill_cost() -> void:
	var cost: Dictionary = _act.get("cost", {})
	var why := str(_act.get("why_disabled", ""))
	var items: Array = []
	if float(cost.get("sand_s", 0.0)) > 0.0:
		items.append([&"ui_hourglass_small", Hourglass.format_seconds(ceili(float(cost["sand_s"]))), why == "no_sand"])
	for k: Array in SchemBits.COST_CHIPS:
		if int(cost.get(k[0], 0)) > 0:
			items.append([k[1], str(int(cost[k[0]])), why == k[2]])
	if items.is_empty():
		_put(tr("UI_PRICE_FREE"), COST_PX, true, Pal.INK, Rect2(X, COST_Y, 240, COST_H))
	for i in items.size():
		@warning_ignore("integer_division")
		var r := Rect2(X + COST_W * (i % 2), COST_Y + COST_H * (i / 2), COST_W, COST_H)
		_icon(items[i][0], Rect2(r.position + Vector2(0, (COST_H - ICON.y) * 0.5), ICON))
		var box := Rect2(r.position + Vector2(ICON.x + 8, 0), r.size - Vector2(ICON.x + 12, 0))
		var px := COST_PX
		while px > ROW_MIN_PX and _text_w(items[i][1], px) > box.size.x:
			px -= 1
		var l := _put(items[i][1], px, true, Pal.BLOOD if items[i][2] else Pal.INK, box)
		l.name = "Cost_%d" % i


func _fill_built() -> void:
	_put(tr("UI_MSHEET_BUILT"), ROW_PX, true, Pal.INK, Rect2(X, FOOT_Y, 250, 30))
	var last: Dictionary = _inst.get("last_loot", {})
	var y := COST_Y
	_put(tr("UI_MSHEET_CYCLES"), ROW_PX, false, Pal.SCAB_DEEP, Rect2(X, y, 240, ROW_H))
	_put(str(int(_inst.get("cycles", 0))), ROW_PX, true, Pal.INK, Rect2(X, y, 236, ROW_H)).horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_RIGHT
	_put(tr("UI_MSHEET_LAST_LOOT"), ROW_PX, false, Pal.SCAB_DEEP, Rect2(X, y + ROW_H, 240, ROW_H))
	var x := X
	for c: Array in [[&"icon_blood", "blood"], [&"icon_soul", "souls"]]:
		var n := int(last.get(c[1], 0))
		if n <= 0:
			continue
		_icon(c[0], Rect2(x, y + ROW_H * 2.0 + 2.0, ICON.x, ICON.y))
		var s := "+%d" % n
		_put(s, KIND_PX, true, Pal.INK, Rect2(x + ICON.x + 6, y + ROW_H * 2.0, 90, ROW_H))
		x += ICON.x + 22.0 + _text_w(s, KIND_PX)
	if x == X:
		_put(tr("UI_MSHEET_NONE"), ROW_PX, true, Pal.INK, Rect2(X, y + ROW_H, 236, ROW_H)).horizontal_alignment = \
			HORIZONTAL_ALIGNMENT_RIGHT
	_add_print(1.0)


func _add_print(a: float) -> void:
	_print = LevelPaper.stamp(FIELD.grow(-STAMP_PAD), STAMP_DEG)
	_print.name = "Stamp"
	_print.modulate.a = a
	_sheet.add_child(_print)


## Odcisk skreślenia w polu pieczątki, powód dopisany nad nim pismem maszynowym.
func _why_mark(text: String) -> void:
	var mark := LevelPaper.stamp(FIELD.grow(-STAMP_PAD), STAMP_DEG, &"stamp_denied")
	mark.name = "Why"
	mark.mouse_filter = Control.MOUSE_FILTER_STOP
	mark.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
	mark.gui_input.connect(func(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			LevelPaper.jolt(mark))
	_sheet.add_child(mark)
	var s := text.to_upper()
	var px := WHY_PX
	while px > WHY_MIN_PX and _text_w(s, px) > FIELD.size.x:
		px -= 1
	var l := _put(s, px, true, Pal.BLOOD, Rect2(FIELD.position.x, FOOT_Y, FIELD.size.x, 26))
	l.name = "WhyText"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _set_hot(on: bool) -> void:
	var b := _sheet.get_node_or_null("Build") as Button
	_hot = b != null and (b.is_hovered() or b.has_focus())
	if stamping or _print == null or b == null:
		return
	if on:
		AudioHub.play("ui_hover")
	_print.modulate.a = GHOST_HOT_A if _hot else GHOST_A
	b.queue_redraw()


## Wskazane pole: grubsza przerywana ramka i lekkie zabarwienie papieru.
func _draw_field(ci: Control) -> void:
	if not _hot or stamping:
		return
	var r := Rect2(Vector2.ZERO, FIELD.size)
	ci.draw_rect(r, Color(Pal.BLOOD, 0.1))
	var c := [r.position, Vector2(r.end.x, 0), r.end, Vector2(0, r.end.y), r.position]
	for i in 4:
		ci.draw_dashed_line(c[i], c[i + 1], Pal.BLOOD, 4.0, 10.0)


# --- klocki pisma ---------------------------------------------------------------------------------------------------

func _put(s: String, px: int, bold: bool, col: Color, r: Rect2) -> Label:
	var l := LevelPaper.ink(s, px, col, r)
	DocFont.apply(l, px, bold)
	l.uppercase = false
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)
	return l


func _icon(id: StringName, r: Rect2) -> void:
	var t := UiAssets.boxed(id, r.size)
	t.position = r.position
	_sheet.add_child(t)


## Napis powodu blokady: `NO SLOTS`, `MISSING n SCRAP`, inaczej `WHY_*`.
static func why_text(action: Dictionary) -> String:
	var why := str(action.get("why_disabled", ""))
	match why:
		"no_slots":
			return TranslationServer.translate("UI_NO_SLOTS")
		"no_scrap":  # brakująca różnica: cena − Złom w zapasie (Q-104)
			var need := maxi(1, int((action.get("cost", {}) as Dictionary).get("scrap", 0)) - Run.scrap)
			return TranslationServer.translate("UI_MPANEL_MISSING_SCRAP_FMT").format({"n": need})
	return TranslationServer.translate("WHY_%s" % why.to_upper()) if why != "" else ""


static func _fit_rect(tex: Texture2D, r: Rect2) -> Rect2:
	var ts := tex.get_size()
	var sz := ts * minf(r.size.x / ts.x, r.size.y / ts.y)
	return Rect2(r.position + (r.size - sz) * 0.5, sz)


static func _text_w(s: String, px: int, bold := true) -> float:
	var f: Font = DocFont.BOLD if bold else DocFont.REGULAR
	return ceilf(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)


## Tekst zawijany: największy stopień od `px` w dół, przy którym całość i każde słowo mieszczą się w polu etykiety.
static func _fit(l: Label, s: String, px: int, min_px: int, bold: bool) -> void:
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

## Karta wjeżdża: pierwsza spod dolnej krawędzi ekranu, następne krótko, na poprzednią.
func enter(first: bool) -> void:
	if Settings.reduce_motion:
		return
	_body.position.y = SIZE.y + SHADOW.y if first else SWAP_DY
	if not first:
		_body.modulate.a = 0.0
	_tw = create_tween().set_parallel()
	_tw.tween_property(_body, "position:y", 0.0, ENTER_S if first else SWAP_S).set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_OUT)
	_tw.tween_property(_body, "modulate:a", 1.0, SWAP_S * 0.5)


## Karta wsuwa się z prawej krawędzi (panel Maszyny).
func enter_side(delay := 0.0) -> void:
	if Settings.reduce_motion:
		return
	_body.position.x = SIDE_DX
	_tw = create_tween()
	_tw.tween_property(_body, "position:x", 0.0, ENTER_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT) \
		.set_delay(delay)


## …i wysuwa się tą samą drogą.
func leave_side(s: float) -> void:
	retire()
	if _tw != null:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(_body, "position:x", SIDE_DX, s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Pieczątka w polu: stempel spada, zostaje odcisk, na końcu `stamped`.
func stamp() -> void:
	if stamping or not can_stamp():
		return
	stamping = true
	(_sheet.get_node("Build") as Button).queue_redraw()
	if Settings.reduce_motion:
		_land()
		create_tween().tween_callback(stamped.emit).set_delay(REST_S)
		return
	_print.visible = false
	var foot := (FIELD.get_center() - Vector2(TOOL.x * 0.5, TOOL.y - TOOL_FOOT)).round()
	_tool.position = foot - Vector2(0, TOOL_DROP)
	_tool.modulate.a = 0.0
	_tool.visible = true
	var tw := create_tween()
	tw.tween_property(_tool, "position:y", foot.y, FALL_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_tool, "modulate:a", 1.0, FALL_S * 0.4)
	tw.tween_callback(_land)
	tw.tween_interval(HOLD_S)
	tw.tween_property(_tool, "position:y", foot.y - TOOL_DROP * 0.7, LIFT_S)
	tw.parallel().tween_property(_tool, "modulate:a", 0.0, LIFT_S).set_ease(Tween.EASE_IN)
	tw.tween_interval(REST_S)
	tw.tween_callback(stamped.emit)


func _land() -> void:
	_print.modulate.a = 1.0
	_print.visible = true
	AudioHub.play("stamp_hit")
	if Settings.reduce_motion:
		return
	var tw := create_tween()
	for d in SHAKE:
		tw.tween_property(_sheet, "position", d, SHAKE_STEP_S)
