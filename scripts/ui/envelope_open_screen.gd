# Otwieranie Koperty + Drobny Druk – układ v3 (D179, wzorzec flow/08-envelopes, 09-envelope-cards, full/envelope-*;
# spec docs/grafika/ekrany/envelope.md; kamień M8 §5, §7): nakładka 1920×1080 nad Piwnicą, piasek STOI (pauza
# `&"envelope"` robi akcja `buy_envelope` / `open_offer` – UI tylko pokazuje stan). Tło: paski pauzy (autor, D179).
# Górny pasek 104: `BACK TO THE CELLAR` (sesji nie da się porzucić – BACK_NEEDS_TAKE), tytuł `ENVELOPES` + podpis
# (`RED · 3 CARDS`), zasoby (Krew, Dusze, Złom, gniazda) i `PAUSED m:ss`. Rama 36,140 → 1508,966: lewa kolumna 426 –
# demon w kotarze (wycinek `bg_counter` + taśma `demon_counter_idle/talk`), dymek (`say_key`), Koperta: zamknięta =
# wachlarz rewersów, rozerwana = taśma `env_<id>_open` (ostatnia klatka = Koperta z kartami); środek – `TIME
# PAUSED` (+ `FINE PRINT`, gdy demon coś podsuwa), stół 986×484: zamknięta Koperta 384×268 `CLICK TO TEAR IT OPEN`
# (Czarna – taśma `env_black_idle`) → rząd `FateCard` 240×344 (odstęp 40) z podpisem rzadkości (`3 RARE`) po
# odkryciu; uwaga `THE ODDS ARE NOT SHOWN · …`, przyciski, legenda rzadkości. Prawa kolumna: ENVELOPES
# (`EnvelopeRow`), `HAND · n / m`, żetony (`EffectChips`), dopiski. Na dole podpowiedzi klawiszy.
# Klawisze (API.md §4.6): SPACE → tear_envelope (closed) / reveal_all (reveal) / take_envelope (ready, pick);
# R → reroll_envelope (gdy enabled); ESC → open_menu (menu pauzy; sesji nie porzuca).
# Tryby (`mode`): `all` (Szara, Czerwona), `one_of` (Popielata – wybór 1 z 3, reszta płonie), `blind` (Czarna),
# `all_or_nothing` (Drobny Druk – dobra odkryta, zła rewersem z pieczęciami, D106; `REFUSE` / `SIGN`).
# Stan `hand_full`: rząd kart Ręki + `NEW`, `DISCARD`. E2/D106: szans i zawartości nie pokazujemy – karta zakryta
# niesie tylko `{revealed: false, seals, index}`; rzadkość (podpis) dopiero po odsłonięciu.
# UI tylko czyta stan (`run.envelopes.session`, `shop`, `run.hand`, `available_actions`) i woła GameAPI.decide.
class_name EnvelopeOpenScreen
extends Control

const TOP_H := 104
const FRAME := Rect2(36, 140, 1472, 826)
const LEFT := Rect2(52, 156, 426, 790)
const DEMON_BOX := Rect2(55, 159, 420, 428)  # wycinek kotary (w kolumnie)
const DEMON_CROP := Rect2(388, 0, 640, 652)  # obszar `bg_counter` (1416×960) z łukiem i kotarą
const DEMON_FIG := Vector2(426, 460)  # taśma demona 237×256 ×1,8
const SAY_AT := Vector2(68, 598)  # x dymka; y – dół przy krawędzi kadru demona (_place_say)
const ENV_LEFT := Rect2(166, 604, 198, 270)  # rozerwana Koperta (taśma 132×180 ×1,5)
const FAN_CENTER := Vector2(265, 748)
const FAN_CARD := Vector2(112, 160)
const LEFT_NAME_Y := 888
const HEAD_Y := 166
const TABLE := Rect2(504, 262, 986, 484)
const ENV_CLOSED := Vector2(384, 268)  # Koperta 132×92 ×2,91 (wzorzec)
const ENV_CLOSED_Y := 72
const CARDS_TOP := 20
const CARD_GAP := 40
const TAG_Y := 356
const NOTE_Y := 768
const BTN_Y := 800
const BTN := Vector2(256, 64)
const LEGEND := Rect2(504, 878, 986, 68)
const SIDE := Rect2(1530, 140, 358, 860)
const KEYS_AT := Vector2(36, 1014)
## Przycisk BACK TO THE CELLAR: true – widoczny, zablokowany do zabrania kart (rekomendacja Reżysera, autor
## potwierdza); karty zabrane = koniec sesji = ekran sam się zamyka. false – przycisk ukryty.
const BACK_NEEDS_TAKE := true
const BADGE := preload("res://scenes/ui/hud/paused_badge.tscn")

