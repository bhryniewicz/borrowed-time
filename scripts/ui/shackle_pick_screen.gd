# Wybór Kajdan 1 z 3 (L4; demon zakłada je po ustalonych falach). Nakładka na pole gry, czas stoi (pauza `shackles`
# z systemu): po lewej popiersie demona w fazie `run.demon_phase` i dymek z kwestią `say_key`, po prawej nagłówek,
# linia stanu (oko Niepokoju, etap, fala), który wybór i karty `ShackleCard` 240×344 z przyciskiem `TAKE THIS ONE`.
# UI tylko czyta widok i woła GameAPI: `pick_shackle {shackle}`. Wszystkie inne akcje są w tym czasie zablokowane po
# stronie systemu (available_actions), nie UI. Przyciski: enabled / why_disabled z available_actions.
# `live` – widok `run.years_state` (offer, say_key), odświeżany po `shackle_offer` / `shackle_picked` (kolejna trójka
# w tej samej nakładce). W czasie pisania dymku ruch `DemonMotion` angry_talk; reduce_motion – cały tekst, bez ruchu.
class_name ShacklePickScreen
extends Control

# Bez pasków pauzy – Piwnica przygaszona (`void` 82%).
# Współrzędne w ramie pola gry (Piwnica wkłada nakładkę do PlayField 1512×1056).
const CX := 1090  # środek kolumny kart (render v3: karty na prawo od demona)
const HEAD := Rect2(680, 36, 820, 0)
const CARDS_Y := 210
const BUST := Vector2(666, 720)  # popiersie v3 888×960 ×0.75, do dolnej krawędzi pola
const BUST_AT := Vector2(-12, 336)
const SPEECH := Rect2(32, 32, 600, 0)

## Widok ze stanu gry (Piwnica) – false: widok podany przez `set_view` (probe).
var live := false
var view: Dictionary = {}
var _title: Label
var _bust: TextureRect
var _bust_motion := DemonMotion.new()
var _phase := 0
var _type_t := 0.0
var _typing := false
var _sig := ""
var _sub: Label
var _eye: TextureRect
var _cards: HBoxContainer
var _say: Label
var _typing_l: Label
var _speech: PanelContainer


func setup(args: Dictionary) -> void:
	view = args
	live = args.is_empty()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ShackleBits.dither(Rect2(Vector2.ZERO, Vector2(1920, 1080)))
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_bust = UiAssets.boxed(&"demon_veiled_bust_p1", BUST)
	_bust.position = BUST_AT
	add_child(_bust)
	_bust_motion.target = _bust
	add_child(_bust_motion)
	_speech = UiBits.panel(&"PanelSpeech")
	_speech.position = SPEECH.position
	_speech.custom_minimum_size = SPEECH.size
	var sc := UiBits.vbox(8)
	var who := UiBits.hbox(8)
	var w := UiBits.label(tr("HUD_SPEECH_WHO"), &"LabelSpeechWho")
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(w)
	_typing_l = UiBits.label(tr("UI_SPEECH_TYPING"), &"LabelSpeechWho")
	who.add_child(_typing_l)
	sc.add_child(who)
	_say = UiBits.label("", &"LabelSpeech")
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD
	_say.custom_minimum_size = Vector2(SPEECH.size.x - 48, 0)
	sc.add_child(_say)
	_speech.add_child(sc)
	add_child(_speech)
	var col := UiBits.vbox(10)
	col.position = HEAD.position
	col.custom_minimum_size = HEAD.size
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var head := UiBits.label(tr("UI_SHACKLE_PICK_HEAD"), &"LabelPlaque", Pal.BONE)
	head.uppercase = true
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_color_override(&"font_shadow_color", Pal.INK)
	col.add_child(head)
	var line := UiBits.hbox(10)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	_eye = UiAssets.boxed(&"icon_unrest_1", Vector2(32, 32))
	line.add_child(_eye)
	_title = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	_title.uppercase = true
	line.add_child(_title)
	col.add_child(line)
	_sub = UiBits.label("", &"LabelLabel", Pal.FLESH)
	_sub.uppercase = true
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_sub)
	var fl := UiBits.label(tr("UI_SHACKLE_PICK_FLAVOR"), &"LabelBody", Pal.BONE_SHADE)
	fl.autowrap_mode = TextServer.AUTOWRAP_WORD
	fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(fl)
	_cards = UiBits.hbox(40)
	_cards.mouse_filter = Control.MOUSE_FILTER_PASS
	_cards.position = Vector2(CX, CARDS_Y)
	_cards.resized.connect(func() -> void: _cards.position.x = CX - floorf(_cards.size.x * 0.5))
	add_child(_cards)
	TutorialHint.tag(_cards, "shackle_cards")  # samouczek modalny (D250)
	if live:
		for sg: Signal in [EventBus.shackle_offer, EventBus.shackle_picked]:
			sg.connect(func(_p: Dictionary) -> void: _refresh_live())
		_refresh_live()
	else:
		_apply()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


