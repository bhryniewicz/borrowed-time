# Otwieranie Koperty + Drobny Druk (03_ekrany §9, makieta ScreenEnvelopeOpen HD 28.10; spec
# docs/grafika/ekrany/envelope.md; kamień M8 §5, §7): nakładka 1920×1080 nad Piwnicą, piasek STOI (pauza
# `&"envelope"` robi akcja `buy_envelope` / `open_offer` – UI tylko pokazuje `PausedBadge`).
# Scena 1384 px w paski pauzy: demon 132×132 (ramka `scab`) + dymek (`ENV_SAY_<id>`), pod nim `FINE PRINT`, gdy
# demon coś podsuwa; nagłówek (nazwa Koperty 32 + sposób 16 `flesh`); stół 1192×480 (pas desek); Koperta ×3
# `CLICK TO TEAR IT OPEN` → rząd kart `FateCard` 240×344 (odstęp 32) z podpisami 16; uwaga
# `THE ODDS ARE NOT SHOWN · …`; przyciski. Prawy panel 528: HourglassHud, Krew i Dusze, ENVELOPES (`EnvelopeRow`),
# `HAND · n / m`, żetony (`EffectChips`), dopisek perka.
# Tryby (`mode`): `all` (Szara, Czerwona – `REVEAL ALL` · `REROLL ×n` · `TAKE`), `one_of` (Popielata – wybór 1 z 3,
# `PICKED`, reszta płonie; klauzula widoczna przed wyborem), `blind` (Czarna – 1 karta), `all_or_nothing` (Drobny
# Druk – dobra odkryta, zła rewersem z 1–3 pieczęciami, D106: bez rodzaju klątwy; `REFUSE` / `SIGN`).
# Stan `hand_full`: rząd kart Ręki + `NEW`, `HAND IS FULL · PICK ONE TO DISCARD`, `DISCARD`.
# E2/D106: szans i zawartości nie pokazujemy – karta zakryta w sesji niesie tylko `{revealed: false, seals, index}`.
# Stół startuje rozerwany (akcji `tear_envelope` nie ma – Q-151): rozerwanie to sama taśma `env_<id>_open` przy
# otwarciu (klik pomija; „Ogranicz ruch” – bez taśmy). Stany logiki `state`: reveal → pick (Popielata) → ready (TAKE);
# Drobny Druk sign → ready; po TAKE przy pełnej Ręce hand_full (`hand_pending`). Odsłonięcie (obrót + efekt wg
# rzadkości, D108) gra FateCard dopiero, gdy stan pokazuje kartę odkrytą (po `card_revealed`).
# UI tylko czyta stan (`run.envelopes.session`, `shop`, `run.hand`, `available_actions`) i woła GameAPI.decide
# (reveal_card, reveal_all, pick_card, reroll_envelope, take_envelope, sign_fine_print, refuse_fine_print,
# discard_for_hand). Ekran pokazuje/zamyka Piwnica (`screen_opened/closed {id: envelope}`).
class_name EnvelopeOpenScreen
extends Control

const SCENE_W := 1384
const SIDE_W := 528
const TABLE := Rect2(96, 330, 1192, 480)
const TITLE_Y := 262
const CARDS_TOP := 44
const CARD_GAP := 32
const TAG_Y := 360
const NOTE_AT := Vector2(96, 836)
const BTN_Y := 900
const ENV_SCALE := 3
const HOURGLASS := preload("res://scenes/ui/hud/hourglass_hud.tscn")
const BADGE := preload("res://scenes/ui/hud/paused_badge.tscn")

const REFRESH_S := 0.25
const REVEAL_STAGGER_S := 0.2  # REVEAL ALL: karty odwracają się po kolei (każda tak samo – D108)
const TEAR_AT_Y := 138  # Koperta 66×90 ×3 w dole stołu (dół 72 px nad krawędzią)

var session: Dictionary = {}
var _sel := -1  # hand_full: wybrana karta do spalenia (stan UI)
var _prev: Array[Dictionary] = []  # poprzedni stan kart (wykrywanie odsłonięcia / spalenia)
var _layout_key := ""
var _rerolls := 0
var _dirty := true
var _clock := 0.0
var _tear: TextureRect
var _tear_anim := UiAnim.new()
var _deck: Control
var _notes: Array[String] = []

