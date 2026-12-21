# Sonda rozwijania papirusu opisu (Grafik, 21.12.2026, PROPOZYCJA – odizolowana, nic z gry nie zmienia).
# Warstwy z makiet (art/v3/makiety/papirus_warstwy_animacji.py) wczytywane z dysku (--dir=<katalog>):
#   A – zwój na drążkach: papier odsłaniany od góry, dolna rolka zjeżdża w dół (0,22 s, lekkie przestrzelenie);
#   C – formularz Undevil Inc.: kartka wysuwa się w dół ze stalowej szczeliny (0,20 s, wyhamowanie).
# Oś czasu: 0,5 s otwarcie · 1,6 s zamknięcie (0,12 s) · 2,0 s ponowne otwarcie · 3,0 s koniec.
# „Ogranicz ruch” (--reduce): papirus pojawia się i znika od razu w stanie końcowym (Settings.reduce_motion).
# Użycie: godot --path . res://tests/scenes/parchment_unroll_probe.tscn --write-movie <out>.avi --fixed-fps 60 \
#   -- --dir=<katalog warstw> --concept=a|c [--reduce]
extends Control

const OPEN_S := {"a": 0.22, "c": 0.20}
const CLOSE_S := 0.12
const TIMELINE := [[0.5, "open"], [1.6, "close"], [2.0, "open"], [3.0, "quit"]]
const SHADOW_OFF := Vector2(6, 8)

var _dir := ""
var _concept := "a"
var _meta: Dictionary = {}
var _t := 0.0
var _step := 0
var _k := 0.0  # 0 – zwinięty, 1 – rozwinięty
var _from := 0.0
var _to := 0.0
var _anim_t := 0.0
var _anim_len := 0.0
var _visible := false
var _clip: Control
var _paper: TextureRect
var _paper_sh: TextureRect
var _roll: TextureRect
var _slot: TextureRect


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.get_slice("=", 1)
		elif a.begins_with("--concept="):
			_concept = a.get_slice("=", 1)
		elif a == "--reduce":
			Settings.persist = false
			Settings.reduce_motion = true
	_meta = JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join("warstwy.json")))[_concept]
	var bg := _rect(_tex("tlo_sklep.png"))
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(bg)
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.position = Vector2(_meta["pos"][0], _meta["pos"][1])
	_clip.size = Vector2(_meta["size"][0], 0)
	_clip.visible = false
	add_child(_clip)
	var main_tex := _tex("a_papier.png" if _concept == "a" else "c_kartka.png")
	_paper_sh = _rect(main_tex)
	_paper_sh.modulate = Color(0, 0, 0, 0.45)
	_paper = _rect(main_tex)
	_clip.size.x += SHADOW_OFF.x
	_clip.add_child(_paper_sh)
	_clip.add_child(_paper)
	if _concept == "a":
		_roll = _rect(_tex("a_rolka.png"))
		_roll.visible = false
		add_child(_roll)
	else:
		_slot = _rect(_tex("c_szczelina.png"))
		_slot.position = Vector2(_meta["slot_pos"][0], _meta["slot_pos"][1])
		add_child(_slot)
	_apply()


func _tex(name: String) -> Texture2D:
	return ImageTexture.create_from_image(Image.load_from_file(_dir.path_join(name)))


func _rect(t: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # ilustracja (filter: "linear")
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _process(delta: float) -> void:
	_t += delta
	while _step < TIMELINE.size() and _t >= float(TIMELINE[_step][0]):
		var ev: String = TIMELINE[_step][1]
		_step += 1
		if ev == "quit":
			get_tree().quit()
			return
		_start(1.0 if ev == "open" else 0.0, OPEN_S[_concept] if ev == "open" else CLOSE_S)
	if _anim_len > 0.0:
		_anim_t = minf(_anim_t + delta, _anim_len)
		var u := _anim_t / _anim_len
		_k = lerpf(_from, _to, _ease(u) if _to > _from else u * u)
		if _anim_t >= _anim_len:
			_anim_len = 0.0
			_k = _to
			_visible = _to > 0.0
	_apply()


func _start(to: float, length: float) -> void:
	_visible = true
	_from = _k
	_to = to
	if Settings.reduce_motion:  # od razu w stanie końcowym
		_k = to
		_anim_len = 0.0
		_visible = to > 0.0
		return
	_anim_t = 0.0
	_anim_len = length


## Otwarcie: A – wyjście z lekkim przestrzeleniem (back), C – wyhamowanie (cubic out).
func _ease(u: float) -> float:
	if _concept == "a":
		var c1 := 1.4
		var v := u - 1.0
		return 1.0 + (c1 + 1.0) * v * v * v + c1 * v * v
	return 1.0 - pow(1.0 - u, 3.0)


func _apply() -> void:
	_clip.visible = _visible
	var w: float = _meta["size"][0]
	var h: float = _meta["size"][1]
	_paper_sh.position = SHADOW_OFF
	if _concept == "a":
		var top_h: float = _meta["top_h"]
		var roll_y: float = _meta["roll_y"]
		var vis := roundf(top_h + (roll_y + 8.0 - top_h) * _k)
		_clip.size = Vector2(w + SHADOW_OFF.x, vis)
		_roll.visible = _visible
		_roll.position = _clip.position + Vector2(0, vis - 8.0)
	else:
		_clip.size = Vector2(w + SHADOW_OFF.x, h + SHADOW_OFF.y)
		var y := roundf(-h * (1.0 - _k))
		_paper.position.y = y
		_paper_sh.position.y = y + SHADOW_OFF.y
		_slot.visible = _visible
