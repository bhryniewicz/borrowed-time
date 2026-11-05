# Kaplica – Pokój Ofiary (M4 §8, Z5; makieta ScreenChapel, system designu v138 – D56; spec
# docs/grafika/ekrany/backroom.md §Kaplica). Nakładka na pole gry, czas PŁYNIE. Tło `bg_chapel` ×3, napis działu,
# 4 karty części ciała (snapshot `run.backroom.sacrifices[]`): ikona ×5 w ramce, nazwa, `SAND NOW` + piasek,
# `UNTIL DEATH` + kara, liczby „przed > po” (`now` → `preview` ze snapshotu), `GIVE THE …` → `decide(sacrifice)`.
# Oddana: tło `void`, ramka `flesh-dark`, pieczęć `GIVEN`, rozbryzg `sacrifice_splash` tylko przy pełnej krwi
# (F4); krew ograniczona → ikony `_reduced` (opatrunek). Nic nie liczy.
class_name ChapelScreen
extends Control

signal close_requested

const CARD_X := 183
const CARD_STEP := 270
const CARD_Y := 250
const CARD_W := 240
const ICON_BOX := Vector2(96, 96)
const ICON_SCALE := 5
const SPLASH_AT := Vector2(-16, 6)
const SPLASH_SCALE := 4
const HELP := Rect2(183, 700, 1050, 0)
const NAV := [
	[&"backroom", "UI_NAV_BACKROOM"], [&"choir", "UI_NAV_CHOIR"], [&"alembic", "UI_NAV_ALEMBIC"],
	[&"hooks", "UI_NAV_HOOKS"], [&"chapel", "UI_NAV_CHAPEL"],
]

var _cards: Control
var _badge: PanelContainer
var _dirty := true
var _clock := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = RoomBits.FIELD
	clip_contents = false  # M7: portret demona wystaje na ramę (RoomDemon, W2)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(RoomBits.backdrop(&"bg_chapel"))
	var w := RoomBits.wall(tr("UI_THE_CHAPEL"), tr("UI_CHAPEL_SUB"))
	w.position = Vector2(40, 156)
	add_child(w)
	_cards = Control.new()
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cards)
	var help := UiBits.panel(&"PanelDark")
	help.position = HELP.position
	help.custom_minimum_size = Vector2(HELP.size.x, 0)
	var hl := UiBits.label(tr("UI_CHAPEL_HELP"), &"LabelBody")
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD
	help.add_child(hl)
	add_child(help)
	_badge = RoomBits.badge_run()
	add_child(RoomDemon.new("UI_DEMON_SAY_CHAPEL"))  # Q-132 a: demon ze stałym miejscem (W2)
	add_child(_badge)
	var nav := UiBits.hbox(8)
	nav.mouse_filter = Control.MOUSE_FILTER_PASS
	for n: Array in NAV:
		var b := RoomBits.small_button(tr(n[1]), n[0] == &"chapel")
		var id: StringName = n[0]
		b.pressed.connect(_on_nav.bind(id))
		nav.add_child(b)
	nav.add_child(UiBits.label(tr("UI_ESC"), &"LabelLabel", Pal.FLESH_DARK))
	add_child(nav)
	nav.reset_size()
	nav.position = Vector2(roundf((size.x - nav.size.x) * 0.5), size.y - RoomBits.NAV_BOTTOM - nav.size.y)
	for s: Signal in [EventBus.body_part_sacrificed, EventBus.settings_changed]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= 0.25:
		_clock = 0.0
		RoomBits.set_badge_run(_badge)
	if _dirty:
		_dirty = false
		refresh()


func refresh() -> void:
	UiBits.clear(_cards)
	RoomBits.set_badge_run(_badge)
	if not Run.is_alive:
		return
	var acts := {}
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"sacrifice":
			acts[str(a["params"]["part"])] = a
	var parts: Array = (Run.snapshot().get("backroom", {}) as Dictionary).get("sacrifices", [])
	for i in parts.size():
		var sp: Dictionary = parts[i]
		var card := _card(sp, acts.get(str(sp.get("part", "")), {}))
		card.position = Vector2(CARD_X + i * CARD_STEP, CARD_Y)
		_cards.add_child(card)


