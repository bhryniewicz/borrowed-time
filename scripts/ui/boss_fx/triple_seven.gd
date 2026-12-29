# Potrójna Siódemka (boss losowy 7) – wygląd automatu (28.12.2026, ROBOCZE; logika:
# scripts/systems/boss_abilities/triple_seven.gd).
# Kręcenie: boss szarpie dźwignię (taśma ataku), nad głową automat z jego piersi, bębny stają po kolei na wyniku. Pod
# automatem: co się stanie i za ile sekund, niżej licznik przebicia (Dusze wydane / potrzebne). Młot: od razu wisi nad
# wskazaną pułapką, z zapowiedzią unosi się coraz wyżej, spada i leży na niej, dopóki stoi. Monety: lecą z licznika do
# piersi. Trzy siódemki: pierś otwarta, widać serce i ile sekund. Przebicie: Dusze lecą w automat, ten szarzeje i spada.
# Przy pasku życia: kiedy kręci, szanse i zdanie zapowiedzi. Stan ze snapshotu, zdarzenia dają same efekty.
# „Ogranicz ruch”: bez wirowania, lotów, pulsu i odłamków; wynik, sekundy i liczby zostają.
extends Control

const SHADER := preload("res://shaders/boss_fx_triple_seven_reels.gdshader")
const ID := "triple_seven"
const FRAME := &"boss_fx_triple_seven_frame"
const REEL := &"boss_fx_triple_seven_reel"
const HAMMER := &"boss_fx_triple_seven_hammer"
const CHIP := &"boss_fx_triple_seven_chip"
const OPEN := &"boss_fx_triple_seven_open"
const ICONS := {"coins": &"icon_coin", "hammer": &"boss_fx_triple_seven_icon_hammer",
	"jackpot": &"boss_fx_triple_seven_icon_seven"}
const SPIN_ICON := &"boss_fx_triple_seven_icon"
const SOUL := &"icon_soul"
const ROWS: Array[String] = ["coins", "hammer", "jackpot"]  # symbole na pasku od góry
const K := 0.36
const MID := Vector2(256, 256)
const GLASS := Rect2(92, 156, 328, 200)  # okna w kadrze ramy
const DATA := "res://data/boss_fx/triple_seven.json"  # okno bębnów w skrzyni na każdej klatce taśm
const HEAD := -280.0  # kapelusz
const FIELD := Rect2(110, 270, 1230, 500)  # tu mieści się środek znaku
const LOW := 50.0  # o tyle znak może zejść na głowę, zanim odsunie się na bok
const ASIDE := Vector2(250, 150)
const EDGE_X := 400.0
const FOLLOW := 10.0
const SPIN_S: Array[float] = [0.55, 0.75, 0.95]  # kiedy staje bęben
const PULL_S := 1.5  # taśma dźwigni; jej klatka ciosu wypada, gdy staje ostatni bęben
const PULL := &"boss_fig_triple_seven_attack"
const KH := 0.42  # młot
const PIVOT := Vector2(364, 192)  # koniec trzonka w kadrze
const FACE_AT := Vector2(102, 298)  # bijąca strona obucha w kadrze
const TOP_OF_TRAP := Vector2(48, -4)  # gdzie młot uderza, od rogu Maszyny
const TRAP_BOX := Rect2(-18, -26, 132, 134)
const LIFT := Vector2(30, 68)  # kąt młota: początek zapowiedzi, tuż przed ciosem (°)
const SLAM_S := 0.13
const DROP_S := 0.8  # unieważniony automat spada
const FLY_S := 0.7
const FLY_GAP := 0.045
const CHIPS := 16
const SOULS := 10
const COINS_BOX := Vector2(1660, 60)  # zapas, gdy nie ma licznika w panelu
const SOULS_AT := Vector2(1661, 754)  # licznik Dusz w panelu bojowym
const PARTS := 18
const PART_S := 0.6
const GRAVITY := 700.0
const NOTE_S := 1.4
const PAD := Vector2(10, 6)
const ICON := 28.0
const U := 3.0
const HUD_GAP := 14.0
const GLOW := Color(1.0, 0.36, 0.26)

