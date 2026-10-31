# Ekran 09 „Miedzy zyciami” (M5, STYL §8 „09”, plansza 09) – nakladka CanvasLayer nad Piwnica.
# Pokazuje sie na Events.life_settled (dane: LifeSystem.last_settlement), znika na Events.life_started
# (oraz przy debugowym ozywieniu F1, gdy piasek znow > 0). UI tylko czyta stan i wola intencje:
# LifeSystem.buy_perk(id), LifeSystem.start_new_life(). Bez pauzy (zycie juz sie skonczylo).
# Ostatnia Szansa (M7). M8: stan KEY_OWNED w kafelkach (klucz z karty), odnogi LifeSystem.perk_extras(rodzic)
# jako kafelki poziome w panelu Pokoju Ofiary pod kolumna rodzica (np. Okaleczony zysk pod KLUCZE III),
# panel Pokoju Ofiary pokazuje, czy Kaplica jest otwarta (Rooms.is_unlocked).
# Krew ograniczona: ekran nie ma plam ani rozpryskow – bez zmian w obu trybach.
# Specyfikacja: docs/grafika/ekrany/between_lives.md.
# M9: tryb „menu" (menu_mode, DRZEWKO PERKOW w menu glownym): bez rozliczenia zycia – lewa kolumna pokazuje
# stan Meta (zycie, Blizny, perki, Lata) i informacje „dzialaja od nastepnego zycia”, przycisk POWROT
# (sygnal back_requested, Esc). Kupno tak samo: LifeSystem.can_buy_perk/buy_perk (dzialaja poza zyciem).
# Uklad wezlow ten sam w obu trybach.
extends CanvasLayer

signal back_requested

## M9: ustaw PRZED dodaniem do drzewa (menu glowne). Wtedy ekran nie reaguje na koniec/start zycia.
var menu_mode: bool = false

const PS := preload("res://scripts/systems/life_system.gd").PerkState
## M6: 8 galezi (AUTOMATY) – kafelek 54×56 (bylo 60), krok 56 (odstep 2 px), drzewko 7×56 + 54 = 446 px
## od x 10 do 456 (prawa krawedz jak panel szczegolow). 54 px = najdluzsze slowa nazw (WARSZTATU 52 px) + 2.
const CELL := Vector2(54, 56)
const COL_STEP := 56
const TREE_X := 10
const HEAD_H := 34
const ROW_Y: Array[int] = [40, 100, 160]
const ROW_W := 138
const YEARS_MIN_Y := 170
const TIGHT := preload("res://assets/fonts/silkscreen_tight.tres")
const SCAR_ICON := preload("res://assets/sprites/board/scar.png")
const YEARS_ICON := preload("res://assets/sprites/board/years.png")
const HOURGLASS_ALARM := preload("res://assets/sprites/board/hourglassAlarm.png")
const DEMON := preload("res://assets/sprites/board/demon.png")
const HEART := preload("res://assets/sprites/board/heart.png")
## Ikony naglowkow galezi (istniejace sprite'y, kolejnosc PerkDef.Branch).
const BRANCH_ICONS: Array[Texture2D] = [
	preload("res://assets/sprites/board/hourglass.png"),
	preload("res://assets/sprites/board/pendulum.png"),
	preload("res://assets/sprites/board/victimMask.png"),
	preload("res://assets/sprites/helpers/helper_executioner_icon.png"),
	preload("res://assets/sprites/envelopes/envelope_red.png"),
	preload("res://assets/sprites/board/drum.png"),
	preload("res://assets/sprites/cards/card_icon_key.png"),
	preload("res://assets/sprites/board/cog.png"),   # AUTOMATY (zebatka z planszy)
]

var _cells: Dictionary = {}   # perk_id -> PerkCell
var _selected: StringName = &""
var _scar_value: Label
var _years_value: Label
var _years_bar: Control
var _years_gained: Label
var _detail_icon: Control
var _detail_name: Label
var _detail_cost: Label
var _detail_cost_icon: TextureRect
var _detail_text: Label
var _detail_state: Label
var _sac_caption: Label
var _sac_text: Label
var _extras: Control
## M8: kafelek odnogi 120×34 (2 kolumny drzewka), w panelu Sacrifice (y 4).
const EXTRA_CELL := Vector2(120, 34)

