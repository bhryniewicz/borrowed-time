# Arkusze próbek wyboru postaci (Grafik, 22.12.2026): przyciski startu we wszystkich stanach i fonty sztandaru.
# Użycie: … res://tests/scenes/char_samples_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 4 -- \
#   --sheet=buttons|fonts0|fonts1 [--locale=pl]   (fonts0 – obecny i 1, fonts1 – 2 i 3)
extends Node2D

const STATES: Array[StringName] = [&"", &"hover", &"pressed", &"disabled"]
const NAMES: Array[String] = ["CONDEMNED", "BUTCHER", "PENITENT", "GAMBLER", "CLOCKMAKER"]
const ROW_NAMES := ["OBECNY", "1 · JACQUARD 24", "2 · PIRATA ONE", "3 · GRENZE GOTISCH"]
const STATE_NAMES := ["SPOCZYNEK", "NAJECHANIE", "WCIŚNIĘCIE", "ZABLOKOWANY"]


func _ready() -> void:
	Settings.persist = false
	Save.enabled = false
	var bg := ColorRect.new()
	bg.color = Pal.VOID_2
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	var sheet := "buttons"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
		elif a.begins_with("--sheet="):
			sheet = a.get_slice("=", 1)
	if sheet == "buttons":
		_buttons()
	else:
		_fonts(int(sheet.trim_prefix("fonts")))


func _cap(t: String, at: Vector2) -> void:
	var l := CharInfoBody.silk(t, 16, Pal.FLESH)
	l.position = at
	add_child(l)


func _buttons() -> void:
	for s in STATES.size():
		_cap(STATE_NAMES[s], Vector2(24 + s * 474, 12))
		for v in 3:
			_button(v + 1, STATES[s], Vector2(24 + s * 474, 44 + v * 206))


func _button(variant: int, state: StringName, at: Vector2) -> void:
	var b := CharBeginButton.create(Vector2.ZERO, variant)
	b.text = tr("UI_BEGIN") if state != &"disabled" else tr("WHY_LOCKED")
	b.disabled = state == &"disabled"
	b.preview_state = state
	CharBeginButton.set_character(b, "butcher")
	b.position = at
	add_child(b)


func _fonts(pair: int) -> void:
	for k in 2:
		var v := pair * 2 + k
		_cap(ROW_NAMES[v], Vector2(28 + k * 960, 14))
		for i in NAMES.size():
			var host := Control.new()
			host.position = Vector2(k * 960, 16 + i * 100)
			add_child(host)
			CharTitleFont.apply(ScreenBanner.attach(host, "CHAR_%s_NAME" % NAMES[i]), v)