var _hub: Control
var _s: Dictionary = {}
var _told: Dictionary = {}
var _ability: Dictionary = {}
var _alive := false
var _t := 0.0
var _spin_t := INF
var _shown := Vector2.ZERO
var _side := 0.0
var _feet := Vector2.ZERO
var _spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))["chest"]
var _chest_px := Vector2(7, -147)  # okno bębnów, px ekranu od stóp
var _from := [0.0, 0.0, 0.0]  # skąd ruszają bębny
var _row := 0  # wynik na bębnach
var _dead_t := INF
var _pin := {}  # młot na pułapce: {id, t, until}
var _open_until := 0
var _open_t := INF
var _flights: Array[Dictionary] = []  # {soul, t, i}
var _parts: Array[Dictionary] = []  # {at, v, t, col, px}
var _note := {}  # {text, t}
var _reels := ColorRect.new()
var _cab := Control.new()
var _mat := ShaderMaterial.new()
var _status := Control.new()
var _top := Control.new()
var _light := Control.new()
var _glow := GradientTexture2D.new()


func _init() -> void:
	name = "BossFxTripleSeven"
	_mat.shader = SHADER
	_reels.material = _mat
	_reels.position = GLASS.position - MID
	_reels.size = GLASS.size
	_cab.size = MID * 2.0
	_cab.add_child(_reels)
	var rim := TextureRect.new()
	rim.name = "Frame"
	rim.position = -MID
	_cab.add_child(rim)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	_glow.gradient = Gradient.new()
	_glow.gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	_glow.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_status.name = "BossFxTripleSevenHud"
	_top.name = "BossFxTripleSevenTop"
	for c: Control in [self, _cab, rim, _reels, _status, _top, _light]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Control in [_status, _top, _light]:
		c.size = Vector2(1920, 1200)
	_light.draw.connect(_draw_light)
	_status.draw.connect(_draw_hud)
	_top.draw.connect(_draw_top)


func setup(layer: Control) -> void:
	_hub = layer
	_mat.set_shader_parameter(&"strip", UiAssets.texture(REEL))
	(_cab.get_node(^"Frame") as TextureRect).texture = UiAssets.texture(FRAME)
	for c: Control in [self, _status, _top]:
		c.texture_filter = UiAssets.texture_filter(FRAME)
	add_child(_light)
	_light.show_behind_parent = true
	_cab.show_behind_parent = true
	_cab.visible = false
	add_child(_cab)
	_hub.hud.add_child(_status)
	var loss := get_tree().root.find_child("TimeLossFx", true, false)  # pierwsza warstwa nad prawym panelem
	if loss != null:
		loss.add_sibling(_top)
	else:
		add_child(_top)
	EventBus.boss_ability_fired.connect(_on_fired)


func _exit_tree() -> void:
	_release_pose()
	for c: Control in [_status, _top]:
		if is_instance_valid(c):
			c.queue_free()


func update(snap: Dictionary) -> void:
	var delta := get_process_delta_time()
	_t += delta
	_spin_t += delta
	_dead_t += delta
	_open_t += delta
	var phase: Dictionary = snap.get("phase", {})
	var boss: Dictionary = phase.get("boss", {})
	_ability = boss.get("ability", {})
	_s = _ability.get("state", {})
	_told = _ability.get("announced", {})
	var fight := str(phase.get("phase", "")) == "horde" and bool(_ability.get("active", false))
	var fig: BossFigure = _hub.boss()
	_alive = fight and fig != null and fig.visible and float(boss.get("hp", 0)) > 0.0
	if fig != null and fig.active():
		_feet = fig.position
	if not fight:
		_pin = {}
		_open_until = 0
	_place_sign(delta)
	_pose_cab()
	_pose_boss(fig)
	_step(delta)
	_status.visible = fight and _hub.hud.boss.visible
	for c: Control in [self, _light, _status, _top]:
		c.queue_redraw()


func _result() -> String:
	return str(_s.get("result", ""))


## 0–1: jak blisko skutek.
func _near() -> float:
	var lead := float(DB.boss_ability(ID)["lead_s"])
	return 1.0 - clampf(float(_s.get("effect_in_s", lead)) / maxf(0.1, lead), 0.0, 1.0)


