# Paser: pełny ekran (ilustracja autora), po lewej Paser za ladą, po prawej pionowe druki wymiany obok siebie.
# Klik w druk = wymiana (crystal_trade_card.gd). Dane i akcje: run.phase.encounter i `crystal_trade_take`
# (encounter_screen.gd).
extends Control

const Card := preload("res://scripts/ui/encounter/crystal_trade_card.gd")
const Trade := preload("res://scripts/systems/encounters/crystal_trade.gd")
const TITLE := "UI_CHOICE_CRYSTAL"
const BG := &"encounter_fence_bg"
const BG_FOCUS := Vector2(0.5, 0.5)
const CARDS_RIGHT := 1884.0
const CARDS_MID := 600.0  # środek druków w pionie
const GAP := 24.0

var buttons: Array[Button] = []
var _shell: Control


func build(shell: Control, met: Dictionary) -> void:
	_shell = shell
	var offers: Array = met["data"]["offers"]
	var step := Card.BOX.x + GAP
	var at := Vector2(CARDS_RIGHT + GAP - offers.size() * step, roundf(CARDS_MID - Card.BOX.y * 0.5))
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
		buttons[i].close(i == index, still)
