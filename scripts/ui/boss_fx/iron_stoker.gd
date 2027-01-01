# Żelazny palacz (boss 2) – wygląd rusztu i pary (28.12.2026, ROBOCZE; logika:
# scripts/systems/boss_abilities/iron_stoker.gd).
# Przed PLAY: po obchodzie sunie kreskowany krąg pary, a pułapki, które naraz w nim stoją, mają na sobie, o ile zwolnią.
# Zapowiedź: boss przysiada (taśma `charge`), krąg na posadzce domyka się z odliczaniem, tabliczki na pułapkach w parze.
# Otwarcie: taśma `vent` – ruszt odchyla się na zawiasie, z brzucha bucha para i stoi w kręgu do zamknięcia; nad głową
# mnożnik obrażeń i sekundy. Obok paska bossa: ruszt i para, na pasku kreska progu życia. Stan tylko ze snapshotu.
# „Ogranicz ruch”: pozy i para stoją w miejscu.
# Wygląd matowy (1.01.2027): para to jedna płaska chmura – najpierw kontur wszystkich kłębów, potem same kłęby, a krycie
# ma cała warstwa (CanvasGroup), nie pojedynczy kłąb; żar w równych stopniach.
# Poprzedni wygląd: art/v3/archiwum_bossy_przed_matem/iron_stoker/fx/.
extends Control

const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const CURVE := preload("res://scripts/ui/roads/road_curve.gd")
const STEAM := &"boss_fx_iron_stoker_steam"
const SHUT_ICON := &"icon_lock_closed"
const SLOW_ICON := &"icon_state_slow"
const OPEN_ICON := &"icon_charge_skull"
const CLOSED := "closed"
const WARNING := "warning"
const OPEN := "open"
const PLANNED: Array[String] = ["prep_start", "break", "horde_ready"]
const FPS := 16.0  # jak taśmy charge i vent w manifeście
const CHARGE_N := 12
const OPENING := 7  # klatki otwarcia w `vent`, potem pętla, na końcu CLOSING klatek zamknięcia
const LOOP_N := 12
const CLOSING := 3
const STILL_VENT := 8
const STILL_E := 1.7  # chwila pary przy „Ogranicz ruch”
const BELLY := Vector2(-4, -113)  # ruszt od stóp (px świata, zwrot w prawo)
const VARIANTS := 6
const PUFFS := 120
const PUFF_S := 2.6
const PUFF_PX := Vector2(110, 230)
const JETS := 14
const JET_S := 0.7
const JET_PX := 215.0  # w dół i do przodu, drzwiczki rusztu zostają odkryte
const GOLDEN := 2.399963
const FADE_IN := 9.0  # 1/s
const FADE_OUT := 1.6
const FLAT := 0.94
const UNDER_A := 0.72
const OVER_A := 0.36
const JET_A := 0.92
const INK_W := 3.5  # kontur chmury
const INK := Color(0.17, 0.13, 0.19)  # mnoży barwy kłębu do koloru konturu
const MIST_LEFT := 0.3  # tyle dymu wokół figury zostaje, gdy stoi w swojej parze
const BODY_CLEAR := Vector2(130, 230)
const EMBER := Color(1.0, 0.42, 0.2)  # żar z ilustracji bossa
const HEAT_R := 190.0
const DASHES := 72
const DASH := 0.6
const RIM_W := 4.0
const GHOST_PX_S := 110.0
const TRAP_TAG := Vector2(48, 45)  # środek tabliczki w układzie MachineView (jak MachineStateTag)
const OVER_HEAD := 26.0
const TOP_Y := 242.0  # układ świata; pod wierszem zapowiedzi, gdy boss stoi przy ścianie
const HOT_S := 4.0
const HUD_GAP := 14.0
const ROW_H := 42.0
const ICON := 28.0
const PAD := 9.0
const U := 3.0

var _hub: Control
var _s: Dictionary = {}
var _told: Dictionary = {}
var _machines: Array = []
var _phase := CLOSED
var _alive := false
var _planned := false
var _feet := Vector2.INF  # ostatnie miejsce bossa (para zostaje tam po jego śmierci)
var _face := 1.0
var _e := 0.0  # czas pary od otwarcia
var _a := 0.0  # siła pary
var _hot_t := INF
var _ghost := 0.0
var _ghost_at := Vector2.INF
var _ground := Control.new()
var _light := Control.new()
var _hud := Control.new()
var _glow := GradientTexture2D.new()
var _clouds := {}  # &"under", &"over", &"jet" → CanvasGroup z warstwą do rysowania


