# Panel AUTOMATYZACJA w Piwnicy (M6) – nowy wezel obok dymka demona (Scene, x 324..476, y 12..90);
# uklad cellar.tscn bez zmian. Tylko czyta stan (AutomationSystem, HelperSystem) i slucha Events.
# Etapy 1–7 (is_stage_unlocked), licznik zsypu (time_to_chute + szanse chute_chance), licznik Warsztatu
# (time_to_craft, workshop_target), ostatni komunikat (chute_dropped / part_crafted / trap_repaired /
# automation_unlocked). Specyfikacja: docs/grafika/ekrany/cellar_automation.md.
class_name AutomationPanel
extends Panel

const PANEL_SIZE := Vector2(152, 78)
const CHIP := 20
const CHIP_STEP := 21
const TOAST_TIME := 3.0
## Etapy 2 i 3 pokazuja ikone pomocnika; pozostale – numer (ikony etapow: missing, ui_stage_<n>).
const STAGE_ICONS := {
	2: preload("res://assets/sprites/helpers/helper_executioner_icon.png"),
	3: preload("res://assets/sprites/helpers/helper_confessor_icon.png"),
}
const CHUTE_ICON := preload("res://assets/sprites/board/cog.png")
const TIGHT := preload("res://assets/fonts/silkscreen_tight.tres")

var _chips: Array[Control] = []
var _stage_line: Label
var _chute: Label
var _chute_odds: HBoxContainer
var _workshop: Label
## Q-043: przelacznik WL./WYL. Warsztatu (stan w Meta – widoczny tez przy zablokowanym etapie 5).
var _ws_toggle: Button
var _workshop_icon: TextureRect
var _toast: Label
var _toast_left: float = 0.0
var _last_chute: int = -1
var _last_craft: int = -2
var _hover_stage: int = -1
var _unlocked_sig: String = ""
var _focus_tween: Tween


func _init() -> void:
	name = "Automation"
	position = Vector2(324, 12)
	size = PANEL_SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.ASH, 1))


