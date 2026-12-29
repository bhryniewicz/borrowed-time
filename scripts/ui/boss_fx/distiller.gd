# Główny destylator (boss losowy 5) – wygląd kolby i łyku (28.12.2026, ROBOCZE; logika:
# scripts/systems/boss_abilities/distiller.gd).
# Kolba w brzuchu postaci pokazuje prawdziwe napełnienie: na szkło każdej klatki taśmy nakłada się wywar do poziomu.
# Zapowiedź łyku: z szyjki kolby wysuwa się wąż ze ssawką i przywiera do wskazanej komory w prawym panelu (albo do
# licznika Dusz), komora dostaje czerwone naroża i sekundy, nad głową stoi znak zaklęcia z tym samym odliczaniem. Łyk:
# ładunki płyną wężem do kolby. Zakrztuszenie: wąż odpada, z ust bucha opar. Pełna kolba wrze: nad głową kolba pęka
# w miarę obrażeń, a na pasku życia widać, ile by wyleczył. Potem rozprysk albo wypicie wywaru.
# W przerwie jasne naroża wskazują komorę, z której napiłby się teraz. Obok paska: kolba, ładunki i spowolnienie.
# Stan ze snapshotu, zdarzenia dają same efekty; czasy: data/boss_fx/distiller.json. „Ogranicz ruch”: wąż i poziom
# od razu na miejscu, bez przepływu, wrzenia, oparu i rozprysku; liczby zostają.
extends Control

const SHADER := preload("res://shaders/boss_fx_distiller_flask.gdshader")
const DATA := "res://data/boss_fx/distiller.json"
const ID := "distiller"
const GLASS := &"boss_fx_distiller_glass"
const MAP := &"boss_fx_distiller_map"
const CUP := &"boss_fx_distiller_cup"
const HOSE := &"boss_fx_distiller_hose"
const MOUNT := &"boss_fx_distiller_mount"
const PUFF := &"boss_fx_distiller_puff"
const BURST := &"boss_fx_distiller_burst"
const SYM := "reel_sym_%s"
const SOUL := &"icon_soul"
const AIM := "aim"
const BREW := "brew"
const CHAMBER := "chamber"
const AREA := Vector2(1920, 1080)  # węzeł bez rozmiaru wypada z rysowania
const BALL := 0.586  # średnica kuli w kadrze oprawy
const HEAD := -300.0
const FIELD := Rect2(110, 206, 1240, 604)  # tu mieści się środek znaku
const LINE_H := 44.0  # zdanie zapowiedzi z odstępem
const SIGN_UP := 66.0  # od środka znaku do jego góry
const ASIDE := 180.0
const FOLLOW := 10.0  # 1/s
const HOSE_W := 24.0
const CUP_PX := 62.0
const CUP_TIP := 0.24  # otwór ssawki od góry kadru
const CUP_END := 0.93  # wylot na wąż
const LANE_Y := 826.0  # wąż w panelu: między licznikami a komorami
const SOULS_BOX := Rect2(1614, 712, 94, 84)  # licznik Dusz w panelu bojowym
const CORNER := 16.0
const BLOB := 26.0
const SIGN_K := 0.5
const BAR_FLASK := 92.0
const BAR_GAP := 6.0
const PAD := Vector2(12, 7)
const U := 3.0
const DIE_CRACK := 0.1  # od tylu pęka kolba na taśmie śmierci

var _hub: Control
var _cfg: Dictionary = {}
var _light := Color.WHITE  # blask wywaru
var _boss: Dictionary = {}
var _s: Dictionary = {}
var _told: Dictionary = {}
var _fight := false
var _alive := false
var _t := 0.0
var _feet := Vector2.ZERO
var _side := 0.0
var _shown := Vector2.ZERO
var _level := 0.0
var _out := 0.0  # ile węża na wierzchu
var _aim: Dictionary = {}  # cel, do którego sięga wąż
var _flow_t := INF
var _blobs := 0
var _drink_t := INF
var _crack_t := INF
var _healed := 0
var _pending := 0  # skutki zaklęcia, które czekają, aż bębny staną (jak ciosy, PhaseSpellHold)
var _fx: Array[Dictionary] = []  # {id, at, box, face, t, s}
var _curve := Curve2D.new()
var _belly := ColorRect.new()  # kolba na postaci
var _status := Control.new()
var _bar_flask := ColorRect.new()
var _sign_flask := ColorRect.new()
var _top := Control.new()  # nad prawym panelem: wąż i znaki komory
var _hose := Line2D.new()
var _glow := GradientTexture2D.new()