@onready var _root: Control = $Root
@onready var _left: Panel = %Left
@onready var _right: Panel = %Right
@onready var _life_caption: Label = %LifeCaption
@onready var _title: Label = %Title
@onready var _summary: PanelContainer = %Summary
@onready var _rows: VBoxContainer = %Rows
@onready var _years: Control = %Years
@onready var _last_chance: Panel = %LastChance
var _lc_caption: Label
var _lc_text: Label
@onready var _begin: Button = %Begin
@onready var _scar_box: Panel = %ScarBox
@onready var _tree: Control = %Tree
@onready var _detail: Panel = %Detail
@onready var _sacrifice: Panel = %Sacrifice


func _ready() -> void:
	visible = false
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_left.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.VOID, 2))
	_right.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.VOID, 2))
	_life_caption.add_theme_color_override(&"font_color", Pal.FLESH_DARK)
	_title.add_theme_color_override(&"font_color", Pal.ALARM)
	_title.add_theme_constant_override(&"line_spacing", -4)
	var sb := UiUtil.box(Pal.VOID, Pal.ASH, 1)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	_summary.add_theme_stylebox_override(&"panel", sb)
	_rows.add_theme_constant_override(&"separation", 0)
	_setup_icons()
	_setup_years()
	_setup_last_chance()
	_setup_scar_box()
	_setup_detail()
	_setup_sacrifice()
	_tree.position.x = TREE_X
	_build_tree()
	_begin.pressed.connect(_on_begin)

	Events.life_settled.connect(_on_life_settled)
	Events.life_started.connect(_on_life_started)
	Events.perk_bought.connect(_on_perk_bought)
	Events.scars_changed.connect(func(_s: int) -> void: _refresh_perks())
	Events.meta_loaded.connect(_refresh_perks)
	Events.sand_changed.connect(_on_sand_changed)
	if not menu_mode and LifeSystem.is_settled() and not LifeSystem.last_settlement.is_empty():
		_on_life_settled(LifeSystem.last_settlement)


# --- Pokaz / ukryj ---

func _on_life_settled(summary: Dictionary) -> void:
	if menu_mode:
		return
	_fill_summary(summary)
	_fill_sacrifice()
	_build_tree()
	_refresh_perks()
	_select_default()
	_begin.text = tr("BETWEEN_BEGIN") % Meta.current_life()
	visible = true


func _on_life_started() -> void:
	visible = false


## Debug F1 ozywia po koncu zycia bez nowego rozliczenia – wtedy nakladka znika.
func _on_sand_changed(sand: float) -> void:
	if menu_mode:
		return
	if visible and sand > 0.0 and not Hourglass.is_life_over():
		visible = false


func _on_begin() -> void:
	if menu_mode:
		_close_menu_mode()
		return
	LifeSystem.start_new_life()


# --- M9: tryb menu (DRZEWKO PERKOW z menu glownego) ---

func open_menu_mode() -> void:
	menu_mode = true
	_fill_menu_summary()
	_build_tree()
	_refresh_perks()
	_select_default()
	_begin.text = tr("MENU_BACK")
	visible = true


func _close_menu_mode() -> void:
	visible = false
	back_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if menu_mode and visible and event.is_action_pressed(&"ui_cancel"):
		FlowUi.sfx(&"ui_back")
		_close_menu_mode()
		get_viewport().set_input_as_handled()


