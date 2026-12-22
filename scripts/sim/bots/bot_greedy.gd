# Bot strategii "chciwy". Profil: sim/boty/chciwy.json (Analityk). Bez pliku gra trasa krwawego (sim/boty/krwawy.json) –
# po usunieciu Lat (22.12.2026) nie ma wlasnej polityki. Logika wspolna: bot_strategy.gd.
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
