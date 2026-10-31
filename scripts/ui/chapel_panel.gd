# Kaplica – Pokoj Ofiary (M8, D-084, KONCEPT §10). Nakladka nad scena Piwnicy (lewa czesc 480 px, HUD widoczny),
# otwierana z zakladki POMIESZCZENIA. Pauza piasku przez SacrificeSystem.open_room() / close_room() (&"sacrifice").
# UI tylko czyta (sand_for, penalty_of, block_reason, is_taken) i wola intencje SacrificeSystem.sacrifice(id).
# Przed decyzja na karcie: piasek teraz i kara do konca zycia (tekst + liczby przed > po) – D-084.
# Krew: ikona SacrificeDef.icon_for(Settings.blood_full) ×2. Po oddaniu przy krwi pelnej rozbryzg (sacrifice_splash ×2,
# zostaje na karcie do konca zycia) i wstrzas karty 1 px; przy ograniczonej – bez krwi: opatrunek (icon_reduced),
# blysk ramki BONE i napis OPATRZONE. reduce_motion: bez wstrzasu i mrugania.
# Specyfikacja: docs/grafika/ekrany/rooms.md.
class_name ChapelPanel
extends CanvasLayer

const CARD := Vector2(106, 262)
const CARD_GAP := 6
const CARDS_Y := 44
const ICON_SCALE := 2
const SPLASH := preload("res://assets/sprites/sacrifice/sacrifice_splash.png")
const TIGHT := preload("res://assets/fonts/silkscreen_tight.tres")

var _panel: Panel
var _cards: Control
## part_id -> karta (Panel) – do juice po oddaniu.
var _card_nodes: Dictionary = {}
var _juice: Tween


func _init() -> void:
	layer = 15
	visible = false


func _ready() -> void:
	_panel = Panel.new()
	_panel.name = "Panel"
	_panel.position = Vector2(8, 8)
	_panel.size = Vector2(464, 344)
	add_child(_panel)
	var title := Label.new()
	title.theme_type_variation = &"Heading"
	title.text = "CHAPEL_TITLE"
	title.position = Vector2(10, 7)
	_panel.add_child(title)
	var note := UiUtil.body("CHAPEL_NOTE", Pal.SAND)
	note.position = Vector2(10, 25)
	note.size = Vector2(444, 14)
	_panel.add_child(note)
	_cards = Control.new()
	_cards.name = "Cards"
	_cards.position = Vector2(11, CARDS_Y)
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_cards)
	var close := Button.new()
	close.name = "Close"
	close.text = "CHAPEL_LEAVE"
	close.focus_mode = Control.FOCUS_NONE
	close.position = Vector2(364, 318)
	close.size = Vector2(90, 16)
	close.add_theme_stylebox_override(&"normal", UiUtil.box(Pal.ASH, Pal.VOID, 2, 2))
	close.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 2, 2))
	close.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.ASH, Pal.BONE, 2, 2))
	for st: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		close.add_theme_color_override(st, Pal.BONE)
	close.pressed.connect(hide_panel)
	_panel.add_child(close)
	Events.sacrifice_room_toggled.connect(_on_room_toggled)
	Events.part_sacrificed.connect(_on_part_sacrificed)
	Events.sacrifice_changed.connect(refresh)
	Events.life_started.connect(hide_panel)
	Settings.changed.connect(refresh)


## Otwiera okno (pauza). false = Kaplica zamknieta albo zycie skonczone – nic sie nie dzieje.
func show_panel() -> bool:
	if not SacrificeSystem.open_room():
		return false
	visible = true
	refresh()
	return true


func hide_panel() -> void:
	SacrificeSystem.close_room()
	visible = false


func _on_room_toggled(open: bool) -> void:
	visible = open
	if open:
		refresh()


func refresh() -> void:
	if _cards == null or not visible:
		return
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	_card_nodes.clear()
	var parts := SacrificeSystem.parts()
	for i in parts.size():
		var card := _card(parts[i])
		card.position = Vector2(i * (CARD.x + CARD_GAP), 0)
		_cards.add_child(card)
		_card_nodes[parts[i].id] = card