## Lewa kolumna w trybie menu: te same wezly (LifeCaption, Title, Summary, Years, LastChance), tresc ze stanu Meta.
func _fill_menu_summary() -> void:
	_life_caption.text = tr("TREE_MENU_CAPTION") % Meta.current_life()
	_title.text = tr("TREE_MENU_TITLE")
	_title.add_theme_color_override(&"font_color", Pal.BONE)
	var hg := _left.get_node_or_null("HourglassIcon") as Control
	if hg != null:
		hg.visible = false
	var demon := _left.get_node_or_null("DemonIcon") as Control
	if demon != null:
		demon.position.x = 10
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var total := 0
	for b in BRANCH_ICONS.size():
		total += LifeSystem.perks_in_branch(b).size()
	_rows.add_child(_row(tr("TREE_MENU_LIVES"), str(Meta.lives)))
	_rows.add_child(_row(tr("TREE_MENU_PERKS"), "%d / %d" % [Meta.perks.size(), total]))
	_rows.add_child(_row(tr("TREE_MENU_SCARS"), str(Meta.scars)))
	_summary.reset_size()
	var bottom := int(_summary.position.y + _summary.get_combined_minimum_size().y)
	_years.position.y = maxi(YEARS_MIN_Y, bottom + 6)
	_last_chance.position.y = _years.position.y + 42
	var goal := maxi(int(Run.stat(&"years_goal")), 1)
	_years_value.text = "%d / %d" % [Meta.years, goal]
	_years_gained.text = ""
	(_years_bar as YearsBar).set_values(Meta.years, Meta.years, goal)
	_last_chance.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.ASH, 1))
	_lc_caption.text = tr("TREE_MENU_NOTE_TITLE")
	_lc_caption.add_theme_color_override(&"font_color", Pal.FLESH_DARK)
	_lc_text.text = tr("TREE_MENU_NOTE")
	_lc_text.add_theme_color_override(&"font_color", Pal.SAND)


# --- Lewa kolumna: rozliczenie ---

func _setup_icons() -> void:
	var hg := UiUtil.sprite(HOURGLASS_ALARM, 1)
	hg.name = "HourglassIcon"
	hg.position = Vector2(10, 61)
	_left.add_child(hg)
	var demon := UiUtil.sprite(DEMON, 1)
	demon.name = "DemonIcon"
	demon.position = Vector2(28, 62)
	_left.add_child(demon)


func _fill_summary(s: Dictionary) -> void:
	_life_caption.text = tr("BETWEEN_LIFE_ENDED") % int(s.get("life", Meta.lives))
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	_rows.add_child(_row(tr("BETWEEN_SURVIVED"), UiUtil.format_time(float(s.get("seconds", 0.0)))))
	var rate := _num(Run.stat(&"scars_per_minute"))
	var mult := float(s.get("scar_mult", 1.0))
	if not is_equal_approx(mult, 1.0):
		rate += " × " + _num(mult)
	_rows.add_child(_row(tr("BETWEEN_MINUTES") % rate, str(int(s.get("scars_from_time", 0)))))
	for b: Dictionary in s.get("bonuses", []):
		_rows.add_child(_row(_cap_first(tr(String(b.get("key", "")))), "+%d" % int(b.get("scars", 0))))
	if bool(s.get("min_applied", false)):
		_rows.add_child(_row(_cap_first(tr("LIFE_SCARS_MIN")), "= %d" % int(s.get("scars_gained", 0))))
	_rows.add_child(_row(tr("BETWEEN_KILLED_SAVED"), "%d / %d" % [int(s.get("kills", 0)), int(s.get("saved", 0))]))
	var sep := ColorRect.new()
	sep.color = Pal.ASH
	sep.custom_minimum_size = Vector2(ROW_W, 1)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sep_box := MarginContainer.new()
	sep_box.add_theme_constant_override(&"margin_top", 2)
	sep_box.add_theme_constant_override(&"margin_bottom", 3)
	sep_box.add_child(sep)
	_rows.add_child(sep_box)
	# BLIZNY +n (jak na planszy: etykieta i wynik ALARM, ikona Blizny).
	var total := Control.new()
	total.name = "ScarsTotal"
	total.custom_minimum_size = Vector2(ROW_W, 11)
	total.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lab := UiUtil.caption(tr("BETWEEN_SCARS"), Pal.ALARM)
	lab.position = Vector2(0, 1)
	total.add_child(lab)
	var val_text := "+%d" % int(s.get("scars_gained", 0))
	var val := UiUtil.caption(val_text, Pal.ALARM)
	var vw := UiUtil.caption_width(val_text)
	val.position = Vector2(ROW_W - vw, 1)
	total.add_child(val)
	var ic := UiUtil.sprite(SCAR_ICON, 1)
	ic.position = Vector2(ROW_W - vw - 13, 0)
	total.add_child(ic)
	_rows.add_child(total)
	var before_after := UiUtil.caption(tr("BETWEEN_SCARS_BALANCE") % [int(s.get("scars_before", 0)), int(s.get("scars_after", 0))], Pal.SAND)
	before_after.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	before_after.custom_minimum_size = Vector2(ROW_W, 10)
	_rows.add_child(before_after)
	_summary.reset_size()
	# Lata i Ostatnia Szansa ponizej podsumowania (liczba wierszy zalezy od premii).
	var bottom := int(_summary.position.y + _summary.get_combined_minimum_size().y)
	_years.position.y = maxi(YEARS_MIN_Y, bottom + 6)
	_last_chance.position.y = _years.position.y + 42
	_fill_years(s)
	_fill_last_chance(s)


