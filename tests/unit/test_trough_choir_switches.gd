extends GutTest
# P-099 pkt 3 / P-100 A (przelaczniki do pomiaru Analityka, domyslnie wylaczone):
# (1) survivors.choir_network_pct – dochod Choru × (1 + x × liczba glow w Chorze); 0 = bez zmian.
# (2) akcje Koryta trough_pick / trough_deepen (tylko przy trough.enabled).
# (3) BotBase.trough_step() – polityka params.trough (auto/time/frenzy/trophy, deepen).

const PCT: float = 0.1
const MEMBERS: int = 5


class TroughBot extends BotBase:
	var params: Dictionary = {}


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _start() -> void:
	GameAPI.start_life({"seed": 100})


func _fill_choir(n: int) -> void:
	for i in n:
		var s := SurvivorSystem.SurvivorInst.new()
		s.id = 900 + i
		Run.survivors.choir.append(s)


func _ids(id: StringName) -> Array[Dictionary]:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == id)


## Pelne Koryto jednym zabojstwem (fill_kill = pojemnosc I).
func _open_offer() -> void:
	DB.balance.override("trough.fill_kill", float(Run.trough.cap()))
	Run.trough.on_kill()
	assert_true(Run.trough.offered, "oferta otwarta")


# --- (1) siec Choru ---

func test_network_default_zero() -> void:
	assert_eq(float(DB.balance.get_value("survivors.choir_network_pct", -1.0)), 0.0, "kanon K2: 0")
	_start()
	_fill_choir(MEMBERS)
	assert_eq(Run.survivors.network_mult(), 1.0, "0 -> mnoznik 1")
	var base := float(DB.balance.get_value("survivors.choir_income", 0)) * Run.effects.stat(&"choir_income_mult")
	assert_almost_eq(Run.survivors.member_income(SurvivorSystem.KIND_COMMON), base, 0.0001)


func test_network_on_scales_income() -> void:
	_start()
	_fill_choir(MEMBERS)
	var off := Run.survivors.income()
	DB.balance.override("survivors.choir_network_pct", PCT)
	var mult := 1.0 + PCT * MEMBERS
	assert_almost_eq(Run.survivors.network_mult(), mult, 0.0001)
	var raw := float(DB.balance.get_value("survivors.choir_income", 0)) * MEMBERS \
		* Run.effects.stat(&"choir_income_mult") * mult
	var step := float(DB.balance.get_value("resolve.round_to", 1))
	var want := int(floorf(raw / step + ResolveSystem.EPS) * step) if step > 0.0 else floori(raw)
	assert_eq(Run.survivors.income(), want, "Σ × (1 + x × glowy), potem zaokraglenie")
	assert_gt(Run.survivors.income(), off)
	assert_almost_eq(float(Run.survivors.to_json()["network_mult"]), mult, 0.0001, "snapshot run.choir")


func test_network_cli_override_parses() -> void:
	assert_eq(Balance.parse_cli_value("0.1"), 0.1, "--override=survivors.choir_network_pct=0.1")


# --- (2) akcje Koryta ---

func test_trough_actions_absent_when_disabled() -> void:
	_start()
	assert_eq(_ids(&"trough_deepen").size(), 0, "wylaczone – brak akcji")
	assert_eq(_ids(&"trough_pick").size(), 0)
	var r := GameAPI.decide({"id": "trough_deepen", "params": {}})
	assert_false(bool(r["ok"]))
	assert_eq(r["reason"], "not_available")


func test_trough_deepen_action() -> void:
	DB.balance.override("trough.enabled", true)
	_start()
	var d := _ids(&"trough_deepen")
	assert_eq(d.size(), 1)
	var price := Run.trough.deepen_price()
	assert_eq(int(d[0]["cost"]["blood"]), price)
	assert_eq(d[0]["kind"], TroughSystem.KIND)
	if Run.blood < price:
		assert_false(bool(d[0]["enabled"]))
		assert_eq(d[0]["why_disabled"], TroughSystem.WHY_NO_BLOOD)
	Run.earn(&"blood", price, &"test")
	var r := GameAPI.decide({"id": "trough_deepen", "params": {}})
	assert_true(bool(r["ok"]), str(r))
	assert_eq(Run.trough.level, 1)
	assert_eq(int(r["result"]["level"]), 1)


func test_trough_pick_only_with_offer() -> void:
	DB.balance.override("trough.enabled", true)
	_start()
	assert_eq(_ids(&"trough_pick").size(), 0, "bez oferty – brak trough_pick")
	_open_offer()
	var picks := _ids(&"trough_pick")
	assert_eq(picks.size(), Run.trough.options().size(), "po jednej na opcje")
	var dp := _ids(&"trough_deepen")
	assert_false(bool(dp[0]["enabled"]), "oferta otwarta – deepen zablokowany")
	assert_eq(dp[0]["why_disabled"], TroughSystem.WHY_OFFER_OPEN)
	var r := GameAPI.decide({"id": "trough_pick", "params": {"option": "frenzy"}})
	assert_true(bool(r["ok"]), str(r))
	assert_eq(r["result"]["option"], "frenzy")
	assert_true(Run.trough.frenzy_active())
	assert_false(Run.trough.offered)
	assert_eq(_ids(&"trough_pick").size(), 0, "po wyborze oferta zamknieta")


# --- (3) bot ---

func test_bot_auto_picks_time_when_low_sand() -> void:
	DB.balance.override("trough.enabled", true)
	_start()
	var bot := TroughBot.new(1)
	bot.cache_reads = false
	_open_offer()
	Hourglass.remove_sand(Run.sand_ticks - DB.balance.s_to_ticks(60.0), &"debug")
	bot.trough_step()
	assert_false(Run.trough.offered)
	assert_eq(int(Run.trough.picks.get("time", 0)), 1, "auto: piasek < 120 s -> time")


func test_bot_auto_picks_frenzy_and_deepens() -> void:
	DB.balance.override("trough.enabled", true)
	_start()
	var bot := TroughBot.new(1)
	bot.cache_reads = false
	Hourglass.add_sand(DB.balance.s_to_ticks(300.0), &"debug")
	_open_offer()
	var price := Run.trough.deepen_price()
	Run.earn(&"blood", price + int(BotBase.TROUGH_DEFAULT["deepen_blood_margin"]), &"test")
	bot.trough_step()
	assert_eq(int(Run.trough.picks.get("frenzy", 0)), 1, "auto: piasek >= 120 s -> frenzy")
	assert_eq(Run.trough.level, 1, "deepen: Krew >= cena + 50")


func test_bot_policy_trophy_no_deepen() -> void:
	DB.balance.override("trough.enabled", true)
	_start()
	var bot := TroughBot.new(1)
	bot.cache_reads = false
	bot.params = {"trough": {"pick": "trophy", "deepen": false}}
	_open_offer()
	Run.earn(&"blood", Run.trough.deepen_price() * 10, &"test")
	bot.trough_step()
	assert_eq(int(Run.trough.picks.get("trophy", 0)), 1)
	assert_eq(Run.trough.level, 0, "deepen false – nie kupuje")


func test_bot_noop_when_disabled() -> void:
	_start()
	var bot := TroughBot.new(1)
	bot.cache_reads = false
	var n := EventBus.emitted
	bot.trough_step()
	assert_eq(EventBus.emitted, n, "wylaczone Koryto – zadnej akcji")