var _line: Label
var _fpo: FinePrintButton
var _title: Label
var _sub: Label
var _table: Control
var _btns: HBoxContainer
var _cards: Array[FateCard] = []
var _side_rows: VBoxContainer
var _hand_head: Label
var _hand_grid: GridContainer
var _chips: EffectChips
var _perk: Label
var _blood: Label
var _souls: Label


func setup(_args: Dictionary) -> void:
	pass


func _process(delta: float) -> void:
	_clock += delta
	if not _dirty and _clock < REFRESH_S:
		return
	_clock = 0.0
	_dirty = false
	refresh()


## Odczyt stanu: sesja stołu, sklep, Ręka (Run.snapshot + available_actions). Pusta sesja – ekran czeka na zamknięcie.
func refresh() -> void:
	if not Run.is_alive:
		return
	var snap := Run.snapshot()
	var env: Dictionary = snap.get("envelopes", {})
	var s: Dictionary = env.get("session", {})
	if s.is_empty():
		return
	var notes: Array[String] = []
	if int(s.get("reroll_left", 0)) > 0 and str(s.get("mode", "")) != "all_or_nothing":
		notes.append(tr("UI_ENV_REROLL_NOTE_FMT").format({"n": int(s["reroll_left"])}))
	if int(env.get("free", 0)) > 0:
		notes.append(tr("UI_FREE_FMT").format({"n": int(env["free"])}))
	show_session(s, {"rows": CardBits.shop_rows(env, GameAPI.available_actions(), str(s.get("envelope", ""))),
		"hand": snap.get("hand", {}), "notes": notes})


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(CardBits.rect(Pal.VOID_2, Vector2.ZERO, Vector2(1920, 1080)))
	var stripes := TextureRect.new()
	stripes.texture = UiAssets.texture(&"theme_9p_stripes_pause")
	stripes.stretch_mode = TextureRect.STRETCH_TILE
	stripes.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stripes.size = Vector2(SCENE_W, 1080)
	stripes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stripes)
	_build_demon()
	var badge := BADGE.instantiate() as Control
	add_child(badge)
	badge.resized.connect(func() -> void: badge.position = Vector2(SCENE_W - 28 - badge.size.x, 28))
	_title = UiBits.label("", &"LabelPlaque")
	_title.uppercase = true
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.position = Vector2(0, TITLE_Y)
	_title.size = Vector2(SCENE_W, 36)
	_title.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_title.add_theme_constant_override(&"shadow_offset_x", 4)
	_title.add_theme_constant_override(&"shadow_offset_y", 4)
	add_child(_title)
	_sub = UiBits.label("", &"LabelLabel", Pal.FLESH)
	_sub.uppercase = true
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.position = Vector2(0, TITLE_Y + 48)
	_sub.size = Vector2(SCENE_W, 20)
	add_child(_sub)
	_build_table()
	var note := UiBits.label(tr("UI_ENV_NOTE"), &"LabelLabel", Pal.FLESH_DARK)
	note.uppercase = true
	note.position = NOTE_AT
	add_child(note)
	_btns = UiBits.hbox(24)
	_btns.position = Vector2(0, BTN_Y)
	_btns.size = Vector2(SCENE_W, 88)
	add_child(_btns)
	_build_side()
	EventBus.currency_changed.connect(func(_p: Dictionary) -> void: _wallet())
	EventBus.envelope_rerolled.connect(func(_p: Dictionary) -> void:
		_rerolls += 1
		_dirty = true)
	for sg: Signal in [EventBus.card_revealed, EventBus.card_picked, EventBus.card_burned, EventBus.fine_print_signed,
			EventBus.hand_full, EventBus.settings_changed]:
		sg.connect(func(_p: Dictionary) -> void: _dirty = true)
	_wallet()


