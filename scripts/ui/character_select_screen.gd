# Wybór postaci (ScreenCharacterSelect) – układ z 21.12.2026 (życzenie autora): ilustracja wybranej postaci na cały
# ekran (`char_screen_<id>`, CharArtStage), w lewym górnym rogu sztandar nazwy (ScreenBanner – ten sam co Sklep
# i Alembik) z nazwą postaci („THE BUTCHER”…), pod nim tabliczka informacji (opis, plus / minus liczbami, MOC KLASY,
# Maszyna startowa), na dole na środku rząd kamieni postaci
# (CharStoneRow: glif postaci, zablokowana – czarny kamień ze znakiem zapytania) – wybór tylko klikiem w kamień,
# bez strzałek na ekranie. Na zablokowaną postać nie da się wejść (decyzja autora 21.12): najechanie albo klik w
# ciemny kamień pokazuje nad nim tylko podpowiedź „musisz wypełnić cele” z warunkiem; klawiatura ją omija.
# W prawym dolnym rogu tabliczka startu `BEGIN`.
# Zmiana postaci (CharArtStage, CharEnterFx): cięcie przez czerń w motywie postaci, „żywa”
# ilustracja i zasłona po starcie; „Ogranicz ruch” – przenikanie. Treść sztandaru i tabliczki podmienia się w trakcie
# przejścia, gdy ekran jest zakryty. Klawiatura / pad (← → / A D, Enter) zostają. Sygnały
# `character_previewed` i `confirm_fx_started` to haki na dźwięk.
# UI tylko czyta snapshot (`characters[]`, `class_power` {effect, max, chance, mult}) i woła `begin_life {character}`
# (enabled / why_disabled z available_actions).
class_name CharacterSelectScreen
extends Control

signal character_previewed(id: String)  # wybrano kamień (podgląd) – dźwięk postaci
signal confirm_fx_started(id: String)  # ruszyła zasłona po „play life” – dźwięk zatwierdzenia

const MARGIN := 32
const INFO_POS := Vector2(32, 150)
const INFO_W := 520
const INFO_PAD := 20
const INFO_A := 0.86  # krycie tabliczki informacji nad ilustracją
const STONES_BOTTOM := 24
const BEGIN_SIZE := Vector2(440, 75)
const TIP_W := 420
const TIP_GAP := 12.0  # od górnej krawędzi uniesionego kamienia
const SOCKET := Vector2(16, 24)
const SOCKET_GAP := 8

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
	_sel = CharBits.find(_chars, str(args.get("selected", flow.get("selected", ""))))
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
	_stones.press_fx = fx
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
	TutorialHint.tag(_stones, "character_arrows")  # dawne strzałki – krok samouczka wskazuje teraz kamienie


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
	var head := _silk(tr("UI_CHAR_LOCKED_TITLE"), 16, Pal.FLESH)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var goal := _text(_goal_text(i), Pal.BONE, TIP_W - 2 * INFO_PAD)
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


## Tabliczka startu w prawym dolnym rogu (PlaqueButton, D261).
func _build_begin() -> void:
	_begin_btn = PlaqueButton.make("", BEGIN_SIZE, true)
	_begin_btn.name = "BeginLife"
	_begin_btn.focus_mode = Control.FOCUS_NONE
	_begin_btn.pressed.connect(_begin)
	ScreenFit.mark(_begin_btn, &"end", &"end")
	add_child(_begin_btn)
	TutorialHint.tag(_begin_btn, "character_begin")  # samouczek modalny (D250)


func _fill_begin(c: Dictionary) -> void:
	var a := CharBits.action(&"begin_life", "character", str(c.get("id", "")))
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
	_begin_btn.size = _begin_btn.get_combined_minimum_size().max(BEGIN_SIZE) \
		.max(Vector2(_begin_btn.needed_width(), 0))  # rozmiar min. bywa jeszcze sprzed zmiany napisu
	_begin_btn.position = Vector2(1920 - MARGIN, 1080 - MARGIN) - _begin_btn.size


func _can_begin(id: String) -> bool:
	return _unlocked(_sel) and bool(CharBits.action(&"begin_life", "character", id).get("enabled", false))


