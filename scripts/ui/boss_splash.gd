# BossSplash – scenka z losowym bossem przed ostatnią salą piętra (autor 28.12.2026): ilustracja autora na cały ekran
# z powolnym najazdem, paralaksą i mgłą (shaders/boss_splash.gdshader), sztandar z nazwą w lewym górnym rogu jak na
# innych ekranach (ScreenBanner) i jedno zdanie zapowiedzi na druku firmy u dołu. Prowadzi ją BossCard (czas, klik,
# wyjście); bossowie bez ilustracji `boss_splash_*` mają nadal dawną planszę warstwową.
# Ilustracja z plikiem data/living_art/<id>.json żyje: LivingArt rusza nią w osobnym polu (SubViewport) o rozmiarze
# pliku, a scenka bierze stamtąd obraz zamiast pliku – najazd, mgła i wyjście działają na nim tak samo.
# „Ogranicz ruch”: obraz, sztandar i druk stoją od razu na miejscu.
extends Control

const TAPES := preload("res://scripts/ui/transitions/_tapes.gd")
const LIVING := preload("res://scripts/ui/living_art.gd")
const PREFIX := "boss_splash_"
const DEPTH := "_depth"
const FOG: StringName = &"boss_splash_fog"
const NOTE: StringName = &"boss_splash_note"
const ZOOM := 1.05
const ZOOM_WAY := 0.05  # najazd przez cały czas scenki
const PUSH := 0.012
const PUSH_WAY := 0.03
const LOOK := Vector2(34.0, 16.0)
const IN_S := 0.7
const OUT_S := 0.6
const WALK := 0.28  # wyjście: krok w mgłę
const BREATH := 0.14
const BREATH_S := 2.6
const BANNER_AT := 0.25
const BANNER_S := 0.28
const NOTE_AT := 0.55
const NOTE_S := 0.3
const LEAVE := 0.4  # w tej części wyjścia chowają się sztandar i druk
const NOTE_BOTTOM := 64.0
const NOTE_PAD := Vector2(92.0, 17.0)  # od lewego górnego rogu druku (za odcinkiem z pieczęcią)
const NOTE_PAD_R := 34.0
const NOTE_DIM := 0.16  # papier w półmroku sceny
const PLACE_PX := 16
const LINE_PX := 30
const LINE_MIN := 22
const LINE_Y := 27.0

var art := ""  # id ilustracji, "" = boss bez niej

var _tapes: TAPES
var _live: SubViewport  # ożywiona ilustracja; null = stoi sam plik
var _mat: ShaderMaterial
var _banner: ScreenBanner
var _place: Label
var _line: Label

@onready var _pic: ColorRect = $Picture
@onready var _note: TextureRect = $Note


## Czy `id` z pola `splash` (data/bosses.json) to ilustracja na scenkę.
static func has(id: String) -> bool:
	return id.begins_with(PREFIX) and UiAssets.has_file(StringName(id))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = _pic.material as ShaderMaterial
	_mat.set_shader_parameter(&"dark", Pal.VOID_DEEP)
	_banner = ScreenBanner.attach(self, "")
	var w := float(UiAssets.frame_size(NOTE).x) - NOTE_PAD.x - NOTE_PAD_R
	_place = LevelPaper.ink("", PLACE_PX, Pal.SCAB, Rect2(NOTE_PAD, Vector2(w, 24)))
	_line = LevelPaper.body("", Pal.INK, Rect2(NOTE_PAD + Vector2(0, LINE_Y), Vector2(w, 44)))
	_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	_note.self_modulate = LevelPaper.shade(NOTE_DIM)
	_note.add_child(_place)
	_note.add_child(_line)
	hide()


func _exit_tree() -> void:
	drop()


## Wczytuje w tle ilustrację `id`.
func prepare(id: String) -> void:
	if id != art or _tapes == null:
		drop()
		art = id
		var ids: Array[StringName] = [StringName(id), StringName(id + DEPTH), FOG, NOTE]
		if not Settings.reduce_motion:
			ids.append_array(LIVING.art_ids(StringName(id)))
		_tapes = TAPES.new(ids)
	_tapes.prepare()


