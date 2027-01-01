# Druk Przegrupowania – w całości przycisk (sheet_button.gd), szeroki jak druk Pasera, wyższy: nazwa opcji, ikona, co
# gracz dostaje (kwota, czas albo Maszyna i jej poziomy), opis i pole stempla. Tylko pokazuje opcję z `data.options`.
extends "res://scripts/ui/encounter/sheet_button.gd"

const Regroup := preload("res://scripts/systems/encounters/regroup.gd")
const BOX := Vector2(Bits.TRADE_BOX.x, 490)
const PAD := 28.0
const W := BOX.x - PAD * 2.0
const MID := BOX.x * 0.5
const TITLE := Rect2(PAD, 58, W, 40)
const TITLE_PX := 30
const ICON := 92.0
const ICON_Y := 150.0
const MACHINE := 124.0  # obraz Maszyny ma w pliku puste brzegi
const MACHINE_Y := 146.0
const GET := Rect2(PAD, 206, W, 36)
const GET_PX := 26
const WHAT := Rect2(PAD, 208, W, 26)  # Ulepszenie: nazwa Maszyny, a niżej poziomy
const WHAT_PX := 20
const LEVEL := Rect2(PAD, 234, W, 30)
const LEVEL_PX := 22
const LEVEL_GAP := 40.0  # miejsce na strzałkę
const ARROW_K := 0.55
const ABOUT := Rect2(PAD, 268, W, 96)
const ABOUT_PX := 19
const FIELD := Rect2(MID - 105.0, 370, 210, 80)
const WRENCH := "icon_repair"
const WATCH := "reel_sym_hourglass"


func _init(o: Dictionary, at: Vector2) -> void:
	super(Rect2(at, BOX), Bits.text("ENCOUNTER_REGROUP_CODE_FMT", {"n": int(o["index"]) + 1}), FIELD)
	name = "Option_%d" % o["index"]
	_put(Bits.text(o["name_key"]), TITLE_PX, Pal.SCAB_DEEP, TITLE).name = "Title"
	_body.add_child(_icon(o))
	if o["kind"] == Regroup.UPGRADE:
		_put(ScreenBanner.title_case(Bits.text(o["machine_name_key"])), WHAT_PX, Pal.INK, WHAT).name = "Machine"
		_levels(int(o["level_from"]), int(o["level_to"]))
	else:
		_put(value_text(o), GET_PX, Pal.INK, GET).name = "Get"
	var about := Bits.wrapped(Bits.text(o["desc_key"], o["desc_args"]), ABOUT_PX, ABOUT)
	about.name = "About"
	_body.add_child(about)


static func value_text(o: Dictionary) -> String:
	var n := int(o["amount"])
	match str(o["kind"]):
		Regroup.REPAIR:
			return Bits.text("ENCOUNTER_REGROUP_SERVICE_GET")
		Regroup.TIME:
			return "+" + Hourglass.format_seconds(n)
		Regroup.CRYSTAL:
			return Bits.crystals(o["crystal"], n)
	return "+" + Bits.amount(o["kind"], n)


static func _icon(o: Dictionary) -> Control:
	var at := Vector2(MID, ICON_Y)
	var px := ICON
	var id := ""
	match str(o["kind"]):
		Regroup.REPAIR:
			id = WRENCH
		Regroup.TIME:
			id = WATCH
		Regroup.UPGRADE:
			id = str(o["art_id"])
			px = MACHINE
			at.y = MACHINE_Y
		_:
			return Bits.icon(o["kind"], o["crystal"], ICON, at)
	var t := UiAssets.boxed(StringName(id), Vector2.ONE * px)
	t.position = (at - t.size * 0.5).round()
	return t


## „POZIOM 1 → POZIOM 2”.
func _levels(from: int, to: int) -> void:
	var half := (LEVEL.size.x - LEVEL_GAP) * 0.5
	for side in 2:
		var n: int = [from, to][side]
		_put(Bits.text("UI_PERK_PICK_LEVEL_FMT", {"n": n}), LEVEL_PX, Pal.INK if side == 0 else Pal.BLOOD,
			Rect2(LEVEL.position + Vector2((half + LEVEL_GAP) * side, 0), Vector2(half, LEVEL.size.y))).name = \
			"Level_%d" % n
	var arrow := Bits.arrow(LEVEL.get_center())
	arrow.rotation = -PI * 0.5
	arrow.scale = Vector2.ONE * ARROW_K
	_body.add_child(arrow)


func _put(s: String, px: int, col: Color, r: Rect2) -> Label:
	var l := Bits.line(s, px, col, r, true, HORIZONTAL_ALIGNMENT_CENTER)
	_body.add_child(l)
	return l
