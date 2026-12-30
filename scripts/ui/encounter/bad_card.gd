# Druk złego eventu (story_card.gd): historyjka, skutek i decyzja. Bez ceny (Sabotażysta, Zepsuty bęben) cały druk
# jest przyciskiem ze stemplem. Z ceną (Ucieczka z kapsuły, Zegarmistrz-oszust) dwie kolumny jak w Zakładzie: monety
# nad polem z dłonią = płacę, strata nad polem z białą flagą = godzę się. Tylko pokazuje `data` i `result`.
extends "res://scripts/ui/encounter/story_card.gd"

signal chosen(pays: bool)

const Bad := preload("res://scripts/systems/encounters/bad_event.gd")
const Escape := preload("res://scripts/systems/encounters/capsule_escape.gd")
const Drum := preload("res://scripts/systems/encounters/broken_drum.gd")
const SignField := preload("res://scripts/ui/paper_sign_field.gd")
const YIELD := &"form_sign_yield"
const CAPSULE := "reel_drum_survivor"
const WATCH := "reel_sym_hourglass"
const GEAR := "form_machine_icon"
const ROD := "side_panel_v6_lever"
const KNOB := "side_panel_v6_lever_knob"
const LEVER_Y := 336.0
const LEVER_K := 0.85
const CROSS := &"form_sign_refuse"
const CROSS_PX := Vector2(143, 100)
const NOTE := Rect2(PAD, 390, W, 96)  # wpis w książce usterek
const NOTE_PX := 26
# dwie kolumny
const COL := Vector2(Bits.SHEET_COL_W, 134)  # pole ze znakiem
const COL_Y := 456.0
const CAP := Vector2(246, 28)  # y, wysokość
const COL_ICON := 80.0
const COL_ICON_Y := 318.0
const COUNT := Vector2(358, 42)
const COUNT_PX := 34
const TWO_ABOUT := Rect2(PAD, 402, W, 48)
const GONE_A := 0.3

var signs: Array[Control] = []  # płacę, godzę się; puste – cały druk jest przyciskiem
var _cols: Array[Control] = []
var _counts: Array[Label] = []
var _text: Label


func _init(kind: String, d: Dictionary, at: Vector2, code: String, can_pay: bool) -> void:
	super(Bits.text(d["desc_key"]), at, code, Rect2() if int(d["price"]) > 0 else FIELD)
	name = "Bad"
	var key := str(d["name_key"]).trim_suffix("_NAME")
	var hit: Dictionary = d["penalty"]
	var note := Bits.text(hit["desc_key"], hit["desc_args"])
	if int(d["price"]) > 0:
		_two(d, kind == Escape.ID, can_pay)
		_text = _about(note, TWO_ABOUT)
		return
	_put(Bits.text(key + "_HEAD"), HEAD_PX, Pal.SCAB_DEEP, HEAD)
	if kind == Drum.ID:
		_lever(Vector2(MID, LEVER_Y))
		_put(Bits.text(key + "_EFFECT"), NAME_PX, Pal.BLOOD, NAME).name = "Effect"
		_about(note)
		return
	_icon(GEAR, ICON, Vector2(MID, ICON_Y))
	var l := Bits.wrapped(note, NOTE_PX, NOTE)
	l.name = "About"
	_body.add_child(l)


## Wajcha automatu przekreślona na czerwono.
func _lever(mid: Vector2) -> void:
	var rod := (UiAssets.texture(StringName(ROD)).get_size() * LEVER_K).round()
	var arm := UiAssets.boxed(StringName(ROD), rod)
	arm.position = (mid - rod * 0.5).round()
	_body.add_child(arm)
	_icon(KNOB, UiAssets.texture(StringName(KNOB)).get_width() * LEVER_K, arm.position + Vector2(rod.x - 8.0, 6.0))
	var x := LevelPaper.art(LevelPaper.scaled(CROSS, Vector2i(CROSS_PX)), Rect2(mid - CROSS_PX * 0.5, CROSS_PX))
	x.name = "Cross"
	x.self_modulate = Pal.BLOOD
	_body.add_child(x)


