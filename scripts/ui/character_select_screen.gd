# Wybór postaci (ScreenCharacterSelect) – układ z 21.12.2026 (życzenie autora): ilustracja wybranej postaci na cały
# ekran (`char_screen_<id>`, CharArtStage), w lewym górnym rogu sztandar nazwy (ScreenBanner – ten sam co Sklep
# i Alembik) z nazwą postaci („THE BUTCHER”…), pod nim tabliczka informacji (CharInfoBody: opis, plus / minus liczbami,
# MOC KLASY), na dole na środku rząd kamieni postaci
# (CharStoneRow: glif postaci, zablokowana – czarny kamień ze znakiem zapytania) – wybór tylko klikiem w kamień,
# bez strzałek na ekranie. Na zablokowaną postać nie da się wejść (decyzja autora 21.12): najechanie albo klik w
# ciemny kamień pokazuje nad nim tylko podpowiedź „musisz wypełnić cele” z warunkiem; klawiatura ją omija.
# W prawym dolnym rogu przycisk startu `BEGIN` (CharBeginButton).
# Zmiana postaci (CharArtStage, CharEnterFx): cięcie przez czerń w motywie postaci, „żywa”
# ilustracja i zasłona po starcie; „Ogranicz ruch” – przenikanie. Treść sztandaru i tabliczki podmienia się w trakcie
# przejścia, gdy ekran jest zakryty. Klawiatura / pad (← → / A D, Enter) zostają. Sygnały
# `character_previewed` i `confirm_fx_started` to haki na dźwięk.
# UI tylko czyta snapshot (`characters[]`, `class_power` {effect, max, chance, mult}) i woła
# `choose_character {character}` → teczki Kręgów (enabled / why_disabled z available_actions).
class_name CharacterSelectScreen
extends Control

signal character_previewed(id: String)  # wybrano kamień (podgląd) – dźwięk postaci
signal confirm_fx_started(id: String)  # ruszyła zasłona po „play life” – dźwięk zatwierdzenia

const MARGIN := 32
const INFO_POS := Vector2(32, 150)
const INFO_W := 520
const INFO_PAD := 20
const STONES_BOTTOM := 24
const BEGIN_SIZE := Vector2(440, 75)
const TIP_W := 420
const TIP_GAP := 12.0  # od górnej krawędzi kamienia

var args: Dictionary = {}
var _chars: Array = []
var _sel := 0
var _snap: Dictionary = {}
var _art: CharArtStage
var _banner: ScreenBanner
var _info: PanelContainer
var _body: VBoxContainer
var _stones: CharStoneRow
var _tip: PanelContainer  # podpowiedź zablokowanej postaci
var _begin_btn: PlaqueButton
var _tut: Label
var _panel_fx: CharEnterPanel
var _curtain: CharEnterCurtain


func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_snap = GameAPI.snapshot()
	_chars = CharBits.characters(_snap)
	var flow: Dictionary = _snap.get("start_flow", {})
	_sel = CharBits.find(_chars, str(args.get("selected", (flow.get("selected", {}) as Dictionary).get("character", ""))))
	if not _unlocked(_sel):
		_sel = _step(1)
	var under := ColorRect.new()
	under.color = Pal.INK
	under.size = Vector2(1920, 1080)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(under)
	_art = CharArtStage.new()
	_art.size = Vector2(1920, 1080)
	add_child(_art)
	TutorialHint.tag(_art, "character_portrait")  # samouczek modalny (D250)
	_banner = ScreenBanner.attach(self, "")
	CharTitleFont.apply(_banner)
	_build_info()
	_build_stones()
	_build_begin()
	_tut = UiBits.label("", &"LabelBody", Pal.BONE_SHADE)
	CharBits.text_shadow(_tut, Pal.INK, 2)
	_tut.position = Vector2(MARGIN, 1080 - MARGIN - 30)
	_tut.size = Vector2(560, 30)
	_tut.clip_text = true
	_tut.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ScreenFit.mark(_tut, &"start", &"end")
	add_child(_tut)
	_panel_fx = CharEnterPanel.new(_banner, _info, _body, INFO_POS.x)
	_art.swapped.connect(_on_swapped)
	EventBus.tutorial_shown.connect(_on_tutorial)
	_art.show_character(str(_cur().get("id", "")), false)
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _cur() -> Dictionary:
	return _chars[_sel] if _sel < _chars.size() else {}


func _unlocked(i: int) -> bool:
	return i >= 0 and i < _chars.size() and bool((_chars[i] as Dictionary).get("unlocked", false))


