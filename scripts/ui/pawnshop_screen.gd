# Lombard Ciała (`pawnshop`, D249 – zastąpił Kaplicę / Pokój Ofiary; spec docs/grafika/ekrany/pawnshop.md). Czas
# PŁYNIE (D237). Rama RoomFrameV3; z lewej ilustracja (tymczasowo `scene_chapel` – ołtarz z tasakiem), z prawej siatka
# 3×2 kart rodzajów części (snapshot `run.backroom.sacrifices[]`): ikona w ramce, nazwa 32, `+M:SS` piasku (z mnożnikiem
# pierwszej sprzedaży, gdy > 1), `n / m LEFT` + kwadraty sztuk, kara `UNTIL DEATH` (penalty_key), żeton „przed > po”
# (`now` → `preview`) i `SELL` → `decide(sacrifice {part})`. Głowa (ostatnia karta) w ramce `blood`; gdy `fatal` –
# ramka i nagłówek `alarm` (zagrożenie: sprzedaż = śmierć), przycisk `ButtonWarn` `SELL · DIE`. Zablokowana
# (`locked_why`) – przygaszona z powodem; wyprzedana – pieczęć `SOLD`. Rozbryzg `sacrifice_splash` przy sprzedanej
# części tylko przy pełnej krwi (F4); krew ograniczona → ikony `_reduced`. Pod spodem zasada i znaczki kar HUD
# zgrupowane po rodzaju (`×n`). Kary to `scab` (minus postaci, zasada 8). Nic nie liczy – liczby ze snapshotu.
class_name PawnshopScreen
extends Control

signal close_requested

const CARDS := Rect2(648, 152, 1240, 690)
const GAP := 16
const COLS := 3
const ICON_BOX := Vector2(84, 84)
const NOTE := Rect2(648, 858, 1240, 110)
const PIP := Vector2(14, 14)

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
	_frame.title_key = "ROOM_PAWNSHOP_NAME"
	_frame.crumb_key = "UI_NAV_PAWNSHOP"
	_frame.hint_key = "UI_PAWNSHOP_HINT"
	_frame.say_key = "UI_PAWNSHOP_SAY"
	_frame.back_pressed.connect(_back_to_cellar)
	_frame.crumb_pressed.connect(func() -> void: close_requested.emit())
	add_child(_frame)
	_ui = _frame.content
	_ui.add_child(RoomFrameV3.illustration(&"scene_chapel", "UI_PAWNSHOP_WHO", "UI_PAWNSHOP_CAP"))
	_ui.add_child(RoomFrameV3.head(tr("ROOM_PAWNSHOP_NAME"), UiBits.label(tr("UI_PAWNSHOP_SUB"), &"LabelLabel")))
	_cards = Control.new()
	_cards.name = "Parts"
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.position = CARDS.position
	_cards.size = CARDS.size
	TutorialHint.tag(_cards, "pawnshop_block")
	_ui.add_child(_cards)
	_note = RoomFrameV3.section(NOTE)
	_ui.add_child(_note)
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
	var br: Dictionary = Run.snapshot().get("backroom", {})
	var parts: Array = br.get("sacrifices", [])
	var first_mult := float(br.get("first_sand_mult", 1.0))
	var first := first_mult > 1.0 and (br.get("sacrificed", []) as Array).is_empty()
	var w := floorf((CARDS.size.x - GAP * (COLS - 1)) / COLS)
	var rows := maxi(1, ceili(parts.size() / float(COLS)))
	var h := floorf((CARDS.size.y - GAP * (rows - 1)) / rows)
	for i in parts.size():
		var sp: Dictionary = parts[i]
		@warning_ignore("integer_division")
		var r := Rect2(Vector2((i % COLS) * (w + GAP), (i / COLS) * (h + GAP)), Vector2(w, h))
		_card(r, sp, acts.get(str(sp.get("part", "")), {}), first_mult if first else 1.0)
	_build_note(br, parts)


