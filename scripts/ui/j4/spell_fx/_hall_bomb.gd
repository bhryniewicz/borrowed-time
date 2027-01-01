# Bomba zegarowa na sali (zaklęcie time_bomb, 28.12.2026). Osobny widok jak _hall_bonds.gd: chodzi według lontu z logiki
# (Run.battle.bomb), stoi w pauzie i przechodzi przez zapis. Upadek trafia w chwilę, gdy bębny stają (lont pali się od
# pociągnięcia), potem wskazówka i krótszy lont pokazują, ile zostało, a na posadzce świeci tarcza zegara wielkości
# zasięgu. Wybuch, odłamki, osmalenie i błyski na trafionych – w chwili hall_bomb_exploded. To nie Tykacz (stwór).
# Taśmy i liczby: data/spell_fx/time_bomb.json. Tylko czyta stan.
# „Ogranicz ruch”: bomba stoi od razu, tarcza nie pulsuje, zamiast wybuchu nieruchomy dym i osmalenie, bez błysków.
extends Node

## Wybuch (true) albo koniec walki przed wybuchem (false).
signal burst(exploded: bool)

const SPELL := "time_bomb"
const SHARDS: Array[String] = ["gear", "cog", "spring"]

var hub: Control

var _cfg := {}
var _tex := {}
var _bombs := {}  # id → {at, radius, fuse, left, wait (s do upadku), t (s od lądowania; < 0 – w locie), beat}
var _low: Control  # tarcza na posadzce, pod stworami
var _top: Control  # bomba nad salą
var _t := 0.0


func _ready() -> void:
	name = "HallBomb"
	_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/spell_fx/%s.json" % SPELL))
	EventBus.hall_bomb_placed.connect(_on_placed)
	EventBus.hall_bomb_ticked.connect(func(p: Dictionary) -> void: _beat(int(p["id"])))
	EventBus.hall_bomb_exploded.connect(_on_exploded)
	EventBus.hall_bomb_removed.connect(_on_removed)
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: clear())


func ticking() -> bool:
	return not _bombs.is_empty()


## Miejsce ostatniej bomby (px huba).
func center() -> Vector2:
	return Vector2.INF if _bombs.is_empty() else _bombs.values().back()["at"]


func clear() -> void:
	var had := ticking()
	_bombs.clear()
	_drop()
	if had:
		burst.emit(false)


# --- zdarzenia -------------------------------------------------------------------------------------------------

func _on_placed(p: Dictionary) -> void:
	var b := _add(p)
	if Settings.reduce_motion:
		return
	b["t"] = -_num("fall_s")
	if not (hub._shot.get("grid", []) as Array).is_empty():  # z bębnów, nie z kliknięcia kamienia
		b["wait"] = maxf(0.0, ReelPlay.from_payload({}).rest_s() - _num("fall_s"))


func _add(p: Dictionary) -> Dictionary:
	var at := Vector2(float(p["x"]), float(p["y"]))
	var roads := at != Vector2.ZERO  # bez dróg logika nie zna miejsca, a w zasięgu jest cała sala
	var spot: Vector2 = hub._point(hub.wall, at) if roads else hub.field_box().ground.get_center()
	for o: Dictionary in _bombs.values():  # druga bomba tego samego rzutu – obok, nie w tym samym miejscu
		if (o["at"] as Vector2).distance_to(spot) < _num("twin_px"):
			spot.x += _num("twin_px")
	var b := {"at": spot.snapped(Vector2(2, 2)), "radius": float(p["radius_px"]) if roads else 0.0,
		"fuse": maxf(float(DB.balance.get_value("battle_reels.spells.%s.effect.fuse_s" % SPELL, 1.0)), float(p["left_s"])),
		"left": float(p["left_s"]), "wait": 0.0, "t": 0.0, "beat": 0.0}
	_bombs[int(p["id"])] = b
	_build()
	return b


## Bije: bomba podskakuje, tarcza rozbłyska, słychać zapadkę.
func _beat(id: int) -> void:
	var b: Dictionary = _bombs.get(id, {})
	if b.is_empty() or float(b["t"]) < 0.0:
		return
	b["beat"] = 1.0
	_ctx().sfx("tick_v3")


func _on_removed(p: Dictionary) -> void:
	_bombs.erase(int(p["id"]))
	if _bombs.is_empty():
		_drop()
		hub.screen.drop(SPELL)
		burst.emit(false)