## Najbliższa odblokowana postać w stronę `dir` (z zawijaniem); brak innej – obecna.
func _step(dir: int) -> int:
	for k in range(1, _chars.size()):
		var i := posmod(_sel + dir * k, _chars.size())
		if _unlocked(i):
			return i
	return _sel


## Wybiera postać `i` (klik w kamień, klawiatura): kamień od razu, ilustracja i treść cięciem. Zablokowana –
## bez zmiany, tylko podpowiedź nad kamieniem.
func pick(i: int) -> void:
	if i < 0 or i >= _chars.size() or _curtain != null:
		return
	if not _unlocked(i):
		_show_tip(i)
		return
	if i == _sel:
		return
	_sel = i
	var fx := CharEnterFx.cuts()
	_stones.select(i)
	var c := _cur()
	if fx:
		_panel_fx.hide_out()
	_art.show_character(str(c.get("id", "")), true)
	character_previewed.emit(str(c.get("id", "")))


## Połowa przejścia: nowa treść; przy cięciu sztandar i tabliczka wjeżdżają z lewej.
func _on_swapped() -> void:
	_fill()
	if _art.busy() and CharEnterFx.cuts():
		_panel_fx.slide_in()
	else:
		_panel_fx.settle()


func _on_tutorial(p: Dictionary) -> void:
	# D250: kwestia modalna idzie przez okno samouczka – bez dubla w wierszu na dole
	if str(p.get("flag", "")) == "FIRST_CHARACTER_SELECT" and not bool(p.get("modal", false)):
		_tut.text = tr(str(p.get("key", "")))


# --- kamienie i start ---

func _build_stones() -> void:
	_stones = CharStoneRow.new()
	_stones.name = "Stones"
	_stones.locked_pickable = false
	var items: Array = []
	for c: Dictionary in _chars:
		items.append({"id": str(c.get("id", "")), "unlocked": bool(c.get("unlocked", false))})
	add_child(_stones)
	_stones.set_items(items, _sel)
	_stones.position = Vector2(roundf((1920.0 - _stones.size.x) * 0.5),
		1080.0 - STONES_BOTTOM - CharStoneRow.row_height())
	_stones.picked.connect(pick)
	_stones.hovered.connect(_show_tip)
	ScreenFit.mark(_stones, &"center", &"end")
	TutorialHint.tag(_stones, "character_thumbs")  # samouczek modalny (D250): wybór postaci


## Podpowiedź nad kamieniem zablokowanej postaci `i` („musisz wypełnić cele” + warunek); inny indeks – chowa.
func _show_tip(i: int) -> void:
	if _tip != null:
		_tip.queue_free()
		_tip = null
	if i < 0 or i >= _chars.size() or _unlocked(i):
		return
	_tip = PanelContainer.new()
	_tip.name = "LockedTip"
	_tip.theme_type_variation = &"PanelContainer"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.custom_minimum_size = Vector2(TIP_W, 0)
	var col := UiBits.vbox(8)
	var head := CharInfoBody.silk(tr("UI_CHAR_LOCKED_TITLE"), 16, Pal.FLESH)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var goal := CharInfoBody.text(_goal_text(i), Pal.BONE, TIP_W - 2 * INFO_PAD)
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(goal)
	_tip.add_child(col)
	_stones.add_child(_tip)
	_place_tip(i)
	_place_tip.call_deferred(i)  # wysokość znana dopiero po zawinięciu tekstu


## Dół podpowiedzi TIP_GAP nad kamieniem, środek nad jego środkiem.
func _place_tip(i: int) -> void:
	if _tip == null:
		return
	_tip.reset_size()
	var t := _stones.tiles()[i]
	_tip.position = Vector2(t.position.x + t.size.x * 0.5 - _tip.size.x * 0.5, -TIP_GAP - _tip.size.y).round()


## Warunek odblokowania ze snapshotu (`unlock_hint` {key, args, name_args {pole: klucz tr()}}).
func _goal_text(i: int) -> String:
	var hint: Dictionary = (_chars[i] as Dictionary).get("unlock_hint", {})
	var fmt: Dictionary = (hint.get("args", {}) as Dictionary).duplicate()
	var names: Dictionary = hint.get("name_args", {})
	for k: String in names:
		fmt[k] = tr(str(names[k]))
	return tr(str(hint.get("key", ""))).format(fmt)


## Przycisk startu w prawym dolnym rogu (CharBeginButton; styl 0 – żelazna tabliczka).
func _build_begin() -> void:
	_begin_btn = CharBeginButton.create(BEGIN_SIZE)
	_begin_btn.name = "BeginLife"
	_begin_btn.focus_mode = Control.FOCUS_NONE
	_begin_btn.pressed.connect(_begin)
	ScreenFit.mark(_begin_btn, &"end", &"end")
	add_child(_begin_btn)
	TutorialHint.tag(_begin_btn, "character_begin")  # samouczek modalny (D250)


