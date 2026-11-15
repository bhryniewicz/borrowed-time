# Rama pełnoekranowa Zaplecza v3 (pakiet E3, D178; wzorce `Screens/flow/11-backroom`, `Screens/reframed/room-*`):
# górny pasek (`‹ BACK TO THE CELLAR · ESC`, tytuł 32, `■ n WAITING`, Krew · Dusze · Złom · Gniazda · klepsydra),
# pole treści w ramce (12, 84) 1896×896 i dolny pas jak w Piwnicy J4 (J4BottomStrip + J4DemonBar – instancje, bez
# edycji): z lewej okruszek `BACKROOM › CHOIR` albo żetony mapy, demon z dymkiem (stała kwestia pomieszczenia – W2,
# Q-132 a), z prawej podpowiedź. Ekran pomieszczenia leży w RoomLayer Piwnicy (pole gry); rama rysuje się w
# układzie ekranu (`top_level`) i przykrywa prawy panel – wzorzec v3 ma własny pasek zasobów. Gdy Piwnica pokazuje
# coś na TopLayer (Kajdany, Scena Demona, Koperta…), rama się chowa, żeby tego nie zasłaniać. UI tylko czyta
# (Run, Hourglass, snapshot) – nic nie liczy.
class_name RoomFrameV3
extends Control

signal back_pressed
signal crumb_pressed

const SCREEN := Vector2(1920, 1080)
const TOP := Rect2(12, 12, 1896, 60)
const FIELD := Rect2(12, 84, 1896, 896)
const STRIP_Y := 984
const DEMON_CENTER_X := 960.0  # D212 (recenzja 13.11): J4DemonBar v4 – ikona + dymek na środku dołu ekranu
const CRUMB_AT := Vector2(30, 1006)
const HINT_RIGHT := 1894
const CHIP_H := 42
const STRIP := preload("res://scenes/ui/hud/j4f/bottom_strip_j4.tscn")
const DEMON := preload("res://scenes/ui/hud/j4f/demon_bar_j4.tscn")

## klucze tekstów (ustawia ekran przed dodaniem do drzewa)
var title_key := ""
var crumb_key := ""  # "" – bez okruszka (mapa Zaplecza ma żetony)
var hint_key := ""
var say_key := ""  # stała kwestia demona pomieszczenia (`UI_DEMON_SAY_<ROOM>`)

## warstwa treści w układzie ekranu 1920×1080 (ekran dodaje tu swoje węzły)
var content: Control
## lewa strona dolnego pasa (żetony KEYS / HELPERS na mapie)
var bottom_left: HBoxContainer

var _waiting: J4Box
var _waiting_l: Label
var _blood: Label
var _souls: Label
var _scrap: Label
var _slots: Label
var _timer: Label
var _timer_box: J4Box
var _right: HBoxContainer
var _demon: J4DemonBar
var _top_layer: Node = null
var _clock := 0.0


func _ready() -> void:
	top_level = true
	position = Vector2.ZERO
	size = SCREEN
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Pal.VOID
	bg.size = SCREEN
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_build_top()
	var field := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID, 0, Vector4.ZERO)
	field.position = FIELD.position
	field.size = FIELD.size
	ScreenFit.mark(field, &"stretch", &"stretch")  # Z01: ramka pola rośnie z ekranem
	add_child(field)
	content = Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.size = SCREEN
	ScreenFit.mark(content, &"center", &"center")  # Z01: treść pomieszczenia (1896×896) na środku pola
	add_child(content)
	_build_bottom()
	_fit.call_deferred()
	get_viewport().size_changed.connect(_fit)
	for p: Node in _ancestors():
		var t := p.get_node_or_null(^"TopLayer")
		if t != null:
			_top_layer = t
			break
	refresh()


## Z01: rama na cały ekran (aspect=expand) – górny pasek u góry, dolny pas, demon, okruszek i podpowiedź przy dole.
func _fit() -> void:
	if not is_inside_tree():
		return
	size = ScreenFit.screen(self)
	ScreenFit.apply(self, ScreenFit.extra(self))


func _ancestors() -> Array[Node]:
	var out: Array[Node] = []
	var n := get_parent()
	while n != null:
		out.append(n)
		n = n.get_parent()
	return out


