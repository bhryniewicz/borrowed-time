# Naczelnik pieczęci (boss losowy 10) – walnięcie pięścią w posadzkę (2.01.2027, ROBOCZE; logika i pola:
# scripts/systems/boss_abilities/chain_brute.gd; grafiki: art/v3/three/boss_figures/chain_brute_v4/mat_fx.py).
# Zamach: taśma `charge`, na posadzce cień w miejscu uderzenia, kreskowany zasięg domyka się z odliczaniem, znaki na
# Maszynach w fali. Uderzenie: taśma `vent`, pęknięcie pod pięścią, płyty posadzki wyskakują kolejnymi kręgami do
# `wave_px`, a trafione Maszyny stoją w wyrwanych płytach, dopóki nie ruszą. Stwory w biegu ciągną za sobą smugi.
# Obok paska bossa: kiedy następna pięść i ile jeszcze biegną stwory. Stan tylko ze snapshotu.
# „Ogranicz ruch”: pozy stoją, zamiast fali sam zasięg i płyty przy Maszynach.
extends "res://scripts/ui/boss_fx/_basic.gd"

const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const FPS := 16.0  # jak taśmy charge i vent w manifeście
const RAISE_N := 6  # `charge`: uniesienie, pętla drżenia, na końcu cios w dół
const TREMBLE_N := 6
const DOWN_N := 4
const WAVE := &"boss_fx_chain_brute_wave"
const CRACK := &"boss_fx_chain_brute_crack"
const SLAM_ICON := &"boss_fx_chain_brute_icon"
const RUSH_ICON := &"boss_fx_chain_brute_icon_rush"
const KINDS := 4
const RINGS := 4
const SLAB_GAP := 92.0
const SLAB_PX := Vector2(88, 88)
const FLOOR := Rect2(20, 250, 1330, 830)  # posadzka sali; na ścianie płyty nie wyrastają
const WAVE_S := 0.55  # tyle fala idzie do brzegu
const POP_S := 0.08
const SLAB_S := 0.5
const CRACK_FADE_S := 0.7
const ARC := Color(0.50, 0.64, 1.0)  # wyładowania z ilustracji bossa
const ARC_CORE := Color(0.90, 0.94, 1.0)
const ARC_STEP_S := 0.06
const AIM := Vector2(92, 40)
## Płyty od gniazda Maszyny: x, y, rozmiar.
const JAM: Array[Vector3] = [Vector3(-46, 2, 50), Vector3(44, 5, 56), Vector3(4, 12, 40)]
const TRAIL := 46.0
const SHAKE_PX := 2
const SHAKE_FRAMES := 8
const HUD_GAP := 14.0
const ROW_H := 42.0
const ROW_ICON := 28.0
const ROW_PAD := 9.0

var _fist := Vector2.ZERO  # miejsce uderzenia od stóp, zwrot w prawo
var _vent: Dictionary = {}
var _hud := Control.new()
var _jams: Dictionary = {}  # id Maszyny → węzeł z płytami w warstwie figur
var _center := Vector2.INF  # stopy bossa w chwili ciosu
var _hit_at := Vector2.INF  # pęknięcie pod pięścią
var _gone := 0.0  # droga bossa od ciosu
var _last := Vector2.INF
var _fired := -1
var _run: Dictionary = {}  # id stwora → {at, dir}


func _init() -> void:
	super()
	name = "BossFxChainBrute"
	reach = &"wave_px"
	icon = SLAM_ICON
	_hud.name = "BossFxChainBruteHud"
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.linear(_hud)
	_hud.draw.connect(_draw_hud)
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/boss_fx/chain_brute.json"))
	_fist = Vector2(float(cfg["fist"][0]), float(cfg["fist"][1]))
	_vent = cfg["vent"]


func setup(layer: Control) -> void:
	super(layer)
	_hud.size = TrapFx.AREA  # zerowy rozmiar znika przy wstrząsie ekranu
	_hub.hud.add_child(_hud)


func _exit_tree() -> void:
	super()
	_hud.queue_free()
	_drop_jams([])
	var fig: BossFigure = _hub.boss()
	if fig != null:
		fig.act = &""