func _fill_begin(c: Dictionary) -> void:
	var a := CharBits.action(&"choose_character", "character", str(c.get("id", "")))
	var on := bool(a.get("enabled", false))
	var why := tr("WHY_%s" % str(a.get("why_disabled", "locked")).to_upper())
	if on:
		_begin_btn.text = tr("UI_BEGIN")
	else:
		_begin_btn.text = why
	_begin_btn.disabled = not on
	_begin_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
	_begin_btn.tooltip_text = "" if on else why
	# tabliczka poszerza się pod dłuższy napis – przyklejona prawym brzegiem
	CharBeginButton.set_character(_begin_btn, str(c.get("id", "")))
	_begin_btn.size = _begin_btn.get_combined_minimum_size().max(CharBeginButton.rest_size(BEGIN_SIZE)) \
		.max(Vector2(_begin_btn.needed_width(), 0))  # rozmiar min. bywa jeszcze sprzed zmiany napisu
	_begin_btn.position = Vector2(1920 - MARGIN, 1080 - MARGIN) - _begin_btn.size


func _can_begin(id: String) -> bool:
	return _unlocked(_sel) and bool(CharBits.action(&"choose_character", "character", id).get("enabled", false))


## Zatwierdzenie postaci; z CharEnterFx.confirm_fx najpierw zasłona w motywie postaci, decyzja po jej zamknięciu.
func _begin() -> void:
	var id := str(_cur().get("id", ""))
	if _curtain != null or not _can_begin(id):
		return
	if not CharEnterFx.confirm_fx:
		_decide_begin(id)
		return
	_curtain = CharEnterCurtain.new()
	add_child(_curtain)
	_curtain.finished.connect(_on_curtain_closed.bind(id))
	if not Settings.reduce_motion:
		_art.push_in(CharEnterCurtain.DUR_S)
	_curtain.play(id)
	confirm_fx_started.emit(id)


## Bez przejścia dalej (akcja niedostępna / odrzucona) – zasłona znika i można wybierać dalej.
func _on_curtain_closed(id: String) -> void:
	if _can_begin(id) and _decide_begin(id):
		return
	_curtain.queue_free()
	_curtain = null
	_art.reset_push()


func _decide_begin(id: String) -> bool:
	return bool(GameAPI.decide({"id": "choose_character", "params": {"character": id}}).get("ok", false))


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo() or not event.is_pressed():
		return
	if _curtain != null:  # zasłona: dowolny klawisz albo przycisk pomija
		if event is InputEventKey or event is InputEventJoypadButton:
			_curtain.skip()
			get_viewport().set_input_as_handled()
		return
	var k := event as InputEventKey
	if k != null:
		match k.keycode:
			KEY_LEFT, KEY_A, KEY_Q:
				pick(_step(-1))
			KEY_RIGHT, KEY_D, KEY_E:
				pick(_step(1))
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_begin()
			_:
				return
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		if event.is_action_pressed(&"ui_left"):
			pick(_step(-1))
		elif event.is_action_pressed(&"ui_right"):
			pick(_step(1))
		elif event.is_action_pressed(&"ui_accept"):
			_begin()
		else:
			return
		get_viewport().set_input_as_handled()


# --- sztandar i tabliczka informacji ---

## Tabliczka pod sztandarem: pełne `void` (żywa ilustracja nie prześwituje – tło stoi), ramka 3 `ink`; szer. INFO_W.
func _build_info() -> void:
	_info = PanelContainer.new()
	_info.name = "Info"
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.anti_aliasing = false
	sb.bg_color = Pal.VOID
	sb.border_color = Pal.INK
	sb.set_border_width_all(3)
	sb.set_content_margin_all(INFO_PAD)
	_info.add_theme_stylebox_override(&"panel", sb)
	_info.position = INFO_POS
	_info.custom_minimum_size = Vector2(INFO_W, 0)
	_body = UiBits.vbox(0)
	_body.custom_minimum_size = Vector2(INFO_W - 2 * INFO_PAD, 0)
	_info.add_child(_body)
	ScreenFit.mark(_info, &"start", &"start")
	add_child(_info)
	TutorialHint.tag(_info, "character_info")  # samouczek modalny (D250)


## Podmiana treści (sztandar, tabliczka, start) – w połowie przejścia.
func _fill() -> void:
	var c := _cur()
	_banner.set_title(str(c.get("name_key", "")))
	UiBits.clear(_body)
	CharInfoBody.fill(_body, c, INFO_W - 2 * INFO_PAD)
	_info.reset_size()
	_fill_begin(c)