func _card(d: SacrificeDef) -> Panel:
	var taken := SacrificeSystem.is_taken(d.id)
	var reason := SacrificeSystem.block_reason(d.id)
	var card := Panel.new()
	card.name = "Part_%s" % d.id
	card.size = CARD
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.tooltip_text = "%s\n%s" % [tr(d.desc_key), tr(d.penalty_key)]
	card.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID if taken else Pal.VOID_2, Pal.FLESH_DARK if taken else Pal.ASH, 1))
	# Ikona ×3 w ramce (rana przy krwi pelnej, opatrunek przy ograniczonej).
	var tex := d.icon_for(Settings.blood_full)
	var frame := Panel.new()
	frame.name = "IconFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(floorf((CARD.x - 38) / 2.0), 5)
	frame.size = Vector2(38, 38)
	frame.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.ASH, 1))
	card.add_child(frame)
	if tex != null:
		var spr := UiUtil.sprite(tex, ICON_SCALE)
		spr.name = "Icon"
		spr.position = Vector2(3, 3)
		frame.add_child(spr)
	if taken and Settings.blood_full:
		card.add_child(_splash())
	var name_l := UiUtil.caption(tr(d.name_key), Pal.BONE if not taken else Pal.SAND)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Tekst juz przetlumaczony (EN „HAND” to tez klucz licznika reki) – bez drugiego tlumaczenia.
	name_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_l.position = Vector2(2, 46)
	name_l.size = Vector2(CARD.x - 4, 8)
	card.add_child(name_l)
	var desc := UiUtil.body_native(tr(d.desc_key), Pal.SAND)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.max_lines_visible = 6
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc.position = Vector2(5, 56)
	desc.size = Vector2(CARD.x - 10, 66)
	card.add_child(desc)
	_line(card, 124)
	# Piasek teraz (ta sama liczba trafia do klepsydry).
	var cap1 := UiUtil.caption(tr("CHAPEL_SAND_NOW"), Pal.FLESH_DARK)
	cap1.add_theme_font_override(&"font", TIGHT)
	cap1.size = Vector2(CARD.x - 10, 8)
	cap1.clip_text = true
	cap1.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cap1.position = Vector2(5, 128)
	card.add_child(cap1)
	var sand := Label.new()
	sand.name = "Sand"
	sand.theme_type_variation = &"Heading"
	sand.text = "+" + UiUtil.format_time(SacrificeSystem.sand_for(d.id))
	sand.add_theme_color_override(&"font_color", Pal.FLESH_DARK if taken else Pal.BONE)
	sand.position = Vector2(5, 137)
	card.add_child(sand)
	_line(card, 158)
	# Kara do konca zycia: opis + liczby przed > po (penalty_of).
	var cap2 := UiUtil.caption(tr("CHAPEL_PENALTY"), Pal.FLESH_DARK)
	cap2.add_theme_font_override(&"font", TIGHT)
	cap2.size = Vector2(CARD.x - 10, 8)
	cap2.clip_text = true
	cap2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cap2.position = Vector2(5, 162)
	card.add_child(cap2)
	var pen := UiUtil.body_native(tr(d.penalty_key), Pal.BONE_SHADE)
	pen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pen.max_lines_visible = 3
	pen.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pen.position = Vector2(5, 171)
	pen.size = Vector2(CARD.x - 10, 34)
	card.add_child(pen)
	var po := SacrificeSystem.penalty_of(d.id)
	if not po.is_empty():
		var nums := UiUtil.caption("%s > %s" % [num(float(po.before)), num(float(po.after))], Pal.BONE)
		nums.name = "Penalty"
		if taken:
			nums.text = num(float(po.before))
			nums.add_theme_color_override(&"font_color", Pal.SAND)
		nums.position = Vector2(5, 206)
		card.add_child(nums)
	_line(card, 218)
	# Stan: ODDANE (pieczec) / powod blokady / przycisk ODDAJ.
	if taken:
		var stamp := PanelContainer.new()
		stamp.name = "Taken"
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := UiUtil.box(Pal.SCAB, Pal.BONE_SHADE, 1)
		sb.content_margin_left = 4
		sb.content_margin_right = 3
		sb.content_margin_top = 1
		sb.content_margin_bottom = 1
		stamp.add_theme_stylebox_override(&"panel", sb)
		stamp.add_child(UiUtil.caption(tr("SACRIFICE_TAKEN"), Pal.BONE))
		card.add_child(stamp)
		stamp.reset_size()
		stamp.position = Vector2(floorf((CARD.x - stamp.size.x) / 2.0), 226)
		if not Settings.blood_full:
			var dressed := UiUtil.caption(tr("CHAPEL_DRESSED"), Pal.BONE_SHADE)
			dressed.name = "Dressed"
			dressed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dressed.position = Vector2(2, 244)
			dressed.size = Vector2(CARD.x - 4, 8)
			card.add_child(dressed)
		return card
	if reason != SacrificeSystem.BLOCK_OK:
		var why := UiUtil.body_native(tr("SACRIFICE_BLOCK_" + String(reason).to_upper()), Pal.BONE_SHADE)
		why.name = "Block"
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.max_lines_visible = 2
		why.position = Vector2(5, 221)
		why.size = Vector2(CARD.x - 10, 24)
		card.add_child(why)
	var b := Button.new()
	b.name = "Give"
	b.text = tr("CHAPEL_GIVE") % tr(d.name_key)
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = reason != SacrificeSystem.BLOCK_OK
	b.position = Vector2(5, 244)
	b.size = Vector2(CARD.x - 10, 16)
	b.pressed.connect(func() -> void: SacrificeSystem.sacrifice(d.id))
	card.add_child(b)
	return card