## Start życia; z CharEnterFx.confirm_fx najpierw zasłona w motywie postaci, decyzja po jej zamknięciu.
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


## Życie nie ruszyło (akcja niedostępna / odrzucona) – zasłona znika i można wybierać dalej.
func _on_curtain_closed(id: String) -> void:
	if _can_begin(id) and _decide_begin(id):
		return
	_curtain.queue_free()
	_curtain = null
	_art.reset_push()


func _decide_begin(id: String) -> bool:
	return bool(GameAPI.decide({"id": "begin_life", "params": {"character": id}}).get("ok", false))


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

## Tabliczka pod sztandarem: `void` z kryciem INFO_A, ramka 3 `ink`, wewnętrzna linia 2 `panel`; szer. INFO_W.
func _build_info() -> void:
	_info = PanelContainer.new()
	_info.name = "Info"
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.anti_aliasing = false
	sb.bg_color = Color(Pal.VOID, INFO_A)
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


## Podmiana treści (sztandar, tabliczka, start) – w połowie przejścia mgły.
func _fill() -> void:
	var c := _cur()
	_banner.set_title(str(c.get("name_key", "")))
	UiBits.clear(_body)
	_fill_body(c)
	_info.reset_size()
	_fill_begin(c)


func _w() -> int:
	return INFO_W - 2 * INFO_PAD


func _gap(h: int) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _hgap(w: int) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(w, 0)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _silk(text: String, size: int, col: Color, shadow := false) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", size)
	l.uppercase = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if shadow:
		CharBits.text_shadow(l, Pal.INK, 3)
	return l


