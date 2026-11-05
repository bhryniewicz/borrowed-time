# Alembik – THE ALEMBIC (M6 §2, §8; makieta ScreenAlembic v3, system designu – D56; spec
# docs/grafika/ekrany/alembic.md). Nakładka na pole gry 1416×960, czas PŁYNIE. Tło `bg_alembic` ×3, nagłówek
# `THE ALEMBIC · SOULS ONLY · A SURVIVOR BECOMES A CRYSTAL · ABOUT 3:00` (`PanelTagGrace`), kotły 48×48 ×5 wg
# `run.alembic.cauldrons[]`: `working` (kto w środku, pasek `MeterThin`, `1:30 LEFT`), `empty` (`EMPTY KETTLE · DROP A
# SURVIVOR IN`), `ready` (wynik unosi się nad kotłem ×4 – kryształ albo Dusze, `COLLECT` → `alembic_collect`),
# następny do kupienia (`alembic_locked` + `KETTLE 2 · 150` → `alembic_buy_cauldron`), dalsze `LOCKED`. Panel
# `WHAT COMES OUT` (tabela szans z `run.alembic.tables` – liczby z danych, F9), `YOUR CRYSTALS` (zapas
# `run.crystals`), Próg (ThresholdPanel), pasek przejść. Taśma pracy kotła – Animator (`alembic_work_anim`);
# „Ogranicz ruch” → sprite statyczny / klatka 0. Nic nie liczy.
class_name AlembicScreen
extends Control

signal close_requested

const SCALE := 5
const FRAME_PX := Vector2i(48, 48)
const KETTLE := Vector2(240, 240)
const KETTLE_X := 80
const KETTLE_STEP := 300
const KETTLE_Y := 290
const PLAQUE_GAP := 8
const RESULT_SCALE := 4
const RESULT_Y := 4  # wynik unosi się nad kopułą kotła (px od góry kadru kotła)
const RESULT_X := 30  # w lewo od środka – nad kopułą, nie nad odbieralnikiem
const TABLE_AT := Vector2(1020, 160)
const CRYSTALS_AT := Vector2(1020, 650)
const SIDE_W := 370
const THRESHOLD_AT := Vector2(40, 650)
const THRESHOLD_W := 950.0
const CRYSTALS: Array[String] = ["quartz", "garnet", "onyx", "opal"]
const KINDS: Array[String] = ["common", "special", "innocent"]
const NAV := [
	[&"backroom", "UI_NAV_BACKROOM"], [&"choir", "UI_NAV_CHOIR"], [&"alembic", "UI_NAV_ALEMBIC"],
	[&"hooks", "UI_NAV_HOOKS"], [&"chapel", "UI_NAV_CHAPEL"],
]

var _wall_sub: Label
var _kettles: Control
var _table: VBoxContainer
var _stock: VBoxContainer
var _threshold: ThresholdPanel
var _badge: PanelContainer
var _key := ""
var _clock := 0.0
var _bars: Dictionary = {}  # indeks kotła → [ProgressBar, Label LEFT]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = RoomBits.FIELD
	clip_contents = false  # M7: portret demona wystaje na ramę (RoomDemon, W2)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(RoomBits.backdrop(&"bg_alembic"))
	var w := UiBits.panel(&"PanelTagGrace")
	var wr := UiBits.hbox(14)
	wr.alignment = BoxContainer.ALIGNMENT_BEGIN
	wr.add_child(UiBits.label(tr("UI_THE_ALEMBIC"), &"LabelTitle"))
	_wall_sub = UiBits.label("", &"LabelMuted")
	_wall_sub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	wr.add_child(_wall_sub)
	w.add_child(wr)
	w.position = Vector2(40, 156)
	add_child(w)
	_kettles = Control.new()
	_kettles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_kettles)
	_table = _side(TABLE_AT)
	_stock = _side(CRYSTALS_AT)
	_threshold = ThresholdPanel.new()
	_threshold.sub_key = "UI_THRESHOLD_SUB_ALEMBIC"
	_threshold.width = THRESHOLD_W
	_threshold.max_cards = 2  # panel YOUR CRYSTALS po prawej (x 1020)
	_threshold.position = THRESHOLD_AT
	add_child(_threshold)
	_badge = RoomBits.badge_run()
	add_child(RoomDemon.new("UI_DEMON_SAY_ALEMBIC"))  # Q-132 a: demon ze stałym miejscem (W2)
	add_child(_badge)
	M6Nav.build(self, &"alembic", NAV, func() -> void: close_requested.emit())
	refresh()


