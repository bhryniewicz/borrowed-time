# WZORZEC umiejetnosci bossa (gra go nie laduje). Skopiuj jako <id bossa>.gd, a liczby jako
# data/boss_abilities/<id>.json.
# Co every_s zapowiada na lead_s przed skutkiem, ze wylaczy najdrozsza Maszyne na disable_s; ponizej rage_pct zycia
# raz przyspiesza. Przy Maszynie kradnie steal_s z zegara.
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")

var ctx: Dictionary = {}
var cfg: Dictionary = {}
## Stan (typy proste): to, co trafia do to_dict / from_dict.
var wait_s: float = 0.0
var lead_s: float = 0.0
var raged: bool = false


## Przed walka, tylko odczyt – takze po wczytaniu zapisu.
func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	wait_s = float(cfg["every_s"])


## Wszystko, co boss zrobi, z liczbami – gracz widzi to przed PLAY.
func preview() -> Array:
	return [
		{"icon": cfg["icon_disable"], "text_key": cfg["disable_text_key"],
			"args": {"every": cfg["every_s"], "s": cfg["disable_s"]}},
		{"icon": cfg["icon_steal"], "text_key": cfg["steal_text_key"], "args": {"s": cfg["steal_s"]}},
		{"icon": cfg["icon_rage"], "text_key": cfg["rage_text_key"], "args": {"pct": cfg["rage_pct"]}},
	]


func on_fight_start() -> void:
	wait_s = float(cfg["every_s"])


func tick(dt: float) -> void:
	if lead_s > 0.0:
		lead_s = Clock.down(lead_s, dt)
		if lead_s <= 0.0:
			_disable()
		return
	wait_s = Clock.down(wait_s, dt)
	if wait_s <= 0.0:
		wait_s = float(cfg["every_s"])
		lead_s = float(cfg["lead_s"])
		ctx.announce.call(cfg["disable_text_key"], {"ability": "disable", "s": cfg["disable_s"]}, lead_s)


func on_hp_changed(hp: float, hp_max: float) -> void:
	if not raged and hp < hp_max * float(cfg["rage_pct"]):
		raged = true
		ctx.set_boss_speed_mult.call(cfg["rage_speed_mult"], cfg["rage_s"])
		ctx.emit.call("rage", {"mult": cfg["rage_speed_mult"], "duration_s": cfg["rage_s"]})


func on_boss_reached_machine(machine: int) -> void:
	var lost: float = ctx.steal_time.call(cfg["steal_s"])
	ctx.emit.call("steal", {"machine": machine, "lost_s": lost})


func on_fight_end(_won: bool) -> void:
	lead_s = 0.0


## Stan dla UI (run.phase.boss.ability.state).
func snapshot() -> Dictionary:
	return {"next_s": lead_s if lead_s > 0.0 else wait_s, "charging": lead_s > 0.0, "raged": raged}


func to_dict() -> Dictionary:
	return {"wait_s": wait_s, "lead_s": lead_s, "raged": raged}


func from_dict(d: Dictionary) -> void:
	wait_s = float(d.get("wait_s", wait_s))
	lead_s = float(d.get("lead_s", 0.0))
	raged = bool(d.get("raged", false))


func _disable() -> void:
	var best: Dictionary = {}
	for m: Dictionary in ctx.machines.call():
		if m["alive"] and (best.is_empty() or m["cost"] > best["cost"]):
			best = m
	if best.is_empty():
		return
	var done: bool = ctx.disable_machine.call(best["index"], cfg["disable_s"])
	ctx.emit.call("disable", {"machine": best["index"], "duration_s": cfg["disable_s"], "applied": done})
