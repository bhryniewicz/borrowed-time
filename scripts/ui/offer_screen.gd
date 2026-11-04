# Oferta schematu 1 z 3 (M5, S3/D4; makieta okna ScreenSchematicOffer – system designu, wzór okna Drobnego Druku).
# Nakładka na pole gry (paski pauzy, czas stoi – pauza `offer` z akcji `open_offer`): okno `PanelOffer`, nagłówek
# `SCHEMATIC OFFER` + `PICK ONE · OR NONE` + pozostały czas oferty (stoi), trzy karty `schem_offer_card` ×2
# z rysunkiem tuszem ×2, nazwą, rodziną i tierem, `FREE · YOURS AT ONCE` (tier II) albo `NO GOAL` + cena liczbami
# (tier III – płaci się przy Stole). Klik karty / `PICK` → `decide(pick_offer {schematic})`, `REFUSE` →
# `decline_offer`, `REROLL · 3 YEARS` = akcja `reroll_offer` (disabled `not_yet` do M9). Zamyka akcja (screen_closed).
class_name OfferScreen
extends Control

const WIN := Rect2(232, 176, 1080, 680)  # w polu gry (pod tablicą, nad dolnym paskiem)
const CARD := Vector2(240, 344)
const INK_AT := Vector2(72, 36)  # rysunek 48×48 ×2 w oknie karty 108×72 (×2)
const TEXT_AT := Vector2(16, 160)
const TEXT_W := 208

var _cards: HBoxContainer
var _time: Label
var _foot: HBoxContainer
var _sig := ""


func setup(_args: Dictionary) -> void:
	pass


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
	var win := UiBits.panel(&"PanelOffer")
	win.position = WIN.position
	win.custom_minimum_size = WIN.size
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(win)
	var col := UiBits.vbox(20)
	win.add_child(col)
	var hd := UiBits.hbox(16)
	var tcol := UiBits.vbox(6)
	tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tcol.add_child(UiBits.label(tr("UI_OFFER_TITLE"), &"LabelPlaque"))
	tcol.add_child(UiBits.label(tr("UI_OFFER_SUB"), &"LabelLabel", Pal.FLESH))
	hd.add_child(tcol)
	var tbox := SchemBits.box(Pal.BONE, 3, Vector4(14, 6, 14, 6))
	var tr_row := UiBits.hbox(10)
	tr_row.add_child(UiBits.icon(&"ui_hourglass_small", 1))
	_time = UiBits.label("", &"LabelDark")
	tr_row.add_child(_time)
	tbox.add_child(tr_row)
	tbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hd.add_child(tbox)
	col.add_child(hd)
	_cards = UiBits.hbox(40)
	col.add_child(_cards)
	var note := UiBits.label(tr("UI_OFFER_NOTE"), &"LabelBody", Pal.FLESH)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD
	note.custom_minimum_size = Vector2(WIN.size.x - 64, 0)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(note)
	_foot = UiBits.hbox(24)
	col.add_child(_foot)
	EventBus.schematic_offer_picked.connect(func(_p: Dictionary) -> void: _sig = "")
	refresh()


func _process(_delta: float) -> void:
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_sig = ""


func refresh() -> void:
	var sc: Dictionary = Run.snapshot().get("schematics", {}) if Run.is_alive else {}
	var offer: Dictionary = sc.get("offer", {})
	var sig := JSON.stringify(offer) + String(Settings.blood_mode) + TranslationServer.get_locale()
	if sig == _sig:
		return
	_sig = sig
	_time.text = tr("UI_OFFER_LEFT_FMT").format({"t": RoomBits.mmss(float(offer.get("left_s", 0.0)))})
	var nodes := {}
	for n: Dictionary in sc.get("nodes", []):
		nodes[str(n["id"])] = n
	UiBits.clear(_cards)
	for c: Dictionary in offer.get("cards", []):
		_cards.add_child(_card(c, nodes.get(str(c.get("id", "")), {})))
	UiBits.clear(_foot)
	var refuse := Button.new()
	refuse.theme_type_variation = &"ButtonSecondary"
	refuse.focus_mode = Control.FOCUS_NONE
	refuse.text = tr("UI_OFFER_REFUSE")
	refuse.custom_minimum_size = Vector2(240, 64)
	refuse.pressed.connect(func() -> void: GameAPI.decide({"id": "decline_offer"}))
	_foot.add_child(refuse)
	var rr := _reroll_action()
	var reroll := Button.new()
	reroll.focus_mode = Control.FOCUS_NONE
	reroll.custom_minimum_size = Vector2(320, 64)
	reroll.text = tr("UI_OFFER_REROLL_FMT").format({"n": int((rr.get("cost", {}) as Dictionary).get("years", 0))})
	reroll.disabled = not bool(rr.get("enabled", false))
	if reroll.disabled:
		reroll.tooltip_text = tr("WHY_%s" % str(rr.get("why_disabled", "not_yet")).to_upper())
	reroll.pressed.connect(func() -> void: GameAPI.decide({"id": "reroll_offer"}))
	_foot.add_child(reroll)