func _process(delta: float) -> void:
	# widoczność: ekran pod spodem stosu (ukryty przez Piwnicę) albo nakładka TopLayer → rama schowana
	var host := get_parent() as CanvasItem
	var show := host == null or host.visible
	if show and _top_layer != null:
		for c: Node in _top_layer.get_children():
			if c is CanvasItem and (c as CanvasItem).visible:
				show = false
				break
	if visible != show:
		visible = show
	_clock += delta
	if _clock >= 0.25:
		_clock = 0.0
		refresh()
	if _demon != null and Run.is_alive:
		_demon.sync(SurvivorBits.state(), delta)


# --- górny pasek ------------------------------------------------------------------------------------------------

func _build_top() -> void:
	var bar := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID_2, 0, Vector4.ZERO)
	bar.position = TOP.position
	bar.size = TOP.size
	add_child(bar)
	# 15.11: BACK TO THE CELLAR – tabliczka PlaqueButton 64 px (ESC w podpowiedzi)
	var back := PlaqueButton.make("‹ " + tr("UI_BACK"), Vector2(282, 64))
	back.name = "Back"
	back.focus_mode = Control.FOCUS_NONE
	back.tooltip_text = tr("UI_BR_BACK_CELLAR") + " · " + tr("UI_ESC")
	back.position = Vector2(30, 10)
	back.pressed.connect(func() -> void: back_pressed.emit())
	add_child(back)
	back.reset_size()
	TutorialHint.tag(back, "room_back")  # samouczek modalny (D250) – rejestr docs/grafika/hint_targets.md
	var title := J4Bits.label(tr(title_key), &"LabelPlaque", Pal.BONE)
	title.position = Vector2(344, 22)
	add_child(title)
	title.reset_size()
	_waiting = J4Box.make([[Pal.INK, 2], [Pal.SCAB, 2]], Pal.BLOOD, 0, Vector4(10, 4, 12, 4))
	var wr := UiBits.hbox(8)
	var dot := ColorRect.new()
	dot.color = Pal.BONE
	dot.custom_minimum_size = Vector2(8, 8)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wr.add_child(dot)
	_waiting_l = J4Bits.label("", &"LabelLabel", Pal.BONE)
	wr.add_child(_waiting_l)
	_waiting.add_child(wr)
	add_child(_waiting)
	_waiting.position = Vector2(roundf(title.position.x + title.size.x + 24), 26)
	# zasoby od prawej: klepsydra, Gniazda, Złom, Dusze, Krew (wzorzec: x 1208…1892, wys. 42)
	_timer = J4Bits.label("0:00", &"LabelTitle", Pal.BONE)
	_slots = J4Bits.label("0/0", &"LabelTitle", Pal.BONE)
	_scrap = J4Bits.label("0", &"LabelTitle", Pal.BONE)
	_souls = J4Bits.label("0", &"LabelTitle", Pal.BONE)
	_blood = J4Bits.label("0", &"LabelTitle", Pal.BONE)
	var right := HBoxContainer.new()
	right.add_theme_constant_override(&"separation", 14)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_tagged(_res_chip(&"icon_blood", _blood, 114), ["blood", "currency"]))
	right.add_child(_tagged(_res_chip(&"icon_soul", _souls, 110), ["souls"]))
	right.add_child(_tagged(_res_chip(&"icon_scrap", _scrap, 78), ["scrap"]))
	var slots_tail := J4Bits.label(tr("UI_BR_SLOTS"), &"LabelLabel", Pal.FLESH_DARK)
	right.add_child(_tagged(_res_chip(&"icon_slot", _slots, 200, slots_tail), ["slots"]))
	_timer_box = _tagged(_res_chip(&"ui_hourglass_small", _timer, 122), ["hourglass"])
	right.add_child(_timer_box)
	add_child(right)
	_right = right
	_place_right()


## Samouczek modalny (D250): te same id co w Piwnicy – cel znajduje się także nad ramą pomieszczenia.
static func _tagged(b: J4Box, ids: Array) -> J4Box:
	for id: String in ids:
		TutorialHint.tag(b, id)
	return b


func _chip(at: Vector2, items: Array, sep := 10) -> J4Box:
	var b := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID, 0, Vector4(12, 4, 12, 4))
	var row := UiBits.hbox(sep)
	for c: Control in items:
		row.add_child(c)
	b.add_child(row)
	b.position = at
	add_child(b)
	return b


func _res_chip(icon: StringName, value: Label, w: int, tail: Label = null) -> J4Box:
	var b := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID, 0, Vector4(12, 4, 12, 4))
	b.custom_minimum_size = Vector2(w, CHIP_H)
	var row := UiBits.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var ic := UiAssets.boxed(icon, Vector2(24, 24))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	row.add_child(value)
	if tail != null:
		row.add_child(tail)
	b.add_child(row)
	return b