func _build_demon() -> void:
	var av := UiBits.panel(&"PanelAvatar")
	av.position = Vector2(24, 24)
	av.custom_minimum_size = Vector2(132, 132)
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(UiBits.icon(&"demon_portrait", 6))
	av.add_child(c)
	add_child(av)
	var bub := UiBits.panel(&"PanelSpeech")
	bub.position = Vector2(176, 42)
	bub.custom_minimum_size = Vector2(520, 0)
	var col := UiBits.vbox(6)
	var who := UiBits.label(tr("HUD_SPEECH_WHO"), &"LabelSpeechWho")
	who.uppercase = true
	col.add_child(who)
	_line = UiBits.label("", &"LabelSpeech")
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(480, 0)
	col.add_child(_line)
	bub.add_child(col)
	add_child(bub)
	_fpo = FinePrintButton.new()
	add_child(_fpo)  # oferta czekająca w tle (tylko gdy `open_offer` dostępne)
	_fpo.position = Vector2(176, 156)
	_fpo.visible = false


func _build_table() -> void:
	var t := SchemBits.box(Pal.VOID, 4, Vector4.ZERO)
	t.position = TABLE.position
	t.custom_minimum_size = TABLE.size
	add_child(t)
	_table = Control.new()
	_table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_table.position = TABLE.position
	_table.size = TABLE.size
	add_child(_table)
	_deck = Control.new()
	_deck.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deck.size = TABLE.size
	_table.add_child(_deck)
	_tear = TextureRect.new()
	_tear.visible = false
	_tear.mouse_filter = Control.MOUSE_FILTER_STOP
	_tear.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			_end_tear())
	_table.add_child(_tear)
	_tear_anim.target = _tear
	_tear_anim.finished.connect(_end_tear)
	add_child(_tear_anim)
	var inset := Control.new()
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inset.position = TABLE.position + Vector2(4, 4)
	add_child(inset)
	CardBits.outline(inset, TABLE.size - Vector2(8, 8), Pal.PANEL, 4, -4)
	# pas desek u dołu stołu (.eo-table:before): deski `void-2` 64 / spoina `wall-seam` 4, listwa `panel` 4
	var plank_y := TABLE.size.y - 12 - 44
	var planks := Control.new()
	planks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	planks.position = TABLE.position
	planks.clip_contents = true
	planks.size = TABLE.size
	add_child(planks)
	move_child(planks, t.get_index() + 1)
	planks.add_child(CardBits.rect(Pal.PANEL, Vector2(12, plank_y), Vector2(TABLE.size.x - 24, 4)))
	var x := 12.0
	while x < TABLE.size.x - 12:
		var w := minf(64.0, TABLE.size.x - 12 - x)
		planks.add_child(CardBits.rect(Pal.VOID_2, Vector2(x, plank_y + 4), Vector2(w, 40)))
		x += 64.0
		if x < TABLE.size.x - 12:
			planks.add_child(CardBits.rect(Pal.WALL_SEAM, Vector2(x, plank_y + 4), Vector2(4, 40)))
		x += 4.0


func _build_side() -> void:
	var side := PanelContainer.new()
	side.position = Vector2(SCENE_W, 0)
	side.custom_minimum_size = Vector2(SIDE_W + 8, 1080)
	var sb := SchemBits.flat(Pal.VOID, 0, Vector4(28, 24, 28, 28))
	sb.border_width_left = 4
	side.add_theme_stylebox_override(&"panel", sb)
	side.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(side)
	add_child(CardBits.rect(Pal.PANEL, Vector2(SCENE_W + 4, 0), Vector2(3, 1080)))
	var col := UiBits.vbox(16)
	side.add_child(col)
	col.add_child(HOURGLASS.instantiate())
	var wallet := HBoxContainer.new()
	wallet.add_theme_constant_override(&"separation", 10)
	var bl := _wallet_tile(&"icon_blood")
	_blood = bl.get_meta(&"label")
	var so := _wallet_tile(&"icon_soul")
	_souls = so.get_meta(&"label")
	wallet.add_child(bl)
	wallet.add_child(so)
	col.add_child(wallet)
	col.add_child(_head(tr("TAB_ENVELOPES"), tr("UI_ENV_CLICK_BUY")))
	_side_rows = UiBits.vbox(10)
	col.add_child(_side_rows)
	var hh := _head(tr("UI_HAND_SIDE_FMT").format({"n": 0, "m": 2}), tr("UI_HAND_PERK_SLOT"))
	_hand_head = hh.get_child(0) as Label
	col.add_child(hh)
	_hand_grid = GridContainer.new()
	_hand_grid.columns = 2
	_hand_grid.add_theme_constant_override(&"h_separation", 10)
	_hand_grid.add_theme_constant_override(&"v_separation", 10)
	col.add_child(_hand_grid)
	col.add_child(_head(tr("UI_ACTIVE_EFFECTS"), tr("UI_UNDER_HOURGLASS")))
	_chips = EffectChips.new()
	col.add_child(_chips)
	_perk = UiBits.label("", &"LabelLabel", Pal.FLESH_DARK)
	_perk.uppercase = true
	_perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_perk)


