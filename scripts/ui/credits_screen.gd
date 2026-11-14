# Credits HD (M12, spec docs/grafika/ekrany/menu.md). Z17 (D211): w menu głównym nie ma już przycisku CREDITS –
# lista żyje w zakładce CREDITS Ustawień i w napisach końcowych (CreditsRoll); ekran zostaje dla `show_screen credits`
# (wspólna lista: `fill`). Esc / BACK zamyka. Czyta data/credits.json, gdy istnieje (plik Kustosza; format ROBOCZY,
# tolerancyjny):
# {"sections": [{"title_key"|"title", "lines": ["tekst" | {"text_key"|"text"}]}]}. Brak pliku – pusty fallback
# (UI_CREDITS_EMPTY). Fonty: Silkscreen, BT Silkscreen PL (Silkscreen + glify PL, Q-004) i Pixelify Sans (SIL OFL)
# dopisane zawsze (licencje w assets/fonts).
# v3 (09.11.2026) – brak renderu v3 dla credits; propozycja Grafika w stylu okien m12 (do oceny autora): nakładka
# na przyciemnionym menu (półprzezroczysty `void`), okno 960×824 jak Ustawienia, tytuł z kreską `blood` (Z16: bez
# obecnego `logo_mark` – logo powstaje w Z23), nazwy sekcji LabelTitle `bone`, wiersze Pixelify `bone-shade`.
class_name CreditsScreen
extends Control

const PATH := "res://data/credits.json"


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
	var back := PlaqueButton.make(tr("UI_BACK"), Vector2(240, 72), true)
	back.pressed.connect(func() -> void:
		AudioHub.play("ui_back")
		get_tree().call_group(&"main", &"close_screen"))
	foot.add_child(back)
	col.add_child(foot)
	back.grab_focus.call_deferred()


## Lista twórców do kontenera (Z17: zakładka CREDITS w Ustawieniach, napisy końcowe CreditsRoll i ten ekran):
## sekcje z data/credits.json (tytuł LabelTitle `bone`, wiersze Pixelify `bone-shade`) + stała sekcja FONTS.
## `center` – wyśrodkowane (napisy końcowe).
static func fill(list: VBoxContainer, center := false) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	var sections := load_sections()
	if sections.is_empty():
		var e := MenuBits.body(TranslationServer.translate("UI_CREDITS_EMPTY"), Pal.FLESH)
		e.horizontal_alignment = align
		list.add_child(e)
	for s: Variant in sections:
		var title := _text(s, "title_key", "title")
		if title != "":
			var t := UiBits.label(title, &"LabelTitle", Pal.BONE)
			t.uppercase = true
			t.horizontal_alignment = align
			list.add_child(t)
		var lines: Array = (s as Dictionary).get("lines", []) if s is Dictionary else []
		for ln: Variant in lines:
			var b := MenuBits.body(_text(ln, "text_key", "text"))
			b.horizontal_alignment = align
			list.add_child(b)
	var fonts := UiBits.label(TranslationServer.translate("UI_CREDITS_FONTS"), &"LabelTitle", Pal.BONE)
	fonts.uppercase = true
	fonts.horizontal_alignment = align
	list.add_child(fonts)
	for f: String in ["Silkscreen – Jason Kottke (SIL OFL 1.1)",
			"BT Silkscreen PL – Silkscreen + Polish glyphs (SIL OFL 1.1)",
			"Pixelify Sans – Stefie Justprince (SIL OFL 1.1)"]:
		var fl := MenuBits.body(f)
		fl.horizontal_alignment = align
		list.add_child(fl)
