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

const WIN := Rect2(232, 176, 1080, 0)  # w polu gry (pod tablicą); wysokość z treści
const BADGE := preload("res://scenes/ui/hud/paused_badge.tscn")
const BADGE_OFFSET := Vector2(16, 90)  # jak `PausedBadge` w Piwnicy (środek-góra pola)

## Widok ze stanu gry (Piwnica) – false: widok podany przez `set_view` (probe).
var live := false
var view: Dictionary = {}
var _title: Label
var _avatar: TextureRect
var _avatar_anim := UiAnim.new()
var _type_t := 0.0
var _typing := false
var _sig := ""
var _sub: Label
var _eye: TextureRect
var _cards: HBoxContainer
var _say: Label


func setup(args: Dictionary) -> void:
	view = args
	live = args.is_empty()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var stripes := TextureRect.new()
	stripes.texture = UiAssets.texture(&"theme_9p_stripes_pause")
	stripes.stretch_mode = TextureRect.STRETCH_TILE
	stripes.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stripes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stripes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stripes)
	var badge := BADGE.instantiate() as Control  # `TIME PAUSED · m:ss` nad paskami (nakładka leży nad Piwnicą)
	badge.anchor_left = 0.5
	badge.anchor_right = 0.5
	badge.offset_left = BADGE_OFFSET.x
	badge.offset_right = BADGE_OFFSET.x
	badge.offset_top = BADGE_OFFSET.y
	badge.offset_bottom = BADGE_OFFSET.y
	badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(badge)
	var win := UiBits.panel(&"PanelOffer")
	win.position = WIN.position
	win.custom_minimum_size = WIN.size
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(win)
	var col := UiBits.vbox(20)
	win.add_child(col)
	var hd := UiBits.hbox(16)
	hd.alignment = BoxContainer.ALIGNMENT_BEGIN
	_eye = UiBits.icon(&"icon_unrest_1", 4)
	hd.add_child(_eye)
	var tcol := UiBits.vbox(8)
	tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title = UiBits.label("", &"LabelTitle", Pal.BONE)
	tcol.add_child(_title)
	_sub = UiBits.label("", &"LabelLabel", Pal.FLESH)
	tcol.add_child(_sub)
	hd.add_child(tcol)
	col.add_child(hd)
	_cards = UiBits.hbox(40)
	col.add_child(_cards)
	var demon := UiBits.hbox(16)
	demon.alignment = BoxContainer.ALIGNMENT_BEGIN
	var av := UiBits.panel(&"PanelAvatar")
	_avatar = UiBits.icon(&"demon_portrait_angry", 3)
	av.add_child(_avatar)
	_avatar_anim.target = _avatar
	add_child(_avatar_anim)
	demon.add_child(av)
	var sp := UiBits.panel(&"PanelSpeech")
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_say = UiBits.label("", &"LabelSpeech")
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD
	sp.add_child(_say)
	demon.add_child(sp)
	col.add_child(demon)
	if live:
		for sg: Signal in [EventBus.shackle_offer, EventBus.shackle_picked, EventBus.stage_sealed]:
			sg.connect(func(_p: Dictionary) -> void: _refresh_live())
		_refresh_live()
	else:
		_apply()


func _process(delta: float) -> void:
	if not _typing:
		return
	_type_t += delta
	_typing = ShackleBits.type_step(_say, _type_t)
	if not _typing:
		_avatar_anim.stop()
		UiAssets.set_sprite(_avatar, &"demon_portrait_angry", 3)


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
	UiAssets.set_sprite(_eye, ShackleBits.unrest_icon(stage))
	_title.text = tr("UI_SHACKLE_PICK_TITLE_FMT").format({"stage": ShackleBits.unrest_name(stage),
		"n": int(floor(float(view.get("years", 0.0)))), "max": int(view.get("threshold", 0))})
	var seal := bool(offer.get("seal_pick", false))
	_sub.text = tr("UI_SHACKLE_PICK_SEAL_SUB") if seal else tr("UI_SHACKLE_PICK_SUB_FMT").format({
		"i": int(offer.get("pick_index", 1)), "count": int(offer.get("pick_count", 1))})
	_sub.add_theme_color_override(&"font_color", Pal.BONE_SHADE if seal else Pal.FLESH)
	var say := CardBits.tr_or(str(view.get("say_key", "")), "")
	(_say.get_parent() as Control).visible = say != ""
	if say != _say.text:  # nowa kwestia – pisanie od początku, demon mówi
		_say.text = say
		_type_t = 0.0
		_typing = ShackleBits.type_step(_say, 0.0)
		if _typing:
			UiAssets.show_art(_avatar, _avatar_anim, &"demon_avatar_angry_talk", 3, Vector2i(20, 20))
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
