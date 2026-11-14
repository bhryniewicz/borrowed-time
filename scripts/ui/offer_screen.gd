# Oferta schematu 1 z 3 (M5, S3/D4). E1 (etap 3, D188): pełnoekranowa wg wzorca v3 `Screens/flow/13-demon-offer` –
# Piwnica przygaszona `void`, demon (Zawoalowany, faza ze snapshotu) w całej postaci po lewej z dymkiem, tytuł
# `SCHEMATIC OFFER`, podtytuł, pasek `OFFER LEFT` (= `schematics.offer.left_s / ttl_s`, czas stoi – pauza `offer`
# z akcji `open_offer`), trzy karty pergaminowe `schem_offer_card` (rysunek tuszem, nazwa, rodzina · tier,
# FREE / YOURS NOW albo ceny liczbami + PAY LATER · piasek – F9), wybrana karta w ramie `bone` z `CLICK TO TAKE`,
# stopka `REFUSE · REROLL · n YEARS · OR LET IT BURN…`. Klik karty / CLICK TO TAKE → `decide(pick_offer {schematic})`,
# REFUSE → `decline_offer`, REROLL → `reroll_offer` (cena i blokada z `available_actions`). Zamyka akcja.
# Ekran otwiera Piwnica w warstwie pola gry; żeby przygasić też prawy panel, węzeł przenosi się do `TopLayer`
# Piwnicy (współrzędne ekranu) – zob. raport E1 (docelowo `cellar.gd`: oferta w `_top_layer`).
class_name OfferScreen
extends Control

const CARD := Vector2(300, 430)
const CARD_STEP := 360.0  # odstęp kart (3 karty: lewe krawędzie 770 / 1130 / 1490, środek układu x 1280)
const CARD_Y := 258
const CENTER_X := 1280
const INK_BOX := Rect2(60, 18, 180, 180)  # rysunek tuszem w oknie karty (okno 270×180 od 15,15)
const TEXT_Y := 236
const TEXT_W := 260
const DEMON_AT := Vector2(-205, 298)
const DEMON_K := 1.9
const BUBBLE := Rect2(60, 60, 552, 108)
const BAR := Rect2(995, 180, 608, 20)
const CHAR_S := 0.03

var _sel := 1
var _dim: ColorRect
var _demon: TextureRect
var _line: Label
var _bar_fill: ColorRect
var _time: Label
var _cards_root: Control
var _foot: HBoxContainer
var _sig := ""
var _say := "OFFER_SAY_1"
var _chars_t := 0.0


