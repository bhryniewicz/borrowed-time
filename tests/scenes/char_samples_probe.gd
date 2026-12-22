# Arkusze próbek (Grafik, 22.12.2026): przycisk-strzałka (4 opakowania ×2, wszystkie stany), poświata wybranego
# kamienia i wszystkie tytuły sztandarów w grze.
# Użycie: … res://tests/scenes/char_samples_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 4 -- \
#   --sheet=buttons|glow|banners [--locale=pl]
extends Node2D

const STATES: Array[StringName] = [&"", &"_hover", &"_press", &"_focus", &"_off"]
const STATE_NAMES := ["SPOCZYNEK", "NAJECHANIE", "WCIŚNIĘCIE", "FOKUS", "NIEDOSTĘPNY"]
const ROWS: Array = [
	["D · PIECZĘĆ", [[&"stone", &"fwd"], [&"stone", &"back"]]],
	["A · PIECZĄTKA", [[&"stamp", &"fwd"], [&"stamp", &"back"]]],
	["B · LAK", [[&"seal", &"fwd"], [&"seal", &"back"]]],
	["C · KWITEK", [[&"ticket", &"fwd"], [&"ticket", &"back"]]],
	["PTASZEK / OK", [[&"stone", &"check"], [&"stamp", &"ok"]]],
]
const CHARS: Array[String] = ["condemned", "butcher", "penitent", "gambler", "clockmaker"]
const TITLES: Array[String] = ["CHAR_CONDEMNED_NAME", "CHAR_BUTCHER_NAME", "CHAR_PENITENT_NAME", "CHAR_GAMBLER_NAME",
	"CHAR_CLOCKMAKER_NAME", "SCREEN_TITLE_SHOP", "SCREEN_TITLE_ALEMBIC", "SCREEN_TITLE_MACHINES", "UI_FILE_TITLE",
	"UI_CREDIT_TITLE", "UI_SUMMARY_WON", "UI_SUMMARY_LOST", "UI_LEVEL_BOARD_TITLE", "UI_CIRCLE_TITLE_1",
	"UI_CIRCLE_TITLE_2", "UI_CIRCLE_TITLE_3", "UI_CIRCLE_TITLE_4", "UI_CIRCLE_TITLE_5", "UI_CIRCLE_TITLE_6",
	"UI_CIRCLE_TITLE_7", "UI_CIRCLE_TITLE_8", "UI_CIRCLE_TITLE_9"]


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
	match sheet:
		"glow":
			_glow()
		"banners":
			for i in TITLES.size():
				var host := Control.new()
				host.position = Vector2((i / 11) * 960, (i % 11) * 96 - 18)
				add_child(host)
				ScreenBanner.attach(host, TITLES[i])
		_:
			_buttons()


func _cap(t: String, at: Vector2) -> void:
	var l := CharInfoBody.silk(t, 16, Pal.FLESH)
	l.position = at
	add_child(l)


## ×2: wiersz = opakowanie (naprzód i wstecz obok siebie), pod spodem znaki do zatwierdzeń; kolumna = stan.
func _buttons() -> void:
	for s in STATES.size():
		_cap(STATE_NAMES[s], Vector2(146 + s * 354, 10))
	for v in ROWS.size():
		var y := 34.0 + v * 208.0
		_cap(ROWS[v][0], Vector2(8, y + 84))
		for s in STATES.size():
			var x := 146.0 + s * 354.0
			for d: Array in ROWS[v][1]:
				var b := _sample(d[0], d[1], STATES[s])
				b.position = Vector2(x, y)
				add_child(b)
				x += b.texture.get_width() * b.scale.x - 14.0


func _sample(wrap: StringName, kind: StringName, state: StringName) -> TextureRect:
	var t := TextureRect.new()
	var id := StringName("ui_arrow_%s_%s%s" % [wrap, kind, state])
	t.scale = Vector2.ONE * 2.0 * UiAssets.display_scale(id)
	t.texture = UiAssets.texture(id)
	UiAssets.linear(t, UiAssets.is_art(id))
	return t


## Po kolei wybrana każda postać.
func _glow() -> void:
	var items: Array = CHARS.map(func(id: String) -> Dictionary: return {"id": id, "unlocked": true})
	for i in CHARS.size():
		var row := CharStoneRow.new()
		row.position = Vector2(40 + (i % 2) * 720, 40 + (i / 2) * 200)
		add_child(row)
		row.set_items(items, i)
