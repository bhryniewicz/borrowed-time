# Przejścia ekranów v3 (D185, E7): nakładka nad wszystkimi ekranami (CanvasLayer, warstwa nad Overlay samouczka).
# Słucha EventBus screen_opened / screen_closed i gra taśmę Animatora (assets/anim/transition/transition.tres:
# sand 450 ms, ink 400 ms, veil 450 ms, hourglass 700 ms; kadr 640×360 skalowany do widocznego okna, LINEAR).
# Ekran pod spodem zmienia się od razu (Piwnica/router reagują na to samo zdarzenie), dlatego nakładka chwyta
# ostatnią narysowaną klatkę (stary ekran) i trzyma ją pod taśmą do klatki `hit_frame` (metadata taśmy) – wtedy
# znika i spod zakrytej taśmy wychodzi nowy ekran. animation_finished → wszystko ukryte.
# Zasady: tylko wygląd (nie woła GameAPI, nie rusza Hourglass – pauza piasku bez zmian); wejście myszy blokowane
# najwyżej przez czas animacji (twardy limit liczony deltą klatek); w trakcie przejścia kolejne zdarzenia są
# pomijane; Settings.reduce_motion → podmiana bez nakładki; headless – bez przejść.
class_name TransitionLayer
extends CanvasLayer

const FRAMES_PATH := "res://assets/anim/transition/transition.tres"
const FRAME_PX := Vector2(640, 360)
## id ekranu (screen_opened/closed) → animacja (D185 przypisanie; ROBOCZE: upgrade_tree – sand jak Maszyna).
const ANIM_BY_SCREEN := {
	"build": &"sand", "upgrade_tree": &"sand",
	"drafting": &"ink", "scar_tree": &"ink",
	"counter": &"hourglass",
	"envelope": &"veil", "backroom": &"veil", "pawnshop": &"veil", "choir": &"veil", "alembic": &"veil",
	"hooks": &"veil", "scrapyard": &"veil",
	"hand": &"veil", "offer": &"veil",
}
## Ręka i oferta demona – veil przyspieszony (450 → 300 ms).
const SPEED_BY_SCREEN := {"hand": 1.5, "offer": 1.5}
## Zapas na twardy limit blokady (s) ponad czas taśmy (czas klatek, ten sam co taśmy – nie zegar ścienny).
const BLOCK_MARGIN_S := 0.05

## false = przejścia wyłączone (zrzuty „przed”, testy).
static var enabled := true
## Liczniki (testy / sondy).
var played: int = 0
var last_anim: StringName = &""

var _block: Control
var _freeze: TextureRect
var _anim: AnimatedSprite2D
var _hit := 0
var _left_s := 0.0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_block = $Block
	_freeze = $Block/Freeze
	_anim = $Anim
	if _anim.sprite_frames == null and ResourceLoader.exists(FRAMES_PATH):
		_anim.sprite_frames = load(FRAMES_PATH) as SpriteFrames
	_anim.frame_changed.connect(_on_frame)
	_anim.animation_finished.connect(_finish)
	_finish()
	EventBus.screen_opened.connect(func(p: Dictionary) -> void: play_for(str(p.get("id", ""))))
	EventBus.screen_closed.connect(func(p: Dictionary) -> void: play_for(str(p.get("id", ""))))


func active() -> bool:
	return _anim.visible


## Przejście dla ekranu `id` (brak w mapie / ruch ograniczony / trwa inne przejście → nic).
func play_for(id: String) -> bool:
	if not ANIM_BY_SCREEN.has(id):
		return false
	return play(ANIM_BY_SCREEN[id], float(SPEED_BY_SCREEN.get(id, 1.0)))


func play(anim: StringName, speed := 1.0) -> bool:
	if not enabled or Settings.reduce_motion or active() or DisplayServer.get_name() == "headless":
		return false
	var sf := _anim.sprite_frames
	if sf == null or not sf.has_animation(anim):
		return false
	_capture()
	var hits: Variant = sf.get_meta(&"hit_frame", {})
	_hit = int((hits as Dictionary).get(String(anim), 0)) if hits is Dictionary else 0
	var rect := get_viewport().get_visible_rect()
	var k := maxf(rect.size.x / FRAME_PX.x, rect.size.y / FRAME_PX.y)
	_anim.position = rect.position
	_anim.scale = Vector2(k, k)
	_anim.speed_scale = speed
	_anim.visible = true
	_block.mouse_filter = Control.MOUSE_FILTER_STOP
	var dur := 0.0
	for i in sf.get_frame_count(anim):
		dur += sf.get_frame_duration(anim, i) / sf.get_animation_speed(anim)
	_left_s = dur / speed + BLOCK_MARGIN_S
	_anim.play(anim)
	played += 1
	last_anim = anim
	return true


## Ostatnia narysowana klatka (stary ekran) jako tło pod taśmą do klatki hit.
func _capture() -> void:
	_freeze.texture = null
	_freeze.visible = false
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	_freeze.texture = ImageTexture.create_from_image(img)
	_freeze.visible = true


func _on_frame() -> void:
	if _anim.frame >= _hit:
		_freeze.visible = false
		_freeze.texture = null


func _process(d: float) -> void:
	if not active():
		return
	_left_s -= d
	if _left_s <= 0.0:
		_finish()


func _finish() -> void:
	_anim.stop()
	_anim.visible = false
	_freeze.visible = false
	_freeze.texture = null
	_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
