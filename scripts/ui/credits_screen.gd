# Twórcy – ekran dla `show_screen credits`. Menu główne nie ma tej pozycji (Z17, D211): na co dzień lista żyje
# w zakładce CREDITS Ustawień (z `entries()`) i w napisach końcowych (CreditsRoll, `fill`).
# 23.12.2026 – układ Ustawień (MenuPlateScreen): sztandar TWÓRCY, lista jako sam tekst (nagłówki Grenze Gotisch,
# reszta DocFont), okrągły „wróć” w lewym dolnym rogu; z menu tło biura, z pauzy przyciemniona gra.
# Esc / „wróć” zamyka, ↑ ↓ przewija.
# Czyta data/credits.json, gdy istnieje (format ROBOCZY, tolerancyjny):
# {"sections": [{"title_key"|"title", "lines": ["tekst" | {"text_key"|"text"}]}]}. Brak pliku – pusty fallback
# (UI_CREDITS_EMPTY). Fonty gry (FONT_LINES) dopisane zawsze (licencje w assets/fonts).
class_name CreditsScreen
extends MenuPlateScreen

const PATH := "res://data/credits.json"
const FONT_LINES: Array[String] = [
	"Grenze Gotisch – Omnibus-Type (SIL OFL 1.1)",
	"Silkscreen – Jason Kottke (SIL OFL 1.1)",
	"BT Silkscreen PL – Silkscreen + Polish glyphs (SIL OFL 1.1)",
	"Special Elite – Astigmatic (Apache 2.0)",
	"Pixelify Sans – Stefie Justprince (SIL OFL 1.1)",
]
const LINE_PX := 26  # nazwiska i licencje: Special Elite
const BANNER_Y := 120.0
const LIST_Y := 262.0
const LIST_H := 640.0
const SCROLL_STEP := 60

var _scroll: ScrollContainer
var _return_to := NodePath()  # fokus sprzed otwarcia


func _ready() -> void:
	var had := get_viewport().gui_get_focus_owner()
	if had != null:
		_return_to = had.get_path()
	z_index = PauseMenuScreen.Z_TOP + 1
	office = not GameAPI.menu_open
	super()


## Fokus wraca tam, gdzie był (pozycja menu pod spodem).
func _exit_tree() -> void:
	var c := get_tree().root.get_node_or_null(_return_to) as Control if not _return_to.is_empty() else null
	if c != null and c.is_visible_in_tree():
		c.grab_focus.call_deferred()


func _build() -> void:
	_banner("UI_CREDITS_TITLE", BANNER_Y, ScreenBannerCenter.SMALL)
	_scroll = ScrollContainer.new()
	_scroll.name = "List"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size = Vector2(SettingsRow.W, LIST_H)
	_center(_scroll, LIST_Y, SettingsRow.W)
	var list := UiBits.vbox(18)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(list)
	fill(list)
	var back := ArrowButton.back()
	back.name = "Back"
	back.pressed.connect(func() -> void:
		AudioHub.play("ui_back")
		get_tree().call_group(&"main", &"close_screen"))
	_plate.add_child(back)
	back.position = SettingsScreen.back_at(size)
	ring([back] as Array[Control], back)


func _place() -> void:
	super()
	var back := _plate.get_node_or_null(^"Back") as Control
	if back != null:
		back.position = SettingsScreen.back_at(size)


func _input(event: InputEvent) -> void:
	super(event)
	for a: Array in [[&"ui_up", -SCROLL_STEP], [&"ui_down", SCROLL_STEP]]:
		if event.is_action_pressed(a[0], true):
			_scroll.scroll_vertical += int(a[1])


static func load_sections() -> Array:
	if not FileAccess.file_exists(PATH):
		return []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if d is Dictionary and (d as Dictionary).get("sections", null) is Array:
		return (d as Dictionary)["sections"]
	if d is Array:
		return d
	return []


static func _text(v: Variant, key_field: String, text_field: String) -> String:
	if v is Dictionary:
		var k := str((v as Dictionary).get(key_field, ""))
		return TranslationServer.translate(k) if k != "" else str((v as Dictionary).get(text_field, ""))
	return str(v)


## Treść listy: [tytuł, wiersze] – sekcje z data/credits.json (brak → UI_CREDITS_EMPTY) + stała sekcja FONTS.
static func entries() -> Array:
	var out: Array = []
	for s: Variant in load_sections():
		var lines: Array = []
		for ln: Variant in ((s as Dictionary).get("lines", []) if s is Dictionary else []):
			lines.append(_text(ln, "text_key", "text"))
		out.append([_text(s, "title_key", "title"), lines])
	if out.is_empty():
		out.append(["", [String(TranslationServer.translate("UI_CREDITS_EMPTY"))]])
	out.append([String(TranslationServer.translate("UI_CREDITS_FONTS")), FONT_LINES])
	return out


## Lista twórców do kontenera (ten ekran i napisy końcowe CreditsRoll) – nagłówki Grenze Gotisch, tekst
## krojem druków (DocFont).
static func fill(list: VBoxContainer, center := true) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	for e: Array in entries():
		if e[0] != "":
			var t := MenuBits.gothic(ScreenBanner.title_case(e[0]), SettingsScreen.CREDIT_TITLE_PX, Pal.BONE)
			t.horizontal_alignment = align
			list.add_child(t)
		for ln: String in e[1]:
			var l := MenuBits.body(ln, Pal.BONE_SHADE, LINE_PX)
			l.horizontal_alignment = align
			list.add_child(l)
