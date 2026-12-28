# Glowny destylator (boss losowy nr 5) – KOLBA. Co every_s zapowiada na lead_s, z czego sie napije: najpelniejsza
# komora automatu bojowego (najwiecej have / need, remis = pierwsza; gotowa tez), a gdy wszystkie sa puste – Dusze.
# Ladunki ida do kolby. Zaklecie rzucone z zapowiedzianej komory przed czasem = zakrztuszenie, lyk przepada.
# Pelna kolba: przez brew_s warzy; break_pct zycia obrazen w tym oknie ja rozbija, inaczej leczy sie o heal_pct.
# pause_to_choke: gdy wskaze komore, a gracz ma czym zareagowac, walka i zegar stoja (ctx.hold), az zaklecie z niej
# poleci albo gracz odpusci (boss_pass); dopiero potem leci lead_s.
# Tak czy tak kolba jest potem pusta. Drobna cecha: im pelniejsza kolba, tym wolniej idzie (do slow_full_pct).
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")
const IDLE := "idle"
const WAIT := "wait"
const AIM := "aim"
const BREW := "brew"
const CHAMBER := "chamber"
const SOULS := "souls"
const SPELL_NAME := "UI_SPELL_%s_NAME"
const PCT := 100.0

var ctx: Dictionary = {}
var cfg: Dictionary = {}
var phase: String = IDLE
## Do konca biezacego etapu.
var left_s: float = 0.0
## Zapowiedziany lyk: {kind, index, id} ({} = nie ma).
var target: Dictionary = {}
var flask: int = 0
## Obrazenia w oknie warzenia i zycie przy ostatnim odczycie.
var dealt: float = 0.0
var last_hp: float = 0.0


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func preview() -> Array:
	return [
		{"icon": cfg["icon_sip"], "text_key": cfg["preview_sip_key"],
			"args": {"every": int(cfg["every_s"]) + int(cfg["lead_s"]), "lead": int(cfg["lead_s"])}},
		{"icon": cfg["icon_souls"], "text_key": cfg["preview_souls_key"],
			"args": {"souls": int(cfg["souls_max"]), "per": int(cfg["souls_per_charge"])}},
		{"icon": cfg["icon_choke"], "text_key": cfg["preview_choke_key"], "args": {}},
		{"icon": cfg["icon_brew"], "text_key": cfg["preview_brew_key"],
			"args": {"max": _flask_max(), "s": int(cfg["brew_s"]), "heal": _pct("heal_pct"),
				"dmg": _pct("break_pct")}},
		{"icon": cfg["icon_slow"], "text_key": cfg["preview_slow_key"], "args": {"pct": _pct("slow_full_pct")}},
	]


func on_fight_start() -> void:
	flask = 0
	dealt = 0.0
	last_hp = ctx.boss_hp.call()
	_wait(float(cfg["first_every_s"]))


func tick(dt: float) -> void:
	if phase == IDLE:
		return
	left_s = Clock.down(left_s, dt)
	if left_s > 0.0:
		return
	match phase:
		WAIT:
			_aim()
		AIM:
			_sip()
		BREW:
			_heal()


func on_hp_changed(hp: float, hp_max: float) -> void:
	var lost := maxf(0.0, last_hp - hp)
	last_hp = hp
	if phase != BREW:
		return
	dealt += lost
	if dealt >= hp_max * float(cfg["break_pct"]):
		_break()


func on_fight_end(_won: bool) -> void:
	phase = IDLE
	left_s = 0.0
	target = {}
	flask = 0


## targets: przed walka i w przerwie – z czego napilby sie teraz (locked false), w zapowiedzi – wybrany cel.
func snapshot() -> Dictionary:
	var hp_max: float = ctx.boss_hp_max.call()
	return {"phase": phase, "next_in_s": maxf(0.0, left_s), "targets": _targets(), "flask": flask,
		"flask_max": _flask_max(), "heal_hp": hp_max * float(cfg["heal_pct"]),
		"break_need_hp": hp_max * float(cfg["break_pct"]), "break_done_hp": dealt if phase == BREW else 0.0,
		"slow_pct": _slow()}


func to_dict() -> Dictionary:
	return {"phase": phase, "left_s": left_s, "target": target.duplicate(), "flask": flask, "dealt": dealt,
		"last_hp": last_hp}


func from_dict(d: Dictionary) -> void:
	phase = str(d.get("phase", IDLE))
	left_s = float(d.get("left_s", 0.0))
	target = (d.get("target", {}) as Dictionary).duplicate()
	if target.has("index"):
		target["index"] = int(target["index"])
	flask = int(d.get("flask", 0))
	dealt = float(d.get("dealt", 0.0))
	last_hp = float(d.get("last_hp", 0.0))


# --- lyk -------------------------------------------------------------------------------------------------------

func _wait(s: float) -> void:
	phase = WAIT
	left_s = s
	target = {}


func _aim() -> void:
	target = _pick()
	phase = AIM
	left_s = float(cfg["lead_s"])
	if target["kind"] == SOULS:
		ctx.announce.call(cfg["sip_souls_key"], {"ability": "sip", "souls": _souls_at_stake()}, left_s)
	else:
		ctx.announce.call(cfg["sip_key"], {"ability": "sip", "index": target["index"], "spell": target["id"],
			"chamber": _name(target["id"])}, left_s)
		if bool(cfg["pause_to_choke"]) and _can_choke():
			ctx.hold.call()


