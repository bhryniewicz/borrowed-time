# HelperView (M6 §5 `helper_view.tscn`; system designu: Postacie – Kat/Spowiednik HD, komponent `HelperStatus`,
# `03-Pomocnicy` „W grze (M6) · ruch przy Maszynie”): pomocnik 32×48 ×2 przy lewej krawędzi płyty swojej Maszyny
# (stopy na linii stóp Maszyny), plakietka nad głową: `WAITING` (`PanelPull`, tekst ciemny – nie ma pasującej
# ofiary) albo `UNPAID` (`PanelPenalty` scab + ⊘ Krwi – Kat bez Krwi na utrzymanie; minus = scab, nie alarm –
# zasada 8). Klik → `pressed(helper_id)` (Piwnica otwiera HelperPopup). Dane: wpis `run.helpers.list[]`. Nic nie
# liczy – czasy animacji z SpriteFrames Animatora, czasy pracy i drogi z payloadów zdarzeń.
# Q-123 (Animator):
# - v3 (G5): kadr taśm 170×256 (Kat Z21: 288×328), sprite statyczny 256×384 – oba skalowane do wysokości postaci
#   FIG_H, stopy w tym samym punkcie (CellarArt.place_figure, filtr liniowy);
# - `execute` (Kat, Wyrok) / `spare` (Spowiednik, Pokuta): start po `machine_cycle_started` z opóźnieniem
#   `max(0, work_s − czas do uderzenia)` – topór/promień spada w klatce wyniku Maszyny; Próba (wynik nieznany): na
#   `machine_cycle_finished` Kat przy `died`, Spowiednik przy `spared` – od `hit_frame`; drugi wynik → `idle`;
# - `walk` (2 kl. 4 fps, pętla) przez `helper_fetching.fetch_s`: do pierścienia i z powrotem skokami co
#   `ui.walk_step_s`, w lewo `flip_h`; potem `idle`;
# - krew ograniczona → `<anim>_reduced`; „Ogranicz ruch” → bez akcji i drogi, pętle na klatce 0 (UiAnim).
class_name HelperView
extends Control

signal pressed(helper_id: int)

const SCALE := 2
const SIZE := Vector2(64, 96)
const SPRITE_PX := Vector2i(32, 48)
const PLAQUE_GAP := 6
## v3 (G5): wysokość postaci na ekranie (px) – sprite statyczny v3 256×384 i taśmy 170×256 mają różną skalę
## rysunku, więc obie skalujemy do tej samej wysokości postaci (obrys alfa klatki 0 `idle`), stopy w środku dołu
## kontrolki. Zastępuje stałe kadry pixel artu (FRAME_AT 53×74 / 26×64 i rozmiar = kadr × 2 – w v3 3× za duzi).
## Z21 (recenzja 13.11): wysokość per klasa – Kat 104 (ok. 20% wyższy od ofiar, Ciężki 87 px), Spowiednik 92.
const FIG_H_BY_CLASS := {&"executioner": 104.0, &"confessor": 92.0}
const FIG_H := 104.0  # zapas dla nieznanej klasy
## Akcja klasy przy Maszynie i wynik Próby, na którym ją gra.
const ACTION := {&"executioner": &"execute", &"confessor": &"spare"}
const TRIAL_OUTCOME := {&"executioner": "died", &"confessor": "spared"}

var helper: Dictionary = {}
var helper_id := -1

var _sprite: TextureRect
var _anim := UiAnim.new()
var _plaque: PanelContainer
var _cls := &""
var _plaque_key := ""
var _one_shot := false
var _framed := false  # TextureRect w kadrze taśmy (true) albo sprite statyczny 32×48
var _flip := false
var _walk_off := Vector2.ZERO
var _walk: Dictionary = {}  # {to: Vector2 (przesunięcie stóp), t, total}
var _machine := -1


func _ready() -> void:
	TutorialHint.tag(self, "helper_card")
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite = TextureRect.new()
	_sprite.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	RoomBits.clickable(_sprite, func() -> void: pressed.emit(helper_id))
	add_child(_sprite)
	_anim.target = _sprite
	_anim.finished.connect(func() -> void:
		if _one_shot:
			_one_shot = false
			_idle())
	add_child(_anim)
	_plaque = UiBits.panel(&"PanelPull")
	_plaque.visible = false
	_plaque.resized.connect(_layout)
	add_child(_plaque)
	EventBus.machine_cycle_started.connect(_on_cycle_started)
	EventBus.machine_cycle_finished.connect(_on_cycle_finished)
	EventBus.settings_changed.connect(func(p: Dictionary) -> void:
		if Settings.reduce_motion:
			_end_walk()
			_idle()
		elif str(p.get("key", "")) == "blood_mode" and not _one_shot:
			_idle())  # Z21: pętla idle/walk w wariancie krwi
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
		_idle()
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