## Liczba statu bez zbednych zer, przecinek dziesietny wg jezyka (1.25 -> "1,25").
static func num(x: float) -> String:
	var t := ("%.2f" % snappedf(x, 0.01)).rstrip("0").rstrip(".")
	return t.replace(".", TranslationServer.translate("DECIMAL_SEP"))


func _line(card: Control, y: int) -> void:
	var l := ColorRect.new()
	l.color = Pal.ASH
	l.position = Vector2(4, y)
	l.size = Vector2(CARD.x - 8, 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(l)


## Rozbryzg ×2 na ramce ikony (tylko krew pelna) – zostaje do konca zycia.
func _splash() -> TextureRect:
	var s := UiUtil.sprite(SPLASH, 2)
	s.name = "Splash"
	s.position = Vector2(floorf((CARD.x - SPLASH.get_width() * 2) / 2.0), 4)
	return s


func _on_part_sacrificed(part_id: StringName, _sand: float) -> void:
	# Po calym lancuchu sygnalow (sacrifice_changed przebudowuje karty) – juice na nowej karcie.
	_play_juice.call_deferred(part_id)


func _play_juice(part_id: StringName) -> void:
	refresh()
	var card: Panel = _card_nodes.get(part_id, null)
	if card == null:
		return
	if _juice != null and _juice.is_valid():
		_juice.kill()
	_juice = create_tween()
	var base := card.position
	if Settings.blood_full:
		# Hit-stop 80 ms, potem wstrzas karty 1 px (cale piksele); rozbryzg juz lezy na karcie.
		_juice.tween_interval(0.08)
		if not Settings.reduce_motion:
			for off: Vector2 in [Vector2(1, 0), Vector2(-1, 1), Vector2(1, -1), Vector2.ZERO]:
				_juice.tween_callback(func() -> void: if is_instance_valid(card): card.position = base + off)
				_juice.tween_interval(0.04)
		return
	# Krew ograniczona: blysk ramki BONE (opatrunek), bez krwi.
	var blinks := 1 if Settings.reduce_motion else 2
	for i in blinks:
		_juice.tween_callback(func() -> void: if is_instance_valid(card): card.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.BONE, 2)))
		_juice.tween_interval(0.3 if Settings.reduce_motion else 0.1)
		_juice.tween_callback(func() -> void: if is_instance_valid(card): card.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.FLESH_DARK, 1)))
		_juice.tween_interval(0.1)
