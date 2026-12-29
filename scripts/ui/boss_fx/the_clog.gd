# Zator (boss 6) – wygląd twarzy i szlamu (28.12.2026, ROBOCZE; logika: scripts/systems/boss_abilities/the_clog.gd).
# Przed PLAY: przy wejściu każdej twarzy kałuża i maska z progiem życia („90%”). Odrywanie: twarz wybrzusza się na
# bossie, kałuża wskazanego wejścia rośnie, tabliczki odliczają. Potem twarz leci łukiem do wejścia i wychodzi stamtąd
# jako własna postać: stwór logiki dostaje jej skórę (klatki z marszu, ciosu, trafienia i śmierci `Damned`). Nad nią
# sekundy do powrotu; gdy wraca – czerwona tabliczka z leczeniem i nitka szlamu do bossa. Powrót: twarz wlatuje
# w bossa, „+N”. Szlam: kałuża pod Maszyną rośnie przez zapowiedź i stoi, póki Maszyna jest wolniejsza.
# Na pasku życia maski nad progami (szara = dobita), obok paska – o ile więcej obrażeń dostaje boss.
# „Ogranicz ruch”: bez lotu, drżenia i kropel; twarz stoi na jednej klatce, liczby zostają.
extends Control

const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const ID := "the_clog"
const FACE := &"boss_fx_the_clog_face"
const ICON := &"boss_fx_the_clog_icon"
const ICON_DEAD := &"boss_fx_the_clog_icon_dead"
const GOO := &"boss_fx_the_clog_goo"
const SLOW := &"icon_state_slow"
const WEAK := &"icon_kill"
const PLANNED: Array[String] = ["prep_start", "break", "horde_ready"]
const ATTACHED := "attached"
const TEARING := "tearing"
const ENTERING := "entering"
const OUT := "out"
const DEAD := "dead"
const RETURNED := "returned"
const CELL := Vector2(296, 196)  # klatka taśmy twarzy
const FEET := Vector2(128, 186)
const BALL := Vector2(136, 96)  # środek głowy w klatce lotu
const K := 0.62  # px ekranu na px taśmy
const LOOP_PX := 57.7  # droga na pętlę marszu: podpora 0,9 j. × 62 px × K / 0,6
const WALK := Vector2i(0, 12)  # pierwsza klatka i liczba
const STRIKE := Vector2i(12, 5)
const HURT := 17
const DIE := Vector2i(18, 6)
const FLY := 24
const TOP := 100.0  # głowa twarzy nad stopami
const DATA := "res://data/boss_fx/the_clog.json"  # ujście na barku i okno w brzuchu na każdej klatce taśm
const FLY_S := 0.6
const FLY_ARC := 150.0
const POP_S := 1.1
const POP_UP := 44.0
const FIELD := Rect2(60, 150, 1420, 720)  # tu mieści się maska przy wejściu
const SIGN_UP := 68.0
const SIGN_NEAR := 170.0  # twarz bliżej wejścia zasłania jego maskę
const SIGN := 64.0
const SIGN_GAP := 92.0
const GOO_K := 1.0
const GOO_REST := 0.6
const GOO_IN := 6.0  # 1/s
const TRAP_FOOT := Vector2(48, 88)
const TRAP_SIGN := Vector2(48, -34)
const BAR_ICON := 30.0
const BAR_ICON_Y := 31.0  # pod rynną, od jej góry (nad paskiem nie ma miejsca)
const TINT := Color(0.88, 0.83, 0.94)  # bliżej tonów bossa
const HUD_GAP := 14.0
const TOLD_DOWN := 10.0  # zdanie zapowiedzi pod maskami paska
const SMALL := 28.0
const PAD := Vector2(12, 7)
const U := 3.0
const DIM := Color(1, 1, 1, 0.55)
const DROPS := 18
const DROP_S := 0.6
const GRAVITY := 700.0