func _reroll_action() -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"reroll_offer":
			return a
	return {}


## Karta oferty: grafika karty ×2, rysunek tuszem, nazwa, rodzina · tier, FREE albo cena (F9 – liczby przed wyborem).
func _card(c: Dictionary, n: Dictionary) -> Control:
	var col := UiBits.vbox(16)
	var card := UiAssets.sprite(&"schem_offer_card", 2)
	card.custom_minimum_size = CARD
	var ink := UiAssets.sprite(StringName("schem_ink_" + str(n.get("machine", c.get("id", "")))), 2)
	ink.position = INK_AT
	card.add_child(ink)
	var t := UiBits.vbox(8)
	t.position = TEXT_AT
	t.custom_minimum_size = Vector2(TEXT_W, 0)
	t.size = Vector2(TEXT_W, 0)
	var name_l := UiBits.label(tr(str(n.get("name_key", c.get("id", "")))), &"LabelLabel", Pal.VOID)  # oferta odsłania
	name_l.uppercase = true
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	name_l.custom_minimum_size = Vector2(TEXT_W, 40)
	t.add_child(name_l)
	var fam := str(c.get("family", ""))
	var line := UiBits.hbox(8)
	line.add_child(SchemBits.fam_dot(fam))
	line.add_child(UiBits.label("%s · %s" % [SchemBits.family_name(fam), tr("UI_SCHEM_TIER_FMT").format({
		"t": tr(SchemBits.TIER_KEYS[clampi(int(c.get("tier", 2)), 1, 3)])})], &"LabelLabel", Pal.SCAB))
	line.custom_minimum_size = Vector2(TEXT_W, 0)
	t.add_child(line)
	if bool(c.get("free", false)):
		t.add_child(_center(UiBits.label(tr("UI_OFFER_FREE"), &"LabelLabel", Pal.VOID)))
		t.add_child(_center(UiBits.label(tr("UI_OFFER_FREE_SUB"), &"LabelLabel", Pal.FLESH_DARK)))
	else:
		t.add_child(_center(UiBits.label(tr("UI_OFFER_NO_GOAL"), &"LabelLabel", Pal.VOID)))
		t.add_child(_price(c.get("price", {})))
	card.add_child(t)
	RoomBits.clickable(card, _pick.bind(str(c.get("id", ""))))
	card.tooltip_text = SchemBits.desc_text(n) if not n.is_empty() else ""
	col.add_child(card)
	var b := Button.new()
	b.theme_type_variation = &"ButtonPrimary"
	b.focus_mode = Control.FOCUS_NONE
	b.text = tr("UI_OFFER_PICK")
	b.custom_minimum_size = Vector2(CARD.x, 64)
	b.pressed.connect(_pick.bind(str(c.get("id", ""))))
	col.add_child(b)
	return col


func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(TEXT_W, 0)
	return l


## Cena tier III liczbami: Krew, Dusze, piasek, Złom, kryształy (kolor `void` na pergaminie).
func _price(pr: Dictionary) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 8)
	flow.add_theme_constant_override(&"v_separation", 4)
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.custom_minimum_size = Vector2(TEXT_W, 0)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: Array in [["blood", &"icon_blood"], ["souls", &"icon_soul"], ["scrap", &"icon_scrap"],
			["crystals", &"icon_crystal_quartz"]]:
		if int(pr.get(k[0], 0)) > 0:
			var r := UiBits.hbox(4)
			r.add_child(UiBits.icon(k[1], 1))
			r.add_child(UiBits.label(str(int(pr[k[0]])), &"LabelLabel", Pal.VOID))
			flow.add_child(r)
	if SchemBits.has_sand(pr):
		var s := UiBits.hbox(4)
		s.add_child(UiBits.icon(&"ui_hourglass_small", 1))
		s.add_child(UiBits.label(SchemBits.sand_text(pr), &"LabelLabel", Pal.VOID))
		flow.add_child(s)
	elif SchemBits.is_free(pr):
		flow.add_child(UiBits.label(tr("UI_PRICE_FREE"), &"LabelLabel", Pal.VOID))
	return flow


func _pick(id: String) -> void:
	GameAPI.decide({"id": "pick_offer", "params": {"schematic": id}})