## Wskazana komora jest gotowa do rzutu albo gracza stac na krecenie.
func _can_choke() -> bool:
	return _target_ready() or bool(ctx.can_spin.call())


func _target_ready() -> bool:
	return ctx.chambers.call().any(func(c: Dictionary) -> bool:
		return int(c["index"]) == int(target["index"]) and bool(c["ready"]))


## Postoj bez ekranu (hub): rzuca gotowa komore; {} = odpuszcza.
func hold_action() -> Dictionary:
	if phase != AIM or not _target_ready():
		return {}
	return {"id": "battle_cast", "params": {"spell": target["id"]}}


## Skonczyly sie Dusze i nie ma czym zareagowac: walka rusza sama.
func on_reels_spun(_p: Dictionary) -> void:
	if phase == AIM and not _can_choke():
		ctx.unhold.call()


func _sip() -> void:
	var before := flask
	var taken: int = 0
	if target["kind"] == SOULS:
		taken = ctx.take_souls.call(int(cfg["souls_max"]))
		flask += floori(taken / float(cfg["souls_per_charge"]))
	else:
		taken = ctx.drain_chamber.call(int(target["index"]))
		flask += taken
	flask = mini(flask, _flask_max())
	ctx.emit.call("sip", {"kind": target["kind"], "index": target["index"], "spell": target["id"], "taken": taken,
		"added": flask - before, "flask": flask, "flask_max": _flask_max()})
	_apply_slow()
	if flask >= _flask_max():
		_brew()
	else:
		_wait(float(cfg["every_s"]))


## Gracz zdazyl rzucic zaklecie z zapowiedzianej komory.
func on_spell_cast(p: Dictionary) -> void:
	if phase != AIM or target.get("kind", "") != CHAMBER or str(p["id"]) != str(target["id"]):
		return
	ctx.unhold.call()
	ctx.cancel_announce.call("sip")
	ctx.emit.call("choke", {"index": target["index"], "spell": target["id"], "flask": flask})
	_notice("choke_key", {"ability": "choke", "chamber": _name(target["id"])})
	_wait(float(cfg["every_s"]))


## Najpelniejsza komora; wszystkie puste = Dusze.
func _pick() -> Dictionary:
	var best := {"kind": SOULS, "index": -1, "id": ""}
	var top := 0.0
	for c: Dictionary in ctx.chambers.call():
		var fill := float(c["have"]) / float(c["need"])
		if fill > top:
			top = fill
			best = {"kind": CHAMBER, "index": int(c["index"]), "id": str(c["id"])}
	return best


func _targets() -> Array:
	if phase == BREW:
		return []
	var t := (target if phase == AIM else _pick()).duplicate()
	t["locked"] = phase == AIM
	t["amount"] = _souls_at_stake()
	for c: Dictionary in ctx.chambers.call():
		if int(c["index"]) == int(t["index"]):
			t["amount"] = int(c["have"])
	return [t]


## Ile Dusz wypilby teraz.
func _souls_at_stake() -> int:
	return mini(int(ctx.souls.call()), int(cfg["souls_max"]))


# --- kolba -----------------------------------------------------------------------------------------------------

func _brew() -> void:
	phase = BREW
	left_s = float(cfg["brew_s"])
	target = {}
	dealt = 0.0
	last_hp = ctx.boss_hp.call()
	var hp_max: float = ctx.boss_hp_max.call()
	ctx.announce.call(cfg["brew_key"], {"ability": "brew", "s": int(cfg["brew_s"]), "heal": _pct("heal_pct"),
		"dmg": ceili(hp_max * float(cfg["break_pct"]))}, left_s)


func _heal() -> void:
	var done: float = ctx.heal_boss.call(ctx.boss_hp_max.call() * float(cfg["heal_pct"]))
	last_hp = ctx.boss_hp.call()
	ctx.emit.call("heal", {"amount": done, "dealt": dealt})
	_notice("healed_key", {"ability": "heal", "hp": roundi(done)})
	_empty()


func _break() -> void:
	ctx.cancel_announce.call("brew")
	ctx.emit.call("flask_broken", {"dealt": dealt, "left_s": left_s})
	_notice("broken_key", {"ability": "flask_broken"})
	_empty()


func _empty() -> void:
	flask = 0
	dealt = 0.0
	_apply_slow()
	_wait(float(cfg["every_s"]))


func _apply_slow() -> void:
	ctx.set_boss_speed_mult.call(1.0 - _slow(), float(cfg["slow_hold_s"]))


## O ile wolniej idzie przy tej kolbie (0–1).
func _slow() -> float:
	return float(cfg["slow_full_pct"]) * flask / _flask_max()


# --- pomocnicze ------------------------------------------------------------------------------------------------

func _notice(key: String, args: Dictionary) -> void:
	ctx.announce.call(cfg[key], args, float(cfg["notice_s"]))


func _flask_max() -> int:
	return maxi(1, int(cfg["flask_max"]))


func _pct(key: String) -> int:
	return roundi(float(cfg[key]) * PCT)


func _name(spell: String) -> String:
	return tr(SPELL_NAME % spell.to_upper())