func _row(label: String, value: String) -> Control:
	var r := Control.new()
	r.custom_minimum_size = Vector2(ROW_W, 12)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiUtil.body(label, Pal.SAND)
	# clip/overrun PRZED size – inaczej size przycina sie do minimum (pelnej szerokosci tekstu).
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size = Vector2(ROW_W - 32, 12)
	l.position = Vector2(0, -1)
	r.add_child(l)
	var v := UiUtil.body(value, Pal.BONE)
	v.size = Vector2(34, 12)
	v.position = Vector2(ROW_W - 34, -1)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(v)
	return r


## 2.0 -> "2", 1.25 -> "1,25" (separator z DECIMAL_SEP).
func _num(x: float) -> String:
	if is_equal_approx(x, roundf(x)):
		return str(int(roundf(x)))
	return String.num(x, 2).replace(".", tr("DECIMAL_SEP"))


## „PIERWSZY NAWRÓCONY” -> „Pierwszy nawrócony” (wiersze rozliczenia piszemy Pixelify, jak plansza).
func _cap_first(t: String) -> String:
	var low := t.to_lower()
	return low.left(1).to_upper() + low.substr(1)


func _setup_years() -> void:
	var ic := UiUtil.sprite(YEARS_ICON, 1)
	ic.position = Vector2(0, 0)
	_years.add_child(ic)
	var cap := UiUtil.caption(tr("BETWEEN_YEARS"), Pal.BONE_SHADE)
	cap.position = Vector2(12, 2)
	_years.add_child(cap)
	_years_value = UiUtil.caption("", Pal.BONE)
	_years_value.name = "Value"
	_years_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_years_value.add_theme_font_override(&"font", TIGHT)
	_years_value.position = Vector2(94, 27)
	_years_value.size = Vector2(60, 8)
	_years.add_child(_years_value)
	_years_bar = YearsBar.new()
	_years_bar.name = "Bar"
	_years_bar.position = Vector2(0, 15)
	_years_bar.size = Vector2(154, 9)
	_years.add_child(_years_bar)
	_years_gained = UiUtil.caption("", Pal.FLESH_DARK)
	_years_gained.name = "Gained"
	_years_gained.position = Vector2(0, 27)
	_years_gained.size = Vector2(154, 8)
	_years.add_child(_years_gained)


func _fill_years(s: Dictionary) -> void:
	var goal := maxi(int(s.get("years_goal", Run.stat(&"years_goal"))), 1)
	var after := int(s.get("years_after", Meta.years))
	var before := int(s.get("years_before", after))
	_years_value.text = "%d / %d" % [after, goal]
	_years_gained.text = tr("BETWEEN_YEARS_GAINED") % (after - before)
	var bar := _years_bar as YearsBar
	bar.set_values(before, after, goal)


