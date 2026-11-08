# Wybór Paktu (ScreenPactChoice, 03_ekrany §19, makieta ScreenPactChoice.html systemu; spec
# docs/grafika/ekrany/pact_choice.md; D13, D13b, D13c, L5, mechaniki/16). Początek gry od Kręgu V przy ≥ 2 wyrytych
# Paktach – logika decyduje (`next_life` → screen_opened), ekran tylko pokazuje. Poza życiem: bez piasku i pauzy.
# Tło: void z ziarnem `void-2`, tarcza zegara 60 kresek `wall-seam` i winieta ditherem `ink` (jedna tekstura 640×360
# ×3 generowana z Pal przy otwarciu – bez alfy); rama 4 px ink + 2 px panel. Górny pasek: `CIRCLE V`, `LIFE n`,
# `PACTS CARVED k / 3`, `SCARS n`. Tytuł 64 `alarm`, podtytuł; do 3 PactCard 480×600 w rzędzie od y 252 (tylko
# wyryte, kolejność `start_flow.carved_pacts`); `NO PACT · NO PRICE` i `SEAL THE PACT` (aktywny dopiero po wyborze;
# przy NO PACT: NO PACT główny, potwierdzenie `CONTINUE WITHOUT A PACT`); demon 84×84 + dymek (1 kwestia: samouczek
# `pact_choice_first`, potem `PACT_SAY_<ID>` / `PACT_SAY_NONE` po najechaniu i wyborze); klawisze ← → / Q E (karty
# i NO PACT w kółko), N = NO PACT, Enter = pieczęć, Esc – menu (M12; dziś nic). Akcja: `pact_choose {pact | ""}`.
class_name PactChoiceScreen
extends Control

const CARDS_Y := 252
const ACTIONS_Y := 884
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
	bg.texture = _backdrop()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(1920, 1080)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_frame()
	_top_bar()
	var title := UiBits.label(tr("UI_CHOOSE_PACT"), &"LabelTimer", Pal.ALARM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CharBits.text_shadow(title, Pal.SCAB, 4)
	title.position = Vector2(0, 104)
	title.size = Vector2(1920, 72)
	add_child(title)
	var sub := UiBits.label(tr("UI_PACT_SUB"), &"LabelBody", Pal.BONE_SHADE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 186)
	sub.size = Vector2(1920, 34)
	add_child(sub)
	_build_cards()
	_build_actions()
	_build_demon()
	var keys := CharBits.key_hints([[["Q", "E"], tr("UI_KEY_CHOOSE")], [[tr("UI_KEY_ENTER")], tr("UI_KEY_SEAL")],
		[["N"], tr("UI_KEY_NO_PACT")]])
	add_child(keys)
	CharBits.pin(keys, Vector2(1, 1), Vector2(-40, -36))
	EventBus.tutorial_shown.connect(_on_tutorial)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _apply())
	_set_say("PACT_SAY_NONE" if _pacts.is_empty() else "")
	_apply()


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
			"gives": gp[0], "price": gp[1]})
	return out


## Efekt i cena osobno. Klucz `<PAKT>_PRICE` (jak w PerkTooltip), gdy jest; inaczej opis Paktu dzielony na
## „; price: …” / „; cena: …” – TODO(Q-206): osobne klucze `PERK_PACT_*_GIVES` / `_PRICE` u Projektanta.
func _gives_price(n: Dictionary) -> Array:
	var desc := CharBits.tr_key(str(n.get("desc_key", "")), n.get("desc_args", {}))
	var pk := str(n.get("name_key", "")).replace("_NAME", "_PRICE")
	if tr(pk) != pk:
		return [desc, CharBits.tr_key(pk, n.get("desc_args", {}))]
	var cut := desc.rfind("; ")
	if cut < 0:
		return [desc, ""]
	var price := desc.substr(cut + 2)
	var colon := price.find(": ")
	if colon >= 0 and colon < 12:
		price = price.substr(colon + 2)
	price = price.substr(0, 1).to_upper() + price.substr(1)
	return [desc.substr(0, cut) + ".", price]


