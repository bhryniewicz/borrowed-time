# Sonda sztandaru-druku piętra (`banner_doc`, art/v3/three/roj_25_12/banner_doc/README.md) na prawdziwej grze
# (main.tscn): duży zwój rozwija się z nazwą piętra → zwija się → rozwija się taśma 6 fal u góry, w osi pola gry →
# fale przechodzą w miejscu, a potem taśma przewija się o jedną. Bez zapisu; grafiki wprost ze ścieżek.
# Użycie: godot --path . res://tests/scenes/banner_doc_probe.tscn --fixed-fps 20 --write-movie X.png
#   --quit-after 212 -- [--stamp | --marks | --bg=<png>]
#   --stamp – propozycja: start fali = wbicie firmowej pieczątki (undevil_stamp) w pole bieżącej fali;
#   --bg=<png> – zamiast żywej gry zrzut jako tło (gdy główna scena nie wstaje);
#   --marks – trzy znaki fal ×4, trzy stany.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const DIR := "res://assets/sprites/v3/roj/banner_doc_"
const PAUSE := &"floor_sign"
const WARM_S := 2.0  # gra wstaje przed pokazem

# Zapis jak `run.phase.entries`: 7 fal, bieżąca pierwsza.
const PLAN: Array[String] = ["wave", "wave", "wave", "wave", "wave", "mini", "main"]


