# Ekran Proby „Zabic czy ocalic” (plansza 08, STYL §8 „08”) – nakladka CanvasLayer nad Piwnica.
# Pauze &"trial" robi ResolveSystem.open_trial/close_trial; ekran reaguje na Events.trial_opened/closed,
# czyta stan (trial_chance – UI NIE liczy szansy), wola intencje trial_help/trial_hinder/pull_lever.
# M7: panel ZAKLAD („PLACE A BET”, TrialBetPanel) w prawej kolumnie pod cytatem demona; po zakladzie HELP/HINDER
# wyszarzone (system: szansa zamrozona), wynik zakladu po napieciu razem z wynikiem Proby.
# Specyfikacja: docs/grafika/ekrany/trial_screen.md.
extends CanvasLayer

const VICTIM_SCALE := 4
const TRAP_SCALE := 5
const DISC_RADIUS := 90
const TENSION := 0.5        # s napiecia przed pokazaniem wyniku (STYL §9 / ekrany-ui)
const FLASH_STEP := 0.1     # s: rozblysk BONE przy przezyciu (2 mrugniecia)
const TYPE_CPS := 40.0      # znaki/s dymka demona
const BLOOD_ICON := preload("res://assets/sprites/board/blood.png")

var nest_id: int = -1
## Kopia ofiary z chwili otwarcia (po rzucie gniazdo jest puste, a wynik zostaje na ekranie).
var _victim: Dictionary = {}
var _trap: TrapDef = null
var _resolved: bool = false
var _survived: bool = false
var _chance_used: float = 0.0
var _particles: CPUParticles2D
var _type_tween: Tween
var _pending_line: String = ""
## M6: Proba prowadzona przez Spowiednika (ResolveSystem.is_trial_led) – piasek leci (D-051).
var _led: bool = false
## M7: panel ZAKLAD (docs/grafika/ekrany/trial_screen.md).
var _bet: TrialBetPanel

@onready var _stage: Panel = %Stage
@onready var _disc: PixelDisc = %Disc
@onready var _title: Label = %Title
@onready var _result: Label = %Result
@onready var _figures: Control = %Figures
@onready var _victim_rect: TextureRect = %Victim
@onready var _victim_overlay: TextureRect = %VictimOverlay
@onready var _trap_rect: TextureRect = %Trap
@onready var _tags: HBoxContainer = %Tags
@onready var _task: Label = %Task
@onready var _dies_label: Label = %DiesLabel
@onready var _survives_label: Label = %SurvivesLabel
@onready var _bar: ProgressBar = %ChanceBar
@onready var _help: Button = %Help
@onready var _hinder: Button = %Hinder
@onready var _result_info: Label = %ResultInfo
@onready var _time: Label = %Time
@onready var _pill: PanelContainer = $Root/Stage/Pill
@onready var _close: Button = %Close
@onready var _outcomes: Panel = %Outcomes
@onready var _dies: Label = %Dies
@onready var _survives: Label = %Survives
@onready var _quote: Label = %Text
@onready var _odds: Label = %Odds
@onready var _pull: Button = %Pull
@onready var _done: Button = %Done


