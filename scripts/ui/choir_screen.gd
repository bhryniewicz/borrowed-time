# Chór – THE CHOIR v3 (pakiet E3, D178; wzorzec `Screens/reframed/room-choir`, `Screens/full/choir`; spec
# docs/grafika/ekrany/choir.md). Czas PŁYNIE (`open_room {room: choir}` bez pauzy). Rama RoomFrameV3; z lewej
# ilustracja `scene_choir` z podpisem Organisty, z prawej: loża (`choir_loft`) z miejscami – śpiewający (ofiara z
# opaską, klik → ClassChoice `choir_recruit`), wolne (ramka przerywana; z wybranym gościem Progu klik →
# `survivor_choir`), plakietki `MEDIUM · SINGING` z paskiem do wypłaty, `+1 PLACE · 50` (`choir_buy_seat`)
# i `2 / 3 VOICES`; rząd kafli: drzwi, miejsce Szczególnego (efekt z choir_specials.json), dalsze miejsca
# `LOCKED`; Próg (2 karty, wybór → wolne miejsce) i panel `THE CHOIR SINGS`. Dane: `run.choir`, `run.survivors`
# (SurvivorBits). Nic nie liczy.
class_name ChoirScreen
extends Control

signal close_requested

const LOFT := Rect2(648, 148, 1240, 344)
const SEAT_X0 := 840
const SEAT_STEP := 210
const SEAT_FEET_Y := 334  # stopy śpiewających (ekran)
const PLAQUE := Vector2(196, 88)
const PLAQUE_Y := 360
const MAX_LOFT := 5
const TILES_Y := 514
const TILES_H := 196
const THR := Rect2(648, 730, 726, 238)
const SINGS := Rect2(1394, 730, 494, 238)
const CARD_W := 340.0

var _frame: RoomFrameV3
var _ui: Control
var _sub: Label
var _loft: Control
var _tiles: Control
var _thr: J4Box
var _sings: J4Box
var _choice: ClassChoice = null
var _sel := -1  # id gościa Progu wybranego do wolnego miejsca (stan UI)
var _key := ""
var _thr_key := ""
var _clock := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = RoomBits.FIELD
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame = RoomFrameV3.new()
	_frame.title_key = "UI_THE_CHOIR"
	_frame.crumb_key = "UI_NAV_CHOIR"
	_frame.hint_key = "UI_BR_HINT_CHOIR"
	_frame.say_key = "UI_DEMON_SAY_CHOIR"
	_frame.back_pressed.connect(_back_to_cellar)
	_frame.crumb_pressed.connect(func() -> void: close_requested.emit())
	add_child(_frame)
	_ui = _frame.content
	_ui.add_child(RoomFrameV3.illustration(&"scene_choir", "UI_BR_CHOIR_WHO", "UI_BR_CHOIR_CAP"))
	_sub = UiBits.label("", &"LabelLabel")
	_ui.add_child(RoomFrameV3.head(tr("UI_THE_CHOIR"), _sub))
	var lb := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID, 0, Vector4.ZERO)
	lb.position = LOFT.position
	lb.size = LOFT.size
	lb.clip_contents = true
	var art := UiAssets.boxed(&"choir_loft", LOFT.size - Vector2(10, 10))
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.position = Vector2(5, 5)
	lb.add_child(art)
	_ui.add_child(lb)
	_loft = Control.new()
	_loft.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_loft)
	TutorialHint.tag(_loft, "choir")  # samouczek modalny (D240)
	TutorialHint.tag(_loft, "choir_singers")
	_tiles = Control.new()
	_tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_tiles)
	TutorialHint.tag(_tiles, "choir_tiles")  # samouczek modalny (D240)
	_thr = RoomFrameV3.section(THR)
	_ui.add_child(_thr)
	TutorialHint.tag(_thr, "choir_threshold")  # samouczek modalny (D240)
	_sings = RoomFrameV3.section(SINGS, Pal.GRACE_DARK)
	_ui.add_child(_sings)
	TutorialHint.tag(_sings, "choir_souls")  # samouczek modalny (D240)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_key = ""
		_thr_key = ""


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= 0.25:  # odczyt co 1/4 s (jak HUD): dochód, liczniki, Próg
		_clock = 0.0
		refresh()


