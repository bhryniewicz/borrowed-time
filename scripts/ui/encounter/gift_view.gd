# Dar: pełny ekran z ilustracją osoby (tło i sztandar wg `data.variant`), po prawej jeden druk (gift_card.gd).
# Klik w druk = odbiór, spada stempel. Kto odejdzie bez klikania, i tak dostaje nagrodę (logika). Dane i akcje:
# run.phase.encounter i `gift_take`.
extends Control

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const Card := preload("res://scripts/ui/encounter/gift_card.gd")
const Gift := preload("res://scripts/systems/encounters/gift.gd")
const BG_FMT := "encounter_gift_%s_bg"

var buttons: Array[Control] = []
var _shell: Control


static func bg(met: Dictionary) -> StringName:
	return StringName(BG_FMT % met["data"]["variant"])


static func title(met: Dictionary) -> String:
	return met["data"]["name_key"]


func build(shell: Control, met: Dictionary) -> void:
	_shell = shell
	var d: Dictionary = met["data"]
	var ids: Array = (DB.balance.get_value(Gift.PATH + "variants", []) as Array).map(func(v: Dictionary) -> String:
		return v["id"])
	var card := Card.new(d, Bits.sheet_at(Card.BOX), Bits.text("ENCOUNTER_GIFT_CODE_FMT",
		{"n": ids.find(d["variant"]) + 1}))
	card.pressed.connect(take)
	add_child(card)
	buttons.append(card)
	if met["done"]:
		card.close(true, true)


func busy() -> bool:
	return false


func take() -> void:
	if not _shell.call(&"decide", Gift.ACTION, {}).is_empty():
		buttons[0].call(&"close", true, false)
