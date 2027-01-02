# Aniol Siarki (angel_sulphur): CHMURA SIARKI. Cykl: WAIT (idzie) -> LEAD (staje, cele juz wybrane) -> w tym miejscu
# zostaje chmura na cloud_s, a on idzie dalej. Maszyny w cloud_px pracuja wolniej o slow_pct. Dowolne zaklecie gracza
# w LEAD albo przy wiszacej chmurze spala siarke: Maszyny wracaja od razu, a boss przez burn_s dostaje wiecej obrazen.
# pause_to_burn: w LEAD walka i zegar stoja (ctx.hold), az poleci zaklecie albo gracz odpusci (boss_pass); gdy nie ma
# czym zareagowac, postoju nie ma. Bez Maszyny w cloud_px czeka. Bez losowosci.
# Liczby: data/boss_abilities/angel_sulphur.json. Zdarzenia (boss_ability_fired.ability): sulphur_cloud, sulphur_burned.
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")
const WAIT := "wait"
const LEAD := "lead"
const ABILITY := "sulphur_cloud"
const BURNED := "sulphur_burned"
const PCT := 100.0
const EPS := 0.0001

var ctx: Dictionary = {}
var cfg: Dictionary = {}
var phase: String = WAIT
var left_s: float = 0.0
## Maszyny w zapowiedzi, a potem spowolnione przez wiszaca chmure.
var targets: Array = []
## Miejsce zapowiadanej albo wiszacej chmury.
var at: Vector2 = Vector2.ZERO
## Ile jeszcze wisi chmura i ile jeszcze boss jest przypalony; 0 = nie.
var cloud_left: float = 0.0
var burn_left: float = 0.0
var fired: int = 0
var burned: int = 0


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	left_s = float(cfg["every_s"])


func preview() -> Array:
	return [
		{"icon": cfg["icon_cloud"], "text_key": cfg["preview_cloud_text_key"],
			"args": {"every": float(cfg["every_s"]) + float(cfg["lead_s"]), "lead": cfg["lead_s"],
				"pct": roundi(float(cfg["slow_pct"]) * PCT), "s": cfg["cloud_s"]}},
		{"icon": cfg["icon_burn"], "text_key": cfg["preview_burn_text_key"],
			"args": {"pct": _burn_pct(), "s": cfg["burn_s"]}},
	]


func on_fight_start() -> void:
	phase = WAIT
	left_s = float(cfg["every_s"])
	targets = []
	cloud_left = 0.0
	burn_left = 0.0
	fired = 0
	burned = 0


func tick(dt: float) -> void:
	left_s = maxf(0.0, Clock.down(left_s, dt))
	burn_left = maxf(0.0, Clock.down(burn_left, dt))
	if cloud_left > 0.0:
		cloud_left = maxf(0.0, Clock.down(cloud_left, dt))
		if cloud_left <= EPS:
			targets = []
	if left_s > EPS:
		return
	if phase == LEAD:
		_release()
	else:
		_heat()


## Zaklecie spala siarke, takze zanim sie rozejdzie.
func on_spell_cast(_p: Dictionary) -> void:
	if phase == LEAD or cloud_left > 0.0:
		_burn()


## Skonczyly sie Dusze i nie ma gotowej komory: walka rusza sama.
func on_reels_spun(_p: Dictionary) -> void:
	if phase == LEAD and not _can_burn():
		ctx.unhold.call()


## Postoj bez ekranu (hub): rzuca gotowa komore; {} = odpuszcza.
func hold_action() -> Dictionary:
	var spell := _ready_spell()
	return {"id": "battle_cast", "params": {"spell": spell}} if phase == LEAD and spell != "" else {}