## `BACK TO THE CELLAR`: zamknięcie Chóru i mapy Zaplecza pod nim (dwa `close_screen`).
func _back_to_cellar() -> void:
	close_requested.emit()
	if Run.screens.has(&"backroom"):
		GameAPI.decide({"id": "close_screen"})


func refresh() -> void:
	var ch := SurvivorBits.choir()
	var acts := SurvivorBits.actions()
	var every := int(float(ch.get("every_s", 0.0)))
	_sub.text = tr("UI_CHOIR_SUB_FMT").format({"n": TextFmt.fmt(ch.get("income_per_member", 0.0), "num"),
		"s": every})
	var buy := SurvivorBits.find(acts, ["choir_buy_seat"])
	var ids: Array = (ch.get("members", []) as Array).map(func(m: Variant) -> String:
		var d: Dictionary = m if m is Dictionary else {}
		return "%s:%s" % [d.get("id", -1), d.get("income", 0)])
	var key := "%s|%d|%d|%d|%s|%s|%s|%s|%s" % [ids, int(ch.get("seats", 0)), int(ch.get("seats_max", 0)),
		int(ch.get("special_seats", 0)), JSON.stringify(ch.get("special_member", {})), JSON.stringify(buy), _sel,
		Settings.blood_mode, TranslationServer.get_locale()]
	if key != _key:
		_key = key
		_build_loft(ch, buy)
		_build_tiles(ch)
	_tick_bars(ch)
	_build_threshold()
	_build_sings(ch, every)


# --- loża -----------------------------------------------------------------------------------------------------------

func _build_loft(ch: Dictionary, buy: Dictionary) -> void:
	UiBits.clear(_loft)
	var seats := mini(int(ch.get("seats", ch.get("choir_slots", 0))), MAX_LOFT)
	var members: Array = ch.get("members", [])
	for i in seats:
		var cx := SEAT_X0 + i * SEAT_STEP
		if i < members.size() and members[i] is Dictionary:
			var m: Dictionary = members[i]
			var v := SurvivorBits.victim_view(m, 4)
			v.position = Vector2(cx - v.size.x * 0.5, SEAT_FEET_Y - v.size.y)
			v.tooltip_text = tr("UI_CHOIR_RECRUIT_TIP")
			RoomBits.clickable(v, _open_choice.bind(int(m.get("id", -1)), v))
			_loft.add_child(v)
			_plaque(cx, SurvivorBits.kind_text(m), tr("UI_BR_SINGING"), true, i)
		else:
			var slot := _DashedSlot.new()
			slot.position = Vector2(cx - 40, SEAT_FEET_Y - 124)
			slot.size = Vector2(80, 124)
			if _sel >= 0:
				RoomBits.clickable(slot, _seat_selected)
			_loft.add_child(slot)
			_plaque(cx, tr("UI_EMPTY"), tr("UI_BR_FREE_SEAT"), false, -1)
	var count := UiBits.hbox(8)
	count.add_child(UiBits.currency_icon("souls"))
	count.add_child(J4Bits.label(tr("UI_VOICES_FMT").format({"n": int(ch.get("count", 0)), "max": seats}),
		&"LabelTitle", Pal.BONE))
	var cb := J4Box.make([[Pal.INK, 3]], Pal.VOID_2, 0, Vector4(14, 6, 14, 6))
	cb.add_child(count)
	_loft.add_child(cb)
	cb.reset_size()
	cb.position = Vector2(LOFT.end.x - 24 - cb.get_combined_minimum_size().x, LOFT.position.y + 26)
	if not buy.is_empty() and str(buy.get("why_disabled", "")) != "max_seats":
		var b := _buy_button(buy)
		b.position = Vector2(LOFT.end.x - 300, PLAQUE_Y + 4)
		b.resized.connect(func() -> void: b.position.x = LOFT.end.x - 24 - b.size.x)
		_loft.add_child(b)