func _ready() -> void:
	visible = false
	_stage.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.VOID, 2))
	_disc.setup(Pal.ASH, DISC_RADIUS)
	_outcomes.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.ASH, 1))
	_title.add_theme_color_override(&"font_color", Pal.SAND)
	_time.add_theme_color_override(&"font_color", Pal.VOID)
	_task.add_theme_color_override(&"font_color", Pal.BONE)
	_dies_label.add_theme_color_override(&"font_color", Pal.ALARM)
	_survives_label.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
	_dies.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
	_survives.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
	_odds.add_theme_color_override(&"font_color", Pal.FLESH_DARK)
	_result_info.add_theme_color_override(&"font_color", Pal.SAND)
	_dies.add_theme_constant_override(&"line_spacing", -2)
	_survives.add_theme_constant_override(&"line_spacing", -2)
	_quote.add_theme_constant_override(&"line_spacing", -2)
	_task.add_theme_constant_override(&"line_spacing", -1)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		_close.add_theme_color_override(state, Pal.ALARM)
	_close.add_theme_font_override(&"font", UiUtil.SILK)
	_close.add_theme_font_size_override(&"font_size", 8)
	# HELP (plansza 08): ASH + ramka ASH-LIGHT, tekst BONE; HINDER = domyslny przycisk kosztu (BLOOD).
	_help.add_theme_stylebox_override(&"normal", UiUtil.box(Pal.ASH, Pal.VOID, 2, 2))
	_help.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 2, 2))
	_help.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.ASH, Pal.BONE, 2, 2))
	_hinder.icon = BLOOD_ICON
	_hinder.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for b: Button in [_help, _hinder]:
		b.add_theme_stylebox_override(&"disabled", UiUtil.box(Pal.VOID_2, Pal.VOID, 2, 2))
		b.add_theme_color_override(&"font_disabled_color", Pal.FLESH_DARK)

	_particles = CPUParticles2D.new()
	_particles.name = "BloodBurst"
	_particles.emitting = false
	_particles.one_shot = true
	_particles.amount = 28
	_particles.lifetime = 0.6
	_particles.explosiveness = 1.0
	_particles.direction = Vector2(0, -1)
	_particles.spread = 80.0
	_particles.initial_velocity_min = 40.0
	_particles.initial_velocity_max = 90.0
	_particles.gravity = Vector2(0, 200)
	_particles.scale_amount_min = 3.0
	_particles.scale_amount_max = 3.0
	_particles.color = Pal.BLOOD
	_figures.add_child(_particles)

	_bet = TrialBetPanel.new()
	_bet.position = Vector2(10, 156)
	$Root/Side.add_child(_bet)
	Events.trial_bet_changed.connect(_on_bet_changed)

	_close.pressed.connect(_on_close)
	_done.pressed.connect(_on_close)
	_help.pressed.connect(func() -> void: ResolveSystem.trial_help(nest_id))
	_hinder.pressed.connect(func() -> void: ResolveSystem.trial_hinder(nest_id))
	_pull.pressed.connect(_on_pull)
	Events.trial_opened.connect(open)
	Events.trial_closed.connect(_on_trial_closed)
	Events.trial_changed.connect(_on_trial_changed)
	Events.trial_resolved.connect(_on_trial_resolved)
	Events.sand_changed.connect(_on_sand_changed)
	Events.blood_changed.connect(func(_b: int) -> void: _refresh_buttons())
	Events.demon_spoke.connect(_on_demon_spoke)
	Settings.changed.connect(_on_settings_changed)
	if ResolveSystem.is_trial_open():
		open(ResolveSystem.trial_nest)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		_on_close()
		get_viewport().set_input_as_handled()


## Otwiera widok dla gniazda (Events.trial_opened – pauza juz na stosie).
func open(for_nest: int) -> void:
	var n := Run.nest(for_nest)
	if n == null or n.trap() == null:
		return
	nest_id = for_nest
	_victim = n.victim.duplicate()
	_pending_line = ""
	_trap = n.trap()
	_led = ResolveSystem.is_trial_led(for_nest)
	_apply_pill()
	_resolved = false
	_survived = false
	_title.text = tr("TRIAL_TITLE") % tr(_trap.name_key)
	_title.visible = true
	_result.visible = false
	_result_info.visible = false
	_task.text = tr(_trap.task_key) if not _trap.task_key.is_empty() else ""
	_quote.text = tr("TRIAL_DEMON_QUOTE")
	_quote.visible_characters = -1
	_odds.text = tr("TRIAL_ODDS_NOTE")
	_pull.visible = true
	_done.visible = false
	_help.visible = true
	_hinder.visible = true
	_set_figures()
	_fill_tags()
	_refresh_outcomes()
	_refresh_chance()
	_on_sand_changed(Hourglass.sand)
	_bet.open(for_nest)
	visible = true


func _on_trial_closed(_id: int) -> void:
	visible = false
	nest_id = -1
	_victim = {}


