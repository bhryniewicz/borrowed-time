# Widok jednego Gniazda w Piwnicy (plansza 06). Dokladany w kodzie do istniejacego panelu
# Scene/Nests/NestN – uklad sceny bez zmian, tylko nowe wezly-dzieci. Tylko czyta Run.nest(id);
# klikniecia oddaje do Piwnicy sygnalami (intencje wola cellar.gd).
# Specyfikacja: docs/grafika/ekrany/cellar_nests.md.
class_name NestView
extends Node

signal window_pressed(nest_id: int)
signal action_pressed(nest_id: int)
## M6: NAPRAW (TrapSystem.repair) i klik w cel Konstruktora (AutomationSystem.set_auto_build) – intencje wola Piwnica.
signal repair_pressed(nest_id: int)
signal target_pressed(nest_id: int)

const TRAP_SCALE := 3
const VICTIM_SCALE := 2
const FLOOR_Y := 62          # dol sprite'ow w oknie 100×86
const DEATH_HOLD := 0.3      # s: ofiara widoczna w trakcie rozbryzgu / wyciemnienia
const FLASH_TIME := 0.08     # s: blysk ramki (akcja pomocnika, uderzenie Wyroku)
const TIGHT := preload("res://assets/fonts/silkscreen_tight.tres")
const LOOK_TEXTURES: Array[Texture2D] = [
	preload("res://assets/sprites/board/victim.png"),
	preload("res://assets/sprites/board/victimMask.png"),
	preload("res://assets/sprites/board/victimBag.png"),
]
## Kolor ramki gniazda wg typu pulapki (STYL §7 „Pulapki”).
const KIND_FRAME := {
	TrapDef.Kind.VERDICT: Pal.ASH_LIGHT,
	TrapDef.Kind.TRIAL: Pal.SAND,
	TrapDef.Kind.ROULETTE: Pal.BLOOD,
}
const KIND_KEY := {
	TrapDef.Kind.VERDICT: "KIND_VERDICT",
	TrapDef.Kind.TRIAL: "KIND_TRIAL",
	TrapDef.Kind.ROULETTE: "KIND_ROULETTE",
}

var nest_id: int = 0
var highlighted: bool = false
## Ofiara z kolejki, dla ktorej Piwnica pokazuje podglad SIN MATCH (would_sin_match) – {} = brak.
var preview_victim: Dictionary = {}

var _panel: Panel
var _window: Panel
var _type: Label
var _durability: Label
var _hint: Label
var _trap_name: Label
var _bar: ProgressBar
var _frame: Panel
var _hatch: PatternRect
var _content: Control
var _trap_sprite: TextureRect
var _victim_sprite: TextureRect
var _status: Label
var _action: Button
var _particles: CPUParticles2D
var _dark: ColorRect
var _plate_box: Control
var _death_busy: bool = false
var _repair: Button
var _repair_cost: HBoxContainer
var _led_tag: PanelContainer
var _target: Button
var _flash: Panel
var _confirm: bool = false


