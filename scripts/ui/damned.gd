# Damned: stwór z fali – od 25.12 demon z arkusza autora (art/v3/cut_fiend_ranks_20_12.py; id grafik `victim_<typ>`)
# – stojący stopami w punkcie węzła (0,0). Wygląd = typ (cięższy typ = wyższa ranga demona); pole logiki `look` nie
# zmienia sprite'a. Bez podpowiedzi i bez klikania (15.11, 25.12 – nie kładzie się go już na Maszynie).
# Pętla piętra na drogach (27.12.2026): węzeł przesuwa WallView, a figura idzie – taśma `<art>_walk`, bez niej kołysanie
# w tempie przebytych px. Stany `state` ze snapshotu (walk / attack / held), cios w nią (`hit`), śmierć (`die`, potem
# węzeł sam znika). Taśmy: figure_tape.gd (brak w manifeście = ruch proceduralny). Odwrócenie = `face`; grafiki
# patrzą w prawo. Inne działanie na Maszynę niż bicie = jeden gest na cios (`gesture`): wyłącza – przyciska dłoń,
# spowalnia – ciągnie w dół, kradnie czas – chwyta i szarpie do siebie; przy dłoni znak skutku.
# Kontur i miękki cień: creature_look.gd. Nad głową pasek życia od pierwszego trafienia.
# Bez drogi (dawne pierścienie): spadek z otworu Zsypu (`ui.victim_*` w balance.json), oddech skalą albo taśma `idle`.
# Bijący Maszynę (`attack_to` – strona) zamachuje się, przechyla i błyska. „Ogranicz ruch” – bez klatek i kołysania.
# Komponent nic nie liczy: dane z wpisu ofiary w snapshot (`Run.snapshot().chute.rings[i]`).
class_name Damned
extends Control

const SCALE := 3
## Powiększenie postaci w Piwnicy względem skali manifestu (D265: display_scale 0,4) – autor 19.11: ofiara ok. 100 px
## (Ciężki: obrys 180 px × 0,4 × 1,39 = 100); pomocnicy w HelperView.FIG_H. Inne ekrany rysują ofiary z manifestu.
const FIG_ZOOM := 1.39
const LOOK := preload("res://scripts/ui/creature_look.gd")
const TAPE := preload("res://scripts/ui/figure_tape.gd")
const SHAPES := preload("res://scripts/ui/trap_abilities/_ctx.gd")
const ATTACK_S := 0.9  # jeden zamach
## Klatki zamachu: do kiedy (część ATTACK_S), przechył (°), krok w stronę Maszyny (px).
const ATTACK: Array[Vector3] = [Vector3(0.45, 0, 0), Vector3(0.62, -9, -6), Vector3(0.7, 20, 18),
	Vector3(0.8, 16, 14), Vector3(0.9, 7, 5), Vector3(1.0, 0, 0)]
const ATTACK_HIT := 2  # klatka uderzenia
const ATTACK_FLASH := 0.2  # słabiej niż trafienie bossa – to on bije, nie obrywa
const ROAD_ATTACK_S := 1.5  # w marszu: zamach, potem kilka kroków
## Gesty: do której sekundy, przechył (°), krok w stronę Maszyny (px), klatka taśmy `attack`.
const GESTURES := {
	&"disable": [[0.08, -8, -6, 1], [0.16, 8, 10, 2], [0.55, 12, 18, 3], [0.7, 4, 6, 4]],
	&"slow": [[0.08, -8, -6, 1], [0.18, 6, 12, 2], [0.4, 12, 14, 3], [0.65, 22, 10, 3], [0.8, 8, 4, 4]],
	&"steal_time": [[0.08, 6, 4, 2], [0.26, 16, 20, 3], [0.36, -4, -4, 4], [0.65, -14, -16, 4], [0.8, -6, -6, 5]],
}
const SIGNS := {&"disable": &"icon_state_off", &"slow": &"icon_state_slow", &"steal_time": &"ui_hourglass_small_s"}
const SIGN_R := 23.0  # krążek pod znakiem
const SIGN_AT := 0.08  # od tej sekundy widać znak
const SIGN_FAR := 62.0  # px od osi stwora: przy Maszynie
const HIT_S := 0.1  # błysk i szarpnięcie po trafieniu
const HIT_GAP_S := 0.4  # nie częściej (wiązki biją co chwilę)
const HIT_FLASH := 0.35
const HIT_PX := 4.0
const STRIDE := 34.0  # px na krok
const SWAY_DEG := 3.0
const BOB := 5.0
const REST_S := 0.15  # krótszy postój to przerwa między krokami logiki
const APPEAR_S := 0.25
const DIE_S := 0.55  # upadek bez taśmy
const DIE_DEG := 78.0
const BAR := Vector2(52, 4)  # pasek życia bez obrysu
const BAR_UP := 9.0
const WANTED := &"reel_sym_wanted"  # znak nad stworem z listu gończego
const WANTED_PX := 42.0
const WANTED_UP := 6.0
const CLAW := 27.0  # długość rysy
const CLAW_U := 3.0

