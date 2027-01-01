# To, co zaklęcia do odblokowania zostawiają na sali na cały swój czas (28.12.2026): szarpaniny stworów (Wyścig
# szczurów, Run.battle.brawl) oraz pieczęć z łańcuchami do każdego stwora (Wspólna wina, Run.battle.blame). Osobny
# widok jak _hall_smoke.gd: zaklęcie bywa dłuższe niż pokaz w hubie i przechodzi przez zapis. Tylko czyta stan.
# Klatki trafienia idą z logiką: kłąb i szramy w chwili hall_brawl_hit; impuls rusza łańcuchem tuż przed porcją
# (blame.next_ticks) i dobiega do stwora w chwili shared_blame_paid. Po rzuceniu czeka na release() ze skryptu
# zaklęcia, aż bębny staną. Liczby: data/spell_fx/rat_race.json i shared_blame.json → params.
# „Ogranicz ruch”: łańcuchy stoją bez impulsów, szarpanin nie ma.
extends Node

const BRAWL := "rat_race"
const BLAME := "shared_blame"
const ANGLES := 16  # kolumny atlasu ogniw (pół obrotu)

var hub: Control
## Pułapki z ostatniego trap_abilities_charged (Burza mózgów, brainstorm.gd).
var charged: Array = []

var _cfg := {}
var _hold := {BRAWL: 0.0, BLAME: 0.0}  # > 0 – czeka na bębny
var _web: Control
var _tex := {}
var _reach := {}  # id stwora → 0…1: jak daleko doszedł łańcuch
var _hot := {}  # id stwora → s do ostygnięcia obręczy
var _seal := 0.0
var _t := 0.0


func _ready() -> void:
	name = "HallBonds"
	for id: String in [BRAWL, BLAME]:
		_cfg[id] = JSON.parse_string(FileAccess.get_file_as_string("res://data/spell_fx/%s.json" % id))
	EventBus.hall_brawl_started.connect(_wait.bind(BRAWL))
	EventBus.shared_blame_started.connect(_wait.bind(BLAME))
	EventBus.hall_brawl_hit.connect(_on_brawl)
	EventBus.shared_blame_paid.connect(_on_paid)
	EventBus.trap_abilities_charged.connect(func(p: Dictionary) -> void: charged = p["machines"])
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: clear())


func clear() -> void:
	for id: String in _hold:
		_hold[id] = 0.0
	charged = []
	_drop_web()


## Bębny stanęły, zaklęcie uderzyło w salę.
func release(id: String) -> void:
	_hold[id] = 0.0


## Łańcuchy na sali (sonda, testy).
func shown() -> bool:
	return _web != null


## Środek pieczęci na posadzce.
func seal_at(field: Rect2) -> Vector2:
	var at: Array = _cfg[BLAME]["params"]["seal_at"]
	return (field.position + field.size * Vector2(at[0], at[1])).snapped(Vector2(2, 2))


func _wait(p: Dictionary, id: String) -> void:
	if not bool(p.get("extended", false)) and not Settings.reduce_motion:
		_hold[id] = _num(id, "hold_max_s")


func _num(id: String, key: String) -> float:
	return float(_cfg[id]["params"][key])


func _process(delta: float) -> void:
	for id: String in _hold:
		_hold[id] = maxf(0.0, float(_hold[id]) - delta)
	var on: bool = float(_hold[BLAME]) <= 0.0 and Run.battle != null and Run.battle.blame.active()
	if on and not shown():
		_build()
	if not shown():
		return
	_t += delta
	var calm := Settings.reduce_motion
	_seal = move_toward(_seal, 1.0 if on else 0.0, 1.0 if calm else delta / _num(BLAME, "gone_s"))
	_step(delta, on, calm)
	if not on and _seal <= 0.0:
		_drop_web()
	else:
		_web.queue_redraw()


## Łańcuch wybiega do stwora, gdy ten jest na sali, i cofa się do pieczęci po końcu zaklęcia.
func _step(delta: float, on: bool, calm: bool) -> void:
	var here := {}
	for d: Dictionary in hub._targets():
		var id := int(d["id"])
		here[id] = true
		_reach[id] = move_toward(float(_reach.get(id, 0.0)), 1.0 if on else 0.0,
			1.0 if calm else delta / _num(BLAME, "grow_s"))
		_hot[id] = maxf(0.0, float(_hot.get(id, 0.0)) - delta)
	for id: int in _reach.keys():
		if not here.has(id):
			_reach.erase(id)
			_hot.erase(id)


func _build() -> void:
	_seal = 1.0
	_t = 0.0
	for phase: String in ["seal", "link", "cuff"]:
		_tex[phase] = load(_cfg[BLAME]["tapes"][phase]["file"])
	_web = Control.new()
	_web.name = "BlameWeb"
	_web.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_web.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_web.size = (hub.field_box().field as Rect2).size  # bez rozmiaru wypada z rysowania pod FieldClip
	_web.draw.connect(_draw_web)
	hub._low.add_child(_web)