func setup(_args: Dictionary) -> void:
	pass


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.color = Color(Pal.VOID, 0.82)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	var stage := Control.new()  # kadr 1920×1080
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size = Vector2(1920, 1080)
	add_child(stage)
	_demon = TextureRect.new()
	_demon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_demon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_demon.stretch_mode = TextureRect.STRETCH_SCALE
	UiAssets.linear(_demon)
	_demon.position = DEMON_AT
	stage.add_child(_demon)
	var bubble := J4Box.make([[Pal.INK, 4]], Pal.BONE, 6, Vector4(18, 14, 18, 14))
	bubble.position = BUBBLE.position
	bubble.custom_minimum_size = BUBBLE.size
	var bc := UiBits.vbox(6)
	var who := UiBits.label(tr("HUD_SPEECH_WHO"), &"LabelSpeechWho")
	who.uppercase = true
	bc.add_child(who)
	_line = UiBits.label("", &"LabelSpeech")
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(BUBBLE.size.x - 44, 0)
	bc.add_child(_line)
	bubble.add_child(bc)
	stage.add_child(bubble)
	var title := UiBits.label(tr("UI_OFFER_TITLE"), &"LabelPlaque")
	title.uppercase = true
	title.add_theme_font_size_override(&"font_size", 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(CENTER_X - 500, 62)
	title.size = Vector2(1000, 72)
	stage.add_child(title)
	var sub := UiBits.label(tr("UI_OFFER_SUB_V3"), &"LabelLabel", Pal.BONE_SHADE)
	sub.uppercase = true
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(CENTER_X - 560, 134)
	sub.size = Vector2(1120, 24)
	stage.add_child(sub)
	var left := UiBits.label(tr("UI_OFFER_LEFT"), &"LabelLabel", Pal.BONE)
	left.uppercase = true
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	left.position = Vector2(BAR.position.x - 316, BAR.position.y - 2)
	left.size = Vector2(300, 24)
	stage.add_child(left)
	var bar := J4Box.make([[Pal.INK, 3]], Pal.VOID, 0, Vector4.ZERO)
	bar.position = BAR.position
	bar.custom_minimum_size = BAR.size
	bar.size = BAR.size
	stage.add_child(bar)
	_bar_fill = ColorRect.new()
	_bar_fill.color = Pal.ALARM
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_fill.position = BAR.position + Vector2(3, 3)
	_bar_fill.size = Vector2(BAR.size.x - 6, BAR.size.y - 6)
	stage.add_child(_bar_fill)
	_time = UiBits.label("", &"LabelTitle", Pal.ALARM)
	_time.position = Vector2(BAR.end.x + 16, BAR.position.y - 4)
	stage.add_child(_time)
	_cards_root = Control.new()
	_cards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards_root.size = Vector2(1920, 1080)
	stage.add_child(_cards_root)
	_foot = UiBits.hbox(28)
	_foot.position = Vector2(CENTER_X - 600, 796)
	_foot.size = Vector2(1200, 32)
	stage.add_child(_foot)
	TutorialHint.tag(_foot, "offer_buttons")  # samouczek modalny (D240)
	EventBus.schematic_offer_picked.connect(func(_p: Dictionary) -> void: _sig = "")
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _sig = "")
	_lift.call_deferred()
	refresh()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


## Nad prawym panelem Piwnicy: przeniesienie do `TopLayer` (współrzędne ekranu), gdy Piwnica otworzyła ofertę
## w warstwie pola gry.
func _lift() -> void:
	var top := get_tree().root.find_child("TopLayer", true, false) if is_inside_tree() else null
	if top != null and get_parent() != top:
		reparent(top, false)
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	refresh()
	if _line.visible_characters >= 0:
		_chars_t += delta
		while _chars_t >= CHAR_S and _line.visible_characters >= 0:
			_chars_t -= CHAR_S
			_line.visible_characters += 1
			if _line.visible_characters >= _line.get_total_character_count():
				_line.visible_characters = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_sig = ""


func refresh() -> void:
	var snap: Dictionary = Run.snapshot() if Run.is_alive else {}
	var sc: Dictionary = snap.get("schematics", {})
	var offer: Dictionary = sc.get("offer", {})
	var speech: Dictionary = snap.get("speech", {})
	if str(speech.get("kind", "")) == "offer" and str(speech.get("offer_type", "schematic")) == "schematic":
		_say = str(speech.get("key", _say))
	var rr := _reroll_action()
	var sig := JSON.stringify(offer) + JSON.stringify(rr) + _say + str(_sel) + str(J4Bits.demon_phase(snap)) \
		+ String(Settings.blood_mode) + str(Settings.reduce_motion) + TranslationServer.get_locale()
	if sig == _sig:
		return
	var say_changed := _line.text != tr(_say)
	_sig = sig
	var ph := J4Bits.demon_phase(snap)
	var did := &"menu_demon_full" if ph == 1 or not UiAssets.has(StringName("demon_full_p%d" % ph)) \
		else StringName("demon_full_p%d" % ph)
	_demon.texture = UiAssets.texture(UiAssets.blood_variant(did))  # F4: dziąsła p2/p3 bez krwi
	_demon.size = (Vector2(_demon.texture.get_size()) * DEMON_K).round()
	if say_changed:
		_line.text = tr(_say)
		_line.visible_characters = -1 if Settings.reduce_motion else 0
	elif Settings.reduce_motion:
		_line.visible_characters = -1
	var left := float(offer.get("left_s", 0.0))
	var ttl := maxf(float(offer.get("ttl_s", left)), 0.001)
	_bar_fill.size.x = roundf((BAR.size.x - 6) * clampf(left / ttl, 0.0, 1.0))
	_time.text = RoomBits.mmss(left)
	var nodes := {}
	for n: Dictionary in sc.get("nodes", []):
		nodes[str(n["id"])] = n
	UiBits.clear(_cards_root)
	var cards: Array = offer.get("cards", [])
	_sel = clampi(_sel, 0, maxi(0, cards.size() - 1))
	for i in cards.size():
		var c: Dictionary = cards[i]
		var card := _card(c, nodes.get(str(c.get("id", "")), {}), i, cards.size())
		TutorialHint.tag(card, "offer_cards")  # samouczek modalny (D240): pierwsza karta oferty
		_cards_root.add_child(card)
	_build_foot(rr)