func _on_close() -> void:
	ResolveSystem.close_trial()


func _on_pull() -> void:
	ResolveSystem.pull_lever(nest_id)


func _on_trial_changed(id: int) -> void:
	if id != nest_id or _resolved:
		return
	_refresh_chance()
	_refresh_outcomes()


func _on_sand_changed(sand: float) -> void:
	if nest_id == -1:
		return
	var total := int(ceil(maxf(sand, 0.0)))
	var mmss := "%02d:%02d" % [floori(total / 60.0), total % 60]
	# M6 (D-051): Proba prowadzona przez Spowiednika nie pauzuje – zamiast „CZAS STOI” pigulka „PIASEK LECI”.
	if _flowing():
		_time.text = tr("TRIAL_SAND_FLOWING") % mmss
	else:
		_time.text = tr("BUILD_TIME_PAUSED") % mmss
	_refresh_buttons()


## Pigulka czasu: zwykla (DemonBubble, „CZAS STOI”) albo „PIASEK LECI” – VOID-2 z ramka SAND, tekst SAND.
func _apply_pill() -> void:
	if _flowing():
		var sb := UiUtil.box(Pal.VOID_2, Pal.SAND, 1)
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		_pill.add_theme_stylebox_override(&"panel", sb)
		_time.add_theme_color_override(&"font_color", Pal.SAND)
		_pill.tooltip_text = tr("NEST_SAND_FLOWING_TIP")
		_pill.mouse_filter = Control.MOUSE_FILTER_PASS
	else:
		_pill.remove_theme_stylebox_override(&"panel")
		_time.add_theme_color_override(&"font_color", Pal.VOID)
		_pill.tooltip_text = ""


## Proba Spowiednika leci, dopoki nie stoi zaklad (place_trial_bet pauzuje &"gamble" – D-066).
func _flowing() -> bool:
	return _led and not Hourglass.is_paused()


## M7: zaklad postawiony / wycofany – HELP/HINDER (blokuje system), pigulka czasu, podpowiedz.
func _on_bet_changed(id: int) -> void:
	if id != nest_id:
		return
	_apply_pill()
	_on_sand_changed(Hourglass.sand)
	var tip := tr("TRIAL_BET_LOCKS_HELP") if ResolveSystem.has_trial_bet() else ""
	_help.tooltip_text = tip
	_hinder.tooltip_text = tip


# --- Postacie, tabliczki, opis ---

func _set_figures() -> void:
	var look := clampi(int(_victim.get("look", 0)), 0, NestView.LOOK_TEXTURES.size() - 1)
	var vtex: Texture2D = NestView.LOOK_TEXTURES[look]
	_victim_rect.texture = vtex
	_victim_rect.size = vtex.get_size() * VICTIM_SCALE
	_victim_rect.visible = true
	_victim_overlay.visible = false
	_victim_overlay.size = _victim_rect.size
	_figures.position = Vector2(140, 80)
	_set_trap_texture()


## Waga: czysta przed rzutem; po smierci *Used tylko przy krwi pelnej (D-018, jak M2).
func _set_trap_texture() -> void:
	var tex: Texture2D = _trap.sprite_idle
	if _resolved and not _survived and Settings.blood_full and _trap.sprite_used != null:
		tex = _trap.sprite_used
	_trap_rect.texture = tex
	if tex != null:
		var sz := tex.get_size() * TRAP_SCALE
		_trap_rect.size = sz
		_trap_rect.position = Vector2(_trap_rect.position.x, 92 - sz.y)