var victim: Dictionary = {}
var victim_id := -1
## Bije Maszynę: −1 w lewo, 1 w prawo, 0 – nie bije.
var attack_to := 0.0:
	set(v):
		if v != attack_to:
			attack_to = v
			_pose_attack()
var face := 1.0  # strona marszu
var on_road := false  # idzie drogą (WallView), nie stoi przy pierścieniu
var outside := true  # jeszcze za wejściem (WallView)
var dying := false

## Siła zielonego odcienia, gdy na sali stoi dym (WallView).
var smoke := 0.0:
	set(v):
		if v != smoke:
			smoke = v
			_paint()

var _body: Control  # przesunięcie (spadek) i obrót (kołysanie); stopy w (0,0)
var _figure: Control  # skala (squash, oddech) wokół stóp
var _sprite: TextureRect
var _art := &""
var _breath_t := 0.0
var _move: Tween = null
var _tape := TAPE.new()
var _bar: Control
var _way := 0.0  # px przebyte (faza kroku)
var _px := 0.0  # px w tej klatce
var _rest_t := 0.0  # od ostatniego ruchu
var _hit_t := INF
var _die_t := 0.0
var _fade := 0.0  # > 0 pojawia się
var _attack_t := 0.0
var _claw: Control
var _mat := LOOK.material()
var _marked := false  # kontur stwora z listu gończego
var _act := &""  # trwający gest
var _act_t := 0.0
var _act_side := 1.0
var _sign: Control
var _hit := false  # klatka uderzenia zamachu


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body = _holder()
	add_child(_body)
	_figure = _holder()
	_body.add_child(_figure)
	_sprite = TextureRect.new()
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite.material = _mat
	_figure.add_child(_sprite)
	_paint()
	_claw = Control.new()
	_claw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_claw.visible = false
	_claw.draw.connect(_draw_claw)
	add_child(_claw)
	_sign = _holder()
	_sign.draw.connect(_draw_sign)
	add_child(_sign)
	_bar = _holder()
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	draw.connect(_draw_shadow)
	if not victim.is_empty():
		_build()


func _holder() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Dane ofiary (wpis snapshotu). Przebudowa tylko przy zmianie typu.
func set_victim(v: Dictionary) -> void:
	victim = v
	victim_id = int(v.get("id", -1))
	if is_node_ready():
		_build()
		_bar.queue_redraw()


## Co klatkę z WallView: `px` drogi od poprzedniej klatki, strona marszu.
func walk(px: float, side: float) -> void:
	on_road = true
	_px = px if str(victim.get("state", "")) != "held" else 0.0
	_way += _px
	face = side


## Wejście na salę bez portalu: krótkie pojawienie zamiast spadku ze Zsypu.
func appear() -> void:
	_fade = 0.0 if Settings.reduce_motion else APPEAR_S
	modulate.a = 0.0 if _fade > 0.0 else 1.0


## Materiał figury dla wyjścia z portalu (roads/portal_emerge.gd).
func look_material() -> ShaderMaterial:
	return _mat