const REFRESH_S := 0.25
const REVEAL_STAGGER_S := 0.2  # REVEAL ALL: karty odwracają się po kolei (każda tak samo – D108)

var session: Dictionary = {}
var _sel := -1  # hand_full: wybrana karta do spalenia (stan UI)
var _prev: Array[Dictionary] = []
var _layout_key := ""
var _left_key := ""
var _rerolls := 0
var _dirty := true
var _clock := 0.0

var _top_sub: Label
var _res: HBoxContainer
var _demon: TextureRect
var _demon_anim := UiAnim.new()
var _demon_bg: TextureRect
var _say: PanelContainer
var _line: Label
var _left_env: Control
var _left_anim := UiAnim.new()
var _left_tex: TextureRect
var _left_name: Label
var _left_sub: Label
var _fpo: FinePrintButton
var _badge: Control
var _table: Control
var _closed: Control
var _closed_env: TextureRect
var _closed_anim := UiAnim.new()
var _closed_sub: Label
var _deck: Control
var _note: Label
var _btns: HBoxContainer
var _cards: Array[FateCard] = []
var _side_rows: VBoxContainer
var _hand_head: Label
var _hand_grid: GridContainer
var _chips: EffectChips
var _perk: Label
var _keys: HBoxContainer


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
	_top(snap)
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
	if size.x < 1.0:
		size = get_viewport_rect().size  # TopLayer Piwnicy to Control bez rozmiaru – ekran musi łapać mysz w całości
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := CardBits.rect(Pal.VOID_2, Vector2.ZERO, Vector2(1920, 1080))
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var stripes := TextureRect.new()
	stripes.texture = UiAssets.texture(&"theme_9p_stripes_pause")
	stripes.stretch_mode = TextureRect.STRETCH_TILE
	stripes.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stripes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stripes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stripes)
	_build_top_bar()
	_build_frame()
	_build_left()
	_build_center()
	_build_side()
	_keys = UiBits.hbox(24)
	_keys.alignment = BoxContainer.ALIGNMENT_BEGIN
	_keys.position = KEYS_AT
	add_child(_keys)
	EventBus.envelope_rerolled.connect(func(_p: Dictionary) -> void:
		_rerolls += 1
		_dirty = true)
	for sg: Signal in [EventBus.card_revealed, EventBus.card_picked, EventBus.card_burned, EventBus.fine_print_signed,
			EventBus.hand_full, EventBus.currency_changed]:
		sg.connect(func(_p: Dictionary) -> void: _dirty = true)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void:
		_apply_demon()  # wariant krwi tła (F4)
		_left_key = ""
		_dirty = true)
	EventBus.envelope_torn.connect(func(_p: Dictionary) -> void:
		_dirty = true)
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


# ------------------------------------------------------------------------------------------------ budowa


func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = TOP_H
	var sb := SchemBits.flat(Pal.VOID_2, 0, Vector4(36, 0, 32, 0))
	sb.border_width_bottom = 4
	sb.border_color = Pal.INK
	bar.add_theme_stylebox_override(&"panel", sb)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bar)
	var row := UiBits.hbox(28)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	bar.add_child(row)
	if BACK_NEEDS_TAKE:
		var back := PlaqueButton.make("‹ " + tr("UI_BACK"), Vector2(360, 64))
		back.focus_mode = Control.FOCUS_NONE
		back.disabled = true  # sesja trwa do TAKE / REFUSE – zabranie kart zamyka ekran (API.md §4.6)
		back.tooltip_text = tr("UI_ENV_BACK_LOCKED")
		back.mouse_filter = Control.MOUSE_FILTER_STOP
		back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(back)
	var title := UiBits.label(tr("TAB_ENVELOPES"), &"LabelPlaque")
	title.uppercase = true
	title.add_theme_font_size_override(&"font_size", 40)
	title.add_theme_color_override(&"font_shadow_color", Pal.INK)
	title.add_theme_constant_override(&"shadow_offset_x", 4)
	title.add_theme_constant_override(&"shadow_offset_y", 4)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	_top_sub = UiBits.label("", &"LabelLabel", Pal.FLESH_DARK)
	_top_sub.uppercase = true
	_top_sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_sub.clip_text = true
	row.add_child(_top_sub)
	_res = UiBits.hbox(12)
	_res.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_res)