func _wallet_tile(icon: StringName) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 3, Vector4(12, 10, 12, 10)))
	var r := UiBits.hbox(10)
	r.alignment = BoxContainer.ALIGNMENT_BEGIN
	r.add_child(UiBits.icon(icon, 2))
	var l := UiBits.label("", &"LabelTitle")
	r.add_child(l)
	p.add_child(r)
	p.set_meta(&"label", l)
	return p


func _head(left: String, right: String) -> HBoxContainer:
	var h := UiBits.hbox(8)
	var a := UiBits.label(left, &"LabelLabel", Pal.FLESH)
	a.uppercase = true
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var b := UiBits.label(right, &"LabelLabel", Pal.BONE_SHADE)
	b.uppercase = true
	h.add_child(b)
	return h


func _wallet() -> void:
	_blood.text = str(Run.blood)
	_souls.text = str(Run.souls)


# ------------------------------------------------------------------------------------------------ sesja


## Sesja stołu (`run.envelopes.session`, API.md §4.6): {envelope, mode, state: reveal|pick|ready|sign|hand_full,
## phase, cards: [{revealed: false, seals, index} | karta odkryta {id, rarity, is_bad, kind, timing, name_key,
## desc_key, desc_args, art_id, chosen, burnt, clause}], picked, reroll_left, say_key, hand_pending {cards [+ new]}}.
## `ctx` – reszta ekranu: {rows (sklep – CardBits.shop_rows), hand (`run.hand`), notes [tekst]}.
func show_session(s: Dictionary, ctx: Dictionary = {}) -> void:
	session = s
	var env := str(s.get("envelope", "grey"))
	var mode := str(s.get("mode", "all"))
	var st := str(s.get("state", "reveal"))
	var cards: Array = s.get("cards", [])
	if st == "hand_full":
		cards = (s.get("hand_pending", {}) as Dictionary).get("cards", [])
	_line.text = CardBits.tr_or(str(s.get("say_key", "")), "")
	_title.text = CardBits.env_name(env, true)
	_sub.text = tr("UI_HAND_FULL") if st == "hand_full" else CardBits.mode_line(mode, cards.size())
	var offer := _listed(&"open_offer")
	_fpo.visible = bool(offer.get("enabled", false))
	var key := "%s|%s|%d|%d" % [env, "hand" if st == "hand_full" else "table", cards.size(), _rerolls]
	if key != _layout_key:
		var first := _layout_key == ""
		_layout_key = key
		_rebuild_table(cards, st)
		if first:
			_start_tear(env)
	_update_cards(mode, cards, st)
	_rebuild_buttons(st, mode)
	_side(ctx)


## Rozerwanie przy otwarciu: taśma `env_<id>_open` (66×90 ×3), karty pojawiają się po niej (klik pomija).
func _start_tear(env: String) -> void:
	var id := StringName("env_%s_open" % env)
	if Settings.reduce_motion or UiAssets.sprite_frames(id) == null:
		return
	_tear.visible = true
	UiAssets.show_art(_tear, _tear_anim, id, ENV_SCALE, UiAssets.frame_size(id, Vector2i(66, 90)))
	_tear.position = Vector2(roundi((TABLE.size.x - _tear.size.x) * 0.5), TEAR_AT_Y)
	_deck.visible = false


func _end_tear() -> void:
	_tear_anim.stop()
	_tear.visible = false
	_deck.visible = true


func _rebuild_table(cards: Array, st: String) -> void:
	UiBits.clear(_deck)
	_cards.clear()
	_prev.clear()
	_sel = -1
	var n := cards.size()
	var w := n * CardBits.CARD.x + maxi(0, n - 1) * CARD_GAP
	var x0 := roundi((TABLE.size.x - w) * 0.5)
	for i in n:
		var c: Dictionary = (cards[i] as Dictionary).duplicate()
		if st == "hand_full":
			c["revealed"] = true
		var fc := FateCard.new()
		fc.position = Vector2(x0 + i * (CardBits.CARD.x + CARD_GAP), CARDS_TOP)
		fc.set_card(c)
		var idx := i
		fc.pressed.connect(func() -> void: _on_card(idx))
		fc.reveal_done.connect(func() -> void: _dirty = true)
		_deck.add_child(fc)
		_cards.append(fc)
		_prev.append(c)


