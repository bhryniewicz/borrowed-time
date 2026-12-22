# Wybór Kajdan = ROZPORZĄDZENIA (autor 23.12.2026): nadzór wykrył nieprawidłowości i nakłada na firmę represje.
# Bez demona i dymka – druki UNDEVIL INC. (DecreeForm) jak przy wyborze losu Ocalonego (SurvivorForms): tyle, ile kart
# w `run.years_state.offer.cards`. U góry wpis z tytułem, uzasadnieniem i linią stanu (oko i etap Niepokoju, fala).
# Nakładkę otwiera i zamyka Piwnica (screen_opened / screen_closed `shackle_pick`), piasek stoi (pauza `shackles`
# z systemu). Wybór = klik w druk, klawisz numeru albo strzałki + zatwierdzenie (klawiatura / pad). Decyzja
# `pick_shackle {shackle}` idzie dopiero po pieczątce i zaniku druków – po niej Piwnica zwalnia ten węzeł, a przy
# kolejnym wyborze z rzędu (`shackle_offer`) druki wracają. UI tylko czyta stan i woła GameAPI.
class_name ShacklePickScreen
extends SurvivorForms

const EYE_BOX := Vector2(32, 32)
const BODY_W := 1370.0
const BODY_PX := 22  # mniejszy, aż każde zdanie zmieści się w wierszu
const BODY_MIN_PX := 19
const HEAD_DROP := 10.0  # bez symbolu nagłówek jest niższy – bliżej druków
const LINE_PX := 20
const SIDE_PAD := 24.0

var _title: Label
var _body: Label
var _eye: TextureRect
var _cursor := -1  # druk wskazany klawiaturą / padem
var _hint: Control  # obszar druków dla podpowiedzi samouczka


## Kontrakt ekranów Piwnicy – ten bierze wszystko ze snapshotu.
func setup(_args: Dictionary) -> void:
	pass


func _ready() -> void:
	super()
	name = "ShacklePickScreen"
	top_level = true  # Piwnica wkłada nakładkę do ramy pola gry, druki liczą się od rogu ekranu
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_head()
	_hint = Control.new()
	_hint.name = "HintArea"
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	TutorialHint.tag(_hint, "shackle_cards")  # samouczek modalny (D250)
	EventBus.shackle_offer.connect(func(_p: Dictionary) -> void: _open())
	_open()


func _build_head() -> void:
	for c in _head.get_children():
		_head.remove_child(c)
		c.queue_free()
	_head.add_theme_constant_override(&"separation", 4)
	_title = head_label("", TITLE_PX, Pal.BONE)
	_body = head_label("", BODY_PX, Pal.BONE_SHADE, false)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size.x = BODY_W
	_body.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for l: Label in [_title, _body]:
		_head.add_child(l)
	var line := UiBits.hbox(10)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	_eye = UiAssets.boxed(&"icon_unrest_1", EYE_BOX)
	line.add_child(_eye)
	_sub = head_label("", LINE_PX, Pal.FLESH)
	line.add_child(_sub)
	_head.add_child(line)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and state in [St.IN, St.OPEN]:
		_open()


## Druki z bieżącej oferty; bez oferty ekran zostaje pusty (zamknie go Piwnica).
func _open() -> void:
	var view := ShackleBits.shackle_state()
	_options = _read_options()
	if _options.is_empty():
		return
	var offer: Dictionary = view["offer"]
	var stage := int(offer.get("stage", 1))
	var key := ShackleBits.stage_key(view, stage)
	UiAssets.fit(_eye, ShackleBits.unrest_icon(stage, key), EYE_BOX)
	_title.text = tr("UI_DECREE_TITLE")
	_fill_body(tr("UI_DECREE_BODY"))
	_cursor = -1
	get_viewport().gui_release_focus()  # strzałki wybierają druk, nie przyciski pod nakładką
	_show_forms()


func _fill_body(s: String) -> void:
	var px := BODY_PX
	while px > BODY_MIN_PX and DocFont.REGULAR.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > BODY_W:
		px -= 1
	DocFont.apply(_body, px)
	_body.text = s


