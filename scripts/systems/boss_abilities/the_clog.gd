# Zator (the_clog): przy progach zycia odrywa sie od niego twarz – stwor idacy innym wejsciem niz boss. Boss dostaje
# wtedy troche wiecej obrazen, a za dobita twarz wiecej i na stale; zywa twarz po return_s wraca i go leczy. Drobna
# cecha: szlam spowalnia Maszyne, do ktorej boss doszedl. Liczby: data/boss_abilities/the_clog.json.
# Twarz wchodzi przez ctx.spawn_creature (pierwsza w kolejce na wolny pierscien); dalej boss zna ja po id.
# Zdarzenia (boss_ability_fired.ability): face_torn, face_entered, face_killed, face_returned, faces_gone, sludge.
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")
const ATTACHED := "attached"
const TEARING := "tearing"
const ENTERING := "entering"
const OUT := "out"
const DEAD := "dead"
const RETURNED := "returned"
const NONE := -1
const FULL_PCT := 100.0

var ctx: Dictionary = {}
var cfg: Dictionary = {}
## Twarze w kolejnosci progow: {state, victim (id), left_s (do oderwania albo powrotu), warned}.
var faces: Array = []
## Szlam: {machine, left_s} ({} = nie ma zapowiedzi).
var sludge: Dictionary = {}


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	_reset()


func preview() -> Array:
	var at := " / ".join((cfg["tear_at_pct"] as Array).map(func(p: Variant) -> String: return str(int(p))))
	return [
		{"icon": cfg["icon_faces"], "text_key": cfg["faces_text_key"], "args": {"at": at, "hp": _int("face_hp_pct")}},
		{"icon": cfg["icon_return"], "text_key": cfg["return_text_key"],
			"args": {"s": _int("return_s"), "heal": _int("heal_pct")}},
		{"icon": cfg["icon_weak"], "text_key": cfg["weak_text_key"],
			"args": {"out": _int("weak_out_pct"), "dead": _int("weak_dead_pct")}},
		{"icon": cfg["icon_sludge"], "text_key": cfg["sludge_text_key"],
			"args": {"pct": _int("sludge_slow_pct"), "s": _int("sludge_s"), "lead": _int("sludge_lead_s")}},
	]


func on_fight_start() -> void:
	_reset()


func tick(dt: float) -> void:
	_tick_tearing(dt)
	for i in faces.size():
		if faces[i]["state"] == ENTERING:
			_land_face(i)
		elif faces[i]["state"] == OUT:
			_tick_out(i, dt)
	_tick_sludge(dt)
	ctx.set_damage_taken_mult.call(1.0 + _weak_pct() / FULL_PCT, cfg["weak_hold_s"])


## Progi, ktore boss przekroczyl; twarze odrywaja sie po kolei, kazda z wlasna zapowiedzia.
func on_hp_changed(hp: float, hp_max: float) -> void:
	for i in faces.size():
		if faces[i]["state"] == ATTACHED and hp * FULL_PCT <= hp_max * float(cfg["tear_at_pct"][i]):
			faces[i]["state"] = TEARING
			faces[i]["left_s"] = float(cfg["tear_lead_s"])


func on_boss_reached_machine(machine: int) -> void:
	if not sludge.is_empty() or _busy():
		return
	sludge = {"machine": machine, "left_s": float(cfg["sludge_lead_s"])}
	ctx.announce.call(cfg["sludge_warn_key"], {"ability": "sludge", "machine": machine,
		"pct": _int("sludge_slow_pct"), "s": _int("sludge_s")}, cfg["sludge_lead_s"])


## Boss padl: twarze rozplywaja sie razem z nim. Przegrana: sala i tak znika.
func on_fight_end(won: bool) -> void:
	sludge = {}
	if not won:
		return
	var gone: Array = []
	for f: Dictionary in faces:
		if f["state"] == OUT:
			gone.append(f["victim"])
		if f["state"] == OUT or f["state"] == ENTERING:
			ctx.remove_creature.call(f["victim"])
			f["state"] = DEAD
	if not gone.is_empty():
		ctx.emit.call("faces_gone", {"victims": gone})


## {phase, next_in_s, next_at_pct, weak_pct, faces[], targets[]} – opis pol: test_boss_ability_the_clog.gd.
func snapshot() -> Dictionary:
	var list := range(faces.size()).map(_face_json)
	var tearing := _first(TEARING)
	var next := _first(ATTACHED)
	var phase := "whole"
	var targets: Array = []
	if tearing != NONE:
		phase = "tearing"
		targets.append({"kind": "entrance", "index": list[tearing]["entrance"]})
	elif _first(OUT) != NONE or _first(ENTERING) != NONE:
		phase = "split"
	if not sludge.is_empty():
		targets.append({"kind": "machine", "index": sludge["machine"]})
	return {
		"phase": phase, "next_in_s": faces[tearing]["left_s"] if tearing != NONE else NONE,
		"next_at_pct": int(cfg["tear_at_pct"][next]) if next != NONE else NONE, "weak_pct": _weak_pct(),
		"faces": list, "targets": targets, "sludge": sludge.duplicate(),
	}


func to_dict() -> Dictionary:
	return {"faces": faces.duplicate(true), "sludge": sludge.duplicate()}


func from_dict(d: Dictionary) -> void:
	faces = (d.get("faces", faces) as Array).duplicate(true)
	sludge = (d.get("sludge", {}) as Dictionary).duplicate()


# --- twarze ----------------------------------------------------------------------------------------------------