var _hub: Control
var _s: Dictionary = {}
var _told: Dictionary = {}
var _faces: Array = []
var _fight := false
var _show := false
var _t := 0.0
var _skins: Dictionary = {}  # id stwora → {d: Damned, node: TextureRect, tex: AtlasTexture}
var _last: Dictionary = {}  # nr twarzy → ostatnie stopy na sali
var _pools: Dictionary = {}  # klucz (wejście albo Maszyna) → {node, k}
var _flights: Array[Dictionary] = []  # {from, to, t, heal, face}
var _pops: Array[Dictionary] = []  # {text, t}
var _drops: Array[Dictionary] = []  # {at, v, t, r, col}
var _slowed: Dictionary = {}  # id Maszyny → tick końca szlamu
var _spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
var _status := Control.new()


func _init() -> void:
	name = "BossFxTheClog"
	_status.name = "BossFxTheClogHud"
	_status.draw.connect(_draw_hud)
	for c: Control in [self, _status]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(layer: Control) -> void:
	_hub = layer
	for c: Control in [self, _status]:
		c.texture_filter = UiAssets.texture_filter(FACE)
	_hub.hud.add_child(_status)
	EventBus.boss_ability_fired.connect(_on_fired)


func _exit_tree() -> void:
	_status.queue_free()
	for key: String in _pools:
		(_pools[key]["node"] as Node).queue_free()
	for vid: int in _skins:
		var d: Variant = _skins[vid]["d"]
		if is_instance_valid(d):
			(_skins[vid]["node"] as Node).queue_free()
			(d as Damned)._sprite.visible = true


func update(snap: Dictionary) -> void:
	var delta := get_process_delta_time()
	_t += delta
	var phase: Dictionary = snap.get("phase", {})
	var ability: Dictionary = (phase.get("boss", {}) as Dictionary).get("ability", {})
	_s = ability.get("state", {})
	_told = ability.get("announced", {})
	_faces = _s.get("faces", [])
	_fight = str(phase.get("phase", "")) == "horde"
	_show = _fight or str(phase.get("phase", "")) in PLANNED
	_sync_skins()
	_sync_pools(delta)
	_step(delta)
	_status.visible = _fight and _hub.hud.boss.visible
	_status.queue_redraw()
	queue_redraw()


# --- twarz na sali ---------------------------------------------------------------------------------------------

func _sync_skins() -> void:
	for i in _faces.size():
		var vid := int(_faces[i]["victim"])
		var d: Damned = _hub.wall.figure(vid) if vid >= 0 else null
		if d == null:
			continue
		_last[i] = d.position
		d.modulate.a = 0.0 if _flying(i) else maxf(d.modulate.a, 1.0 if d._fade <= 0.0 else 0.0)
		if not _skins.has(vid):
			_skins[vid] = _dress(d)
	for vid: int in _skins.keys():
		if is_instance_valid(_skins[vid]["d"]):
			_pose(_skins[vid])
		else:
			_skins.erase(vid)


## Postać twarzy zamiast sprite'a stwora: ten sam materiał (błysk, dym, kontur) i ten sam węzeł zwrotu.
func _dress(d: Damned) -> Dictionary:
	var tex := AtlasTexture.new()
	tex.atlas = UiAssets.texture(FACE)
	tex.filter_clip = true
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture_filter = UiAssets.texture_filter(FACE)
	r.material = d._mat
	r.texture = tex
	r.size = CELL * K
	r.position = -FEET * K
	r.self_modulate = TINT
	d._figure.add_child(r)
	d._sprite.visible = false
	return {"d": d, "node": r, "tex": tex}


static func _pose(skin: Dictionary) -> void:
	var d := skin["d"] as Damned
	var f := WALK.x
	if d.dying:
		var full := d._tape.length_s(&"die") if d._tape.state == &"die" else Damned.DIE_S
		f = DIE.x + mini(int(d._die_t / maxf(full, 0.1) * DIE.y), DIE.y - 1)
	elif Settings.reduce_motion:
		pass
	elif d._hit_t < Damned.HIT_S * 2.0:
		f = HURT
	elif d.attack_to != 0.0 and d._strike_u() < 1.0:
		f = STRIKE.x + int(d._strike_u() * STRIKE.y)
	else:
		f = WALK.x + posmod(int(d._way / LOOP_PX * WALK.y), WALK.y)
	(skin["tex"] as AtlasTexture).region = Rect2(Vector2(CELL.x * f, 0), CELL)