func update(snap: Dictionary) -> void:
	super(snap)
	var fig: BossFigure = _hub.boss()
	if _s.is_empty():
		_fired = -1
		if fig != null:
			fig.act = &""
	else:
		_follow(fig)
		_pose(fig)
	_hud.visible = not _s.is_empty() and _hub.hud.boss.visible
	_hud.queue_redraw()
	_sync_jams(snap.get("machines", []))


func _since() -> float:
	return float(_s.get("since_s", -1.0))


## Miejsce ciosu i droga od niego; po wczytaniu gry w trakcie fali – od miejsca, w którym boss stoi.
func _follow(fig: BossFigure) -> void:
	var fired := int(_s["fired"])
	if fired != _fired:
		if fired > 0 and _since() >= 0.0:
			_center = _feet
			_hit_at = _feet + _fist * Vector2(fig.face, 1.0)
			_gone = 0.0
			if _fired >= 0 and ScreenFX.instance != null:
				ScreenFX.instance.shake(SHAKE_PX, SHAKE_FRAMES)
		_fired = fired
	elif _last.is_finite():
		_gone += _feet.distance_to(_last)
	_last = _feet


# --- postać ------------------------------------------------------------------------------------------------------

func _pose(fig: BossFigure) -> void:
	var calm := Settings.reduce_motion
	fig.act = &""
	if str(_s["phase"]) == "windup":
		fig.act = &"charge"
		var left := float(_s["next_in_s"])
		fig.act_frame = RAISE_N if calm else charge_frame(float(_s["phase_s"]) - left, left)
	elif _since() >= 0.0 and _since() < float(_vent["max_s"]) and not calm:
		var f := int(_gone / float(_vent["px_per_frame"]))
		if f < int(_vent["frames"]):
			fig.act = &"vent"
			fig.act_frame = f


## Klatka taśmy `charge`: uniesienie, drżenie, a na ostatnich klatkach pięść leci w dół (testy).
static func charge_frame(done: float, left: float) -> int:
	if left < DOWN_N / FPS:
		return RAISE_N + TREMBLE_N + clampi(int((DOWN_N / FPS - left) * FPS), 0, DOWN_N - 1)
	var i := int(done * FPS)
	return i if i < RAISE_N else RAISE_N + (i - RAISE_N) % TREMBLE_N


# --- posadzka ----------------------------------------------------------------------------------------------------

func _draw_rim() -> void:
	if _s.is_empty():
		return
	_draw_trails()
	if str(_s["phase"]) == "windup":
		_draw_aim()
	elif _since() >= 0.0:
		_draw_crack()
		if not Settings.reduce_motion:
			_draw_wave()


## Cień pod lecącą pięścią i zasięg fali, który domyka się razem z odliczaniem.
func _draw_aim() -> void:
	var fig: BossFigure = _hub.boss()
	var part := 1.0 - clampf(float(_s["next_in_s"]) / maxf(0.1, float(_s["phase_s"])), 0.0, 1.0)
	var spot := _feet + _fist * Vector2(fig.face, 1.0)
	_ellipse(spot, AIM * (0.55 + 0.45 * part), Color(Pal.VOID, 0.55))
	_ring(spot, AIM * (0.55 + 0.45 * part), ARC, 3.0)
	var r := float(_s[String(reach)])
	for i in DASHES:
		var a := TAU * i / DASHES - PI * 0.5
		var on := float(i) / DASHES <= part
		var p := _feet + Vector2.from_angle(a) * r
		var q := _feet + Vector2.from_angle(a + TAU / DASHES * DASH) * r
		_ground.draw_line(p + Vector2(0, 3), q + Vector2(0, 3), Color(Pal.VOID, 0.5), RIM_W + 2.0, true)
		_ground.draw_line(p, q, Pal.GOLD if on else Color(Pal.BONE_SHADE, 0.55), RIM_W + (2.0 if on else 0.0), true)


func _draw_crack() -> void:
	var hold := float(_s["stun_s"])
	var a := 1.0 - clampf((_since() - hold) / CRACK_FADE_S, 0.0, 1.0)
	if a <= 0.0 or not _hit_at.is_finite():
		return
	var tex := UiAssets.texture(CRACK)
	var px := tex.get_size() * (1.0 if Settings.reduce_motion else minf(1.0, 0.45 + _since() / POP_S * 0.55))
	_ground.draw_texture_rect(tex, Rect2(_hit_at - px * 0.5, px), false, Color(1, 1, 1, a))