## Podgląd komponentu: oś czasu zewnętrzna (`show_at`), stan fal w `entries`.
class Banner extends Control:
	const FPS := 16.0
	const BIG := Vector2(900, 360)
	const SMALL := Vector2(760, 104)
	const BIG_Y := 520.0  # środek dużego zwoju
	const SMALL_Y := 58.0  # środek taśmy
	const SHADOW := Vector2(5, 7)
	const PITCH := 104.0
	const MARK := 48.0
	const DROP_S := 0.25
	const FALL := 720.0
	# Osie wałków w klatkach (jednostka 2 px) i stopień zwężenia – frames.json; stąd przycięcie napisów i znaków.
	const ENTER_X: Array[float] = [27, 31, 46, 76, 112, 146, 172, 188, 198.5, 196]
	const MORPH_X: Array[float] = [196, 178, 138, 88, 46, 29, 24, 24, 38, 86, 146, 173]
	const SHIFT: Array[float] = [0, 10, 34, 62, 88, 101]
	const WINDOW := 6

	var title := ""
	var subtitle := ""
	var number := ""
	var entries: Array[Dictionary] = []
	var first := 0  # pierwszy wpis w oknie taśmy
	var _tex: Dictionary = {}
	var _phase := ""
	var _k := 0
	var _dy := 0.0
	var _text := Control.new()
	var _fresh := 1.0  # wejście świeżego odcisku 0…1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for n: String in ["enter", "morph", "shift", "big", "small", "field", "frame", "tick", "mark_wave", "mark_mini",
				"mark_main", "mark_wave_line", "mark_mini_line", "mark_main_line"]:
			_tex[n] = load(DIR + n + ".png")
		for m: String in ["wave", "mini", "main"]:  # 48 px z 192 bez migotania
			for s: String in ["", "_line"]:
				_tex["mark_%s%s" % [m, s]] = small(_tex["mark_%s%s" % [m, s]], Vector2i(48, 48))
		_tex["tick"] = small(_tex["tick"], Vector2i(28, 28))
		_tex["frame"] = small(_tex["frame"], Vector2i(100, 58))

	static func small(t: Texture2D, px: Vector2i) -> Texture2D:
		var img := t.get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(px.x, px.y, Image.INTERPOLATE_LANCZOS)
		return ImageTexture.create_from_image(img)

	func _ready() -> void:
		_text.clip_contents = true
		_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_text)
		var s := Control.new()  # układ px arkusza 784 × 264, środek = środek przycięcia
		s.name = "Sheet"
		_text.add_child(s)
		_put(s, tr("UI_FORM_COMPANY"), 16, Pal.BONE, Rect2(56, 14, 320, 21), HORIZONTAL_ALIGNMENT_LEFT, false)
		_put(s, number, 16, Pal.BONE, Rect2(408, 14, 320, 21), HORIZONTAL_ALIGNMENT_RIGHT, false)
		_put(s, title, 52, Pal.INK, Rect2(48, 43, 688, 58), HORIZONTAL_ALIGNMENT_CENTER, true)
		_put(s, subtitle, 24, Pal.SCAB, Rect2(48, 110, 688, 32), HORIZONTAL_ALIGNMENT_CENTER, true)
		var marks := Control.new()
		marks.size = Vector2(784, 264)
		marks.draw.connect(_draw_big_marks.bind(marks))
		s.add_child(marks)

	func _put(to: Control, t: String, px: int, col: Color, r: Rect2, al: HorizontalAlignment, doc: bool) -> void:
		var l := LevelPaper.ink(t, px, col, r, al)
		if doc:
			DocFont.apply(l, px)
			l.uppercase = false
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		to.add_child(l)

	## `phase`: "enter" | "big" | "morph" | "small" | "shift"; `t` – sekundy tej fazy.
	func show_at(phase: String, t: float) -> void:
		_phase = phase
		_k = 0
		_dy = 0.0
		match phase:
			"enter":
				_dy = -FALL * pow(1.0 - clampf(t / DROP_S, 0.0, 1.0), 2.0)
				_k = clampi(int((t - DROP_S) * FPS), 0, ENTER_X.size() - 1)
			"morph":
				_k = clampi(int(t * FPS), 0, MORPH_X.size() - 1)
				var u := clampf((t * FPS - 3.0) / 6.0, 0.0, 1.0)
				_dy = (SMALL_Y - BIG_Y) * u * u * (3.0 - 2.0 * u)
			"shift":
				_k = clampi(int(t * FPS), 0, SHIFT.size() - 1)
		_text.visible = phase in ["enter", "big"] or (phase == "morph" and _k < 5)
		if _text.visible:
			var half := _inner()
			_text.size = Vector2(half * 2.0, 264)
			_text.position = Vector2(-half, BIG_Y + _dy - 132.0)
			(_text.get_child(0) as Control).position = Vector2(half - 392.0, 0)
			_text.get_child(0).get_child(-1).queue_redraw()
		queue_redraw()

	## Połowa odsłoniętego papieru między wałkami (px).
	func _inner() -> float:
		if _phase in ["small", "shift"]:
			return 328.0
		var x: float = 196.0
		var narrow := false
		if _phase == "enter":
			x = ENTER_X[_k]
		elif _phase == "morph":
			x = MORPH_X[_k]
			narrow = _k >= 8
		var a := 9.0 if narrow else 13.0
		var b := 14.0 if narrow else 21.0
		var fr := clampf(((173.0 - x) / 149.0) if narrow else ((196.0 - x) / 169.0), 0.0, 1.0)
		return maxf(0.0, (x - sqrt(a * a + (b * b - a * a) * fr)) * 2.0)

	func _draw() -> void:
		var strip := _phase in ["small", "shift"]
		var cell := SMALL if strip else BIG
		var at := Vector2(-cell.x * 0.5, (SMALL_Y if strip else BIG_Y + _dy) - cell.y * 0.5)
		var src := Rect2(Vector2(cell.x * _k, 0), cell)
		var tex: Texture2D = _tex[_phase]
		draw_texture_rect_region(tex, Rect2(at + SHADOW, cell), src, Color(Pal.VOID, 0.6))
		draw_texture_rect_region(tex, Rect2(at, cell), src)
		if strip or (_phase == "morph" and _k >= 9):
			_draw_strip_marks(at.y + cell.y * 0.5)

	func _draw_strip_marks(cy: float) -> void:
		var half := _inner()
		for i in WINDOW + 1:
			var n := first + i
			if n >= entries.size():
				break
			var x := (i - 2.5) * PITCH - (SHIFT[_k] if _phase == "shift" else 0.0)
			mark(self, Vector2(x, cy), entries[n], half, _fresh)

	func _draw_big_marks(ci: Control) -> void:
		var step := minf(96.0, 688.0 / entries.size())
		for i in entries.size():
			var c := Vector2(392.0 + (i - (entries.size() - 1) * 0.5) * step, 181)
			ci.draw_texture(_tex["field"], c - Vector2(44, 32))
			var e := entries[i].duplicate()
			e["state"] = "next"
			mark(ci, c, e, 1e4, 1.0)

	## Jeden rysunek na rodzaj fali; stan to sposób pokazania: przebyta – wyblakły odcisk i odhaczenie, bieżąca –
	## świeży tusz w ramce pieczątki, przyszła – sam ciemny kontur. `half` – granica przycięcia (px od osi).
	func mark(ci: CanvasItem, c: Vector2, e: Dictionary, half: float, fresh: float) -> void:
		var m := "mark_" + str(e["kind"])
		match str(e["state"]):
			"done":
				_cut(ci, _tex[m], c, 1.0, Color(Pal.SCAB, 0.3), half)
				_cut(ci, _tex["tick"], c + Vector2(24, 12), 1.0, Pal.BLOOD, half)
			"current":
				var k := 1.0 + 0.7 * (1.0 - fresh)
				_cut(ci, _tex["frame"], c, k, Color(Pal.BLOOD, fresh), half)
				_cut(ci, _tex[m], c, k * 0.9, Color(Pal.BLOOD, fresh), half)
			"stamped":  # propozycja: pod odciskiem firmowej pieczątki blady znak
				_cut(ci, _tex[m], c, 0.9, Color(Pal.SCAB, 0.18), half)
			_:
				_cut(ci, _tex[m + "_line"], c, 1.0, Color(Pal.VOID, 0.9), half)

	func _cut(ci: CanvasItem, t: Texture2D, c: Vector2, k: float, col: Color, half: float) -> void:
		var sz := t.get_size()
		var r := Rect2((c - sz * k * 0.5).round(), sz * k)
		var x0 := maxf(r.position.x, -half)
		var x1 := minf(r.end.x, half)
		if half > 5000.0:
			x0 = r.position.x
			x1 = r.end.x
		if x1 > x0:
			ci.draw_texture_rect_region(t, Rect2(x0, r.position.y, x1 - x0, r.size.y),
				Rect2((x0 - r.position.x) / k, 0, (x1 - x0) / k, sz.y), col)

	func set_current(n: int) -> void:
		for i in entries.size():
			entries[i]["state"] = "done" if i < n else ("current" if i == n else "next")