func _init() -> void:
	name = "BossFxDistiller"
	process_priority = 100  # po taśmie postaci, żeby kolba nie spóźniała się o klatkę
	size = AREA
	_glow.gradient = Gradient.new()
	_glow.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	for c: Control in [self, _belly, _status, _bar_flask, _sign_flask, _top]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.name = "BossFxDistillerHud"
	_status.size = AREA
	_status.draw.connect(_draw_hud)
	_status.add_child(_bar_flask)
	_top.name = "BossFxDistillerHose"
	_top.size = AREA
	_top.draw.connect(_draw_top)
	_hose.width = HOSE_W
	_hose.texture_mode = Line2D.LINE_TEXTURE_TILE
	_hose.joint_mode = Line2D.LINE_JOINT_ROUND
	_hose.show_behind_parent = true
	_hose.visible = false
	_top.add_child(_hose)
	add_child(_sign_flask)


func setup(layer: Control) -> void:
	_hub = layer
	_cfg = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var col: Dictionary = _cfg["color"]
	_light = Color(str(col["light"]))
	for c: Control in [self, _status, _top]:
		c.texture_filter = UiAssets.texture_filter(GLASS)
	_hose.texture = UiAssets.texture(HOSE)
	_hose.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for c: ColorRect in [_belly, _bar_flask, _sign_flask]:
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter(&"glass", UiAssets.texture(GLASS))
		for k: String in ["pale", "murk"]:
			m.set_shader_parameter(StringName(k), Color(str(col[k])))
		c.material = m
	(_belly.material as ShaderMaterial).set_shader_parameter(&"map", UiAssets.texture(MAP))
	_hub.hud.add_child(_status)
	var loss := get_tree().root.find_child("TimeLossFx", true, false)  # pierwsza warstwa nad prawym panelem
	if loss != null:
		loss.add_sibling(_top)
	else:
		add_child(_top)
	EventBus.boss_ability_fired.connect(_on_fired)


func _exit_tree() -> void:
	for c: Control in [_belly, _status, _top]:
		if is_instance_valid(c):
			c.queue_free()


func update(snap: Dictionary) -> void:
	var delta := get_process_delta_time()
	_t += delta
	_flow_t += delta
	_drink_t += delta
	_crack_t += delta
	for f in _fx:
		f["t"] = float(f["t"]) + delta
	_fx = _fx.filter(func(f: Dictionary) -> bool: return float(f["t"]) < float(f["s"]))
	var phase: Dictionary = snap.get("phase", {})
	var boss: Dictionary = phase.get("boss", {})
	_boss = boss
	var ability: Dictionary = boss.get("ability", {})
	_s = ability.get("state", {})
	_told = ability.get("announced", {})
	_fight = str(phase.get("phase", "")) == "horde" and bool(ability.get("active", false))
	var fig: BossFigure = _hub.boss()
	_alive = _fight and fig != null and fig.visible and fig.on_road and float(boss.get("hp", 0)) > 0.0
	_step_level(delta)
	_step_hose(delta)


## Po wszystkich `_process`: taśma i pozycja bossa są już z tej klatki.
func _process(delta: float) -> void:
	var fig: BossFigure = _hub.boss() if _hub != null else null
	if fig != null and fig.active():
		_feet = fig.position
		_seat_belly(fig)
		if fig.mist != null:
			fig.mist.thicken(1.0 if _brewing() else 0.0)
	_place_sign(delta)
	_lay_hose()
	_status.visible = _fight and _hub.hud.boss.visible
	_paint_flasks()
	_boil_over()
	for c: Control in [self, _status, _top]:
		c.queue_redraw()


func _phase() -> String:
	return str(_s.get("phase", ""))


func _brewing() -> bool:
	return _alive and _phase() == BREW and _flow_t >= _s_of("flow_s")


