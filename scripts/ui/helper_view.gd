# HelperView (M6 §5 `helper_view.tscn`; komponent `HelperStatus`): pomocnik przy lewej krawędzi płyty swojej
# Maszyny (stopy na linii stóp Maszyny), plakietka nad głową: `WAITING` (`PanelPull`, tekst ciemny – nie ma pasującej
# ofiary) albo `UNPAID` (`PanelPenalty` scab + ⊘ Krwi – Kat bez Krwi na utrzymanie; minus = scab, nie alarm –
# zasada 8). Klik → `pressed(helper_id)` (Piwnica otwiera HelperPopup). Dane: wpis `run.helpers.list[]`. Nic nie
# liczy – czasy pracy i drogi z payloadów zdarzeń, czasy efektów `ui.helper_*` z balance.json.
# Pomocnicy v5 (19.11, paczka autora `borrowed-time-pomocnicy-v5` §2–4): pojedyncze klatki – `helper_<klasa>_small_hd`
# (przód: stoi, pracuje, idzie w bok/w dół) i `helper_<klasa>_back_hd` (tył: idzie w górę ekranu), zmniejszone płynnie
# (filtr liniowy + mipmapy z manifestu) do wysokości postaci FIG_H (autor 19.11: małe 64×96 ×1 były za małe przy
# ofiarach); stopy (środek dołu płótna) = środek dolnej krawędzi kontrolki. Bez taśm Animatora – ruch w kodzie:
# - idle: oddech `scale.y` 1 → 1 + helper_breath_y → 1 w helper_breath_s, pivot przy stopach;
# - walk (`helper_fetching.fetch_s`): do pierścienia i z powrotem skokami co `ui.walk_step_s` + bujanie
#   helper_bob_px; w górę ekranu `_back`, w dół/bok `_small`; `flip_h` przy zmianie kierunku w poziomie;
# - spare (Spowiednik, Pokuta): błysk `grace` 0 → helper_spare_flash → 0 w helper_spare_s;
# - execute (Kat, Wyrok): pchnięcie helper_execute_px w stronę Maszyny (w prawo) i z powrotem w helper_execute_s +
#   błysk `alarm` (krew ograniczona: `bone-shade`) do helper_execute_flash;
# - start akcji po `machine_cycle_started` z opóźnieniem `max(0, work_s − hit_time)` (uderzenie = szczyt efektu,
#   połowa czasu); Próba: na `machine_cycle_finished` Kat przy `died`, Spowiednik przy `spared` – od szczytu;
# - krew ograniczona → Kat `_reduced` (UiAssets.blood_variant); „Ogranicz ruch” → bez oddechu, drogi i akcji.
class_name HelperView
extends Control

signal pressed(helper_id: int)

const SCALE := 2  # siatka pozycji węzła w FloorView (UiBits.snap); sprite rysowany ×1
const SIZE := Vector2(64, 96)
## Wysokość postaci na ekranie (px) per klasa – autor 19–20.11: Kat 104, Spowiednik 95 (115/105 − 10%) (ofiary ok. 100 –
## Damned.FIG_ZOOM).
const FIG_H := {&"executioner": 104.0, &"confessor": 95.0}
const FIG_H_DEFAULT := 104.0
const PLAQUE_GAP := 6
const FLASH := preload("res://shaders/sprite_flash.gdshader")
## Akcja klasy przy Maszynie i wynik Próby, na którym ją gra.
const ACTION := {&"executioner": &"execute", &"confessor": &"spare"}
const TRIAL_OUTCOME := {&"executioner": "died", &"confessor": "spared"}

var helper: Dictionary = {}
var helper_id := -1

var _sprite: TextureRect
var _mat: ShaderMaterial
var _plaque: PanelContainer
var _cls := &""
var _plaque_key := ""
var _pose := &"small"
var _flip := false
var _walk_off := Vector2.ZERO
var _bob := 0.0
var _nudge := 0.0
var _breath_t := 0.0
var _walk: Dictionary = {}  # {to: Vector2 (przesunięcie stóp), t, total}
var _action: Tween
var _machine := -1


func _ready() -> void:
	TutorialHint.tag(self, "helper_card")
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite = TextureRect.new()
	_sprite.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_mat = ShaderMaterial.new()
	_mat.shader = FLASH
	_sprite.material = _mat
	RoomBits.clickable(_sprite, func() -> void: pressed.emit(helper_id))
	add_child(_sprite)
	_plaque = UiBits.panel(&"PanelPull")
	_plaque.visible = false
	_plaque.resized.connect(_layout)
	add_child(_plaque)
	EventBus.machine_cycle_started.connect(_on_cycle_started)
	EventBus.machine_cycle_finished.connect(_on_cycle_finished)
	EventBus.settings_changed.connect(func(p: Dictionary) -> void:
		if Settings.reduce_motion:
			_end_walk()
			_stop_action()
		elif str(p.get("key", "")) == "blood_mode":
			_apply())
	if not helper.is_empty():
		sync(helper)