## panel = istniejacy Scene/Nests/NestN.
func setup(panel: Panel, id: int) -> void:
	name = "NestView"
	nest_id = id
	_panel = panel
	_window = panel.get_node("Window")
	_type = panel.get_node("Type")
	_durability = panel.get_node("Durability")
	_hint = panel.get_node("Window/Hint")
	_trap_name = panel.get_node("TrapName")
	_bar = panel.get_node("DurabilityBar")

	# Kreskowanie zablokowanego gniazda (pod napisem „+1 NEST”).
	_hatch = PatternRect.new().setup(PatternRect.Pattern.HATCH, Pal.VOID_2, Pal.ASH, 4)
	_hatch.name = "LockedHatch"
	_hatch.position = Vector2(1, 1)
	_hatch.size = _window.size - Vector2(2, 2)
	_window.add_child(_hatch)
	_window.move_child(_hatch, 0)

	_content = Control.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.size = _window.size
	_window.add_child(_content)

	_trap_sprite = UiUtil.sprite(null)
	_trap_sprite.name = "Trap"
	_content.add_child(_trap_sprite)
	_victim_sprite = UiUtil.sprite(null)
	_victim_sprite.name = "Victim"
	_content.add_child(_victim_sprite)

	# Tabliczka grzechu nad ofiara (D-016: zawsze widoczna) / podglad SIN MATCH dla ofiary z kolejki.
	_plate_box = Control.new()
	_plate_box.name = "Plates"
	_plate_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate_box.size = _window.size
	_content.add_child(_plate_box)

	_dark = ColorRect.new()
	_dark.name = "DeathDark"
	_dark.color = Pal.VOID
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.visible = false
	_content.add_child(_dark)

	_particles = CPUParticles2D.new()
	_particles.name = "BloodBurst"
	_particles.emitting = false
	_particles.one_shot = true
	_particles.amount = 14
	_particles.lifetime = 0.5
	_particles.explosiveness = 1.0
	_particles.direction = Vector2(0, -1)
	_particles.spread = 70.0
	_particles.initial_velocity_min = 30.0
	_particles.initial_velocity_max = 60.0
	_particles.gravity = Vector2(0, 160)
	_particles.scale_amount_min = 2.0
	_particles.scale_amount_max = 2.0
	_particles.color = Pal.BLOOD
	_content.add_child(_particles)

	_status = UiUtil.caption("", Pal.SAND)
	_status.name = "Status"
	_status.position = Vector2(0, 71)
	_status.size = Vector2(100, 10)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_window.add_child(_status)

	_action = Button.new()
	_action.name = "Action"
	_action.position = Vector2(6, 68)
	_action.size = Vector2(88, 14)
	_action.focus_mode = Control.FOCUS_NONE
	_action.pressed.connect(_on_action)
	_window.add_child(_action)

	# M6: NAPRAW obok ROZBIERZ na zepsutej pulapce + koszt naprawy (czesci + s) u gory okna.
	_repair = Button.new()
	_repair.name = "Repair"
	_repair.focus_mode = Control.FOCUS_NONE
	_repair.visible = false
	_repair.add_theme_font_override(&"font", TIGHT)
	_repair.pressed.connect(func() -> void: repair_pressed.emit(nest_id))
	_window.add_child(_repair)
	_repair_cost = HBoxContainer.new()
	_repair_cost.name = "RepairCost"
	_repair_cost.add_theme_constant_override(&"separation", 1)
	_repair_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_repair_cost.visible = false
	_window.add_child(_repair_cost)
	# M6 (D-051): Proba prowadzona przez Spowiednika – „PIASEK LECI” u gory okna.
	_led_tag = UiUtil.sin_plate(tr("NEST_SAND_FLOWING"), false)
	_led_tag.name = "SandFlowing"
	var lsb := UiUtil.box(Pal.VOID_2, Pal.SAND, 1)
	lsb.content_margin_left = 3
	lsb.content_margin_right = 2
	_led_tag.add_theme_stylebox_override(&"panel", lsb)
	(_led_tag.get_child(0) as Label).add_theme_color_override(&"font_color", Pal.SAND)
	_led_tag.mouse_filter = Control.MOUSE_FILTER_PASS
	_led_tag.tooltip_text = tr("NEST_SAND_FLOWING_TIP")
	_led_tag.visible = false
	_window.add_child(_led_tag)
	# M6: cel Konstruktora (etap 6) – przycisk pod panelem gniazda (na podlodze, y +130).
	_target = Button.new()
	_target.name = "AutoTarget"
	_target.focus_mode = Control.FOCUS_NONE
	_target.position = Vector2(6, 130)
	_target.size = Vector2(100, 11)
	_target.clip_text = true
	_target.add_theme_font_override(&"font", TIGHT)
	_target.add_theme_font_size_override(&"font_size", 8)
	for st: StringName in [&"normal", &"disabled"]:
		_target.add_theme_stylebox_override(st, _tag_box(Pal.VOID_2, Pal.ASH))
	_target.add_theme_stylebox_override(&"hover", _tag_box(Pal.ASH, Pal.BONE_SHADE))
	_target.add_theme_stylebox_override(&"pressed", _tag_box(Pal.ASH, Pal.BONE))
	_target.tooltip_text = tr("AUTO_TARGET_TIP")
	_target.visible = false
	_target.pressed.connect(func() -> void: target_pressed.emit(nest_id))
	panel.add_child(_target)

	# Ramka wg typu pulapki / podswietlenie wyboru gniazda (na wierzchu, sama obwodka 2 px).
	_frame = Panel.new()
	_frame.name = "TypeFrame"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.size = panel.size
	panel.add_child(_frame)
	# Blysk (M6): ramka BONE 2 px na 80 ms – akcja pomocnika / uderzenie Wyroku.
	_flash = Panel.new()
	_flash.name = "Flash"
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.size = panel.size
	_flash.add_theme_stylebox_override(&"panel", UiUtil.frame(Pal.BONE, 2))
	_flash.visible = false
	panel.add_child(_flash)

	_window.gui_input.connect(_on_window_input)
	panel.add_child(self)
	refresh()


