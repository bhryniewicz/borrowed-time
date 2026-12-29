# BossFigure – boss widoczny przez całą walkę (uwagi autora 24.12.2026: „chcę zobaczyć walkę”). Od 27.12.2026 idzie
# drogą jak stwory (pozycję ustawia WallView z `x, y`), w jednej warstwie z Maszynami, wchodzi od razu, bez czekania na
# zapowiedź. Taśmy `<art>_walk|hit|die` z manifestu (figure_tape.gd), bez nich ciężkie kołysanie krokiem. Bez drogi
# (dawne pierścienie) stoi w FEET i wchodzi po zapowiedzi. Cios (`boss_hit`) = błysk, drgnięcie i „−N”, śmierć
# (`boss_killed`) = taśma `die` albo rozpad w kilku krokach.
# Wygląd z manifestu: pole `figure` bossa (data/bosses.json, np. `boss_fig_boiler_warden`), potem `boss_<id>`,
# zapasowo `boss_mini` / `boss_main` (źródła wszystkich: art/v3/three/boss_figures/).
# Sprite × ZOOM = rozmiar na ekranie, taśmy skaluje `figure_h`. „Ogranicz ruch”: bez drgania, błysku i rozpadu.
# Pola wpisu figury w data/assets.json: `no_flip` – nie odbija się w lewo (napisy na postaci), `look` – jej jasność
# zamiast wspólnej (ciemne postacie; gain, gamma), `smoke` – postać z dymu: shaders/boss_smoke.gdshader (pola = parametry),
# bez konturu. Kontur jest jeden dla wszystkich: ui.creature_outline.
class_name BossFigure
extends Control

const GROUP := &"boss_figure"
const ART_FMT := "boss_%s"
const FEET := Vector2(700, 560)  # układ świata Piwnicy; tylko bez drogi
const TAPE := preload("res://scripts/ui/figure_tape.gd")
const MIST := preload("res://scripts/ui/boss_mist.gd")
const ZOOM := 2.5  # px ekranu na px sprite'a
const STRIDE := 52.0  # px na krok
const SWAY_DEG := 1.8
const BOB := 6.0
const REST_S := 0.15
const LUNGE_ROAD_S := 2.2  # w marszu: zamach, potem kilka kroków
const LOOK := preload("res://scripts/ui/creature_look.gd")
const SMOKE := preload("res://shaders/boss_smoke.gdshader")
const FLASH_S := 0.1
const SHAKE: Array[float] = [6.0, -5.0, 4.0, -2.0, 1.0]
const SHAKE_STEP_S := 0.035
const EDGE_X := 1100.0
const POP_S := 0.8
const POP_RISE := 36.0
const RISE_A: Array[float] = [0.25, 0.5, 0.75, 1.0]  # wejście: krycie kolejnych kroków
const RISE_STEP_S := 0.09
const DIE_S := 0.6
const LUNGE_S := 1.2  # zamach bossa; zaczęty idzie do końca, trafienie go nie przerywa
## Klatki zamachu: do kiedy (część LUNGE_S), przechył (°).
const LUNGE: Array[Vector2] = [Vector2(0.6, 0), Vector2(0.74, -3), Vector2(0.82, 7), Vector2(0.92, 4), Vector2(1.0, 0)]
const BODY_W := 0.45  # tułów – środkowa część szerokości, bez skrzydeł (kotwica efektów)

var hold: PhaseSpellHold  # ciosy zaklęcia czekają na bębny (ustawia BossIntro)
var victim_id := -1  # ofiara-boss stojąca przy pierścieniu; -1 – jest w Maszynie
var last_id := -1  # ofiara-boss tej walki, także gdy jest w Maszynie
var smoke := 0.0  # siła zielonego odcienia (dym na sali, WallView)
var attack_to := 0.0  # bije Maszynę: −1 w lewo, 1 w prawo (WallView)

var act := &""  # poza umiejętności (taśma) i jej klatka – ustawia boss_fx/<id>.gd; przed ciosem i marszem
var act_frame := 0
var mist: MIST  # mgiełka wokół postaci; null = boss bez sekcji `mist` w data/boss_fx/<id>.json
var on_road := false
var face := 1.0