func _setup_last_chance() -> void:
	_last_chance.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.ASH, 1))
	_lc_caption = UiUtil.caption(tr("BETWEEN_LAST_CHANCE"), Pal.FLESH_DARK)
	_lc_caption.position = Vector2(5, 4)
	_last_chance.add_child(_lc_caption)
	_lc_text = UiUtil.body_native(tr("BETWEEN_LAST_CHANCE_UNUSED"), Pal.ASH_LIGHT)
	_lc_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lc_text.position = Vector2(5, 13)
	_lc_text.size = Vector2(144, 36)
	_lc_text.max_lines_visible = 3
	_last_chance.add_child(_lc_text)


## M7 (plansza 09): uzyta – ramka i podpis ALARM, wynik z last_settlement (last_chance, scars_before_last_chance,
## scars_gained); nieuzyta – ramka ASH, opis zasady.
func _fill_last_chance(s: Dictionary) -> void:
	var lc: Dictionary = s.get("last_chance", {})
	var used := bool(s.get("last_chance_used", false)) and not lc.is_empty()
	_last_chance.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.ALARM if used else Pal.ASH, 1))
	if not used:
		_lc_caption.text = tr("BETWEEN_LAST_CHANCE")
		_lc_caption.add_theme_color_override(&"font_color", Pal.FLESH_DARK)
		_lc_text.text = tr("BETWEEN_LAST_CHANCE_UNUSED")
		_lc_text.add_theme_color_override(&"font_color", Pal.ASH_LIGHT)
		return
	_lc_caption.text = tr("BETWEEN_LAST_CHANCE_USED")
	_lc_caption.add_theme_color_override(&"font_color", Pal.ALARM)
	var before := int(s.get("scars_before_last_chance", s.get("scars_gained", 0)))
	var after := int(s.get("scars_gained", 0))
	var mult := "×" + _num(float(lc.get("scar_mult", 1.0)))
	var key := "BETWEEN_LAST_CHANCE_LOST"
	if bool(lc.get("won", false)):
		key = "BETWEEN_LAST_CHANCE_WON_SAND" if StringName(lc.get("reward", &"")) == &"sand" else "BETWEEN_LAST_CHANCE_WON_SCARS"
	_lc_text.text = tr(key) % [mult, before, after]
	_lc_text.add_theme_color_override(&"font_color", Pal.BONE_SHADE)


# --- Prawa kolumna: drzewko perkow ---

func _setup_scar_box() -> void:
	_scar_box.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.ASH_LIGHT, 1))
	var ic := UiUtil.sprite(SCAR_ICON, 1)
	ic.position = Vector2(5, 4)
	_scar_box.add_child(ic)
	_scar_value = UiUtil.caption("", Pal.BONE)
	_scar_value.name = "Value"
	_scar_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_scar_value.position = Vector2(16, 4)
	_scar_value.size = Vector2(37, 8)
	_scar_box.add_child(_scar_value)


func _build_tree() -> void:
	for c in _tree.get_children():
		_tree.remove_child(c)
		c.queue_free()
	_cells.clear()
	for b in BRANCH_ICONS.size():
		var x := b * COL_STEP
		_tree.add_child(_branch_head(b, x))
		for p: PerkDef in LifeSystem.perks_in_branch(b):
			var row := clampi(p.tier, 1, 3) - 1
			var cell := PerkCell.new()
			cell.set_cell_size(CELL)
			cell.position = Vector2(x, ROW_Y[row])
			cell.setup(p)
			cell.hovered.connect(_on_cell_hovered)
			cell.clicked.connect(_on_cell_clicked)
			_tree.add_child(cell)
			_cells[p.id] = cell
		# Brakujace tiery (dane niepelne) – pusty zablokowany slot w ramce przerywanej.
		for t in 3:
			var has := false
			for p: PerkDef in LifeSystem.perks_in_branch(b):
				if p.tier == t + 1:
					has = true
			if not has:
				var empty := PatternRect.new()
				empty.setup(PatternRect.Pattern.DASHED, Pal.VOID, Pal.ASH)
				empty.position = Vector2(x, ROW_Y[t])
				empty.size = CELL
				_tree.add_child(empty)
	_build_extras()


