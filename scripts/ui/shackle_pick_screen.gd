# Wybór Kajdan 1 z 3 (M9, L4, D24; 03_ekrany §18; spec docs/grafika/ekrany/shackles.md). Nakładka na pole gry
# jak oferta schematu (paski pauzy, czas stoi – pauza `shackles` z systemu): okno `PanelOffer` 1080 px w polu gry,
# nagłówek: oko Niepokoju ×4 + `THE DEMON IS WATCHFUL · 25 / 100 YEARS` (hd-title) i `PICK ONE SHACKLE · 1 OF 2 ·
# UNTIL DEATH`; 3 karty `ShackleCard` 240×344 (Krąg V: 2) z przyciskiem `TAKE THIS ONE` pod każdą; dół – demon
# (portret ×3 w ramce `scab`) i kwestia `SHACKLE_SAY_<etap>` (Projektant). Wariant Pieczęci (D24, próg z 2
# Kajdanami i aktywna Pieczęć): podtytuł `YOUR SEAL HOLDS ONE OF THESE · PICK WHICH`, przyciski `SEAL THIS ONE`
# (drugorzędne) → `seal_pick {shackle}`; po wskazaniu karta z plakietką `SEAL HOLDS`, a drugi wybór normalnie.
# UI tylko czyta widok i woła GameAPI: `pick_shackle {shackle}` / `seal_pick {shackle}` (API.md §2.4). Wszystkie
# inne akcje są w tym czasie zablokowane po stronie systemu (available_actions), nie UI. Przyciski: enabled /
# why_disabled z available_actions (np. `seal_required` – druga trójka etapu z Pieczęcią musi być zapieczętowana).
# Faza B: `live` – widok `run.years_state` (offer, say_key), odświeżany po `shackle_offer` / `shackle_picked` /
# `stage_sealed` (kolejna trójka w tej samej nakładce). Demon: portret zdenerwowany, usta `demon_avatar_angry_talk`
# w czasie pisania dymku (Q-172); reduce_motion – cały tekst, klatka 0.
class_name ShacklePickScreen
extends Control

# E5 (09.11.2026, render v3 `rendered/shackles-1/-2`, D183/D190): bez pasków pauzy i bez `PausedBadge` – Piwnica
# przygaszona (`void` 82%); po lewej popiersie demona w fazie `run.demon_phase` (`demon_veiled_bust_p<n>`, 666×720
# do dolnej krawędzi), usta `demon_counter_angry_talk[_p2|_p3]` w tym samym kadrze w czasie pisania; dymek w lewym
# górnym rogu (`THE DEMON` + `TYPING`); po prawej nagłówek `CHOOSE YOUR SHACKLES`, linia stanu (oko Niepokoju, etap,
# lata, który wybór), zdanie demona i 3 karty z `BREAK · 12 YEARS` i przyciskami (ceny zostają – F9, D190).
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
var _bust_anim := UiAnim.new()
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
	_bust_anim.target = _bust
	add_child(_bust_anim)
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
		for sg: Signal in [EventBus.shackle_offer, EventBus.shackle_picked, EventBus.stage_sealed]:
			sg.connect(func(_p: Dictionary) -> void: _refresh_live())
		_refresh_live()
	else:
		_apply()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


## Popiersie w fazie demona (statyczne) albo usta w czasie pisania – taśma fazy w tym samym kadrze.
func _talk(on: bool) -> void:
	if on and UiAssets.show_in(_bust, _bust_anim, ShackleBits.demon_anim("demon_counter_angry_talk", _phase), BUST):
		return
	_bust_anim.stop()
	UiAssets.fit(_bust, UiAssets.blood_variant(ShackleBits.demon_art("demon_veiled_bust", _phase)), BUST)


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
	var st := ShackleBits.years_state()
	if (st.get("offer", {}) as Dictionary).is_empty():
		return
	view = st
	_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply()


