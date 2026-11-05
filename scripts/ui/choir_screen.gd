# Chór – THE CHOIR (M6 §2, §8; makieta ScreenChoir v3, system designu – D56; spec docs/grafika/ekrany/choir.md).
# Nakładka na pole gry 1416×960, czas PŁYNIE (`open_room {room: choir}` bez pauzy). Tło `bg_choir` ×3, nagłówek
# `THE CHOIR · SOULS ONLY · EACH SURVIVOR +5 SOULS / 20S` (`PanelTagGrace`), 7 miejsc w dwóch rzędach – nisze
# `bay_*` 44×60 ×3: zajęte (śpiewający = ofiara z opaską ×3 za kratą), wolne `EMPTY`, następne do
# kupienia `+1 PLACE · 50` (akcja `choir_buy_seat`, cena z `cost.souls`), dalsze `LOCKED` (`bay_locked_back`);
# miejsce Szczególnego osobno (`bay_special_*`, `SPECIAL 0/1 · EMPTY` – efekty M7). Klik śpiewającego →
# ClassChoice (`choir_recruit {member, class}`, cena 0:15 / FREE). Panel `THE CHOIR SINGS` (głosy, dochód, następna
# wypłata, rekrutacje), Próg (ThresholdPanel), pasek przejść. Dane: `run.choir` (SurvivorBits). Nic nie liczy.
class_name ChoirScreen
extends Control

signal close_requested

const SCALE := 3
const BAY := Vector2(132, 180)
const COL_X := 120
const COL_STEP := 168
const ROW_Y := [232, 424]
const COLS := 4
const VICTIM_AT := Vector2(30, 63)  # ofiara 72×108 w niszy 132×180 (stopy na progu niszy, px ekranu)
const PLAQUE_Y := 136
const NOTE_PX := Vector2i(11, 14)
const NOTE_Y := 12  # nuta w górnej części niszy, nad głową śpiewającego (ofiara od y 63)
const SINGS_AT := Vector2(1060, 232)
const SINGS_W := 316
const THRESHOLD_AT := Vector2(40, 650)
const NAV := [
	[&"backroom", "UI_NAV_BACKROOM"], [&"choir", "UI_NAV_CHOIR"], [&"alembic", "UI_NAV_ALEMBIC"],
	[&"hooks", "UI_NAV_HOOKS"], [&"chapel", "UI_NAV_CHAPEL"],
]

var _wall_sub: Label
var _seats: Control
var _sings: VBoxContainer
var _threshold: ThresholdPanel
var _badge: PanelContainer
var _choice: ClassChoice = null
var _key := ""
var _clock := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = RoomBits.FIELD
	clip_contents = false  # M7: portret demona wystaje na ramę (RoomDemon, W2)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(RoomBits.backdrop(&"bg_choir"))
	var w := UiBits.panel(&"PanelTagGrace")
	var wr := UiBits.hbox(14)
	wr.alignment = BoxContainer.ALIGNMENT_BEGIN
	wr.add_child(UiBits.label(tr("UI_THE_CHOIR"), &"LabelTitle"))
	_wall_sub = UiBits.label("", &"LabelMuted")
	_wall_sub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	wr.add_child(_wall_sub)
	w.add_child(wr)
	w.position = Vector2(40, 156)
	add_child(w)
	_seats = Control.new()
	_seats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_seats)
	var sp := UiBits.panel(&"PanelContainer")
	sp.position = SINGS_AT
	sp.custom_minimum_size = Vector2(SINGS_W, 0)
	_sings = UiBits.vbox(8)
	sp.add_child(_sings)
	add_child(sp)
	_threshold = ThresholdPanel.new()
	_threshold.sub_key = "UI_THRESHOLD_SUB_CHOIR"
	_threshold.position = THRESHOLD_AT
	add_child(_threshold)
	_badge = RoomBits.badge_run()
	add_child(RoomDemon.new("UI_DEMON_SAY_CHOIR"))  # Q-132 a: demon ze stałym miejscem (W2)
	add_child(_badge)
	M6Nav.build(self, &"choir", NAV, func() -> void: close_requested.emit())
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_key = ""


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= 0.25:  # odczyt co 1/4 s (jak HUD): dochód, liczniki, Próg
		_clock = 0.0
		refresh()


func refresh() -> void:
	RoomBits.set_badge_run(_badge)
	var ch := SurvivorBits.choir()
	var acts := SurvivorBits.actions()
	var every := int(float(ch.get("every_s", 0.0)))
	# dopisek ściany: dochód zwykłego członka (`choir.income_per_member`, Q-128)
	_wall_sub.text = tr("UI_CHOIR_SUB_FMT").format({"n": TextFmt.fmt(ch.get("income_per_member", 0.0), "num"),
		"s": every})
	_sings_refresh(ch, every)
	_threshold.refresh()
	var buy := SurvivorBits.find(acts, ["choir_buy_seat"])
	# klucz bez liczników czasu (`next_payment_s`) – nisze i nuty `choir_sing` nie startują od nowa co 1/4 s
	var ids: Array = (ch.get("members", []) as Array).map(func(m: Variant) -> String:
		var d: Dictionary = m if m is Dictionary else {}
		return "%s:%s" % [d.get("id", -1), d.get("income", 0)])
	var spm: Variant = ch.get("special_member", {})
	var key := "%s|%d|%d|%d|%s|%s|%s|%s|%s" % [ids, int(ch.get("seats", 0)), int(ch.get("seats_max", 0)),
		int(ch.get("special_seats", 0)), JSON.stringify(spm), buy.get("enabled", false),
		JSON.stringify(buy.get("cost", {})), Settings.reduce_motion, TranslationServer.get_locale()]
	if key != _key:
		_key = key
		_build_seats(ch, buy)


