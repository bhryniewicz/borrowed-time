# Zelazny palacz: krata w brzuchu to pancerz. Cykl: CLOSED (malo obrazen, idzie) -> WARNING (stoi, zapowiada pare
# i pokazuje Maszyny w jej zasiegu) -> OPEN (stoi, para spowalnia te Maszyny, a on dostaje zwiekszone obrazenia).
# Ponizej hot_pct zycia zamkniety trwa krocej. Lamie ustawienie wszystkich pulapek w jednym miejscu: para spowalnia
# o steam_slow_pct za KAZDA Maszyne w niej, a pulapki dalej niz steam_px bija w otwarty ruszt pelnym tempem.
# Bez losowosci. Liczby: data/boss_abilities/iron_stoker.json.
# Zdarzenia (boss_ability_fired.ability): grate_opened, grate_closed, hot.
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")
const CLOSED := "closed"
const WARNING := "warning"
const OPEN := "open"
const PERCENT := 100.0
const EPS := 0.0001

var ctx: Dictionary = {}
var cfg: Dictionary = {}
var phase: String = CLOSED
## Do konca fazy; w CLOSED ponizej zera = para gotowa, czeka na Maszyne w zasiegu.
var left_s: float = 0.0
var hot: bool = false
## Ile razy otworzyl ruszt.
var opened: int = 0


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	phase = CLOSED
	left_s = _closed_s()


func preview() -> Array:
	return [
		{"icon": cfg["icon_grate"], "text_key": cfg["grate_text_key"],
			"args": {"pct": _pct(1.0 - float(cfg["closed_taken_mult"]))}},
		{"icon": cfg["icon_steam"], "text_key": cfg["steam_text_key"], "args": {"every": _show("closed_s"),
			"warn": _show("warn_s"), "slow": _pct(float(cfg["steam_slow_pct"])),
			"max": _pct(float(cfg["steam_slow_max"])), "s": _show("open_s")}},
		{"icon": cfg["icon_open"], "text_key": cfg["open_text_key"],
			"args": {"s": _show("open_s"), "mult": _show("open_taken_mult")}},
		{"icon": cfg["icon_hot"], "text_key": cfg["hot_text_key"],
			"args": {"hp": _pct(float(cfg["hot_pct"])), "every": _show("hot_closed_s")}},
	]


func on_fight_start() -> void:
	phase = CLOSED
	left_s = _closed_s()
	_armor()


func tick(dt: float) -> void:
	left_s = Clock.down(left_s, dt)
	if phase != OPEN:
		_armor()
	if left_s > EPS:
		return
	match phase:
		CLOSED:
			if not _targets().is_empty() or left_s <= EPS - float(cfg["max_wait_s"]):
				_warn()
		WARNING:
			_open()
		OPEN:
			_close()


func on_hp_changed(hp: float, hp_max: float) -> void:
	if hot or hp >= hp_max * float(cfg["hot_pct"]):
		return
	hot = true
	if phase == CLOSED:
		left_s = minf(left_s, _closed_s())
	ctx.emit.call("hot", {"closed_s": _closed_s()})


## Dla UI (run.phase.boss.ability.state). targets = id Maszyn w zasiegu pary: w warning te, ktore dostana, w open te,
## ktore sa w niej teraz; w closed []. waiting = para gotowa, czeka na Maszyne w zasiegu.
func snapshot() -> Dictionary:
	return {"phase": phase, "next_in_s": maxf(0.0, left_s), "phase_s": _phase_s(),
		"waiting": phase == CLOSED and left_s <= EPS, "targets": [] if phase == CLOSED else _targets(),
		"steam_px": cfg["steam_px"], "slow_pct": 0.0 if phase == CLOSED else _slow(_targets().size()),
		"taken_mult": cfg["open_taken_mult"] if phase == OPEN else cfg["closed_taken_mult"],
		"hot": hot, "hot_pct": cfg["hot_pct"], "opened": opened}


func to_dict() -> Dictionary:
	return {"phase": phase, "left_s": left_s, "hot": hot, "opened": opened}


func from_dict(d: Dictionary) -> void:
	phase = str(d.get("phase", phase))
	left_s = float(d.get("left_s", left_s))
	hot = bool(d.get("hot", false))
	opened = int(d.get("opened", 0))


# --- cykl ------------------------------------------------------------------------------------------------------

func _warn() -> void:
	phase = WARNING
	left_s = float(cfg["warn_s"])
	ctx.set_boss_speed_mult.call(0.0, left_s + float(cfg["open_s"]))
	var count := _targets().size()
	ctx.announce.call(cfg["warn_text_key"], {"ability": "steam", "count": count, "slow": _pct(_slow(count)),
		"mult": _show("open_taken_mult"), "s": _show("open_s")}, left_s)


func _open() -> void:
	phase = OPEN
	left_s = float(cfg["open_s"])
	opened += 1
	ctx.set_damage_taken_mult.call(cfg["open_taken_mult"], left_s)
	var near := _targets()
	var slow := _slow(near.size())
	var hit := near.filter(func(id: int) -> bool: return ctx.slow_machine.call(id, slow, cfg["open_s"]))
	ctx.emit.call("grate_opened", {"machines": hit, "slow_pct": slow, "duration_s": cfg["open_s"],
		"mult": cfg["open_taken_mult"]})


func _close() -> void:
	phase = CLOSED
	left_s = _closed_s()
	_armor()
	ctx.emit.call("grate_closed", {"next_s": left_s})


## Pancerz trwa, dopoki ruszt jest zamkniety (odswiezany co tick).
func _armor() -> void:
	ctx.set_damage_taken_mult.call(cfg["closed_taken_mult"], cfg["warn_s"])


## Id dzialajacych Maszyn w zasiegu pary.
func _targets() -> Array:
	var at: Vector2 = ctx.boss_pos.call()
	var out: Array = []
	if not at.is_finite():
		return out
	for m: Dictionary in ctx.machines.call():
		if m["alive"] and at.distance_to(Vector2(m["x"], m["y"])) <= float(cfg["steam_px"]):
			out.append(m["index"])
	return out


## Im wiecej Maszyn w parze, tym wolniej pracuje kazda z nich.
func _slow(count: int) -> float:
	return minf(float(cfg["steam_slow_pct"]) * count, float(cfg["steam_slow_max"]))


func _closed_s() -> float:
	return float(cfg["hot_closed_s"] if hot else cfg["closed_s"])


func _phase_s() -> float:
	match phase:
		WARNING:
			return float(cfg["warn_s"])
		OPEN:
			return float(cfg["open_s"])
	return _closed_s()


static func _pct(part: float) -> int:
	return roundi(part * PERCENT)


## Liczba z danych do tekstu: calkowita bez „.0”.
func _show(key: String) -> Variant:
	var n := float(cfg[key])
	return int(n) if is_equal_approx(n, roundf(n)) else n
