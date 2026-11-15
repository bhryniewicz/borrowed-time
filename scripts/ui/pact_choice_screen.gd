# Wybór Paktu (ScreenPactChoice, 03_ekrany §19; spec docs/grafika/ekrany/pact_choice.md; D13, D13b, D13c, L5,
# mechaniki/16). Początek gry od Kręgu V przy ≥ 2 wyrytych Paktach – logika decyduje (`next_life` →
# screen_opened), ekran tylko pokazuje. Poza życiem: bez piasku i pauzy.
# E4 (v3 1:1, D181, 09.11.2026) wg wzorca `Screens/full/pact`: tło `meta_backdrop`; tytuł 64 u góry z lewej,
# żeton `LIFE n` i podtytuł; żetony `CIRCLE V`, `PACTS CARVED k / 3`, `SCARS n` z prawej; do 3 PactCard 592×704 od
# y 170 (tylko wyryte, kolejność `start_flow.carved_pacts`); na dole demon (kadr 142×140 + `THE DEMON`) i dymek,
# `NO PACT · NO PRICE` i `SEAL THE PACT` (aktywny dopiero po wyborze; przy NO PACT: NO PACT główny, potwierdzenie
# `CONTINUE WITHOUT A PACT`); klawisze ← → / Q E, N = NO PACT, Enter = pieczęć. Akcja: `pact_choose {pact | ""}`.
class_name PactChoiceScreen
extends Control

const CARDS_Y := 170
const CARDS_X := 34
const CARDS_GAP := 38
const ACTIONS_Y := 924
const NONE := "__none__"

var args: Dictionary = {}
var _snap: Dictionary = {}
var _pacts: Array = []  # widoki PactCard
var _cards: Array[PactCard] = []
var _choice := ""  # id Paktu, NONE albo "" (brak wyboru)
var _cursor := -1
var _say: Label
var _say_key := ""
var _no_btn: Button
var _seal_btn: Button
var _sealing := false


func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_snap = GameAPI.snapshot()
	_pacts = _pact_views()
	var bg := TextureRect.new()
	# v3 (G3): tło ilustracji (rozmyta Lada) zamiast generowanej tarczy pikselowej
	bg.texture = UiAssets.texture(&"meta_backdrop")
	UiAssets.apply_filter(bg, &"meta_backdrop")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(1920, 1080)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_frame()
	_top_bar()
	var title := UiBits.label(tr("UI_CHOOSE_PACT"), &"LabelTimer", Pal.BONE)
	title.uppercase = true
	CharBits.text_shadow(title, Pal.SCAB, 4)
	title.position = Vector2(36, 22)
	add_child(title)
	var sub := UiBits.label(tr("UI_PACT_SUB"), &"LabelBody", Pal.BONE_SHADE)
	sub.position = Vector2(320, 110)
	sub.size = Vector2(1240, 34)
	sub.clip_text = true
	add_child(sub)
	_build_cards()
	_build_actions()
	_build_demon()
	var keys := CharBits.key_hints([[["<", ">"], tr("UI_KEY_CHOOSE")], [[tr("UI_KEY_ENTER")], tr("UI_KEY_SEAL")],
		[["N"], tr("UI_KEY_NO_PACT")]], Pal.BONE_SHADE, Pal.BONE_SHADE)
	add_child(keys)
	CharBits.pin(keys, Vector2(1, 0), Vector2(-34, 1032))
	EventBus.tutorial_shown.connect(_on_tutorial)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _apply())
	_set_say("PACT_SAY_NONE" if _pacts.is_empty() else "")
	_apply()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


## Widoki kart z danych (scar_tree.nodes = buy_perk.preview): nazwa, gałęzie wymagań, efekt i cena z liczbami.
func _pact_views() -> Array:
	var flow: Dictionary = _snap.get("start_flow", {})
	var nodes: Dictionary = {}
	for n: Dictionary in (_snap.get("scar_tree", {}) as Dictionary).get("nodes", []):
		nodes[str(n.get("perk", ""))] = n
	var out: Array = []
	for pid: String in flow.get("carved_pacts", []):
		var n: Dictionary = nodes.get(pid, {})
		var branches: Array = []
		for r: Dictionary in n.get("requires", []):
			var rb := str((nodes.get(str(r.get("perk", "")), {}) as Dictionary).get("branch", ""))
			if rb != "" and not branches.has(rb):
				branches.append(rb)
		var gp := _gives_price(n)
		out.append({"id": pid, "name": tr(str(n.get("name_key", ""))), "branches": branches,
			"gives": gp[0], "price": gp[1], "index": out.size(),
			"count": (flow.get("carved_pacts", []) as Array).size()})
	return out


## Efekt i cena osobno (Q-206/Q-219): opis Paktu `PERK_PACT_*_GIVES` (desc_key) i cena `PERK_PACT_*_PRICE`
## – oba przez te same `desc_args` snapshotu (F9).
func _gives_price(n: Dictionary) -> Array:
	var args: Dictionary = n.get("desc_args", {})
	var desc := CharBits.tr_key(str(n.get("desc_key", "")), args)
	var pk := str(n.get("name_key", "")).replace("_NAME", "_PRICE")
	return [desc, CharBits.tr_key(pk, args) if tr(pk) != pk else ""]