var _b: Banner
var _t := 0.0
var _step := 0
var _held := false
var _stamp := false


func _ready() -> void:
	Save.enabled = false
	Settings.persist = false
	Settings.set_value(&"locale", "pl")
	var args := OS.get_cmdline_user_args()
	_stamp = args.has("--stamp")
	if args.has("--marks"):
		_marks_board()
		set_process(false)
		return
	for a in args:
		if a.begins_with("--bg="):
			var bg := TextureRect.new()
			bg.texture = ImageTexture.create_from_image(Image.load_from_file(a.get_slice("=", 1)))
			add_child(bg)
			_b = _new_banner()
			add_child(_b)
			_b.position = Vector2(700, 0)
			_b.visible = false
			return
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	GameAPI.start_life({"seed": 3})
	print("entries z gry: ", (GameAPI.snapshot()["run"] as Dictionary).get("phase", {}).get("entries", []))
	var sign: FloorSign = _first("FloorSign")
	sign.clear()
	sign.modulate.a = 0.0  # dzisiejszy sztandar i pasek fal ustępują temu
	sign.process_mode = Node.PROCESS_MODE_DISABLED
	var plaque := _first("PhasePlaque") as Control
	if plaque != null:
		plaque.modulate.a = 0.0
	_b = _new_banner()
	sign.get_parent().add_child(_b)
	_b.position = Vector2(roundf((sign.get_parent() as Control).size.x * 0.5), 0)  # oś pola gry, nie ekranu
	_b.visible = false


func _new_banner() -> Banner:
	var b := Banner.new()
	b.title = "PIĘTRO TRZECIE"
	b.subtitle = "KRYPTA DŁUŻNIKÓW"
	b.number = "P-003"
	for i in PLAN.size():
		b.entries.append({"wave": i + 1, "kind": PLAN[i], "state": "current" if i == 0 else "next", "count": 0})
	return b


func _process(delta: float) -> void:
	if _b == null:
		return
	_t += delta
	var t := _t - WARM_S
	if t < 0.0:
		return
	_b.visible = true
	for l: Label in get_tree().root.find_children("*", "Label", true, false):
		if l.text.begins_with("tick:"):
			l.modulate.a = 0.0  # licznik deweloperski
	if _stamp:
		_stamp_step(t)
		return
	if t < 0.95:
		_hold(true)
		_b.show_at("enter", t)
	elif t < 2.75:
		_b.show_at("big", 0.0)
	elif t < 3.5:
		_b.show_at("morph", t - 2.75)
	else:
		_hold(false)  # taśma na miejscu – zegar rusza
		_strip(t - 3.5)


## Fala 1 → 2 → 3 w miejscu, potem 3 → 4 z przewinięciem (okno trzyma dwie przebyte przed bieżącą).
func _strip(t: float) -> void:
	var cur := clampi(int(t / 0.9), 0, 2)
	var since := t - cur * 0.9
	if t < 3.0:
		_b.set_current(cur)
		_b._fresh = clampf(since / 0.15, 0.2, 1.0) if cur > 0 else 1.0
		_b.show_at("small", 0.0)
	elif t < 3.375:
		_b.set_current(3)
		_b.entries[3]["state"] = "next"  # nowy odcisk dopiero po przewinięciu
		_b.show_at("shift", t - 3.0)
	else:
		_b.first = 1
		_b.set_current(3)
		_b._fresh = clampf((t - 3.375) / 0.15, 0.2, 1.0)
		_b.show_at("small", 0.0)


func _hold(on: bool) -> void:
	if on == _held:
		return
	_held = on
	if on:
		Hourglass.push_pause(PAUSE)
	else:
		Hourglass.pop_pause(PAUSE)
	print("pauza floor_sign: ", Hourglass.is_paused_by(PAUSE))