func _s_of(key: String) -> float:
	return float(_cfg[key])


func _left() -> int:
	return ceili(float(_s.get("next_in_s", 0.0)))


# --- kolba -------------------------------------------------------------------------------------------------------

func _step_level(delta: float) -> void:
	if not _fight or _pending > 0:
		return
	var want := float(_s.get("flask", 0)) / maxf(1.0, float(_s.get("flask_max", 1)))
	if Settings.reduce_motion:
		_level = want
	elif _drink_t < _s_of("drink_s"):
		_level = 1.0 - _drink_t / _s_of("drink_s")
	elif want < _level or _flow_t >= _s_of("flow_s") * 0.75:
		_level = move_toward(_level, want, delta / _s_of("level_s"))


## Wywar na malowanym szkle: wycinek mapy klatki, którą właśnie pokazuje taśma; po pęknięciu w śmierci kolby nie ma.
func _seat_belly(fig: BossFigure) -> void:
	var body := fig.get_child(0) as Control
	if _belly.get_parent() != body:
		body.add_child(_belly)
	var at := _spot(fig)
	_belly.visible = not at.is_empty()
	if at.is_empty():
		return
	var map: Dictionary = _cfg["map"]
	var cell := float(map["cell"])
	var n := fig._tape.frame
	for s: String in map["order"]:
		if s == String(fig._tape.state):
			break
		n += ((map["spots"] as Dictionary)[s] as Array).size()
	var sheet := UiAssets.texture(MAP).get_size()
	var pos := Vector2(n % int(map["cols"]), floori(n / float(map["cols"]))) * cell
	var k := _tape_k(fig)
	_belly.position = Vector2(float(at[0]), float(at[1])) * k
	_belly.size = Vector2(cell, cell) * k
	(_belly.material as ShaderMaterial).set_shader_parameter(&"cell",
		Vector4(pos.x / sheet.x, pos.y / sheet.y, cell / sheet.x, cell / sheet.y))


func _spot(fig: BossFigure) -> Array:
	var list: Array = (_cfg["map"]["spots"] as Dictionary).get(String(fig._tape.state), [])
	return list[fig._tape.frame] if fig._tape.frame < list.size() else []


static func _tape_k(fig: BossFigure) -> float:
	var sprite := fig.get_child(0).get_child(0) as TextureRect
	return sprite.size.x / maxf(1.0, sprite.texture.get_width())


## W którą stronę zwrócona jest postać teraz: na czas ciosu odwraca się od kierunku marszu.
static func _facing(fig: BossFigure) -> float:
	return (fig.get_child(0) as Control).scale.x if fig != null else 1.0


## Punkt kolby w świecie: `i` 2 – szyjka, 4 – środek.
func _flask_at(i: int) -> Vector2:
	var fig: BossFigure = _hub.boss()
	var at := _spot(fig) if fig != null and fig.active() else []
	if at.is_empty():
		return _feet + Vector2(0, -140)
	return _feet + Vector2(float(at[i]) * _facing(fig), float(at[i + 1])) * _tape_k(fig)


func _paint_flasks() -> void:
	var brew := _brewing()
	var hurt := clampf(float(_s.get("break_done_hp", 0.0)) / maxf(1.0, float(_s.get("break_need_hp", 1.0))), 0.0, 1.0)
	var broken := clampf(1.0 - _crack_t / _s_of("crack_s"), 0.0, 1.0)
	var crack := maxf(hurt if brew else 0.0, broken)
	var glow := clampf(1.0 - _drink_t / _s_of("drink_s"), 0.0, 1.0)
	for c: ColorRect in [_belly, _bar_flask, _sign_flask]:
		var m := c.material as ShaderMaterial
		m.set_shader_parameter(&"level", _level)
		m.set_shader_parameter(&"boil", 1.0 if brew else 0.0)
		m.set_shader_parameter(&"crack", crack)
		m.set_shader_parameter(&"glow", glow)
		m.set_shader_parameter(&"time_s", _t)
		m.set_shader_parameter(&"still", Settings.reduce_motion)
	_sign_flask.visible = brew
	if brew:
		_sit(_sign_flask, _shown, UiAssets.texture(MOUNT).get_width() * SIGN_K)
	var bar: Control = _hub.hud.boss
	_sit(_bar_flask, bar.position + Vector2(PhaseBossBar.FULL.x + BAR_GAP, 0) + Vector2.ONE * BAR_FLASK * 0.5, BAR_FLASK)