func _reroll_action() -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"reroll_offer":
			return a
	return {}


## Karta: `schem_offer_card` 300×430, rysunek tuszem, nazwa, rodzina · tier, FREE / ceny (F9). Wybrana – rama `bone`
## i `CLICK TO TAKE` pod spodem; najechanie wybiera, klik bierze.
func _card(c: Dictionary, n: Dictionary, i: int, count: int) -> Control:
	var id := str(c.get("id", ""))
	var x := CENTER_X - (count * CARD_STEP - (CARD_STEP - CARD.x)) / 2.0 + i * CARD_STEP
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picked := i == _sel
	root.position = Vector2(x, CARD_Y - (10 if picked else 0))
	if picked:
		var fr := J4Box.make([[Pal.BONE, 4], [Pal.INK, 11]], Pal.INK, 0, Vector4.ZERO)
		fr.position = Vector2(-15, -15)
		fr.custom_minimum_size = CARD + Vector2(30, 30)
		fr.size = fr.custom_minimum_size
		root.add_child(fr)
	var card := TextureRect.new()
	card.texture = UiAssets.texture(&"schem_offer_card")
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_SCALE
	UiAssets.linear(card)
	card.size = CARD
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(card)
	var ink := UiAssets.boxed(StringName("schem_ink_" + str(n.get("machine", id))), INK_BOX.size)
	ink.position = INK_BOX.position
	card.add_child(ink)
	var t := UiBits.vbox(10)
	t.position = Vector2((CARD.x - TEXT_W) / 2.0, TEXT_Y)
	t.size = Vector2(TEXT_W, 0)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var name_l := _center(UiBits.label(tr(str(n.get("name_key", id))), &"LabelTitle", Pal.VOID))  # oferta odsłania
	t.add_child(name_l)
	var fam := str(c.get("family", ""))
	var tier := int(c.get("tier", 2))
	t.add_child(_center(UiBits.label("%s · %s" % [SchemBits.family_name(fam), tr("UI_SCHEM_TIER_FMT").format({
		"t": tr(SchemBits.TIER_KEYS[clampi(tier, 1, 3)])})], &"LabelLabel",
		Pal.SCAB if tier >= 3 else Pal.FLESH_DARK)))
	if bool(c.get("free", false)):
		t.add_child(_center(UiBits.label(tr("UI_OFFER_FREE_V3"), &"LabelLabel", Pal.VOID)))
		t.add_child(_center(UiBits.label(tr("UI_OFFER_YOURS_NOW"), &"LabelLabel", Pal.FLESH_DARK)))
	else:
		var pr: Dictionary = c.get("price", {})
		t.add_child(_price(pr))
		var pl := tr("UI_OFFER_PAY_LATER_FMT").format({"sand": SchemBits.sand_text(pr)}) if SchemBits.has_sand(pr) \
			else tr("UI_OFFER_NO_GOAL")
		t.add_child(_center(UiBits.label(pl, &"LabelLabel", Pal.FLESH_DARK)))
	card.add_child(t)
	card.tooltip_text = SchemBits.desc_text(n) if not n.is_empty() else ""
	card.mouse_entered.connect(_hover.bind(i))
	RoomBits.clickable(card, _pick.bind(id))
	if picked:
		var take := J4Box.make([[Pal.INK, 3]], Pal.BLOOD, 4, Vector4(16, 6, 16, 6))
		take.mouse_filter = Control.MOUSE_FILTER_STOP
		var tl := UiBits.label(tr("UI_OFFER_TAKE"), &"LabelLabel", Pal.BONE)
		tl.uppercase = true
		take.add_child(tl)
		root.add_child(take)
		take.reset_size()
		var ts := take.get_combined_minimum_size()
		take.position = Vector2(roundf((CARD.x - ts.x) / 2.0), CARD.y + 34)
		RoomBits.clickable(take, _pick.bind(id))
	return root