# --- dolny pas --------------------------------------------------------------------------------------------------

func _build_bottom() -> void:
	var strip := STRIP.instantiate() as Control
	strip.position = Vector2(0, STRIP_Y)
	strip.size = Vector2(SCREEN.x, SCREEN.y - STRIP_Y)
	add_child(strip)
	bottom_left = UiBits.hbox(20)
	bottom_left.position = CRUMB_AT
	bottom_left.mouse_filter = Control.MOUSE_FILTER_PASS
	ScreenFit.mark(bottom_left, &"start", &"end")
	add_child(bottom_left)
	if crumb_key != "":
		var c := chip_icon(&"icon_key", tr("UI_BR_CRUMB_FMT").format({"room": tr(crumb_key)}))
		J4Bits.clickable(c, func() -> void: crumb_pressed.emit())
		bottom_left.add_child(c)
	_demon = DEMON.instantiate() as J4DemonBar
	_demon.v4 = true  # D212: dymek z małą ikoną tylko, gdy demon mówi; bez popiersia i `CLICK HIM · COUNTER`
	_demon.v4_center_x = DEMON_CENTER_X
	_demon.position = Vector2.ZERO
	ScreenFit.mark(_demon, &"start", &"end")
	add_child(_demon)
	# D212: demon nie mówi stale w pomieszczeniu – dymek tylko przy prawdziwej kwestii (`say_key` zostaje nieużywany)
	if hint_key != "":
		var h := J4Bits.label(tr(hint_key), &"LabelLabel", Pal.FLESH_DARK)
		add_child(h)
		h.reset_size()
		h.position = Vector2(HINT_RIGHT - h.size.x, 1022)
		ScreenFit.mark(h, &"end", &"end")


## Żeton dolnego pasa: ikona + tekst 16 (`KEYS 1`, `HELPERS 0 / 2`, okruszek).
static func chip_icon(icon: StringName, text: String) -> J4Box:
	var b := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID_2, 0, Vector4(16, 8, 18, 8))
	b.custom_minimum_size = Vector2(0, 48)
	var row := UiBits.hbox(14)
	var ic := UiAssets.boxed(icon, Vector2(24, 28))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var l := J4Bits.label(text, &"LabelLabel", Pal.BONE)
	l.name = &"Text"
	row.add_child(l)
	b.add_child(row)
	return b


static func set_chip_text(b: J4Box, text: String) -> void:
	var l := b.find_child("Text", true, false) as Label
	if l != null:
		l.text = text


# --- odczyt ------------------------------------------------------------------------------------------------------

func refresh() -> void:
	if _blood == null or not Run.is_alive:
		return
	_blood.text = str(Run.blood)
	_souls.text = str(Run.souls)
	_scrap.text = str(Run.scrap)
	_slots.text = "%d/%d" % [Run.slots_used, Run.slots_total]
	_timer.text = Hourglass.format_mmss(Run.sand_ticks)
	var alarm := Hourglass.alarm
	_timer.add_theme_color_override(&"font_color", Pal.ALARM if alarm else Pal.BONE)
	_timer_box.rings = [[Pal.INK, 3], [Pal.ALARM if alarm else Pal.PANEL, 2]]
	_timer_box.restyle()
	var n := RoomBits.waiting()
	_waiting.visible = n > 0
	_waiting_l.text = tr("UI_WAITING_FMT").format({"n": n})
	_place_right()


func _place_right() -> void:
	_right.reset_size()
	_right.position = Vector2(TOP.end.x - 16 - _right.get_combined_minimum_size().x, 22)


## Ilustracja pomieszczenia (lewy panel wzorca 598×858 od (26, 110)) z podpisem postaci na dole.
static func illustration(art: StringName, who_key: String, text_key: String) -> Control:
	var box := J4Box.make([[Pal.INK, 3]], Pal.VOID, 0, Vector4.ZERO)
	box.position = Vector2(24, 108)
	box.size = Vector2(602, 862)
	box.clip_contents = true
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.clip_contents = true
	holder.position = Vector2(3, 3)
	holder.size = Vector2(596, 856)
	var pic := UiAssets.boxed(UiAssets.blood_variant(art), holder.size)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	holder.add_child(pic)
	var cap := ColorRect.new()
	cap.color = Pal.VOID
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.position = Vector2(0, 768)
	cap.size = Vector2(596, 88)
	holder.add_child(cap)
	var col := UiBits.vbox(4)
	col.position = Vector2(18, 776)
	col.add_child(J4Bits.label(TranslationServer.translate(who_key), &"LabelSpeechWho", Pal.ALARM))
	var t := UiBits.label(TranslationServer.translate(text_key), &"LabelBody", Pal.BONE)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(560, 0)
	col.add_child(t)
	holder.add_child(col)
	box.add_child(holder)
	return box