func _build_frame() -> void:
	var f := SchemBits.box(Pal.VOID, 4, Vector4.ZERO, Pal.PANEL)
	f.position = FRAME.position
	f.custom_minimum_size = FRAME.size
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	add_child(CardBits.rect(Pal.INK, FRAME.position + Vector2(6, FRAME.size.y), Vector2(FRAME.size.x, 6)))
	add_child(CardBits.rect(Pal.INK, FRAME.position + Vector2(FRAME.size.x, 6), Vector2(6, FRAME.size.y)))


func _build_left() -> void:
	var col := SchemBits.box(Pal.VOID_2, 3, Vector4.ZERO, Pal.PANEL)
	col.position = LEFT.position
	col.custom_minimum_size = LEFT.size
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	# demon w kotarze: wycinek tła Lady (`bg_counter`, wariant krwi) + taśma demona, przycięte do kadru
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = DEMON_BOX.position
	clip.size = DEMON_BOX.size
	add_child(clip)
	_demon_bg = TextureRect.new()
	_demon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_demon_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_demon_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_demon_bg.size = DEMON_BOX.size
	clip.add_child(_demon_bg)
	_demon = TextureRect.new()
	_demon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_demon)
	_demon_anim.target = _demon
	add_child(_demon_anim)
	add_child(CardBits.rect(Pal.PANEL, Vector2(LEFT.position.x, DEMON_BOX.end.y), Vector2(LEFT.size.x, 3)))
	_say = UiBits.panel(&"PanelSpeech")
	_say.position = SAY_AT
	_say.custom_minimum_size = Vector2(LEFT.size.x - 32, 0)
	var sc := UiBits.vbox(4)
	var who := UiBits.label(tr("HUD_SPEECH_WHO"), &"LabelSpeechWho")
	who.uppercase = true
	sc.add_child(who)
	_line = UiBits.label("", &"LabelSpeech")
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(LEFT.size.x - 64, 0)
	sc.add_child(_line)
	_say.add_child(sc)
	add_child(_say)
	_say.resized.connect(_place_say)
	_left_env = Control.new()
	_left_env.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_left_env)
	_left_tex = TextureRect.new()
	_left_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_left_tex)
	_left_anim.target = _left_tex
	add_child(_left_anim)
	_left_name = _centered(Pal.FLESH, Vector2(LEFT.position.x, LEFT_NAME_Y), LEFT.size.x)
	_left_sub = _centered(Pal.BONE_SHADE, Vector2(LEFT.position.x, LEFT_NAME_Y + 24), LEFT.size.x)
	_apply_demon()


## Dymek demona przy dolnej krawędzi kadru kotary (rośnie w górę – nie zasłania Koperty pod spodem).
func _place_say() -> void:
	_say.reset_size()
	_say.position = Vector2(SAY_AT.x, DEMON_BOX.end.y - 14 - _say.size.y)