## Śmierć: wywar kipi od poziomu z walki aż po szyjkę i kolba pęka razem z taśmą, bez skoku na jej własny poziom.
func _boil_over() -> void:
	var fig: BossFigure = _hub.boss()
	if fig == null or fig._tape.state != &"die":
		return
	var u := fig._tape.frame / maxf(1.0, (_cfg["map"]["spots"]["die"] as Array).size() - 1.0)
	var m := _belly.material as ShaderMaterial
	m.set_shader_parameter(&"level", lerpf(_level, 1.0, _ease(u)))
	m.set_shader_parameter(&"boil", 1.0)
	m.set_shader_parameter(&"crack", lerpf(DIE_CRACK, 1.0, _ease(u)))


## Kula w środku oprawy o szerokości `px`.
static func _sit(c: ColorRect, mid: Vector2, px: float) -> void:
	c.size = Vector2.ONE * roundf(px * BALL)
	c.position = (mid - c.size * 0.5).round()


# --- wąż ---------------------------------------------------------------------------------------------------------

func _step_hose(delta: float) -> void:
	if _alive and _phase() == AIM and _skin() != null:
		var t: Array = _s.get("targets", [])
		if not t.is_empty():
			_aim = t[0]
	var hold := _alive and (_phase() == AIM or _pending > 0 or _flow_t < _s_of("flow_s"))
	if Settings.reduce_motion or not _fight:
		_out = 1.0 if hold else 0.0
	else:
		_out = move_toward(_out, 1.0 if hold else 0.0, delta / _s_of("out_s" if hold else "back_s"))
	if _out <= 0.0:
		_aim = {}


## Skóra bojowa panelu – tylko gdy widać komory.
func _skin() -> BattleSkin:
	var s := get_tree().root.find_child("BattleSkin", true, false) as BattleSkin
	return s if s != null and s.is_visible_in_tree() and s.shown() else null


## Obrys celu w układzie warstwy nad panelem.
func _box(target: Dictionary) -> Rect2:
	var skin := _skin()
	if skin == null or target.is_empty():
		return Rect2()
	if str(target["kind"]) != CHAMBER:
		return SOULS_BOX
	var box := skin.get_global_transform() * skin.niche_box(str(target["id"]))
	return _top.get_global_transform().affine_inverse() * box


func _lay_hose() -> void:
	var goal := _box(_aim)
	_hose.visible = _out > 0.0 and goal.has_area()
	if not _hose.visible:
		return
	var from := _top.get_global_transform().affine_inverse() * (_hub.get_global_transform() * _flask_at(2))
	var down := str(_aim["kind"]) == CHAMBER  # komora: ssawka z góry, licznik Dusz: od dołu
	var tip := _cup_tip(goal, down)
	var reach := (CUP_END - CUP_TIP) * CUP_PX
	var end := tip + Vector2(0, -reach if down else reach)
	var edge := Vector2(_hub.hud.size.x - 6.0, LANE_Y)
	var far := maxf(60.0, edge.x - from.x)
	var sway := 0.0 if Settings.reduce_motion else sin(_t * 1.7) * 14.0
	_curve.clear_points()
	_curve.add_point(from, Vector2.ZERO, Vector2(minf(far * 0.3, 130.0), -70.0))
	_curve.add_point(edge, Vector2(-far * 0.5, 40.0 + minf(130.0, far * 0.16) + sway), Vector2(46.0, 0.0))
	_curve.add_point(end, Vector2(-minf(90.0, (end.x - edge.x) * 0.6), -8.0 if down else 12.0), Vector2.ZERO)
	var pts := _curve.get_baked_points()
	var n := maxi(2, roundi(pts.size() * _ease(_out)))
	_hose.points = pts.slice(0, n)


static func _cup_tip(goal: Rect2, down: bool) -> Vector2:
	return Vector2(goal.get_center().x, goal.position.y + 16.0 if down else goal.end.y - 4.0)