func _card(r: Rect2, sp: Dictionary, act: Dictionary, first_mult: float) -> void:
	var part := str(sp.get("part", ""))
	var count := int(sp.get("count", 0))
	var left := int(sp.get("left", 0))
	var head := bool(sp.get("head", false))
	var fatal := bool(sp.get("fatal", false))
	var why := str(sp.get("locked_why", ""))
	var sold_out := left <= 0
	var dim := why != "" or sold_out
	var accent := Pal.PANEL
	if head:
		accent = Pal.ALARM if fatal and not dim else Pal.BLOOD
	if dim:
		accent = Pal.FLESH_DARK
	var p := J4Box.make([[Pal.INK, 3], [accent, 3 if head else 2]], Pal.VOID if dim else Pal.VOID_2, 0,
		Vector4(14, 12, 14, 12))
	p.name = "Part_%s" % part
	p.position = r.position
	p.size = r.size
	p.custom_minimum_size = r.size
	_cards.add_child(p)
	if head:
		TutorialHint.tag(p, "pawnshop_head")  # samouczek modalny: krok o Głowie
	var col := UiBits.vbox(10)
	p.add_child(col)
	# Ikona, nazwa, piasek, sztuki
	var top := UiBits.hbox(14)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	var box := J4Box.make([[Pal.INK, 3], [Pal.SCAB if head else Pal.PANEL, 2]], Pal.VOID, 0, Vector4.ZERO)
	box.custom_minimum_size = ICON_BOX
	if int(sp.get("given", 0)) > 0 and Settings.blood_mode == &"full":  # rozbryzg pod ikoną (F4: tylko pełna krew)
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var spl := UiAssets.sprite(&"sacrifice_splash")
		spl.position = Vector2(-16, 4)
		holder.add_child(spl)
		box.add_child(holder)
	var icon := StringName(str(sp.get("icon_id", "")))
	if icon == &"":
		icon = StringName("sacrifice_%s_32" % part)
	var pic := UiAssets.boxed(UiAssets.blood_variant(icon), ICON_BOX - Vector2(12, 12))
	if dim:
		pic.modulate = Color(1, 1, 1, 0.5)  # przygaszenie zablokowanej (wyjątek alfy jak niewyryte perki)
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(pic)
	box.add_child(cc)
	top.add_child(box)
	var info := UiBits.vbox(4)
	info.add_child(J4Bits.label(tr(str(sp.get("name_key", ""))), &"LabelPlaque", Pal.FLESH_DARK if dim else Pal.BONE))
	var sand := UiBits.hbox(8)
	sand.alignment = BoxContainer.ALIGNMENT_BEGIN
	sand.add_child(UiAssets.boxed(&"ui_hourglass_small", Vector2(20, 26)))
	var sand_s := float(sp.get("sand_s", 0.0))
	var sand_txt := "+%s" % RoomBits.mmss(sand_s) if sand_s > 0.0 else "+0:00"
	sand.add_child(J4Bits.label(sand_txt, &"LabelTitle", Pal.FLESH_DARK if dim else Pal.BONE))
	if first_mult > 1.0 and not dim and not fatal:
		sand.add_child(J4Bits.label(tr("UI_PAWNSHOP_FIRST_FMT").format({"m": _num(first_mult)}), &"LabelLabel",
			Pal.FLESH))
	info.add_child(sand)
	var cnt := UiBits.hbox(8)
	cnt.alignment = BoxContainer.ALIGNMENT_BEGIN
	cnt.add_child(J4Bits.label(tr("UI_PAWNSHOP_LEFT_FMT").format({"n": left, "max": count}), &"LabelLabel",
		Pal.FLESH_DARK if dim else Pal.BONE_SHADE))
	cnt.add_child(_pips(count, count - left))
	info.add_child(cnt)
	top.add_child(info)
	col.add_child(top)
	# Kara do końca życia (głowa: ostrzeżenie zamiast kary)
	var pen_accent := Pal.SCAB
	var hdr_key := "UI_BR_UNTIL_DEATH"
	var hdr_col := Pal.FLESH
	if head:
		hdr_key = "UI_PAWNSHOP_FATAL" if fatal else "UI_PAWNSHOP_HEAD_LOCKS"
		hdr_col = Pal.ALARM if fatal and not dim else Pal.BONE
		pen_accent = Pal.ALARM if fatal and not dim else Pal.BLOOD
	var pen := J4Box.make([[Pal.INK, 2], [pen_accent, 2]], Pal.VOID, 0, Vector4(12, 6, 12, 8))
	var pc := UiBits.vbox(2)
	pc.add_child(J4Bits.label(tr(hdr_key), &"LabelLabel", hdr_col))
	var pt := UiBits.label(tr(str(sp.get("penalty_key", ""))).format(sp.get("penalty_args", {})), &"LabelBody",
		Pal.FLESH_DARK if dim else Pal.BONE_SHADE)
	pt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pt.custom_minimum_size = Vector2(r.size.x - 60, 0)
	pc.add_child(pt)
	pen.add_child(pc)
	col.add_child(pen)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(fill)
	# Żeton „przed > po” i przycisk
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := str(sp.get("stat", ""))
	if st != "" and not dim:
		var tag := J4Box.make([[Pal.INK, 2], [Pal.SCAB, 2]], Pal.VOID, 0, Vector4(10, 4, 10, 4))
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var op := str(sp.get("op", ""))
		tag.add_child(J4Bits.label("%s > %s" % [_fmt(sp.get("now", 0), st, op), _fmt(sp.get("preview", 0), st, op)],
			&"LabelLabel", Pal.BONE))
		bottom.add_child(tag)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(gap)
	if sold_out:
		var stamp := UiBits.panel(&"PanelStamp")
		stamp.add_child(UiBits.label(tr("UI_PAWNSHOP_SOLD")))
		bottom.add_child(stamp)
	else:
		var b := RoomBits.small_button(tr("UI_PAWNSHOP_SELL_FATAL" if fatal else "UI_PAWNSHOP_SELL"), true)
		b.name = "Sell"
		if fatal:
			b.theme_type_variation = &"ButtonWarn"
		var ok := bool(act.get("enabled", false))
		b.disabled = not ok
		if not ok:
			b.text = tr("WHY_%s" % str(act.get("why_disabled", why if why != "" else "unknown")).to_upper())
		elif act.has("params"):
			b.pressed.connect(func() -> void: GameAPI.decide({"id": "sacrifice", "params": act["params"]}))
		bottom.add_child(b)
	col.add_child(bottom)