## Propozycja startu fali: firmowa pieczątka z wejścia do poziomu (undevil_stamp + undevil_stamp_tool) w polu fali.
func _stamp_step(t: float) -> void:
	_b.first = 1
	_b.set_current(3)
	_b.show_at("small", 0.0)
	if _step == 0:
		_step = 1
		var c := Vector2(-0.5 * Banner.PITCH, Banner.SMALL_Y)
		var ink := LevelPaper.stamp(Rect2(c - Vector2(56, 28), Vector2(112, 56)), -5.0)
		ink.name = "Ink"
		ink.visible = false
		_b.add_child(ink)
		var img: Texture2D = Banner.small(UiAssets.texture(&"undevil_stamp_tool", Vector2i(320, 440)), Vector2i(140, 192))
		var tool := LevelPaper.art(img, Rect2(Vector2.ZERO, Vector2(140, 192)))
		tool.name = "Tool"
		tool.pivot_offset = Vector2(70, 180)
		_b.add_child(tool)
	var tl := _b.get_node("Tool") as TextureRect
	var foot := Vector2(-0.5 * Banner.PITCH, Banner.SMALL_Y + 14.0)
	var u := clampf((t - 0.8) / 0.12, 0.0, 1.0)  # spada
	var o := clampf((t - 1.05) / 0.35, 0.0, 1.0)  # odchodzi w dół i w prawo
	var from := foot + Vector2(60, 150)
	tl.position = (from.lerp(foot, u * u) if o <= 0.0 else foot.lerp(foot + Vector2(150, 190), o)) - tl.pivot_offset
	tl.rotation_degrees = lerpf(14.0, 0.0, u) + 16.0 * o
	(_b.get_node("Ink") as Control).visible = u >= 1.0
	if u >= 1.0:
		_b.entries[3]["state"] = "stamped"
		_b.queue_redraw()


## Plansza: rysunek 192 px (×4 wielkości z taśmy) w trzech stanach i obok to samo 1:1.
func _marks_board() -> void:
	var paper := TextureRect.new()
	paper.texture = load("res://assets/ui/form/form_stay_order.png")
	paper.stretch_mode = TextureRect.STRETCH_SCALE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var at := AtlasTexture.new()
	at.atlas = paper.texture
	at.region = Rect2(470, 150, 360, 202)  # czysty papier między kreskami druku
	paper.texture = at
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(paper)
	var ci := Control.new()
	ci.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(ci)
	var b := _new_banner()
	b._tex = b._tex.duplicate()
	var big: Dictionary = {}
	for n: String in b._tex:
		big[n] = load(DIR + n + ".png")
	var kinds := {"wave": "FALA", "mini": "MINI-BOSS", "main": "BOSS"}
	var states := {"done": "PRZEBYTA", "current": "BIEŻĄCA", "next": "PRZYSZŁA"}
	ci.draw.connect(func() -> void:
		var row := 0
		for s: String in states:
			var col := 0
			for k: String in kinds:
				var c := Vector2(400 + col * 405, 240 + row * 330)
				var tx: Texture2D = big["mark_" + k + ("_line" if s == "next" else "")]
				var tint: Color = {"done": Color(Pal.SCAB, 0.3), "current": Pal.BLOOD, "next": Color(Pal.VOID, 0.9)}[s]
				var kk := 0.9 if s == "current" else 1.0
				if s == "current":
					ci.draw_texture_rect(big["frame"], Rect2(c - Vector2(200, 116), Vector2(400, 232)), false, Pal.BLOOD)
				ci.draw_texture_rect(tx, Rect2(c - Vector2(96, 96) * kk, Vector2(192, 192) * kk), false, tint)
				if s == "done":
					ci.draw_texture_rect(big["tick"], Rect2(c + Vector2(40, -8), Vector2(112, 112)), false, Pal.BLOOD)
				b.mark(ci, Vector2(1660 + (col - 1) * 110, c.y), {"kind": k, "state": s}, 1e4, 1.0)
				col += 1
			row += 1)
	var i := 0
	for s: String in states:
		var l := LevelPaper.ink(states[s], 24, Pal.SCAB, Rect2(30, 224 + i * 330, 200, 32))
		add_child(l)
		add_child(LevelPaper.ink(kinds.values()[i], 32, Pal.INK, Rect2(200 + i * 405, 40, 400, 44),
			HORIZONTAL_ALIGNMENT_CENTER))
		i += 1
	add_child(LevelPaper.ink("1:1 NA TAŚMIE", 24, Pal.INK, Rect2(1490, 46, 340, 32), HORIZONTAL_ALIGNMENT_CENTER))


func _first(cls: String) -> Node:
	var f := get_tree().root.find_children("*", cls, true, false)
	return f[0] if not f.is_empty() else null
