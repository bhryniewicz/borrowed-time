# Hakownia i Piec – THE HOOKS & FURNACE v3 (pakiet E3, D178; wzorzec `Screens/reframed/room-hooks`, `full/hooks`;
# spec docs/grafika/ekrany/hooks.md). Czas PŁYNIE (`open_room {room: hooks}` bez pauzy). Rama RoomFrameV3; z lewej
# `scene_hooks` (+ `‹ DOOR` → mapa), z prawej: THE RACK (obiekt `map_hooks_<n>` wg powieszonych, kafle haków:
# powieszone Trofeum `+5%`, `FREE HOOK · DROP A TROPHY`, `+1 HOOK · 50` → `buy_hook`, `NO HOOK`), THE FURNACE (zimny /
# pali – taśma `furnace_burn`, po spaleniu raz `furnace_flare` i plakietka efektu; `BURN A TROPHY · +0:20`, limit
# zabójstw), pas `KILLS GIVE +n% · HOOKS n/m`, THE TRAY (karty Trofeów; specjalne – ramka `blood` i `!`) i BURN OR
# HANG? (wybrane specjalne – jego efekt). Klik karty → wybór (stan UI); klik wolnego haka → `trophy_hang`, klik Pieca
# → `trophy_burn` / `trophy_unhang_burn`; klik powieszonego → wybór. Dane: `run.trophies` (TrophyBits.state()) i
# available_actions – nic nie liczy.
class_name HooksScreen
extends Control

signal close_requested

const RACK := Rect2(648, 150, 794, 266)
const FURNACE := Rect2(1456, 150, 432, 266)
const SUM := Rect2(648, 432, 1240, 60)
const TRAY := Rect2(648, 508, 846, 460)
const DET := Rect2(1510, 508, 378, 460)
const TILE_ROW1 := [Rect2(826, 196, 292, 96), Rect2(1130, 196, 294, 96)]
const TILE_ROW2 := [Rect2(826, 304, 190, 96), Rect2(1028, 304, 192, 96), Rect2(1232, 304, 192, 96)]
const FURNACE_ART := Vector2(200, 146)
const CARD := Vector2(194, 262)
const FLOAT_S := 1.4
const FLOAT_PX_S := 30.0