func _on_exploded(p: Dictionary) -> void:
	var b: Dictionary = _bombs.get(int(p["id"]), {})
	if b.is_empty():
		return
	_bombs.erase(int(p["id"]))
	if _bombs.is_empty():
		_drop()
	var ctx := _ctx()
	var at: Vector2 = b["at"]
	ctx.tape("scorch", at)
	ctx.sfx("skill_blast_hit")
	if ctx.still:
		ctx.tape("boom", at)
	else:
		ctx.tape("boom", at, {"z": 1})
		_shards(ctx, at)
		_dust(ctx, at)
		_jolts(ctx, p)
		ctx.shake(int(_num("shake_px")), int(_num("shake_frames")))
		ctx.hit_stop()
	burst.emit(true)


# --- wybuch ----------------------------------------------------------------------------------------------------

## Zębatki i sprężyny lecą łukiem po całej sali i zostają chwilę na posadzce.
func _shards(ctx: RefCounted, at: Vector2) -> void:
	var s: Array = _cfg["params"]["shard_s"]
	var box: Rect2 = ctx.field.grow(-_num("shard_edge"))
	var top: float = ctx.field.size.y * _num("floor_from")
	for i in int(_num("shards")):
		var kind := SHARDS[i % SHARDS.size()]
		var a := i * 2.4 + 0.6
		var far := lerpf(_num("shard_near"), _num("shard_far"), ReelWinFxKit.hash01(i, 3))
		var to := at + Vector2(cos(a), sin(a) * 0.6) * far
		to = Vector2(clampf(to.x, box.position.x, box.end.x), clampf(to.y, top, box.end.y))
		var from := at - Vector2(0.0, _num("shard_from"))
		var up := lerpf(0.6, 1.2, ReelWinFxKit.hash01(i, 4)) * _num("shard_up")
		var bit: Control = ctx.fly(kind, from, to, lerpf(s[0], s[1], ReelWinFxKit.hash01(i, 5)), 0.0,
			{"layer": ctx.board, "path": _throw(from, to, up), "z": 2})
		bit.arrived.connect(func() -> void: ctx.tape("lie_" + kind, to, {"flip": i % 4 > 1}), CONNECT_ONE_SHOT)


## Tor odłamka: w górę i w dół, na końcu małe odbicie.
static func _throw(from: Vector2, to: Vector2, up: float) -> Curve2D:
	var c := Curve2D.new()
	for i in 21:
		var u := i / 20.0
		var y := sin(minf(u / 0.8, 1.0) * PI) * up + maxf(0.0, sin((u - 0.8) / 0.2 * PI)) * up * 0.12
		c.add_point(from.lerp(to, u) - Vector2(0.0, y))
	return c


## Wał pyłu idzie po posadzce za falą uderzeniową.
func _dust(ctx: RefCounted, at: Vector2) -> void:
	var tape: Dictionary = _cfg["tapes"]["dust"]
	var s := _num("dust_s")
	var n := int(_num("dust"))
	for i in n:
		var a := TAU * (i + 0.5 * ReelWinFxKit.hash01(i, 6)) / n
		var dir := Vector2(cos(a), sin(a) * 0.56)
		ctx.fly("dust", at + dir * _num("dust_from"), at + dir * _num("dust_to") * lerpf(0.8, 1.1, ReelWinFxKit.hash01(i, 7)),
			s, 0.0, {"layer": ctx.low, "flip": i % 2 == 0, "speed": float(tape["frames"]) / float(tape["fps"]) / s})


## Błysk na każdym, kto obrywa (w zasięgu i dalej).
func _jolts(ctx: RefCounted, p: Dictionary) -> void:
	var hit: Array = (p["victims"] as Array) + (p["outside"] as Array)
	for d: Dictionary in hub._targets():
		if int(d["id"]) in hit:
			ctx.tape("jolt", d["chest"], {"z": 3})


# --- tykanie ---------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_sync()
	if _bombs.is_empty():
		return
	for id: int in _bombs:
		var b: Dictionary = _bombs[id]
		b["beat"] = maxf(0.0, float(b["beat"]) - delta / _num("beat_s"))
		if float(b["t"]) >= 0.0:
			b["t"] = float(b["t"]) + delta
		elif float(b["wait"]) > 0.0 and float(b["left"]) > _num("latest_s"):  # szybsza gra – nie czeka na bębny
			b["wait"] = float(b["wait"]) - delta
		else:
			b["t"] = float(b["t"]) + delta
			if float(b["t"]) >= 0.0:
				_land(b)
	_low.queue_redraw()
	_top.queue_redraw()


