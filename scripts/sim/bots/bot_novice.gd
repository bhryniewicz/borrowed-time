# Bot "nowicjusz" (bot_novice.gd) (Analityk, M12 / Q-134, Q-225): gra sensownie (trasa i polityki pol-na-pol), ale
# jak czlowiek
# – z opoznieniami i bledami. Po kazdej "turze" (wszystkie kroki: kladzenie ofiar, Lada, Stol, Ocaleni, Trofea,
# Koperty, drzewko) czeka losowo delay_min_s–delay_max_s kroków petli (1 krok = 1 s; liczone krokami, nie czasem
# zycia – w pauzie tez mija). W turze z szansa error_rate kladzie jedna ofiare na losowej legalnej Maszynie
# (zla trasa). Nakladki Lat (Kajdany, Scena, koniec gry) – bez opoznienia (gra stoi, opoznienie nic nie kosztuje).
# Parametry: sim/boty/nowicjusz.json → klucz "novice" {delay_min_s, delay_max_s, error_rate}; reszta jak pol-na-pol.
# Liczby zachowania, nie balansu (bot nie czyta systemow).
extends "res://scripts/sim/bots/bot_strategy.gd"

const PROFILE := "nowicjusz"
const FALLBACK_PROFILE := "pol-na-pol"

var _step_n: int = 0
var _next_turn: int = 0
var _acting: bool = true
var _errors: int = 0


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"novice"
	if FileAccess.file_exists("res://sim/boty/%s.json" % PROFILE):
		load_profile(PROFILE)
		return
	load_profile(FALLBACK_PROFILE)
	profile = PROFILE


func _novice() -> Dictionary:
	var n: Variant = params.get("novice", {})
	return n if n is Dictionary else {}


func step() -> void:
	_step_n += 1
	_acting = _step_n >= _next_turn
	if not _acting:
		return
	var nv := _novice()
	var lo := maxf(0.0, float(nv.get("delay_min_s", 2.0)))
	var hi := maxf(lo, float(nv.get("delay_max_s", 6.0)))
	_next_turn = _step_n + maxi(1, int(round(rng.randf_range(lo, hi))))
	if rng.randf() < float(nv.get("error_rate", 0.0)):
		var acts := legal_of(&"place_victim")
		if not acts.is_empty():
			_errors += 1
			_try(acts[rng.randi_range(0, acts.size() - 1)])
	super.step()


func envelope_step() -> void:
	if _acting:
		super.envelope_step()


func economy_step() -> void:
	if _acting:
		super.economy_step()


func schematic_step() -> void:
	if _acting:
		super.schematic_step()


func helper_step() -> void:
	if _acting:
		super.helper_step()


func trophy_step() -> void:
	if _acting:
		super.trophy_step()


func upgrade_step() -> int:
	if _acting:
		return super.upgrade_step()
	return 0
