# Arkusze czaszki mocy klasy (Grafik, 18.12.2026): sama rama v6 (wycinek z czaszką) + PanelCrest ze stanem
# ustawionym ręcznie (set_state, bez logiki). Zrzut jednej klatki PNG, dalej przycinanie poza Godotem.
# --sheet=eyes  – 5 klas × (ciemna / gotowa / najechana)
# --sheet=pips  – 3, 5, 8, 10 gniazd (różne klasy i ładunek) + 5 klas z pełnym ładunkiem (czytelność barw)
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/panel_crest_sheet.tscn -- --sheet=eyes --out=<plik.png>
extends Control

const CELL := Vector2(240, 190)  # wycinek ramy (px panelu) na jedno pole arkusza
const CROP := Rect2(140, 30, 240, 190)
const CHARS: Array[StringName] = [&"condemned", &"butcher", &"clockmaker", &"gambler", &"penitent"]

var _sheet := "eyes"
var _out := ""
var _crests: Array[PanelCrest] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sheet="):
			_sheet = a.get_slice("=", 1)
		elif a.begins_with("--out="):
			_out = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	var bg := ColorRect.new()
	bg.color = Pal.VOID_DEEP
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	if _sheet == "eyes":
		for row in 3:
			for col in CHARS.size():
				_cell(Vector2(col, row), CHARS[col], 5, 5 if row > 0 else 2, row > 0, row == 2)
	else:
		var ns := [3, 5, 8, 10]
		for i in ns.size():
			var n: int = ns[i]
			_cell(Vector2(i, 0), CHARS[i % CHARS.size()], n, n / 2 + 1, false, false)
			_cell(Vector2(i, 1), CHARS[(i + 2) % CHARS.size()], n, n, true, false)
		for col in CHARS.size():
			_cell(Vector2(col, 2), CHARS[col], 5, 5, false, false)
	_shoot.call_deferred()


func _cell(at: Vector2, id: StringName, n: int, chg: int, rdy: bool, hover: bool) -> void:
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = at * (CELL + Vector2(8, 8)) + Vector2(8, 8)
	clip.size = CELL
	add_child(clip)
	var root := Control.new()
	root.position = -CROP.position
	clip.add_child(root)
	var fr := TextureRect.new()
	fr.texture = UiAssets.texture(PanelCrest.FRAME_ID)
	UiAssets.apply_filter(fr, PanelCrest.FRAME_ID)
	root.add_child(fr)
	var c := PanelCrest.new()
	root.add_child(c)
	c.set_state(id, chg, n, rdy)
	c.set(&"_hover", hover)
	_crests.append(c)


func _shoot() -> void:
	for i in 90:
		await get_tree().process_frame
	if _out != "":
		get_viewport().get_texture().get_image().save_png(_out)
	get_tree().quit()