## Tło 640×360 (×3): void, ziarno void-2 (szachownica co 2 px gry w polu 3×3), tarcza 60 kresek wall-seam
## (promień ~720 px ekranu, środek 960×560), winieta ink ditherem przy krawędziach.
func _backdrop() -> ImageTexture:
	var img := Image.create(640, 360, false, Image.FORMAT_RGBA8)
	img.fill(Pal.VOID)
	for y in 360:
		for x in 640:
			if (x + y) % 2 == 0 and (x * 7 + y * 3) % 5 == 0:
				img.set_pixel(x, y, Pal.VOID_2)
	var c := Vector2(320, 187)
	for i in 60:
		var ang := TAU * i / 60.0
		var r0 := 230.0 if i % 5 != 0 else 222.0
		var r := r0
		while r <= 246.0:
			var p := c + Vector2(cos(ang), sin(ang)) * r
			for w in (2 if i % 5 == 0 else 1):
				var q := p + Vector2(-sin(ang), cos(ang)) * w
				if q.x >= 0 and q.y >= 0 and q.x < 640 and q.y < 360:
					img.set_pixel(int(q.x), int(q.y), Pal.WALL_SEAM)
			r += 1.0
	for y in 360:
		for x in 640:
			var e := mini(mini(x, 639 - x) * 2, mini(y, 359 - y) * 3)
			var dense := 0 if e > 150 else (1 if e > 90 else (2 if e > 40 else 3))
			if dense == 0:
				continue
			var on := false
			match dense:
				1:
					on = x % 4 == 0 and y % 4 == 0
				2:
					on = (x + y) % 2 == 0 and y % 2 == 0
				3:
					on = (x + y) % 2 == 0
			if on:
				img.set_pixel(x, y, Pal.INK)
	return ImageTexture.create_from_image(img)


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
	var left := UiBits.hbox(14)
	left.position = Vector2(40, 24)
	left.add_child(CharBits.chip(tr("UI_CIRCLE_FMT").format({"n": CharBits.roman(int(flow.get("circle", 1)))}),
		&"icon_circle", 1))
	left.add_child(CharBits.chip(tr("UI_LIFE_FMT").format({"n": int(meta.get("lives_played", 0)) + 1}), &"", 1,
		false))
	add_child(left)
	var right := UiBits.hbox(14)
	right.add_child(CharBits.chip(tr("UI_PACTS_CARVED_FMT").format({"n": _pacts.size(), "max": total}), &"", 1,
		false))
	right.add_child(CharBits.chip(tr("UI_SCARS_FMT").format({"n": int(meta.get("scars", 0))})))
	add_child(right)
	CharBits.pin(right, Vector2(1, 0), Vector2(-40, 24))


func _build_cards() -> void:
	var n := _pacts.size()
	var w := n * PactCard.CARD.x + maxi(0, n - 1) * 40
	var x0 := roundf((1920 - w) / 2.0)
	for i in n:
		var card := PactCard.make(_pacts[i])
		card.position = Vector2(x0 + i * (PactCard.CARD.x + 40), CARDS_Y)
		card.selected.connect(_choose)
		card.hovered.connect(func(id: String) -> void: _set_say(_say_for(id)))
		add_child(card)
		_cards.append(card)


func _build_actions() -> void:
	var row := UiBits.hbox(28)
	add_child(row)
	_no_btn = Button.new()
	_no_btn.focus_mode = Control.FOCUS_NONE
	_no_btn.custom_minimum_size = Vector2(0, 72)
	_no_btn.text = tr("UI_NO_PACT")
	_no_btn.pressed.connect(func() -> void: _choose("" if _choice == NONE else NONE))
	_no_btn.mouse_entered.connect(func() -> void: _set_say("PACT_SAY_NONE"))
	row.add_child(_no_btn)
	_seal_btn = Button.new()
	_seal_btn.focus_mode = Control.FOCUS_NONE
	_seal_btn.custom_minimum_size = Vector2(0, 72)
	_seal_btn.icon = UiAssets.texture(&"icon_pact_seal_mark")
	_seal_btn.expand_icon = true  # 8×8 → 24×24 (×3, icon_max_width)
	_seal_btn.add_theme_constant_override(&"icon_max_width", 24)
	_seal_btn.add_theme_constant_override(&"h_separation", 14)
	_seal_btn.pressed.connect(_seal)
	row.add_child(_seal_btn)
	CharBits.pin(row, Vector2(0.5, 0), Vector2(0, ACTIONS_Y))


func _build_demon() -> void:
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var av := UiBits.panel(&"PanelAvatar")
	av.size_flags_vertical = Control.SIZE_SHRINK_END
	av.add_child(UiBits.icon(&"demon_portrait", 3))
	row.add_child(av)
	var sp := UiBits.panel(&"PanelSpeech")
	sp.custom_minimum_size = Vector2(0, 0)
	var col := UiBits.vbox(4)
	col.add_child(UiBits.label(tr("HUD_SPEECH_WHO"), &"LabelSpeechWho", Pal.BLOOD))
	_say = UiBits.label("", &"LabelSpeech")
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD
	_say.custom_minimum_size = Vector2(640, 0)
	col.add_child(_say)
	sp.add_child(col)
	row.add_child(sp)
	add_child(row)
	CharBits.pin(row, Vector2(0, 1), Vector2(40, -24))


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