func _two(d: Dictionary, escape: bool, can_pay: bool) -> void:
	var cost := Bits.icon(d["currency"], "", COL_ICON, Vector2.ZERO)
	_column(0, "ENCOUNTER_BAD_PAY", cost, str(int(d["price"])), Pal.INK if can_pay else Pal.BLOOD)
	var loss := UiAssets.boxed(StringName(CAPSULE if escape else WATCH), Vector2.ONE * COL_ICON)
	_column(1, "ENCOUNTER_BAD_LOSS", loss,
		"−1" if escape else Bits.text("ENCOUNTER_BAD_SECONDS_FMT", {"n": int(d["penalty"]["cut_s"])}), Pal.BLOOD)
	_put(Bits.text("ENCOUNTER_BAD_OR"), HEAD_PX, Pal.INK, Rect2(PAD, COL_ICON_Y - 14.0, W, 28)).name = "Or"
	_sign("Pay", SignField.HAND, "ACTION_ENCOUNTER_PAY", true)
	_sign("Accept", YIELD, "ACTION_ENCOUNTER_ACCEPT", false)
	(signs[0] as SignField).enabled = can_pay


func _column(i: int, cap: String, icon: Control, count: String, col: Color) -> void:
	var c := Control.new()
	c.name = "Col_%d" % i
	c.position.x = PAD + (W - COL.x) * i
	c.mouse_filter = MOUSE_FILTER_IGNORE
	_body.add_child(c)
	c.add_child(Bits.line(Bits.text(cap), HEAD_PX, Pal.SCAB_DEEP, Rect2(0, CAP.x, COL.x, CAP.y), true,
		HORIZONTAL_ALIGNMENT_CENTER))
	icon.position = (Vector2(COL.x * 0.5, COL_ICON_Y) - icon.size * 0.5).round()
	c.add_child(icon)
	var l := Bits.line(count, COUNT_PX, col, Rect2(0, COUNT.x, COL.x, COUNT.y), true, HORIZONTAL_ALIGNMENT_CENTER)
	l.name = "Count"
	c.add_child(l)
	_cols.append(c)
	_counts.append(l)


func _sign(node: String, id: StringName, key: String, pays: bool) -> void:
	var f := SignField.new(Rect2(Vector2(PAD + (W - COL.x) * signs.size(), COL_Y), COL), id, key)
	f.name = node
	f.pressed.connect(func() -> void: chosen.emit(pays))
	_body.add_child(f)
	signs.append(f)


## Wynik na druku: wybrane pole dostaje stempel, druga strona gaśnie. `still` – stoi od razu.
func finish(kind: String, r: Dictionary, still: bool) -> void:
	if signs.is_empty():
		close(true, still)
		return
	var i := 0 if r["outcome"] == Bad.PAID else 1
	for k in signs.size():
		(signs[k] as SignField).close(k == i)
	_cols[1 - i].modulate.a = GONE_A
	_body.find_child("Or", false, false).visible = false
	if i == 0:
		_counts[0].text = "−" + _counts[0].text
		_counts[0].add_theme_color_override(&"font_color", Pal.BLOOD)
	_text.text = _result_text(kind, r)
	var f := signs[i] as SignField
	f.use()
	if still:
		f.imprint.visible = true
	else:
		SummaryGambleField.fall(f.imprint, func() -> void: pass)


static func _result_text(kind: String, r: Dictionary) -> String:
	var key := "ENCOUNTER_" + kind.to_upper()
	if r["outcome"] == Bad.PAID:
		return Bits.text(key + "_PAID")
	if kind != Escape.ID:
		return Bits.text(key + "_LOST_FMT", {"n": int(r["cut_s"])})
	var v: Dictionary = r["vessel"]
	if v.is_empty():
		return Bits.text(key + "_PAID")
	var n := int(v["cauldron"]) + 1
	if int(v["amount"]) > 0 and str(v["crystal"]) != "":
		return Bits.text(key + "_LOST_READY_FMT", {"n": n, "what": Bits.crystals(v["crystal"], int(v["amount"]))})
	return Bits.text(key + "_LOST_FMT", {"n": n})