func _ready() -> void:
	var title := UiUtil.caption(tr("AUTOMATION_TITLE"), Pal.FLESH_DARK)
	title.position = Vector2(4, 2)
	add_child(title)
	for i in AutomationSystem.STAGE_COUNT:
		var chip := StageChip.new()
		chip.stage = i + 1
		chip.icon = STAGE_ICONS.get(i + 1, null)
		chip.position = Vector2(3 + i * CHIP_STEP, 12)
		chip.size = Vector2(CHIP, CHIP)
		chip.mouse_entered.connect(func() -> void: _set_hover(chip.stage))
		chip.mouse_exited.connect(func() -> void: _set_hover(-1))
		add_child(chip)
		_chips.append(chip)
	_stage_line = UiUtil.caption("", Pal.SAND)
	_stage_line.add_theme_font_override(&"font", TIGHT)
	_stage_line.position = Vector2(4, 34)
	_stage_line.size = Vector2(144, 9)
	_stage_line.clip_text = true
	add_child(_stage_line)

	# Zsyp: „ZSYP 7:12” + szanse czesci (ikona + %) – uczciwe szanse (KONCEPT §9).
	var chute_ic := UiUtil.sprite(CHUTE_ICON, 1)
	chute_ic.position = Vector2(4, 45)
	add_child(chute_ic)
	_chute = UiUtil.caption("", Pal.SAND)
	_chute.name = "Chute"
	_chute.position = Vector2(18, 46)
	_chute.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_chute)
	_chute_odds = HBoxContainer.new()
	_chute_odds.name = "ChuteOdds"
	_chute_odds.position = Vector2(70, 45)
	_chute_odds.add_theme_constant_override(&"separation", 1)
	_chute_odds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chute_odds)
	_build_odds()

	_workshop_icon = UiUtil.sprite(null, 1)
	_workshop_icon.position = Vector2(4, 57)
	add_child(_workshop_icon)
	_workshop = UiUtil.caption("", Pal.SAND)
	_workshop.name = "Workshop"
	_workshop.position = Vector2(18, 58)
	_workshop.mouse_filter = Control.MOUSE_FILTER_PASS
	_workshop.add_theme_font_override(&"font", TIGHT)
	_workshop.clip_text = true
	_workshop.size = Vector2(98, 9)
	add_child(_workshop)
	_ws_toggle = Button.new()
	_ws_toggle.name = "WorkshopToggle"
	_ws_toggle.focus_mode = Control.FOCUS_NONE
	_ws_toggle.toggle_mode = false
	_ws_toggle.position = Vector2(118, 56)
	_ws_toggle.size = Vector2(30, 11)
	_ws_toggle.add_theme_font_override(&"font", TIGHT)
	_ws_toggle.add_theme_font_size_override(&"font_size", 8)
	_ws_toggle.tooltip_text = tr("WORKSHOP_TOGGLE_TIP")
	_ws_toggle.pressed.connect(func() -> void:
		AutomationSystem.set_workshop_enabled(not AutomationSystem.is_workshop_enabled()))
	add_child(_ws_toggle)

	_toast = UiUtil.caption("", Pal.BONE)
	_toast.name = "Toast"
	_toast.add_theme_font_override(&"font", TIGHT)
	_toast.position = Vector2(4, 67)
	_toast.size = Vector2(144, 9)
	_toast.clip_text = true
	add_child(_toast)

	Events.life_started.connect(refresh)
	Events.helper_joined.connect(func(_s: StringName, _h: StringName) -> void: refresh())
	Events.automation_unlocked.connect(_on_stage_unlocked)
	Events.chute_dropped.connect(_on_chute_dropped)
	Events.part_crafted.connect(_on_part_crafted)
	Events.trap_repaired.connect(_on_trap_repaired)
	Events.workshop_toggled.connect(func(_on: bool) -> void:
		_last_craft = -2
		_refresh_toggle()
		_update_timers())
	refresh()


func refresh() -> void:
	for c: Control in _chips:
		(c as StageChip).unlocked = AutomationSystem.is_stage_unlocked((c as StageChip).stage)
		c.tooltip_text = _stage_tip((c as StageChip).stage)
		c.queue_redraw()
	_unlocked_sig = str(AutomationSystem.unlocked_stages())
	_refresh_stage_line()
	_last_chute = -1
	_last_craft = -2
	_update_timers()
	_chute.tooltip_text = tr("CHUTE_TIP") % [UiUtil.format_time(Run.stat(&"chute_interval_s")), int(Run.stat(&"chute_parts"))]


func _process(delta: float) -> void:
	# Etapy 2–3 zaleza od pomocnikow, 4–7 od perkow – tani podpis zamiast nasluchu wielu sygnalow.
	var sig := str(AutomationSystem.unlocked_stages())
	if sig != _unlocked_sig:
		refresh()
	_update_timers()
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast.text = ""