func _init() -> void:
	name = "BossFxIronStoker"
	_hud.name = "BossFxIronStokerHud"
	_glow.gradient = Gradient.new()
	_glow.width = 512
	_glow.height = 512
	_glow.gradient.offsets = PackedFloat32Array([0.0, 0.42, 0.43, 0.7, 0.71, 0.98, 0.99])
	_glow.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.45),
		Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0)])
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	for c: Control in [self, _ground, _light, _hud]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiAssets.linear(c)
	_cloud_layer(&"under", _ground, func(c: Control) -> void: _draw_cloud(c, false))
	_cloud_layer(&"over", self, func(c: Control) -> void: _draw_cloud(c, true))
	_cloud_layer(&"jet", self, _draw_jet)
	_ground.draw.connect(_draw_rim)
	_light.draw.connect(_draw_light)
	_hud.draw.connect(_draw_hud)


func setup(layer: Control) -> void:
	_hub = layer
	for c: Control in [self, _ground, _light]:
		c.size = TrapFx.AREA
	for g: CanvasGroup in _clouds.values():
		(g.get_child(0) as Control).size = TrapFx.AREA
	_hub.under.add_child(_ground)
	add_child(_light)
	move_child(_light, 0)  # żar pod parą: kłęby zachowują swoje tony
	_light.show_behind_parent = true
	_hub.hud.add_child(_hud)
	EventBus.boss_ability_fired.connect(_on_fired)


func _exit_tree() -> void:
	_ground.queue_free()
	_hud.queue_free()
	var fig: BossFigure = _hub.boss()
	if fig != null:
		fig.act = &""


func update(snap: Dictionary) -> void:
	var delta := get_process_delta_time()
	_machines = snap.get("machines", [])
	var phase: Dictionary = snap.get("phase", {})
	var boss: Dictionary = phase.get("boss", {})
	var ability: Dictionary = boss.get("ability", {})
	_s = ability.get("state", {})
	_told = ability.get("announced", {})
	var fig: BossFigure = _hub.boss()
	_alive = bool(ability.get("active", false)) and fig != null and fig.active() and fig.on_road \
		and float(boss.get("hp", 0)) > 0.0
	_phase = str(_s.get("phase", CLOSED)) if _alive else CLOSED
	_planned = not _s.is_empty() and str(phase.get("phase", "")) in PLANNED and not LAYOUT.loop().is_empty()
	_hot_t += delta
	if _alive:
		_feet = fig.position
		_face = fig.face
	if fig != null:
		_pose(fig)
	_step_steam(delta)
	if fig != null and fig.mist != null:
		for c in fig.mist._layers:
			c.modulate.a = lerpf(1.0, MIST_LEFT, _a)
	_ghost_at = _ghost_step(delta) if _planned else Vector2.INF
	_hud.visible = _alive and _hub.hud.boss.visible
	for c: Control in [self, _ground, _light, _hud]:
		c.queue_redraw()
	(_clouds[&"under"] as CanvasGroup).self_modulate.a = UNDER_A * _a
	(_clouds[&"over"] as CanvasGroup).self_modulate.a = OVER_A * _a
	(_clouds[&"jet"] as CanvasGroup).self_modulate.a = JET_A
	for g: CanvasGroup in _clouds.values():
		g.visible = _a > 0.0
		(g.get_child(0) as Control).queue_redraw()


func _on_fired(p: Dictionary) -> void:
	if str(p.get("boss", "")) == "iron_stoker" and str(p.get("ability", "")) == "hot":
		_hot_t = 0.0


func _left() -> float:
	return float(_s.get("next_in_s", 0.0))


func _done() -> float:
	return maxf(0.0, float(_s.get("phase_s", 0.0)) - _left())


# --- postać ------------------------------------------------------------------------------------------------------

func _pose(fig: BossFigure) -> void:
	var calm := Settings.reduce_motion
	match _phase:
		WARNING:
			fig.act = &"charge"
			fig.act_frame = 0 if calm else int(_done() * FPS) % CHARGE_N
		OPEN:
			fig.act = &"vent"
			fig.act_frame = STILL_VENT if calm else vent_frame(_done(), _left())
		_:
			fig.act = &""


## Klatka taśmy `vent`: otwarcie, pętla, zamknięcie (testy).
static func vent_frame(done: float, left: float) -> int:
	if left < CLOSING / FPS:
		return OPENING + LOOP_N + clampi(int((CLOSING / FPS - left) * FPS), 0, CLOSING - 1)
	var i := int(done * FPS)
	return i if i < OPENING else OPENING + (i - OPENING) % LOOP_N