func _build_center() -> void:
	var head := UiBits.hbox(16)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	head.position = Vector2(TABLE.position.x, HEAD_Y)
	add_child(head)
	_fpo = FinePrintButton.new()
	head.add_child(_fpo)  # oferta czekająca w tle (tylko gdy `open_offer` dostępne)
	_fpo.visible = false
	_badge = BADGE.instantiate() as Control
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_badge)
	var t := SchemBits.box(Pal.VOID, 4, Vector4.ZERO, Pal.INK)
	t.position = TABLE.position
	t.custom_minimum_size = TABLE.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	var inset := Control.new()
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inset.position = TABLE.position + Vector2(4, 4)
	add_child(inset)
	CardBits.outline(inset, TABLE.size - Vector2(8, 8), Pal.PANEL, 3, -4)
	# pas desek u dołu stołu: deski `void-2` 64 / spoina `wall-seam` 4, listwa `panel` 4
	var plank_y := TABLE.size.y - 12 - 44
	var planks := Control.new()
	planks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	planks.position = TABLE.position
	planks.clip_contents = true
	planks.size = TABLE.size
	add_child(planks)
	planks.add_child(CardBits.rect(Pal.PANEL, Vector2(12, plank_y), Vector2(TABLE.size.x - 24, 4)))
	var x := 12.0
	while x < TABLE.size.x - 12:
		var w := minf(64.0, TABLE.size.x - 12 - x)
		planks.add_child(CardBits.rect(Pal.VOID_2, Vector2(x, plank_y + 4), Vector2(w, 40)))
		x += 64.0
		if x < TABLE.size.x - 12:
			planks.add_child(CardBits.rect(Pal.WALL_SEAM, Vector2(x, plank_y + 4), Vector2(4, 40)))
		x += 4.0
	_table = Control.new()
	_table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_table.position = TABLE.position
	_table.size = TABLE.size
	add_child(_table)
	TutorialHint.tag(_table, "envelope_table")  # samouczek modalny (D250)
	_deck = Control.new()
	_deck.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deck.size = TABLE.size
	_table.add_child(_deck)
	# zamknięta Koperta (stan `closed`): klik = tear_envelope
	_closed = Control.new()
	_closed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_closed.size = TABLE.size
	_closed.visible = false
	_table.add_child(_closed)
	_closed_env = TextureRect.new()
	_closed_env.mouse_filter = Control.MOUSE_FILTER_STOP
	_closed_env.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_closed_env.position = Vector2(roundi((TABLE.size.x - ENV_CLOSED.x) * 0.5), ENV_CLOSED_Y)
	RoomBits.clickable(_closed_env, func() -> void: _act(&"tear_envelope"))
	_closed.add_child(_closed_env)
	TutorialHint.tag(_closed_env, "envelope_closed")  # samouczek modalny (D250)
	_closed_anim.target = _closed_env
	add_child(_closed_anim)
	var cl := UiBits.label(tr("UI_ENV_CLICK_TEAR"), &"LabelTitle")
	cl.uppercase = true
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.position = Vector2(0, ENV_CLOSED_Y + ENV_CLOSED.y + 22)
	cl.size = Vector2(TABLE.size.x, 28)
	_closed.add_child(cl)
	_closed_sub = UiBits.label("", &"LabelLabel", Pal.FLESH_DARK)
	_closed_sub.uppercase = true
	_closed_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_closed_sub.position = Vector2(0, ENV_CLOSED_Y + ENV_CLOSED.y + 56)
	_closed_sub.size = Vector2(TABLE.size.x, 20)
	_closed.add_child(_closed_sub)
	_note = UiBits.label(tr("UI_ENV_NOTE"), &"LabelLabel", Pal.FLESH_DARK)
	_note.uppercase = true
	_note.position = Vector2(TABLE.position.x, NOTE_Y)
	add_child(_note)
	_btns = UiBits.hbox(24)
	_btns.position = Vector2(TABLE.position.x, BTN_Y)
	_btns.size = Vector2(TABLE.size.x, BTN.y)
	add_child(_btns)
	TutorialHint.tag(_btns, "envelope_buttons")  # samouczek modalny (D250)
	_build_legend()


## Legenda rzadkości (tylko kolory ramek – reguła, nie szanse; D106): `RARITY ■1 … ■7 ■ BAD · CRACKED FRAME`.
func _build_legend() -> void:
	var p := SchemBits.box(Pal.VOID, 4, Vector4(16, 0, 16, 0), Pal.INK)
	p.position = LEGEND.position
	p.custom_minimum_size = LEGEND.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	var inset := Control.new()
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inset.position = LEGEND.position + Vector2(4, 4)
	add_child(inset)
	CardBits.outline(inset, LEGEND.size - Vector2(8, 8), Pal.PANEL, 3, -4)
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var a := UiBits.label(tr("UI_RARITY_LEGEND"), &"LabelLabel", Pal.BONE_SHADE)
	a.uppercase = true
	row.add_child(a)
	for r in range(1, 8):
		var g := UiBits.hbox(6)
		g.add_child(_square(Pal.RARITY_FRAME[r]))
		g.add_child(UiBits.label(str(r), &"LabelLabel", Pal.BONE_SHADE))
		row.add_child(g)
	var b := UiBits.hbox(6)
	b.add_child(_square(Pal.VOID, Pal.ALARM))
	var bl := UiBits.label(tr("UI_RARITY_LEGEND_BAD"), &"LabelLabel", Pal.BONE_SHADE)
	bl.uppercase = true
	b.add_child(bl)
	row.add_child(b)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(sp)
	var h := UiBits.label(tr("UI_RARITY_LEGEND_HIDDEN"), &"LabelLabel", Pal.FLESH_DARK)
	h.uppercase = true
	row.add_child(h)
	p.add_child(row)


## Kwadrat 12×12 z obrysem 2 (`ink` albo `edge`) – legenda i podpis rzadkości.
func _square(fill: Color, edge := Pal.INK) -> Control:
	var o := ColorRect.new()
	o.color = edge
	o.custom_minimum_size = Vector2(12, 12)
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var i := ColorRect.new()
	i.color = fill
	i.position = Vector2(2, 2)
	i.size = Vector2(8, 8)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.add_child(i)
	return o