var _frame: RoomFrameV3
var _ui: Control
var _sub: Label
var _rack: Control
var _furnace_box: J4Box
var _furnace: TextureRect
var _furnace_anim := UiAnim.new()
var _furnace_info: VBoxContainer
var _furnace_state: Label
var _sum: J4Box
var _tray: J4Box
var _det: J4Box
var _sel := {}  # {src: "tray", id} / {src: "hook", i}
var _key := ""
var _clock := 0.0
var _flaring := false
var _flare_hit := false
var _flare_text := ""
var _floats: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = RoomBits.FIELD
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame = RoomFrameV3.new()
	_frame.title_key = "UI_BR_HOOKS_TITLE"
	_frame.crumb_key = "UI_THE_HOOKS"
	_frame.hint_key = "UI_BR_HINT_HOOKS"
	_frame.say_key = "UI_DEMON_SAY_HOOKS"
	_frame.back_pressed.connect(_back_to_cellar)
	_frame.crumb_pressed.connect(func() -> void: close_requested.emit())
	add_child(_frame)
	_ui = _frame.content
	_ui.add_child(RoomFrameV3.illustration(&"scene_hooks", "UI_BR_HOOKS_WHO", "UI_BR_HOOKS_CAP"))
	var door := J4Box.make([[Pal.INK, 3]], Pal.VOID_2, 0, Vector4(12, 4, 12, 4))
	door.add_child(J4Bits.label("‹ " + tr("UI_BR_DOOR"), &"LabelLabel", Pal.BONE))
	door.position = Vector2(44, 130)
	RoomBits.clickable(door, func() -> void: close_requested.emit())
	_ui.add_child(door)
	_sub = UiBits.label("", &"LabelLabel")
	_ui.add_child(RoomFrameV3.head(tr("UI_THE_HOOKS"), _sub))
	_ui.add_child(RoomFrameV3.section(RACK))
	_rack = Control.new()
	_rack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_rack)
	TutorialHint.tag(_rack, "hooks")  # samouczek modalny (D250)
	TutorialHint.tag(_rack, "hooks_rack")
	_furnace_box = RoomFrameV3.section(FURNACE)
	_ui.add_child(_furnace_box)
	TutorialHint.tag(_furnace_box, "furnace")  # samouczek modalny (D250)
	var fhead := HBoxContainer.new()
	fhead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fhead.position = FURNACE.position + Vector2(16, 14)
	fhead.size = Vector2(FURNACE.size.x - 32, 32)
	var ft := J4Bits.label(tr("UI_THE_FURNACE"), &"LabelTitle", Pal.BONE)
	ft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fhead.add_child(ft)
	_furnace_state = J4Bits.label("", &"LabelLabel", Pal.FLESH_DARK)
	fhead.add_child(_furnace_state)
	_ui.add_child(fhead)
	_furnace = TextureRect.new()
	_furnace.position = Vector2(roundf(FURNACE.get_center().x - FURNACE_ART.x * 0.5), FURNACE.position.y + 46)
	UiAssets.fit(_furnace, &"furnace_cold", FURNACE_ART)
	_furnace_anim.target = _furnace
	_furnace.add_child(_furnace_anim)
	RoomBits.clickable(_furnace, _on_furnace)
	_ui.add_child(_furnace)
	_furnace_info = UiBits.vbox(6)
	_furnace_info.position = Vector2(FURNACE.position.x + 20, FURNACE.position.y + 196)
	_furnace_info.custom_minimum_size = Vector2(FURNACE.size.x - 40, 0)
	_ui.add_child(_furnace_info)
	_sum = J4Box.make([[Pal.INK, 3], [Pal.BLOOD, 2]], Pal.VOID_2, 0, Vector4(16, 6, 16, 6))
	_sum.position = SUM.position
	_sum.size = SUM.size
	_sum.custom_minimum_size = SUM.size
	_ui.add_child(_sum)
	TutorialHint.tag(_sum, "hooks_summary")  # samouczek modalny (D250)
	_tray = RoomFrameV3.section(TRAY)
	_ui.add_child(_tray)
	TutorialHint.tag(_tray, "trophy_tray")  # samouczek modalny (D250)
	_det = RoomFrameV3.section(DET)
	_ui.add_child(_det)
	TutorialHint.tag(_det, "trophy_detail")  # samouczek modalny (D250)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _key = "")
	EventBus.trophy_burnt.connect(_on_trophy_burnt)
	_furnace_anim.finished.connect(_on_flare_finished)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_key = ""


func _process(delta: float) -> void:
	if _flaring and not _flare_hit and _furnace_anim.frame() >= _furnace_anim.hit_frame():
		_flare_hit = true
		_float_effect(_flare_text)
	_tick_floats(delta)
	_clock += delta
	if _clock >= 0.25:
		_clock = 0.0
		refresh()


func _back_to_cellar() -> void:
	close_requested.emit()
	if Run.screens.has(&"backroom"):
		GameAPI.decide({"id": "close_screen"})


func _state() -> Dictionary:
	return TrophyBits.state()


func _actions() -> Array:
	return SurvivorBits.actions()


## Klucz przebudowy bez wieku Trofeów (`age_s` rośnie co klatkę).
static func _stable(st: Dictionary) -> String:
	var c := st.duplicate(true)
	for k in ["tray", "hung", "hung_list"]:
		for t: Variant in c.get(k, []):
			if t is Dictionary:
				(t as Dictionary).erase("age_s")
	return JSON.stringify(c)


func refresh() -> void:
	var st := _state()
	var acts := _actions()
	var buy := SurvivorBits.find(acts, ["buy_hook"])
	var key := "%s|%s|%s|%s|%s|%s" % [_stable(st), JSON.stringify(buy), JSON.stringify(_sel),
		Settings.blood_mode, Settings.reduce_motion, TranslationServer.get_locale()]
	if key == _key:
		return
	_key = key
	if not _sel.is_empty() and _selected(st).is_empty():
		_sel = {}
	_sub.text = tr("UI_HOOKS_SUB_FMT").format({"pct": _each_pct(st)})
	_build_rack(st, buy)
	_build_sum(st)
	_build_furnace(st)
	_build_tray(st)
	_build_det(st)


# --- THE RACK -------------------------------------------------------------------------------------------------------

func _hooks_owned(st: Dictionary) -> int:
	return int(st.get("hooks", DB.balance.get_value("trophies.hooks_start", 0)))


func _hung(st: Dictionary) -> Array:
	var h: Variant = st.get("hung", [])
	return h if h is Array else []


