# Paser: pełny ekran (ilustracja autora), po lewej Paser za ladą, po prawej trzy druki wymiany obok siebie.
# Klik w druk = wymiana (crystal_trade_card.gd). Dane i akcje: run.phase.encounter i `crystal_trade_take`
# (encounter_screen.gd).
extends Control

const Card := preload("res://scripts/ui/encounter/crystal_trade_card.gd")
const Trade := preload("res://scripts/systems/encounters/crystal_trade.gd")
const TITLE := "UI_CHOICE_CRYSTAL"
const BG := &"encounter_fence_bg"

var buttons: Array[Control] = []
var bg_zoom := 1.2  # tło przesunięte w lewo: latarnia mieści się obok druków
var _shell: Control


static func bg(_met: Dictionary) -> StringName:
	return BG


static func title(_met: Dictionary) -> String:
	return TITLE


func build(shell: Control, met: Dictionary) -> void:
	_shell = shell
	var offers: Array = met["data"]["offers"]
	var gap := Card.Bits.TRADE_GAP
	var step := Card.BOX.x + gap
	var row := Vector2(offers.size() * step - gap, Card.BOX.y)
	var at := Card.Bits.sheet_at(row, Card.Bits.TRADE_MID, Card.Bits.TRADE_RIGHT)
	var met_no := Run.phase.depth * offers.size()  # na innym piętrze inne opisy
	for i in offers.size():
		var o: Dictionary = offers[i]
		var card := Card.new(o, at + Vector2(i * step, 0), not _can(int(o["index"])), met_no + i)
		card.pressed.connect(take.bind(i))
		add_child(card)
		buttons.append(card)
	if met["done"]:
		_finish(int(met["result"]["index"]), true)


func busy() -> bool:
	return false


func _can(index: int) -> bool:
	return _shell.call(&"actions", Trade.ACTION).any(func(a: Dictionary) -> bool:
		return int(a["params"]["index"]) == index and bool(a["enabled"]))


func take(index: int) -> void:
	if not _shell.call(&"decide", Trade.ACTION, {"index": index}).is_empty():
		_finish(index, false)


func _finish(index: int, still: bool) -> void:
	for i in buttons.size():
		buttons[i].call(&"close", i == index, still)
