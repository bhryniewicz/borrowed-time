# Zaklecie automatu bitewnego, ktore trwa na calej sali i co every_s robi swoje (_beat). Wspolny zegar bojki
# (hall_brawl.gd) i wspolnej winy (shared_blame.gd). Stoi w pauzie (BattleReelSystem.tick), konczy sie po czasie albo
# z walka (BattleReelSystem.sync). Zapis zycia: SaveCodec.
extends RefCounted

const END_EXPIRED := "expired"
const END_WAVE := "wave_end"

var left_ticks: int = 0
var every_ticks: int = 0
var next_ticks: int = 0
var value: float = 0.0
var source: String = ""


func active() -> bool:
	return left_ticks > 0


## Pozostaly czas zaklecia ze zrodla `from` (0 = nie trwa).
func left_of(from: StringName) -> int:
	return left_ticks if source == String(from) else 0


func tick() -> void:
	if not active():
		return
	left_ticks -= 1
	next_ticks -= 1
	if next_ticks <= 0:
		next_ticks = every_ticks
		_beat()
	if left_ticks <= 0 and source != "":  # cios mogl skonczyc walke, wtedy stop() juz posprzatal
		_finish(END_EXPIRED)


func stop() -> void:
	if active():
		left_ticks = 0
		_finish(END_WAVE)


## Ponowne rzucenie nie przerywa rytmu: zostaje dluzszy czas i wyzsza wartosc. Zwraca, czy zaklecie juz trwalo.
func _extend(effect: Dictionary, from: StringName) -> bool:
	var extended := active()
	every_ticks = maxi(1, DB.balance.s_to_ticks(float(effect["every_s"])))
	if not extended:
		next_ticks = every_ticks
		value = 0.0
	left_ticks = maxi(left_ticks, DB.balance.s_to_ticks(float(effect["duration_s"])))
	value = maxf(value, float(effect["value"]))
	source = String(from)
	return extended


func _finish(reason: String) -> void:
	var from := source
	source = ""
	_ended(reason, from)


# --- do nadpisania ---------------------------------------------------------------------------------------------

func _beat() -> void:
	pass


func _ended(_reason: String, _from: String) -> void:
	pass


## Bledy danych (DB.validate).
static func validate(effect: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in ["value", "every_s", "duration_s"]:
		if float(effect.get(key, 0.0)) <= 0.0:
			out.append("%s: %s > 0" % [effect.get("type", ""), key])
	return out
