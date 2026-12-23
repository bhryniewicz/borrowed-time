# MachinePanelStage – duża Maszyna w panelu Maszyny: ta sama bryła co w Piwnicy ×4, na plamie cienia. Ruch: spoczynek
# IDLE_S, potem taśma `work` (WORK_LOOPS obiegów) i znowu spoczynek. Bez schematu – sylwetka i kłódka.
# „Ogranicz ruch” – stoi. Pozycja węzła = punkt podstawy Maszyny. Tylko wygląd.
class_name MachinePanelStage
extends Control

const K := 4.0
const IDLE_S := 1.6
const WORK_LOOPS := 3
const DROP := 70.0
const DROP_S := 0.2
const SIDE := 130.0
const SIDE_S := 0.16

var _art: TextureRect
var _anim: UiAnim
var _shadow: TextureRect
var _id := &""
var _working := false
var _t := 0.0
var _work_s := 0.0
var _tw: Tween


func _init() -> void:
	name = "Stage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(def: MachineDef, locked: bool) -> void:
	if _tw != null:
		_tw.kill()
	UiBits.clear(self)
	_id = def.art_id
	_shadow = LevelPaper.art(TabBackdrop.soft_disc(), Rect2(-300, -46, 600, 92))
	_shadow.modulate = Color(Pal.VOID_DEEP, 0.95)
	add_child(_shadow)
	var tex := UiAssets.texture(_id, Vector2i(128, 128))
	_art = LevelPaper.art(tex, Rect2((-MachineSheet.ART_FOOT * K).round(), tex.get_size() * K))
	_art.name = "Machine"
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_art)
	_anim = null
	_working = false
	_t = IDLE_S * 0.5
	if locked:
		_art.modulate = Pal.VOID_2
		var lock := UiAssets.boxed(&"icon_lock_closed", Vector2(105, 120))
		lock.position = Vector2(-52, -270)
		add_child(lock)
		return
	_art.modulate = Color(MachineSheet.ART_LIT, MachineSheet.ART_LIT, MachineSheet.ART_LIT)
	_anim = UiAnim.new(_art)
	add_child(_anim)
	_work_s = CellarArt.anim_seconds(_id, &"work") * WORK_LOOPS
	_anim.play(_id, &"idle")


## Górna krawędź bryły względem podstawy (px, ujemna).
func top_y() -> float:
	return (CellarArt.bbox(UiAssets.texture(_id), String(_id)).position.y - MachineSheet.ART_FOOT.y) * K


## Maszyna opada na posadzkę (wejście panelu).
func drop(delay: float) -> void:
	if Settings.reduce_motion:
		return
	modulate.a = 0.0
	position.y -= DROP
	_tw = create_tween()
	_tw.tween_interval(delay)
	_tw.tween_property(self, "position:y", position.y + DROP, DROP_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.parallel().tween_property(self, "modulate:a", 1.0, DROP_S * 0.6)
	for d: float in [5.0, -3.0, 0.0]:
		_tw.tween_property(self, "position:y", position.y + DROP + d, 0.035)


## Zmiana Maszyny: nowa wsuwa się od strony `dir` (−1 / 1), od razu z gotową treścią.
func slide(dir: int) -> void:
	if Settings.reduce_motion:
		return
	var x := position.x
	modulate.a = 0.0
	position.x = x + SIDE * dir
	_tw = create_tween().set_parallel()
	_tw.tween_property(self, "position:x", x, SIDE_S * 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_property(self, "modulate:a", 1.0, SIDE_S)


## Dokańcza ruch wejścia (szybkie przełączanie) – węzeł wraca na `at`.
func settle(at: Vector2) -> void:
	if _tw != null:
		_tw.kill()
	position = at
	modulate.a = 1.0


func _process(delta: float) -> void:
	if _anim == null or Settings.reduce_motion or _work_s <= 0.0:
		return
	_t -= delta
	if _t > 0.0:
		return
	_working = not _working
	_t = _work_s if _working else IDLE_S
	_anim.play(_id, &"work" if _working else &"idle")