func _side(at: Vector2) -> VBoxContainer:
	var p := UiBits.panel(&"PanelContainer")
	p.position = at
	p.custom_minimum_size = Vector2(SIDE_W, 0)
	var col := UiBits.vbox(8)
	p.add_child(col)
	add_child(p)
	return col


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_key = ""


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= 0.25:
		_clock = 0.0
		refresh()


func refresh() -> void:
	RoomBits.set_badge_run(_badge)
	var al := SurvivorBits.alembic()
	var acts := SurvivorBits.actions()
	_wall_sub.text = tr("UI_ALEMBIC_SUB_FMT").format({"t": RoomBits.mmss(float(al.get("time_s", 0.0)))})
	_threshold.refresh()
	var buy := SurvivorBits.find(acts, ["alembic_buy_cauldron"])
	var collects: Array = []
	for a: Dictionary in acts:
		if a.get("id") == &"alembic_collect":
			collects.append(a)
	var stock: Dictionary = SurvivorBits.state().get("crystals", {})
	# klucz bez liczników czasu (`left_s`, `progress`) – taśma kotła nie startuje od nowa co 1/4 s; pasek i `LEFT`
	# odświeża _tick_bars()
	var shape: Array = []
	for c: Variant in al.get("cauldrons", []):
		if c is Dictionary:
			var cd := c as Dictionary
			var sv: Variant = cd.get("survivor", {})
			shape.append([cd.get("state", ""), cd.get("result", ""),
				(sv as Dictionary).get("id", -1) if sv is Dictionary else -1])
	var key := "%s|%s|%s|%s|%s|%s|%s|%s" % [shape, al.get("max", 0), JSON.stringify(al.get("tables", {})),
		JSON.stringify(buy), JSON.stringify(collects), JSON.stringify(stock), Settings.blood_mode,
		TranslationServer.get_locale()]
	if key == _key:
		_tick_bars(al)
		return
	_key = key
	_build_kettles(al, buy, acts)
	_build_table(al.get("tables", {}))
	_build_stock(stock)


## Pasek i `1:30 LEFT` pracujących kotłów bez przebudowy.
func _tick_bars(al: Dictionary) -> void:
	var list: Array = al.get("cauldrons", [])
	for i: int in _bars:
		if i < list.size() and list[i] is Dictionary:
			var c := list[i] as Dictionary
			(_bars[i][0] as ProgressBar).value = clampf(float(c.get("progress", 0.0)), 0.0, 1.0)
			(_bars[i][1] as Label).text = tr("UI_LEFT_FMT").format({"t": RoomBits.mmss(float(c.get("left_s", 0.0)))})


func _build_kettles(al: Dictionary, buy: Dictionary, acts: Array) -> void:
	UiBits.clear(_kettles)
	_bars.clear()
	var list: Array = al.get("cauldrons", [])
	var total := int(al.get("max", list.size() + (0 if buy.is_empty() else 1)))
	for i in total:
		var pos := Vector2(KETTLE_X + i * KETTLE_STEP, KETTLE_Y)
		if i < list.size():
			_kettle(pos, i, list[i], acts)
		elif i == list.size() and not buy.is_empty():
			_locked(pos, _buy_button(buy, i + 1))
		else:
			_locked(pos, _plaque_col([UiBits.label(tr("UI_LOCKED"), &"LabelLabel", Pal.FLESH_DARK)]))