func _land(b: Dictionary) -> void:
	b["t"] = 0.0
	var ctx := _ctx()
	ctx.tape("land", b["at"])
	ctx.sfx("trap_mech_place")
	ctx.shake(int(_num("land_shake_px")), int(_num("land_shake_frames")))


## Lont z logiki; bomba z zapisu (bez zdarzenia) staje od razu.
func _sync() -> void:
	if Run.battle == null or not Run.battle.bomb.active():
		return
	for p: Dictionary in Run.battle.bomb.to_json()["bombs"]:
		var id := int(p["id"])
		if not _bombs.has(id):
			_add(p)
		var b: Dictionary = _bombs[id]
		var before: float = b["left"]
		b["left"] = float(p["left_s"])
		for at_s: float in _cfg["params"]["beats"]:  # przed wybuchem tyka coraz gęściej
			if not Settings.reduce_motion and before > at_s and float(b["left"]) <= at_s:
				_beat(id)


# --- rysunek ---------------------------------------------------------------------------------------------------

func _build() -> void:
	if _top != null:
		return
	for phase: String in ["body", "fall", "warn"]:
		_tex[phase] = load(_cfg["tapes"][phase]["file"])
	_low = _canvas("BombDial", _draw_dial)
	hub._low.add_child(_low)
	_top = _canvas("BombBody", _draw_bombs)
	hub._board.add_child(_top)


func _canvas(id: String, draw_with: Callable) -> Control:
	var c := Control.new()
	c.name = id
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.size = (hub.field_box().field as Rect2).size  # bez rozmiaru wypada z rysowania pod FieldClip
	c.draw.connect(draw_with)
	return c


func _drop() -> void:
	for c: Control in [_low, _top]:
		if c != null:
			c.queue_free()
	_low = null
	_top = null


func _draw_dial() -> void:
	var calm := Settings.reduce_motion
	var c: Dictionary = _cfg["tapes"]["warn"]
	for b: Dictionary in _bombs.values():
		if float(b["t"]) < 0.0 or float(b["radius"]) <= 0.0:
			continue
		var in_a := 1.0 if calm else minf(1.0, float(b["t"]) / _num("dial_in_s"))
		var alpha := in_a * lerpf(_num("dial_a"), 1.0, 0.0 if calm else float(b["beat"]))
		var f := 0 if calm else int(float(b["t"]) * float(c["fps"])) % int(c["frames"])
		_cell(_low, "warn", f, b["at"], alpha, float(b["radius"]) / _num("dial_px"))


func _draw_bombs() -> void:
	var calm := Settings.reduce_motion
	var bodies := int(_cfg["tapes"]["body"]["frames"])
	for b: Dictionary in _bombs.values():
		var t: float = b["t"]
		if t < 0.0:
			if float(b["wait"]) > 0.0 and float(b["left"]) > _num("latest_s"):
				continue
			var u := 1.0 + t / _num("fall_s")
			var from := Vector2((b["at"] as Vector2).x, -_num("fall_from"))
			var c: Dictionary = _cfg["tapes"]["fall"]
			_cell(_top, "fall", int(_t * float(c["fps"])) % int(c["frames"]), from.lerp(b["at"], u * u), 1.0)
			continue
		var burnt := 1.0 - (ceilf(float(b["left"])) if calm else float(b["left"])) / float(b["fuse"])
		var f := clampi(int(burnt * bodies), 0, bodies - 1)
		var hop := 0.0 if calm else sin(float(b["beat"]) * PI) * _num("hop_px")
		_cell(_top, "body", f, (b["at"] as Vector2) - Vector2(0.0, hop), 1.0)


func _cell(on: Control, phase: String, f: int, at: Vector2, alpha: float, k := 1.0) -> void:
	var c: Dictionary = _cfg["tapes"][phase]
	var size := Vector2(c["frame_w"], c["frame_h"])
	var cols := int(c["cols"])
	var src := Rect2(Vector2(f % cols, f / cols) * size, size)
	var box := Rect2((at - Vector2(c["anchor"][0], c["anchor"][1]) * k).snapped(Vector2(2, 2)), size * k)
	on.draw_texture_rect_region(_tex[phase], box, src, Color(Color.WHITE, alpha))


func _num(key: String) -> float:
	return float(_cfg["params"][key])


## Kontekst samych taśm: znikają same, więc hub nie musi go pilnować.
func _ctx() -> RefCounted:
	var c: RefCounted = hub.field_box()
	c.hub = hub
	c.id = SPELL
	c.cfg = _cfg
	c.low = hub._low
	c.board = hub._board
	c.sky = hub._sky
	c.still = Settings.reduce_motion
	return c
