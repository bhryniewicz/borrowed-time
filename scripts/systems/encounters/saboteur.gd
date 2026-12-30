# Sabotazysta (zly event `saboteur`, tylko pod „?”). KONCEPT (autor 30.12.2026): ma uszkadzac Maszyne; mechaniki
# jeszcze nie ma, wiec jest sama historia, wpis i potwierdzenie encounter_accept. Nic w stanie gry sie nie zmienia.
extends RefCounted

const Bad := preload("res://scripts/systems/encounters/bad_event.gd")
const ID := "saboteur"
const PENALTY := "none"


static func possible() -> bool:
	return true


static func draw() -> Dictionary:
	return Bad.content(ID, {"kind": PENALTY})


static func actions(data: Dictionary) -> Array[Dictionary]:
	return Bad.actions_for(data)


static func decide(data: Dictionary, params: Dictionary) -> Dictionary:
	return Bad.settle(ID, data, bool(params.get("pay", false)))


static func validate(where: String, keys: Dictionary) -> Array[String]:
	return Bad.check(ID, where, keys)