## Trafiony pułapką albo zaklęciem.
func hit() -> void:
	if dying or _hit_t < HIT_GAP_S or Settings.reduce_motion:
		return
	_hit_t = 0.0
	if _tape.has(&"hit") and _tape.state != &"attack":
		_tape.play(&"hit", 0, true)


## Cios inny niż bicie (WallView): `effect` z SIGNS, `side` – strona Maszyny.
func gesture(effect: StringName, side: float) -> void:
	if dying or not GESTURES.has(effect):
		return
	_act = effect
	_act_t = 0.0
	_act_side = side


## Ginie tam, gdzie stoi: taśma `die` albo upadek; potem węzeł znika sam.
func die() -> void:
	if Settings.reduce_motion or not visible:
		queue_free()
		return
	dying = true
	attack_to = 0.0
	_end_gesture()
	modulate.a = 1.0
	_hit_t = 0.0
	_die_t = 0.0
	_bar.visible = false
	LOOK.no_outline(_mat)
	_tape.play(&"die", 0, true)


## Pojawienie się przy pierścieniu: sprite wypada z `from` (otwór Zsypu, współrzędne rodzica) i spada tweenem na
## pozycję węzła (ease-in), przy lądowaniu squash. `from` = INF albo Ogranicz ruch → od razu stoi.
func play_fall(from := Vector2.INF) -> void:
	if Settings.reduce_motion or from == Vector2.INF:
		return
	_kill_move()
	_body.position = from - position
	_move = create_tween()
	_move.tween_property(_body, "position", Vector2.ZERO, _ui(&"victim_fall_s", 0.35)) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var sq := _ui(&"victim_squash_s", 0.12) * 0.5
	_move.tween_property(_figure, "scale:y", _ui(&"victim_squash_y", 0.92), sq)
	_move.tween_property(_figure, "scale:y", 1.0, sq)


func _kill_move() -> void:
	if _move != null and _move.is_valid():
		_move.kill()
	_body.position = Vector2.ZERO
	_figure.scale = Vector2.ONE


func _ui(key: StringName, fallback: float) -> float:
	return float(DB.balance.get_value("ui.%s" % key, fallback))


func _process(delta: float) -> void:
	if _figure == null:
		return
	_hit_t += delta
	_rest_t = 0.0 if _px > 0.0 else _rest_t + delta
	_step_fade(delta)
	if dying and _fade == 0.0:
		_step_die(delta)
		return
	if attack_to != 0.0:
		_attack_t += delta
	if _act != &"":
		_step_gesture(delta)
	else:
		_step_tape(delta)
		_pose_attack()
	_px = 0.0
	if Settings.reduce_motion:
		return
	if not on_road and not _tape.has(&"idle") and (_move == null or not _move.is_valid() or not _move.is_running()):
		_breath_t += delta
		var period := maxf(0.1, _ui(&"victim_breath_s", 2.4))
		_figure.scale.y = 1.0 + _ui(&"victim_breath_y", 0.015) * 0.5 * (1.0 - cos(TAU * _breath_t / period))


func _step_fade(delta: float) -> void:
	if _fade > 0.0:
		_fade = maxf(0.0, _fade - delta)
		modulate.a = 1.0 - _fade / APPEAR_S


## Trafienie i zamach dogrywają do końca, potem chód albo stanie.
func _step_tape(delta: float) -> void:
	var striking := _strike_u() < 1.0 and attack_to != 0.0
	if _tape.state == &"hit" and not _tape.done:
		_tape.step(delta, false)
	elif striking and _tape.has(&"attack"):
		if _tape.state != &"attack":
			_tape.play(&"attack")
		_tape.step(delta * _tape.length_s(&"attack") / ATTACK_S, false)
	elif _rest_t < REST_S and _tape.has(&"walk"):
		_tape.walk(_px)
	else:
		_tape.play(&"idle", victim_id * 3)
		_tape.step(delta)


