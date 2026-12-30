# Oferta Pasera: poziomy druk, który w całości jest przyciskiem (sheet_button.gd). W jednym rzędzie: co gracz oddaje,
# strzałka, kryształ, pod ikonami ilości; niżej zdanie Pasera o towarze (sam klimat, bez zasad:
# ENCOUNTER_FENCE_LORE_*) i miejsce na stempel. Na wymianę nie stać – kartka szara, ilość na czerwono.
extends "res://scripts/ui/encounter/sheet_button.gd"

const BOX := Bits.TRADE_BOX
const PAD := 32.0
const ICON := 72.0
const CUR_ICON := 64.0
const DX := 82.0  # od środka druku do środka ikony
const ICON_Y := 108.0
const COUNT := Vector2(152, 36)  # y, wysokość
const COUNT_W := 110.0
const COUNT_PX := 32
const LORES := 6  # ENCOUNTER_FENCE_LORE_1…6
const LORE := Rect2(PAD, 200, BOX.x - PAD * 2.0, 72)
const LORE_PX := 20
const FIELD := Rect2(BOX.x * 0.5 - 100.0, 284, 200, 78)


func _init(o: Dictionary, at: Vector2, off: bool, lore: int) -> void:
	super(Rect2(at, BOX), Bits.text("ENCOUNTER_CRYSTAL_CODE_FMT", {"n": int(o["index"]) + 1}), FIELD, off)
	name = "Offer_%d" % o["index"]
	var mid := Vector2(BOX.x * 0.5, ICON_Y)
	var give := ICON if o["pay"] == Bits.CRYSTAL else CUR_ICON
	_body.add_child(Bits.icon(o["pay"], o["pay_crystal"], give, mid - Vector2(DX, 0)))
	_body.add_child(Bits.icon(Bits.CRYSTAL, o["crystal"], ICON, mid + Vector2(DX, 0)))
	_count("Pay", int(o["amount"]), mid.x - DX, Pal.BLOOD if off else Pal.INK)
	_count("Get", 1, mid.x + DX, Pal.INK)
	var to := Bits.arrow(mid)
	to.rotation = -PI * 0.5
	_body.add_child(to)
	var said := Bits.wrapped(Bits.text("ENCOUNTER_FENCE_LORE_%d" % (posmod(lore, LORES) + 1)), LORE_PX, LORE)
	said.name = "Lore"
	_body.add_child(said)


func _count(what: String, n: int, x: float, col: Color) -> void:
	var l := Bits.line("×%d" % n, COUNT_PX, col, Rect2(x - COUNT_W * 0.5, COUNT.x, COUNT_W, COUNT.y), true,
		HORIZONTAL_ALIGNMENT_CENTER)
	l.name = what
	_body.add_child(l)
