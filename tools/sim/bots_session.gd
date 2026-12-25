# Sesja symulacji z botami petli pietra (scripts/sim/bots/bot_floor.gd): --bot=<profil z sim/boty/>. Reszta jak
# scripts/sim/sim_session.gd (random i idle dzialaja dalej). Do podsumowania zycia dopisuje bot_stats.
extends "res://scripts/sim/sim_session.gd"

const BOT_PATH := "res://scripts/sim/bots/bot_floor.gd"


func _make_bot(bot_name: String, bot_seed: int) -> BotBase:
	var known := super(bot_name, bot_seed)
	if known != null:
		return known
	var bot: BotBase = (load(BOT_PATH) as GDScript).new(bot_seed)
	return bot if bot.call(&"load_profile", bot_name) else null


func _play_lives(bot: BotBase, base_seed: int) -> Dictionary:
	var out := super(bot, base_seed)
	if bool(out["ok"]) and bot.has_method(&"stats"):
		(out["lives"] as Array).back()["bot_stats"] = bot.call(&"stats")
	return out