func _step_die(delta: float) -> void:
	_die_t += delta
	var full := _tape.length_s(&"die") if _tape.state == &"die" else DIE_S
	if _tape.state == &"die":
		_tape.step(delta, false)
	else:
		var u := minf(_die_t / DIE_S, 1.0)
		_figure.rotation_degrees = -face * DIE_DEG * u * u
		_figure.position = Vector2(-face * 10.0 * u, 0)
		modulate.a = 1.0 - smoothstep(0.6, 1.0, u)
	_hit = _hit_t < HIT_S
	_paint(HIT_FLASH)
	if _die_t >= full:
		queue_free()


func _end_gesture() -> void:
	_act = &""
	_sign.queue_redraw()


## Gest klatka po klatce; „Ogranicz ruch” – jedna poza na cały gest.
func _step_gesture(delta: float) -> void:
	_act_t += delta
	var rows: Array = GESTURES[_act]
	if _act_t >= float(rows.back()[0]):
		_end_gesture()
		return
	var i := 0
	while _act_t >= float(rows[i][0]):
		i += 1
	if Settings.reduce_motion:
		i = 2
	_claw.visible = false
	_tape.pose(&"attack", int(rows[i][3]))
	_figure.scale.x = _act_side if on_road else 1.0
	_figure.rotation_degrees = float(rows[i][1]) * _act_side * (0.5 if _tape.state == &"attack" else 1.0)
	_figure.position = Vector2(float(rows[i][2]) * _act_side, 0)
	_hit = false
	_paint()
	_sign.queue_redraw()


## Znak skutku przy dłoni: wyłączenie i spowolnienie zostają przy Maszynie, skradziony czas jedzie do stwora.
func _draw_sign() -> void:
	if _act == &"" or _act_t < SIGN_AT:
		return
	var total := float((GESTURES[_act] as Array).back()[0])
	var u := 0.3 if Settings.reduce_motion else (_act_t - SIGN_AT) / (total - SIGN_AT)
	var x := SIGN_FAR
	var y := -fig_h() * 0.55
	if _act == &"steal_time":
		x = lerpf(SIGN_FAR, 0.0, smoothstep(0.2, 0.9, u))
		y -= sin(clampf(u, 0.0, 1.0) * PI) * 26.0
	elif _act == &"slow":
		y += 18.0 * smoothstep(0.2, 0.9, u)
	var r := SIGN_R + (6.0 if u < 0.12 else 0.0)
	var tex := UiAssets.texture(SIGNS[_act])
	var at := Vector2(x * _act_side, y).round()
	_sign.draw_circle(at, r, Pal.VOID)
	_sign.draw_circle(at, r - 2.0, Pal.BONE_SHADE if _act == &"slow" else Pal.ALARM)
	_sign.draw_circle(at, r - 4.0, Pal.VOID_2)
	_sign.draw_texture(tex, at - tex.get_size() * 0.5)


## Miejsce w zamachu 0…1; ≥ 1 – między zamachami. Faza wg id, żeby stwory nie biły równo.
func _strike_u() -> float:
	var every := ROAD_ATTACK_S if on_road else ATTACK_S
	return fposmod(_attack_t + victim_id * 0.37 * every, every) / ATTACK_S


## Zamach w kilku klatkach na ciele w marszu: kołysanie krokiem i szarpnięcie po trafieniu dodają się do niego.
func _pose_attack() -> void:
	if _figure == null or dying:
		return
	var f := ATTACK[0]
	var blow := false
	var side := attack_to if _body.position.is_zero_approx() else 0.0  # w locie ze Zsypu jeszcze nie bije
	_claw.visible = false
	var to := face
	if side != 0.0 and Settings.reduce_motion:
		f = ATTACK[4]
	elif side != 0.0:
		var u := _strike_u()
		var i := 0
		while u >= ATTACK[i].x and i < ATTACK.size() - 1:
			i += 1
		f = ATTACK[i] if u < 1.0 else ATTACK[0]
		blow = i == ATTACK_HIT
		_claw.visible = i == ATTACK_HIT or i == ATTACK_HIT + 1
		if on_road and u < 1.0 and (i > 0 or _tape.state == &"attack"):
			to = side  # na czas ciosu zwraca się do Maszyny
		if _tape.state == &"attack":
			f = ATTACK[0]
	var pull := -to * HIT_PX if _hit_t < HIT_S and not Settings.reduce_motion else 0.0
	var step := sin(_way / STRIDE * PI) if on_road and not _tape.has(&"walk") and not Settings.reduce_motion else 0.0
	_figure.scale.x = to if on_road else 1.0
	_figure.rotation_degrees = f.y * side + step * SWAY_DEG
	_figure.position = Vector2(f.z * side + pull, -absf(step) * BOB)
	_hit = blow or _hit_t < HIT_S and not Settings.reduce_motion
	_paint(ATTACK_FLASH if blow else HIT_FLASH)
	_claw.position = Vector2(side * 46.0, -fig_h() * 0.5)
	_claw.scale.x = side if side != 0.0 else 1.0