func _build_seats(ch: Dictionary, buy: Dictionary) -> void:
	UiBits.clear(_seats)
	var seats := int(ch.get("seats", ch.get("choir_slots", 0)))
	var members: Array = ch.get("members", [])
	var seats_max := int(ch.get("seats_max", seats + (0 if buy.is_empty() else 1)))
	for i in mini(seats_max, COLS * 2 - 1):
		var pos := Vector2(COL_X + (i % COLS) * COL_STEP, ROW_Y[i / COLS])
		if i < members.size():
			_seat(pos, &"bay_open_back", &"bay_open_front", members[i], _income_plaque(members[i], ch))
		elif i < seats:
			_seat(pos, &"bay_open_back", &"bay_open_front", {}, _plaque(tr("UI_EMPTY"), &"PanelRingLock"))
		elif i == seats and not buy.is_empty():
			_seat(pos, &"bay_locked_back", &"", {}, _buy_button(buy))
			(_seats.get_child(_seats.get_child_count() - 1) as CanvasItem).z_index = 1  # przycisk szerszy niż nisza
		else:
			_seat(pos, &"bay_locked_back", &"", {}, _plaque(tr("UI_LOCKED"), &"PanelRingLock", Pal.FLESH_DARK))
	if int(ch.get("special_seats", 1)) > 0:
		var spm: Variant = ch.get("special_member", {})
		var sm: Dictionary = spm if spm is Dictionary else {}
		var who := tr("UI_EMPTY") if sm.is_empty() else SurvivorBits.kind_text(sm)
		var txt := "%s\n%s" % [tr("UI_SPECIAL_SEAT_FMT").format({"n": 0 if sm.is_empty() else 1,
			"max": int(ch.get("special_seats", 1))}), who]
		_seat(Vector2(COL_X + (COLS - 1) * COL_STEP, ROW_Y[1]), &"bay_special_back", &"bay_special_front", sm,
			_plaque(txt, &"PanelTagMatch"), false)


## Nisza: tył, śpiewający (ofiara z opaską), krata z przodu, plakietka na progu niszy.
func _seat(pos: Vector2, back: StringName, front: StringName, member: Dictionary, plaque: Control,
		recruitable := true) -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.position = pos
	root.size = BAY
	root.add_child(UiAssets.sprite(back, SCALE))
	if not member.is_empty():
		var v := SurvivorBits.victim_view(member)
		v.position = VICTIM_AT
		root.add_child(v)
		if recruitable:
			v.tooltip_text = tr("UI_CHOIR_RECRUIT_TIP")
			RoomBits.clickable(v, _open_choice.bind(int(member.get("id", -1)), root))
	if front != &"":
		root.add_child(UiAssets.sprite(front, SCALE))
	if not member.is_empty():
		_note(root)
	if plaque != null:
		root.add_child(plaque)
		plaque.reset_size()
		plaque.position = Vector2(roundf((BAY.x - plaque.size.x) * 0.5), PLAQUE_Y)
	_seats.add_child(root)


## Nuta `choir_sing` (Animator, 11×14 ×3, 2 kl. 2 fps, pętla) nad zajętą niszą – nad głową śpiewającego;
## „Ogranicz ruch” → klatka 0 (UiAnim).
func _note(root: Control) -> void:
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := UiAnim.new(r)
	r.add_child(a)
	UiAssets.show_art(r, a, &"choir_sing", SCALE, NOTE_PX)
	r.position = Vector2(roundf((BAY.x - r.size.x) * 0.5 / SCALE) * SCALE, NOTE_Y)
	root.add_child(r)


## Dochód członka na progu niszy: `+5 / 20S` (`members[].income`, Q-128) z ikoną Dusz.
func _income_plaque(m: Dictionary, ch: Dictionary) -> PanelContainer:
	var p := UiBits.panel(&"PanelRingLock")
	var row := UiBits.hbox(4)
	row.add_child(UiBits.label(tr("HUD_CHOIR_FMT").format({"n": TextFmt.fmt(m.get("income", 0.0), "num"),
		"s": int(float(ch.get("every_s", 0.0)))}), &"LabelLabel"))
	row.add_child(UiBits.currency_icon("souls"))
	p.add_child(row)
	return p