## Napisy liczników tylko przy zmianie pelnej sekundy.
func _update_timers() -> void:
	var c := int(ceil(AutomationSystem.time_to_chute()))
	if c != _last_chute:
		_last_chute = c
		_chute.text = tr("CHUTE_LINE") % UiUtil.format_time(c)
	var t := AutomationSystem.time_to_craft()
	var w := -1 if t < 0.0 else int(ceil(t))
	var target := AutomationSystem.workshop_target() if w >= 0 else &""
	var key := w * 1000 + (target.hash() % 997 if target != &"" else 0)
	if key == _last_craft:
		return
	_last_craft = key
	_refresh_toggle()
	if w >= 0 and not AutomationSystem.is_workshop_enabled():
		# Wylaczony: licznik stoi – stan „WYL.” zamiast czasu, wyszarzony, bez ikony czesci.
		_workshop.text = tr("WORKSHOP_OFF_LINE")
		_workshop.add_theme_color_override(&"font_color", Pal.ASH_LIGHT)
		_workshop_icon.visible = false
		_workshop.tooltip_text = tr("WORKSHOP_TOGGLE_TIP")
		return
	if w < 0:
		_workshop.text = tr("WORKSHOP_CLOSED")
		_workshop.add_theme_color_override(&"font_color", Pal.ASH_LIGHT)
		_workshop_icon.visible = false
		_workshop.tooltip_text = ""
		return
	_workshop.text = tr("WORKSHOP_LINE") % UiUtil.format_time(w)
	_workshop.add_theme_color_override(&"font_color", Pal.SAND)
	var p := DB.part(target) if target != &"" else null
	_workshop_icon.visible = p != null and p.icon != null
	if _workshop_icon.visible:
		_workshop_icon.texture = p.icon
		_workshop_icon.size = p.icon.get_size()
	_workshop.tooltip_text = tr("WORKSHOP_TIP") % [UiUtil.format_time(Run.stat(&"workshop_craft_s")),
		tr(p.name_key) if p != null else "-", AutomationSystem.craft_cost(target) if p != null else 0]


## WL. = przycisk kosztu w stanie „aktywny” (VOID-2, ramka SAND, tekst BONE); WYL. = VOID, ramka ASH,
## tekst ASH-LIGHT. Stan napisem, nie tylko kolorem.
func _refresh_toggle() -> void:
	if _ws_toggle == null:
		return
	var on := AutomationSystem.is_workshop_enabled()
	_ws_toggle.text = tr("WORKSHOP_ON") if on else tr("WORKSHOP_OFF")
	var bg := Pal.VOID_2 if on else Pal.VOID
	var border := Pal.SAND if on else Pal.ASH
	for st: StringName in [&"normal", &"pressed"]:
		_ws_toggle.add_theme_stylebox_override(st, UiUtil.box(bg, border, 1))
	_ws_toggle.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH, Pal.BONE_SHADE, 1))
	var fc := Pal.BONE if on else Pal.ASH_LIGHT
	for st: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		_ws_toggle.add_theme_color_override(st, fc)


func _build_odds() -> void:
	for c in _chute_odds.get_children():
		_chute_odds.remove_child(c)
		c.queue_free()
	for p: PartDef in AutomationSystem.chute_parts():
		if p.icon != null:
			var ic := UiUtil.sprite(p.icon, 1)
			_chute_odds.add_child(ic)
		var pct := UiUtil.caption("%d" % roundi(AutomationSystem.chute_chance(p.id) * 100.0), Pal.BONE_SHADE)
		pct.add_theme_font_override(&"font", TIGHT)
		pct.tooltip_text = tr(p.name_key)
		_chute_odds.add_child(pct)
	# Szanse do prawej krawedzi (licznik zsypu zostaje po lewej).
	_chute_odds.reset_size()
	_chute_odds.position.x = PANEL_SIZE.x - 3.0 - _chute_odds.get_combined_minimum_size().x


func _set_hover(stage: int) -> void:
	_hover_stage = stage
	_refresh_stage_line()


## Linia pod etapami: najechany etap albo najwyzszy odblokowany.
func _refresh_stage_line() -> void:
	var s := _hover_stage
	if s < 0:
		var st := AutomationSystem.unlocked_stages()
		s = st[st.size() - 1] if not st.is_empty() else 1
	var on := AutomationSystem.is_stage_unlocked(s)
	_stage_line.text = tr("STAGE_LINE") % [s, tr("STAGE_%d" % s) if on else tr("STAGE_LOCKED")]
	_stage_line.add_theme_color_override(&"font_color", Pal.BONE_SHADE if on else Pal.ASH_LIGHT)