## Linia stanu: etap Niepokoju, fala, a przy kilku wyborach z rzędu – który z ilu.
func _sub_text() -> String:
	var view := ShackleBits.shackle_state()
	var offer: Dictionary = view.get("offer", {})
	var stage := int(offer.get("stage", 1))
	var wave := 0
	for s: Dictionary in view.get("stages", []):
		if int(s.get("stage", 0)) == stage:
			wave = int(s.get("wave", 0))
	var many := int(offer.get("pick_count", 1)) > 1
	return tr("UI_DECREE_SUB_MANY_FMT" if many else "UI_DECREE_SUB_FMT").format({
		"stage": ShackleBits.unrest_name(stage, ShackleBits.stage_key(view, stage)), "n": wave,
		"i": int(offer.get("pick_index", 1)), "count": int(offer.get("pick_count", 1))})


func _read_options() -> Array[Dictionary]:
	var acts := {}
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"pick_shackle":
			acts[str(a["params"].get("shackle", ""))] = a
	var out: Array[Dictionary] = []
	for c: Dictionary in (ShackleBits.shackle_state().get("offer", {}) as Dictionary).get("cards", []):
		var id := str(c.get("id", ""))
		var a: Dictionary = acts.get(id, {})
		var ok := bool(a.get("enabled", false))
		out.append({"key": id, "no": out.size() + 1, "name": ShackleBits.shackle_name(c),
			"desc": ShackleBits.shackle_desc(c), "icon": String(ShackleBits.icon_id(c)), "enabled": ok,
			"why": "" if ok else str(a.get("why_disabled", "unknown")), "why_text": "" if ok else SurvivorBits.why(a)})
	return out


func _new_form(o: Dictionary) -> SurvivorForm:
	return DecreeForm.new(o)


func _show_forms() -> void:
	_clear_forms()
	_picked = ""
	_decided = false
	for i in _options.size():
		var f := _new_form(_options[i])
		f.chosen.connect(_on_chosen)
		f.hit.connect(_on_form_hit.bind(f))
		f.mouse_entered.connect(_point.bind(i, false))
		f.visible = Settings.reduce_motion
		_box.add_child(f)
		_forms.append(f)
	_sub.text = _sub_text()
	state = St.IN
	_t = 0.0
	visible = true
	_animate()


func _process(delta: float) -> void:
	if state != St.HIDDEN:
		_step(delta)


## Decyzja nie w chwili uderzenia: `pick_shackle` zwalnia nakładkę od razu, więc idzie na końcu (`_after_close`).
func _decide() -> void:
	pass


func _after_close() -> void:
	if _picked == "":
		return
	var id := _picked
	_picked = ""
	visible = true  # przyciemnione pole nie mignie między kolejnymi wyborami
	var r := GameAPI.decide({"id": "pick_shackle", "params": {"shackle": id}})
	if not bool(r.get("ok", false)):
		push_warning("ShacklePickScreen: %s odrzucone (%s)" % [id, r])
		_open()


# --- klawiatura / pad ---

## Wskazuje druk `i`; `sound` – z klawiatury (mysz ma własny dźwięk najechania).
func _point(i: int, sound := true) -> void:
	_cursor = i
	for k in _forms.size():
		_forms[k].hovering = k == i
	if sound:
		AudioHub.play("ui_hover")


func _unhandled_input(e: InputEvent) -> void:
	if state != St.OPEN or _forms.is_empty():
		return
	var n := _forms.size()
	if e.is_action_pressed(&"ui_right"):
		_point((_cursor + 1) % n)
	elif e.is_action_pressed(&"ui_left"):
		_point((_cursor - 1 + n) % n if _cursor >= 0 else n - 1)
	elif e.is_action_pressed(&"ui_accept") and _cursor >= 0:
		_forms[_cursor].press()
	else:
		return
	get_viewport().set_input_as_handled()


# --- układ ---

func _animate() -> void:
	super()
	_head.position.y += HEAD_DROP
	if _forms.is_empty():
		return
	var f := field_rect()
	var w := GAP * float(_forms.size() - 1)
	for s in _forms:
		w += s.size.x
	# więcej druków niż mieści pole gry – cały rząd mniejszy
	var k := minf(1.0, (f.size.x - SIDE_PAD * 2.0) / w)
	var at := Vector2(roundf(f.position.x + (f.size.x - w) * 0.5), _forms[0].position.y)
	_box.scale = Vector2.ONE * k
	_box.position = Vector2(roundf(f.get_center().x * (1.0 - k)), roundf(at.y * (1.0 - k)))
	_hint.position = _box.position + at * k
	_hint.size = Vector2(w, _forms[0].size.y) * k
