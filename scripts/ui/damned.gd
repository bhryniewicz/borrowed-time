# Damned: stwór z fali – od 25.12 demon z arkusza autora (art/v3/cut_fiend_ranks_20_12.py; id grafik `victim_<typ>`)
# – stojący stopami w punkcie węzła (0,0). Wygląd = typ (cięższy typ = wyższa ranga demona); pole logiki `look` nie
# zmienia sprite'a. Bez podpowiedzi i bez klikania (15.11, 25.12 – nie kładzie się go już na Maszynie).
# Sprite (filtr liniowy) ruszany tweenami (czasy `ui.victim_*` w balance.json): spadek z otworu Zsypu na pierścień
# (ease-in) + squash przy lądowaniu, oddech (skala Y, sinus). Ogranicz ruch → bez spadku i oddechu.
# 20.12 (Animator): jeśli manifest ma pętlę stania `<art>_idle` (taśma generatora art/anim_v3/src/victim_idle.py,
# kadr 1:1 ze sprite'em), sprite podmienia klatki z jej SpriteFrames (faza wg id ofiary) zamiast oddechu skalą;
# brak → jak wyżej. Ogranicz ruch → klatka 0 (= sprite statyczny).
# 25.12.2026 (pętla piętra): bijący Maszynę (`attack_to` – strona, w którą bije) zamachuje się, przechyla i błyska;
# „Ogranicz ruch” – stoi przechylony.
# Komponent nic nie liczy: dane z wpisu ofiary w snapshot (`Run.snapshot().chute.rings[i]`).
class_name Damned
extends Control

const SCALE := 3
## Powiększenie postaci w Piwnicy względem skali manifestu (D265: display_scale 0,4) – autor 19.11: ofiara ok. 100 px
## (Ciężki: obrys 180 px × 0,4 × 1,39 = 100); pomocnicy w HelperView.FIG_H. Inne ekrany rysują ofiary z manifestu.
const FIG_ZOOM := 1.39
const FLASH := preload("res://shaders/sprite_flash.gdshader")
const ATTACK_S := 0.9  # jeden zamach
## Klatki zamachu: do kiedy (część ATTACK_S), przechył (°), krok w stronę Maszyny (px).
const ATTACK: Array[Vector3] = [Vector3(0.45, 0, 0), Vector3(0.62, -9, -6), Vector3(0.7, 20, 18),
	Vector3(0.8, 16, 14), Vector3(0.9, 7, 5), Vector3(1.0, 0, 0)]
const ATTACK_HIT := 2  # klatka uderzenia
const ATTACK_FLASH := 0.2  # słabiej niż trafienie bossa – to on bije, nie obrywa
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
var _idle: SpriteFrames = null  # pętla stania `<art>_idle` (gdy jest w manifeście)
var _idle_anim := &""
var _idle_frame := 0
var _idle_t := 0.0
var _attack_t := 0.0
var _claw: Control
var _mat := ShaderMaterial.new()
var _hit := false  # klatka uderzenia zamachu


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body = _holder()
	add_child(_body)
	_figure = _holder()
	_body.add_child(_figure)
	_sprite = TextureRect.new()
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_figure.add_child(_sprite)
	_mat.shader = FLASH
	_paint()
	_claw = Control.new()
	_claw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_claw.visible = false
	_claw.draw.connect(_draw_claw)
	add_child(_claw)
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
	if _idle != null:
		_step_idle(delta)
	if attack_to != 0.0:
		_attack_t += delta
		_pose_attack()
	if Settings.reduce_motion:
		return
	if _idle == null and (_move == null or not _move.is_valid() or not _move.is_running()):
		_breath_t += delta
		var period := maxf(0.1, _ui(&"victim_breath_s", 2.4))
		_figure.scale.y = 1.0 + _ui(&"victim_breath_y", 0.015) * 0.5 * (1.0 - cos(TAU * _breath_t / period))