func _text(text: String, col: Color, w: int) -> Label:
	var l := UiBits.label(text, &"LabelBody", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size = Vector2(w, 0)
	return l


func _has_key(key: String) -> bool:
	return TranslationServer.translate(key) != key


## Kreska oddzielająca sekcje: 2 px `panel`.
func _rule() -> Control:
	var r := ColorRect.new()
	r.color = Pal.PANEL
	r.custom_minimum_size = Vector2(0, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Opis „kim jest” (CHAR_<ID>_DESC albo motto), styl gry, plus / minus, MOC KLASY, Maszyna startowa.
func _fill_body(c: Dictionary) -> void:
	var style := str(c.get("style_key", ""))
	if style != "":
		_body.add_child(_silk(tr(style), 16, Pal.FLESH))
		_body.add_child(_gap(8))
	var key := "CHAR_%s_DESC" % str(c.get("id", "")).to_upper()
	var desc := tr(key) if _has_key(key) else tr(str(c.get("motto_key", "")))
	_body.add_child(_text(desc, Pal.BONE_SHADE, _w()))
	_body.add_child(_gap(16))
	_body.add_child(_rule())
	_body.add_child(_gap(14))
	var cid := str(c.get("id", "")).to_upper()
	var any := false
	for kind: String in ["boon", "bane"]:
		if (c.get(kind, []) as Array).is_empty():
			continue
		var kargs: Dictionary = c.get(kind + "_args", {})
		var pre := "UI_CS_%s_%s" % [cid, kind.to_upper()]
		if any:
			_body.add_child(_gap(10))
		any = true
		if _has_key(pre + "_VAL"):
			_body.add_child(_mod_row(kind == "boon", CharBits.tr_key(pre + "_VAL", kargs),
				CharBits.tr_key(pre + "_LBL", kargs),
				CharBits.tr_key(pre + "_SUB", kargs) if _has_key(pre + "_SUB") else ""))
		else:  # brak skrótu – pełne zdanie z danych postaci
			_body.add_child(_mod_wrap(kind == "boon",
				_text(CharBits.tr_key(str(c.get(kind + "_key", "")), kargs), Pal.BONE_SHADE, _w() - 20)))
	if not any:
		_body.add_child(_silk(tr("UI_CS_NO_MODS"), 16, Pal.FLESH))
	_body.add_child(_gap(16))
	_body.add_child(_rule())
	_body.add_child(_gap(14))
	_fill_power(c)


## Wiersz plusa / minusa: pasek 5×32 (`bone-shade` / `scab`), liczba 32 `bone`, nazwa 16 i dopisek Pixelify `flesh`.
func _mod_row(boon: bool, val: String, lbl: String, sub: String) -> Control:
	var row := UiBits.hbox(0)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var stripe := ColorRect.new()
	stripe.color = Pal.BONE_SHADE if boon else Pal.SCAB
	stripe.custom_minimum_size = Vector2(5, 32)
	stripe.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(stripe)
	row.add_child(_hgap(15))
	var v := _silk(val, 32, Pal.BONE, true)
	v.custom_minimum_size = Vector2(160, 0)
	row.add_child(v)
	row.add_child(_hgap(16))
	var col := UiBits.vbox(0)
	col.add_child(_silk(lbl, 16, Pal.BONE_SHADE))
	if sub != "":
		var s := UiBits.label(sub, &"LabelBody", Pal.FLESH)
		s.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		col.add_child(s)
	row.add_child(col)
	return row


func _mod_wrap(boon: bool, t: Label) -> Control:
	var row := UiBits.hbox(15)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var stripe := ColorRect.new()
	stripe.color = Pal.BONE_SHADE if boon else Pal.SCAB
	stripe.custom_minimum_size = Vector2(5, 28)
	stripe.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(stripe)
	row.add_child(t)
	return row


## MOC KLASY: etykieta 16, nazwa 24, opis z liczbami, gniazda ładunku; pod spodem Maszyna startowa (ikona 36).
func _fill_power(c: Dictionary) -> void:
	var cid := str(c.get("id", ""))
	var cp: Dictionary = c.get("class_power", {})
	if not cp.is_empty():
		var ccol: Color = PanelCrest.CLASS_COL.get(StringName(cid), Pal.BONE)
		var k := "UI_CREST_%s" % cid.to_upper()
		_body.add_child(_silk(tr("UI_CS_CLASS_POWER"), 16, Pal.FLESH))
		_body.add_child(_gap(6))
		_body.add_child(_silk(tr(k + "_NAME"), 24, Pal.BONE, true))
		_body.add_child(_gap(6))
		var desc := tr(k + "_DESC").format({"p": roundi(float(cp.get("chance", 0.0)) * 100.0),
			"mult": DB.whole_num(float(cp.get("mult", 2.0)))})
		_body.add_child(_text(desc, Pal.BONE_SHADE, _w()))
		_body.add_child(_gap(8))
		var n := int(cp.get("max", 0))
		_body.add_child(_sockets(n, ccol, tr("UI_CS_CHARGES_FMT").format({"n": n})))
	var mdef := DB.machine(StringName(str(c.get("start_machine", ""))))
	if mdef == null:
		return
	_body.add_child(_gap(14))
	var srow := UiBits.hbox(12)
	srow.alignment = BoxContainer.ALIGNMENT_BEGIN
	srow.add_child(CharBits.machine_icon(mdef, Vector2(36, 36)))
	var sl := _silk(tr("UI_CS_STARTS_WITH_FMT").format({"machine": tr(str(mdef.get("name_key")))}), 16, Pal.FLESH)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	srow.add_child(sl)
	_body.add_child(srow)


## Gniazda ładunku: `n` × 16×24 (`void-deep`, obrys 2 `ink`, wewnętrzna ramka 2 w kolorze klasy), podpis 16 obok.
func _sockets(n: int, col: Color, caption: String) -> Control:
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var s := Control.new()
	s.custom_minimum_size = Vector2(maxf(0.0, n * (SOCKET.x + SOCKET_GAP) - SOCKET_GAP), SOCKET.y)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.draw.connect(func() -> void:
		for i in n:
			var r := Rect2(Vector2(i * (SOCKET.x + SOCKET_GAP), 0), SOCKET)
			s.draw_rect(r, Pal.VOID_DEEP)
			s.draw_rect(r.grow(-1), Pal.INK, false, 2.0)
			s.draw_rect(r.grow(-4), col, false, 2.0))
	row.add_child(s)
	if caption != "":
		var l := _silk(caption, 16, Pal.BONE_SHADE)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
	return row