## Kręgi płyt: każda wyskakuje, gdy mija ją czoło fali, i zapada się z powrotem; na czole biegnie wyładowanie.
func _draw_wave() -> void:
	var t := _since()
	if t > WAVE_S + SLAB_S or not _center.is_finite():
		return
	var far := float(_s["wave_px"])
	var slabs: Array[Array] = []
	for k in RINGS:
		var u := (k + 1.0) / RINGS
		var e := t - WAVE_S * u * u
		if e <= 0.0 or e >= SLAB_S:
			continue
		var r := (far - SLAB_PX.y * 0.4) * u
		var n := maxi(6, int(TAU * r / SLAB_GAP))
		var up := minf(e / POP_S, 1.0) * (1.0 - smoothstep(SLAB_S * 0.4, SLAB_S, e))
		for i in n:
			var at := _hit_at.lerp(_center, u) + Vector2.from_angle(TAU * (i + 0.5 * (k % 2)) / n) * r
			if not FLOOR.has_point(at):
				continue
			slabs.append([at, up * (0.75 + 0.25 * fposmod(i * 0.618, 1.0)), (i + k) % KINDS])
	slabs.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).y < (b[0] as Vector2).y)
	for s in slabs:
		_slab(_ground, s[0], SLAB_PX.x, s[1], s[2])
	if t < WAVE_S:
		var q := sqrt(t / WAVE_S)
		_arc(_hit_at.lerp(_center, q), far * q)


## Płyta wysunięta z posadzki na `up` swojej wysokości; stopa w `at`.
func _slab(c: Control, at: Vector2, side: float, up: float, kind: int) -> void:
	var tex := UiAssets.texture(WAVE)
	var cell := float(tex.get_height())
	if up <= 0.05:
		return
	c.draw_texture_rect_region(tex, Rect2(at - Vector2(side * 0.5, side * up), Vector2(side, side * up)),
		Rect2(cell * kind, 0, cell, cell * up))


## Łamane wyładowanie po okręgu; kształt skacze skokowo.
func _arc(at: Vector2, r: float) -> void:
	var seed_k := floorf(_since() / ARC_STEP_S)
	for part in 6:
		var line: PackedVector2Array = []
		for j in 8:
			var a := TAU * (part + j / 9.0) / 6.0 + seed_k * 0.4
			line.append(at + Vector2.from_angle(a) * (r + (_hash(part * 8 + j, seed_k) - 0.5) * 26.0))
		_ground.draw_polyline(line, Color(Pal.VOID, 0.6), 12.0, true)
		_ground.draw_polyline(line, ARC, 7.0, true)
		_ground.draw_polyline(line, ARC_CORE, 3.0, true)


func _hash(i: int, k: float) -> float:
	return fposmod(sin(i * 12.98 + k * 78.23) * 43758.5453, 1.0)


func _ellipse(at: Vector2, r: Vector2, col: Color) -> void:
	_ground.draw_colored_polygon(_oval(at, r).slice(0, 36), col)


func _ring(at: Vector2, r: Vector2, col: Color, w: float) -> void:
	_ground.draw_polyline(_oval(at, r), col, w, true)


func _oval(at: Vector2, r: Vector2) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i in 37:
		out.append(at + Vector2.from_angle(TAU * i / 36.0) * r)
	return out


## Smugi za biegnącymi stworami, dopóki trwa przyspieszenie.
func _draw_trails() -> void:
	if _rush_left() <= 0.0:
		_run.clear()
		return
	for d: Damned in _hub.wall.figures():
		var id := d.get_instance_id()
		var was: Dictionary = _run.get(id, {"at": d.position, "dir": Vector2.ZERO})
		var go := d.position - (was["at"] as Vector2)
		var dir: Vector2 = go.normalized() if go.length() > 0.1 else was["dir"]
		_run[id] = {"at": d.position, "dir": dir}
		if dir == Vector2.ZERO or not d.visible:
			continue
		for k in 3:
			var from := d.position - dir * (22.0 + 8.0 * (k % 2)) + Vector2(-dir.y, dir.x) * (k - 1) * 13.0
			var to := from - dir * TRAIL * (1.0 if k == 1 else 0.65)
			_ground.draw_line(from, to, Color(Pal.VOID, 0.6), 8.0, true)
			_ground.draw_line(from, to, ARC, 4.0, true)