## Zamach w kilku klatkach; faza wg id, żeby rząd nie bił równo.
func _pose_attack() -> void:
	if _figure == null:
		return
	var f := ATTACK[0]
	var hit := false
	var side := attack_to if _body.position.is_zero_approx() else 0.0  # w locie ze Zsypu jeszcze nie bije
	if side != 0.0 and Settings.reduce_motion:
		f = ATTACK[4]
	elif side != 0.0:
		var u := fposmod(_attack_t / ATTACK_S + victim_id * 0.37, 1.0)
		var i := 0
		while u >= ATTACK[i].x and i < ATTACK.size() - 1:
			i += 1
		f = ATTACK[i]
		hit = i == ATTACK_HIT
		_claw.visible = i == ATTACK_HIT or i == ATTACK_HIT + 1
	if side == 0.0 or Settings.reduce_motion:
		_claw.visible = false
	_figure.rotation_degrees = f.y * side
	_figure.position.x = f.z * side
	_hit = hit
	_paint()
	_claw.position = Vector2(side * 46.0, -fig_h() * 0.5)
	_claw.scale.x = side if side != 0.0 else 1.0


## Barwa sprite'a: błysk zamachu, a poza nim odcień dymu.
func _paint() -> void:
	if _sprite == null:
		return
	_mat.set_shader_parameter(&"flash_color", Pal.BONE if _hit else Pal.GRACE)
	_mat.set_shader_parameter(&"amount", ATTACK_FLASH if _hit else smoke)
	_sprite.material = _mat if _hit or smoke > 0.0 else null


## Trzy rysy pazurów po skosie.
func _draw_claw() -> void:
	for k in 3:
		for i in int(CLAW / CLAW_U):
			var at := Vector2(k * 9.0 - i * 1.5 + 6.0, i * CLAW_U - CLAW * 0.5 + k * 3.0).snapped(Vector2.ONE * CLAW_U)
			_claw.draw_rect(Rect2(at, Vector2(CLAW_U * (2.0 if i > 1 and i < 6 else 1.0), CLAW_U)),
				Pal.BONE if k == 1 else Pal.ALARM)


## Pętla stania z manifestu (`<art>_idle`); klatka startowa wg id ofiary, żeby rząd nie oddychał równo.
func _play_idle() -> void:
	var id := StringName("%s_idle" % _art)
	_idle = UiAssets.sprite_frames(id)
	_idle_anim = UiAssets.anim_name(id)
	if _idle == null or not _idle.has_animation(_idle_anim) or _idle.get_frame_count(_idle_anim) == 0:
		_idle = null
		return
	_figure.scale = Vector2.ONE
	_idle_t = 0.0
	_show_idle(0 if Settings.reduce_motion else posmod(victim_id * 3, _idle.get_frame_count(_idle_anim)))


## Czas w tikach: klatka trwa duration / fps s; Ogranicz ruch → stoi na klatce 0.
func _step_idle(delta: float) -> void:
	if Settings.reduce_motion:
		if _idle_frame != 0:
			_show_idle(0)
		return
	var fps := _idle.get_animation_speed(_idle_anim)
	var n := _idle.get_frame_count(_idle_anim)
	if fps <= 0.0 or n <= 1:
		return
	_idle_t += delta
	var step := _idle.get_frame_duration(_idle_anim, _idle_frame) / fps
	if _idle_t < step:
		return
	var f := _idle_frame
	while _idle_t >= step:
		_idle_t -= step
		f = (f + 1) % n
		step = _idle.get_frame_duration(_idle_anim, f) / fps
	_show_idle(f)


func _show_idle(f: int) -> void:
	_idle_frame = f
	_sprite.texture = _idle.get_frame_texture(_idle_anim, f)


## Stopy w (0,0), wysokość postaci = obrys sprite'a × skala ekranu.
func _fit() -> void:
	CellarArt.place_figure(_sprite, _sprite.texture, String(_art), fig_h())


func _build() -> void:
	var weight := StringName(str(victim.get("weight", "")))
	var def := DB.victim(weight) as VictimDef
	var art: StringName = def.art_id if def != null and def.art_id != &"" else StringName("victim_%s" % weight)
	art = UiAssets.base_of(art)  # v3 (G5): alias (contrite → light) bierze plik wpisu bazowego
	if art == _art:
		return
	_art = art
	_sprite.texture = UiAssets.texture(_art)
	_fit()
	_play_idle()

## Wysokość postaci na ekranie (px): obrys sprite'a × skala manifestu × FIG_ZOOM.
func fig_h() -> float:
	return CellarArt.figure_h(_art, SCALE) * FIG_ZOOM