## Barwa sprite'a: błysk ciosu, a poza nim odcień dymu.
func _paint(flash := ATTACK_FLASH) -> void:
	if _sprite == null:
		return
	_mat.set_shader_parameter(&"flash_color", Pal.BONE if _hit else Pal.GRACE)
	_mat.set_shader_parameter(&"amount", flash if _hit else smoke)


## Trzy rysy pazurów po skosie.
func _draw_claw() -> void:
	for k in 3:
		var mid := Vector2(k * 9.0 + 6.0 - CLAW / CLAW_U * 0.75, k * 3.0)
		var half := Vector2(-CLAW / CLAW_U * 0.75, CLAW * 0.5)
		for w: Array in [[CLAW_U * 3.0, Pal.VOID], [CLAW_U * 1.6, Pal.BONE if k == 1 else Pal.ALARM]]:
			for end: Vector2 in [half, -half]:
				SHAPES.wedge(_claw, mid, mid + end, w[0], w[1])


## Cienki pasek nad głową, dopiero gdy stwór oberwał; stwór z listu gończego ma nad nim list.
func _draw_bar() -> void:
	if on_road and bool(victim.get("wanted", false)):
		var at := Vector2(-WANTED_PX * 0.5, -fig_h() - BAR_UP - WANTED_UP - WANTED_PX).round()
		_bar.draw_texture_rect(UiAssets.texture(WANTED), Rect2(at, Vector2.ONE * WANTED_PX), false)
	var top := float(victim.get("hp_max", 0))
	var hp := float(victim.get("hp", 0))
	if not on_road or top <= 0.0 or hp >= top or hp <= 0.0:
		return
	var r := Rect2(Vector2(-BAR.x * 0.5, -fig_h() - BAR_UP), BAR)
	_bar.draw_rect(r.grow(1.0), Pal.VOID)
	_bar.draw_rect(r, Pal.VOID_DEEP)
	_bar.draw_rect(Rect2(r.position, Vector2(maxf(1.0, roundf(BAR.x * hp / top)), BAR.y)), Pal.ALARM)


func _draw_shadow() -> void:
	LOOK.draw_shadow(self, fig_h() * LOOK.number(&"shadow_w"))


## Stopy w (0,0), wysokość postaci = obrys sprite'a × skala ekranu.
func _fit() -> void:
	CellarArt.place_figure(_sprite, _sprite.texture, String(_art), fig_h())


func _build() -> void:
	if _marked != bool(victim.get("wanted", false)):
		_marked = not _marked
		LOOK.mark_wanted(_mat, _marked)
	var weight := StringName(str(victim.get("weight", "")))
	var def := DB.victim(weight) as VictimDef
	var art: StringName = def.art_id if def != null and def.art_id != &"" else StringName("victim_%s" % weight)
	art = UiAssets.base_of(art)  # v3 (G5): alias (contrite → light) bierze plik wpisu bazowego
	if art == _art:
		return
	_art = art
	_sprite.texture = UiAssets.texture(_art)
	_fit()
	_tape.setup(_sprite, _art)
	_tape.play(&"idle", victim_id * 3)
	queue_redraw()


## Wysokość postaci na ekranie (px): obrys sprite'a × skala manifestu × FIG_ZOOM.
func fig_h() -> float:
	return CellarArt.figure_h(_art, SCALE) * FIG_ZOOM