func _update_cards(mode: String, cards: Array, st: String) -> void:
	for t in _deck.get_children():
		if t.has_meta(&"tag"):
			t.queue_free()
	var delay := 0.0
	for i in mini(_cards.size(), cards.size()):
		var c: Dictionary = (cards[i] as Dictionary).duplicate()
		if st == "hand_full":
			c["revealed"] = true
		var fc := _cards[i]
		var was: Dictionary = _prev[i]
		var up := bool(c.get("revealed", false))
		if up and not bool(was.get("revealed", false)):
			fc.reveal(c, delay, int(was.get("seals", 0)))  # obrót + efekt wg prawdziwej rzadkości (D108)
			delay += REVEAL_STAGGER_S
		elif not fc.is_revealing():
			fc.set_card(c)
		var burnt := bool(c.get("burnt", false))
		if burnt and not bool(was.get("burnt", false)):
			fc.burn()
		_prev[i] = c
		var sel := bool(c.get("chosen", false)) or (st == "hand_full" and i == _sel)
		fc.set_state(sel, burnt)
		fc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _clickable(st, c) else Control.CURSOR_ARROW
		var tag := UiBits.label("" if fc.is_revealing() else _tag_text(mode, st, c), &"LabelLabel", Pal.FLESH)
		tag.set_meta(&"tag", true)
		tag.uppercase = true
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.position = Vector2(fc.position.x, CARDS_TOP + TAG_Y)
		tag.size = Vector2(CardBits.CARD.x, 20)
		if up and bool(c.get("is_bad", false)) and st != "hand_full" and not burnt:
			tag.add_theme_color_override(&"font_color", Pal.ALARM)
		elif sel:
			tag.add_theme_color_override(&"font_color", Pal.BONE)
		_deck.add_child(tag)


func _tag_text(mode: String, st: String, c: Dictionary) -> String:
	if st == "hand_full":
		return tr("UI_HAND_NEW") if bool(c.get("new", false)) else tr("UI_HAND_IN")
	if bool(c.get("burnt", false)):
		return tr("UI_CARD_BURNED")
	if not bool(c.get("revealed", false)):
		var seals := int(c.get("seals", 0))
		if seals > 0:
			return tr("UI_CARD_HIDDEN_SEALS_FMT").format({"n": seals})
		return tr("UI_CARD_CLICK_REVEAL") if st == "reveal" else ""
	if bool(c.get("is_bad", false)):
		return tr("UI_CARD_BAD")
	if mode == "one_of":
		if bool(c.get("chosen", false)):
			return tr("UI_CARD_PICKED")
		return tr("UI_CARD_CLICK_PICK") if st == "pick" else ""
	return ""


func _clickable(st: String, c: Dictionary) -> bool:
	match st:
		"hand_full":
			return true
		"reveal":
			return not bool(c.get("revealed", false)) and int(c.get("seals", 0)) == 0
		"pick":
			return bool(c.get("revealed", false)) and not bool(c.get("burnt", false))
	return false


func _on_card(i: int) -> void:
	var st := str(session.get("state", ""))
	if _tear.visible:
		_end_tear()
		return
	if st == "hand_full":
		_sel = i
		_dirty = true
		return
	var cards: Array = session.get("cards", [])
	if i >= cards.size() or not _clickable(st, cards[i]):
		return
	if st == "reveal":
		_act(&"reveal_card", {"index": i})
	elif st == "pick":
		_act(&"pick_card", {"index": i})


func _revealing() -> bool:
	for fc in _cards:
		if fc.is_revealing():
			return true
	return _tear.visible