func _base() -> StringName:
	return SurvivorBits.SPRITE.get(_cls, &"helper_executioner")


func _idle() -> void:
	_one_shot = false
	# Z21: Kat z zakrwawionym ostrzem – `idle`/`walk` też mają `_reduced` (blood_variant: brak wpisu → bazowy).
	if _walk.is_empty() and _anim.play(UiAssets.blood_variant(StringName("%s_idle" % _base()))):
		_frame_mode(true)
	elif not _walk.is_empty() and _anim.play(UiAssets.blood_variant(StringName("%s_walk" % _base()))):
		_frame_mode(true)
	else:
		_anim.stop()
		_sprite.texture = UiAssets.texture(_base())
		_frame_mode(false)


## Ustawia rozmiar i pozycję TextureRect tak, żeby stopy postaci stały w środku dolnej krawędzi kontrolki (+ droga)
## i postać miała FIG_H px: klatki taśmy – obrys klatki 0 `idle` (wspólny dla wszystkich animacji klasy, bez
## skakania między idle/execute/walk), sprite statyczny – własny obrys. `flip_h` – lustro względem stóp.
func _frame_mode(framed: bool) -> void:
	_framed = framed
	var feet := Vector2(SIZE.x * 0.5, SIZE.y) + _walk_off
	var idle_id := StringName("%s_idle" % _base())
	var ref: Texture2D = CellarArt.frame0(idle_id) if framed else UiAssets.texture(_base())
	if ref == null:
		ref = UiAssets.texture(_base())
	var key := String(idle_id) if framed else String(_base())
	CellarArt.place_figure(_sprite, ref, key, fig_h(), _flip)
	_sprite.position += feet


## Akcja przy Maszynie (`execute` / `spare`) – raz, potem `idle`; krew ograniczona → `<anim>_reduced`.
## `from_hit` – start od klatki uderzenia (wynik Próby znany dopiero przy końcu cyklu).
func play_action(anim: StringName, from_hit := false) -> void:
	if Settings.reduce_motion or not _walk.is_empty():
		return
	var id := UiAssets.blood_variant(StringName("%s_%s" % [_base(), anim]))
	_flip = false
	_one_shot = _anim.play(id)
	if _one_shot:
		_frame_mode(true)
		if from_hit:
			_anim.show_frame(_anim.hit_frame())


## Czas od klatki 0 do klatki uderzenia taśmy (s) – z SpriteFrames (duration klatek / fps).
func hit_time(anim: StringName) -> float:
	var id := StringName("%s_%s" % [_base(), anim])
	var sf := UiAssets.sprite_frames(id)
	var name := UiAssets.anim_name(id)
	if sf == null or not sf.has_animation(name):
		return 0.0
	var meta: Variant = sf.get_meta(&"hit_frame", {})
	var hit := sf.get_frame_count(name) - 1
	if meta is Dictionary and (meta as Dictionary).has(String(name)):
		hit = int((meta as Dictionary)[String(name)])
	var fps := sf.get_animation_speed(name)
	var t := 0.0
	for i in hit:
		t += sf.get_frame_duration(name, i)
	return t / fps if fps > 0.0 else 0.0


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
	_walk = {"to": to, "t": 0.0, "total": total}
	_flip = to.x < 0.0
	_idle()


func _end_walk() -> void:
	if _walk.is_empty():
		return
	_walk = {}
	_walk_off = Vector2.ZERO
	_flip = false
	_idle()


func _process(delta: float) -> void:
	if _walk.is_empty():
		return
	var t := float(_walk["t"]) + delta
	_walk["t"] = t
	var total := float(_walk["total"])
	if t >= total:
		_end_walk()
		return
	var half := total * 0.5
	var step_s := maxf(0.01, float(DB.balance.get_value("ui.walk_step_s", 0.25)))
	var steps := maxi(1, floori(half / step_s))
	var back := t > half
	var k := mini(steps, floori((t - half if back else t) / step_s))
	var f := float(k) / steps
	var to: Vector2 = _walk["to"]
	_walk_off = UiBits.snap(to * (1.0 - f) if back else to * f, SCALE)
	var flip := (to.x > 0.0) if back else (to.x < 0.0)
	if flip != _flip:
		_flip = flip
	_frame_mode(_framed)


## Punkt stóp (środek dolnej krawędzi) w układzie rodzica.
func feet() -> Vector2:
	return position + Vector2(SIZE.x * 0.5, SIZE.y)


## Wysokość postaci tej klasy na ekranie (px).
func fig_h() -> float:
	return float(FIG_H_BY_CLASS.get(_cls, FIG_H))


func _layout() -> void:
	if _plaque == null:
		return
	_plaque.position = Vector2(roundf((SIZE.x - _plaque.size.x) * 0.5), SIZE.y - fig_h() - PLAQUE_GAP
		- _plaque.size.y)