func _hung_count(st: Dictionary) -> int:
	return _hung(st).filter(func(t: Variant) -> bool: return t is Dictionary and not (t as Dictionary).is_empty()) \
		.size()


func _build_rack(st: Dictionary, buy: Dictionary) -> void:
	UiBits.clear(_rack)
	var owned := _hooks_owned(st)
	var hmax := int(st.get("hooks_max", DB.balance.get_value("trophies.hooks_max", 0)))
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.position = RACK.position + Vector2(16, 14)
	head.size = Vector2(RACK.size.x - 32, 32)
	var t := J4Bits.label(tr("UI_BR_RACK"), &"LabelTitle", Pal.BONE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(J4Bits.label(tr("UI_BR_RACK_SUB_FMT").format({"n": _hung_count(st), "h": owned, "max": hmax}),
		&"LabelLabel", Pal.FLESH_DARK))
	_rack.add_child(head)
	var art := UiAssets.boxed(UiAssets.blood_variant(StringName("map_hooks_%d" % clampi(_hung_count(st), 0, 2))),
		Vector2(156, 156))
	art.position = Vector2(RACK.position.x + 12, RACK.position.y + 64)
	_rack.add_child(art)
	var rects: Array = TILE_ROW1 + TILE_ROW2
	var hung := _hung(st)
	var sel := _selected(st)
	var hangable := not sel.is_empty() and str(_sel.get("src", "")) == "tray" and TrophyBits.can_hang(sel)
	for i in mini(maxi(hmax, owned), rects.size()):
		var r: Rect2 = rects[i]
		if i < owned:
			var tv: Variant = hung[i] if i < hung.size() else null
			if tv is Dictionary and not (tv as Dictionary).is_empty():
				var on := str(_sel.get("src", "")) == "hook" and int(_sel.get("i", -1)) == i
				var tile := _tile(r, Pal.BONE if on else Pal.BLOOD)
				var col := _tile_col(tile)
				var pic := UiAssets.boxed(TrophyBits.art(tv), Vector2(40, 40))
				pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				col.add_child(pic)
				col.add_child(_c(J4Bits.label(TrophyBits.name_of(tv), &"LabelLabel", Pal.BONE)))
				var row := UiBits.hbox(4)
				row.alignment = BoxContainer.ALIGNMENT_CENTER
				row.add_child(J4Bits.label(tr("UI_PCT_FMT").format({"pct": _each_pct(st)}), &"LabelLabel", Pal.FLESH))
				row.add_child(UiBits.currency_icon("blood"))
				col.add_child(row)
				RoomBits.clickable(tile, _select.bind({"src": "hook", "i": i}))
			else:
				var tile := _tile(r, Pal.BONE if hangable else Pal.PANEL)
				var col := _tile_col(tile)
				var pic := UiAssets.boxed(&"hooks_hook", Vector2(24, 40))
				pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				col.add_child(pic)
				col.add_child(_c(J4Bits.label(tr("UI_FREE_HOOK"), &"LabelLabel", Pal.BONE_SHADE)))
				col.add_child(_c(J4Bits.label(tr("UI_DROP_TROPHY"), &"LabelLabel", Pal.FLESH_DARK)))
				if hangable:
					RoomBits.clickable(tile, _hang.bind(i))
		elif i == owned and not buy.is_empty() and str(buy.get("why_disabled", "")) != "max_hooks":
			var tile := _tile(r, Pal.PANEL)
			var col := _tile_col(tile)
			var b := _buy_button(buy)
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			col.add_child(b)
			var pr := RoomBits.price_row("blood", int((buy.get("cost", {}) as Dictionary).get("blood",
				st.get("next_hook_cost", 0))), &"LabelLabel", not bool(buy.get("enabled", false))
				and str(buy.get("why_disabled", "")) == "no_blood")
			pr.alignment = BoxContainer.ALIGNMENT_CENTER
			col.add_child(pr)
		else:
			var tile := _tile(r, Pal.PANEL)
			var col := _tile_col(tile)
			var lk := UiAssets.boxed(&"icon_lock_closed", Vector2(22, 26))
			lk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			col.add_child(lk)
			col.add_child(_c(J4Bits.label(tr("UI_NO_HOOK"), &"LabelLabel", Pal.FLESH_DARK)))


func _tile(r: Rect2, accent: Color) -> J4Box:
	var t := J4Box.make([[Pal.INK, 3], [accent, 2]], Pal.VOID, 0, Vector4(8, 6, 8, 6))
	t.position = r.position
	t.size = r.size
	t.custom_minimum_size = r.size
	_rack.add_child(t)
	return t


func _tile_col(t: J4Box) -> VBoxContainer:
	var col := UiBits.vbox(2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_child(col)
	return col


func _c(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## `+1 HOOK`: akcja `buy_hook` (cena pod spodem); brak Krwi → przycisk wyłączony, cena `alarm`.
func _buy_button(a: Dictionary) -> Button:
	var b := RoomBits.small_button(tr("ACTION_BUY_HOOK").trim_suffix(" ·"), true)
	b.custom_minimum_size = Vector2(0, 36)
	var ok := bool(a.get("enabled", false))
	b.disabled = not ok
	if not ok and not a.is_empty():
		b.tooltip_text = SurvivorBits.why(a)
	b.pressed.connect(func() -> void: SurvivorBits.decide(a))
	return b


func _each_pct(st: Dictionary) -> String:
	return TextFmt.fmt(st.get("hook_bonus_each", DB.balance.get_value("trophies.hook_bonus", 0.0)), "pct")


# --- pas sumy -------------------------------------------------------------------------------------------------------

func _build_sum(st: Dictionary) -> void:
	UiBits.clear(_sum)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pct := TextFmt.fmt(st.get("bonus", 0.0), "pct")
	var lead := tr("UI_HOOKS_SUM_FMT").format({"pct": pct}).trim_suffix("+%s%%" % pct).strip_edges()
	var a := J4Bits.label(lead, &"LabelLabel", Pal.BONE_SHADE)
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(a)
	row.add_child(J4Bits.label("+%s%%" % pct, &"LabelPlaque", Pal.BONE))
	var bi := UiBits.currency_icon("blood")
	bi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bi)
	var c := J4Bits.label("· " + tr("UI_HOOKS_COUNT_FMT").format({"n": _hung_count(st), "max": _hooks_owned(st)}),
		&"LabelLabel", Pal.BONE_SHADE)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(c)
	var hmax := int(st.get("hooks_max", DB.balance.get_value("trophies.hooks_max", 0)))
	var each := float(st.get("hook_bonus_each", DB.balance.get_value("trophies.hook_bonus", 0.0)))
	var note := UiBits.label(tr("UI_HOOKS_SUM_NOTE_FMT").format({"max": hmax, "pct": TextFmt.fmt(each * hmax, "pct")}),
		&"LabelBody", Pal.BONE)
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(note)
	_sum.add_child(row)


# --- Piec -----------------------------------------------------------------------------------------------------------

func _build_furnace(st: Dictionary) -> void:
	var hot := not _sel.is_empty()
	if _flaring:
		pass  # `flare` dogrywa się do końca, potem _on_flare_finished przebudowuje
	elif hot and not Settings.reduce_motion and UiAssets.sprite_frames(&"furnace_burn") != null:
		_furnace_anim.play(&"furnace_burn", &"burn")
		UiAssets.apply_filter(_furnace, &"furnace_burn")
	else:
		_furnace_anim.stop()
		UiAssets.fit(_furnace, &"furnace_burn_0" if hot else &"furnace_cold", FURNACE_ART)
	_furnace_box.rings = [[Pal.INK, 3], [Pal.BLOOD if hot else Pal.PANEL, 2]]
	_furnace_box.restyle()
	_furnace_state.text = tr("UI_BR_LIT") if hot else tr("UI_BR_COLD")
	UiBits.clear(_furnace_info)
	var row := UiBits.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(J4Bits.label(_furnace_sub(st), &"LabelLabel", Pal.BONE))
	row.add_child(UiBits.icon(&"ui_hourglass_small", 2))
	_furnace_info.add_child(row)
	var kc := TrophyBits.kill_cap(st)
	if not kc.is_empty():
		_furnace_info.add_child(_kill_limit(kc))


func _furnace_sub(st: Dictionary) -> String:
	var t := _selected(st)
	var pv := TrophyBits.preview(t) if not t.is_empty() else {}
	if not TrophyBits.has_sand(pv):
		pv = TrophyBits.first_preview(st)
	return tr("UI_FURNACE_SUB_FMT").format({"t": _burn_short(pv).trim_prefix("+")})


## `KILL LIMIT 0:07 LEFT` + `MeterThin` – ten sam limit co `KILLS` w HUD (P-050 A).
func _kill_limit(kc: Dictionary) -> Control:
	var col := UiBits.vbox(4)
	var left: float = kc["left"]
	var cap: float = kc["cap"]
	col.add_child(_c(J4Bits.label(tr("UI_KILL_LIMIT_LINE_FMT").format({"left": TextFmt.fmt(left, "mmss")}),
		&"LabelLabel", Pal.BONE_SHADE if left > 0.0 else Pal.FLESH_DARK)))
	var bar := ProgressBar.new()
	bar.theme_type_variation = &"MeterThin"
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size = Vector2(0, 10)
	bar.max_value = 1.0
	bar.value = clampf(left / cap, 0.0, 1.0) if cap > 0.0 else 0.0
	col.add_child(bar)
	return col


# --- taca -----------------------------------------------------------------------------------------------------------

func _tray_list(st: Dictionary) -> Array:
	var t: Variant = st.get("tray", [])
	return t if t is Array else []


func _build_tray(st: Dictionary) -> void:
	UiBits.clear(_tray)
	var col := UiBits.vbox(14)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tray := _tray_list(st)
	var title := J4Bits.label(tr("UI_TRAY_TITLE_FMT").format({"n": tray.size(),
		"max": int(st.get("tray_max", DB.balance.get_value("trophies.tray_max", 0)))}), &"LabelTitle", Pal.BONE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(J4Bits.label(tr("UI_TRAY_NOTE"), &"LabelLabel", Pal.FLESH_DARK))
	col.add_child(head)
	var cards := UiBits.hbox(12)
	cards.alignment = BoxContainer.ALIGNMENT_BEGIN
	cards.mouse_filter = Control.MOUSE_FILTER_PASS
	if tray.is_empty():
		var e := UiBits.label(tr("UI_TRAY_EMPTY"), &"LabelBody", Pal.BONE_SHADE)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.custom_minimum_size = Vector2(TRAY.size.x - 40, 64)
		cards.add_child(e)
	for t: Variant in tray:
		if t is Dictionary:
			cards.add_child(_card(t))
	col.add_child(cards)
	_tray.add_child(col)


## Karta Trofeum: ikona, nazwa 24, skąd, kreska, `BURN +0:20` / `HANG +5%` (specjalne: `BURN {efekt}`); specjalne –
## ramka `blood` i `!`; wybrana – `bone`.
func _card(t: Dictionary) -> Control:
	var on := str(_sel.get("src", "")) == "tray" and str(_sel.get("id", "")) == str(t.get("id", ""))
	var special := TrophyBits.is_special(t)
	var p := J4Box.make([[Pal.INK, 3], [Pal.BONE if on else (Pal.BLOOD if special else Pal.PANEL), 3]], Pal.VOID, 0,
		Vector4(8, 10, 8, 10))
	p.custom_minimum_size = CARD
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	RoomBits.clickable(p, _select.bind({"src": "tray", "id": t.get("id", "")}))
	var col := UiBits.vbox(4)
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	var pic := UiAssets.boxed(TrophyBits.art(t), Vector2(80, 84))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	var n := _c(J4Bits.label(TrophyBits.name_of(t), &"LabelTitle", Pal.BONE))
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(CARD.x - 22, 0)
	col.add_child(n)
	var from := TrophyBits.from_of(t)
	if from != "":
		var f := _c(J4Bits.label(from, &"LabelLabel", Pal.FLESH_DARK))
		f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		f.custom_minimum_size = Vector2(CARD.x - 22, 0)
		col.add_child(f)
	var sep := ColorRect.new()
	sep.color = Pal.PANEL
	sep.custom_minimum_size = Vector2(CARD.x - 30, 2)
	sep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sep)
	for line: String in _card_lines(t):
		var l := _c(J4Bits.label(line, &"LabelLabel", Pal.BONE))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(CARD.x - 22, 0)
		col.add_child(l)
	p.add_child(col)
	if special:
		var wrap := Control.new()
		wrap.mouse_filter = Control.MOUSE_FILTER_PASS
		wrap.custom_minimum_size = CARD
		wrap.add_child(p)
		var bang := J4Box.make([[Pal.INK, 2]], Pal.BLOOD, 0, Vector4(6, 0, 6, 0))
		bang.add_child(J4Bits.label("!", &"LabelLabel", Pal.BONE))
		wrap.add_child(bang)
		bang.position = Vector2(CARD.x - 30, 6)
		return wrap
	return p


## Linie karty (Q-137 a): `BURN +piasek` i `HANG +5%`; specjalne `BURN {efekt}` (+ `HANG`, gdy może wisieć).
func _card_lines(t: Dictionary) -> Array[String]:
	var hang := "%s %s" % [tr("ACTION_TROPHY_HANG"), tr("UI_PCT_FMT").format({"pct": _each_pct(_state())})]
	var out: Array[String] = []
	if TrophyBits.is_special(t):
		out.append("%s %s" % [tr("ACTION_TROPHY_BURN"), TrophyBits.effect_of(t)])
		if TrophyBits.can_hang(t):
			out.append(hang)
		return out
	out.append("%s %s" % [tr("ACTION_TROPHY_BURN"), _burn_short(TrophyBits.preview(t))])
	out.append(hang)
	return out


## Piasek spalenia po limicie zabójstw (`burn_preview.sand_s`, ` · CAP` – P-050 A, F9); bez podglądu – z danych.
func _burn_short(pv: Dictionary) -> String:
	if TrophyBits.has_sand(pv):
		return TrophyBits.sand_text(pv)
	return "+" + TextFmt.fmt(DB.balance.get_value("trophies.burn_sand_s", 0), "mmss")


# --- BURN OR HANG? --------------------------------------------------------------------------------------------------

func _build_det(st: Dictionary) -> void:
	UiBits.clear(_det)
	var col := UiBits.vbox(10)
	var t := _selected(st)
	var w := DET.size.x - 30
	if not t.is_empty() and TrophyBits.is_special(t):
		col.add_child(J4Bits.label(TrophyBits.name_of(t), &"LabelTitle", Pal.BONE))
		var from := J4Bits.label(tr("UI_SPECIAL_FROM_FMT").format({"from": TrophyBits.from_of(t)}), &"LabelLabel",
			Pal.FLESH)
		from.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		from.custom_minimum_size = Vector2(w, 0)
		col.add_child(from)
		col.add_child(_det_row(tr("ACTION_TROPHY_BURN"), J4Bits.label(TrophyBits.effect_of(t), &"LabelLabel",
			Pal.BONE)))
		var hang: Control = J4Bits.label(tr("UI_NO"), &"LabelLabel", Pal.BONE)
		if TrophyBits.can_hang(t):
			hang = UiBits.hbox(4)
			hang.add_child(J4Bits.label(tr("UI_PCT_FMT").format({"pct": _each_pct(st)}), &"LabelLabel", Pal.BONE))
			hang.add_child(UiBits.currency_icon("blood"))
		col.add_child(_det_row(tr("ACTION_TROPHY_HANG"), hang))
		col.add_child(_det_help("UI_SPECIAL_HELP"))
	else:
		col.add_child(J4Bits.label(tr("UI_BURN_OR_HANG"), &"LabelTitle", Pal.BONE))
		var pv := TrophyBits.preview(t) if not t.is_empty() else TrophyBits.first_preview(st)
		var burn := UiBits.hbox(6)
		burn.add_child(J4Bits.label(_burn_short(pv), &"LabelLabel", Pal.BONE))
		burn.add_child(UiBits.icon(&"ui_hourglass_small", 2))
		col.add_child(_det_row(tr("ACTION_TROPHY_BURN"), burn))
		var hang := UiBits.hbox(6)
		hang.add_child(J4Bits.label(tr("UI_PCT_FMT").format({"pct": _each_pct(st)}), &"LabelLabel", Pal.BONE))
		hang.add_child(UiBits.currency_icon("blood"))
		hang.add_child(J4Bits.label(tr("UI_TILL_DEATH"), &"LabelLabel", Pal.BONE))
		col.add_child(_det_row(tr("ACTION_TROPHY_HANG"), hang))
		col.add_child(_det_row(tr("UI_SPECIAL_ROW"), J4Bits.label(tr("UI_OWN_EFFECT"), &"LabelLabel", Pal.ALARM),
			Pal.BLOOD))
		var kc := TrophyBits.kill_cap(st)
		if not kc.is_empty():
			col.add_child(J4Bits.label(tr("UI_KILL_LIMIT_LINE_FMT").format({"left": TextFmt.fmt(kc["left"], "mmss")}),
				&"LabelLabel", Pal.FLESH))
		col.add_child(_det_help("UI_BURN_HELP"))
	_det.add_child(col)


func _det_row(name: String, value: Control, accent: Color = Pal.PANEL) -> Control:
	var b := J4Box.make([[Pal.INK, 2]], Pal.VOID, 0, Vector4(12, 6, 12, 6))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := ColorRect.new()
	bar.color = accent
	bar.custom_minimum_size = Vector2(3, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var l := J4Bits.label(name, &"LabelLabel", Pal.BONE_SHADE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if value is Label:
		(value as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		(value as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.custom_minimum_size = Vector2(DET.size.x - 160, 0)
	row.add_child(value)
	b.add_child(row)
	return b


func _det_help(key: String) -> Label:
	var p := UiBits.label(tr(key), &"LabelBody", Pal.BONE)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.custom_minimum_size = Vector2(DET.size.x - 30, 0)
	return p


# --- wybór i akcje --------------------------------------------------------------------------------------------------

func _selected(st: Dictionary) -> Dictionary:
	match str(_sel.get("src", "")):
		"tray":
			for t: Variant in _tray_list(st):
				if t is Dictionary and str((t as Dictionary).get("id", "")) == str(_sel.get("id", "")):
					return t
		"hook":
			var h := _hung(st)
			var i := int(_sel.get("i", -1))
			if i >= 0 and i < h.size() and h[i] is Dictionary:
				return h[i]
	return {}


func _select(s: Dictionary) -> void:
	_sel = {} if _sel == s else s
	_key = ""
	refresh()


## Wolny hak → `trophy_hang {trophy}` (hak wybiera system: pierwszy wolny).
func _hang(_hook: int) -> void:
	var a := SurvivorBits.find(_actions(), ["trophy_hang"], {"trophy": _sel.get("id", "")})
	if not a.is_empty():
		SurvivorBits.decide(a)
	_sel = {}
	_key = ""


func _on_furnace() -> void:
	if _sel.is_empty():
		return
	var a: Dictionary
	if str(_sel.get("src", "")) == "tray":
		a = SurvivorBits.find(_actions(), ["trophy_burn"], {"trophy": _sel.get("id", "")})
	else:
		var t := _selected(_state())
		a = SurvivorBits.find(_actions(), ["trophy_unhang_burn"], {"trophy": t.get("id", "")})
	if not a.is_empty():
		SurvivorBits.decide(a)
	_sel = {}
	_key = ""


func has_popup() -> bool:
	return not _sel.is_empty()


func close_popup() -> void:
	_sel = {}
	_key = ""


# --- spalenie: `furnace_flare` i plakietka efektu -------------------------------------------------------------------

## Ręczne spalenie (`trophy_burnt {auto: false}`): raz `flare` (hit → plakietka efektu), potem stan Pieca.
## „Ogranicz ruch” – bez taśmy, od razu plakietka (stan końcowy).
func _on_trophy_burnt(p: Dictionary) -> void:
	if bool(p.get("auto", false)) or not is_visible_in_tree():
		return
	var kind := str(p.get("kind", ""))
	_flare_text = TrophyBits.effect_of({"kind": kind}, p) if bool(p.get("special", false)) else _burn_short(p)
	_furnace_anim.stop()
	if Settings.reduce_motion or not _furnace_anim.play(&"furnace_flare", &"flare"):
		_float_effect(_flare_text)
		return
	UiAssets.apply_filter(_furnace, &"furnace_flare")
	_flaring = true
	_flare_hit = false


func _on_flare_finished() -> void:
	if not _flaring:
		return
	_flaring = false
	if not _flare_hit:
		_float_effect(_flare_text)
	_key = ""
	refresh()


func _float_effect(text: String) -> void:
	if text == "":
		return
	var p := UiBits.panel(&"PanelPull")
	p.add_child(UiBits.label(text, &"LabelDark"))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(p)
	p.reset_size()
	p.position = Vector2(roundf(FURNACE.get_center().x - p.size.x * 0.5), _furnace.position.y + 10)
	_floats.append({"node": p, "t": FLOAT_S, "y": p.position.y})


func _tick_floats(delta: float) -> void:
	for f in _floats.duplicate():
		f["t"] = float(f["t"]) - delta
		var n := f["node"] as Control
		if float(f["t"]) <= 0.0:
			n.queue_free()
			_floats.erase(f)
		elif not Settings.reduce_motion:
			n.position.y = float(f["y"]) - floorf((FLOAT_S - float(f["t"])) * FLOAT_PX_S / 3.0) * 3.0