## Widok: years, threshold, stage, break_price, say_key, offer {cards [..], pick_index, pick_count, seal_pick,
## sealed}. Karta: słownik Kajdan + `style` (karta ze stylu gracza).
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
		"n": int(floor(float(view.get("years", 0.0)))), "max": int(view.get("threshold", 0))})
	var seal := bool(offer.get("seal_pick", false))
	_sub.text = tr("UI_SHACKLE_PICK_SEAL_SUB") if seal else tr("UI_SHACKLE_PICK_SUB_FMT").format({
		"i": int(offer.get("pick_index", 1)), "count": int(offer.get("pick_count", 1))})
	_sub.add_theme_color_override(&"font_color", Pal.BONE_SHADE if seal else Pal.FLESH)
	var say := CardBits.tr_or(str(view.get("say_key", "")), "")
	_speech.visible = say != ""
	if say != _say.text:  # nowa kwestia – pisanie od początku, demon mówi
		_say.text = say
		_type_t = 0.0
		_typing = ShackleBits.type_step(_say, 0.0)
		_talk(_typing)
		_typing_l.visible = _typing
	var sig := JSON.stringify(offer) + str(view.get("break_price", 0)) + TranslationServer.get_locale()
	if sig == _sig:
		return
	_sig = sig
	UiBits.clear(_cards)
	var price := int(view.get("break_price", 0))
	var sealed := str(offer.get("sealed", ""))
	for c: Dictionary in offer.get("cards", []):
		_cards.add_child(_card(c, price, seal, sealed))
	_cards.add_theme_constant_override(&"separation", 40 if offer.get("cards", []).size() >= 3 else 120)


## Karta + przyciski: `TAKE THIS ONE` (pick_shackle) i przy Pieczęci `SEAL THIS ONE` (seal_pick); enabled i podpis
## blokady z available_actions (live). Klik w kartę = pierwsza dostępna akcja.
func _card(c: Dictionary, price: int, seal: bool, sealed: String) -> Control:
	var col := UiBits.vbox(12)
	var id := str(c.get("id", ""))
	var card := ShackleCard.new(c, price)
	card.show_foot = false
	col.add_child(card)
	var foot := UiBits.label(card.foot_text(), &"LabelLabel", Pal.FLESH)  # `BREAK · 12 YEARS` pod kartą
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(foot)
	card.set_state.call_deferred(false, sealed != "" and sealed == id)
	var acts := _acts(id)
	var first := ""
	for kind: String in (["pick_shackle", "seal_pick"] if seal else ["pick_shackle"]):
		var a: Dictionary = acts.get(kind, {})
		var b := Button.new()
		b.theme_type_variation = &"ButtonSecondary" if kind == "seal_pick" else &"ButtonPrimary"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(ShackleCard.CARD.x, 64)
		var ok := not live or bool(a.get("enabled", false))
		b.disabled = not ok
		b.text = tr("UI_SEAL_ONE") if kind == "seal_pick" else tr("UI_TAKE_THIS_ONE")
		if not ok:
			b.tooltip_text = tr("WHY_%s" % str(a.get("why_disabled", "unknown")).to_upper())
		b.pressed.connect(_pick.bind(id, kind))
		col.add_child(b)
		if ok and first == "":
			first = kind
	if first != "":
		RoomBits.clickable(card, _pick.bind(id, first))
	return col


## Akcje M9 dla karty z available_actions: {pick_shackle: akcja, seal_pick: akcja}.
func _acts(id: String) -> Dictionary:
	var out := {}
	if not live:
		return out
	for a: Dictionary in GameAPI.available_actions():
		if (a["id"] == &"pick_shackle" or a["id"] == &"seal_pick") and str(a["params"].get("shackle", "")) == id:
			out[String(a["id"])] = a
	return out


func _pick(id: String, kind: String) -> void:
	GameAPI.decide({"id": kind, "params": {"shackle": id}})