func _stage_tip(stage: int) -> String:
	var desc := tr("STAGE_%d_DESC" % stage)
	if not AutomationSystem.is_stage_unlocked(stage):
		desc += " " + (tr("STAGE_LOCKED_HELPER") if stage <= 3 else tr("STAGE_LOCKED_PERK"))
	return tr("STAGE_TIP") % [stage, tr("STAGE_%d" % stage), desc]


func _show_toast(text: String, color: Color = Pal.BONE) -> void:
	_toast.text = text
	_toast.add_theme_color_override(&"font_color", color)
	_toast_left = TOAST_TIME


func _part_name(part_id: StringName) -> String:
	var p := DB.part(part_id)
	return tr(p.name_key) if p != null else String(part_id)


func _on_stage_unlocked(stage: int) -> void:
	refresh()
	_show_toast(tr("TOAST_STAGE") % [stage, tr("STAGE_%d" % stage)], Pal.BONE)


func _on_chute_dropped(part_id: StringName, count: int) -> void:
	_show_toast(tr("TOAST_CHUTE") % [count, _part_name(part_id)])


func _on_part_crafted(part_id: StringName) -> void:
	_last_craft = -2
	_show_toast(tr("TOAST_CRAFT") % _part_name(part_id))


func _on_trap_repaired(nest_id: int) -> void:
	_show_toast(tr("TOAST_REPAIRED") % (nest_id + 1), Pal.BONE_SHADE)


## M8 (Warsztat w zakladce POMIESZCZENIA): wskazanie panelu – linia pod etapami pokazuje etap 5, ramka mruga
## BONE 3 razy (reduce_motion: ramka BONE przytrzymana bez mrugania), potem wraca do zwyklego stanu.
func focus_workshop() -> void:
	_set_hover(AutomationSystem.STAGE_WORKSHOP)
	if _focus_tween != null and _focus_tween.is_valid():
		_focus_tween.kill()
	_focus_tween = create_tween()
	var steps := 1 if Settings.reduce_motion else 3
	for i in steps:
		_focus_tween.tween_callback(func() -> void: add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.BONE, 1)))
		_focus_tween.tween_interval(0.6 if Settings.reduce_motion else 0.15)
		_focus_tween.tween_callback(func() -> void: add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.ASH, 1)))
		_focus_tween.tween_interval(0.15)
	_focus_tween.tween_interval(TOAST_TIME)
	_focus_tween.tween_callback(func() -> void: _set_hover(-1))


## Etap 20×20: odblokowany – VOID-2, ramka SAND, numer BONE / ikona; zablokowany – VOID, ramka ASH,
## numer ASH-LIGHT, ikona jako sylwetka (stan nie tylko kolorem: kreskowanie zablokowanego).
class StageChip extends Control:
	var stage: int = 1
	var unlocked: bool = false
	var icon: Texture2D
	var _dim: Texture2D

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var w := int(size.x)
		var h := int(size.y)
		draw_rect(Rect2(0, 0, w, h), Pal.VOID_2 if unlocked else Pal.VOID)
		if not unlocked:
			for y in range(1, h - 1):
				for x in range(1, w - 1):
					if (x + y) % 4 == 0:
						draw_rect(Rect2(x, y, 1, 1), Pal.VOID_2)
		var border := Pal.SAND if unlocked else Pal.ASH
		draw_rect(Rect2(0, 0, w, 1), border)
		draw_rect(Rect2(0, h - 1, w, 1), border)
		draw_rect(Rect2(0, 0, 1, h), border)
		draw_rect(Rect2(w - 1, 0, 1, h), border)
		if icon != null:
			var tex := icon
			if not unlocked:
				if _dim == null:
					_dim = UiUtil.silhouette(icon, Pal.ASH, Pal.VOID)
				tex = _dim
			draw_texture(tex, ((size - icon.get_size()) / 2.0).floor())
			return
		var txt := str(stage)
		var f := UiUtil.SILK
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_string(f, Vector2(floorf((w - tw) / 2.0), 13), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
			Pal.BONE if unlocked else Pal.ASH_LIGHT)