func _settled() -> bool:
	return Settings.reduce_motion or _spin_t >= SPIN_S[2]


# --- automat nad głową -------------------------------------------------------------------------------------------

func _place_sign(delta: float) -> void:
	if not _alive:
		return
	var above := _feet + Vector2(0, HEAD - MID.y * K - 92.0)
	var want := 0.0
	if above.y < FIELD.position.y - LOW:
		want = 1.0 if _feet.x < EDGE_X else -1.0
	if _shown == Vector2.ZERO or Settings.reduce_motion or not _cab.visible:
		_side = want
	_side = lerpf(_side, want, 1.0 - exp(-FOLLOW * delta))
	_shown = (above + Vector2(_side, absf(_side)) * ASIDE).clamp(FIELD.position, FIELD.end).round()


func _pose_cab() -> void:
	var calm := Settings.reduce_motion
	var falling := _dead_t < (NOTE_S if calm else DROP_S)
	_cab.visible = _alive and (_result() != "" or falling)
	if not _cab.visible:
		return
	if _result() != "" and _spin_t > PULL_S:
		_row = ROWS.find(_result())  # po wczytaniu gry kręcenia nie było
	var turn := Vector3.ONE * _row
	var blur := Vector3.ZERO
	if not _settled():
		for i in 3:
			var u := clampf(_spin_t / SPIN_S[i], 0.0, 1.0)
			var full := 9.0 + 3.0 * i + _row  # pełne obroty, więc staje dokładnie na wyniku
			turn[i] = lerpf(float(_from[i]), full, 1.0 - (1.0 - u) * (1.0 - u))
			blur[i] = 0.55 * (1.0 - u)
	var near := _near() if _result() != "" else 0.0
	_mat.set_shader_parameter(&"turn", turn)
	_mat.set_shader_parameter(&"blur", blur)
	_mat.set_shader_parameter(&"heat", near if calm else near * (0.75 + 0.25 * sin(_t * TAU * lerpf(1.0, 2.5, near))))
	_mat.set_shader_parameter(&"dead", 1.0 if falling else 0.0)
	var pop := 1.0 if calm else minf(1.0, _spin_t / 0.16)
	_cab.scale = Vector2.ONE * K * lerpf(0.6, 1.0, pop)
	_cab.position = _shown
	_cab.rotation = 0.0
	_cab.modulate.a = 1.0
	if falling and not calm:
		var u := _dead_t / DROP_S
		_cab.position += Vector2(26.0 * u, 230.0 * u * u - 46.0 * u)
		_cab.rotation = 0.5 * u
		_cab.modulate.a = 1.0 - smoothstep(0.55, 1.0, u)


## Szarpnięcie dźwigni: gotowa taśma ataku.
func _pose_boss(fig: BossFigure) -> void:
	if fig == null or not fig.active() or Settings.reduce_motion:
		return
	if _spin_t < PULL_S:
		fig.act = &"attack"
		var e := UiAssets.entry(PULL)
		var hit := float(e["hit_frame"])
		var last := float(e["frames"]) - 1.0
		fig.act_frame = int(remap(_spin_t, 0.0, SPIN_S[2], 0.0, hit) if _spin_t < SPIN_S[2] \
				else remap(_spin_t, SPIN_S[2], PULL_S, hit, last))
	elif fig.act == &"attack":
		fig.act = &""


func _release_pose() -> void:
	var fig: BossFigure = _hub.boss() if _hub != null and is_inside_tree() else null
	if fig != null and fig.act == &"attack":
		fig.act = &""


# --- zdarzenia ---------------------------------------------------------------------------------------------------

