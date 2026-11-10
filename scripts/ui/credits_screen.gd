# Credits HD (M12, spec docs/grafika/ekrany/menu.md). Otwierane z menu głównego (`show_screen credits`), Esc / BACK
# zamyka. Czyta data/credits.json, gdy istnieje (plik Kustosza; format ROBOCZY, tolerancyjny):
# {"sections": [{"title_key"|"title", "lines": ["tekst" | {"text_key"|"text"}]}]}. Brak pliku – pusty fallback
# (UI_CREDITS_EMPTY). Fonty: Silkscreen, BT Silkscreen PL (Silkscreen + glify PL, Q-004) i Pixelify Sans (SIL OFL)
# dopisane zawsze (licencje w assets/fonts).
# v3 (09.11.2026) – brak renderu v3 dla credits; propozycja Grafika w stylu okien m12 (do oceny autora): nakładka
# na przyciemnionym menu (półprzezroczysty `void`), okno 960×824 jak Ustawienia, w nagłówku logo v3 `logo_mark`
# 96×96 obok tytułu z kreską `blood`, nazwy sekcji LabelTitle `bone`, wiersze Pixelify `bone-shade`.
class_name CreditsScreen
extends Control

const PATH := "res://data/credits.json"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	MenuBits.dim(self)
	_build()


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
	head.add_child(MenuBits.art(&"logo_mark", Vector2(96, 96)))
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
	var sections := load_sections()
	if sections.is_empty():
		list.add_child(MenuBits.body(tr("UI_CREDITS_EMPTY"), Pal.FLESH))
	for s: Variant in sections:
		var title := _text(s, "title_key", "title")
		if title != "":
			var t := UiBits.label(title, &"LabelTitle", Pal.BONE)
			t.uppercase = true
			list.add_child(t)
		var lines: Array = (s as Dictionary).get("lines", []) if s is Dictionary else []
		for ln: Variant in lines:
			list.add_child(MenuBits.body(_text(ln, "text_key", "text")))
	var fonts := UiBits.label(tr("UI_CREDITS_FONTS"), &"LabelTitle", Pal.BONE)
	fonts.uppercase = true
	list.add_child(fonts)
	for f: String in ["Silkscreen – Jason Kottke (SIL OFL 1.1)",
			"BT Silkscreen PL – Silkscreen + Polish glyphs (SIL OFL 1.1)",
			"Pixelify Sans – Stefie Justprince (SIL OFL 1.1)"]:
		list.add_child(MenuBits.body(f))
	var foot := UiBits.hbox(18)
	foot.alignment = BoxContainer.ALIGNMENT_END
	var back := MenuBits.button(tr("UI_BACK"), &"ButtonPrimary", 220)
	back.pressed.connect(func() -> void:
		AudioHub.play("ui_back")
		get_tree().call_group(&"main", &"close_screen"))
	foot.add_child(back)
	col.add_child(foot)
	back.grab_focus.call_deferred()