# --- kałuże ----------------------------------------------------------------------------------------------------

func _sync_pools(delta: float) -> void:
	var want := {}  # klucz → [miejsce, rozmiar]
	if _show:
		for i in _faces.size():
			var state := str(_faces[i]["state"])
			var at := _door(i)
			if at.is_finite() and state in [ATTACHED, TEARING, ENTERING]:
				var k := GOO_REST if state == ATTACHED else 1.0
				if state == TEARING:
					k = lerpf(1.0, GOO_REST, _left01(float(_faces[i]["left_s"]), "tear_lead_s"))
				var key := "door%d" % int(_faces[i]["entrance"])
				if not want.has(key) or float(want[key][1]) < k:
					want[key] = [at, k]
	var sludge: Dictionary = _s.get("sludge", {})
	for id: int in _slowed.keys():
		if int(_slowed[id]) <= Run.life_time_ticks or not _fight:
			_slowed.erase(id)
		else:
			want["trap%d" % id] = [_trap(id) + TRAP_FOOT, 1.25]
	if not sludge.is_empty():
		want["trap%d" % int(sludge["machine"])] = [_trap(int(sludge["machine"])) + TRAP_FOOT,
			lerpf(1.1, 0.35, _left01(float(sludge["left_s"]), "sludge_lead_s"))]
	for key: String in want:
		if not _pools.has(key):
			_pools[key] = {"node": _pool(), "k": 0.0}
	for key: String in _pools.keys():
		_step_pool(key, want.get(key, []), delta)


func _step_pool(key: String, want: Array, delta: float) -> void:
	var p: Dictionary = _pools[key]
	var goal := float(want[1]) if not want.is_empty() else 0.0
	p["k"] = goal if Settings.reduce_motion else lerpf(float(p["k"]), goal, minf(1.0, delta * GOO_IN))
	var node := p["node"] as TextureRect
	if goal == 0.0 and float(p["k"]) < 0.03:
		node.queue_free()
		_pools.erase(key)
		return
	if not want.is_empty():
		p["at"] = want[0]
	var breath := 0.0 if Settings.reduce_motion else 0.03 * sin(_t * 3.0)
	node.scale = Vector2.ONE * (GOO_K * float(p["k"]) + breath * float(p["k"]))
	node.position = ((p["at"] as Vector2) - node.size * 0.5).round()


func _pool() -> TextureRect:
	var r := UiAssets.sprite(GOO)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hub.under.add_child(r)
	r.pivot_offset = r.size * 0.5
	return r


## Część zapowiedzi, która jeszcze została: 1 → 0.
static func _left01(left: float, key: String) -> float:
	return clampf(left / maxf(0.1, float(DB.boss_ability(ID)[key])), 0.0, 1.0)


## Wejście twarzy `i` na posadzce (INF = sala bez dróg).
func _door(i: int) -> Vector2:
	var path := str(_faces[i]["path_id"])
	return LAYOUT.point_at(StringName(path), 0.0) if path != "" and LAYOUT.on() else Vector2.INF


func _trap(id: int) -> Vector2:
	var m: MachineView = _hub.floor_view.view(id)
	return m.position if m != null else Vector2(-1000, -1000)


# --- loty, krople, liczby --------------------------------------------------------------------------------------

func _on_fired(p: Dictionary) -> void:
	if str(p.get("boss", ID)) != ID:
		return
	var what := str(p.get("ability", ""))
	var i := int(p.get("face", -1))
	if what == "face_torn" and i < _faces.size() and _door(i).is_finite():
		_burst(_boss_at(&"shoulder"))
		_fly(_boss_at(&"shoulder"), _door(i) - Vector2(0, 30), 0, i)
	elif what == "face_killed":
		_burst((_last.get(i, Vector2(-1000, 0)) as Vector2) - Vector2(0, 50))
	elif what == "face_returned":
		_fly((_last.get(i, _boss_at(&"belly")) as Vector2) - Vector2(0, 50), Vector2.INF, roundi(float(p["healed"])))
	elif what == "faces_gone":
		for vid: int in _skins:
			if vid in (p["victims"] as Array) and is_instance_valid(_skins[vid]["d"]):
				_burst((_skins[vid]["d"] as Damned).position - Vector2(0, 40))
	elif what == "sludge" and bool(p["applied"]):
		_slowed[int(p["machine"])] = Run.life_time_ticks + DB.balance.s_to_ticks(float(p["duration_s"]))
		_burst(_trap(int(p["machine"])) + TRAP_FOOT)