# --- para --------------------------------------------------------------------------------------------------------

func _step_steam(delta: float) -> void:
	var on := _phase == OPEN
	if Settings.reduce_motion:
		_a = 1.0 if on else 0.0
		_e = STILL_E
		return
	_a = move_toward(_a, 1.0 if on else 0.0, delta * (FADE_IN if on else FADE_OUT))
	_e = _done() if on else _e + delta


func _hash(i: int, k: float) -> float:
	return fposmod(sin(i * k) * 43758.5453, 1.0)


## Warstwa chmury za rysunkiem `parent` (tabliczki i krąg zostają na wierzchu).
func _cloud_layer(id: StringName, parent: Control, paint: Callable) -> void:
	var g := CanvasGroup.new()
	g.name = "Steam_%s" % id
	g.show_behind_parent = true
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.linear(c)
	c.draw.connect(paint.bind(c))
	g.add_child(c)
	parent.add_child(g)
	_clouds[id] = g


## Kłęby [nr, środek, px] jako jedna chmura: kontur pod wszystkimi, dalsze (wyżej) pod bliższymi.
func _paint(c: Control, puffs: Array[Array]) -> void:
	puffs.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as Vector2).y < (b[1] as Vector2).y)
	var tex := UiAssets.texture(STEAM)
	var side := tex.get_height()
	for ink: bool in [true, false]:
		for p in puffs:
			var px := float(p[2])
			if px < INK_W * 4.0:
				continue
			var box := Rect2((p[1] as Vector2) - Vector2(px, px) * 0.5, Vector2(px, px))
			var from := Rect2(side * (int(p[0]) % VARIANTS), 0, side, side)
			if not ink:
				c.draw_texture_rect_region(tex, box, from)
				continue
			for k in 8:
				box.position = (p[1] as Vector2) - Vector2(px, px) * 0.5 + Vector2.from_angle(TAU * k / 8.0) * INK_W
				c.draw_texture_rect_region(tex, box, from, INK)


## Kłęby w kręgu pary: `over` – co trzeci, nad Maszynami i rzadszy, reszta na posadzce pod nimi.
func _draw_cloud(c: Control, over: bool) -> void:
	if _a <= 0.0 or not _feet.is_finite():
		return
	var reach := float(_s.get("steam_px", 0.0))
	var burst := 1.0 - exp(-_e * 3.2)
	var puffs: Array[Array] = []
	for i in PUFFS:
		if (i % 3 == 0) != over:
			continue
		var u := fposmod(_e / PUFF_S + _hash(i, 12.98), 1.0)
		var px := lerpf(PUFF_PX.x, PUFF_PX.y, u) * (0.8 + 0.4 * _hash(i, 78.23))
		var far := (reach - px * 0.12) * sqrt((i + 0.5) / PUFFS) * (0.8 + 0.2 * u) * burst  # równo w całym kręgu
		var at := _feet + Vector2.from_angle(i * GOLDEN + u * 0.35) * Vector2(1.0, FLAT) * far + Vector2(0, -26.0 * u)
		var k := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.55, 1.0, u))  # rodzi się i znika rozmiarem, nie kryciem
		if over:  # boss zostaje czytelny, para zasłania tylko jego otoczenie
			k *= smoothstep(BODY_CLEAR.x, BODY_CLEAR.y, at.distance_to(_feet + Vector2(0, -110)))
		puffs.append([i, at, px * k])
	_paint(c, puffs)


## Strumień z brzucha: pierwsze buchnięcie dalekie i gęste, potem krótsze kłęby.
func _draw_jet(c: Control) -> void:
	if _phase != OPEN or _left() < CLOSING / FPS:
		return
	var from := _feet + BELLY * Vector2(_face, 1.0)
	var push := 1.0 if _e < JET_S * 1.6 else 0.62
	var puffs: Array[Array] = []
	for i in JETS:
		var t := _e - i * JET_S / JETS
		if t < 0.0:
			continue
		var u := fposmod(t, JET_S) / JET_S
		var go := 1.0 - (1.0 - u) * (1.0 - u)
		var fan := (_hash(i, 21.7) - 0.5) * 1.0 + 0.95
		var at := from + Vector2(_face * cos(fan), sin(fan)) * JET_PX * push * go
		puffs.append([i + 2, at, lerpf(34.0, 150.0, go) * smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.45, 1.0, u))])
	_paint(c, puffs)