var _tape := TAPE.new()
var _way := 0.0
var _rest_t := 0.0
var _px_now := 0.0
var _art := &""
var _turns := true  # odbija się w lewo; `no_flip` we wpisie = cyfry na piersi zostają czytelne
var _px := Vector2.ZERO
var _body := Control.new()
var _sprite := TextureRect.new()
var _mat := LOOK.material(true)
var _wait := 0.0  # do wejścia figury
var _in_t := 0.0
var _hit_t := INF
var _flinch_t := INF  # od ostatniej taśmy `hit` (nie częściej niż ui.creature_look.boss_hit_gap_s)
var _swing_at := -INF  # `_in_t` z początku zamachu
var _swing_to := 0.0  # jego strona
var _die_t := -1.0


func _init() -> void:
	name = "BossFigure"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = FEET
	visible = false
	add_to_group(GROUP)
	draw.connect(_draw_shadow)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	_mat.set_shader_parameter(&"flash_color", Pal.BONE)
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.material = _mat
	_body.add_child(_sprite)


func _ready() -> void:
	EventBus.boss_spawned.connect(func(p: Dictionary) -> void: enter(p, BossIntro.wait_s(p)))
	EventBus.boss_hit.connect(func(p: Dictionary) -> void: _when_seen(strike.bind(int(p.get("damage", 0)))))
	EventBus.boss_killed.connect(func(_p: Dictionary) -> void: _when_seen(die))
	EventBus.wave_cleared.connect(func(_p: Dictionary) -> void: _gone_if_alive())
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: clear())


## Id grafiki bossa: `figure` albo `boss_<id>` z manifestu, a bez nich zapasowa po rodzaju.
static func art_of(boss: Dictionary) -> StringName:
	var fig := StringName(str(boss.get("figure", "")))
	if fig != &"" and UiAssets.has_file(fig):
		return fig
	var own := StringName(ART_FMT % str(boss.get("id", "")))
	return own if UiAssets.has(own) else StringName(ART_FMT % str(boss.get("kind", "mini")))


## Obrys figury w układzie rodzica (kotwica efektów pułapek).
func box() -> Rect2:
	var w := roundf(_px.x * BODY_W)
	return Rect2(position + Vector2(-roundf(w * 0.5), -_px.y), Vector2(w, _px.y))


func enter(boss: Dictionary, wait_s := 0.0) -> void:
	clear()
	_art = art_of(boss)
	_turns = not bool(UiAssets.entry(_art).get("no_flip", false))
	_mat = LOOK.material(true, UiAssets.entry(_art).get("look", {}))
	var smoke_look: Dictionary = UiAssets.entry(_art).get("smoke", {})
	if not smoke_look.is_empty():
		_mat.shader = SMOKE
		for k: String in smoke_look:
			_mat.set_shader_parameter(StringName(k), float(smoke_look[k]))
	_sprite.material = _mat
	var tex := UiAssets.texture(_art)
	_px = tex.get_size() * ZOOM
	_sprite.texture = tex
	_sprite.texture_filter = UiAssets.texture_filter(_art)
	_sprite.size = _px
	_sprite.position = Vector2(-roundf(_px.x * 0.5), -_px.y)
	_tape.setup(_sprite, _art)
	_tape.play(&"idle")
	var fog := MIST.config(str(boss.get("id", "")))
	if not fog.is_empty():
		mist = MIST.new()
		add_child(mist)
		mist.setup(fog, _px)
	_wait = wait_s
	_in_t = 0.0
	queue_redraw()
	_apply()


func clear() -> void:
	_art = &""
	if mist != null:
		mist.drop_layers()
		mist.free()
	mist = null
	_die_t = -1.0
	_hit_t = INF
	_flinch_t = INF
	_swing_at = -INF
	attack_to = 0.0
	act = &""
	last_id = -1
	on_road = false
	_way = 0.0
	position = FEET
	release_ring()
	visible = false


## Boss jest na polu (także zanim wejdzie po zapowiedzi).
func active() -> bool:
	return _art != &""