func _drop_web() -> void:
	if _web != null:
		_web.queue_free()
	_web = null
	_reach.clear()
	_hot.clear()


# --- Wspólna wina ----------------------------------------------------------------------------------------------

func _draw_web() -> void:
	var at := seal_at(hub.field_box().field)
	var lead := _num(BLAME, "pulse_s")
	var left := DB.balance.ticks_to_s(Run.battle.blame.next_ticks) if Run.battle != null else lead
	for d: Dictionary in hub._targets():
		var id := int(d["id"])
		var reach := float(_reach.get(id, 0.0))
		var pulse := -1.0  # ułamek drogi impulsu od pieczęci
		if left < lead and Run.battle.blame.owed.has(id) and not Settings.reduce_motion:
			pulse = 1.0 - left / lead
		_chain(at, d["feet"], reach, pulse)
		if reach >= 1.0:
			_cell("cuff", 1 if float(_hot.get(id, 0.0)) > 0.0 else 0, d["feet"])
	var frames := int(_cfg[BLAME]["tapes"]["seal"]["frames"])
	var f := 0 if Settings.reduce_motion else int(_t * _num(BLAME, "seal_fps")) % frames
	_cell("seal", f, at, _seal)


## Ogniwa na lekko zwisającym łuku, na przemian płasko i bokiem; impuls rozżarza te, przez które biegnie.
func _chain(seal: Vector2, feet: Vector2, reach: float, pulse: float) -> void:
	var edge: Array = _cfg[BLAME]["params"]["seal_edge"]
	var a := (feet - seal).angle()
	var from := seal + Vector2(cos(a) * float(edge[0]), sin(a) * float(edge[1]))
	var long := from.distance_to(feet)
	var n := int(long / _num(BLAME, "link_gap"))
	var sag := _num(BLAME, "sag") * minf(1.0, long / 400.0) * (1.0 + 0.25 * sin(_t * 3.0 + feet.x * 0.01))
	var near := _num(BLAME, "pulse_px") / maxf(long, 1.0)
	for i in n:
		var u := (i + 0.5) / n
		if u > reach:
			break
		var p := from.lerp(feet, u) + Vector2(0.0, sin(u * PI) * sag)
		var dir := (feet - from) + Vector2(0.0, cos(u * PI) * PI * sag)
		var col := posmod(roundi(-dir.angle() / PI * ANGLES), ANGLES)
		var row := i % 2 + (2 if pulse >= 0.0 and absf(u - pulse) < near else 0)
		_cell("link", row * ANGLES + col, p)


func _cell(phase: String, f: int, at: Vector2, alpha := 1.0) -> void:
	var c: Dictionary = _cfg[BLAME]["tapes"][phase]
	var size := Vector2(c["frame_w"], c["frame_h"])
	var cols := int(c["cols"])
	var src := Rect2(Vector2(f % cols, f / cols) * size, size)
	var box := Rect2((at - Vector2(c["anchor"][0], c["anchor"][1])).snapped(Vector2(2, 2)), size)
	_web.draw_texture_rect_region(_tex[phase], box, src, Color(Color.WHITE, alpha))


func _on_paid(p: Dictionary) -> void:
	if Settings.reduce_motion or not shown():
		return
	var ctx := _ctx(BLAME)
	for d: Dictionary in hub._targets():
		if int(d["id"]) in (p["victims"] as Array):
			_hot[int(d["id"])] = _num(BLAME, "hot_s")
			ctx.tape("jolt", d["chest"])


# --- Wyścig szczurów -------------------------------------------------------------------------------------------

## Szramy na każdym bitym; gdy stwory stoją blisko siebie – kłąb szarpaniny między nimi.
func _on_brawl(p: Dictionary) -> void:
	if Settings.reduce_motion or float(_hold[BRAWL]) > 0.0:
		return
	var at := {}
	for d: Dictionary in hub._targets():
		at[int(d["id"])] = d["chest"]
	var ctx := _ctx(BRAWL)
	var hurt := {}
	var fights := {}
	for pair: Array in p["pairs"]:
		var a := int(pair[0])
		var b := int(pair[1])
		if not at.has(a) or not at.has(b):
			continue
		if not hurt.has(b):
			hurt[b] = true
			ctx.tape("slash", at[b], {"flip": (at[a] as Vector2).x > (at[b] as Vector2).x, "z": 1})
		var both := Vector2i(mini(a, b), maxi(a, b))
		var close: bool = (at[a] as Vector2).distance_to(at[b]) <= _num(BRAWL, "near_px")
		if close and not fights.has(both) and fights.size() < int(_num(BRAWL, "clouds_max")):
			fights[both] = true
			ctx.tape("brawl", (at[a] as Vector2).lerp(at[b], 0.5), {"flip": fights.size() % 2 == 0})


## Kontekst samych taśm: znikają same, więc hub nie musi go pilnować.
func _ctx(id: String) -> RefCounted:
	var c: RefCounted = hub.field_box()
	c.hub = hub
	c.id = id
	c.cfg = _cfg[id]
	c.low = hub._low
	c.board = hub._board
	c.sky = hub._sky
	return c
