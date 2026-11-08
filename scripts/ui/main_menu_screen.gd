# Menu główne HD (M12; 03_ekrany §16 w HD, spec docs/grafika/ekrany/menu.md; makieta 640×360 menu_glowne_*.png
# przeniesiona 1:3 + HD przyciski 468×64). Lewa kolumna: znak logo ×3 + „BORROWED TIME” (LabelTimer 64, kreska
# `blood`), podtytuł, przyciski z akcji GameAPI (stan `menu`): CONTINUE (`continue_run`, podgląd zapisu pod spodem),
# BEGIN (`next_life`; przy zapisanym życiu – okno ABANDON, bo to porzucenie bez rozliczenia – ROBOCZE Q-224 b),
# SCAR TREE (`open_scar_tree`), CIRCLE (`select_circle` ×n – tylko gdy odblokowany więcej niż 1 Krąg, D133),
# SETTINGS / CREDITS (ekrany pomocnicze przez grupę `main`), QUIT (`quit`). Prawa część: piwnica ze sprite'ów gry
# (tło `menu_cellar` ×3, demon za ladą ×3, klepsydra ×10, żarówki z `bulb-glow`, plamy tylko przy krwi pełnej –
# reakcja na settings_changed).
# Animator (M12): żarówki i klepsydra menu – hooki `menu_bulb_flicker`, `menu_hourglass_idle` (UiAnim, gdy wpis
# istnieje; reduce_motion → klatka 0).
class_name MainMenuScreen
extends Control

const LEFT_X := 120
const ART_X := 960
const FLOOR_Y := 792

var _left: VBoxContainer
var _stains: Array[Control] = []
var _confirm: Control = null
var _anims: Array[UiAnim] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	MenuBits.backdrop(self)
	_build_art()
	_left = UiBits.vbox(0)
	_left.position = Vector2(LEFT_X, 96)
	_left.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_left)
	_rebuild()
	for s: Signal in [EventBus.run_cleared, EventBus.circle_selected, EventBus.tutorial_reset, EventBus.run_saved]:
		s.connect(func(_p: Dictionary) -> void: _rebuild.call_deferred())
	EventBus.settings_changed.connect(_on_settings)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild.call_deferred()


func _on_settings(p: Dictionary) -> void:
	if str(p.get("key", "")) == "blood_mode":
		_apply_blood()
	elif str(p.get("key", "")) in ["circle", "tutorial_skip"]:
		_rebuild.call_deferred()


# --- lewa kolumna ---------------------------------------------------------------------------------------------