## Lot twarzy; `to` = INF → do bossa, który idzie dalej.
func _fly(from: Vector2, to: Vector2, heal: int, face := -1) -> void:
	_flights.append({"face": face, "from": from, "to": to, "t": FLY_S if Settings.reduce_motion else 0.0, "heal": heal})


## Twarz `i` jeszcze leci do wejścia (postać na sali czeka z pokazaniem się).
func _flying(i: int) -> bool:
	return _flights.any(func(f: Dictionary) -> bool: return f["face"] == i)


## Miejsce na bossie (`shoulder`: tu odrywa się twarz, `belly`: tu wraca) z klatki jego taśmy – masa się przelewa.
func _boss_at(spot: StringName) -> Vector2:
	var fig: BossFigure = _hub.boss()
	if fig == null or not fig.active():
		return Vector2(-1000, -1000)
	var tapes: Dictionary = _spots[String(spot)]
	var list: Array = tapes.get(String(fig._tape.state), tapes["idle"])
	var at: Array = list[mini(fig._tape.frame, list.size() - 1)]
	var k := fig._sprite.size.y / maxf(1.0, fig._sprite.texture.get_height())
	return fig.position + Vector2(float(at[0]) * fig._body.scale.x, float(at[1])) * k


func _target(f: Dictionary) -> Vector2:
	var to: Vector2 = f["to"]
	return to if to.is_finite() else _boss_at(&"belly")


func _step(delta: float) -> void:
	for f in _flights:
		f["t"] = float(f["t"]) + delta
		if float(f["t"]) >= FLY_S:
			_burst(_target(f))
			if int(f["heal"]) > 0:
				_pops.append({"text": "+%d" % int(f["heal"]), "t": 0.0})
	_flights = _flights.filter(func(f: Dictionary) -> bool: return float(f["t"]) < FLY_S)
	for p in _pops:
		p["t"] = float(p["t"]) + delta
	_pops = _pops.filter(func(p: Dictionary) -> bool: return float(p["t"]) < POP_S)
	for p in _drops:
		p["t"] = float(p["t"]) + delta
		p["v"] = (p["v"] as Vector2) + Vector2(0, GRAVITY * delta)
		p["at"] = (p["at"] as Vector2) + (p["v"] as Vector2) * delta
	_drops = _drops.filter(func(p: Dictionary) -> bool: return float(p["t"]) < DROP_S)


func _burst(at: Vector2) -> void:
	if Settings.reduce_motion:
		return
	for i in DROPS:
		var u := float(i) / (DROPS - 1) * 2.0 - 1.0
		var h := absf(fmod(sin(i * 12.99 + at.x) * 437.58, 1.0))
		_drops.append({"at": at, "v": Vector2(u * 230.0, -120.0 - 220.0 * h), "t": 0.0, "r": 3.0 + h * 6.0,
			"col": [Pal.FLESH_DARK, Pal.SCAB_DEEP, Pal.SCAB, Pal.ASH_LIGHT][i % 4]})


# --- rysunek na sali -------------------------------------------------------------------------------------------

