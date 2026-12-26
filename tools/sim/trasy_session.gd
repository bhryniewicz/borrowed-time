# Sesja symulacji tras i ofert: jak bots_session.gd, ale bot = trasy_bot.gd, a zmienna BT_SIM_PATCH (JSON) robi
# poprawki TYLKO W PAMIECI: {"keep_offers": ["quartz", ...]} = w puli zostaja tylko te druki obcych firm,
# {"set_offers": {"<id>": {"cost": 40, "effects": [...]}}} = podmienia pola drukow.
extends "res://tools/sim/bots_session.gd"

const TRASY_BOT := "res://tools/sim/trasy_bot.gd"
const PATCH_ENV := "BT_SIM_PATCH"


func _make_bot(bot_name: String, bot_seed: int) -> BotBase:
	_patch()
	var bot: BotBase = (load(TRASY_BOT) as GDScript).new(bot_seed)
	return bot if bot.call(&"load_profile", bot_name) else null


func _patch() -> void:
	if not OS.has_environment(PATCH_ENV):
		return
	var data: Variant = JSON.parse_string(OS.get_environment(PATCH_ENV))
	if not data is Dictionary:
		return
	if data.has("keep_offers"):
		var keep: Array = data["keep_offers"]
		DB.side_deals["offers"] = (DB.side_deals["offers"] as Array).filter(
			func(o: Dictionary) -> bool: return keep.has(str(o["id"])))
		print("patch: offers %d" % (DB.side_deals["offers"] as Array).size())
	for o: Dictionary in DB.side_deals["offers"]:
		var id := str(o["id"])
		if data.has("set_offers") and data["set_offers"].has(id):
			o.merge(data["set_offers"][id], true)
			print("patch: set %s" % id)