func _hover(i: int) -> void:
	if i != _sel:
		_sel = i
		_sig = ""


func _center(l: Label) -> Label:
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(TEXT_W, 0)
	return l


## Cena tier III liczbami: Krew, Dusze, Złom, kryształy (kolor `void` na pergaminie); piasek w `PAY LATER`.
func _price(pr: Dictionary) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 14)
	flow.add_theme_constant_override(&"v_separation", 4)
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.custom_minimum_size = Vector2(TEXT_W, 0)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: Array in [["blood", &"icon_blood", Vector2(18, 22)], ["souls", &"icon_soul", Vector2(22, 22)],
			["scrap", &"icon_scrap", Vector2(26, 20)], ["crystals", &"icon_crystal_quartz", Vector2(16, 22)]]:
		if int(pr.get(k[0], 0)) > 0:
			var r := UiBits.hbox(6)
			r.add_child(UiAssets.boxed(k[1], k[2]))
			r.add_child(UiBits.label(str(int(pr[k[0]])), &"LabelLabel", Pal.VOID))
			flow.add_child(r)
	if flow.get_child_count() == 0 and SchemBits.is_free(pr):
		flow.add_child(UiBits.label(tr("UI_PRICE_FREE"), &"LabelLabel", Pal.VOID))
	return flow


## Stopka: REFUSE · REROLL · n YEARS · OR LET IT BURN WHEN THE SAND RUNS OUT.
func _build_foot(rr: Dictionary) -> void:
	UiBits.clear(_foot)
	_foot.add_child(_link(tr("UI_OFFER_REFUSE"), true, func() -> void: GameAPI.decide({"id": "decline_offer"})))
	_foot.add_child(_dot())
	if not rr.is_empty():
		var ok := bool(rr.get("enabled", false))
		var rl := _link(tr("UI_OFFER_REROLL_FMT").format({"n": int((rr.get("cost", {}) as Dictionary).get("years", 0))}),
			ok, func() -> void: GameAPI.decide({"id": "reroll_offer"}))
		if not ok:
			rl.tooltip_text = tr("WHY_%s" % str(rr.get("why_disabled", "not_yet")).to_upper())
		_foot.add_child(rl)
		_foot.add_child(_dot())
	var burn := UiBits.label(tr("UI_OFFER_BURN"), &"LabelLabel", Pal.FLESH_DARK)
	burn.uppercase = true
	burn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_foot.add_child(burn)


func _dot() -> Label:
	var l := UiBits.label("·", &"LabelLabel", Pal.FLESH_DARK)
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return l


## Napis-przycisk z podkreśleniem (`bone`; zablokowany `flesh-dark` bez podkreślenia).
func _link(text: String, enabled: bool, cb: Callable) -> Control:
	var col := UiBits.vbox(4)
	col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	col.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_PASS
	var l := UiBits.label(text, &"LabelLabel", Pal.BONE if enabled else Pal.FLESH_DARK)
	l.uppercase = true
	col.add_child(l)
	var u := ColorRect.new()
	u.color = Pal.BONE if enabled else Pal.VOID
	u.custom_minimum_size = Vector2(0, 2)
	u.mouse_filter = Control.MOUSE_FILTER_IGNORE
	u.visible = enabled
	col.add_child(u)
	if enabled:
		RoomBits.clickable(col, cb)
	return col


func _pick(id: String) -> void:
	GameAPI.decide({"id": "pick_offer", "params": {"schematic": id}})