func _frame() -> void:
	for r: Array in [[Rect2(0, 0, 1920, 4), Pal.INK], [Rect2(0, 1076, 1920, 4), Pal.INK],
			[Rect2(0, 0, 4, 1080), Pal.INK], [Rect2(1916, 0, 4, 1080), Pal.INK],
			[Rect2(4, 4, 1912, 2), Pal.PANEL], [Rect2(4, 1074, 1912, 2), Pal.PANEL],
			[Rect2(4, 4, 2, 1072), Pal.PANEL], [Rect2(1914, 4, 2, 1072), Pal.PANEL]]:
		var cr := ColorRect.new()
		cr.color = r[1]
		cr.position = (r[0] as Rect2).position
		cr.size = (r[0] as Rect2).size
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cr)


func _top_bar() -> void:
	var flow: Dictionary = _snap.get("start_flow", {})
	var meta: Dictionary = _snap.get("meta", {})
	var total := 0
	for n: Dictionary in (_snap.get("scar_tree", {}) as Dictionary).get("nodes", []):
		if str(n.get("branch", "")) == "pact":
			total += 1
	var life := UiBits.panel(&"PanelChipPanel")
	life.custom_minimum_size = Vector2(0, 36)
	var ll := UiBits.label(tr("UI_LIFE_FMT").format({"n": int(meta.get("lives_played", 0)) + 1}), &"LabelLabel",
		Pal.BONE_SHADE)
	ll.uppercase = true
	life.add_child(ll)
	life.position = Vector2(34, 110)
	add_child(life)
	var right := UiBits.hbox(20)
	right.add_child(_chip(tr("UI_CIRCLE_FMT").format({"n": CharBits.roman(int(flow.get("circle", 1)))}),
		&"icon_circle", "", false))
	right.add_child(_chip("%d / %d" % [_pacts.size(), total], &"pact_seal_pact_of_hours", tr("UI_PACTS_CARVED"),
		false))
	right.add_child(_chip(str(int(meta.get("scars", 0))), &"icon_scar", tr("HUD_SCARS"), true))
	add_child(right)
	CharBits.pin(right, Vector2(1, 0), Vector2(-34, 26))


## Żeton wzorca: 52 px, ikona ok. 34 px, opcjonalny podpis 16 przed liczbą 32; `scab` = ramka scab.
func _chip(value: String, icon_id: StringName, caption: String, scab: bool) -> PanelContainer:
	var p := UiBits.panel(&"PanelChipScab" if scab else &"PanelChipPanel")
	p.custom_minimum_size = Vector2(0, 52)
	var r := UiBits.hbox(16)
	r.add_child(UiAssets.boxed(icon_id, Vector2(34, 34)))
	if caption != "":
		var c := UiBits.label(caption, &"LabelLabel", Pal.BONE_SHADE)
		c.uppercase = true
		r.add_child(c)
	var v := UiBits.label(value, &"LabelPlaque", Pal.BONE)
	v.uppercase = true
	r.add_child(v)
	p.add_child(r)
	return p


func _build_cards() -> void:
	var n := _pacts.size()
	var w := n * PactCard.CARD.x + maxi(0, n - 1) * CARDS_GAP
	var x0: float = float(CARDS_X) if n >= 3 else roundf((1920 - w) / 2.0)
	for i in n:
		var card := PactCard.make(_pacts[i])
		card.position = Vector2(x0 + i * (PactCard.CARD.x + CARDS_GAP), CARDS_Y)
		card.selected.connect(_choose)
		card.hovered.connect(func(id: String) -> void: _set_say(_say_for(id)))
		TutorialHint.tag(card, "pact_cards")  # samouczek modalny (D250) – pierwsza karta Paktu
		add_child(card)
		_cards.append(card)


func _build_actions() -> void:
	_no_btn = Button.new()
	_no_btn.theme_type_variation = &"ButtonSecondary"
	_no_btn.focus_mode = Control.FOCUS_NONE
	_no_btn.position = Vector2(914, ACTIONS_Y)
	_no_btn.size = Vector2(436, 72)
	_no_btn.text = tr("UI_NO_PACT")
	_no_btn.add_theme_font_size_override(&"font_size", 32)
	_no_btn.pressed.connect(func() -> void: _choose("" if _choice == NONE else NONE))
	_no_btn.mouse_entered.connect(func() -> void: _set_say("PACT_SAY_NONE"))
	add_child(_no_btn)
	TutorialHint.tag(_no_btn, "pact_none")  # samouczek modalny (D250)
	_seal_btn = Button.new()
	_seal_btn.focus_mode = Control.FOCUS_NONE
	_seal_btn.position = Vector2(1380, ACTIONS_Y)
	_seal_btn.size = Vector2(378, 72)
	_seal_btn.icon = UiAssets.texture(&"pact_seal_pact_of_flesh")
	_seal_btn.expand_icon = true
	_seal_btn.add_theme_constant_override(&"icon_max_width", 34)
	_seal_btn.add_theme_constant_override(&"h_separation", 16)
	_seal_btn.add_theme_font_size_override(&"font_size", 32)
	_seal_btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_seal_btn.pressed.connect(_seal)
	add_child(_seal_btn)
	TutorialHint.tag(_seal_btn, "pact_seal")  # samouczek modalny (D250)