## Dla UI. cloud = {x, y} zapowiadanej albo wiszacej chmury ({} = nie ma), targets = Maszyny w niej, waiting = gotowy,
## czeka na Maszyne w zasiegu.
func snapshot() -> Dictionary:
	var on := phase == LEAD or cloud_left > 0.0
	return {"phase": phase, "next_in_s": left_s, "phase_s": cfg["lead_s"] if phase == LEAD else cfg["every_s"],
		"waiting": phase == WAIT and left_s <= EPS, "targets": targets.duplicate() if on else [],
		"cloud": {"x": at.x, "y": at.y} if on else {}, "cloud_px": cfg["cloud_px"], "cloud_left_s": cloud_left,
		"cloud_s": cfg["cloud_s"], "burn_left_s": burn_left, "burn_pct": _burn_pct(), "fired": fired, "burned": burned}


func to_dict() -> Dictionary:
	return {"phase": phase, "left_s": left_s, "targets": targets.duplicate(), "x": at.x, "y": at.y,
		"cloud_left": cloud_left, "burn_left": burn_left, "fired": fired, "burned": burned}


func from_dict(d: Dictionary) -> void:
	phase = str(d.get("phase", phase))
	left_s = float(d.get("left_s", left_s))
	targets = Array(d.get("targets", [])).map(func(id: Variant) -> int: return int(id))
	at = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	cloud_left = float(d.get("cloud_left", 0.0))
	burn_left = float(d.get("burn_left", 0.0))
	fired = int(d.get("fired", 0))
	burned = int(d.get("burned", 0))


# --- wewnetrzne ------------------------------------------------------------------------------------------------

func _heat() -> void:
	var from: Vector2 = ctx.boss_pos.call()
	var hit := _machines_near(from)
	if hit.is_empty():
		return
	phase = LEAD
	left_s = float(cfg["lead_s"])
	at = from
	targets = hit
	ctx.set_boss_speed_mult.call(0.0, left_s)
	ctx.announce.call(cfg["warn_text_key"], {"ability": ABILITY, "count": hit.size(), "lead": cfg["lead_s"],
		"pct": roundi(float(cfg["slow_pct"]) * PCT), "s": cfg["cloud_s"]}, left_s)
	if bool(cfg["pause_to_burn"]) and _can_burn():
		ctx.hold.call()


func _release() -> void:
	phase = WAIT
	left_s = float(cfg["every_s"])
	cloud_left = float(cfg["cloud_s"])
	fired += 1
	targets = targets.filter(func(id: int) -> bool:
		return ctx.slow_machine.call(id, float(cfg["slow_pct"]), cloud_left))
	ctx.emit.call(ABILITY, {"machines": targets.duplicate(), "duration_s": cloud_left, "x": at.x, "y": at.y})


func _burn() -> void:
	var early := phase == LEAD
	if early:
		ctx.unhold.call()
		ctx.cancel_announce.call(ABILITY)
		ctx.set_boss_speed_mult.call(1.0, 0.0)
	else:
		for id: int in targets:
			ctx.restore_machine.call(id)
	phase = WAIT
	left_s = float(cfg["every_s"])
	cloud_left = 0.0
	burn_left = float(cfg["burn_s"])
	burned += 1
	ctx.set_damage_taken_mult.call(float(cfg["burn_taken_mult"]), burn_left)
	ctx.emit.call(BURNED, {"machines": targets.duplicate(), "early": early, "duration_s": burn_left, "x": at.x,
		"y": at.y})
	targets = []


func _machines_near(from: Vector2) -> Array:
	if not from.is_finite():
		return []
	return ctx.machines.call().filter(func(m: Dictionary) -> bool:
		return m["alive"] and from.distance_to(Vector2(m["x"], m["y"])) <= float(cfg["cloud_px"])).map(
			func(m: Dictionary) -> int: return int(m["index"]))


func _can_burn() -> bool:
	return _ready_spell() != "" or bool(ctx.can_spin.call())


## Pierwsza gotowa komora automatu bojowego ("" = zadna).
func _ready_spell() -> String:
	for c: Dictionary in ctx.chambers.call():
		if bool(c["ready"]):
			return str(c["id"])
	return ""


func _burn_pct() -> int:
	return roundi((float(cfg["burn_taken_mult"]) - 1.0) * PCT)