func _on_fired(p: Dictionary) -> void:
	if str(p.get("boss", ID)) != ID:
		return
	match str(p.get("ability", "")):
		"spin":
			_from = [float(_row), float(_row), float(_row)]
			_row = ROWS.find(str(p["result"]))
			_spin_t = 0.0
			_dead_t = INF
		"coins":
			if int(p.get("coins", 0)) > 0:
				_note = {"text": "-%d" % int(p["coins"]), "t": 0.0}
				_send(false, CHIPS)
		"hammer":
			if bool(p.get("applied", false)):
				_pin = {"id": int(p["machine"]), "t": 0.0,
					"until": Run.life_time_ticks + DB.balance.s_to_ticks(float(p["duration_s"]))}
		"jackpot":
			if bool(p.get("applied", false)):
				_open_until = Run.life_time_ticks + DB.balance.s_to_ticks(float(p["duration_s"]))
				_open_t = 0.0
				_burst(_chest(), 1.2, [Pal.GOLD, Pal.BONE, Pal.ALARM, Pal.BLOOD])
		"raised":
			_dead_t = 0.0
			_send(true, SOULS)


func _send(soul: bool, n: int) -> void:
	if Settings.reduce_motion:
		return
	for i in n:
		_flights.append({"soul": soul, "t": -i * FLY_GAP, "i": i})


func _step(delta: float) -> void:
	if not _pin.is_empty():
		var before := float(_pin["t"])
		_pin["t"] = before + delta
		if before < SLAM_S and float(_pin["t"]) >= SLAM_S:
			_burst(_trap(int(_pin["id"])) + TOP_OF_TRAP, 1.0, [Pal.STEEL, Pal.ASH_LIGHT, Pal.SCAB, Pal.GOLD])
		if int(_pin["until"]) <= Run.life_time_ticks:
			_pin = {}
	for f in _flights:
		f["t"] = float(f["t"]) + delta
	_flights = _flights.filter(func(f: Dictionary) -> bool: return float(f["t"]) < FLY_S)
	for p in _parts:
		p["t"] = float(p["t"]) + delta
		p["v"] = (p["v"] as Vector2) + Vector2(0, GRAVITY * delta)
		p["at"] = (p["at"] as Vector2) + (p["v"] as Vector2) * delta
	_parts = _parts.filter(func(p: Dictionary) -> bool: return float(p["t"]) < PART_S)
	if not _note.is_empty():
		_note["t"] = float(_note["t"]) + delta
		if float(_note["t"]) >= NOTE_S:
			_note = {}


func _burst(at: Vector2, power: float, cols: Array) -> void:
	if Settings.reduce_motion:
		return
	for i in PARTS:
		var a := -PI * (i + 0.5) / PARTS
		var h := absf(fmod(sin(i * 12.99 + at.x) * 437.58, 1.0))
		_parts.append({"at": at, "v": Vector2(cos(a) * 300.0, sin(a) * 260.0 - 60.0) * (0.45 + h) * power, "t": 0.0,
			"col": cols[i % cols.size()], "px": roundf(4.0 + h * 5.0)})


## Skrzynia podskakuje i siada, więc miejsce jest z klatki taśmy (czytane przy rysowaniu, już po ruchu figury).
func _chest() -> Vector2:
	var fig: BossFigure = _hub.boss()
	var list: Array = _spots.get(String(fig._tape.state), []) if fig != null and fig.active() else []
	if fig != null and fig._tape.frame < list.size():
		var at: Array = list[fig._tape.frame]
		var k := fig._sprite.size.y / maxf(1.0, fig._sprite.texture.get_height())
		_chest_px = Vector2(float(at[0]) * fig._body.scale.x, float(at[1])) * k
	return _feet + _chest_px


func _trap(id: int) -> Vector2:
	var m: MachineView = _hub.floor_view.view(id)
	return m.position if m != null else Vector2(-1000, -1000)


func _opened() -> bool:
	return _alive and float(_ability.get("damage_taken_mult", 1.0)) > 1.0


# --- rysunek na sali ---------------------------------------------------------------------------------------------