func _fill_tags() -> void:
	for c in _tags.get_children():
		_tags.remove_child(c)
		c.queue_free()
	var matched := ResolveSystem.is_sin_match(nest_id)
	var plate := UiUtil.sin_plate(UiUtil.sin_name(_victim), matched)
	if plate != null:
		_tags.add_child(plate)
	if matched:
		# Tag SIN MATCH: obrys ALARM, napis ALARM (plansza 08); premia wg TrapDef.sin_match_kind.
		var key := "TRIAL_SIN_MATCH_BLOOD"
		var pct := roundi(Run.stat(&"sin_match_blood") * 100.0)
		if _trap.sin_match_kind == TrapDef.SinMatch.SURVIVAL:
			key = "TRIAL_SIN_MATCH_SURVIVAL"
			pct = roundi(Run.stat(&"sin_match_survival") * 100.0)
		var tag := UiUtil.sin_plate(tr(key) % pct, false)
		var sb := UiUtil.box(Pal.VOID_2, Pal.ALARM, 1)
		sb.content_margin_left = 3
		sb.content_margin_right = 2
		tag.add_theme_stylebox_override(&"panel", sb)
		(tag.get_child(0) as Label).add_theme_color_override(&"font_color", Pal.ALARM)
		_tags.add_child(tag)
	if _led:
		# Bonus Spowiednika (juz w trial_chance) – podpis, skad wyzsza szansa.
		var ctag := UiUtil.sin_plate(tr("TRIAL_CONFESSOR_BONUS") % roundi(Run.stat(&"confessor_survival_bonus") * 100.0), false)
		var csb := UiUtil.box(Pal.VOID_2, Pal.SAND, 1)
		csb.content_margin_left = 3
		csb.content_margin_right = 2
		ctag.add_theme_stylebox_override(&"panel", csb)
		(ctag.get_child(0) as Label).add_theme_color_override(&"font_color", Pal.SAND)
		_tags.add_child(ctag)


# --- Szansa, przyciski, wyniki ---

## Pasek DIES/SURVIVES: wypelnienie ALARM = szansa smierci, tlo SAND = przezycie (DeathBar).
func _refresh_chance() -> void:
	var survive_pct := ResolveSystem.trial_chance_percent(nest_id)
	var chance := ResolveSystem.trial_chance(nest_id)
	if _resolved:
		chance = _chance_used
		survive_pct = roundi(_chance_used * 100.0)
	_bar.value = 1.0 - chance
	_dies_label.text = tr("TRIAL_DIES") % (100 - survive_pct)
	_survives_label.text = tr("TRIAL_SURVIVES") % survive_pct
	_refresh_buttons()


func _refresh_buttons() -> void:
	if nest_id == -1:
		return
	var help_pct := roundi(Run.stat(&"trial_help_bonus") * 100.0)
	var hinder_pct := roundi(Run.stat(&"trial_hinder_bonus") * 100.0)
	_help.text = tr("TRIAL_HELP") % [help_pct, UiUtil.format_time(ResolveSystem.trial_help_cost())]
	_hinder.text = tr("TRIAL_HINDER") % [hinder_pct, ResolveSystem.trial_hinder_cost()]
	_help.disabled = _resolved or not ResolveSystem.can_trial_help(nest_id)
	_hinder.disabled = _resolved or not ResolveSystem.can_trial_hinder(nest_id)
	_pull.disabled = _resolved or not ResolveSystem.can_pull_trial(nest_id)


func _refresh_outcomes() -> void:
	if _resolved:
		return
	var o := ResolveSystem.trial_outcomes(nest_id)
	var dies: Dictionary = o.get("dies", {})
	_dies.text = tr("TRIAL_OUTCOME_DIES") % [int(dies.get("souls", 0)), int(dies.get("blood", 0))]
	_survives.text = tr("TRIAL_OUTCOME_SURVIVES") % _required_steps()


## Ile rozmow bedzie potrzebowal Ocalaly z tej ofiary (Q-022).
func _required_steps() -> int:
	return ConversionSystem.required_steps_for(_victim)


# --- Wynik ---

func _on_trial_resolved(id: int, _victim_id: StringName, survived: bool, chance: float) -> void:
	if id != nest_id:
		return
	_resolved = true
	_survived = survived
	_chance_used = chance
	_bet.hold()
	_refresh_chance()
	_pull.disabled = true
	_close.disabled = true
	# Napiecie: 0,5 s bez wyniku, potem wynik.
	_title.text = tr("TRIAL_ROLLING")
	var tw := create_tween()
	tw.tween_interval(TENSION)
	tw.tween_callback(_show_result)