## Popiersie w fazie demona (statyczne); w czasie pisania `DemonMotion` angry_talk (nowy styl 22.11, §9).
func _talk(on: bool) -> void:
	UiAssets.fit(_bust, ShackleBits.demon_art("demon_veiled_bust", _phase), BUST)
	_bust_motion.set_angry(on)
	_bust_motion.talk(on)


func _process(delta: float) -> void:
	if not _typing:
		return
	_type_t += delta
	_typing = ShackleBits.type_step(_say, _type_t)
	if not _typing:
		_talk(false)
		_typing_l.visible = false


## Stan gry → widok (nakładka trwa, dopóki jest oferta; ostatni wybór zamyka ją przez `screen_closed`).
func _refresh_live() -> void:
	var st := ShackleBits.shackle_state()
	if (st.get("offer", {}) as Dictionary).is_empty():
		return
	view = st
	_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply()


## Widok: stage, label_key, stages [{stage, wave}], say_key, offer {cards [..], stage, pick_index, pick_count}. Karta:
## słownik Kajdan + `style` (karta ze stylu gracza).
func set_view(v: Dictionary) -> void:
	view = v
	if is_node_ready():
		_apply()


func _apply() -> void:
	var offer: Dictionary = view.get("offer", {})
	var stage := int(offer.get("stage", view.get("stage", 1)))
	var key := str(offer.get("label_key", ShackleBits.stage_key(view, stage)))
	UiAssets.fit(_eye, ShackleBits.unrest_icon(stage, key), Vector2(32, 32))
	var ph := ShackleBits.demon_phase(view, 1)
	if ph != _phase:
		_phase = ph
		_talk(_typing)
	_title.text = tr("UI_SHACKLE_PICK_TITLE_FMT").format({"stage": ShackleBits.unrest_name(stage, key),
		"n": _wave_of(stage)})
	_sub.text = tr("UI_SHACKLE_PICK_SUB_FMT").format({"i": int(offer.get("pick_index", 1)),
		"count": int(offer.get("pick_count", 1))})
	var say := CardBits.tr_or(str(view.get("say_key", "")), "")
	_speech.visible = say != ""
	if say != _say.text:  # nowa kwestia – pisanie od początku, demon mówi
		_say.text = say
		_type_t = 0.0
		_typing = ShackleBits.type_step(_say, 0.0)
		_talk(_typing)
		_typing_l.visible = _typing
	var sig := JSON.stringify(offer) + TranslationServer.get_locale()
	if sig == _sig:
		return
	_sig = sig
	UiBits.clear(_cards)
	for c: Dictionary in offer.get("cards", []):
		_cards.add_child(_card(c))
	_cards.add_theme_constant_override(&"separation", 40 if offer.get("cards", []).size() >= 3 else 120)


## Fala, po której wypada etap `stage` (z listy etapów widoku).
func _wave_of(stage: int) -> int:
	for st: Dictionary in view.get("stages", []):
		if int(st.get("stage", 0)) == stage:
			return int(st.get("wave", 0))
	return 0


## Karta + przycisk `TAKE THIS ONE` (pick_shackle); enabled i podpis blokady z available_actions (live). Klik w kartę =
## ta sama akcja.
func _card(c: Dictionary) -> Control:
	var col := UiBits.vbox(12)
	var id := str(c.get("id", ""))
	var card := ShackleCard.new(c)
	col.add_child(card)
	var a := _act(id)
	var ok := not live or bool(a.get("enabled", false))
	var b := PlaqueButton.make(tr("UI_TAKE_THIS_ONE"), Vector2(ShackleCard.CARD.x, 64), true)
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not ok
	if not ok:
		b.tooltip_text = tr("WHY_%s" % str(a.get("why_disabled", "unknown")).to_upper())
	b.pressed.connect(_pick.bind(id))
	col.add_child(b)
	if ok:
		RoomBits.clickable(card, _pick.bind(id))
	return col


## Akcja `pick_shackle` karty z available_actions.
func _act(id: String) -> Dictionary:
	if live:
		for a: Dictionary in GameAPI.available_actions():
			if a["id"] == &"pick_shackle" and str(a["params"].get("shackle", "")) == id:
				return a
	return {}


func _pick(id: String) -> void:
	GameAPI.decide({"id": "pick_shackle", "params": {"shackle": id}})
