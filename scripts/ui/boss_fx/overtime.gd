# Pan Nadgodzina (boss losowy 3) – wygląd wskazówki i wahadła (28.12.2026, ROBOCZE; logika:
# scripts/systems/boss_abilities/overtime.gd).
# Pod bossem na posadzce świeci jego zegar: wskazówka idzie do dwunastej, a pole między nią a dwunastą rozjaśnia się
# przed biciem. Zapowiedź bicia: tarcza nad głową, czerwony łuk i tabliczka „−18 s · 2 s” – liczba maleje od obrażeń.
# Zapowiedź wychylenia: nad głową wahadło bierze coraz większy zamach, tabliczka mówi, z jaką prędkością boss pójdzie.
# Bicie: fala po posadzce, błysk w piersi, strata leci do licznika (TimeLossFx), a zabrany czas wraca smugą światła do
# bossa. Przyspieszenie: smugi za bossem; zwolnienie: kręgi ściągane pod nogi. Gdy stoi, zegar szarzeje.
# Przy pasku życia: zdanie zapowiedzi i suma zabranych sekund. Stan ze snapshotu, zdarzenie daje samo bicie.
# „Ogranicz ruch”: bez fali, smug, kołysania i pulsu; wskazówka i liczby zostają.
extends Control

const SHADER := preload("res://shaders/boss_fx_overtime_dial.gdshader")
const ID := "overtime"
const DIAL := &"boss_fx_overtime_dial"
const HAND := &"boss_fx_overtime_hand"
const PEND := &"boss_fx_overtime_pend"
const MID := Vector2(192, 192)  # oś wskazówki w kadrze
const HOOK := Vector2(192, 8)  # zawieszenie wahadła
const PEND_LEN := 366.0
const FLOOR := Vector2(780, 390)  # kadr zegara na posadzce
const DATA := "res://data/boss_fx/overtime.json"  # zegar w piersi na każdej klatce taśm
const HEAD := -304.0  # czubek kaptura
const FIELD := Rect2(110, 268, 1230, 560)  # tu mieści się środek znaku, pod zdaniem przy pasku bossa
const ASIDE := Vector2(245, 145)  # brak miejsca nad głową: znak obok niej, dalej niż „−N”
const EDGE_X := 370.0  # przy lewym brzegu znak stoi po prawej
const K := 0.33
const K_REST := 0.21
const K_PEND := 0.36
const FOLLOW := 10.0  # 1/s, przejście znaku z góry na bok
const SWING_DEG := 34.0
const SWING_S := 1.0
const PULL_S := 1.5
const WAVE_S := 0.8
const FLASH_S := 0.7
const GHOST_EVERY := 0.32
const GHOST_S := 1.5
const GHOST := Color(1.4, 1.7, 2.6, 0.4)  # ciemna szata w świetle dodawanym
const COLD := Color(0.55, 0.7, 1.0)  # światło szkła z ilustracji
const LIGHT := Color(1.3, 1.3, 1.25)  # rozjaśnienie na ciemnej posadzce
const STILL := Color(0.85, 0.85, 0.88, 0.9)
const RETURN_WAIT := 1.05  # strata najpierw dolatuje do licznika
const RETURN_S := 0.75
const MOTES := 30
const MOTE_GAP := 0.022
const TAIL := 5
const PAD := Vector2(12, 7)
const U := 3.0
const TAKEN_AT := Vector2(14, 14)  # od prawego końca paska bossa

var _hub: Control
var _s: Dictionary = {}
var _told: Dictionary = {}
var _mult := 1.0
var _fight := false
var _alive := false
var _t := 0.0
var _side := 0.0  # 0 – nad głową, ±1 – obok
var _shown := Vector2.ZERO
var _bite_t := INF
var _ghost_t := 0.0
var _feet := Vector2.INF
var _spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))["chest"]
var _chest_px := Vector2.ZERO  # ostatnie miejsce zegara, px ekranu od stóp (ze zwrotem)
var _ghosts: Array[Dictionary] = []  # {tex, at, box, face, t}
var _floor := ColorRect.new()
var _mat := ShaderMaterial.new()
var _trail := Control.new()
var _status := Control.new()
var _stream := Control.new()
var _glow := GradientTexture2D.new()
var _loss: Control
var _niche: HourglassNiche