func _build_side() -> void:
	var col := UiBits.vbox(14)
	col.position = SIDE.position + Vector2(0, 4)
	col.custom_minimum_size = Vector2(SIDE.size.x, 0)
	col.size = Vector2(SIDE.size.x, 0)
	add_child(col)
	var eh := _head(tr("TAB_ENVELOPES"), tr("UI_ENV_CLICK_BUY"))
	(eh.get_child(0) as Label).add_theme_font_size_override(&"font_size", 24)
	(eh.get_child(0) as Label).add_theme_color_override(&"font_color", Pal.BONE)
	col.add_child(eh)
	_side_rows = UiBits.vbox(14)
	col.add_child(_side_rows)
	var hh := _head(tr("UI_HAND_SIDE_FMT").format({"n": 0, "m": 2}), tr("UI_HAND_PERK_SLOT"))
	_hand_head = hh.get_child(0) as Label
	col.add_child(hh)
	_hand_grid = GridContainer.new()
	_hand_grid.columns = 2
	_hand_grid.add_theme_constant_override(&"h_separation", 14)
	_hand_grid.add_theme_constant_override(&"v_separation", 10)
	col.add_child(_hand_grid)
	TutorialHint.tag(_hand_grid, "envelope_hand")  # samouczek modalny (D250)
	var fx := UiBits.vbox(4)
	for k in ["UI_ACTIVE_EFFECTS", "UI_UNDER_HOURGLASS"]:
		var l := UiBits.label(tr(k), &"LabelLabel", Pal.FLESH)
		l.uppercase = true
		fx.add_child(l)
	col.add_child(fx)
	_chips = EffectChips.new()
	col.add_child(_chips)
	_perk = UiBits.label("", &"LabelLabel", Pal.FLESH_DARK)
	_perk.uppercase = true
	_perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_perk.custom_minimum_size = Vector2(SIDE.size.x, 0)
	col.add_child(_perk)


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


func _centered(color: Color, at: Vector2, w: float) -> Label:
	var l := UiBits.label("", &"LabelLabel", color)
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = at
	l.size = Vector2(w, 20)
	add_child(l)
	return l


## Demon w kotarze: tło Lady (wariant krwi, F4) i taśma (mówi – `talk`, inaczej `idle`; brak – popiersie).
func _apply_demon(talking := false) -> void:
	var src := UiAssets.texture(UiAssets.blood_variant(&"bg_counter"))
	var at := AtlasTexture.new()
	at.atlas = src
	var k := Vector2(src.get_size()) / Vector2(1416, 960)
	at.region = Rect2(DEMON_CROP.position * k, DEMON_CROP.size * k)
	_demon_bg.texture = at
	UiAssets.linear(_demon_bg)
	var id := UiAssets.blood_variant(&"demon_counter_talk" if talking else &"demon_counter_idle")  # F4 (Q-252)
	if not UiAssets.show_in(_demon, _demon_anim, id, DEMON_FIG):
		UiAssets.fit(_demon, &"demon_counter_centre", DEMON_FIG)
	_demon.position = Vector2(roundi((DEMON_BOX.size.x - DEMON_FIG.x) * 0.5), 16)


# ------------------------------------------------------------------------------------------------ górny pasek


func _top(snap: Dictionary) -> void:
	var sig := "%d|%d|%d|%d|%d|%d|%s" % [Run.blood, Run.souls, Run.scrap, Run.slots_used, Run.slots_total,
		Run.sand_ticks, TranslationServer.get_locale()]
	if sig == str(_res.get_meta(&"sig", "")):
		return
	_res.set_meta(&"sig", sig)
	UiBits.clear(_res)
	_res.add_child(SchemBits.res_box(&"icon_blood", str(int(snap.get("blood", Run.blood)))))
	_res.add_child(SchemBits.res_box(&"icon_soul", str(int(snap.get("souls", Run.souls)))))
	_res.add_child(SchemBits.res_box(&"icon_scrap", str(int(snap.get("scrap", Run.scrap)))))
	_res.add_child(SchemBits.res_box(&"icon_slot", tr("UI_ENV_SLOTS_FMT").format(
		{"used": Run.slots_used, "total": Run.slots_total})))
	var p := SchemBits.box(Pal.VOID, 3, Vector4(14, 6, 14, 6), Pal.BONE)
	var r := UiBits.hbox(10)
	r.add_child(UiBits.icon(&"ui_hourglass_small", 2))
	r.add_child(UiBits.label(Hourglass.format_mmss(Run.sand_ticks), &"LabelTitle"))  # D237: bez `PAUSED`
	p.add_child(r)
	_res.add_child(p)


