extends GutTest
# M8 §12 (headless): bot krwawy z polityka Kopert kupuje i domyka stol (gra nie stoi w pauzie), ten sam seed →
# identyczny dziennik (strumien envelopes); pelne zycie z Drobnym Drukiem.

const TMP := preload("res://tests/tmp_paths.gd")

const Fx := preload("res://tests/fixtures/envelope_fixtures.gd")
const BotBloody := preload("res://scripts/sim/bots/bot_bloody.gd")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()


func after_each() -> void:
	EventBus.disable_log()
	if Run.is_alive:
		GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	DB.reset_overrides()
	Meta.reset()


func _life(seed: int, path: String) -> Dictionary:
	Meta.reset()
	# D240 fala 2: dlugosc dymku zalezy od dlugosci tekstu – kwestia przeniesiona (carried) z poprzedniego zycia
	# zmienia kolejke demona; czyscimy ja, zeby porownanie a/b nie zalezalo od poprzednika.
	if Run.demon != null:
		Run.demon.clear()
	EventBus.enable_log(path)
	GameAPI.start_life({"seed": seed})
	var bot: BotBase = BotBloody.new(seed)
	GameAPI.max_ticks = DB.balance.s_to_ticks(1200.0)
	while Run.is_alive:
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		if Run.is_alive:
			bot.years_step()
			bot.step()
			bot.envelope_step()
			bot.economy_step()
	EventBus.disable_log()
	return GameAPI.last_summary


func test_gambler_bot_buys_and_closes_table() -> void:
	Meta.scars = 0
	var s := _life(7, TMP.path("m8_a.jsonl"))
	assert_gt(int((s.get("envelopes_opened", {}) as Dictionary).values().reduce(
		func(a: int, b: Variant) -> int: return a + int(b), 0)), 0, "bot otwiera Koperty")
	assert_false(Hourglass.is_paused(), "stół domknięty")


func test_determinism_m8() -> void:
	# Rozgrzewka: dymki przeniesione (carried) z poprzedniego zycia trafiaja po life_started – a i b musza dziedziczyc
	# po takim samym zyciu (Z07/Z09 zmienily przebieg, pierwsze zycie konczylo sie inna kolejka kwestii).
	_life(8, TMP.path("m8_warm.jsonl"))
	_life(8, TMP.path("m8_a.jsonl"))
	_life(8, TMP.path("m8_b.jsonl"))
	# Od life_started (wczesniejsze linie to dymki przeniesione z poprzedniego zycia – carried).
	var a := _from_start(FileAccess.get_file_as_string(TMP.path("m8_a.jsonl")))
	var b := _from_start(FileAccess.get_file_as_string(TMP.path("m8_b.jsonl")))
	assert_gt(a.length(), 0)
	assert_true(a.contains("envelope_torn"), "Koperty w dzienniku")
	assert_eq(a.hash(), b.hash(), "ten sam seed → ten sam JSONL")


static func _from_start(t: String) -> String:
	var i := t.find("\"e\":\"life_started\"")
	return t.substr(t.rfind("\n", i) + 1) if i >= 0 else t