## Odnogi spoza siatki 8×3 (PerkDef.requires_perk): kafelek compact pod kolumna rodzica, w panelu Sacrifice.
func _build_extras() -> void:
	if _extras == null:
		return
	for c in _extras.get_children():
		_extras.remove_child(c)
		c.queue_free()
	var right_edge := int(_sacrifice.size.x) - 2
	for b in BRANCH_ICONS.size():
		var x := TREE_X + b * COL_STEP - int(_sacrifice.position.x)
		for parent: PerkDef in LifeSystem.perks_in_branch(b):
			for ex: PerkDef in LifeSystem.perk_extras(parent.id):
				var cx := mini(x, right_edge - int(EXTRA_CELL.x))
				var cell := PerkCell.new()
				cell.compact = true
				cell.set_cell_size(EXTRA_CELL)
				cell.position = Vector2(cx, 4)
				cell.setup(ex)
				cell.hovered.connect(_on_cell_hovered)
				cell.clicked.connect(_on_cell_clicked)
				_extras.add_child(cell)
				_cells[ex.id] = cell
				x = cx - int(EXTRA_CELL.x) - 2


func _branch_head(b: int, x: int) -> Panel:
	var head := Panel.new()
	head.name = "Branch%d" % b
	head.position = Vector2(x, 0)
	head.size = Vector2(CELL.x, HEAD_H)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.ASH, 1))
	var tex := BRANCH_ICONS[b]
	var ic := UiUtil.sprite(tex, 1)
	ic.position = Vector2(floori((CELL.x - tex.get_width()) / 2.0), 22 - tex.get_height())
	head.add_child(ic)
	var lab := UiUtil.caption(tr("PERK_BRANCH_" + String(PerkDef.Branch.keys()[b])), Pal.BONE_SHADE)
	# Tekst juz przetlumaczony – bez drugiego tlumaczenia (EN „HELPERS” to tez klucz licznika HELPERS · %d / %d).
	lab.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lab.add_theme_font_override(&"font", TIGHT)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.position = Vector2(1, 23)
	lab.size = Vector2(CELL.x - 2, 8)
	head.add_child(lab)
	return head


func _refresh_perks() -> void:
	if _scar_value != null:
		_scar_value.text = str(Meta.scars)
	for id: StringName in _cells:
		(_cells[id] as PerkCell).refresh()
	_show_detail(_selected)


func _on_cell_hovered(perk_id: StringName) -> void:
	_select(perk_id)


func _on_cell_clicked(perk_id: StringName) -> void:
	_select(perk_id)
	if LifeSystem.can_buy_perk(perk_id):
		LifeSystem.buy_perk(perk_id)


func _on_perk_bought(perk_id: StringName) -> void:
	_refresh_perks()
	if _cells.has(perk_id):
		(_cells[perk_id] as PerkCell).play_bought()


func _select(perk_id: StringName) -> void:
	if _cells.has(_selected):
		(_cells[_selected] as PerkCell).selected = false
		(_cells[_selected] as PerkCell).queue_redraw()
	_selected = perk_id
	if _cells.has(perk_id):
		(_cells[perk_id] as PerkCell).selected = true
		(_cells[perk_id] as PerkCell).queue_redraw()
	_show_detail(perk_id)


## Domyslnie: pierwszy perk do kupienia (kolejnosc galezi, tier), inaczej podpowiedz.
func _select_default() -> void:
	for t in 3:
		for b in BRANCH_ICONS.size():
			for p: PerkDef in LifeSystem.perks_in_branch(b):
				if p.tier == t + 1 and LifeSystem.perk_state(p.id) == PS.AVAILABLE:
					_select(p.id)
					return
	_select(&"")


# --- Szczegoly perka ---

