# Walka z wybranym losowym bossem dla testow umiejetnosci: jedna horda, duzo zycia, prawdziwe Maszyny i drogi.
extends RefCounted

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const HP := 100000


static func start(boss: String, overrides: Dictionary = {}, count: int = 1) -> void:
	var plans := [[{"kind": "horde", "count": count}], [{"kind": "wave", "count": 1}]]
	Flow.start({"phase.paths.enabled": true, "phase.boss.mini_hp": HP, "phase.floor_time_s.min": 600,
		"phase.floor_time_s.max": 600}.merged(overrides, true), plans)
	Run.phase.bosses.floor_id = boss
	Run.phase.ability.prepare(Run.phase.ability_boss())


## false = nie doszlo do walki.
static func fight(boss: String, overrides: Dictionary = {}, count: int = 1) -> bool:
	start(boss, overrides, count)
	var ok := Flow.until(PhaseSystem.HORDE)
	GameAPI.advance(1)
	return ok


static func json() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]


static func state() -> Dictionary:
	return json()["state"]


static func boss() -> VictimSystem.VictimInst:
	return Run.phase.ability.ctx.victim()


## Tickuje, az pole stanu ma te wartosc.
static func until_state(field: String, value: Variant, max_s: float = 60.0) -> bool:
	for i in DB.balance.s_to_ticks(max_s):
		if state()[field] == value:
			return true
		GameAPI.advance(1)
	return false


## Bledy tekstow zapowiedzi przed PLAY: brak klucza, niewypelnione pole, „.0”, brak ikony.
static func text_errors(rows: Array) -> Array[String]:
	var manifest := FileAccess.get_file_as_string("res://data/assets.json")
	var out: Array[String] = []
	for p: Dictionary in rows:
		var key := str(p["text_key"])
		var text := TranslationServer.translate(key).format(
			(load("res://scripts/ui/boss_fx/_preview.gd") as GDScript).call(&"whole", p["args"]))
		if text == key or text.contains("{") or text.contains(".0"):
			out.append(text)
		if p.has("icon") and not manifest.contains('"%s"' % p["icon"]):
			out.append(str(p["icon"]))
	return out