func _kettle(pos: Vector2, idx: int, c: Dictionary, acts: Array) -> void:
	var st := str(c.get("state", "idle"))
	var art := TextureRect.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.position = pos
	var anim := UiAnim.new()
	anim.target = art
	art.add_child(anim)
	# Q-123: taśmy Animatora – praca `alembic_work_anim` (4 fps), gotowy `alembic_ready` (2 fps); krew ograniczona →
	# `_reduced` (UiAssets.blood_variant); „Ogranicz ruch” → klatka 0 (UiAnim). Brak taśmy → sprite statyczny.
	if st == "working":
		if not UiAssets.show_art(art, anim, UiAssets.blood_variant(&"alembic_work_anim"), SCALE, FRAME_PX):
			UiAssets.set_sprite(art, &"alembic_work", SCALE)
	elif st == "ready":
		if not UiAssets.show_art(art, anim, UiAssets.blood_variant(&"alembic_ready"), SCALE, FRAME_PX):
			UiAssets.set_sprite(art, &"alembic_idle", SCALE)
	else:
		UiAssets.set_sprite(art, &"alembic_idle", SCALE)
	_kettles.add_child(art)
	var surv: Dictionary = c.get("survivor", {}) if c.get("survivor") is Dictionary else {}
	var rows: Array[Control] = []
	match st:
		"working":
			rows.append(UiBits.label(_who(surv), &"LabelLabel"))
			var bar := ProgressBar.new()
			bar.theme_type_variation = &"MeterThin"
			bar.show_percentage = false
			bar.max_value = 1.0
			bar.value = clampf(float(c.get("progress", 0.0)), 0.0, 1.0)
			bar.custom_minimum_size = Vector2(180, 12)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rows.append(bar)
			var left := UiBits.label(tr("UI_LEFT_FMT").format({"t": RoomBits.mmss(float(c.get("left_s", 0.0)))}),
				&"LabelLabel", Pal.BONE_SHADE)
			rows.append(left)
			_bars[idx] = [bar, left]
		"ready":
			var res := str(c.get("result", ""))
			var icon := _result_icon(res)
			icon.position = pos + Vector2(roundf((KETTLE.x - icon.size.x) * 0.5) - RESULT_X, RESULT_Y)
			_kettles.add_child(icon)
			rows.append(UiBits.label("%s · %s" % [tr("UI_READY"), _result_text(c)], &"LabelLabel"))
			var col := SurvivorBits.find(acts, ["alembic_collect"], {"cauldron": idx})
			var b := RoomBits.small_button(tr("UI_COLLECT"), true)
			b.disabled = not bool(col.get("enabled", false))
			b.pressed.connect(func() -> void: SurvivorBits.decide(col))
			rows.append(b)
		_:
			rows.append(UiBits.label(tr("UI_EMPTY_KETTLE"), &"LabelLabel", Pal.BONE_SHADE))
			rows.append(UiBits.label(tr("UI_DROP_SURVIVOR"), &"LabelLabel", Pal.FLESH_DARK))
	_place_plaque(pos, _plaque_col(rows))


func _locked(pos: Vector2, plaque: Control) -> void:
	var art := UiAssets.sprite(&"alembic_locked", SCALE)
	art.position = pos
	_kettles.add_child(art)
	_place_plaque(pos, plaque)


func _place_plaque(pos: Vector2, p: Control) -> void:
	_kettles.add_child(p)
	p.reset_size()
	p.position = Vector2(roundf(pos.x + (KETTLE.x - p.size.x) * 0.5), pos.y + KETTLE.y + PLAQUE_GAP)