func _process(_delta: float) -> void:
	var n := Run.nest(nest_id)
	if n != null and n.has_trap() and n.cooldown > 0.0 and not _death_busy:
		_refresh_status(n)


func set_highlight(value: bool) -> void:
	highlighted = value
	refresh()


## Pelne odswiezenie z Run.nest(nest_id) (nest_changed, Settings.changed, zmiana kolejki).
func refresh() -> void:
	if _death_busy:
		return
	var n := Run.nest(nest_id)
	if n == null:
		_panel.visible = false
		return
	_panel.visible = true
	var locked := not n.unlocked
	_hatch.visible = locked
	_dark.visible = false

	var frame_color := Pal.VOID_2 if locked else Color(0, 0, 0, 0)
	if n.has_trap():
		frame_color = KIND_FRAME.get(n.trap().kind, Pal.ASH_LIGHT)
	if highlighted:
		frame_color = Pal.BONE
	_frame.add_theme_stylebox_override(&"panel", UiUtil.frame(frame_color, 2))
	_frame.visible = frame_color.a > 0.0
	_refresh_target(n)
	_led_tag.visible = false
	_repair.visible = false
	_repair_cost.visible = false

	if locked:
		_type.text = tr("NEST_LOCKED")
		_hint.text = tr("NEST_UNLOCK")
		_durability.text = ""
		_trap_name.text = ""
		_bar.value = 0.0
		_set_sprites(null, null)
		_clear_plates()
		_action.visible = false
		_status.text = ""
		_window.mouse_default_cursor_shape = Control.CURSOR_ARROW
		return

	if not n.has_trap():
		_type.text = tr("NEST_EMPTY")
		_hint.text = tr("NEST_BUILD_HINT")
		_durability.text = ""
		_trap_name.text = ""
		_bar.value = 0.0
		_set_sprites(null, null)
		_clear_plates()
		_action.visible = false
		_status.text = ""
		_window.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		return

	var t := n.trap()
	_type.text = tr(KIND_KEY.get(t.kind, "KIND_VERDICT"))
	_durability.text = tr("NEST_DURABILITY") % [n.durability, n.max_durability]
	_trap_name.text = tr(n.schematic.name_key)
	_bar.value = float(n.durability) / float(maxi(n.max_durability, 1))
	_hint.text = ""
	_set_sprites(_trap_texture(n), LOOK_TEXTURES[clampi(int(n.victim.get("look", 0)), 0, 2)] if n.has_victim() else null)
	_refresh_plates(n)
	_refresh_status(n)
	_window.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


## *Used (krew) po pierwszym uzyciu i gdy zepsuta – tylko przy krwi pelnej; inaczej czysta wersja.
func _trap_texture(n: NestState) -> Texture2D:
	var t := n.trap()
	var used := n.broken or n.durability < n.max_durability
	if used and Settings.blood_full and t.sprite_used != null:
		return t.sprite_used
	return t.sprite_idle


