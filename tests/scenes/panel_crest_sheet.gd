# Arkusze kaptura mocy klasy i lampek licznika (Grafik, 24.12.2026): wycinek prawdziwej ramy v6 + PanelCrest ze stanem
# ustawionym ręcznie (set_state, bez logiki), jeden kadr w skali 1 – powiększa się poza Godotem.
# --sheet=states – 3 barwy klasy (biała, czerwona, zielona) × 0/5, 1/5, 4/5, „prawie trafione”, gotowy, rozbłysk użycia
# --sheet=motion – jak wyżej, ale tylko 4/5 i gotowy (film ruchu z --write-movie)
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/panel_crest_sheet.tscn -- --sheet=states --out=<plik.png> [--variant=b] [--motion=reduced]
extends Control

const FRAME_ID := &"side_panel_v6_top"
const CROP := Rect2(140, 24, 240, 184)
const GAP := 8.0
const KINDS: Array[StringName] = [&"condemned", &"butcher", &"gambler"]

var _sheet := "states"
var _out := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sheet="):
			_sheet = a.get_slice("=", 1)
		elif a.begins_with("--out="):
			_out = a.get_slice("=", 1)
		elif a.begins_with("--variant="):
			PanelHood.variant = StringName(a.get_slice("=", 1))
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
	Save.enabled = false
	Settings.persist = false
	var bg := ColorRect.new()
	bg.color = Pal.VOID_DEEP
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	_build.call_deferred()


func _build() -> void:
	match _sheet:
		"states":
			for row in KINDS.size():
				var id := KINDS[row]
				_cell(Vector2(0, row), id, 5, 0, false)
				_cell(Vector2(1, row), id, 5, 1, false)
				_cell(Vector2(2, row), id, 5, 4, false)
				_cell(Vector2(3, row), id, 5, 1, false).near = true
				_cell(Vector2(4, row), id, 5, 5, true)
				_cell(Vector2(5, row), id, 5, 5, true).flash = true
		"motion":
			for row in KINDS.size():
				_cell(Vector2(0, row), KINDS[row], 5, 4, false)
				_cell(Vector2(1, row), KINDS[row], 5, 5, true)
	for f in 90:
		await get_tree().process_frame
	if _out != "":
		get_viewport().get_texture().get_image().save_png(_out)
	get_tree().quit()


func _cell(at: Vector2, id: StringName, n: int, chg: int, rdy: bool) -> _Crest:
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = at * (CROP.size + Vector2(GAP, GAP)) + Vector2(GAP, GAP)
	clip.size = CROP.size
	add_child(clip)
	var root := Control.new()
	root.position = -CROP.position
	clip.add_child(root)
	var fr := TextureRect.new()
	fr.texture = UiAssets.texture(FRAME_ID)
	UiAssets.apply_filter(fr, FRAME_ID)
	root.add_child(fr)
	var c := _Crest.new()
	root.add_child(c)
	c.set_state(id, chg, n, rdy)
	return c


class _Crest extends PanelCrest:
	var near := false  # „prawie trafione” w szczycie napięcia
	var flash := false  # szczyt rozbłysku po użyciu

	func _light_hood() -> void:
		_act_t = 0.02 if flash else -1.0
		super()
		if near:
			hood().feed_class(PanelHood.NEAR_LVL)