func _draw() -> void:
	if _show:
		for i in _faces.size():
			_draw_face(i)
	var sludge: Dictionary = _s.get("sludge", {})
	if not sludge.is_empty():
		_plate(self, "%d s" % ceili(float(sludge["left_s"])), _trap(int(sludge["machine"])) + TRAP_SIGN, Pal.ALARM, SLOW)
	for f in _flights:
		var u := float(f["t"]) / FLY_S
		var at := (f["from"] as Vector2).lerp(_target(f), u) - Vector2(0, sin(u * PI) * FLY_ARC)
		_ball(at, K, u * TAU * (1.0 if _target(f).x > (f["from"] as Vector2).x else -1.0))
	for p in _drops:
		draw_circle(p["at"], float(p["r"]) * (1.0 - 0.6 * float(p["t"]) / DROP_S), p["col"], true, -1.0, true)
	for p in _pops:
		var up := 0.0 if Settings.reduce_motion else roundf(POP_UP * float(p["t"]) / POP_S)
		_say_big(str(p["text"]), _boss_at(&"belly") - Vector2(0, 150.0 + up))


func _draw_face(i: int) -> void:
	var f: Dictionary = _faces[i]
	var secs := "%d s" % ceili(float(f["left_s"]))
	match str(f["state"]):
		ATTACHED:
			_sign(i, "%d%%" % int(f["at_pct"]), false)
		TEARING:
			_sign(i, secs, true)
			var u := 1.0 - _left01(float(f["left_s"]), "tear_lead_s")
			var shake := Vector2.ZERO if Settings.reduce_motion else Vector2(sin(_t * 31.0), cos(_t * 23.0)) * 3.0 * u
			_ball(_boss_at(&"shoulder") + shake - Vector2(0, 14.0 * u), K * lerpf(0.45, 0.95, u), 0.0)
		OUT:
			if not _flying(i):
				_draw_out(f, secs)


## Tabliczka nad twarzą na sali; w drodze powrotnej – z leczeniem i nitką szlamu do bossa.
func _draw_out(f: Dictionary, secs: String) -> void:
	var d: Damned = _hub.wall.figure(int(f["victim"]))
	if d == null or not d.visible or d.outside:
		return
	var back := bool(f["returning"])
	if back:
		_strand(d.position - Vector2(0, 58), _boss_at(&"belly"))
		secs += " · +%d%%" % int(DB.boss_ability(ID)["heal_pct"])
	_plate(self, secs, d.position - Vector2(0, TOP + 52.0), Pal.ALARM if back else Pal.PANEL)


func _strand(a: Vector2, b: Vector2) -> void:
	var pts := PackedVector2Array()
	var sag := minf(120.0, a.distance_to(b) * 0.22)
	for i in 25:
		var u := i / 24.0
		var w := 0.0 if Settings.reduce_motion else sin(u * 18.0 - _t * 7.0) * 4.0 * sin(u * PI)
		pts.append(a.lerp(b, u) + Vector2(0, sin(u * PI) * sag + w))
	draw_polyline(pts, Pal.VOID, 11.0, true)
	draw_polyline(pts, Pal.SCAB, 7.0, true)
	draw_polyline(pts, Pal.FLESH_DARK, 2.0, true)


## Maska przy wejściu; kilka twarzy z jednego wejścia stoi obok siebie.
func _sign(i: int, text: String, loud: bool) -> void:
	var door := _door(i)
	if not door.is_finite() or not loud and (_last_near(door) or _fight and _hub.on_boss(door - Vector2(0, SIGN_UP))):
		return
	var same: Array = range(_faces.size()).filter(func(j: int) -> bool:
		return _faces[j]["entrance"] == _faces[i]["entrance"] and str(_faces[j]["state"]) in [ATTACHED, TEARING])
	var at := door - Vector2(0, SIGN_UP)
	at = _clear_of_sheet(at.clamp(FIELD.position, FIELD.end))
	var row := SIGN_GAP * (same.size() - 1) * 0.5
	at.x = clampf(at.x, FIELD.position.x + row, FIELD.end.x - row) + SIGN_GAP * same.find(i) - row
	var px := SIGN * (1.25 if loud else 1.0)
	var col := DIM if _fight and not loud else Color.WHITE
	draw_texture_rect(UiAssets.texture(ICON), Rect2((at - Vector2(px * 0.5, px)).round(), Vector2(px, px)), false, col)
	_plate(self, text, at + Vector2(0, 4), Pal.ALARM if loud else Pal.PANEL)