func _draw() -> void:
	if _opened():
		_draw_open()
	if not _pin.is_empty():
		var up := 0.0 if Settings.reduce_motion else 1.0 - minf(1.0, float(_pin["t"]) / SLAM_S)
		_draw_hammer(int(_pin["id"]), LIFT.y * up)
	elif _alive and _result() == "hammer" and not (_s["targets"] as Array).is_empty():
		_draw_aim(int(_s["targets"][0]))
	for p in _parts:
		var px := float(p["px"])
		draw_rect(Rect2((p["at"] as Vector2).round() - Vector2(px, px) * 0.5, Vector2(px, px)), p["col"])
	if _alive and _result() != "":
		_draw_told()
	elif _opened():
		var left := maxi(0, ceili(DB.balance.ticks_to_s(_open_until - Run.life_time_ticks))) if _open_until > 0 else 0
		var text := "+%d%%" % roundi((float(_ability["damage_taken_mult"]) - 1.0) * 100.0)
		text += " · %d s" % left if left > 0 else ""
		_plate(self, text, Vector2(_feet.x, _feet.y + HEAD - 44.0), Pal.GOLD, &"icon_kill")
	if not _note.is_empty() and _alive:
		var rise := 0.0 if Settings.reduce_motion else roundf(34.0 * float(_note["t"]) / NOTE_S)
		_plate(self, str(_note["text"]), Vector2(_feet.x, _feet.y + HEAD - 44.0 - rise), Pal.ALARM, &"icon_coin")


## Pod automatem: skutek i sekundy, niżej przebicie.
func _draw_told() -> void:
	var at := _shown + Vector2(0, MID.y * K - 6.0)
	var secs := "%d s" % ceili(float(_s["effect_in_s"]))
	if not _settled():
		_plate(self, "? · " + secs, at, Pal.PANEL)
		return
	match _result():
		"coins":
			_plate(self, "-%d · %s" % [int(_s["coins"]), secs], at, Pal.ALARM, ICONS["coins"])
		"hammer":
			_plate(self, secs, at, Pal.ALARM, ICONS["hammer"])
		"jackpot":
			var pct := int((_told.get("args", {}) as Dictionary).get("pct", 0))
			_plate(self, "+%d%% · %s" % [pct, secs], at, Pal.GOLD, &"icon_kill")
	var r: Dictionary = _s["raise"]
	if bool(r["can"]):
		_plate(self, "%d / %d" % [int(r["paid"]), int(r["need"])], at + Vector2(0, 42), Pal.STEEL_DARK, SOUL,
			float(r["paid"]) / maxf(1.0, float(r["need"])))


func _draw_aim(id: int) -> void:
	if not _settled():
		return
	var at := _trap(id)
	var near := _near()
	var shake := 0.0 if Settings.reduce_motion or near < 0.75 else sin(_t * 44.0) * 1.6
	var box := Rect2(at + TRAP_BOX.position, TRAP_BOX.size)
	_corners(box, Pal.ALARM)
	_draw_hammer(id, lerpf(LIFT.x, LIFT.y, near * near) + shake)
	_plate(self, "%d s" % ceili(float(_s["effect_in_s"])), Vector2(box.get_center().x, box.end.y - 24.0), Pal.ALARM,
		ICONS["hammer"])


## Młot obrócony wokół końca trzonka o `deg` w górę; 0 = leży na pułapce.
func _draw_hammer(id: int, deg: float) -> void:
	var hit := _trap(id) + TOP_OF_TRAP
	draw_set_transform(hit + (PIVOT - FACE_AT) * KH, deg_to_rad(deg), Vector2(KH, KH))
	draw_texture(UiAssets.texture(HAMMER), -PIVOT)
	draw_set_transform(Vector2.ZERO)


func _draw_open() -> void:
	var calm := Settings.reduce_motion
	var beat := 0.0 if calm else pow(maxf(0.0, sin(_t * TAU * 1.1)), 4.0)
	var k := 0.30 * (1.0 if calm else lerpf(0.4, 1.0, minf(1.0, _open_t / 0.18))) * (1.0 + 0.05 * beat)
	var tex := UiAssets.texture(OPEN)
	draw_texture_rect(tex, Rect2(_chest() - tex.get_size() * k * 0.5, tex.get_size() * k), false)