## Wpis ofiary-bossa stojącej przy pierścieniu (WallView.sync).
func on_ring(v: Dictionary) -> void:
	victim_id = int(v.get("id", -1))
	last_id = victim_id
	if not active():  # wczytana gra: zdarzenia `boss_spawned` nie było
		var who := Run.phase.boss_info() if Run.phase != null else {}
		enter(who.merged({"kind": v["boss"]}, true))


## Co klatkę z WallView: stopy na drodze, `px` od poprzedniej klatki, strona marszu.
func walk_to(at: Vector2, px: float, side: float) -> void:
	if not active() or _die_t >= 0.0:
		return
	if not on_road:
		on_road = true
		_wait = 0.0
	position = at
	_way += px
	face = side if _turns else 1.0
	if px > 0.0:
		_rest_t = 0.0
		_px_now = px


## Obrysy stworów (układ rodzica) idących za bossem: w tych miejscach figura jest przejrzysta.
func see_through(behind: Array[Rect2]) -> void:
	var at: Array[Vector4] = []
	if active() and _die_t < 0.0:
		var to_sprite := _sprite.get_transform().affine_inverse() * _body.get_transform().affine_inverse()
		for r in behind:
			var deep := (position.y - r.end.y) / LOOK.number(&"window_fade_px")
			if deep <= 0.0 or absf(r.get_center().x - position.x) > (_px.x + r.size.x) * 0.5 \
					or r.end.y < position.y - _px.y:
				continue
			var half := r.size * Vector2(1.1, 0.72) * minf(deep, 1.0)
			var mid := to_sprite * (r.get_center() - position)
			at.append(Vector4(mid.x, mid.y, half.x, half.y))
	LOOK.open_windows(_mat, at)


func release_ring() -> void:
	victim_id = -1


func strike(damage: int) -> void:
	if not active() or _die_t >= 0.0:
		return
	_wait = 0.0  # pierwszy cios nie trafia w pustkę
	if _flinch_t >= LOOK.number(&"boss_hit_gap_s") and _lunge_u() >= 1.0 and _tape.has(&"hit") and act == &"" \
			and not Settings.reduce_motion:
		_tape.play(&"hit", 0, true)
		_flinch_t = 0.0
	_hit_t = 0.0
	_pop(damage)


func die() -> void:
	if not active():
		return
	_wait = 0.0
	release_ring()
	if Settings.reduce_motion:
		clear()
		return
	_die_t = 0.0
	LOOK.no_outline(_mat)
	see_through([])
	_tape.play(&"die", 0, true)
	if mist != null:
		mist.scatter()


## Ile trwa malowana śmierć; 0 = bez taśmy, bez bossa albo „Ogranicz ruch” (stempel nie czeka).
func die_s() -> float:
	return _tape.length_s(&"die") if active() and not Settings.reduce_motion else 0.0


func _when_seen(f: Callable) -> void:
	if hold == null or not hold.defer(f):
		f.call()


## Horda skończona bez zabicia bossa (debug): figura znika od razu.
func _gone_if_alive() -> void:
	if _die_t < 0.0 and (hold == null or not hold.active()):
		clear()


func _process(delta: float) -> void:
	if not active():
		return
	if _wait > 0.0:
		_wait -= delta
	else:
		_in_t += delta
	_hit_t += delta
	_flinch_t += delta
	_rest_t += delta
	_step_swing()
	_step_tape(delta)
	if mist != null:
		mist.step(delta, position)
	if _die_t >= 0.0:
		_die_t += delta
		if _die_t >= (_tape.length_s(&"die") if _tape.state == &"die" else DIE_S):
			clear()
			return
	_apply()


## Nowy zamach: jest kogo bić, poprzedni skończony, a trafienie dograło. Poza umiejętności go kasuje.
func _step_swing() -> void:
	if act != &"":
		_swing_at = -INF
	elif attack_to != 0.0 and _in_t - _swing_at >= (LUNGE_ROAD_S if on_road else LUNGE_S) \
			and (_tape.state != &"hit" or _tape.done):
		_swing_at = _in_t
		_swing_to = attack_to
		if _tape.has(&"attack") and _die_t < 0.0:
			_tape.play(&"attack", 0, true)