func _init() -> void:
	name = "BossFxOvertime"
	_mat.shader = SHADER
	_floor.material = _mat
	_floor.size = FLOOR
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_stream.material = add
	_trail.material = add
	_glow.gradient = Gradient.new()
	_glow.gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	_glow.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	for c: Control in [self, _floor, _trail, _status, _stream]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Control in [self, _trail, _status, _stream]:
		c.size = Vector2(1920, 1080)  # węzeł bez rozmiaru wypada z rysowania
	_trail.draw.connect(_draw_trail)
	_status.name = "BossFxOvertimeHud"
	_status.draw.connect(_draw_hud)
	_stream.draw.connect(_draw_stream)


func setup(layer: Control) -> void:
	_hub = layer
	_mat.set_shader_parameter(&"dial", UiAssets.texture(DIAL))
	_mat.set_shader_parameter(&"hand", UiAssets.texture(HAND))
	for c: Control in [self, _status, _trail]:
		c.texture_filter = UiAssets.texture_filter(DIAL)
	_hub.under.add_child(_floor)
	_hub.under.add_child(_trail)
	_hub.hud.add_child(_status)
	var root := get_tree().root
	_loss = root.find_child("TimeLossFx", true, false) as Control
	_niche = root.find_child("HourglassNiche", true, false) as HourglassNiche
	if _loss != null:
		_loss.add_sibling(_stream)
	else:
		add_child(_stream)
	EventBus.boss_ability_fired.connect(_on_fired)


func _exit_tree() -> void:
	for c: Control in [_floor, _trail, _status, _stream]:
		c.queue_free()


func update(snap: Dictionary) -> void:
	var delta := get_process_delta_time()
	_t += delta
	_bite_t += delta
	var phase: Dictionary = snap.get("phase", {})
	var boss: Dictionary = phase.get("boss", {})
	var ability: Dictionary = boss.get("ability", {})
	_s = ability.get("state", {})
	_told = ability.get("announced", {})
	_mult = float(ability.get("speed_mult", 1.0))
	_fight = str(phase.get("phase", "")) == "horde" and bool(ability.get("active", false))
	var fig: BossFigure = _hub.boss()
	_alive = _fight and fig != null and fig.visible and fig.on_road and float(boss.get("hp", 0)) > 0.0
	if fig != null and fig.active():
		_feet = fig.position
	_place_sign(delta)
	_step_ghosts(delta, fig)
	_step_floor()
	_status.visible = _fight and _hub.hud.boss.visible
	for c: Control in [self, _trail, _status, _stream]:
		c.queue_redraw()


## 0–1: jak blisko skutek o czasie `left_s` w swojej zapowiedzi.
func _near(left_s: float) -> float:
	return 1.0 - clampf(left_s / maxf(0.1, float(DB.boss_ability(ID)["lead_s"])), 0.0, 1.0)


func _biting() -> bool:
	return _s.get("phase", "") == "bite_warning"


# --- posadzka ----------------------------------------------------------------------------------------------------

func _step_floor() -> void:
	var calm := Settings.reduce_motion
	var wave := 1.0 if calm else clampf(_bite_t / WAVE_S, 0.0, 1.0)
	_floor.visible = _alive or wave < 1.0 and _feet.is_finite()
	if not _floor.visible:
		return
	_floor.position = (_feet - FLOOR * 0.5).round()
	var held := bool(_s.get("held", true))
	var slow := _alive and not held and _mult < 1.0
	_mat.set_shader_parameter(&"turn", float(_s.get("hand", 0.0)))
	_mat.set_shader_parameter(&"warn", _near(float(_s["bite_in_s"])) if _alive and _biting() else 0.0)
	_mat.set_shader_parameter(&"power", 0.0 if not _alive else (0.35 if held else 0.75))
	_mat.set_shader_parameter(&"wave", 1.0 - (1.0 - wave) * (1.0 - wave))
	_mat.set_shader_parameter(&"pull", fposmod(_t / PULL_S, 1.0) if slow and not calm else -1.0)


func _step_ghosts(delta: float, fig: BossFigure) -> void:
	for g in _ghosts:
		g["t"] = float(g["t"]) + delta
	_ghosts = _ghosts.filter(func(g: Dictionary) -> bool: return float(g["t"]) < GHOST_S)
	_ghost_t += delta
	if not _alive or _mult <= 1.0 or bool(_s.get("held", true)) or Settings.reduce_motion or _ghost_t < GHOST_EVERY:
		return
	_ghost_t = 0.0
	var sprite := fig.get_child(0).get_child(0) as TextureRect
	_ghosts.append({"tex": sprite.texture, "at": fig.position, "face": fig.face, "t": 0.0,
		"box": Rect2(sprite.position, sprite.size)})