func _rebuild() -> void:
	if not is_inside_tree():
		return
	UiBits.clear(_left)
	var menu: Dictionary = GameAPI.menu_json()
	var head := UiBits.hbox(28)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	head.add_child(UiBits.icon(&"logo_mark", 3))
	var tcol := UiBits.vbox(10)
	tcol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var t := UiBits.label("BORROWED TIME", &"LabelTimer", Pal.BONE)
	tcol.add_child(t)
	var bar := ColorRect.new()
	bar.color = Pal.BLOOD
	bar.custom_minimum_size = Vector2(0, 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tcol.add_child(bar)
	head.add_child(tcol)
	_left.add_child(head)
	_gap(_left, 18)
	var sub := UiBits.label(tr("UI_MENU_TAGLINE"), &"LabelBody", Pal.FLESH)
	_left.add_child(sub)
	_gap(_left, 40)
	var buttons := UiBits.vbox(16)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_left.add_child(buttons)
	var has_run := bool(menu.get("has_run", false))
	var cont := MenuBits.action_button(&"continue_run", "UI_MENU_CONTINUE",
		&"ButtonPrimary" if has_run else &"ButtonMenu")
	buttons.add_child(cont)
	if has_run:
		var info := UiBits.label(_run_line(menu.get("run", {})), &"LabelLabel", Pal.BONE_SHADE)
		info.uppercase = true
		buttons.add_child(info)
	var begin := MenuBits.button(tr("UI_MENU_BEGIN"), &"ButtonMenu" if has_run else &"ButtonPrimary")
	MenuBits.sync(begin, MenuBits.find(&"next_life"))
	begin.pressed.connect(_on_begin)
	buttons.add_child(begin)
	buttons.add_child(MenuBits.action_button(&"open_scar_tree", "UI_MENU_SCAR_TREE"))
	if int(menu.get("circles_unlocked", 1)) > 1:
		buttons.add_child(_circle_row(int(menu.get("circle", 1))))
	var st := MenuBits.button(tr("UI_MENU_SETTINGS"))
	st.pressed.connect(func() -> void:
		AudioHub.play("ui_click")
		get_tree().call_group(&"main", &"show_screen", &"settings"))
	buttons.add_child(st)
	var cr := MenuBits.button(tr("UI_MENU_CREDITS"))
	cr.pressed.connect(func() -> void:
		AudioHub.play("ui_click")
		get_tree().call_group(&"main", &"show_screen", &"credits"))
	buttons.add_child(cr)
	buttons.add_child(MenuBits.action_button(&"quit", "UI_MENU_QUIT"))
	var foot := UiBits.label(tr("UI_MENU_FOOTER"), &"LabelLabel", Pal.FLESH)
	foot.uppercase = true
	foot.position = Vector2(LEFT_X, 1080 - 64)
	foot.name = "Footer"
	var old := get_node_or_null(^"Footer")
	if old != null:
		old.free()
	add_child(foot)
	(cont if has_run else begin).grab_focus.call_deferred()


func _gap(box: Container, h: int) -> void:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(g)


## `LIFE 15 · THE CONDEMNED · CIRCLE II · 3:20` – z nagłówka zapisu (Save.run_info).
func _run_line(info: Dictionary) -> String:
	var parts: Array[String] = [tr("UI_LIFE_FMT").format({"n": int(info.get("life", 0))})]
	var cd := CharacterSystem.def_of(StringName(str(info.get("character", ""))))
	if cd != null:
		parts.append(tr(cd.name_key))
	parts.append(tr("UI_CIRCLE_FMT").format({"n": CharBits.roman(int(info.get("circle", 1)))}))
	parts.append(MenuBits.mmss(float(info.get("sand_s", 0.0))))
	return " · ".join(parts)


## CIRCLE I II III… – wybór Kręgu następnych żyć (`select_circle`), wybrany = wciśnięta zakładka; pod spodem
## zasada wybranego Kręgu (rule_key + rule_args ze snapshotu, D133).
func _circle_row(cur: int) -> VBoxContainer:
	var box := UiBits.vbox(10)
	var row := UiBits.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(UiBits.label(tr("UI_MENU_CIRCLE"), &"LabelTitle", Pal.BONE))
	for a: Dictionary in MenuBits.all_of(&"select_circle"):
		var n := int((a.get("params", {}) as Dictionary).get("circle", 0))
		var b := Button.new()
		b.theme_type_variation = &"TabButton"
		b.toggle_mode = true
		b.button_pressed = n == cur
		b.text = CharBits.roman(n)
		b.custom_minimum_size = Vector2(64, 56)
		b.tooltip_text = MenuBits.why_text(a)
		b.pressed.connect(func() -> void:
			AudioHub.play("ui_click")
			if bool(a.get("enabled", false)):
				GameAPI.decide({"id": "select_circle", "params": {"circle": n}})
			else:
				b.button_pressed = true)
		row.add_child(b)
	box.add_child(row)
	for r: Dictionary in GameAPI.snapshot().get("circle_rules", []):
		if int(r.get("circle", 0)) == cur:
			var l := MenuBits.body(CharBits.tr_key(str(r.get("rule_key", "")), r.get("rule_args", {})))
			l.custom_minimum_size = Vector2(MenuBits.BUTTON_W, 0)
			box.add_child(l)
	return box


func _on_begin() -> void:
	AudioHub.play("ui_click")
	if bool(GameAPI.menu_json().get("has_run", false)):
		_show_confirm()
		return
	_begin()


func _begin() -> void:
	var a := MenuBits.find(&"next_life")
	if not a.is_empty() and bool(a.get("enabled", false)):
		GameAPI.decide({"id": "next_life", "params": a.get("params", {})})


## Okno potwierdzenia: BEGIN przy zapisanym życiu = porzucenie bez rozliczenia (ROBOCZE, Q-224 b).
func _show_confirm() -> void:
	_confirm = Control.new()
	_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_confirm)
	MenuBits.checker(_confirm)
	var col := MenuBits.window(_confirm, 720)
	col.add_child(MenuBits.title(tr("UI_MENU_ABANDON_TITLE"), true))
	col.add_child(MenuBits.body(tr("UI_MENU_ABANDON_BODY").format(
		{"life": _run_line(GameAPI.menu_json().get("run", {}))})))
	var row := UiBits.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_END
	var keep := MenuBits.button(tr("UI_MENU_ABANDON_KEEP"), &"ButtonMenu", 300)
	keep.pressed.connect(_close_confirm)
	var go := MenuBits.button(tr("UI_MENU_ABANDON_GO"), &"ButtonWarn", 300)
	go.pressed.connect(func() -> void:
		_close_confirm()
		_begin())
	row.add_child(keep)
	row.add_child(go)
	col.add_child(row)
	keep.grab_focus.call_deferred()