## Nagłówek prawej części: tytuł 24 (x 648) + dopisek 16 `flesh-dark` do prawej krawędzi (1888).
static func head(title: String, sub: Label) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(648, 110)
	row.size = Vector2(1240, 32)
	var t := J4Bits.label(title, &"LabelTitle", Pal.BONE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	if sub != null:
		sub.uppercase = true
		sub.add_theme_color_override(&"font_color", Pal.FLESH_DARK)
		sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(sub)
	return row


## Panel sekcji (ramka `ink` 3 + `panel` 2, tło `void-2`) w stałym prostokącie.
static func section(r: Rect2, accent: Color = Pal.PANEL) -> J4Box:
	var b := J4Box.make([[Pal.INK, 3], [accent, 2]], Pal.VOID_2, 0, Vector4(12, 10, 12, 10))
	b.position = r.position
	b.size = r.size
	b.custom_minimum_size = r.size
	return b


## Karta czekającego na Progu (wzorzec Chóru/Alembiku v3): postać z opaską, nazwa 24, rodzaj · Grzech, wycena w
## Duszach i Maszyna. Rzadki – pierścień `blood`; wybrany – `bone`. Klik obsługuje ekran.
static func threshold_card(s: Dictionary, selected: bool, w: float) -> J4Box:
	var accent := Pal.BONE if selected else (Pal.BLOOD if SurvivorBits.is_rare(s) else Pal.PANEL)
	var b := J4Box.make([[Pal.INK, 3], [accent, 3]], Pal.VOID, 0, Vector4(14, 8, 14, 8))
	b.custom_minimum_size = Vector2(w, 0)
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var v := SurvivorBits.victim_view(s, 3)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(v)
	var col := UiBits.vbox(2)
	col.add_child(J4Bits.label(SurvivorBits.kind_text(s), &"LabelTitle", Pal.BONE))
	var kind := str(s.get("kind", "common"))
	var parts: Array[String] = []
	var kind_l := String(TranslationServer.translate("UI_KIND_%s" % kind.to_upper()))
	if kind_l != SurvivorBits.kind_text(s):
		parts.append(kind_l)
	var line := " · ".join(parts)
	col.add_child(J4Bits.label(line, &"LabelLabel", Pal.BONE_SHADE))
	var val := UiBits.hbox(6)
	val.alignment = BoxContainer.ALIGNMENT_BEGIN
	val.add_child(UiBits.currency_icon("souls"))
	val.add_child(J4Bits.label(str(SurvivorBits.souls_of(s)), &"LabelLabel", Pal.FLESH))
	col.add_child(val)
	if int(s.get("machine", -1)) >= 0:
		var m := J4Bits.label("· " + String(TranslationServer.translate("UI_FROM_FMT")).format(
			{"m": SurvivorBits.machine_name(int(s["machine"]))}), &"LabelLabel", Pal.FLESH_DARK)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		m.custom_minimum_size = Vector2(w - 130, 0)
		col.add_child(m)
	row.add_child(col)
	b.add_child(row)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


## Rzadcy pierwsi (tylko kolejność pokazania).
static func threshold_sorted() -> Array:
	var list := SurvivorBits.threshold()
	var rare := list.filter(func(s: Variant) -> bool: return SurvivorBits.is_rare(s as Dictionary))
	return rare + list.filter(func(s: Variant) -> bool: return not SurvivorBits.is_rare(s as Dictionary))


## Pasek z segmentami (głosy Chóru): `n` z `total` zapełnionych `grace`, reszta `void`.
static func segments(n: int, total: int, w: float) -> HBoxContainer:
	var row := UiBits.hbox(6)
	var seg := (w - 6.0 * maxf(0.0, total - 1)) / maxf(1.0, total)
	for i in total:
		var o := ColorRect.new()
		o.color = Pal.INK
		o.custom_minimum_size = Vector2(floorf(seg), 14)
		o.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var f := ColorRect.new()
		f.color = Pal.GRACE if i < n else Pal.VOID
		f.position = Vector2(2, 2)
		f.size = Vector2(floorf(seg) - 4, 10)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		o.add_child(f)
		row.add_child(o)
	return row