# ------------------------------------------------------------------------------------------------ sesja


## Sesja stołu (`run.envelopes.session`, API.md §4.6): {envelope, mode, state: closed|reveal|pick|ready|sign|
## hand_full, phase: closed|torn|hand_full, cards: [{revealed: false, seals, index} | karta odkryta {id, rarity,
## is_bad, kind, timing, name_key, desc_key, desc_args, art_id, chosen, burnt, clause}], picked, reroll_left, say_key,
## hand_pending {cards [+ new]}}. `ctx` – reszta ekranu: {rows (CardBits.shop_rows), hand (`run.hand`), notes}.
func show_session(s: Dictionary, ctx: Dictionary = {}) -> void:
	session = s
	var env := str(s.get("envelope", "grey"))
	var mode := str(s.get("mode", "all"))
	var st := str(s.get("state", "reveal"))
	var cards: Array = s.get("cards", [])
	if st == "hand_full":
		cards = (s.get("hand_pending", {}) as Dictionary).get("cards", [])
	_line.text = CardBits.tr_or(str(s.get("say_key", "")), "")
	_say.visible = _line.text != ""
	_place_say.call_deferred()
	_top_sub.text = "%s · %s" % [CardBits.env_name(env), CardBits.row_line(mode, (s.get("cards", []) as Array).size())]
	_note.text = tr("UI_HAND_FULL") if st == "hand_full" else tr("UI_ENV_NOTE")
	_fpo.visible = bool(_listed(&"open_offer").get("enabled", false))
	_closed.visible = st == "closed"
	_deck.visible = st != "closed"
	var key := "%s|%s|%d|%d" % [env, "hand" if st == "hand_full" else "table", cards.size(), _rerolls]
	if st != "closed" and key != _layout_key:
		_layout_key = key
		_rebuild_table(cards, st)
	if st == "closed":
		_show_closed(env, cards.size())
	else:
		_update_cards(mode, cards, st)
	_left(env, mode, st, cards.size())
	_rebuild_buttons(st, mode)
	_rebuild_keys(st)
	_side(ctx)


func _show_closed(env: String, n: int) -> void:
	if str(_closed_env.get_meta(&"env", "")) != env:
		_closed_env.set_meta(&"env", env)
		var idle := StringName("env_%s_idle" % env)  # Czarna: oko mruga (taśma Animatora)
		if UiAssets.sprite_frames(idle) == null or not UiAssets.show_in(_closed_env, _closed_anim, idle, ENV_CLOSED):
			_closed_anim.stop()
			CardBits.fit(_closed_env, StringName("env_%s" % env), ENV_CLOSED)
	_closed_sub.text = tr("UI_ENV_INSIDE_ONE") if n == 1 else tr("UI_ENV_INSIDE_FMT").format({"n": n})