## Kwadraty sztuk: sprzedane `scab`, pozostałe `bone-shade` (kształt + kolor; liczba obok).
func _pips(count: int, sold: int) -> HBoxContainer:
	var row := UiBits.hbox(4)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in count:
		var o := ColorRect.new()
		o.color = Pal.INK
		o.custom_minimum_size = PIP
		o.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var f := ColorRect.new()
		f.color = Pal.SCAB if i < sold else Pal.BONE_SHADE
		f.position = Vector2(2, 2)
		f.size = PIP - Vector2(4, 4)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		o.add_child(f)
		row.add_child(o)
	return row


## Zasada + `SOLD n / m` + znaczki kar HUD zgrupowane po rodzaju (ikona `_mini` i `×n`; niesprzedane przygaszone).
func _build_note(br: Dictionary, parts: Array) -> void:
	UiBits.clear(_note)
	var row := UiBits.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var t := UiBits.label(tr("UI_PAWNSHOP_HELP"), &"LabelBody", Pal.BONE)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(620, 0)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(t)
	var right := UiBits.vbox(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var total := 0
	for sp: Dictionary in parts:
		total += int(sp.get("count", 0))
	right.add_child(J4Bits.label(tr("UI_PAWNSHOP_SOLD_FMT").format({"n": (br.get("sacrificed", []) as Array).size(),
		"max": total}), &"LabelLabel", Pal.BONE_SHADE))
	var badges := UiBits.hbox(10)
	badges.alignment = BoxContainer.ALIGNMENT_BEGIN
	for sp: Dictionary in parts:
		var given := int(sp.get("given", 0))
		var b := J4Box.make([[Pal.INK, 3], [Pal.SCAB if given > 0 else Pal.PANEL, 2]], Pal.VOID, 0, Vector4(4, 4, 6, 4))
		var bi := UiBits.hbox(4)
		var ic := UiAssets.boxed(StringName("icon_sacrifice_%s_mini" % str(sp.get("part", ""))), Vector2(24, 24))
		if given <= 0:
			ic.modulate = Color(1, 1, 1, 0.4)
		bi.add_child(ic)
		bi.add_child(J4Bits.label("×%d" % given, &"LabelLabel", Pal.BONE if given > 0 else Pal.FLESH_DARK))
		b.add_child(bi)
		b.tooltip_text = tr(str(sp.get("name_key", "")))
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		badges.add_child(b)
	right.add_child(badges)
	row.add_child(right)
	_note.add_child(row)


## Wartość statu do żetonu „przed > po” (tylko zapis liczby ze snapshotu): `_s` → `8 S`, mnożnik → `×1.25`.
static func _fmt(v: Variant, stat: String, op: String) -> String:
	var n := _num(float(v))
	if stat.ends_with("_s"):
		return "%s S" % n
	if op in ["mult", "layer"]:
		return "×%s" % n
	return n


static func _num(f: float) -> String:
	return str(int(f)) if is_equal_approx(f, roundf(f)) else ("%.2f" % f).rstrip("0").rstrip(".")
