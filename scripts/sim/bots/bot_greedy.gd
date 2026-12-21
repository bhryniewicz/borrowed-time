# Bot strategii "chciwy" (M9 §7 p. 10, Q-179): wydaje Lata – Pieczecie od pierwszego etapu, Klucz na rok,
# Ostatnia Szansa (reroll ofert demona wypadl 21.12.2026) – i nic nie odklada (BotBase.DEFAULT_YEARS.greedy, gdy
# profil nie ma `years`).
# Profil: sim/boty/chciwy.json (Analityk). Dopoki pliku nie ma – gra trasa krwawego (sim/boty/krwawy.json) z polityka
# Lat chciwego (klucz `years` profilu krwawego pominiety). Logika wspolna: bot_strategy.gd.
extends "res://scripts/sim/bots/bot_strategy.gd"

const PROFILE := "chciwy"
const FALLBACK_PROFILE := "krwawy"


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"greedy"
	if FileAccess.file_exists("res://sim/boty/%s.json" % PROFILE):
		load_profile(PROFILE)
		return
	load_profile(FALLBACK_PROFILE)
	params.erase("years")
	profile = PROFILE