func _plaque(text: String, variation: StringName, color: Variant = null) -> PanelContainer:
	var p := UiBits.panel(variation)
	var l := UiBits.label(text, &"LabelLabel", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## `+1 PLACE · 50` (ikona Dusz): akcja `choir_buy_seat`; brak Dusz → cena `alarm` + przycisk void-2.
func _buy_button(a: Dictionary) -> Control:
	var b := Button.new()
	b.theme_type_variation = &"ButtonSecondary"
	b.focus_mode = Control.FOCUS_NONE
	var ok := bool(a.get("enabled", false))
	b.disabled = not ok
	var row := UiBits.hbox(6)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(UiBits.label(tr("UI_PLUS_PLACE"), &"LabelLabel", null if ok else Pal.FLESH_DARK))
	var price := int((a.get("cost", {}) as Dictionary).get("souls", 0))
	var poor := not ok and str(a.get("why_disabled", "")) == "no_souls"
	row.add_child(RoomBits.price_row("souls", price, &"LabelLabel", poor))
	b.add_child(row)
	var fit := func() -> void: b.custom_minimum_size = row.get_combined_minimum_size() + Vector2(24, 16)
	row.minimum_size_changed.connect(fit)
	fit.call()
	if not ok:
		b.tooltip_text = SurvivorBits.why(a)
	b.pressed.connect(func() -> void: SurvivorBits.decide(a))
	return b


func _sings_refresh(ch: Dictionary, every: int) -> void:
	UiBits.clear(_sings)
	_sings.add_child(UiBits.label(tr("UI_CHOIR_SINGS"), &"LabelTitle"))
	var seats := int(ch.get("seats", ch.get("choir_slots", 0)))
	var n := int(ch.get("count", ch.get("choir_count", 0)))
	_sings.add_child(UiBits.label(tr("UI_VOICES_FMT").format({"n": n, "max": seats}), &"LabelLabel",
		Pal.BONE_SHADE))
	var inc := UiBits.hbox(6)
	inc.alignment = BoxContainer.ALIGNMENT_BEGIN
	inc.add_child(UiBits.label(tr("UI_SOULS"), &"LabelLabel"))
	inc.add_child(UiBits.label(tr("HUD_CHOIR_FMT").format({"n": int(ch.get("income", 0)), "s": every})))
	inc.add_child(UiBits.currency_icon("souls"))
	_sings.add_child(inc)
	var next_s := float(ch.get("next_s", ch.get("next_payment_s", -1.0)))
	if next_s >= 0.0:
		_sings.add_child(UiBits.label(tr("UI_NEXT_FMT").format({"t": RoomBits.mmss(next_s)}), &"LabelLabel",
			Pal.BONE_SHADE))
	var choices: Dictionary = (SurvivorBits.state().get("survivors", {}) as Dictionary).get("choices", {})
	_sings.add_child(UiBits.label(tr("UI_HELPERS_RECRUITED_FMT").format({"n": int(choices.get("recruit", 0))}),
		&"LabelLabel", Pal.BONE_SHADE))
	_special_text(ch)
	var help := UiBits.label(tr("UI_CHOIR_HELP"), &"LabelBody")
	help.autowrap_mode = TextServer.AUTOWRAP_WORD
	help.custom_minimum_size = Vector2(SINGS_W - 32, 0)
	_sings.add_child(help)


## Q-132 b: efekt Szczególnego na jego miejscu – `SPECIAL 1 / 1 · CLOCKMAKER` + tekst z choir_specials.json
## (TextFmt – liczby z danych); puste miejsce: `SPECIAL 0 / 1 · EMPTY`.
func _special_text(ch: Dictionary) -> void:
	var seats := int(ch.get("special_seats", 0))
	if seats <= 0:
		return
	var spm: Variant = ch.get("special_member", {})
	var sm: Dictionary = spm if spm is Dictionary else {}
	var head := "%s · %s" % [tr("UI_SPECIAL_SEAT_FMT").format({"n": 0 if sm.is_empty() else 1, "max": seats}),
		tr("UI_EMPTY") if sm.is_empty() else SurvivorBits.kind_text(sm)]
	var row := UiBits.hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var sp := str(sm.get("special", ""))
	if sp != "" and UiAssets.has(StringName("icon_special_%s" % sp)):
		row.add_child(UiBits.icon(StringName("icon_special_%s" % sp), 2))
	row.add_child(UiBits.label(head, &"LabelLabel", Pal.FLESH))
	_sings.add_child(row)
	if sp == "":
		return
	var entry := DB.choir_special(StringName(sp))
	if entry.is_empty():
		return
	var d := UiBits.label(TextFmt.text(entry), &"LabelBody", Pal.BONE)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD
	d.custom_minimum_size = Vector2(SINGS_W - 32, 0)
	_sings.add_child(d)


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
	add_child(_choice)
	_choice.reset_size()
	var p := anchor.position + Vector2(BAY.x + 12, 0)
	_choice.position = Vector2(clampf(p.x, 0, size.x - _choice.size.x),
		clampf(p.y, 0, size.y - _choice.size.y)).round()


func _close_choice() -> void:
	if _choice != null:
		_choice.queue_free()
		_choice = null


## Okno wyboru klasy otwarte (Esc najpierw je zamyka – Piwnica).
func has_popup() -> bool:
	return _choice != null or _threshold.has_choice()


func close_popup() -> void:
	_close_choice()
	_threshold._close_choice()
