# M9: jedno miejsce, przez ktore UI menu/intro/pauzy/samouczkow wola GameFlow, Settings, TutorialSystem i Audio
# (kontrakt z briefu M9, docs/mechaniki/API.md). Autoloady Mechanika sa wolane po nazwie wezla w /root,
# wiec UI dziala (i harness przechodzi), zanim zostana dopisane do project.godot; zmiana nazwy po stronie
# Mechanika = poprawka tylko tutaj. Fallbacki sa minimalne (do zrzutow przed integracja) i nie licza regul.
# UI tylko czyta i prosi: zadnej logiki przeplywu poza mapowaniem stan -> scena (zmiane sceny robi UI).
class_name FlowUi
extends RefCounted

const MENU_SCENE := "res://scenes/menu/main_menu.tscn"
const INTRO_SCENE := "res://scenes/menu/intro.tscn"
const CELLAR_SCENE := "res://scenes/main/cellar.tscn"

const ST_MENU := &"menu"
const ST_INTRO := &"intro"
const ST_LIFE := &"life"
const ST_BETWEEN := &"between_lives"


static func _root() -> Node:
	var loop := Engine.get_main_loop() as SceneTree
	return loop.root if loop != null else null


static func node(autoload_name: String) -> Node:
	var r := _root()
	return r.get_node_or_null(autoload_name) if r != null else null


static func flow() -> Node:
	return node("GameFlow")


static func _call(n: Node, method: StringName, args: Array = [], fallback: Variant = null) -> Variant:
	if n != null and n.has_method(method):
		return n.callv(method, args)
	return fallback


# --- GameFlow ---

static func has_save() -> bool:
	return bool(_call(flow(), &"has_save", [], FileAccess.file_exists(Save.path)))


static func new_game_needs_confirm() -> bool:
	return bool(_call(flow(), &"new_game_needs_confirm", [], has_save()))


static func is_in_life() -> bool:
	return bool(_call(flow(), &"is_in_life", [], not Hourglass.is_life_over()))


static func state() -> StringName:
	return StringName(_call(flow(), &"state", [], ST_MENU))


## Wybor krwi z ekranu ostrzezenia (od razu, zeby plansze intro go respektowaly).
static func choose_blood(full: bool) -> void:
	if flow() != null and flow().has_method(&"choose_blood"):
		flow().call(&"choose_blood", full)
	else:
		set_setting(&"blood_full", full)


static func new_game() -> void:
	if flow() != null:
		_call(flow(), &"new_game")
	else:
		goto(INTRO_SCENE)


static func finish_intro(blood_full: bool) -> void:
	if flow() != null:
		_call(flow(), &"finish_intro", [blood_full])
	else:
		set_setting(&"blood_full", blood_full)
		goto(CELLAR_SCENE)


static func skip_intro() -> void:
	if flow() != null:
		_call(flow(), &"skip_intro")
	else:
		goto(CELLAR_SCENE)


static func continue_game() -> void:
	if flow() != null:
		_call(flow(), &"continue_game")
	else:
		goto(CELLAR_SCENE)


static func quit_to_menu() -> void:
	if flow() != null:
		_call(flow(), &"quit_to_menu")
	else:
		goto(MENU_SCENE)


static func quit_game() -> void:
	if flow() != null and flow().has_method(&"quit_game"):
		flow().call(&"quit_game")
		return
	var r := _root()
	if r != null:
		r.get_tree().quit()


## Podlacza Events.flow_state_changed (jesli istnieje) do zmiany sceny. `here` = scena, w ktorej jestesmy
## (MENU_SCENE / INTRO_SCENE / CELLAR_SCENE) – przejscie do tej samej sceny jest pomijane.
static func follow_flow(owner_node: Node, here: String) -> void:
	if not Events.has_signal(&"flow_state_changed"):
		return
	var cb := func(st: Variant) -> void:
		if not is_instance_valid(owner_node) or not owner_node.is_inside_tree():
			return
		var target := scene_for(StringName(st))
		if target != "" and target != here:
			goto(target)
	Events.connect(&"flow_state_changed", cb)
	owner_node.tree_exiting.connect(func() -> void:
		if Events.is_connected(&"flow_state_changed", cb):
			Events.disconnect(&"flow_state_changed", cb))


static func scene_for(st: StringName) -> String:
	match st:
		ST_MENU:
			return MENU_SCENE
		ST_INTRO:
			return INTRO_SCENE
		ST_LIFE, ST_BETWEEN:
			# Ekran 09 jest nakladka w Piwnicy.
			return CELLAR_SCENE
	return ""


static func goto(path: String) -> void:
	var r := _root()
	if r != null:
		r.get_tree().call_deferred(&"change_scene_to_file", path)


# --- Settings ---

static func setting(key: StringName, default: Variant = null) -> Variant:
	if key in Settings:
		return Settings.get(key)
	# Przed M9 Settings ma jedna glosnosc `volume`.
	if String(key).ends_with("_volume") and &"volume" in Settings:
		return Settings.get(&"volume")
	return default


static func set_setting(key: StringName, value: Variant) -> void:
	if Settings.has_method(&"set_value"):
		Settings.call(&"set_value", key, value)
		return
	if key in Settings:
		Settings.set(key, value)
	elif String(key) == "master_volume" and &"volume" in Settings:
		Settings.set(&"volume", value)
	Settings.save_settings()


# --- TutorialSystem ---

static func tutorials() -> Node:
	return node("TutorialSystem")


## true = „pomin samouczki" wlaczone (Meta.tutorials_skipped; zmienia TutorialSystem.set_skipped).
static func tutorials_skipped() -> bool:
	return bool(Meta.get(&"tutorials_skipped")) if &"tutorials_skipped" in Meta else false


static func set_tutorials_skipped(skipped: bool) -> void:
	_call(tutorials(), &"set_skipped", [skipped])


static func dismiss_tutorial() -> void:
	_call(tutorials(), &"dismiss")


# --- Audio ---

static func sfx(id: StringName) -> void:
	_call(node("Audio"), &"play_sfx", [id])


## Klik/hover na przycisku (back = dzwiek powrotu zamiast kliku).
static func wire_button(b: BaseButton, back: bool = false) -> void:
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			sfx(&"ui_hover"))
	b.pressed.connect(func() -> void: sfx(&"ui_back" if back else &"ui_click"))


# --- Pauza (menu pauzy) – Q-065: GameFlow trzyma pauze &"menu" i stan menu ---

## true = menu pauzy otwarte (pokazuj je tylko wtedy); false poza zyciem.
static func push_menu_pause() -> bool:
	return bool(_call(flow(), &"open_pause_menu", [], false))


static func pop_menu_pause() -> void:
	_call(flow(), &"close_pause_menu")