func _refresh_status(n: NestState) -> void:
	if _confirm:
		return
	_action.visible = false
	_action.disabled = false
	_action.position = Vector2(6, 68)
	_action.size = Vector2(88, 14)
	_action.remove_theme_font_override(&"font")
	_repair.visible = false
	_repair_cost.visible = false
	_status.text = ""
	_status.add_theme_color_override(&"font_color", Pal.SAND)
	_led_tag.visible = ResolveSystem.is_trial_led(nest_id)
	if _led_tag.visible:
		var lw := _led_tag.get_combined_minimum_size().x
		_led_tag.position = Vector2(floorf((_window.size.x - lw) / 2.0), 1)
	if n.broken:
		_status.text = tr("NEST_BROKEN")
		_status.add_theme_color_override(&"font_color", Pal.FLESH_DARK)
		_hint.text = ""
		_show_action(tr("NEST_DISMANTLE"), &"")
		_show_repair()
	elif n.has_victim():
		if n.cooldown > 0.0:
			_status.text = tr("NEST_COOLDOWN") % n.cooldown
		elif ResolveSystem.can_pull(nest_id):
			_show_action(tr("NEST_PULL"), &"DangerButton")
		elif _can_open_trial():
			# Proba: klik otwiera ekran 08 (ResolveSystem.open_trial), rzut dopiero tam.
			_show_action(tr("NEST_TRIAL_OPEN"), &"")
		elif ResolveSystem.can_open_roulette(nest_id):
			# M7 Ruletka: klik otwiera okno gry (ResolveSystem.open_roulette) – stawka i szanse dopiero tam.
			_show_action(tr("NEST_ROULETTE_OPEN"), &"")
	else:
		if TrapSystem.can_dismantle(nest_id) and Run.queue.is_empty():
			_status.text = ""
			_show_action(tr("NEST_DISMANTLE"), &"")
		else:
			_status.text = tr("NEST_ADMIT_HINT") if not Run.queue.is_empty() else tr("NEST_WAITING")


## Dzwignia Proby gotowa i zadne okno Proby nie jest otwarte.
func _can_open_trial() -> bool:
	return ResolveSystem.can_pull_trial(nest_id) and ResolveSystem.can_open_trial(nest_id)


func _clear_plates() -> void:
	for c in _plate_box.get_children():
		_plate_box.remove_child(c)
		c.queue_free()


## Tabliczka grzechu nad ofiara w gniezdzie (SIN MATCH: tlo BLOOD + obrys ALARM) albo – gdy gniazdo
## czeka na ofiare – podglad „SIN MATCH” dla ofiary z kolejki (ResolveSystem.would_sin_match).
func _refresh_plates(n: NestState) -> void:
	_clear_plates()
	if n.has_victim():
		var plate := UiUtil.sin_plate(UiUtil.sin_name(n.victim), ResolveSystem.is_sin_match(nest_id))
		if plate != null:
			_plate_box.add_child(plate)
			var w := plate.get_combined_minimum_size().x
			var cx := _victim_sprite.position.x + _victim_sprite.size.x / 2.0
			# Przy „PIASEK LECI” (y 1..12) tabliczka 3 px nizej, nad glowa ofiary.
			plate.position = Vector2(clampf(floorf(cx - w / 2.0), 2.0, _window.size.x - 2.0 - w),
				15 if ResolveSystem.is_trial_led(nest_id) else 12)
	elif n.can_admit() and not preview_victim.is_empty() and ResolveSystem.would_sin_match(nest_id, preview_victim):
		var tag := UiUtil.sin_plate(tr("NEST_SIN_MATCH"), false)
		var sb := UiUtil.box(Pal.VOID_2, Pal.ALARM, 1)
		sb.content_margin_left = 3
		sb.content_margin_right = 2
		tag.add_theme_stylebox_override(&"panel", sb)
		(tag.get_child(0) as Label).add_theme_color_override(&"font_color", Pal.ALARM)
		_plate_box.add_child(tag)
		var w2 := tag.get_combined_minimum_size().x
		tag.position = Vector2(floorf((_window.size.x - w2) / 2.0), 4)