func sync(h: Dictionary) -> void:
	helper = h
	helper_id = int(h.get("id", -1))
	if not is_node_ready():
		return
	_machine = int(h.get("machine", -1))
	var cls := SurvivorBits.helper_class(h)
	if cls != _cls:
		_cls = cls
		_apply()
	_sprite.tooltip_text = SurvivorBits.class_name_text(cls)
	var unpaid := bool(h.get("unpaid", false)) or str(h.get("reason", "")) == "unpaid"
	var waiting := str(h.get("state", "")) == "waiting"
	var key := "unpaid" if unpaid else ("waiting" if waiting else "")
	key += "|" + TranslationServer.get_locale()
	if key == _plaque_key:
		return
	_plaque_key = key
	UiBits.clear(_plaque)
	_plaque.visible = unpaid or waiting
	if unpaid:
		_plaque.theme_type_variation = &"PanelPenalty"
		var row := UiBits.hbox(4)
		row.add_child(UiBits.currency_icon("blood", true))
		row.add_child(UiBits.label(tr("UI_UNPAID"), &"LabelLabel", Pal.BONE))
		_plaque.add_child(row)
	elif waiting:
		_plaque.theme_type_variation = &"PanelPull"
		_plaque.add_child(UiBits.label(tr("UI_WAITING"), &"LabelDark"))
	_plaque.reset_size()
	_layout()


## Id grafiki bieżącej pozy (`small` / `back`, pliki HD) z wariantem krwi.
func sprite_id(pose: StringName = &"") -> StringName:
	var cls := _cls if _cls != &"" else &"executioner"
	return UiAssets.blood_variant(StringName("helper_%s_%s_hd" % [cls, pose if pose != &"" else _pose]))


## Tekstura pozy przeskalowana do FIG_H, stopy (środek dołu płótna) w środku dolnej krawędzi kontrolki + droga +
## bujanie + pchnięcie.
func _apply() -> void:
	if _sprite == null:
		return
	var id := sprite_id()
	var tex := UiAssets.texture(id, Vector2i(SIZE))
	var ts := Vector2(tex.get_size())
	_sprite.texture = tex
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_sprite.size = (ts * fig_h() / maxf(1.0, ts.y)).round()
	_sprite.pivot_offset = Vector2(_sprite.size.x * 0.5, _sprite.size.y)
	_sprite.flip_h = _flip
	UiAssets.apply_filter(_sprite, id)
	_place()
	_layout()


func _place() -> void:
	var feet := Vector2(SIZE.x * 0.5, SIZE.y) + _walk_off + Vector2(roundf(_nudge), -roundf(_bob))
	_sprite.position = feet - _sprite.pivot_offset


func _ui(key: StringName, fallback: float) -> float:
	return float(DB.balance.get_value("ui.%s" % key, fallback))


## Akcja przy Maszynie (`execute` / `spare`) – raz; `from_hit` – start od szczytu (wynik Próby znany dopiero przy
## końcu cyklu).
func play_action(anim: StringName, from_hit := false) -> void:
	if Settings.reduce_motion or not _walk.is_empty():
		return
	_stop_action()
	_flip = false
	_pose = &"small"
	_apply()
	var t := action_time(anim)
	if t <= 0.0:
		return
	var half := t * 0.5
	var peak := 0.0
	var col := Pal.GRACE
	if anim == &"execute":
		peak = _ui(&"helper_execute_flash", 0.35)
		col = Pal.BONE_SHADE if Settings.blood_mode == &"reduced" else Pal.ALARM
	else:
		peak = _ui(&"helper_spare_flash", 0.4)
	_mat.set_shader_parameter(&"flash_color", col)
	_action = create_tween().set_parallel(true)
	_action.tween_method(_set_flash, 0.0, peak, half)
	_action.tween_method(_set_flash, peak, 0.0, half).set_delay(half)
	if anim == &"execute":
		var px := _ui(&"helper_execute_px", 4.0)
		_action.tween_method(_set_nudge, 0.0, px, half)
		_action.tween_method(_set_nudge, px, 0.0, half).set_delay(half)
	_action.chain().tween_callback(_reset_action)
	if from_hit:
		_action.custom_step(half)


## Czy trwa akcja (`execute` / `spare`).
func is_acting() -> bool:
	return _action != null and _action.is_valid() and _action.is_running()


## Długość efektu akcji (s) z `ui.helper_*_s`.
func action_time(anim: StringName) -> float:
	if anim == &"execute":
		return maxf(0.0, _ui(&"helper_execute_s", 0.2))
	if anim == &"spare":
		return maxf(0.0, _ui(&"helper_spare_s", 0.4))
	return 0.0


## Czas od startu akcji do uderzenia (szczyt efektu = połowa) – akcja startuje tyle przed końcem pracy Maszyny.
func hit_time(anim: StringName) -> float:
	return action_time(anim) * 0.5