func open(id: String, name_key: String, intro_key: String, place: String) -> void:
	prepare(id)
	_tapes.take()
	var pic := _tapes.texture(StringName(id))
	_mat.set_shader_parameter(&"art", _enliven(id, pic))
	_mat.set_shader_parameter(&"still", pic)
	_mat.set_shader_parameter(&"art_px", pic.get_size())
	_mat.set_shader_parameter(&"depth", _tapes.texture(StringName(id + DEPTH)))
	_mat.set_shader_parameter(&"fog", _tapes.texture(FOG))
	_note.texture = _tapes.texture(NOTE)
	_banner.set_title(name_key)
	_place.text = place
	_line.text = tr(intro_key)
	var fs := LINE_PX
	var font := _line.get_theme_font(&"font")
	while fs > LINE_MIN and font.get_string_size(_line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > _line.size.x:
		fs -= 1
	_line.add_theme_font_size_override(&"font_size", fs)
	show()


## Obraz dla scenki: ożywiona ilustracja albo sam plik. Pętla zaczyna od `enter_s` ilustracji, żeby jej zdarzenie
## (`events`) wypadło w czasie scenki.
func _enliven(id: String, pic: Texture2D) -> Texture2D:
	_still()
	if Settings.reduce_motion:
		return pic
	var rect := LevelPaper.art(pic, Rect2(Vector2.ZERO, pic.get_size()))
	var living := LIVING.attach(rect, StringName(id)) as LIVING
	if living == null:
		rect.free()
		return pic
	LIVING.seek(float(living.cfg.get("enter_s", 0.0)))
	living.amount = 1.0  # wejście zasłania mgła scenki
	living.cfg["look_px"] = [0, 0]  # za myszą rusza cały obraz scenka
	_live = SubViewport.new()
	_live.name = "Live"
	_live.size = Vector2i(pic.get_size())
	_live.disable_3d = true
	_live.gui_disable_input = true
	_live.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_live.add_child(rect)
	add_child(_live)
	return _live.get_texture()


func _still() -> void:
	if _live != null:
		_live.queue_free()
		_live = null


func drop() -> void:
	art = ""
	hide()
	_still()
	if _tapes != null:
		_tapes.release()
		_tapes = null
	for p: StringName in [&"art", &"still", &"depth", &"fog"]:
		if _mat != null:
			_mat.set_shader_parameter(p, null)
	if _note != null:
		_note.texture = null


## Klatka: `t` od wejścia, `way` 0…1 drogi do końca scenki, `out` 0…1 wyjścia, `look` mysz -1…1.
func pose(t: float, way: float, out: float, look: Vector2) -> void:
	var still := Settings.reduce_motion
	var into := 1.0 if still else clampf(t / IN_S, 0.0, 1.0)
	var walk := pow(out, 1.6)
	_mat.set_shader_parameter(&"size_px", size)
	_mat.set_shader_parameter(&"t", 0.0 if still else t)
	_mat.set_shader_parameter(&"zoom", ZOOM if still else ZOOM + ZOOM_WAY * way + WALK * walk)
	_mat.set_shader_parameter(&"push", PUSH if still else PUSH + PUSH_WAY * way + WALK * 0.4 * walk)
	_mat.set_shader_parameter(&"look", Vector2.ZERO if still else look * LOOK)
	_mat.set_shader_parameter(&"mist", maxf(1.0 - _ease(into), clampf(out * 1.5, 0.0, 1.0)))
	_mat.set_shader_parameter(&"light", _ease(into) * (1.0 - clampf(out * 2.0 - 1.0, 0.0, 1.0)))
	_mat.set_shader_parameter(&"breath", 0.0 if still else BREATH * sin(t * TAU / BREATH_S))
	var away := clampf(out / LEAVE, 0.0, 1.0)
	away *= away
	var b := 1.0 if still else _ease(clampf((t - BANNER_AT) / BANNER_S, 0.0, 1.0))
	_banner.position.x = roundf(-_banner.size.x * (1.0 - b + away))
	var n := 1.0 if still else _ease(clampf((t - NOTE_AT) / NOTE_S, 0.0, 1.0))
	var k := minf(size.x / 1920.0, size.y / 1080.0)
	var box := Vector2(UiAssets.frame_size(NOTE)) * k
	var rest := size.y - NOTE_BOTTOM * k - box.y
	_note.scale = Vector2(k, k)
	_note.position = Vector2((size.x - box.x) * 0.5, lerpf(size.y, rest, n - away * n)).round()


static func _ease(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)