func _draw_trail() -> void:
	for g in _ghosts:
		var left := 1.0 - float(g["t"]) / GHOST_S
		_trail.draw_set_transform(g["at"], 0.0, Vector2(float(g["face"]), 1.0))
		_trail.draw_texture_rect(g["tex"], g["box"], false, Color(GHOST, GHOST.a * left))
	_trail.draw_set_transform(Vector2.ZERO)


# --- znak nad głową ----------------------------------------------------------------------------------------------

func _place_sign(delta: float) -> void:
	if not _alive:
		return
	var top := _feet + Vector2(0, HEAD - MID.y * K - 34.0)
	var want := 0.0
	if top.y < FIELD.position.y:
		want = 1.0 if _feet.x < EDGE_X else -1.0
	if not _shown.is_finite() or _shown == Vector2.ZERO or Settings.reduce_motion:
		_side = want
	_side = lerpf(_side, want, 1.0 - exp(-FOLLOW * delta))
	_shown = (top + Vector2(_side, absf(_side)) * ASIDE).clamp(FIELD.position, FIELD.end).round()


func _draw() -> void:
	if not _alive:
		return
	_draw_flash()
	var held := bool(_s["held"])
	if not held and _s["phase"] == "swing_warning":
		_draw_pendulum()
		return
	var near := _near(float(_s["bite_in_s"])) if _biting() else 0.0
	var k := K if _biting() else K_REST
	if _biting() and not Settings.reduce_motion:
		k *= 1.0 + 0.05 * near * absf(sin(float(_s["bite_in_s"]) * PI))
	_clock(self, _shown, k, STILL if held else LIGHT)
	if _biting():
		var a := float(_s["hand"]) * TAU - PI * 0.5
		draw_arc(_shown, MID.x * k * 0.9, a, PI * 1.5, 40, Pal.ALARM, 6.0, true)
		_plate(self, "%s · %d s" % [_minus(float(_s["bite_s"])), ceili(float(_s["bite_in_s"]))],
			_shown + Vector2(0, MID.y * k + 6.0), Pal.ALARM)
	elif held:
		_plate(self, tr("BOSS_OVERTIME_HELD"), _shown + Vector2(0, MID.y * k + 6.0), Pal.PANEL)


## Tarcza i wskazówka ze stanu; ten sam zegar stoi też przy pasku życia.
func _clock(c: Control, at: Vector2, k: float, col: Color) -> void:
	c.draw_set_transform(at, 0.0, Vector2(k, k))
	c.draw_texture(UiAssets.texture(DIAL), -MID, col)
	c.draw_set_transform(at, float(_s["hand"]) * TAU, Vector2(k, k) * 1.12)
	c.draw_texture(UiAssets.texture(HAND), -MID, col)
	c.draw_set_transform(Vector2.ZERO)


## Wahadło: na koniec zapowiedzi jest dokładnie w skrajnym położeniu (przyspieszenie w stronę marszu, zwolnienie w tył).
func _draw_pendulum() -> void:
	var left := float(_s["swing_in_s"])
	var rush: bool = _s["swing"] == "rush"
	var to := (_hub.boss() as BossFigure).face * (1.0 if rush else -1.0)
	var swing := 1.0 if Settings.reduce_motion else lerpf(0.35, 1.0, _near(left)) * cos(left / SWING_S * TAU)
	var hook := _shown - Vector2(0, MID.y * K)
	draw_set_transform(hook, deg_to_rad(-SWING_DEG * swing * to), Vector2(K_PEND, K_PEND))
	draw_texture(UiAssets.texture(PEND), -HOOK, LIGHT)
	draw_set_transform(Vector2.ZERO)
	var pct := roundi(float((_told.get("args", {}) as Dictionary).get("pct", 0)))
	_plate(self, "%d%% · %d s" % [pct, ceili(left)], hook + Vector2(0, PEND_LEN * K_PEND + 10.0),
		Pal.ALARM if rush else Pal.PANEL)