## Tuż przy wejściu idzie teraz twarz z własną tabliczką.
func _last_near(door: Vector2) -> bool:
	return range(_faces.size()).any(func(j: int) -> bool:
		return str(_faces[j]["state"]) == OUT and (_last.get(j, Vector2.INF) as Vector2).distance_to(door) < SIGN_NEAR)


## Tabliczka przed PLAY i zdanie zapowiedzi zasłaniają kawałek pola – maska schodzi pod nie.
func _clear_of_sheet(at: Vector2) -> Vector2:
	for board: Rect2 in _hub.boards():
		var box := board.grow(SIGN)
		if box.has_point(at):
			at.y = box.end.y + PAD.y
	return at


func _ball(at: Vector2, k: float, turn: float) -> void:
	draw_set_transform(at, turn, Vector2.ONE * k)
	draw_texture_rect_region(UiAssets.texture(FACE), Rect2(-BALL, CELL), Rect2(Vector2(CELL.x * FLY, 0), CELL))
	draw_set_transform(Vector2.ZERO)


## Płytka HUD-u z napisem i ikoną, środek góry w `at`.
static func _plate(c: Control, text: String, at: Vector2, edge: Color, icon := &"") -> void:
	var f := c.get_theme_font(&"font", &"LabelTitle")
	var px := c.get_theme_font_size(&"font_size", &"LabelTitle")
	var ico := SMALL + 6.0 if icon != &"" else 0.0
	var w := roundf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + ico + PAD.x * 2.0
	var r := Rect2(Vector2(at.x - w * 0.5, at.y).round(), Vector2(w, px + PAD.y * 2.0))
	c.draw_rect(Rect2(r.position + Vector2(U, U), r.size), Pal.INK)
	c.draw_rect(r, Pal.VOID)
	c.draw_rect(r.grow(-1.0), edge)
	c.draw_rect(r.grow(-U), Pal.VOID_2)
	if icon != &"":
		var y := roundf(r.get_center().y - SMALL * 0.5)
		c.draw_texture_rect(UiAssets.texture(icon), Rect2(r.position.x + PAD.x, y, SMALL, SMALL), false)
	PhaseBossBar.say(c, f, px, text, r.get_center() + Vector2(ico * 0.5, -1), Pal.BONE)


func _say_big(text: String, at: Vector2) -> void:
	var f := get_theme_font(&"font", &"LabelTimer")
	var px := get_theme_font_size(&"font_size", &"LabelTimer")
	var x := roundf(at.x - f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5)
	draw_string_outline(f, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 10, Pal.VOID)
	draw_string(f, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.FLESH)


# --- przy pasku bossa ------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	var bar: Control = _hub.hud.boss
	var at := bar.position + PhaseBossBar.IN.position
	for f: Dictionary in _faces:
		var state := str(f["state"])
		var x := roundf(at.x + PhaseBossBar.IN.size.x * float(f["at_pct"]) / 100.0)
		var used := state != ATTACHED and state != TEARING
		PhaseBossBar.mark(_status, x, at.y, Pal.FLESH_DARK if used else Pal.BONE)
		var px := BAR_ICON * (1.25 if state == TEARING else 1.0)
		_status.draw_texture_rect(UiAssets.texture(ICON_DEAD if state == DEAD else ICON),
			Rect2(roundf(x - px * 0.5), at.y + BAR_ICON_Y, px, px), false, DIM if state in [OUT, RETURNED] else Color.WHITE)
	var weak := int(_s.get("weak_pct", 0))
	if weak > 0:
		var mid := bar.position + Vector2(PhaseBossBar.FULL.x + HUD_GAP + 62.0, PhaseBossBar.IN.position.y - 5.0)
		_plate(_status, "+%d%%" % weak, mid, Pal.PANEL, WEAK)
	if _told.is_empty():
		return
	var args := (_told["args"] as Dictionary).merged({"s": ceili(float(_told["left_s"]))}, true)
	_hub.told.say(tr(str(_told["text_key"])).format(args), Pal.ALARM, &"", TOLD_DOWN)