## Zepsuta pulapka: NAPRAW (x 4..50, przycisk kosztu BLOOD) + ROZBIERZ (x 52..96, ASH) i koszt naprawy u gory:
## ikony czesci z liczbami (ALARM, gdy brakuje) + piasek. Szary NAPRAW przy not can_repair (tooltip wyjasnia).
func _show_repair() -> void:
	var cost := TrapSystem.repair_cost(nest_id)
	if cost.is_empty():
		return
	_action.position = Vector2(52, 68)
	_action.size = Vector2(44, 14)
	_action.add_theme_font_override(&"font", TIGHT)
	_action.add_theme_stylebox_override(&"normal", UiUtil.box(Pal.ASH, Pal.VOID, 1))
	_action.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 1))
	_action.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.ASH, Pal.BONE, 1))
	_repair.text = tr("NEST_REPAIR")
	_repair.position = Vector2(4, 68)
	_repair.size = Vector2(46, 14)
	_repair.disabled = not TrapSystem.can_repair(nest_id)
	_repair.tooltip_text = tr("NEST_REPAIR_TIP")
	_repair.visible = true
	for c in _repair_cost.get_children():
		_repair_cost.remove_child(c)
		c.queue_free()
	var parts: Dictionary = cost.get("parts", {})
	for part_id: StringName in parts:
		var p := DB.part(part_id)
		if p != null and p.icon != null:
			_repair_cost.add_child(UiUtil.sprite(p.icon, 1))
		var need := int(parts[part_id])
		var lbl := UiUtil.caption("%d" % need, Pal.ALARM if Run.part_count(part_id) < need else Pal.BONE_SHADE)
		lbl.add_theme_font_override(&"font", TIGHT)
		_repair_cost.add_child(lbl)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(2, 1)
		_repair_cost.add_child(gap)
	var sand := float(cost.get("sand", 0.0))
	var t := UiUtil.caption(UiUtil.format_time(sand), Pal.ALARM if Hourglass.sand <= sand else Pal.SAND)
	t.add_theme_font_override(&"font", TIGHT)
	_repair_cost.add_child(t)
	_repair_cost.visible = true
	_repair_cost.reset_size()
	var w := _repair_cost.get_combined_minimum_size().x
	_repair_cost.position = Vector2(floorf((_window.size.x - w) / 2.0), 2)


## Cel Konstruktora pod gniazdem: tylko przy odblokowanym etapie 6 i odblokowanym gniezdzie.
func _refresh_target(n: NestState) -> void:
	var show := n.unlocked and AutomationSystem.is_stage_unlocked(AutomationSystem.STAGE_BUILD)
	_target.visible = show
	if not show:
		return
	var sid := AutomationSystem.auto_build_target(nest_id)
	var sdef := DB.schematic(sid) if sid != &"" else null
	_target.text = tr("AUTO_TARGET") % tr(sdef.name_key) if sdef != null else tr("AUTO_TARGET_NONE")
	var col := Pal.BONE_SHADE if sdef != null else Pal.FLESH_DARK
	for st: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		_target.add_theme_color_override(st, col)


func _tag_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := UiUtil.box(bg, border, 1)
	sb.content_margin_left = 3
	sb.content_margin_right = 2
	return sb


## Blysk ramki BONE (akcja pomocnika przy tym gniezdzie) – bez ruchu, wiec tez przy reduce_motion.
func flash() -> void:
	_flash.visible = true
	var tw := create_tween()
	tw.tween_interval(FLASH_TIME)
	tw.tween_callback(_flash.set_visible.bind(false))


