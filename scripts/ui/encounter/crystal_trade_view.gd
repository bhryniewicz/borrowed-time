# Kryształarz: trzy karty wymiany pod ladą – co gracz oddaje (kwota i ile ma), jaki kryształ dostaje i co on robi,
# WYMIEŃ. Karta, na którą gracza nie stać, jest wyszarzona, z powodem. Po wymianie na wziętą kartę spada pieczątka,
# reszta gaśnie. Dane i akcje: run.phase.encounter i `crystal_trade_take` (encounter_screen.gd).
extends Control

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const Trade := preload("res://scripts/systems/encounters/crystal_trade.gd")
const TITLE := "UI_CHOICE_CRYSTAL"
const BG := &"shop_bg"  # ZASTĘPCZE: demon za ladą ze Sklepu
const PAPER := &"form_worker_card"
const CARD := Vector2(420, 448)
const GAP := 24.0
const CARDS_Y := 606.0
const FIELD_W := 1401.0
const SPEECH := Rect2(320, 156, 760, 124)
const ICON := 104.0
const OFF_DIM := 0.38
const GIVE_X := 116.0
const GET_X := 304.0

var buttons: Array[PlaqueButton] = []
var _shell: Control
var _cards: Array[Control] = []
var _say: Label


func build(shell: Control, met: Dictionary) -> void:
	_shell = shell
	var box := Bits.speech(SPEECH, tr(TITLE), tr("ENCOUNTER_CRYSTAL_LINE"), Vector2(SPEECH.size.x * 0.5, 172),
		Pal.SCAB)
	add_child(box)
	_say = box.get_node(^"Say") as Label
	var offers: Array = met["data"]["offers"]
	var w := offers.size() * (CARD.x + GAP) - GAP
	for i in offers.size():
		_card(offers[i], Vector2(roundf((FIELD_W - w) * 0.5 + i * (CARD.x + GAP)), CARDS_Y))
	if met["done"]:
		_finish(int(met["result"]["index"]), true)


func busy() -> bool:
	return false


func _action(index: int) -> Dictionary:
	for a: Dictionary in _shell.call(&"actions", Trade.ACTION):
		if int(a["params"]["index"]) == index:
			return a
	return {}


func _card(o: Dictionary, at: Vector2) -> void:
	var swap: bool = o["pay"] == Bits.CRYSTAL
	var a := _action(int(o["index"]))
	var why := str(a.get("why_disabled", ""))
	var off := why != ""
	var c := Bits.paper(PAPER, Rect2(at, CARD))
	c.name = "Offer_%d" % o["index"]
	add_child(c)
	_cards.append(c)
	var tone := LevelPaper.shade(OFF_DIM if off else 0.0)
	(c.get_node(^"Sheet") as Control).modulate = tone
	c.add_child(Bits.line(tr("ENCOUNTER_CRYSTAL_OFFER_FMT").format({"n": int(o["index"]) + 1}), Bits.HEAD_PX, Pal.BONE,
		Rect2(24, 17, CARD.x - 48, 22), true))
	for s: Array in [["ENCOUNTER_GIVE", GIVE_X], ["ENCOUNTER_GET", GET_X]]:
		c.add_child(_mid(tr(s[0]), 18, Pal.SCAB_DEEP, float(s[1]), 42.0, 24.0, true))
	var give := Bits.icon(o["pay"], o["pay_crystal"], ICON if swap else ICON * 0.66, Vector2(GIVE_X, 122))
	var got := Bits.icon(Bits.CRYSTAL, o["crystal"], ICON, Vector2(GET_X, 122))
	for t: TextureRect in [give, got]:
		t.modulate = tone
		c.add_child(t)
	var arrow := Control.new()
	arrow.position = Vector2(CARD.x * 0.5, 122)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.draw.connect(func() -> void:
		arrow.draw_rect(Rect2(-20, -4, 24, 8), Pal.SCAB_DEEP)
		arrow.draw_colored_polygon(PackedVector2Array([Vector2(4, -14), Vector2(20, 0), Vector2(4, 14)]), Pal.SCAB_DEEP))
	c.add_child(arrow)
	var n := int(o["amount"])
	var price := Bits.crystals(o["pay_crystal"], n) if swap else Bits.amount(o["pay"], n)
	c.add_child(_mid(price, 26, Pal.INK, GIVE_X, 178.0, 36.0, true))
	c.add_child(_mid(Bits.crystals(o["crystal"], 1), 26, Pal.INK, GET_X, 178.0, 36.0, true))
	c.add_child(Bits.Deal.typed(MachinePanelTray.effect_of(StringName(str(o["crystal"])), &"mech"), 20, Pal.INK,
		Rect2(30, 222, CARD.x - 56, 96)))
	var have := int(Run.crystals.get(StringName(str(o["pay_crystal"])), 0)) if swap \
		else Run.currency_value(StringName(str(o["pay"])))
	var note := tr("ENCOUNTER_HAVE_FMT").format({"n": have})
	if off:
		note = "%s (%s)" % [tr("WHY_" + why.to_upper()), note]
	var l := Bits.line(note, 20, Pal.BLOOD if off else Pal.INK, Rect2(30, 322, CARD.x - 56, 28), off,
		HORIZONTAL_ALIGNMENT_CENTER)
	l.name = "Have"
	c.add_child(l)
	var b := PlaqueButton.make_plain(tr("ACTION_CRYSTAL_TRADE_TAKE"), Vector2(260, 64))
	b.name = "Take"
	b.position = Vector2(roundf((CARD.x - 260) * 0.5), 360)
	b.disabled = off
	b.pressed.connect(take.bind(int(o["index"])))
	c.add_child(b)
	buttons.append(b)


func _mid(s: String, px: int, col: Color, x: float, y: float, h: float, bold: bool) -> Label:
	return Bits.line(s, px, col, Rect2(x - 92, y, 184, h), bold, HORIZONTAL_ALIGNMENT_CENTER)


func take(index: int) -> void:
	if not _shell.call(&"decide", Trade.ACTION, {"index": index}).is_empty():
		_finish(index, false)


func _finish(index: int, still: bool) -> void:
	_say.text = tr("ENCOUNTER_CRYSTAL_DONE")
	for i in _cards.size():
		buttons[i].visible = false
		if i == index:
			(_cards[i].get_node(^"Have") as Control).visible = false
			Bits.stamp(_cards[i], &"undevil_stamp", Rect2(130, 318, 160, 112), still)
		else:
			_cards[i].modulate = LevelPaper.shade(0.55)
