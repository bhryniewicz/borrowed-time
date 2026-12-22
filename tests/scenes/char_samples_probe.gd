# Arkusze próbek (Grafik, 22.12.2026): przyciski startu we wszystkich stanach, ramy wybranego kamienia i wszystkie
# tytuły sztandarów w grze.
# Użycie: … res://tests/scenes/char_samples_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 4 -- \
#   --sheet=buttons|rings|banners [--locale=pl]
extends Node2D

const STATES: Array[StringName] = [&"", &"hover", &"pressed"]
const STATE_NAMES := ["SPOCZYNEK", "NAJECHANIE", "WCIŚNIĘCIE"]
const STYLE_NAMES := ["1 · KOŁATKA", "2 · SZYLD", "3 · RYGIEL", "4 · IDENTYFIKATOR"]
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
		"rings":
			_rings()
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


func _buttons() -> void:
	for s in STATES.size():
		_cap(STATE_NAMES[s], Vector2(300 + s * 520, 12))
		for v in STYLE_NAMES.size():
			if s == 0:
				_cap(STYLE_NAMES[v], Vector2(24, 150 + v * 258))
			var b := CharBeginButton.create(v + 1)
			b.text = tr("UI_BEGIN")
			b.preview_state = STATES[s]
			b.set_character("butcher")
			b.position = Vector2(300 + s * 520, 44 + v * 258)
			add_child(b)


## Po kolei wybrana każda postać; góra styl 1, dół styl 2 (rysuje się przy `pick_style` ustawionym na czas klatki).
func _rings() -> void:
	var style := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pick-style="):
			style = int(a.get_slice("=", 1))
	CharStoneRow.pick_style = style
	var items: Array = CHARS.map(func(id: String) -> Dictionary: return {"id": id, "unlocked": true})
	for i in CHARS.size():
		var row := CharStoneRow.new()
		row.position = Vector2(40 + (i % 2) * 720, 40 + (i / 2) * 200)
		add_child(row)
		row.set_items(items, i)