static func _ease(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)


func _draw_top() -> void:
	if _alive and _out <= 0.0 and _phase() != BREW and not (_s.get("targets", []) as Array).is_empty():
		_corners(_box(_s["targets"][0]), Pal.BONE_SHADE)
	if not _hose.visible:
		return
	var goal := _box(_aim)
	var aims := _phase() == AIM
	if aims or _flow_t < _s_of("flow_s"):
		_corners(goal, Pal.ALARM)
	_draw_blobs()
	var tail := _hose.points[_hose.points.size() - 1]
	var dir := (tail - _hose.points[maxi(0, _hose.points.size() - 4)]).angle() + PI * 0.5
	if _out >= 1.0:
		dir = PI if str(_aim["kind"]) == CHAMBER else 0.0
	var pull := 0.0
	if not Settings.reduce_motion and _flow_t < _s_of("flow_s"):
		pull = 0.09 * sin(_t * 22.0)
	_top.draw_set_transform(tail, dir, Vector2(1.0 + pull, 1.0 - pull))
	_top.draw_texture_rect(UiAssets.texture(CUP), Rect2(-CUP_PX * 0.5, -CUP_PX * CUP_END, CUP_PX, CUP_PX), false)
	_top.draw_set_transform(Vector2.ZERO)
	if aims and _out >= 1.0:
		var down := str(_aim["kind"]) == CHAMBER
		_plate(_top, "%d s" % _left(), Vector2(goal.get_center().x + (0.0 if down else 66.0), goal.end.y + 4.0), Pal.ALARM)


## Naroża wokół celu; czerwone – zapowiedziany, jasne – z czego napiłby się teraz.
func _corners(r: Rect2, col: Color) -> void:
	if not r.has_area():
		return
	for wide: float in [U * 3.0, U]:
		var c := Pal.VOID if wide > U else col
		var g := (wide - U) * 0.5
		for x: float in [r.position.x, r.end.x]:
			for y: float in [r.position.y, r.end.y]:
				var sx := 1.0 if x == r.position.x else -1.0
				var sy := 1.0 if y == r.position.y else -1.0
				_top.draw_rect(Rect2(x - g * sx, y - g * sy, (CORNER + g * 2.0) * sx, wide * sy).abs(), c)
				_top.draw_rect(Rect2(x - g * sx, y - g * sy, wide * sx, (CORNER + g * 2.0) * sy).abs(), c)


## Wypite ładunki (kule płynu) albo Dusze jadą wężem od celu do kolby.
func _draw_blobs() -> void:
	if _flow_t >= _s_of("flow_s") or _blobs <= 0 or Settings.reduce_motion:
		return
	var len_px := _curve.get_baked_length()
	var souls := str(_aim["kind"]) != CHAMBER
	var orb := UiAssets.texture(SOUL if souls else GLASS)
	for i in _blobs:
		var u := (_flow_t - i * 0.055) / (_s_of("flow_s") * 0.62)
		if u <= 0.0 or u >= 1.0:
			continue
		var at := _curve.sample_baked(len_px * (1.0 - _ease(u)))
		var r := BLOB * (1.0 + 0.16 * sin(i * 2.4))
		_top.draw_texture_rect(_glow, Rect2(at - Vector2(r, r) * 1.3, Vector2(r, r) * 2.6), false, Color(_light, 0.5))
		var box := Rect2(at - Vector2(r, r) * 0.5, Vector2(r, r))
		if souls:
			_top.draw_texture_rect(orb, box, false)
		else:
			_top.draw_texture_rect_region(orb, box, Rect2(orb.get_width() * 0.5, 0, orb.get_width() * 0.5, orb.get_height()))


# --- znak nad głową i efekty na postaci --------------------------------------------------------------------------

