# Scena Demona – wersja MVP (M9, L1, kamień §8: „okno dialogowe demona, dymek większy na środku”; 03_ekrany §18;
# spec docs/grafika/ekrany/demon_scene.md). Pierwsze dojście do Progu: pole gry przygaszone ditherem `void` 50%
# (prawy panel HUD zostaje widoczny – licznik Lat spada na oczach gracza), u góry plakietka
# `100 YEARS · THE DEMON CALLS`, demon ×4 (`demon_counter_centre`, 296×320) na środku pola, pod nim duży dymek
# (Pixelify 22 na `bone`) z kwestią kroku i `1 / 3 · CLICK · NEXT`.
#   krok 2: plakietka `YEARS 100 > 90` (`scab`) – „kometa” `years_sand_to_demon` (Animator, 8 kl. 12 fps, ×4)
#           przesuwana skokami od licznika Lat w HUD do paszczy demona (klatka i = lerp(start, paszcza, i/7),
#           zaokrąglona do 4 px, bez tweena); na klatce `hit` (7) plakietka pokazuje `100 > 90`;
#   krok 3: karta Ostatnich Kajdan (ShackleCard, ramka ikony `alarm`, `CANNOT BE BROKEN`) obok demona i przycisk
#           `THE GAME GOES ON`.
# Dymek pisze się (+1 znak co 30 ms), demon mówi (`demon_counter_talk`, 2 kl.) tylko w czasie pisania; klik w
# pisany dymek – cały tekst. Klik w dymek / przycisk → `GameAPI.decide(continue_scene)` – krok liczy system
# (`demon_scene_step`), UI pokazuje widok `run.years_state.scene`. Czas stoi (pauza `demon_scene` z systemu).
# reduce_motion: bez komety (SandFx ukryty), bez pisania i ruchu ust – od razu stan końcowy kroku.
class_name DemonSceneScreen
extends Control

const FIELD := Rect2(12, 12, 1512, 1056)  # pole gry Piwnicy (PlayField) – prawy panel HUD zostaje odsłonięty
const CX := 768  # środek pola gry
const DEMON_SCALE := 4
const DEMON_TOP := 132
const DEMON_FRAME := Vector2i(74, 81)  # kadr taśmy `demon_counter` (talk)
const BUBBLE_W := 920
const PLAQUE := Rect2(462, 16, 620, 76)  # na miejscu tablicy stanu Piwnicy (cellar.md) – zakrywa ją w całości
const MOUTH := Vector2(764, 324)  # paszcza demona ×4 (Q-172)
const COMET_SCALE := 4
const COMET_SNAP := 4.0  # pozycja komety skokami po 4 px
const COMET_FALLBACK := Vector2(1600, 240)  # brak YearsBar (probe bez HUD) – okolice licznika Lat

## Widok ze stanu gry (Piwnica) – false: widok podany przez `set_view` (probe).
var live := false
var view: Dictionary = {}
var _plaque: Label
var _demon: TextureRect
var _demon_anim := UiAnim.new()
var _bubble: PanelContainer
var _line: Label
var _step: Label
var _years_box: PanelContainer
var _years: Label
var _final: Control
var _go: Button
var _fx: Control
var _comet: TextureRect
var _comet_anim := UiAnim.new()
var _comet_from := Vector2.ZERO
var _shown_step := 0
var _hit := true  # krok 2: czy kometa już doleciała (plakietka `100 > 90`)
var _type_t := 0.0
var _typing := false


func setup(args: Dictionary) -> void:
	view = args
	live = args.is_empty()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ShackleBits.dither(FIELD))
	var pl := UiBits.panel(&"PanelPlaque")
	pl.position = PLAQUE.position
	pl.custom_minimum_size = PLAQUE.size
	_plaque = UiBits.label("", &"LabelPlaque", Pal.BONE)
	_plaque.uppercase = true
	_plaque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.add_child(_plaque)
	add_child(pl)
	_demon = UiBits.icon(&"demon_counter_centre", DEMON_SCALE)
	_demon.position = Vector2(CX - floorf(_demon.size.x * 0.5), DEMON_TOP)
	add_child(_demon)
	_demon_anim.target = _demon
	add_child(_demon_anim)
	_bubble = UiBits.panel(&"PanelSpeech")
	_bubble.custom_minimum_size = Vector2(BUBBLE_W, 0)
	_bubble.position = Vector2(CX - BUBBLE_W / 2, 484)
	var bcol := UiBits.vbox(12)
	var who := UiBits.hbox(8)
	who.alignment = BoxContainer.ALIGNMENT_BEGIN
	var w := UiBits.label(tr("HUD_SPEECH_WHO"), &"LabelSpeechWho")
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(w)
	_step = UiBits.label("", &"LabelSpeechWho")
	who.add_child(_step)
	bcol.add_child(who)
	_line = UiBits.label("", &"LabelSpeech")
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD
	_line.custom_minimum_size = Vector2(BUBBLE_W - 48, 84)
	bcol.add_child(_line)
	_bubble.add_child(bcol)
	RoomBits.clickable(_bubble, _on_bubble)
	add_child(_bubble)
	_years_box = SchemBits.box(Pal.SCAB, 4, Vector4(24, 12, 24, 12), Pal.INK)
	_years = UiBits.label("", &"LabelPlaque", Pal.BONE)
	_years_box.add_child(_years)
	add_child(_years_box)
	_years_box.resized.connect(_place_years)
	_final = Control.new()
	_final.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_final)
	_go = Button.new()
	_go.theme_type_variation = &"ButtonPrimary"
	_go.focus_mode = Control.FOCUS_NONE
	_go.custom_minimum_size = Vector2(420, 64)
	_go.pressed.connect(_next)
	_go.position = Vector2(CX - 210, 780)
	add_child(_go)
	# „kometa” piasku `years_sand_to_demon` (Animator) – od licznika Lat w HUD do demona
	_fx = Control.new()
	_fx.name = "SandFx"
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)
	_comet = TextureRect.new()
	_comet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_comet.stretch_mode = TextureRect.STRETCH_SCALE
	_comet.size = Vector2(UiAssets.frame_size(&"years_sand_to_demon", Vector2i(32, 16))) * COMET_SCALE
	_fx.add_child(_comet)
	_comet_anim.target = _comet
	_comet_anim.finished.connect(_on_comet_done)
	add_child(_comet_anim)
	_fx.visible = false
	if live:
		EventBus.demon_scene_step.connect(func(_p: Dictionary) -> void: _refresh_live())
		_refresh_live()
	else:
		_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_shown_step = 0
		_apply()