func _close_confirm() -> void:
	AudioHub.play("ui_back")
	if _confirm != null:
		_confirm.queue_free()
		_confirm = null


func _unhandled_input(event: InputEvent) -> void:
	if _confirm != null and event.is_action_pressed(&"ui_cancel"):
		_close_confirm()
		get_viewport().set_input_as_handled()


# --- prawa część: piwnica ze sprite'ów --------------------------------------------------------------------------

func _build_art() -> void:
	var art := Control.new()
	art.name = "Art"
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.anchor_left = 0.0
	art.anchor_right = 1.0
	art.anchor_bottom = 1.0
	art.offset_left = ART_X
	add_child(art)
	var fill := ColorRect.new()
	fill.color = Pal.VOID_2
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(fill)
	art.add_child(UiAssets.sprite(&"menu_cellar", 3))
	var demon := UiAssets.sprite(&"demon_counter_centre", 3)
	demon.position = Vector2(180, FLOOR_Y - 240)
	art.add_child(demon)
	var hg := UiAssets.sprite(&"ui_hourglass", 10)
	hg.name = "Hourglass"
	hg.position = Vector2(708, FLOOR_Y - 210 - 24)
	art.add_child(hg)
	_hook_anim(hg, &"menu_hourglass_idle")
	for i in 6:
		var b := UiAssets.sprite(&"bulb_on", 3)
		b.position = Vector2(84 - 9 + i * 180, 45)
		var glow := ColorRect.new()
		glow.color = Pal.BULB_GLOW
		glow.position = b.position - Vector2(54, 18)
		glow.size = Vector2(126, 90)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.add_child(glow)
		art.add_child(b)
		_hook_anim(b, &"menu_bulb_flicker")
	for s: Array in [[&"stain_2", Vector2(300, FLOOR_Y + 60)], [&"stain_1", Vector2(420, FLOOR_Y + 110)],
			[&"stain_3", Vector2(760, FLOOR_Y + 84)], [&"stain_1", Vector2(940, FLOOR_Y + 150)]]:
		var st := UiAssets.sprite(s[0], 3)
		st.position = s[1]
		art.add_child(st)
		_stains.append(st)
	_apply_blood()


func _hook_anim(target: TextureRect, id: StringName) -> void:
	if UiAssets.sprite_frames(id) == null:
		return
	var a := UiAnim.new(target)
	add_child(a)
	a.play(id)
	_anims.append(a)


func _apply_blood() -> void:
	for s in _stains:
		s.visible = Settings.blood_mode == &"full"