## Plakietka miejsca: nazwa / `SINGING` + pasek do wypłaty (zajęte, pierścień `grace-dark`), `EMPTY · FREE SEAT`.
func _plaque(cx: float, title: String, line: String, singing: bool, idx: int) -> void:
	var p := J4Box.make([[Pal.INK, 3], [Pal.GRACE_DARK if singing else Pal.PANEL, 2]], Pal.VOID_2, 0,
		Vector4(8, 6, 8, 6))
	p.custom_minimum_size = PLAQUE
	var col := UiBits.vbox(4)
	for t: String in [title, line]:
		var l := J4Bits.label(t, &"LabelLabel", Pal.BONE if singing else Pal.FLESH_DARK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	if singing:
		var bar := ProgressBar.new()
		bar.name = &"Bar%d" % idx
		bar.theme_type_variation = &"MeterGrace"
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.custom_minimum_size = Vector2(PLAQUE.x - 28, 12)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(bar)
	p.add_child(col)
	p.position = Vector2(roundf(cx - PLAQUE.x * 0.5), PLAQUE_Y)
	_loft.add_child(p)


## Paski śpiewających: postęp do następnej wypłaty Chóru (`next_payment_s` / `every_s` ze snapshotu).
func _tick_bars(ch: Dictionary) -> void:
	var every := float(ch.get("every_s", 0.0))
	var left := float(ch.get("next_payment_s", ch.get("next_s", 0.0)))
	var v := clampf(1.0 - left / every, 0.0, 1.0) if every > 0.0 else 0.0
	for b: Node in _loft.find_children("Bar*", "ProgressBar", true, false):
		(b as ProgressBar).value = v


## `+1 PLACE · 50` (ikona Dusz): `choir_buy_seat`; brak Dusz → cena `alarm` i przycisk wyłączony.
func _buy_button(a: Dictionary) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"Button"
	b.focus_mode = Control.FOCUS_NONE
	var ok := bool(a.get("enabled", false))
	b.disabled = not ok
	var row := UiBits.hbox(10)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(UiBits.label(tr("UI_PLUS_PLACE").trim_suffix(" ·"), &"LabelTitle", null if ok else Pal.FLESH_DARK))
	var poor := not ok and str(a.get("why_disabled", "")) == "no_souls"
	row.add_child(RoomBits.price_row("souls", int((a.get("cost", {}) as Dictionary).get("souls", 0)), &"LabelTitle",
		poor))
	b.add_child(row)
	var fit := func() -> void: b.custom_minimum_size = row.get_combined_minimum_size() + Vector2(32, 20)
	row.minimum_size_changed.connect(fit)
	fit.call()
	if not ok:
		b.tooltip_text = SurvivorBits.why(a)
	b.pressed.connect(func() -> void: SurvivorBits.decide(a))
	return b


# --- kafle: drzwi, Szczególny, zamknięte miejsca ------------------------------------------------------------------

func _build_tiles(ch: Dictionary) -> void:
	UiBits.clear(_tiles)
	var x := 648.0
	var door := _tile(Rect2(x, TILES_Y, 168, TILES_H))
	var dcol := UiBits.vbox(8)
	dcol.alignment = BoxContainer.ALIGNMENT_END
	var dpic := UiAssets.boxed(&"map_door", Vector2(80, 120))
	dpic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dcol.add_child(dpic)
	dcol.add_child(_center(J4Bits.label(tr("UI_BR_DOOR"), &"LabelLabel", Pal.BONE)))
	door.add_child(dcol)
	RoomBits.clickable(door, func() -> void: close_requested.emit())
	x += 168 + 14
	var spn := int(ch.get("special_seats", 0))
	if spn > 0:
		_special_tile(Rect2(x, TILES_Y, 394, TILES_H), ch, spn)
		x += 394 + 14
	var locked := clampi(int(ch.get("seats_max", 0)) - int(ch.get("seats", 0)), 0, 3)
	var w := (LOFT.end.x - x - 14.0 * maxf(0.0, locked - 1)) / maxf(1.0, locked)
	for i in locked:
		var t := _tile(Rect2(x, TILES_Y, w, TILES_H))
		var col := UiBits.vbox(10)
		col.alignment = BoxContainer.ALIGNMENT_END
		var lk := UiAssets.boxed(&"icon_lock_closed", Vector2(40, 46))
		lk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(lk)
		col.add_child(_center(J4Bits.label(tr("UI_LOCKED"), &"LabelLabel", Pal.FLESH_DARK)))
		t.add_child(col)
		x += w + 14


func _tile(r: Rect2, accent: Color = Pal.PANEL) -> J4Box:
	var t := J4Box.make([[Pal.INK, 3], [accent, 2]], Pal.VOID_2, 0, Vector4(12, 12, 12, 12))
	t.position = r.position
	t.size = r.size
	t.custom_minimum_size = r.size
	_tiles.add_child(t)
	return t


## Miejsce Szczególnego: postać, `SPECIAL 1 / 1`, kto, efekt (choir_specials.json); puste – `SPECIAL 0 / 1 · EMPTY`.
func _special_tile(r: Rect2, ch: Dictionary, seats: int) -> void:
	var spm: Variant = ch.get("special_member", {})
	var sm: Dictionary = spm if spm is Dictionary else {}
	var t := _tile(r, Pal.BLOOD if not sm.is_empty() else Pal.PANEL)
	var row := UiBits.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	if not sm.is_empty():
		var v := SurvivorBits.victim_view(sm)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(v)
	var col := UiBits.vbox(4)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(J4Bits.label(tr("UI_SPECIAL_SEAT_FMT").format({"n": 0 if sm.is_empty() else 1, "max": seats}),
		&"LabelTitle", Pal.BONE))
	col.add_child(J4Bits.label(tr("UI_EMPTY") if sm.is_empty() else SurvivorBits.kind_text(sm), &"LabelLabel",
		Pal.FLESH))
	var sp := str(sm.get("special", ""))
	if sp != "":
		var entry := DB.choir_special(StringName(sp))
		if not entry.is_empty():
			var d := J4Bits.label(TextFmt.text(entry), &"LabelLabel", Pal.BONE_SHADE)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.custom_minimum_size = Vector2(r.size.x - 150, 0)
			col.add_child(d)
	row.add_child(col)
	t.add_child(row)


func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


# --- Próg -----------------------------------------------------------------------------------------------------------

## Próg: 2 karty; klik → wybór (stan UI), potem klik wolnego miejsca = `survivor_choir`.
func _build_threshold() -> void:
	var list := RoomFrameV3.threshold_sorted()
	if _sel >= 0 and list.filter(func(s: Variant) -> bool: return int((s as Dictionary).get("id", -1)) == _sel) \
			.is_empty():
		_sel = -1
		_key = ""
	var k := "%s|%d|%s" % [JSON.stringify(list), _sel, TranslationServer.get_locale()]
	if k == _thr_key:
		return
	_thr_key = k
	UiBits.clear(_thr)
	var col := UiBits.vbox(12)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := J4Bits.label(tr("UI_THRESHOLD"), &"LabelTitle", Pal.BONE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(J4Bits.label(tr("UI_WAITING_FMT").format({"n": list.size()}), &"LabelLabel", Pal.FLESH_DARK))
	col.add_child(head)
	var cards := UiBits.hbox(14)
	cards.alignment = BoxContainer.ALIGNMENT_BEGIN
	cards.custom_minimum_size = Vector2(0, 132)
	if list.is_empty():
		cards.add_child(UiBits.label(tr("UI_THRESHOLD_EMPTY"), &"LabelBody", Pal.FLESH_DARK))
	for i in mini(list.size(), 2):
		var s: Dictionary = list[i]
		var sid := int(s.get("id", -1))
		var c := RoomFrameV3.threshold_card(s, sid == _sel, CARD_W)
		RoomBits.clickable(c, func() -> void:
			_sel = -1 if _sel == sid else sid
			_key = ""
			refresh())
		cards.add_child(c)
	col.add_child(cards)
	var note := UiBits.hbox(10)
	note.alignment = BoxContainer.ALIGNMENT_BEGIN
	note.add_child(J4Bits.waiting_dot())
	note.add_child(J4Bits.label(tr("UI_BR_RARE_NOTE"), &"LabelLabel", Pal.BONE_SHADE))
	col.add_child(note)
	_thr.add_child(col)


func _seat_selected() -> void:
	var a := SurvivorBits.survivor_action(SurvivorBits.actions(), _sel, "choir")
	if bool(a.get("enabled", false)):
		SurvivorBits.decide(a)
	_sel = -1
	_key = ""
	_thr_key = ""


# --- THE CHOIR SINGS ------------------------------------------------------------------------------------------------

func _build_sings(ch: Dictionary, every: int) -> void:
	UiBits.clear(_sings)
	var col := UiBits.vbox(10)
	col.add_child(J4Bits.label(tr("UI_CHOIR_SINGS"), &"LabelTitle", Pal.BONE))
	var seats := int(ch.get("seats", ch.get("choir_slots", 0)))
	var n := int(ch.get("count", ch.get("choir_count", 0)))
	col.add_child(_row(tr("UI_BR_VOICES"), J4Bits.label("%d / %d" % [n, seats], &"LabelLabel", Pal.BONE)))
	col.add_child(RoomFrameV3.segments(n, maxi(1, seats), SINGS.size.x - 40))
	var inc := UiBits.hbox(6)
	inc.add_child(J4Bits.label(tr("HUD_CHOIR_FMT").format({"n": int(ch.get("income", 0)), "s": every}),
		&"LabelLabel", Pal.BONE))
	inc.add_child(UiBits.currency_icon("souls"))
	col.add_child(_row(tr("UI_BR_SOULS"), inc))
	var choices: Dictionary = (SurvivorBits.state().get("survivors", {}) as Dictionary).get("choices", {})
	col.add_child(_row(tr("UI_BR_HELPERS_RECRUITED"), J4Bits.label(str(int(choices.get("recruit", 0))),
		&"LabelLabel", Pal.BONE)))
	var help := UiBits.label(tr("UI_BR_CHOIR_HELP"), &"LabelBody", Pal.BONE_SHADE)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size = Vector2(SINGS.size.x - 40, 0)
	col.add_child(help)
	_sings.add_child(col)


func _row(name: String, value: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := J4Bits.label(name, &"LabelLabel", Pal.BONE_SHADE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	r.add_child(value)
	return r


# --- okno klasy (rekrutacja śpiewającego) ---------------------------------------------------------------------------

func _open_choice(member_id: int, anchor: Control) -> void:
	_close_choice()
	var acts := SurvivorBits.actions()
	var opts := {}
	for cls: StringName in SurvivorBits.CLASSES:
		opts[cls] = SurvivorBits.find(acts, ["choir_recruit"], {"member": member_id, "class": String(cls)})
	_choice = ClassChoice.new()
	_choice.setup(opts)
	_choice.picked.connect(func(a: Dictionary) -> void:
		SurvivorBits.decide(a)
		_close_choice())
	_choice.cancelled.connect(_close_choice)
	_ui.add_child(_choice)
	_choice.reset_size()
	var p := anchor.position + Vector2(anchor.size.x + 12, 0)
	_choice.position = Vector2(clampf(p.x, 0, 1900 - _choice.size.x), clampf(p.y, 90, 970 - _choice.size.y)).round()


func _close_choice() -> void:
	if _choice != null:
		_choice.queue_free()
		_choice = null


## Okno wyboru klasy otwarte albo wybrany gość (Esc najpierw je zamyka – Piwnica).
func has_popup() -> bool:
	return _choice != null or _sel >= 0


func close_popup() -> void:
	_close_choice()
	_sel = -1
	_key = ""
	_thr_key = ""


## Wolne miejsce w loży: ramka przerywana `bone-shade` (krok 8 px) – kształt zamiast koloru.
class _DashedSlot:
	extends Control

	func _draw() -> void:
		for x in range(0, int(size.x), 12):
			draw_rect(Rect2(x, 0, 6, 3), Pal.BONE_SHADE)
			draw_rect(Rect2(x, size.y - 3, 6, 3), Pal.BONE_SHADE)
		for y in range(0, int(size.y), 12):
			draw_rect(Rect2(0, y, 3, 6), Pal.BONE_SHADE)
			draw_rect(Rect2(size.x - 3, y, 3, 6), Pal.BONE_SHADE)