## Światło pod znakami: automat nad głową, otwarta pierś, promienie.
func _draw_light() -> void:
	if _cab.visible and _dead_t > DROP_S:
		var r := 150.0 + 40.0 * _near()
		_light.draw_texture_rect(_glow, Rect2(_shown - Vector2(r, r), Vector2(r, r) * 2.0), false,
			Color(GLOW, 0.22 + 0.2 * _near()))
	if not _opened():
		return
	var at := _chest()
	var calm := Settings.reduce_motion
	var beat := 0.0 if calm else pow(maxf(0.0, sin(_t * TAU * 1.1)), 4.0)
	_light.draw_texture_rect(_glow, Rect2(at - Vector2(150, 150), Vector2(300, 300)), false,
		Color(GLOW, 0.55 + 0.25 * beat))
	for i in 9:
		var a := i / 9.0 * TAU + (0.0 if calm else _t * 0.25)
		var far := 150.0 + 45.0 * sin(i * 2.7)
		var dir := Vector2.from_angle(a)
		var wide := dir.orthogonal() * (13.0 + 5.0 * sin(i * 4.1))
		_light.draw_polygon(PackedVector2Array([at, at + dir * far + wide, at + dir * far - wide]),
			PackedColorArray([Color(GLOW, 0.5), Color(GLOW, 0.0), Color(GLOW, 0.0)]))


func _corners(b: Rect2, col: Color) -> void:
	for i in 4:
		var p := Vector2(b.position.x if i % 2 == 0 else b.end.x, b.position.y if i < 2 else b.end.y)
		var d := Vector2(1 if i % 2 == 0 else -1, 1 if i < 2 else -1)
		for w: Array in [[Pal.VOID, 9.0, 1.5], [col, 5.0, 0.0]]:
			var o := d * float(w[2])
			draw_line(p - o, p - o + Vector2(d.x * (24.0 + float(w[2]) * 2.0), 0), w[0], float(w[1]))
			draw_line(p - o, p - o + Vector2(0, d.y * (24.0 + float(w[2]) * 2.0)), w[0], float(w[1]))


# --- loty nad panelem --------------------------------------------------------------------------------------------

func _draw_top() -> void:
	if _flights.is_empty():
		return
	var back := _top.get_global_transform().affine_inverse()
	var goal := back * (_hub.get_global_transform() * _chest())
	var cab := back * (_hub.get_global_transform() * _shown)
	var chip := UiAssets.texture(CHIP)
	for f in _flights:
		var u := float(f["t"]) / FLY_S
		if u <= 0.0:
			continue
		u = u * u * (3.0 - 2.0 * u)
		var i := int(f["i"])
		var from := back * (SOULS_AT if bool(f["soul"]) else _coins_at())
		var to := cab if bool(f["soul"]) else goal
		var mid := (from + to) * 0.5 + Vector2(sin(i * 1.7) * 70.0, sin(i * 2.4) * 100.0 - 90.0)
		var at := from.lerp(mid, u).lerp(mid.lerp(to, u), u)
		if bool(f["soul"]):
			_top.draw_texture_rect(UiAssets.texture(SOUL), Rect2((at - Vector2(16, 16)).round(), Vector2(32, 32)), false)
			continue
		var px := chip.get_height()
		var cell := posmod(int(float(f["t"]) * 14.0) + i, 4)
		_top.draw_texture_rect_region(chip, Rect2(at - Vector2(21, 21), Vector2(42, 42)), Rect2(cell * px, 0, px, px))


## Licznik monet w prawym panelu (ekran).
func _coins_at() -> Vector2:
	for row: ResourceRowJ4 in get_tree().root.find_children("*", "ResourceRowJ4", true, false):
		if row.is_visible_in_tree():
			return row.anchor("blood")
	return COINS_BOX


