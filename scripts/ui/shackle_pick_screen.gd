# Wybór Kajdan = ROZPORZĄDZENIA (autor 23.12.2026): nadzór wykrył nieprawidłowości i nakłada na firmę represje.
# Bez demona i dymka – druki UNDEVIL INC. (DecreeForm) jak przy wyborze losu Ocalonego (SurvivorForms): tyle, ile kart
# w `run.years_state.offer.cards`. U góry sam tytuł i uzasadnienie (autor 24.12.2026: bez linii
# nadzoru, fali i „do śmierci”).
# Nakładkę otwiera i zamyka Piwnica (screen_opened / screen_closed `shackle_pick`), piasek stoi (pauza `shackles`
# z systemu). Wybór i sam stempel jako jedyna animacja – jak w SurvivorForms. Decyzja
# `pick_shackle {shackle}` idzie dopiero po pieczątce i zaniku druków – po niej Piwnica zwalnia ten węzeł, a przy
# kolejnym wyborze z rzędu (`shackle_offer`) druki wracają. UI tylko czyta stan i woła GameAPI.
class_name ShacklePickScreen
extends SurvivorForms

const BODY_W := 1370.0
const BODY_PX := 22  # mniejszy, aż każde zdanie zmieści się w wierszu
const BODY_MIN_PX := 19
const DECREE_HEAD_Y := 36.0
const DECREE_TOP := 212.0  # tytuł i dwa wiersze uzasadnienia – druki niżej niż u Ocalonego
const SIDE_PAD := 24.0

var _title: Label
var _body: Label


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
	_sub = head_label("", SUB_PX, Pal.BONE_SHADE)  # klasa bazowa wpisuje tu podpis – ten ekran go nie ma
	_sub.visible = false
	_head.add_child(_sub)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and state in [St.IN, St.OPEN]:
		_open()


## Druki z bieżącej oferty; bez oferty ekran zostaje pusty (zamknie go Piwnica).
func _open() -> void:
	_options = _read_options()
	if _options.is_empty():
		return
	_title.text = tr("UI_DECREE_TITLE")
	_fill_body(tr("UI_DECREE_BODY"))
	_show_forms()


func _fill_body(s: String) -> void:
	var px := BODY_PX
	while px > BODY_MIN_PX and DocFont.REGULAR.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > BODY_W:
		px -= 1
	DocFont.apply(_body, px)
	_body.text = s


func _sub_text() -> String:
	return ""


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


# --- układ ---

func _head_y() -> float:
	return DECREE_HEAD_Y


func _forms_top() -> float:
	return DECREE_TOP


func _animate() -> void:
	super()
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