func _set_flash(v: float) -> void:
	_mat.set_shader_parameter(&"amount", v)


func _set_nudge(v: float) -> void:
	_nudge = v
	_place()


func _stop_action() -> void:
	if _action != null and _action.is_valid():
		_action.kill()
	_reset_action()


func _reset_action() -> void:
	_action = null
	_set_flash(0.0)
	_nudge = 0.0
	_place()


func _on_cycle_started(p: Dictionary) -> void:
	if _machine < 0 or int(p.get("machine", -2)) != _machine or Settings.reduce_motion:
		return
	var fam := str(p.get("family", ""))
	if fam == "trial" or not fam in (helper.get("families", []) as Array):
		return  # Próba – akcja dopiero przy wyniku (rodziny klasy z `helper.families`)
	var anim: StringName = ACTION.get(_cls, &"")
	var delay := maxf(0.0, float(p.get("work_s", 0.0)) - hit_time(anim))
	if delay <= 0.0:
		play_action(anim)
		return
	get_tree().create_timer(delay).timeout.connect(play_action.bind(anim))


func _on_cycle_finished(p: Dictionary) -> void:
	if _machine < 0 or int(p.get("machine", -2)) != _machine or Settings.reduce_motion:
		return
	if str(p.get("family", "")) != "trial":
		return
	var want: String = TRIAL_OUTCOME.get(_cls, "")
	for o: Variant in p.get("outcomes", []):
		if o is Dictionary and str((o as Dictionary).get("outcome", "")) == want:
			play_action(ACTION.get(_cls, &""), true)
			return


## Droga po ofiarę (`helper_fetching`): `to` – przesunięcie stóp do pierścienia (px rodzica), `total` = `fetch_s`
## (tam i z powrotem). „Ogranicz ruch” – bez drogi (pomocnik stoi; plakietka/stan mówią, co robi).
func walk(to: Vector2, total: float) -> void:
	if Settings.reduce_motion or total <= 0.0:
		return
	_stop_action()
	_walk = {"to": to, "t": 0.0, "total": total}
	_set_walk_pose(to, false)


## Poza i lustro w drodze: w górę ekranu tył (`back`), w dół i w bok przód (`small`); powrót – odwrotnie.
func _set_walk_pose(to: Vector2, back: bool) -> void:
	var dir := -to if back else to
	var pose := &"back" if dir.y < 0.0 else &"small"
	var flip := dir.x < 0.0
	if pose != _pose or flip != _flip:
		_pose = pose
		_flip = flip
		_apply()


func _end_walk() -> void:
	if _walk.is_empty():
		return
	_walk = {}
	_walk_off = Vector2.ZERO
	_bob = 0.0
	_flip = false
	_pose = &"small"
	_apply()


func _process(delta: float) -> void:
	if _sprite == null:
		return
	if _walk.is_empty():
		_breathe(delta)
		return
	_sprite.scale = Vector2.ONE
	var t := float(_walk["t"]) + delta
	_walk["t"] = t
	var total := float(_walk["total"])
	if t >= total:
		_end_walk()
		return
	var half := total * 0.5
	var step_s := maxf(0.01, _ui(&"walk_step_s", 0.25))
	var steps := maxi(1, floori(half / step_s))
	var back := t > half
	var k := mini(steps, floori((t - half if back else t) / step_s))
	var f := float(k) / steps
	var to: Vector2 = _walk["to"]
	_walk_off = UiBits.snap(to * (1.0 - f) if back else to * f, SCALE)
	_bob = _ui(&"helper_bob_px", 1.0) if floori(t / step_s) % 2 == 1 else 0.0
	_set_walk_pose(to, back)
	_place()


## Oddech w spoczynku: scale.y 1 → 1 + helper_breath_y → 1 (kosinus) w helper_breath_s; pivot przy stopach.
func _breathe(delta: float) -> void:
	if Settings.reduce_motion:
		_breath_t = 0.0
		_sprite.scale = Vector2.ONE
		return
	_breath_t += delta
	var period := maxf(0.1, _ui(&"helper_breath_s", 1.6))
	var amp := _ui(&"helper_breath_y", 0.02)
	_sprite.scale = Vector2(1.0, 1.0 + amp * 0.5 * (1.0 - cos(TAU * _breath_t / period)))


## Punkt stóp (środek dolnej krawędzi) w układzie rodzica.
func feet() -> Vector2:
	return position + Vector2(SIZE.x * 0.5, SIZE.y)


## Wysokość postaci tej klasy na ekranie (px).
func fig_h() -> float:
	return float(FIG_H.get(_cls, FIG_H_DEFAULT))


func _layout() -> void:
	if _plaque == null:
		return
	_plaque.position = Vector2(roundf((SIZE.x - _plaque.size.x) * 0.5), SIZE.y - fig_h()
		- PLAQUE_GAP - _plaque.size.y)