func _setup_detail() -> void:
	_detail.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.ASH, 1))
	_detail_icon = DetailIcon.new()
	_detail_icon.position = Vector2(6, 6)
	_detail.add_child(_detail_icon)
	_detail_name = UiUtil.caption("", Pal.BONE)
	_detail_name.position = Vector2(30, 5)
	_detail_name.size = Vector2(330, 8)
	_detail.add_child(_detail_name)
	_detail_cost_icon = UiUtil.sprite(SCAR_ICON, 1)
	_detail.add_child(_detail_cost_icon)
	_detail_cost = UiUtil.caption("", Pal.BONE)
	_detail_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_detail_cost.position = Vector2(380, 5)
	_detail_cost.size = Vector2(56, 8)
	_detail.add_child(_detail_cost)
	_detail_text = UiUtil.body_native("", Pal.SAND)
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.position = Vector2(30, 14)
	_detail_text.size = Vector2(406, 24)
	_detail_text.max_lines_visible = 2
	_detail_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_detail.add_child(_detail_text)
	_detail_state = UiUtil.caption("", Pal.FLESH_DARK)
	_detail_state.position = Vector2(30, 39)
	_detail_state.size = Vector2(406, 8)
	_detail.add_child(_detail_state)


func _show_detail(perk_id: StringName) -> void:
	if _detail_name == null:
		return
	var p := LifeSystem.perk_def(perk_id) if perk_id != &"" else null
	var cell: PerkCell = _cells.get(perk_id, null)
	(_detail_icon as DetailIcon).cell = cell
	_detail_icon.queue_redraw()
	if p == null:
		_detail_name.text = tr("BETWEEN_PERKS")
		_detail_text.text = tr("BETWEEN_HINT")
		_detail_state.text = ""
		_detail_cost.text = ""
		_detail_cost_icon.visible = false
		return
	var roman: String = ["I", "II", "III"][clampi(p.tier, 1, 3) - 1]
	var parent := LifeSystem.perk_def(p.requires_perk) if p.is_extra() else null
	var parent_name := tr(parent.name_key) if parent != null else String(p.requires_perk)
	_detail_name.text = "%s  ·  %s" % [tr(p.name_key), tr("BETWEEN_EXTRA") % parent_name if p.is_extra() else tr("BETWEEN_TIER") % roman]
	_detail_text.text = tr(p.desc_key)
	_detail_cost.text = str(p.cost_scars)
	var cw := UiUtil.caption_width(_detail_cost.text)
	_detail_cost_icon.visible = true
	_detail_cost_icon.position = Vector2(436 - cw - 13, 4)
	var st := LifeSystem.perk_state(p.id)
	var color := Pal.FLESH_DARK
	match st:
		PS.OWNED:
			_detail_state.text = tr("BETWEEN_STATE_OWNED")
			color = Pal.BONE_SHADE
		PS.AVAILABLE:
			_detail_state.text = tr("BETWEEN_STATE_AVAILABLE") % p.cost_scars
			color = Pal.BONE
		PS.TOO_EXPENSIVE:
			_detail_state.text = tr("BETWEEN_STATE_TOO_EXPENSIVE") % [Meta.scars, p.cost_scars]
			color = Pal.SAND
		PS.COMING_SOON:
			_detail_state.text = tr("BETWEEN_STATE_COMING_SOON")
			color = Pal.FLESH_DARK
		PS.KEY_OWNED:
			_detail_state.text = tr("BETWEEN_STATE_KEY_OWNED")
			color = Pal.BONE_SHADE
		_ when p.is_extra():
			_detail_state.text = tr("BETWEEN_STATE_EXTRA_LOCKED") % parent_name
			color = Pal.ASH_LIGHT
		_:
			var prev: String = ["I", "II", "III"][maxi(p.tier - 2, 0)]
			_detail_state.text = tr("BETWEEN_STATE_LOCKED") % prev
			color = Pal.ASH_LIGHT
	_detail_state.add_theme_color_override(&"font_color", color)
	_detail_cost.add_theme_color_override(&"font_color", Pal.BONE if st == PS.AVAILABLE else Pal.SAND)


# --- Pokoj Ofiary (zablokowany, M8) ---

