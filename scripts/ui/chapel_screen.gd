# Kaplica – Pokój Ofiary v3 (pakiet E3, D178; wzorzec `Screens/reframed/room-chapel`, `full/chapel`; spec
# docs/grafika/ekrany/backroom.md §Kaplica). Czas PŁYNIE. Rama RoomFrameV3; z lewej `scene_chapel` (ołtarz), z prawej
# karty 2×2 części ciała (snapshot `run.backroom.sacrifices[]`): ikona w ramce, nazwa 32, `SAND NOW` + piasek,
# `UNTIL DEATH` + kara, żeton „przed > po” (`now` → `preview` ze snapshotu) i `GIVE THE …` → `decide(sacrifice)`.
# Oddana: ramka `flesh-dark`, pieczęć `GIVEN`, rozbryzg `sacrifice_splash` tylko przy pełnej krwi (F4); krew
# ograniczona → ikony `_reduced` (opatrunek). Pod spodem: zasada (raz na życie) i rząd znaczków HUD (`*_mini`,
# oddane jasne, reszta przygaszona). Kary to `scab` (W1 §8: minus postaci). Nic nie liczy.
class_name ChapelScreen
extends Control

signal close_requested

const CARDS := Rect2(648, 152, 1240, 626)
const CARD_GAP := 16
const ICON_BOX := Vector2(100, 100)
const NOTE := Rect2(648, 794, 1240, 174)

var _frame: RoomFrameV3
var _ui: Control
var _cards: Control
var _note: J4Box
var _dirty := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = RoomBits.FIELD
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame = RoomFrameV3.new()
	_frame.title_key = "UI_THE_CHAPEL"
	_frame.crumb_key = "UI_NAV_CHAPEL"
	_frame.hint_key = "UI_BR_HINT_CHAPEL"
	_frame.say_key = "UI_DEMON_SAY_CHAPEL"
	_frame.back_pressed.connect(_back_to_cellar)
	_frame.crumb_pressed.connect(func() -> void: close_requested.emit())
	add_child(_frame)
	_ui = _frame.content
	_ui.add_child(RoomFrameV3.illustration(&"scene_chapel", "UI_BR_CHAPEL_WHO", "UI_BR_CHAPEL_CAP"))
	_ui.add_child(RoomFrameV3.head(tr("UI_THE_CHAPEL"), UiBits.label(tr("UI_CHAPEL_SUB"), &"LabelLabel")))
	_cards = Control.new()
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_cards)
	TutorialHint.tag(_cards, "chapel_altar")  # samouczek modalny (D240)
	TutorialHint.tag(_cards, "chapel_parts")
	_note = RoomFrameV3.section(NOTE)
	_ui.add_child(_note)
	TutorialHint.tag(_note, "chapel_note")  # samouczek modalny (D240)
	for s: Signal in [EventBus.body_part_sacrificed, EventBus.settings_changed]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true


func _process(_delta: float) -> void:
	if _dirty:
		_dirty = false
		refresh()


func _back_to_cellar() -> void:
	close_requested.emit()
	if Run.screens.has(&"backroom"):
		GameAPI.decide({"id": "close_screen"})


func refresh() -> void:
	UiBits.clear(_cards)
	if not Run.is_alive:
		return
	var acts := {}
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"sacrifice":
			acts[str(a["params"]["part"])] = a
	var parts: Array = (Run.snapshot().get("backroom", {}) as Dictionary).get("sacrifices", [])
	var w := (CARDS.size.x - CARD_GAP) * 0.5
	var h := (CARDS.size.y - CARD_GAP) * 0.5
	for i in mini(parts.size(), 4):
		var r := Rect2(CARDS.position + Vector2((i % 2) * (w + CARD_GAP), (i / 2) * (h + CARD_GAP)), Vector2(w, h))
		var sp: Dictionary = parts[i]
		_card(r, sp, acts.get(str(sp.get("part", "")), {}))
	_build_note(parts)