# --- przy pasku bossa --------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	var bar: Control = _hub.hud.boss
	var x := bar.position.x + PhaseBossBar.FULL.x + HUD_GAP
	var y := bar.position.y + PhaseHud.ASIDE_DOWN
	if _result() == "":
		_row_at(Vector2(x, y), tr("BOSS_TRIPLE_SEVEN_HUD_NEXT").format({"s": ceili(float(_s["next_in_s"]))}), SPIN_ICON,
			Pal.PANEL)
	else:
		_row_at(Vector2(x, y), "%d s" % ceili(float(_s["effect_in_s"])), ICONS[_result()] if _settled() else SPIN_ICON,
			Pal.GOLD if _result() == "jackpot" and _settled() else Pal.ALARM)
	var odds: Dictionary = _s["odds"]
	for r in ROWS:
		x += _chance(Vector2(x, y + 44.0), "%d%%" % int(odds[r]), ICONS[r],
			Pal.ALARM if _result() == r and _settled() else Pal.PANEL) + 4.0
	if _told.is_empty() or _result() != "" and not _settled():
		return
	var args := (_told["args"] as Dictionary).duplicate()
	if _result() != "":
		args.merge({"s": ceili(float(_told["left_s"])), "coins": int(_s["coins"])}, true)
	for k: String in args:
		if args[k] is float:
			args[k] = int(args[k])
	_hub.told.say(tr(str(_told["text_key"])).format(args),
		Pal.GOLD if _result() == "jackpot" else Pal.ALARM if _result() != "" else Pal.PANEL, &"", 0.0,
		get_global_transform() * _shown if _cab.visible else Vector2.INF)


## Szansa: ciasna płytka, trzy mieszczą się między paskiem a panelem; zwraca szerokość.
func _chance(at: Vector2, text: String, icon: StringName, edge: Color) -> float:
	var f := _status.get_theme_font(&"font", &"LabelTitle")
	var px := _status.get_theme_font_size(&"font_size", &"LabelTitle")
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var r := Rect2(at.round(), Vector2(roundf(tw + 36.0), px + PAD.y * 2.0))
	PhaseBossBar.plate(_status, r)
	if edge != Pal.PANEL:
		_status.draw_rect(r.grow(-1.0), edge, false, 2.0)
	_status.draw_texture_rect(UiAssets.texture(icon), Rect2(r.position + Vector2(5, 7), Vector2(22, 22)), false)
	PhaseBossBar.say(_status, f, px, text, Vector2(r.end.x - 6.0 - tw * 0.5, r.get_center().y - 1.0), Pal.BONE)
	return r.size.x


## Płytka od lewej; zwraca szerokość.
func _row_at(at: Vector2, text: String, icon: StringName, edge: Color) -> float:
	var w := _width(_status, text, icon)
	_plate(_status, text, at + Vector2(w * 0.5, 0), edge, icon)
	return w


static func _width(c: Control, text: String, icon: StringName) -> float:
	var px := c.get_theme_font_size(&"font_size", &"LabelTitle")
	var w := c.get_theme_font(&"font", &"LabelTitle").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return roundf(w + PAD.x * 2.0 + (ICON + 6.0 if icon != &"" else 0.0))


## Płytka HUD-u z napisem, środek góry w `at`; `fill` ≥ 0 – kreska postępu u dołu.
static func _plate(c: Control, text: String, at: Vector2, edge: Color, icon := &"", fill := -1.0) -> void:
	var px := c.get_theme_font_size(&"font_size", &"LabelTitle")
	var w := _width(c, text, icon)
	var r := Rect2(Vector2(at.x - w * 0.5, at.y).round(), Vector2(w, px + PAD.y * 2.0 + 2.0))
	c.draw_rect(Rect2(r.position + Vector2(U, U), r.size), Pal.INK)
	c.draw_rect(r, Pal.VOID)
	c.draw_rect(r.grow(-1.0), edge)
	c.draw_rect(r.grow(-U), Pal.VOID_2)
	if fill >= 0.0:
		var part := roundf((w - U * 2.0) * minf(1.0, fill))
		c.draw_rect(Rect2(r.position + Vector2(U, r.size.y - 8.0), Vector2(part, 5.0)), Pal.STEEL)
	var shift := 0.0
	if icon != &"":
		var tex := UiAssets.texture(icon)
		c.draw_texture_rect(tex, Rect2(r.position + Vector2(PAD.x, (r.size.y - ICON) * 0.5), Vector2(ICON, ICON)), false)
		shift = (ICON + 6.0) * 0.5
	PhaseBossBar.say(c, c.get_theme_font(&"font", &"LabelTitle"), px, text, r.get_center() + Vector2(shift, -1), Pal.BONE)
