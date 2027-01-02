# Kapelan zakladowy (censer_priest): KOLYSZE KADZIELNICA. Idzie bez postojow; dym wisi wokol niego caly czas (smoke_px),
# a co every_s kadzielnica wybija: kazdy ranny stwor w dymie odzyskuje heal_pct zycia, a on sam boss_heal_pct za kazdego
# uleczonego, najwyzej boss_heal_max_pct na raz. Pusty dym nic nie leczy. Bez losowosci.
# Liczby: data/boss_abilities/censer_priest.json. Zdarzenia (boss_ability_fired.ability): censer_swung.
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")
const WAIT := "wait"
const SWING := "swing"
const ABILITY := "censer_swung"
const PERCENT := 100.0
const EPS := 0.0001

var ctx: Dictionary = {}
var cfg: Dictionary = {}
var left_s: float = 0.0
var told: bool = false
## Sekundy od ostatniego wybicia; -1 = jeszcze nie bylo.
var since_s: float = -1.0
var fired: int = 0


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	left_s = float(cfg["every_s"])


func preview() -> Array:
	return [
		{"icon": cfg["icon_smoke"], "text_key": cfg["preview_smoke_text_key"],
			"args": {"every": cfg["every_s"], "pct": cfg["heal_pct"]}},
		{"icon": cfg["icon_boss_heal"], "text_key": cfg["preview_boss_text_key"],
			"args": {"pct": cfg["boss_heal_pct"], "max": cfg["boss_heal_max_pct"]}},
	]


func on_fight_start() -> void:
	left_s = float(cfg["every_s"])
	told = false
	since_s = -1.0
	fired = 0


func tick(dt: float) -> void:
	left_s = maxf(0.0, Clock.down(left_s, dt))
	if since_s >= 0.0:
		since_s = Clock.down(since_s, -dt)
	if left_s <= EPS:
		_swing()
	elif not told and left_s <= float(cfg["lead_s"]):
		told = true
		ctx.announce.call(cfg["warn_text_key"], {"ability": ABILITY, "pct": cfg["heal_pct"], "lead": cfg["lead_s"]},
			left_s)


## Dla UI. phase: wait | swing (zapowiedz), creatures = id stworow, ktore sa teraz w dymie, beat 0–1 = droga do wybicia.
func snapshot() -> Dictionary:
	return {"phase": SWING if told else WAIT, "next_in_s": left_s, "phase_s": cfg["lead_s"] if told else cfg["every_s"],
		"beat": clampf(1.0 - left_s / float(cfg["every_s"]), 0.0, 1.0), "targets": [],
		"creatures": ctx.creatures_near.call(ctx.boss_pos.call(), cfg["smoke_px"]), "smoke_px": cfg["smoke_px"],
		"since_s": since_s, "fired": fired}


func to_dict() -> Dictionary:
	return {"left_s": left_s, "told": told, "since_s": since_s, "fired": fired}


func from_dict(d: Dictionary) -> void:
	left_s = float(d.get("left_s", left_s))
	told = bool(d.get("told", false))
	since_s = float(d.get("since_s", -1.0))
	fired = int(d.get("fired", 0))


# --- wewnetrzne ------------------------------------------------------------------------------------------------

func _swing() -> void:
	told = false
	left_s = float(cfg["every_s"])
	since_s = 0.0
	fired += 1
	var healed: Array = ctx.heal_creatures.call(ctx.boss_pos.call(), cfg["smoke_px"], float(cfg["heal_pct"]) / PERCENT)
	var pct := minf(float(cfg["boss_heal_pct"]) * healed.size(), float(cfg["boss_heal_max_pct"]))
	var back: float = ctx.heal_boss.call(ctx.boss_hp_max.call() * pct / PERCENT) if pct > 0.0 else 0.0
	ctx.emit.call("censer_swung", {"creatures": healed, "boss_healed": back, "smoke_px": cfg["smoke_px"]})