## Lewa kolumna pod demonem: zamknięta – wachlarz rewersów; rozerwana – taśma `env_<id>_open` (przy rozerwaniu gra,
## potem ostatnia klatka; „Ogranicz ruch” – od razu ostatnia). Podpis: nazwa + stan Koperty.
func _left(env: String, mode: String, st: String, n: int) -> void:
	var name_short := CardBits.env_name(env)
	_left_name.text = tr("UI_ENV_LEFT_NAME_FMT").format({"name": name_short}) if env != "fine_print" \
		else CardBits.env_name(env, true)
	if st == "closed":
		_left_sub.text = tr("UI_ENV_LEFT_CLOSED_ONE") if n == 1 else tr("UI_ENV_LEFT_CLOSED_FMT").format({"n": n})
	elif st == "hand_full":
		_left_sub.text = tr("UI_ENV_LEFT_HAND")
	elif mode == "one_of":
		_left_sub.text = tr("UI_ENV_LEFT_PICK_FMT").format({"n": n})
	else:
		_left_sub.text = tr("UI_ENV_LEFT_TORN_ONE") if n == 1 else tr("UI_ENV_LEFT_TORN_FMT").format({"n": n})
	var k := "%s|%s|%d" % [env, "closed" if st == "closed" else "torn", n]
	if k == _left_key:
		return
	var was_closed := _left_key.contains("|closed|")
	_left_key = k
	UiBits.clear(_left_env)
	if st == "closed":
		_left_anim.stop()
		_left_tex.visible = false
		for i in n:
			var c := UiAssets.boxed(&"card_back", FAN_CARD, false)
			var off := float(i) - (n - 1) * 0.5
			c.pivot_offset = FAN_CARD * 0.5
			c.rotation_degrees = off * 9.0
			c.position = FAN_CENTER - FAN_CARD * 0.5 + Vector2(off * 104.0, absf(off) * 8.0)
			_left_env.add_child(c)
		return
	_left_tex.visible = true
	var id := StringName("env_%s_open" % env)
	if UiAssets.show_in(_left_tex, _left_anim, id, ENV_LEFT.size):
		if not was_closed:
			_left_anim.show_frame(_left_anim.frame_count() - 1)  # sesja otwarta od razu (Drobny Druk, powrót)
	else:
		CardBits.fit(_left_tex, StringName("env_%s" % env), Vector2(198, 138))
	_left_tex.position = ENV_LEFT.position if _left_tex.size.y > 200 else Vector2(166, 720)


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
		var y := CARDS_TOP + TAG_Y
		if up and st != "hand_full" and not fc.is_revealing() and not burnt:
			_deck.add_child(_rarity_tag(c, fc.position.x, y))  # D179: podpis rzadkości pod odkrytą kartą
			y += 24
		var tag := UiBits.label("" if fc.is_revealing() else _tag_text(mode, st, c), &"LabelLabel", Pal.BONE_SHADE)
		tag.set_meta(&"tag", true)
		tag.uppercase = true
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.position = Vector2(fc.position.x - 20, y)
		tag.size = Vector2(CardBits.CARD.x + 40, 20)
		if sel:
			tag.add_theme_color_override(&"font_color", Pal.BONE)
		_deck.add_child(tag)


## `■ 3 RARE` (kwadrat w kolorze ramki rzadkości); zła karta: `■ 3 RARE · BAD CARD` w `alarm` (zagrożenie).
func _rarity_tag(c: Dictionary, x: float, y: float) -> Control:
	var r := clampi(int(c.get("rarity", 1)), 1, 7)
	var bad := bool(c.get("is_bad", false))
	var row := UiBits.hbox(10)
	row.set_meta(&"tag", true)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.position = Vector2(x - 20, y)
	row.size = Vector2(CardBits.CARD.x + 40, 20)
	row.add_child(_square(Pal.RARITY_FRAME[r], Pal.ALARM if bad else Pal.INK))
	var text := CardBits.rarity_caption(r)
	if bad:
		text += " · " + tr("UI_CARD_BAD")
	var l := UiBits.label(text, &"LabelLabel", Pal.ALARM if bad else Pal.BONE)
	l.uppercase = true
	row.add_child(l)
	return row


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
	return false


## Przyciski przebudowywane tylko przy zmianie zestawu / stanu (sygnatura): odświeżenie co 0,25 s i na każde
## `currency_changed` kasowało przycisk między wciśnięciem a puszczeniem myszy – klik REFUSE / SIGN / REVEAL ALL ginął.
func _rebuild_buttons(st: String, mode: String) -> void:
	var specs: Array = []
	match st:
		"closed":
			specs.append(_btn_spec(tr("ACTION_TEAR_ENVELOPE"), &"ButtonPrimary", &"tear_envelope"))
		"sign":
			specs.append(_btn_spec(tr("UI_REFUSE"), &"ButtonSecondary", &"refuse_fine_print"))
			specs.append(_btn_spec(tr("UI_SIGN"), &"ButtonPrimary", &"sign_fine_print"))
		"hand_full":
			specs.append(_btn_spec(tr("UI_DISCARD"), &"ButtonPrimary", &"discard_for_hand", {"index": _sel}, _sel >= 0))
		_:
			if mode != "all_or_nothing":
				specs.append(_btn_spec(tr("UI_REVEAL_ALL"), &"ButtonSecondary", &"reveal_all"))
				var left := int(session.get("reroll_left", 0))
				if left > 0:
					specs.append(_btn_spec(tr("UI_REROLL_FMT").format({"n": left}), &"ButtonSecondary",
						&"reroll_envelope"))
			specs.append(_btn_spec(tr("UI_TAKE_PICKED") if mode == "one_of" else tr("UI_TAKE"), &"ButtonPrimary",
				&"take_envelope", {}, not _revealing()))
	var sig := JSON.stringify(specs)
	if sig == str(_btns.get_meta(&"sig", "")):
		return
	_btns.set_meta(&"sig", sig)
	UiBits.clear(_btns)
	var row := UiBits.hbox(24)
	for s: Dictionary in specs:
		_btn(row, s)
	_btns.add_child(row)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER


## Opis przycisku: `enabled` / `why_disabled` z GameAPI.available_actions (akcja z tymi `params`); `ui_ok` – dodatkowy
## warunek stanu UI (wybrana karta, koniec obrotu). Nieobecna akcja = wyłączony.
func _btn_spec(text: String, variation: StringName, action: StringName, params: Dictionary = {}, ui_ok := true) \
		-> Dictionary:
	var listed := _listed(action, params)
	var on := ui_ok and bool(listed.get("enabled", false))
	var tip := ""
	if not listed.is_empty() and not bool(listed.get("enabled", false)):
		tip = CardBits.why_text(str(listed.get("why_disabled", "")))
	return {"text": text, "primary": variation == &"ButtonPrimary", "action": String(action), "params": params,
		"on": on, "tip": tip}


## Przycisk 256×64 (Silkscreen 24) z opisu `_btn_spec`.
func _btn(row: HBoxContainer, s: Dictionary) -> void:
	var b := PlaqueButton.make(str(s["text"]), BTN, bool(s["primary"]))
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not bool(s["on"])
	b.tooltip_text = str(s["tip"])
	var action := StringName(str(s["action"]))
	var params: Dictionary = s["params"]
	b.pressed.connect(func() -> void: _act(action, params))
	row.add_child(b)


## Podpowiedzi klawiszy (wzorzec: `SPACE TEAR IT OPEN · R REROLL · ESC …`) – tylko akcje dostępne w tym stanie.
func _rebuild_keys(st: String) -> void:
	var items: Array = []
	var space := _space_action(st)
	if space != &"":
		var txt := {&"tear_envelope": "ACTION_TEAR_ENVELOPE", &"reveal_all": "UI_REVEAL_ALL",
			&"take_envelope": "UI_TAKE"}
		items.append([tr("UI_ENV_KEY_SPACE"), tr(txt[space])])
	if bool(_listed(&"reroll_envelope").get("enabled", false)):
		items.append([tr("UI_ENV_KEY_R"), tr("UI_ENV_KEY_REROLL")])
	items.append([tr("UI_ENV_KEY_ESC"), tr("UI_ENV_KEY_MENU")])
	var sig := JSON.stringify(items)
	if sig == str(_keys.get_meta(&"sig", "")):
		return
	_keys.set_meta(&"sig", sig)
	UiBits.clear(_keys)
	for it: Array in items:
		var g := UiBits.hbox(14)
		var cap := SchemBits.box(Pal.BONE_SHADE, 0, Vector4(8, 2, 8, 2))
		cap.add_child(UiBits.label(str(it[0]), &"LabelDark"))
		g.add_child(cap)
		var l := UiBits.label(str(it[1]), &"LabelLabel", Pal.BONE_SHADE)
		l.uppercase = true
		g.add_child(l)
		_keys.add_child(g)


## SPACE: tear_envelope (closed) → reveal_all (reveal) → take_envelope (ready / pick po wyborze) – gdy enabled.
func _space_action(st: String) -> StringName:
	var id := &""
	match st:
		"closed":
			id = &"tear_envelope"
		"reveal":
			id = &"reveal_all"
		"ready", "pick":
			id = &"take_envelope"
	if id == &"" or not bool(_listed(id).get("enabled", false)):
		return &""
	if id == &"take_envelope" and _revealing():
		return &""
	return id


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not (e as InputEventKey).pressed or (e as InputEventKey).echo:
		return
	match (e as InputEventKey).keycode:
		KEY_SPACE:
			var id := _space_action(str(session.get("state", "")))
			if id != &"":
				_act(id)
		KEY_R:
			if bool(_listed(&"reroll_envelope").get("enabled", false)):
				_act(&"reroll_envelope")
		KEY_ESCAPE:
			# menu pauzy (API.md §4.6: ESC nie porzuca sesji); w menu – RESUME robi main.gd
			if GameAPI.menu_open or not bool(_listed(&"open_menu").get("enabled", false)):
				return
			_act(&"open_menu")
		_:
			return
	get_viewport().set_input_as_handled()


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


## Mini-slot Ręki 172×52 (wzorzec: karta – ramka `alarm`, pusty – `9p_slot_dashed`).
func _mini_slot(c: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(172, 52)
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