func _rebuild_buttons(st: String, mode: String) -> void:
	UiBits.clear(_btns)
	match st:
		"sign":
			_btn(tr("UI_REFUSE"), &"ButtonSecondary", &"refuse_fine_print")
			_btn(tr("UI_SIGN"), &"ButtonPrimary", &"sign_fine_print")
		"hand_full":
			_btn(tr("UI_DISCARD"), &"ButtonPrimary", &"discard_for_hand", {"index": _sel}, _sel >= 0)
		_:
			if mode != "all_or_nothing":
				_btn(tr("UI_REVEAL_ALL"), &"ButtonSecondary", &"reveal_all")
				var left := int(session.get("reroll_left", 0))
				if left > 0:
					_btn(tr("UI_REROLL_FMT").format({"n": left}), &"ButtonSecondary", &"reroll_envelope")
			_btn(tr("UI_TAKE_PICKED") if mode == "one_of" else tr("UI_TAKE"), &"ButtonPrimary", &"take_envelope", {},
				not _revealing())


## Przycisk ButtonLg (32, wys. 88, min. 260): `enabled` / `why_disabled` z GameAPI.available_actions (akcja z tymi
## `params`); `ui_ok` – dodatkowy warunek stanu UI (wybrana karta, koniec obrotu). Nieobecna akcja = wyłączony.
func _btn(text: String, variation: StringName, action: StringName, params: Dictionary = {}, ui_ok := true) -> void:
	var b := Button.new()
	b.theme_type_variation = variation
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(260, 88)
	b.add_theme_font_size_override(&"font_size", 32)
	var listed := _listed(action, params)
	b.disabled = not (ui_ok and bool(listed.get("enabled", false)))
	if not listed.is_empty() and not bool(listed.get("enabled", false)):
		b.tooltip_text = CardBits.why_text(str(listed.get("why_disabled", "")))
	b.pressed.connect(func() -> void: _act(action, params))
	_btns.add_child(b)


func _listed(action: StringName, params: Dictionary = {}) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if StringName(str(a.get("id", ""))) != action:
			continue
		var ap: Dictionary = a.get("params", {})
		var same := true
		for k: String in params:
			if ap.has(k) and str(ap[k]) != str(params[k]):
				same = false
		if same:
			return a
	return {}


func _act(id: StringName, params: Dictionary = {}) -> void:
	GameAPI.decide({"id": String(id), "params": params})
	_dirty = true


func _side(ctx: Dictionary) -> void:
	var rows_sig := JSON.stringify(ctx.get("rows", [])) + TranslationServer.get_locale()
	if rows_sig != str(_side_rows.get_meta(&"sig", "")):
		_side_rows.set_meta(&"sig", rows_sig)
		UiBits.clear(_side_rows)
		for r: Dictionary in ctx.get("rows", []):
			var row := EnvelopeRow.new()
			row.set_row(r)
			_side_rows.add_child(row)
	var hand: Dictionary = ctx.get("hand", {})
	var hc: Array = hand.get("cards", [])
	var slots := int(hand.get("slots", 2))
	_hand_head.text = tr("UI_HAND_SIDE_FMT").format({"n": hc.size(), "m": slots})
	var hand_sig := JSON.stringify(hc) + str(slots) + TranslationServer.get_locale()
	if hand_sig != str(_hand_grid.get_meta(&"sig", "")):
		_hand_grid.set_meta(&"sig", hand_sig)
		UiBits.clear(_hand_grid)
		for i in maxi(slots, 2):
			_hand_grid.add_child(_mini_slot(hc[i] if i < hc.size() else {}))
	var notes: Array = ctx.get("notes", [])
	_perk.text = "\n".join(notes)
	_perk.visible = _perk.text != ""


## Mini-slot Ręki 56 px (makieta: karta – ramka `alarm`, pusty – `9p_slot_dashed`).
func _mini_slot(c: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(230, 56)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var has := not c.is_empty()
	if has:
		p.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 3, Vector4(6, 4, 6, 4), Pal.ALARM))
	else:
		var sb := StyleBoxTexture.new()
		sb.texture = UiAssets.texture(&"theme_9p_slot_dashed")
		sb.set_texture_margin_all(3)
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.draw_center = false
		p.add_theme_stylebox_override(&"panel", sb)
	var l := UiBits.label(CardBits.card_name(c) if has else tr("UI_HAND_EMPTY"), &"LabelLabel",
		Pal.BONE if has else Pal.FLESH_DARK)
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	p.add_child(l)
	return p