## Events.trap_hit (M6, Q-009): tylko Wyrok – blysk + wstrzas sprite'a pulapki o 1 px (bez przy reduce_motion).
## Pelna animacja uderzenia w M9 (pendulum_strike, hit_frame).
func play_hit() -> void:
	var n := Run.nest(nest_id)
	if n == null or n.trap() == null or n.trap().kind != TrapDef.Kind.VERDICT:
		return
	flash()
	if Settings.reduce_motion:
		return
	var base := _trap_sprite.position
	var tw := create_tween()
	for offset: Vector2 in [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2.ZERO]:
		tw.tween_callback(_trap_sprite.set_position.bind(base + offset))
		tw.tween_interval(0.03)


func _show_action(text: String, variation: StringName) -> void:
	_action.text = text
	_action.theme_type_variation = variation
	for st: StringName in [&"normal", &"hover", &"pressed"]:
		_action.remove_theme_stylebox_override(st)
	_action.visible = true
	_status.text = ""


func _set_sprites(trap_tex: Texture2D, victim_tex: Texture2D) -> void:
	_trap_sprite.visible = trap_tex != null
	_victim_sprite.visible = victim_tex != null
	var trap_size := Vector2.ZERO
	if trap_tex != null:
		trap_size = trap_tex.get_size() * TRAP_SCALE
		_trap_sprite.texture = trap_tex
		_trap_sprite.size = trap_size
	var victim_size := Vector2.ZERO
	if victim_tex != null:
		victim_size = victim_tex.get_size() * VICTIM_SCALE
		_victim_sprite.texture = victim_tex
		_victim_sprite.size = victim_size
	var gap := 4.0 if victim_tex != null and trap_tex != null else 0.0
	var total := trap_size.x + victim_size.x + gap
	var x0 := floorf((_window.size.x - total) / 2.0)
	_trap_sprite.position = Vector2(x0, FLOOR_Y - trap_size.y)
	_victim_sprite.position = Vector2(x0 + trap_size.x + gap, FLOOR_Y - victim_size.y)


## Smierc w pulapce (Wyrok). Krew pelna: rozbryzg kwadratowych pikseli BLOOD + wstrzas 1 px;
## ograniczona: ofiara znika w wyciemnieniu (STYL §3.7). Potem zwykle odswiezenie (*Used).
func play_death() -> void:
	if not _victim_sprite.visible:
		refresh()
		return
	_death_busy = true
	_clear_plates()
	_action.visible = false
	_status.text = ""
	var rect := Rect2(_victim_sprite.position, _victim_sprite.size)
	if Settings.blood_full:
		_particles.position = rect.get_center()
		_particles.restart()
		_victim_sprite.visible = false
		if not Settings.reduce_motion:
			_shake()
	else:
		_dark.position = rect.position
		_dark.size = rect.size
		_dark.visible = true
	var tw := create_tween()
	tw.tween_interval(DEATH_HOLD)
	tw.tween_callback(_end_death)


func _end_death() -> void:
	_death_busy = false
	refresh()


## Wstrzas zawartosci okna o 1 px (tylko cale piksele), 4 kroki po 40 ms.
func _shake() -> void:
	var tw := create_tween()
	for offset: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO]:
		tw.tween_callback(_content.set_position.bind(offset))
		tw.tween_interval(0.04)


## Dzwignia i rozbiorka zepsutej – od razu; rozbiorka sprawnej pulapki wymaga drugiego klikniecia
## („NA PEWNO?”, 2 s), bo zabiera trwalosc i polowe czesci.
func _on_action() -> void:
	var n := Run.nest(nest_id)
	if n == null:
		return
	if ResolveSystem.can_pull(nest_id) or _can_open_trial() or n.broken or _confirm:
		_confirm = false
		action_pressed.emit(nest_id)
		return
	if TrapSystem.can_dismantle(nest_id):
		_confirm = true
		_action.text = tr("NEST_DISMANTLE_CONFIRM")
		var tw := create_tween()
		tw.tween_interval(2.0)
		tw.tween_callback(_cancel_confirm)


func _cancel_confirm() -> void:
	if _confirm:
		_confirm = false
		refresh()


func _on_window_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		window_pressed.emit(nest_id)