func _build_demon() -> void:
	var fr := CharBits.box(Pal.VOID, Pal.SCAB, 3)
	fr.position = Vector2(34, 910)
	fr.size = Vector2(142, 140)
	add_child(fr)
	var clip := Control.new()
	clip.position = Vector2(37, 913)
	clip.size = Vector2(136, 110)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)
	var face := TextureRect.new()
	face.texture = UiAssets.texture(&"demon_portrait")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.size = clip.size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(face, &"demon_portrait")
	clip.add_child(face)
	var cap := CharBits.box(Pal.SCAB, Pal.SCAB, 0)
	cap.position = Vector2(37, 1023)
	cap.size = Vector2(136, 24)
	var cl := UiBits.label(tr("UI_THE_DEMON"), &"LabelLabel", Pal.BONE)
	cl.uppercase = true
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_child(cl)
	add_child(cap)
	var sp := UiBits.panel(&"PanelSpeech")
	sp.position = Vector2(210, 924)
	sp.custom_minimum_size = Vector2(642, 110)
	sp.size = sp.custom_minimum_size
	var col := UiBits.vbox(4)
	col.add_child(UiBits.label(tr("HUD_SPEECH_WHO"), &"LabelSpeechWho", Pal.BLOOD))
	_say = UiBits.label("", &"LabelSpeech")
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD
	_say.custom_minimum_size = Vector2(600, 0)
	col.add_child(_say)
	sp.add_child(col)
	add_child(sp)


func _say_for(id: String) -> String:
	return "PACT_SAY_NONE" if id == NONE else "PACT_SAY_%s" % id.to_upper()


func _set_say(key: String) -> void:
	if key == "" or key == _say_key:
		return
	_say_key = key
	_say.text = tr(key)


func _on_tutorial(p: Dictionary) -> void:
	if str(p.get("flag", "")) == "pact_choice_first":
		_say_key = str(p.get("key", ""))
		_say.text = tr(_say_key)


func _choose(id: String) -> void:
	if _sealing:
		return
	_choice = id
	_cursor = _cards.size() if id == NONE else _index_of(id)
	if id != "":
		_set_say(_say_for(id))
	_apply()


func _index_of(id: String) -> int:
	for i in _pacts.size():
		if str((_pacts[i] as Dictionary).get("id", "")) == id:
			return i
	return -1


func _apply() -> void:
	for i in _cards.size():
		_cards[i].set_selected(_choice != NONE and _choice != "" and _cards[i].view.get("id", "") == _choice)
	var none := _choice == NONE
	_no_btn.theme_type_variation = &"ButtonPrimary" if none else &"ButtonSecondary"
	_seal_btn.theme_type_variation = &"ButtonSecondary" if none else &"ButtonPrimary"
	_seal_btn.text = tr("UI_GO_WITHOUT") if none else tr("UI_SEAL_PACT")
	_seal_btn.disabled = _choice == "" or not bool(_pact_action(_choice).get("enabled", false))


## Akcja pact_choose dla wyboru (NONE → pact "").
func _pact_action(choice: String) -> Dictionary:
	return CharBits.action(&"pact_choose", "pact", "" if choice == NONE else choice)


func _seal() -> void:
	if _sealing or _choice == "" or not bool(_pact_action(_choice).get("enabled", false)):
		return
	_sealing = true
	var pact := "" if _choice == NONE else _choice
	var idx := _index_of(pact)
	if idx >= 0:  # Q-209: pieczęć lakowa na wybranej karcie (hook Animatora), potem akcja logiki
		var anim := _cards[idx].play_stamp()
		if anim != null:
			_seal_btn.disabled = true
			_no_btn.disabled = true
			await anim.finished
	GameAPI.decide({"id": "pact_choose", "params": {"pact": pact}})


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _sealing:
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var slots := _cards.size() + 1  # karty + NO PACT
	match k.keycode:
		KEY_LEFT, KEY_Q:
			_cursor = (_cursor - 1 + slots) % slots if _cursor >= 0 else slots - 1
			_choose(NONE if _cursor == _cards.size() else str(_cards[_cursor].view.get("id", "")))
		KEY_RIGHT, KEY_E:
			_cursor = (_cursor + 1) % slots
			_choose(NONE if _cursor == _cards.size() else str(_cards[_cursor].view.get("id", "")))
		KEY_N:
			_choose("" if _choice == NONE else NONE)
		KEY_ENTER, KEY_KP_ENTER:
			_seal()
		KEY_ESCAPE:
			pass  # Esc = menu (M12)
		_:
			return
	get_viewport().set_input_as_handled()