func _place_sign(delta: float) -> void:
	if not _alive:
		return
	var field := FIELD
	var line := Vector2(0, _hub.hud.told_y() + LINE_H + SIGN_UP)  # nie wchodzi pod zdanie zapowiedzi
	line = get_global_transform().affine_inverse() * (_hub.hud.get_global_transform() * line)
	field = field.grow_side(SIDE_TOP, minf(0.0, field.position.y - line.y))
	var top := _feet + Vector2(0, HEAD - 62.0)
	var want := 0.0
	if top.y < field.position.y:
		want = 1.0 if _feet.x < field.get_center().x else -1.0
	var snap := _shown == Vector2.ZERO or Settings.reduce_motion
	_side = want if snap else lerpf(_side, want, 1.0 - exp(-FOLLOW * delta))
	_shown = (top + Vector2(_side * ASIDE, 0)).clamp(field.position, field.end).round()


func _draw() -> void:
	if _brewing() or _drink_t < _s_of("drink_s"):
		_draw_light()
	for f in _fx:
		_draw_strip(f)
	if not _alive:
		return
	if _drink_t < _s_of("drink_s"):
		_plate(self, "+%d" % _healed, _shown + Vector2(0, 40), Pal.ALARM)
	elif _brewing():
		_mount(self, _shown, UiAssets.texture(MOUNT).get_width() * SIGN_K)
		_plate(self, "%d / %d · %d s" % [roundi(float(_s["break_done_hp"])), ceili(float(_s["break_need_hp"])), _left()],
			_shown + Vector2(0, 62), Pal.ALARM)
	elif _phase() == AIM and not (_s["targets"] as Array).is_empty():
		var t: Dictionary = _s["targets"][0]
		var icon := UiAssets.texture(StringName(SYM % t["id"]) if t["kind"] == CHAMBER else SOUL)
		var box := Rect2(_shown - Vector2(40, 44), Vector2(80, 80))
		PhaseBossBar.plate(self, box)
		draw_texture_rect(icon, box.grow(-10.0), false)
		_plate(self, "%d s" % _left(), _shown + Vector2(0, 40), Pal.ALARM)


## Blask wrzącej kolby i wypijanego wywaru.
func _draw_light() -> void:
	var k := 0.3 if Settings.reduce_motion else 0.3 + 0.08 * sin(_t * 7.0)
	var r := 150.0
	if _drink_t < _s_of("drink_s"):
		k = 0.6 * (1.0 - _drink_t / _s_of("drink_s"))
		r = 210.0
	var at := _flask_at(4)
	draw_texture_rect(_glow, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(_light, k))


func _draw_strip(f: Dictionary) -> void:
	var tex := UiAssets.texture(f["id"])
	var px := float(tex.get_height())
	var n := roundi(tex.get_width() / px)
	var i := mini(int(float(f["t"]) / float(f["s"]) * n), n - 1)
	draw_set_transform(f["at"], 0.0, Vector2(float(f["face"]), 1.0))
	draw_texture_rect_region(tex, f["box"], Rect2(i * px, 0, px, px))
	draw_set_transform(Vector2.ZERO)


## Taśma `id`: punkt (0–1) kadru w `at`, szerokość na ekranie `px`.
func _spawn(id: StringName, at: Vector2, pin: Vector2, px: float, time: float) -> void:
	if Settings.reduce_motion:
		return
	var fig: BossFigure = _hub.boss()
	_fx.append({"id": id, "at": at, "box": Rect2(-pin * px, Vector2.ONE * px), "t": 0.0, "s": time,
		"face": _facing(fig)})


func _mouth() -> Vector2:
	var fig: BossFigure = _hub.boss()
	return _feet + Vector2(float(_cfg["mouth"][0]) * _facing(fig), float(_cfg["mouth"][1]))


func _on_fired(p: Dictionary) -> void:
	if str(p.get("boss", "")) != ID:
		return
	match str(p.get("ability", "")):
		"sip":
			_flow_t = 0.0
			_blobs = clampi(int(p["added"]), 0, 12) if int(p["taken"]) > 0 else 0
		"choke":
			_when_seen(_choke)
		"flask_broken":
			_when_seen(_break)
		"heal":
			_drink_t = 0.0
			_healed = roundi(float(p["amount"]))


func _when_seen(f: Callable) -> void:
	_pending += 1
	(_hub.boss() as BossFigure)._when_seen(func() -> void:
		_pending -= 1
		f.call())