func _setup_sacrifice() -> void:
	_sacrifice.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.SCAB, 1))
	var ic := UiUtil.sprite(HEART, 1)
	ic.position = Vector2(8, 15)
	_sacrifice.add_child(ic)
	_sac_caption = UiUtil.caption("", Pal.BLOOD)
	_sac_caption.position = Vector2(26, 5)
	_sacrifice.add_child(_sac_caption)
	_sac_text = UiUtil.body_native("", Pal.ASH_LIGHT)
	_sac_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sac_text.max_lines_visible = 2
	_sac_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_sacrifice.add_child(_sac_text)
	_sac_text.position = Vector2(26, 14)
	# Tekst konczy sie przed kolumna KLUCZE (tam kafelki odnog).
	_sac_text.size = Vector2(TREE_X + 6 * COL_STEP - int(_sacrifice.position.x) - 30, 24)
	_extras = Control.new()
	_extras.name = "Extras"
	_extras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sacrifice.add_child(_extras)
	_fill_sacrifice()
	Events.key_unlocked.connect(func(_k: StringName) -> void: _fill_sacrifice())


## Pokoj Ofiary: OTWARTY (Klucz do Kaplicy) albo ZABLOKOWANY.
func _fill_sacrifice() -> void:
	if _sac_caption == null:
		return
	var open := Rooms.is_unlocked(Rooms.CHAPEL)
	_sac_caption.text = tr("BETWEEN_SACRIFICE_OPEN") if open else tr("BETWEEN_SACRIFICE")
	_sac_caption.add_theme_color_override(&"font_color", Pal.BONE_SHADE if open else Pal.BLOOD)
	_sac_text.text = tr("BETWEEN_SACRIFICE_OPEN_DESC") if open else tr("BETWEEN_SACRIFICE_DESC")
	_sac_text.add_theme_color_override(&"font_color", Pal.SAND if open else Pal.ASH_LIGHT)


## Pasek Lat: VOID, wypelnienie BLOOD do stanu sprzed zycia, odzyskane w tym zyciu BONE-SHADE (min 1 px).
class YearsBar extends Control:
	var before: int = 0
	var after: int = 0
	var goal: int = 100

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_values(b: int, a: int, g: int) -> void:
		before = b
		after = a
		goal = maxi(g, 1)
		queue_redraw()

	func _draw() -> void:
		var w := int(size.x)
		var h := int(size.y)
		draw_rect(Rect2(0, 0, w, h), Pal.VOID)
		var inner := w - 2
		var x_before := floori(inner * clampf(float(before) / goal, 0.0, 1.0))
		var x_after := floori(inner * clampf(float(after) / goal, 0.0, 1.0))
		if after > before:
			x_after = maxi(x_after, x_before + 1)
		x_after = mini(x_after, inner)
		if x_before > 0:
			draw_rect(Rect2(1, 1, x_before, h - 2), Pal.BLOOD)
		if x_after > x_before:
			draw_rect(Rect2(1 + x_before, 1, x_after - x_before, h - 2), Pal.BONE_SHADE)
		draw_rect(Rect2(0, 0, w, 1), Pal.ASH)
		draw_rect(Rect2(0, h - 1, w, 1), Pal.ASH)
		draw_rect(Rect2(0, 0, 1, h), Pal.ASH)
		draw_rect(Rect2(w - 1, 0, 1, h), Pal.ASH)


## Ikona perka w szczegolach: ten sam obraz co w kafelku (tekstura albo placeholder) ×1.
class DetailIcon extends Control:
	var cell: PerkCell

	func _init() -> void:
		size = Vector2(16, 16)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if cell == null:
			return
		var icon := cell.get_node_or_null("Icon") as TextureRect
		if icon != null and icon.texture != null:
			draw_texture(icon.texture, Vector2.ZERO)
			return
		draw_rect(Rect2(0, 0, 16, 16), Pal.VOID)
		draw_rect(Rect2(1, 1, 14, 14), Pal.SCAB if cell.state == PerkCell.PS.OWNED else Pal.ASH)
		var tier := clampi(cell.perk.tier, 1, 3)
		var x := floori((16 - (tier * 4 - 2)) / 2.0)
		for i in tier:
			draw_rect(Rect2(x + i * 4, 4, 2, 8), Pal.BONE_SHADE)