## Błysk zegara w piersi: bicie i chwila, gdy zabrany czas do niego dociera.
func _draw_flash() -> void:
	var u := _bite_t / FLASH_S
	if _bite_t >= RETURN_WAIT + RETURN_S * 0.5:
		u = (_bite_t - RETURN_WAIT - RETURN_S * 0.5) / FLASH_S
	if Settings.reduce_motion or u >= 1.0:
		return
	var r := lerpf(60.0, 120.0, u)
	draw_texture_rect(_glow, Rect2(_chest() - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(COLD, 0.8 * (1.0 - u)))


## Zegar kołysze się z postacią, więc miejsce jest z klatki taśmy (czytane przy rysowaniu, już po ruchu figury);
## poza taśmami z danych zostaje ostatnie.
func _chest() -> Vector2:
	var fig: BossFigure = _hub.boss()
	var list: Array = _spots.get(String(fig._tape.state), []) if fig != null and fig.active() else []
	if fig != null and fig._tape.frame < list.size():
		var at: Array = list[fig._tape.frame]
		var k := fig._sprite.size.y / maxf(1.0, fig._sprite.texture.get_height())
		_chest_px = Vector2(float(at[0]) * fig._body.scale.x, float(at[1])) * k
	return _feet + _chest_px


# --- bicie -------------------------------------------------------------------------------------------------------

func _on_fired(p: Dictionary) -> void:
	if str(p.get("boss", "")) != ID or str(p.get("ability", "")) != "bite" or float(p.get("lost_s", 0.0)) <= 0.0:
		return
	_bite_t = 0.0
	var fig: BossFigure = _hub.boss()
	if _loss != null and fig != null and fig.active():
		_loss.call(&"show_loss", _hub.get_global_transform() * fig.box(), float(p["lost_s"]))


## Zabrany czas: smuga światła z licznika w prawym panelu do zegara w piersi.
func _draw_stream() -> void:
	var t := _bite_t - RETURN_WAIT
	if t < 0.0 or t > RETURN_S + MOTES * MOTE_GAP or Settings.reduce_motion or not _alive or _niche == null:
		return
	var back := _stream.get_global_transform().affine_inverse()
	var from := back * (_niche.get_global_transform() * _niche.timer_rect.get_center())
	var goal := back * (_hub.get_global_transform() * _chest())
	for i in MOTES:
		for j in TAIL:
			var u := (t - i * MOTE_GAP - j * 0.02) / RETURN_S
			if u <= 0.0 or u >= 1.0:
				continue
			u = u * u * (3.0 - 2.0 * u)
			var fan := sin(i * 2.4) * 90.0
			var c := (from + goal) * 0.5 + Vector2(sin(i * 1.7) * 60.0, fan - 70.0)
			var at := from.lerp(c, u).lerp(c.lerp(goal, u), u)
			var r := (13.0 + 7.0 * sin(i * 5.1)) * (1.0 - j * 0.14)
			_stream.draw_texture_rect(_glow, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false,
				Color(COLD, 0.8 - j * 0.14))


# --- przy pasku bossa --------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	var bar: Control = _hub.hud.boss
	if float(_s.get("bitten_s", 0.0)) > 0.0:
		var text := tr("BOSS_OVERTIME_TAKEN").format({"n": roundi(float(_s["bitten_s"])), "cap": int(_s["cap_s"])})
		var w := _width(_status, text) + PAD.x * 2.0
		_plate(_status, text, bar.position + Vector2(PhaseBossBar.FULL.x + TAKEN_AT.x + w * 0.5, TAKEN_AT.y + 10.0),
			Pal.PANEL)
	var line := ""
	if not _told.is_empty() and not bool(_s.get("held", true)):
		var args := (_told["args"] as Dictionary).merged({"lead": ceili(float(_told["left_s"]))}, true)
		if _biting():
			args.merge({"s": roundi(float(_s["bite_s"])), "lead": ceili(float(_s["bite_in_s"]))}, true)
		line = tr(str(_told["text_key"])).format(args)
	elif _alive and not is_equal_approx(_mult, 1.0):
		line = tr("BOSS_OVERTIME_SPEED").format({"pct": roundi(_mult * 100.0)})
	if line == "":
		return
	_hub.told.say(line, Pal.ALARM if not _told.is_empty() else Pal.PANEL, &"", 0.0, get_global_transform() * _shown)


static func _minus(s: float) -> String:
	return "%d s" % -roundi(s) if roundi(s) > 0 else "0 s"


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
