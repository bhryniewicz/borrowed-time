# Dym na sali (Czyszczenie ogolne, zaklecie cleanup automatu bitewnego, 26.12.2026). Efekt enemies_smoke_timed
# {value, slow, every_s, duration_s}: przez duration_s kazdy stwor na sali – takze ten, ktory dopiero wejdzie –
# idzie i bije wolniej o slow, a co every_s traci value × every_s punktow zycia (razy pietro i stan stwora). value to
# obrazenia na sekunde, wiec dluzszy dym (silniejsze rzucenie) zadaje ich wiecej. Bossa zostawia z 1 punktem.
# Spowolnienie liczy sie jak Zegar Pokuty: dziala najsilniejsze (TrapSystem.slow). Stoi w pauzie.
# Koniec: czas albo wyjscie z trybu battle (BattleReelSystem.sync). Zdarzenia: hall_smoke_started, hall_smoke_ended,
# kazdy ubytek zycia to trap_hit z effect = spell:<id>. Stan = pole BattleReelSystem.smoke (zapis zycia: SaveCodec).
extends RefCounted

const EFFECT: StringName = &"enemies_smoke_timed"
const END_EXPIRED := "expired"
const END_WAVE := "wave_end"

var left_ticks: int = 0
var every_ticks: int = 0
## Do nastepnego ubytku zycia.
var next_ticks: int = 0
var dps: float = 0.0
var slow_pct: float = 0.0
var source: String = ""


func active() -> bool:
	return left_ticks > 0


## Spowolnienie sali (0 = dymu nie ma).
func slow() -> float:
	return slow_pct if active() else 0.0


## Pozostaly czas dymu ze zrodla `from` (0 = nie trwa).
func left_of(from: StringName) -> int:
	return left_ticks if source == String(from) else 0


## Ponowne rzucenie w trakcie nie przerywa rytmu: zostaje dluzszy czas i wyzsze liczby. false = poza walka.
func start(effect: Dictionary, from: StringName) -> bool:
	if not BattleReelSystem.active():
		return false
	var extended := active()
	if not extended:
		dps = 0.0
		slow_pct = 0.0
	every_ticks = maxi(1, DB.balance.s_to_ticks(float(effect["every_s"])))
	if not extended:
		next_ticks = every_ticks
	left_ticks = maxi(left_ticks, DB.balance.s_to_ticks(float(effect["duration_s"])))
	dps = maxf(dps, float(effect["value"]))
	slow_pct = maxf(slow_pct, float(effect["slow"]))
	source = String(from)
	EventBus.emit(&"hall_smoke_started", {"duration_s": DB.balance.ticks_to_s(left_ticks), "dps": dps,
		"slow_pct": slow_pct, "extended": extended, "source": source})
	return true


func tick() -> void:
	if not active():
		return
	left_ticks -= 1
	next_ticks -= 1
	if next_ticks <= 0:
		next_ticks = every_ticks
		_bite()
	if not active():
		_end(END_EXPIRED)


func stop() -> void:
	if active():
		left_ticks = 0
		_end(END_WAVE)


## Snapshot battle_reels.smoke.
func to_json() -> Dictionary:
	return {"active": active(), "left_s": DB.balance.ticks_to_s(left_ticks), "dps": dps if active() else 0.0,
		"slow_pct": slow(), "source": source}


func _bite() -> void:
	var amount := dps * DB.balance.ticks_to_s(every_ticks) * TrapSystem.depth_mult()
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if v.boss == &"" or v.hp > 1.0:  # boss na ostatnim punkcie czeka na pulapke
			Run.traps.hurt(v, amount, null, StringName(source))


func _end(reason: String) -> void:
	EventBus.emit(&"hall_smoke_ended", {"reason": reason, "source": source})


## Bledy danych (DB.validate).
static func validate(effect: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in ["value", "every_s", "duration_s"]:
		if float(effect.get(key, 0.0)) <= 0.0:
			out.append("enemies_smoke_timed: %s > 0" % key)
	var part := float(effect.get("slow", -1.0))
	if part < 0.0 or part >= 1.0:
		out.append("enemies_smoke_timed: slow od 0 do mniej niz 1")
	return out