## Śmierć i trafienie dogrywają do końca, potem zamach, chód albo stanie.
func _step_tape(delta: float) -> void:
	if _tape.state == &"die" or _tape.state == &"hit" and not _tape.done:
		_tape.step(delta, false)
	elif act != &"" and _tape.has(act):
		_tape.pose(act, act_frame)
	elif _lunge_u() < 1.0 and _tape.has(&"attack"):
		_tape.play(&"attack")
		_tape.step(delta * _tape.length_s(&"attack") / LUNGE_S, false)
	elif _rest_t <= REST_S and _tape.has(&"walk"):
		_tape.walk(_px_now)
	else:
		_tape.play(&"idle")
		_tape.step(delta)
	_px_now = 0.0


## Miejsce w zamachu 0–1; 1 = między zamachami.
func _lunge_u() -> float:
	return minf((_in_t - _swing_at) / LUNGE_S, 1.0)


func _apply() -> void:
	visible = _wait <= 0.0
	var calm := Settings.reduce_motion
	if _mat.shader == SMOKE:
		_mat.set_shader_parameter(&"t", 0.0 if calm else _in_t)
		_mat.set_shader_parameter(&"blend", _tape.to_next())
	var a := 1.0 if calm else RISE_A[mini(int(_in_t / RISE_STEP_S), RISE_A.size() - 1)]
	if _die_t >= 0.0 and _tape.state != &"die":
		a = 1.0 - floorf(_die_t / DIE_S * RISE_A.size()) / RISE_A.size()
	modulate.a = a
	var hit := not calm and _hit_t < FLASH_S
	_mat.set_shader_parameter(&"flash_color", Pal.BONE if hit else Pal.GRACE)
	_mat.set_shader_parameter(&"amount", LOOK.number(&"boss_flash") if hit else smoke)
	var i := int(_hit_t / SHAKE_STEP_S) if _hit_t < 1.0 else SHAKE.size()
	_body.position.x = SHAKE[i] if not calm and i < SHAKE.size() else 0.0
	var step := sin(_way / STRIDE * PI) if on_road and not calm and not _tape.has(&"walk") else 0.0
	if on_road:
		_body.position.y = -absf(step) * BOB
	var to := face
	var tilt := 0.0
	var u := _lunge_u()
	if u < 1.0 and act == &"" and not calm and _die_t < 0.0:
		var k := 0
		while u >= LUNGE[k].x and k < LUNGE.size() - 1:
			k += 1
		tilt = LUNGE[k].y * _swing_to
		if _turns:
			to = _swing_to  # na czas ciosu zwraca się do Maszyny
		if _tape.state == &"attack":
			tilt = 0.0
	_body.rotation_degrees = tilt + step * SWAY_DEG
	_body.scale.x = to if on_road else 1.0


## „−N” obok głowy, w górę całymi pikselami.
func _pop(damage: int) -> void:
	if damage <= 0:
		return
	var l := UiBits.label("-%d" % damage, &"LabelTimer", Pal.BONE)
	l.add_theme_color_override(&"font_outline_color", Pal.VOID)
	l.add_theme_constant_override(&"outline_size", 10)
	l.position = Vector2(roundf(_px.x * 0.16) + 40.0, -_px.y * 0.72)
	add_child(l)
	if position.x > EDGE_X:  # przy prawym wejściu liczba stoi po lewej, bo zasłoniłby ją panel
		l.position.x = -l.position.x - l.get_minimum_size().x
	var from := l.position.y
	var tw := l.create_tween()
	if Settings.reduce_motion:
		tw.tween_interval(POP_S)
	else:
		tw.tween_method(func(k: float) -> void: l.position.y = roundf(from - POP_RISE * k), 0.0, 1.0, POP_S)
	tw.tween_callback(l.queue_free)


func _draw_shadow() -> void:
	LOOK.draw_shadow(self, _px.x * LOOK.number(&"boss_shadow_w"))