func _show_result() -> void:
	if nest_id == -1:
		return
	_close.disabled = false
	_title.visible = false
	_result.visible = true
	_result.text = tr("TRIAL_RESULT_SURVIVED") if _survived else tr("TRIAL_RESULT_DIED")
	_result.add_theme_color_override(&"font_color", Pal.BONE if _survived else Pal.ALARM)
	_help.visible = false
	_hinder.visible = false
	_result_info.visible = true
	var pct := roundi(_chance_used * 100.0)
	if _survived:
		_result_info.text = tr("TRIAL_RESULT_INFO_SURVIVED") % pct
		_play_spare()
	else:
		_result_info.text = tr("TRIAL_RESULT_INFO_DIED") % pct
		_play_death()
	_set_trap_texture()
	_pull.visible = false
	_done.visible = true
	_bet.reveal()
	_flush_line()


## Przezycie: rozblysk BONE na postaci (2 mrugniecia), bez wstrzasu (ekrany-ui „Juice”).
func _play_spare() -> void:
	_victim_overlay.texture = UiUtil.silhouette(_victim_rect.texture, Pal.BONE, Pal.BONE)
	_victim_overlay.size = _victim_rect.size
	_victim_overlay.position = _victim_rect.position
	var tw := create_tween()
	for on: bool in [true, false, true, false]:
		tw.tween_callback(_victim_overlay.set_visible.bind(on))
		tw.tween_interval(FLASH_STEP)


## Smierc: krew pelna – rozbryzg kwadratow BLOOD, ofiara znika, wstrzas 2 px (bez przy reduce_motion);
## krew ograniczona – ofiara gasnie w sylwetke VOID (wyciemnienie, STYL §3.7), bez krwi.
func _play_death() -> void:
	if Settings.blood_full:
		_particles.position = Rect2(_victim_rect.position, _victim_rect.size).get_center()
		_particles.restart()
		_victim_rect.visible = false
		if not Settings.reduce_motion:
			_shake()
	else:
		_victim_overlay.texture = UiUtil.silhouette(_victim_rect.texture, Pal.VOID, Pal.VOID)
		_victim_overlay.size = _victim_rect.size
		_victim_overlay.position = _victim_rect.position
		_victim_overlay.visible = true


func _shake() -> void:
	var base := _figures.position
	var tw := create_tween()
	for offset: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(1, 1), Vector2(-1, 0), Vector2.ZERO]:
		tw.tween_callback(_figures.set_position.bind(base + offset))
		tw.tween_interval(0.04)


func _on_settings_changed() -> void:
	if nest_id == -1 or not _resolved:
		return
	_set_trap_texture()
	if not _survived:
		_victim_rect.visible = not Settings.blood_full
		if not Settings.blood_full:
			_victim_overlay.texture = UiUtil.silhouette(_victim_rect.texture, Pal.VOID, Pal.VOID)
			_victim_overlay.visible = true
		else:
			_victim_overlay.visible = false


# --- Cytat demona (Events.demon_spoke) – literka po literce ---

## Kwestia z rzutu przychodzi przed trial_resolved – odkladamy ja do pokazania wyniku (po napieciu).
func _on_demon_spoke(line_key: String) -> void:
	if nest_id == -1:
		return
	_pending_line = line_key
	_flush_line.call_deferred()


func _flush_line() -> void:
	if _pending_line.is_empty() or nest_id == -1:
		return
	if _resolved and not _result.visible:
		return  # _show_result wywola ponownie
	var line_key := _pending_line
	_pending_line = ""
	_quote.text = tr(line_key)
	if _type_tween != null:
		_type_tween.kill()
	if Settings.reduce_motion:
		_quote.visible_characters = -1
		return
	_quote.visible_characters = 0
	var count := _quote.get_total_character_count()
	_type_tween = create_tween()
	_type_tween.tween_property(_quote, "visible_characters", count, count / TYPE_CPS)