func _plaque_col(rows: Array) -> PanelContainer:
	var p := UiBits.panel(&"PanelMapLabel")
	var col := UiBits.vbox(4)
	for r: Control in rows:
		r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if r is Label:
			(r as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(r)
	p.add_child(col)
	return p


## `KETTLE 2 · 150` (ikona Dusz) – akcja `alembic_buy_cauldron`; brak Dusz → cena `alarm`, przycisk void-2.
func _buy_button(a: Dictionary, n: int) -> Control:
	var b := Button.new()
	b.theme_type_variation = &"ButtonSecondary"
	b.focus_mode = Control.FOCUS_NONE
	var ok := bool(a.get("enabled", false))
	b.disabled = not ok
	var row := UiBits.hbox(6)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(UiBits.label(tr("UI_KETTLE_FMT").format({"n": n}), &"LabelLabel", null if ok else Pal.FLESH_DARK))
	var poor := not ok and str(a.get("why_disabled", "")) == "no_souls"
	row.add_child(RoomBits.price_row("souls", int((a.get("cost", {}) as Dictionary).get("souls", 0)), &"LabelLabel",
		poor))
	b.add_child(row)
	var fit := func() -> void: b.custom_minimum_size = row.get_combined_minimum_size() + Vector2(24, 16)
	row.minimum_size_changed.connect(fit)
	fit.call()
	if not ok:
		b.tooltip_text = SurvivorBits.why(a)
	b.pressed.connect(func() -> void: SurvivorBits.decide(a))
	return b


func _who(s: Dictionary) -> String:
	if s.is_empty():
		return ""
	var who := SurvivorBits.kind_text(s)
	var kind := tr("UI_KIND_%s" % str(s.get("kind", "common")).to_upper())
	return who if who == kind else "%s · %s" % [who, kind]


func _result_icon(res: String) -> TextureRect:
	if res in CRYSTALS:
		return UiBits.icon(StringName("icon_crystal_%s" % res), RESULT_SCALE)
	return UiBits.icon(&"icon_soul", RESULT_SCALE)


func _result_text(c: Dictionary) -> String:
	return SurvivorBits.result_text(str(c.get("result", "")))


## WHAT COMES OUT: rodzaj → pozycje tabeli (ikona + %), kolejność z danych.
func _build_table(table: Dictionary) -> void:
	UiBits.clear(_table)
	_table.add_child(UiBits.label(tr("UI_WHAT_COMES_OUT"), &"LabelTitle"))
	_table.add_child(UiBits.label(tr("UI_WHO_DECIDES"), &"LabelLabel", Pal.BONE_SHADE))
	for kind: String in KINDS:
		if not table.has(kind):
			continue
		var box := UiBits.panel(&"PanelInset")
		var col := UiBits.vbox(6)
		col.add_child(UiBits.label(tr("UI_KIND_%s" % kind.to_upper()), &"LabelLabel"))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override(&"h_separation", 14)
		flow.add_theme_constant_override(&"v_separation", 6)
		flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t: Dictionary = table[kind]
		for res: String in t:
			if roundi(float(t[res])) <= 0:
				continue  # Q-126: wagi 0 pomijane
			var cell := UiBits.hbox(4)
			var ic := StringName("icon_crystal_%s" % res) if res in CRYSTALS else &"icon_soul"
			cell.add_child(UiBits.icon(ic, 2))
			cell.add_child(UiBits.label("%d%%" % roundi(float(t[res]))))
			cell.tooltip_text = tr("ALEMBIC_TABLE_ROW_FMT").format({"result": SurvivorBits.result_text(res),
				"pct": roundi(float(t[res]))})
			cell.mouse_filter = Control.MOUSE_FILTER_PASS
			flow.add_child(cell)
		col.add_child(flow)
		box.add_child(col)
		_table.add_child(box)
	var note := UiBits.label(tr("UI_ALEMBIC_NOTE"), &"LabelBody")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD
	note.custom_minimum_size = Vector2(SIDE_W - 32, 0)
	_table.add_child(note)


func _build_stock(stock: Dictionary) -> void:
	UiBits.clear(_stock)
	_stock.add_child(UiBits.label(tr("UI_YOUR_CRYSTALS"), &"LabelTitle"))
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	for c: String in CRYSTALS:
		var cell := UiBits.hbox(4)
		cell.add_child(UiBits.icon(StringName("icon_crystal_%s" % c), 3))
		cell.add_child(UiBits.label(str(int(stock.get(c, 0))), &"LabelTitle"))
		row.add_child(cell)
	_stock.add_child(row)
	var note := UiBits.label(tr("UI_ALEMBIC_CRYSTALS_NOTE"), &"LabelBody")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD
	note.custom_minimum_size = Vector2(SIDE_W - 32, 0)
	_stock.add_child(note)


func has_popup() -> bool:
	return _threshold.has_choice()


func close_popup() -> void:
	_threshold._close_choice()