func _card(sp: Dictionary, act: Dictionary) -> PanelContainer:
	var given := bool(sp.get("given", false))
	var p := UiBits.panel(&"PanelPartGiven" if given else &"PanelPart")
	p.custom_minimum_size = Vector2(CARD_W, 0)
	var col := UiBits.vbox(8)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(col)
	var box := UiBits.panel(&"PanelIconBox")
	box.custom_minimum_size = ICON_BOX
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if given and Settings.blood_mode == &"full":  # rozbryzg pod ikoną (F4: tylko pełna krew)
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var spl := UiBits.icon(&"sacrifice_splash", SPLASH_SCALE)
		spl.position = SPLASH_AT
		holder.add_child(spl)
		box.add_child(holder)
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := StringName(str(sp.get("icon_id", "")))
	cc.add_child(UiBits.icon(UiAssets.blood_variant(icon), ICON_SCALE))
	box.add_child(cc)
	col.add_child(box)
	col.add_child(_center(UiBits.label(tr(str(sp.get("name_key", ""))), &"LabelTitle")))
	col.add_child(_center(UiBits.label(tr("UI_SAND_NOW"), &"LabelLabel", Pal.FLESH_DARK)))
	col.add_child(_center(UiBits.label("+%s" % RoomBits.mmss(float(sp.get("sand_s", 0))), &"LabelPlaque",
		Pal.FLESH_DARK if given else null)))
	col.add_child(_center(UiBits.label(tr("UI_UNTIL_DEATH"), &"LabelLabel", Pal.FLESH_DARK)))
	var pen_text := tr(str(sp.get("penalty_key", ""))).format(sp.get("penalty_args", {}))
	var pen := UiBits.label(pen_text, &"LabelLabel", Pal.BONE_SHADE)
	pen.autowrap_mode = TextServer.AUTOWRAP_WORD
	pen.custom_minimum_size = Vector2(CARD_W - 40, 0)
	col.add_child(_center(pen))
	var st := str(sp.get("stat", ""))
	col.add_child(_center(UiBits.label("%s > %s" % [_fmt(sp.get("now", 0), st, str(sp.get("op", ""))),
		_fmt(sp.get("preview", 0), st, str(sp.get("op", "")))])))
	if given:
		var stamp := UiBits.panel(&"PanelStamp")
		stamp.add_child(UiBits.label(tr("UI_GIVEN")))
		stamp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(stamp)
	else:
		var b := RoomBits.small_button(tr("UI_GIVE_FMT").format({"part": tr(str(sp.get("name_key", "")))}), true)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var ok := bool(act.get("enabled", false))
		b.disabled = not ok
		if not ok:
			b.text = tr("WHY_%s" % str(act.get("why_disabled", "unknown")).to_upper())
		b.pressed.connect(func() -> void: GameAPI.decide({"id": "sacrifice", "params": act["params"]}))
		col.add_child(b)
	return p


func _center(l: Control) -> Control:
	if l is Label:
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return l


## Wartość statu do plakietki „przed > po” (tylko zapis liczby ze snapshotu): `_s` → `8 S`, mnożnik → `×1.25`.
static func _fmt(v: Variant, stat: String, op: String) -> String:
	var f := float(v)
	var n := str(int(f)) if is_equal_approx(f, roundf(f)) else ("%.2f" % f).rstrip("0").rstrip(".")
	if stat.ends_with("_s"):
		return "%s S" % n
	if op in ["mult", "layer"]:
		return "×%s" % n
	return n


func _on_nav(id: StringName) -> void:
	if id == &"chapel":
		return
	close_requested.emit()  # Kaplica → Zaplecze (close_screen); dalej mapa obsłuży wybór
	if id != &"backroom":
		for a: Dictionary in GameAPI.available_actions():
			if a["id"] == &"open_room" and str(a["params"].get("room", "")) == String(id) \
					and bool(a.get("enabled", false)):
				GameAPI.decide({"id": "open_room", "params": a["params"]})