## Żar: przed otwarciem rośnie w brzuchu, przy otwartym ruszcie świeci na posadzkę.
func _draw_light() -> void:
	if not _alive or _phase == CLOSED:
		return
	var k := 1.0 if _phase == OPEN else 0.45 * _done() / maxf(0.1, float(_s["phase_s"]))
	var belly := _feet + BELLY * Vector2(_face, 1.0)
	var r := HEAT_R * (0.6 + 0.4 * k)
	_light.draw_texture_rect(_glow, Rect2(belly - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(EMBER, 0.26 * k))
	if _phase == OPEN:
		var spot := Vector2(HEAT_R * 1.3, HEAT_R * 0.55)
		_light.draw_texture_rect(_glow, Rect2(_feet + Vector2(_face * 90.0, 6.0) - spot, spot * 2.0), false,
			Color(EMBER, 0.24))


# --- krąg i tabliczki --------------------------------------------------------------------------------------------

## Kreskowany obrys zasięgu pary; w zapowiedzi domyka się razem z odliczaniem.
func _draw_rim() -> void:
	var at := _ghost_at if _planned else _feet
	var reach := float(_s.get("steam_px", 0.0))
	if not at.is_finite() or reach <= 0.0 or not (_planned or _phase != CLOSED):
		return
	var closing := _phase == WARNING
	var part := _done() / maxf(0.1, float(_s["phase_s"])) if closing else 1.0
	for i in DASHES:
		var a := TAU * i / DASHES - PI * 0.5
		var on := closing and float(i) / DASHES <= part
		var p := at + Vector2.from_angle(a) * reach
		var q := at + Vector2.from_angle(a + TAU / DASHES * DASH) * reach
		_ground.draw_line(p + Vector2(0, 3), q + Vector2(0, 3), Color(Pal.VOID, 0.5), RIM_W + 2.0, true)
		_ground.draw_line(p, q, Pal.ALARM if on else Color(Pal.BONE_SHADE, 0.6), RIM_W + (2.0 if on else 0.0), true)


func _draw() -> void:
	if _planned:
		var near := _machines_near(_ghost_at)
		_draw_tags(near, slow_for(near.size()))
	elif _phase == WARNING:
		_draw_tags(_s["targets"], float(_s["slow_pct"]))
	_draw_head()


func _draw_tags(ids: Array, slow: float) -> void:
	for id: int in ids:
		var v: MachineView = _hub.floor_view.view(id)
		if v != null:
			_plate(self, SLOW_ICON, "-%d%%" % roundi(slow * 100.0), v.position + TRAP_TAG, Pal.ALARM)


func _draw_head() -> void:
	var fig: BossFigure = _hub.boss()
	if not _alive or _phase == CLOSED or fig == null or not fig.visible:
		return
	var at := Vector2(_feet.x, maxf(fig.box().position.y - OVER_HEAD, TOP_Y))
	if _phase == WARNING:
		_plate(self, SLOW_ICON, "%d s" % ceili(_left()), at, Pal.ALARM)
	else:
		_plate(self, OPEN_ICON, "%s · %d s" % [_mult(), ceili(_left())], at, Pal.BONE)


## O ile zwolni każda z `count` pułapek w parze (liczby z danych bossa, jak w logice).
static func slow_for(count: int) -> float:
	var cfg := DB.boss_ability("iron_stoker")
	return minf(float(cfg["steam_slow_pct"]) * count, float(cfg["steam_slow_max"]))


func _mult() -> String:
	return "×%s" % String.num(float(_s.get("taken_mult", 1.0)), 1)


## Pułapki w kręgu pary, gdyby boss stanął w `at`.
func _machines_near(at: Vector2) -> Array:
	var out: Array = []
	for m: Dictionary in _machines:
		if at.is_finite() and at.distance_to(LAYOUT.nest_pos(int(m["cells"][0]))) <= float(_s["steam_px"]):
			out.append(int(m["id"]))
	return out


## Miejsce kręgu na obchodzie przed PLAY; „Ogranicz ruch”: początek obchodu.
func _ghost_step(delta: float) -> Vector2:
	if not Settings.reduce_motion:
		_ghost += GHOST_PX_S * delta
	return CURVE.loop_at(_ghost)


# --- przy pasku bossa --------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	var bar: Control = _hub.hud.boss
	var x := bar.position.x + PhaseBossBar.FULL.x + HUD_GAP
	var y := bar.position.y + PhaseBossBar.IN.get_center().y - ROW_H * 0.5 - 6.0
	var open := _phase == OPEN
	_row(Vector2(x, y), OPEN_ICON if open else SHUT_ICON, grate_text(), Pal.ALARM if open else Pal.PANEL)
	_row(Vector2(x, y + ROW_H + 5.0), SLOW_ICON, steam_text(), Pal.ALARM if _phase == WARNING else Pal.PANEL)
	var hot_x := roundf(bar.position.x + PhaseBossBar.IN.position.x + PhaseBossBar.IN.size.x * float(_s["hot_pct"]))
	var top := bar.position.y + PhaseBossBar.IN.position.y
	_hud.draw_rect(Rect2(hot_x - 5.0, top - 12.0, 10.0, 18.0), Pal.VOID)  # nacięcie u góry, liczby zostają odkryte
	_hud.draw_rect(Rect2(hot_x - 2.0, top - 9.0, 4.0, 12.0), Pal.ALARM if bool(_s["hot"]) else Pal.BONE)
	var line := ""
	if not _told.is_empty():
		line = tr(str(_told["text_key"])).format(_told["args"])
	elif _hot_t < HOT_S:
		line = tr("BOSS_IRON_STOKER_HUD_HOT").format({"every": ceili(float(DB.boss_ability("iron_stoker")["hot_closed_s"]))})
	if line != "":
		_hub.told.say(line, Pal.ALARM, SLOW_ICON)


## Wiersz rusztu (testy).
func grate_text() -> String:
	if _phase == OPEN:
		return tr("BOSS_IRON_STOKER_HUD_OPEN").format({"mult": _mult(), "s": ceili(_left())})
	return tr("BOSS_IRON_STOKER_HUD_SHUT").format({"pct": roundi((1.0 - float(_s["taken_mult"])) * 100.0)})


## Wiersz pary (testy).
func steam_text() -> String:
	if _phase != CLOSED:
		return tr("BOSS_IRON_STOKER_HUD_IN").format({"count": (_s["targets"] as Array).size(),
			"slow": roundi(float(_s["slow_pct"]) * 100.0)})
	if bool(_s["waiting"]):
		return tr("BOSS_IRON_STOKER_HUD_WAIT")
	return tr("BOSS_IRON_STOKER_HUD_NEXT").format({"s": ceili(_left())})


func _width(text: String) -> float:
	return get_theme_font(&"font", &"LabelBody").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		get_theme_font_size(&"font_size", &"LabelBody")).x