func _tick_tearing(dt: float) -> void:
	var i := _first(TEARING)
	if i == NONE:
		return
	var f: Dictionary = faces[i]
	if not f["warned"]:
		f["warned"] = true
		ctx.announce.call(cfg["tear_warn_key"], {"ability": "tear", "face": i, "entrance": _entrance_of(i)},
			f["left_s"])
	f["left_s"] = maxf(0.0, Clock.down(f["left_s"], dt))
	if f["left_s"] <= 0.0:
		_tear(i)


## Twarz odpada od bossa i jako nastepna w kolejce czeka na wolny pierscien.
func _tear(i: int) -> void:
	var at := _entrance_of(i)
	var hp: float = ctx.boss_hp_max.call() * float(cfg["face_hp_pct"]) / FULL_PCT
	var id: int = ctx.spawn_creature.call(cfg["face_weight"], at, hp)
	if id == NONE:
		return
	faces[i] = {"state": ENTERING, "victim": id, "left_s": 0.0, "warned": false}
	ctx.emit.call("face_torn", {"face": i, "entrance": at, "weak_pct": _weak_pct()})


## Twarz weszla na sale: rusza zegar powrotu. Do tej chwili czeka w kolejce.
func _land_face(i: int) -> void:
	var f: Dictionary = faces[i]
	var face: Dictionary = ctx.creature.call(f["victim"])
	match face["state"]:
		"waiting":
			return
		"gone":  # zginela na progu
			f["state"] = DEAD
			return
	f.merge({"state": OUT, "left_s": float(cfg["return_s"])}, true)
	ctx.emit.call("face_entered", {"face": i, "victim": f["victim"], "path_id": str(face.get("path_id", "")),
		"hp": face["hp_max"], "return_s": cfg["return_s"]})


func _tick_out(i: int, dt: float) -> void:
	var f: Dictionary = faces[i]
	var now: String = ctx.creature.call(f["victim"])["state"]
	if now == "jailed":  # w areszcie zegar powrotu stoi
		return
	if now == "gone":
		f["state"] = DEAD
		if f["warned"]:
			ctx.cancel_announce.call("return")
		ctx.emit.call("face_killed", {"face": i, "victim": f["victim"], "weak_pct": _weak_pct()})
		return
	f["left_s"] = maxf(0.0, Clock.down(f["left_s"], dt))
	if not f["warned"] and f["left_s"] <= float(cfg["return_lead_s"]):
		f["warned"] = true
		ctx.announce.call(cfg["return_warn_key"], {"ability": "return", "face": i, "victim": f["victim"],
			"heal": _int("heal_pct")}, f["left_s"])
	if f["left_s"] <= 0.0:
		ctx.remove_creature.call(f["victim"])
		f["state"] = RETURNED
		var healed: float = ctx.heal_boss.call(ctx.boss_hp_max.call() * float(cfg["heal_pct"]) / FULL_PCT)
		ctx.emit.call("face_returned", {"face": i, "victim": f["victim"], "healed": healed, "weak_pct": _weak_pct()})


## Indeks wejscia twarzy: kolejne wejscia pietra poza wejsciem bossa (NONE = sala bez drog).
func _entrance_of(i: int) -> int:
	var boss: int = ctx.boss_entrance.call()
	var all: Array = ctx.entrances.call()
	var free := all.filter(func(e: Dictionary) -> bool: return e["index"] != boss)
	if free.is_empty():
		free = all
	return int(free[i % free.size()]["index"]) if not free.is_empty() else NONE


func _face_json(i: int) -> Dictionary:
	var f: Dictionary = faces[i]
	var at := _entrance_of(i)
	var out := {"state": f["state"], "at_pct": int(cfg["tear_at_pct"][i]), "entrance": at, "path_id": "",
		"victim": f["victim"] if f["state"] != ENTERING else NONE, "left_s": f["left_s"],
		"returning": f["state"] == OUT and f["warned"], "hp": 0,
		"hp_max": 0}
	if at != NONE:
		out["path_id"] = ctx.entrances.call()[at]["path_id"]
	var face: Dictionary = ctx.creature.call(f["victim"])
	if face["state"] == "out":
		out["hp"] = face["hp"]
		out["hp_max"] = face["hp_max"]
	return out


# --- szlam i pomocnicze ----------------------------------------------------------------------------------------

func _tick_sludge(dt: float) -> void:
	if sludge.is_empty():
		return
	sludge["left_s"] = maxf(0.0, Clock.down(sludge["left_s"], dt))
	if sludge["left_s"] > 0.0:
		return
	var machine: int = sludge["machine"]
	sludge = {}
	var done: bool = ctx.slow_machine.call(machine, float(cfg["sludge_slow_pct"]) / FULL_PCT, cfg["sludge_s"])
	ctx.emit.call("sludge", {"machine": machine, "applied": done, "duration_s": cfg["sludge_s"]})


## Trwa zapowiedz twarzy – szlam jej nie zaslania.
func _busy() -> bool:
	return faces.any(func(f: Dictionary) -> bool:
		return f["state"] == TEARING or (f["state"] == OUT and f["warned"]))


## O ile % wiecej obrazen dostaje boss: za kazda twarz poza nim i (wiecej) za kazda dobita.
func _weak_pct() -> int:
	var out := 0
	for f: Dictionary in faces:
		match f["state"]:
			ENTERING, OUT:
				out += _int("weak_out_pct")
			DEAD:
				out += _int("weak_dead_pct")
	return out


func _first(state: String) -> int:
	for i in faces.size():
		if faces[i]["state"] == state:
			return i
	return NONE


func _reset() -> void:
	sludge = {}
	faces = (cfg["tear_at_pct"] as Array).map(func(_p: Variant) -> Dictionary:
		return {"state": ATTACHED, "victim": NONE, "left_s": 0.0, "warned": false})


func _int(key: String) -> int:
	return int(cfg[key])