func _process(delta: float) -> void:
	if _typing:
		_type_t += delta
		_typing = ShackleBits.type_step(_line, _type_t)
		if not _typing:
			_talk(false)
	if _fx.visible:
		var i := _comet_anim.frame()
		var n := maxi(1, _comet_anim.frame_count() - 1)
		var p := _comet_from.lerp(MOUTH, float(i) / float(n)) - _comet.size * 0.5
		_comet.position = (p / COMET_SNAP).round() * COMET_SNAP
		if not _hit and i >= _comet_anim.hit_frame():
			_hit = true
			_apply_years()


## Stan gry → widok (`run.years_state.scene`; Ostatnie Kajdany pełnym słownikiem z `final_shackles`).
func _refresh_live() -> void:
	var st := ShackleBits.years_state()
	var sc: Dictionary = st.get("scene", {})
	if sc.is_empty():
		return
	var v := sc.duplicate()
	v["threshold"] = st.get("threshold", 0)
	var finals: Array = []
	for id: Variant in sc.get("finals", []):
		finals.append(ShackleBits.find(st, str(id)))
	v["finals"] = finals
	view = v
	_apply()


## Widok: step (1..steps), steps, threshold, line_key, line_args, years_from, years_to, finals [Kajdany] (Krąg VII –
## dwie karty) albo `final` (probe).
func set_view(v: Dictionary) -> void:
	view = v
	if is_node_ready():
		_apply()


func _apply() -> void:
	var step := int(view.get("step", 1))
	var steps := int(view.get("steps", 3))
	var fresh := step != _shown_step
	_shown_step = step
	_plaque.text = tr("UI_SCENE_TITLE_FMT").format({"n": TextFmt.fmt(view.get("threshold", 0), "num")})
	_step.text = tr("UI_SCENE_STEP_FMT").format({"i": step, "count": steps})
	_line.text = CardBits.tr_or(str(view.get("line_key", "")), "", ShackleBits.fmt_args(view.get("line_args", {})))
	if fresh:
		_type_t = 0.0
		_typing = ShackleBits.type_step(_line, 0.0)
		_talk(_typing)
		if step == 2:
			_start_comet()
	_years_box.visible = step >= 2
	_apply_years()
	UiBits.clear(_final)
	var finals: Array = view.get("finals", [view["final"]] if view.has("final") else [])
	if step >= steps:
		for i in finals.size():
			var card := ShackleCard.new(finals[i] as Dictionary)
			card.position = Vector2(CX + 200 + i * 264, DEMON_TOP)
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_final.add_child(card)
	_go.visible = step >= steps
	_go.text = tr("UI_SCENE_CONTINUE")
	_place_years()


## `YEARS 100` przed uderzeniem komety, `YEARS 100 > 90` po klatce `hit`.
func _apply_years() -> void:
	var from := TextFmt.fmt(floorf(float(view.get("years_from", 0))), "int")
	if not _hit:
		_years.text = tr("UI_YEARS_FMT").format({"n": from})
		return
	_years.text = tr("UI_SCENE_YEARS_FMT").format({"from": from,
		"to": TextFmt.fmt(floorf(float(view.get("years_to", 0))), "int")})


## Kometa od licznika Lat (YearsBar w HUD, grupa `years_bar`) do paszczy; reduce_motion / brak taśmy – bez niej.
func _start_comet() -> void:
	if Settings.reduce_motion or not _comet_anim.play(&"years_sand_to_demon"):
		_fx.visible = false
		_hit = true
		return
	var bar := get_tree().get_first_node_in_group(&"years_bar") as Control
	_comet_from = bar.get_global_rect().get_center() if bar != null else COMET_FALLBACK
	_hit = false
	_fx.visible = true


func _on_comet_done() -> void:
	_fx.visible = false
	_hit = true
	_apply_years()


## Usta demona: `demon_counter_talk` (74×81 ×4) w czasie pisania, potem statyczny `demon_counter_centre`.
func _talk(on: bool) -> void:
	if on and UiAssets.show_art(_demon, _demon_anim, &"demon_counter_talk", DEMON_SCALE, DEMON_FRAME):
		return
	_demon_anim.stop()
	UiAssets.set_sprite(_demon, &"demon_counter_centre", DEMON_SCALE)


func _place_years() -> void:
	var last := int(view.get("step", 1)) >= int(view.get("steps", 3))
	_years_box.position = Vector2(CX - floorf(_years_box.size.x * 0.5), 664 if last else 700)


## Klik w dymek: pisze się – cały tekst; inaczej następny krok (ostatni krok – tylko przycisk).
func _on_bubble() -> void:
	if _typing:
		_typing = false
		_line.visible_characters = -1
		_talk(false)
		return
	if int(view.get("step", 1)) < int(view.get("steps", 3)):
		_next()


func _next() -> void:
	GameAPI.decide({"id": "continue_scene"})