func _rush_left() -> float:
	return float(_s["rush_s"]) - _since() if _since() >= 0.0 else 0.0


# --- Maszyny -----------------------------------------------------------------------------------------------------

## Trafione Maszyny zaklinowane w wyrwanych płytach, dopóki stoją; płyty tuż przed Maszyną, więc boss idący bliżej
## widza je zasłania.
func _sync_jams(machines: Array) -> void:
	var on := not _s.is_empty() and str(_s["phase"]) != "windup" and _since() >= 0.0
	var ids: Array = _s["targets"] if on else []
	_drop_jams(ids)
	for m: Dictionary in machines:
		var id := int(m["id"])
		if not id in ids:
			continue
		if not _jams.has(id):
			_jams[id] = _make_jam(id, LAYOUT.nest_pos(int(m["cells"][0])))
		(_jams[id] as Control).queue_redraw()


func _make_jam(id: int, at: Vector2) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.linear(c)
	_hub.figures.add_child(c)
	c.position = at + Vector2(0, 1)
	c.draw.connect(func() -> void:
		var up := 1.0
		if not Settings.reduce_motion and not _s.is_empty():
			var left := float(_s["stun_s"]) - _since()
			up = minf(_since() / (POP_S * 2.0), 1.0) * clampf(left / 0.25, 0.0, 1.0)
		for i in JAM.size():
			_slab(c, Vector2(JAM[i].x, JAM[i].y), JAM[i].z, up, (id + i) % KINDS))
	return c


func _drop_jams(keep: Array) -> void:
	for id: int in _jams.keys():
		if not id in keep:
			(_jams[id] as Control).queue_free()
			_jams.erase(id)


# --- przy pasku bossa --------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	if _s.is_empty():
		return
	var bar: Control = _hub.hud.boss
	var at := Vector2(bar.position.x + PhaseBossBar.FULL.x + HUD_GAP,
		bar.position.y + PhaseBossBar.IN.get_center().y - ROW_H * 0.5 - 6.0)
	_row(at, SLAM_ICON, next_text(), Pal.GOLD if str(_s["phase"]) == "windup" else Pal.PANEL)
	if _rush_left() > 0.0:
		_row(at + Vector2(0, ROW_H + 5.0), RUSH_ICON, rush_text(), Pal.GOLD)


## Wiersz pięści (testy).
func next_text() -> String:
	if bool(_s["waiting"]):
		return tr("BOSS_CHAIN_BRUTE_HUD_WAIT")
	return tr("BOSS_CHAIN_BRUTE_HUD_NEXT").format({"s": ceili(float(_s["next_in_s"]))})


## Wiersz biegu stworów (testy).
func rush_text() -> String:
	var pct := roundi((float(DB.boss_ability("chain_brute")["rush_mult"]) - 1.0) * 100.0)
	return tr("BOSS_CHAIN_BRUTE_HUD_RUSH").format({"pct": pct, "s": ceili(_rush_left())})


func _row(at: Vector2, id: StringName, text: String, edge: Color) -> void:
	var f := get_theme_font(&"font", &"LabelBody")
	var px := get_theme_font_size(&"font_size", &"LabelBody")
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var box := Rect2(at.round(), Vector2(roundf(ROW_PAD * 3.0 + ROW_ICON + w), ROW_H))
	PhaseBossBar.plate(_hud, box)
	_hud.draw_rect(box.grow(-3.0), edge, false, 3.0)
	_hud.draw_texture_rect(UiAssets.texture(id),
		Rect2(box.position + Vector2(ROW_PAD, (ROW_H - ROW_ICON) * 0.5), Vector2(ROW_ICON, ROW_ICON)), false)
	PhaseBossBar.say(_hud, f, px, text, box.position + Vector2(ROW_PAD * 2.0 + ROW_ICON + w * 0.5, ROW_H * 0.5 - 1.0),
		Pal.BONE)