func _choke() -> void:
	_flow_t = INF
	_spawn(PUFF, _mouth(), Vector2(0.14, 0.6), 250.0, _s_of("puff_s"))
	_spawn(PUFF, _mouth() + Vector2(0, 14), Vector2(0.3, 0.55), 170.0, _s_of("puff_s") * 1.3)


func _break() -> void:
	_crack_t = 0.0
	_level = 0.0
	_spawn(BURST, _flask_at(4), Vector2(0.5, 0.42), 400.0, _s_of("burst_s"))


# --- przy pasku bossa --------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	if _s.is_empty():
		return
	var bar: Control = _hub.hud.boss
	var at := bar.position + Vector2(PhaseBossBar.FULL.x + BAR_GAP, 0)
	_mount(_status, at + Vector2.ONE * BAR_FLASK * 0.5, BAR_FLASK)
	var text := "%d / %d" % [int(_s["flask"]), int(_s["flask_max"])]
	_plate(_status, text, at + Vector2(BAR_FLASK + 4.0 + _width(_status, text) * 0.5 + PAD.x, 6), Pal.PANEL)
	if float(_s["slow_pct"]) > 0.0:
		text = tr("BOSS_DISTILLER_SPEED").format({"pct": roundi(float(_s["slow_pct"]) * 100.0)})
		_plate(_status, text, at + Vector2(BAR_FLASK + 4.0 + _width(_status, text) * 0.5 + PAD.x, 48), Pal.PANEL)
	if _brewing():
		_draw_heal_zone(bar)
	if _told.is_empty() or _pending > 0 or _told.get("ability", "") == BREW and not _brewing():
		return
	var line := tr(str(_told["text_key"])).format(_told["args"])
	if _phase() == AIM:
		line = "%s · %d s" % [line, _left()]
	elif _phase() == BREW:
		line = tr(str(_told["text_key"])).format((_told["args"] as Dictionary).merged({"s": _left()}, true))
	_hub.told.say(line, Pal.ALARM if _phase() in [AIM, BREW] else Pal.PANEL, &"", 0.0, get_global_transform() * _shown)


## Kawałek paska, który wróci, jeśli nikt nie rozbije kolby.
func _draw_heal_zone(bar: Control) -> void:
	var top := maxf(1.0, float(_boss.get("hp_max", 1)))
	var box := PhaseBossBar.IN
	var x0 := roundf(box.size.x * clampf(float(_boss.get("hp", 0)) / top, 0.0, 1.0))
	var x1 := roundf(box.size.x * clampf((float(_boss.get("hp", 0)) + float(_s["heal_hp"])) / top, 0.0, 1.0))
	if x1 - x0 < U:
		return
	var r := Rect2(bar.position + box.position + Vector2(x0, -11.0), Vector2(x1 - x0, 8.0))
	_status.draw_rect(r.grow(U), Pal.VOID)
	_status.draw_rect(r, Pal.GRACE_DARK)
	_status.draw_rect(Rect2(r.position, Vector2(r.size.x, U)), Pal.GRACE)


static func _mount(c: Control, mid: Vector2, px: float) -> void:
	c.draw_texture_rect(UiAssets.texture(MOUNT), Rect2((mid - Vector2.ONE * px * 0.5).round(), Vector2.ONE * px), false)


static func _width(c: Control, text: String) -> float:
	var px := c.get_theme_font_size(&"font_size", &"LabelTitle")
	return roundf(c.get_theme_font(&"font", &"LabelTitle").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)


## Płytka HUD-u z napisem, środek góry w `at`.
static func _plate(c: Control, text: String, at: Vector2, edge: Color) -> void:
	var px := c.get_theme_font_size(&"font_size", &"LabelTitle")
	var w := _width(c, text) + PAD.x * 2.0
	var r := Rect2(Vector2(at.x - w * 0.5, at.y).round(), Vector2(w, px + PAD.y * 2.0))
	c.draw_rect(Rect2(r.position + Vector2(U, U), r.size), Pal.INK)
	c.draw_rect(r, Pal.VOID)
	c.draw_rect(r.grow(-1.0), edge)
	c.draw_rect(r.grow(-U), Pal.VOID_2)
	PhaseBossBar.say(c, c.get_theme_font(&"font", &"LabelTitle"), px, text, r.get_center() - Vector2(0, 1), Pal.BONE)