func _row(at: Vector2, icon: StringName, text: String, edge: Color) -> void:
	var w := _width(text)
	var box := Rect2(at.round(), Vector2(roundf(PAD * 3.0 + ICON + w), ROW_H))
	PhaseBossBar.plate(_hud, box)
	_hud.draw_rect(box.grow(-U), edge, false, U)
	_icon(_hud, icon, box.position + Vector2(PAD + ICON * 0.5, ROW_H * 0.5))
	PhaseBossBar.say(_hud, get_theme_font(&"font", &"LabelBody"), get_theme_font_size(&"font_size", &"LabelBody"), text,
		box.position + Vector2(PAD * 2.0 + ICON + w * 0.5, ROW_H * 0.5 - 1.0), Pal.BONE)


## Tabliczka ze znakiem i liczbą, środek w `at`.
func _plate(c: Control, icon: StringName, text: String, at: Vector2, edge: Color) -> void:
	var f := get_theme_font(&"font", &"LabelTitle")
	var px := get_theme_font_size(&"font_size", &"LabelTitle")
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var size_px := Vector2(roundf(PAD * 2.5 + ICON + tw), 38.0)
	var box := Rect2((at - size_px * 0.5).round(), size_px)
	c.draw_rect(Rect2(box.position + Vector2(U, U), box.size), Pal.INK)
	c.draw_rect(box, Pal.VOID)
	c.draw_rect(box.grow(-1.0), edge)
	c.draw_rect(box.grow(-U), Pal.VOID_2)
	_icon(c, icon, box.position + Vector2(PAD * 0.75 + ICON * 0.5, box.size.y * 0.5))
	PhaseBossBar.say(c, f, px, text, box.position + Vector2(PAD * 1.5 + ICON + tw * 0.5, box.size.y * 0.5 - 1.0), Pal.BONE)


func _icon(c: Control, id: StringName, at: Vector2) -> void:
	var pic := UiAssets.texture(id).get_size()
	pic *= ICON / maxf(pic.x, pic.y)
	c.draw_texture_rect(UiAssets.texture(id), Rect2((at - pic * 0.5).round(), pic), false)