func _card(r: Rect2, sp: Dictionary, act: Dictionary) -> void:
	var given := bool(sp.get("given", false))
	var p := J4Box.make([[Pal.INK, 3], [Pal.FLESH_DARK if given else Pal.PANEL, 2]], Pal.VOID if given else Pal.VOID_2,
		0, Vector4(14, 12, 14, 12))
	p.position = r.position
	p.size = r.size
	p.custom_minimum_size = r.size
	_cards.add_child(p)
	var col := UiBits.vbox(12)
	p.add_child(col)
	var top := UiBits.hbox(18)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	var box := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID, 0, Vector4.ZERO)
	box.custom_minimum_size = ICON_BOX
	if given and Settings.blood_mode == &"full":  # rozbryzg pod ikoną (F4: tylko pełna krew)
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var spl := UiAssets.sprite(&"sacrifice_splash")
		spl.position = Vector2(-16, 6)
		holder.add_child(spl)
		box.add_child(holder)
	var icon := StringName(str(sp.get("icon_id", "")))
	var pic := UiAssets.boxed(UiAssets.blood_variant(icon), ICON_BOX - Vector2(12, 12))
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(pic)
	box.add_child(cc)
	top.add_child(box)
	var info := UiBits.vbox(4)
	info.add_child(J4Bits.label(tr(str(sp.get("name_key", ""))), &"LabelPlaque", Pal.FLESH_DARK if given else Pal.BONE))
	info.add_child(J4Bits.label(tr("UI_SAND_NOW"), &"LabelLabel", Pal.FLESH_DARK))
	var sand := UiBits.hbox(10)
	sand.add_child(UiAssets.boxed(&"ui_hourglass_small", Vector2(24, 30)))
	sand.add_child(J4Bits.label("+%s" % RoomBits.mmss(float(sp.get("sand_s", 0))), &"LabelPlaque",
		Pal.FLESH_DARK if given else Pal.BONE))
	info.add_child(sand)
	top.add_child(info)
	col.add_child(top)
	var pen := J4Box.make([[Pal.INK, 2], [Pal.SCAB, 2]], Pal.VOID, 0, Vector4(12, 6, 12, 8))
	var pc := UiBits.vbox(2)
	pc.add_child(J4Bits.label(tr("UI_BR_UNTIL_DEATH"), &"LabelLabel", Pal.FLESH))
	var pt := UiBits.label(tr(str(sp.get("penalty_key", ""))).format(sp.get("penalty_args", {})), &"LabelBody",
		Pal.BONE_SHADE)
	pt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pt.custom_minimum_size = Vector2(r.size.x - 70, 0)
	pc.add_child(pt)
	pen.add_child(pc)
	col.add_child(pen)
	var sp_fill := Control.new()
	sp_fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sp_fill)
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := str(sp.get("stat", ""))
	var tag := J4Box.make([[Pal.INK, 2], [Pal.SCAB, 2]], Pal.VOID, 0, Vector4(10, 4, 10, 4))
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.add_child(J4Bits.label("%s > %s" % [_fmt(sp.get("now", 0), st, str(sp.get("op", ""))),
		_fmt(sp.get("preview", 0), st, str(sp.get("op", "")))], &"LabelLabel", Pal.BONE))
	bottom.add_child(tag)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(sp2)
	if given:
		var stamp := UiBits.panel(&"PanelStamp")
		stamp.add_child(UiBits.label(tr("UI_GIVEN")))
		bottom.add_child(stamp)
	else:
		var b := RoomBits.small_button(tr("UI_GIVE_FMT").format({"part": tr(str(sp.get("name_key", "")))}), true)
		b.custom_minimum_size = Vector2(0, 40)
		var ok := bool(act.get("enabled", false))
		b.disabled = not ok
		if not ok:
			b.text = tr("WHY_%s" % str(act.get("why_disabled", "unknown")).to_upper())
		b.pressed.connect(func() -> void: GameAPI.decide({"id": "sacrifice", "params": act["params"]}))
		bottom.add_child(b)
	col.add_child(bottom)


## Zasada i znaczki HUD: oddane części jasne, pozostałe przygaszone (`modulate` – wyjątek alfy jak niewyryte perki).
func _build_note(parts: Array) -> void:
	UiBits.clear(_note)
	var col := UiBits.vbox(12)
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(UiAssets.boxed(&"icon_sacrifice_finger_mini", Vector2(28, 28)))
	var t := UiBits.label(tr("UI_CHAPEL_HELP"), &"LabelBody", Pal.BONE)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(NOTE.size.x - 90, 0)
	row.add_child(t)
	col.add_child(row)
	var lab := UiBits.hbox(10)
	lab.alignment = BoxContainer.ALIGNMENT_BEGIN
	var dot := J4Bits.waiting_dot()
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lab.add_child(dot)
	lab.add_child(J4Bits.label(tr("UI_BR_HUD_BADGE"), &"LabelLabel", Pal.BONE_SHADE))
	col.add_child(lab)
	var badges := UiBits.hbox(96)
	badges.alignment = BoxContainer.ALIGNMENT_BEGIN
	for sp: Dictionary in parts:
		var b := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID, 0, Vector4(6, 6, 6, 6))
		var mini := StringName("icon_sacrifice_%s_mini" % str(sp.get("part", "")))
		var ic := UiAssets.boxed(mini, Vector2(32, 32))
		if not bool(sp.get("given", false)):
			ic.modulate = Color(1, 1, 1, 0.4)
		b.add_child(ic)
		b.tooltip_text = tr(str(sp.get("name_key", "")))
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		badges.add_child(b)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override(&"margin_left", 48)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(badges)
	col.add_child(pad)
	_note.add_child(col)


## Wartość statu do żetonu „przed > po” (tylko zapis liczby ze snapshotu): `_s` → `8 S`, mnożnik → `×1.25`.
static func _fmt(v: Variant, stat: String, op: String) -> String:
	var f := float(v)
	var n := str(int(f)) if is_equal_approx(f, roundf(f)) else ("%.2f" % f).rstrip("0").rstrip(".")
	if stat.ends_with("_s"):
		return "%s S" % n
	if op in ["mult", "layer"]:
		return "×%s" % n
	return n
