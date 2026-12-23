# Credits HD (M12, spec docs/grafika/ekrany/menu.md). Z17 (D211): w menu głównym nie ma już przycisku CREDITS –
# lista żyje w zakładce CREDITS Ustawień i w napisach końcowych (CreditsRoll); ekran zostaje dla `show_screen credits`
# (wspólna lista: `fill`). Esc / BACK zamyka. Czyta data/credits.json, gdy istnieje (plik Kustosza; format ROBOCZY,
# tolerancyjny):
# {"sections": [{"title_key"|"title", "lines": ["tekst" | {"text_key"|"text"}]}]}. Brak pliku – pusty fallback
# (UI_CREDITS_EMPTY). Fonty gry (FONT_LINES)
# dopisane zawsze (licencje w assets/fonts).
# v3 (09.11.2026) – brak renderu v3 dla credits; propozycja Grafika w stylu okien m12 (do oceny autora): nakładka
# na przyciemnionym menu (półprzezroczysty `void`), okno 960×824 jak Ustawienia, tytuł z kreską `blood` (Z16: bez
# obecnego `logo_mark` – logo powstaje w Z23), nazwy sekcji LabelTitle `bone`, wiersze Pixelify `bone-shade`.
class_name CreditsScreen
extends Control

const PATH := "res://data/credits.json"
const FONT_LINES: Array[String] = [
	"Grenze Gotisch – Omnibus-Type (SIL OFL 1.1)",
	"Silkscreen – Jason Kottke (SIL OFL 1.1)",
	"BT Silkscreen PL – Silkscreen + Polish glyphs (SIL OFL 1.1)",
	"Special Elite – Astigmatic (Apache 2.0)",
	"Pixelify Sans – Stefie Justprince (SIL OFL 1.1)",
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	MenuBits.dim(self)
	_build()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		for c in get_children():
			c.queue_free()
		MenuBits.dim.call_deferred(self)
		_build.call_deferred()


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


func _build() -> void:
	var col := MenuBits.window(self, 960, 18, 824)
	var head := UiBits.hbox(24)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	var tt := MenuBits.title(tr("UI_CREDITS_TITLE"))
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tt)
	col.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(864, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := UiBits.vbox(12)
	list.custom_minimum_size = Vector2(860, 0)
	scroll.add_child(list)
	col.add_child(scroll)
	fill(list)
	var foot := UiBits.hbox(18)
	foot.alignment = BoxContainer.ALIGNMENT_END
	var back := ArrowButton.back()
	back.tip_at = ArrowButton.Tip.ABOVE
	back.pressed.connect(func() -> void:
		AudioHub.play("ui_back")
		get_tree().call_group(&"main", &"close_screen"))
	foot.add_child(back)
	col.add_child(foot)
	back.grab_focus.call_deferred()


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


## Lista twórców do kontenera (napisy końcowe CreditsRoll i ten ekran; zakładka CREDITS w Ustawieniach układa
## `entries()` sama): tytuł LabelTitle `bone`, wiersze Pixelify `bone-shade`. `center` – wyśrodkowane.
static func fill(list: VBoxContainer, center := false) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	for e: Array in entries():
		if e[0] != "":
			var t := UiBits.label(e[0], &"LabelTitle", Pal.BONE)
			t.uppercase = true
			t.horizontal_alignment = align
			list.add_child(t)
		for ln: String in e[1]:
			var b := MenuBits.body(ln)
			b.horizontal_alignment = align
			list.add_child(b)
