# Zrzuty kontrolne Piwnicy v4 (Grafik, przegląd 13.11 – Z05, Z06, Z07-UI, Z09-UI, Z10, Z14, Z22): prawdziwa gra
# (main.tscn), stan przez GameAPI. Stany: `cellar` (start), `full` (pełne pierścienie, fala ze stratą → `−N`),
# `tips` (rząd małych walut z podpowiedziami-nazwami pokazanymi na zrzucie – nakładka sondy, jak `.tip` makiety),
# `reduced` (krew ograniczona), `door` (drzwi uchylone – jak po najechaniu). Bez zapisu Meta i ustawień.
# Użycie: godot --path . --resolution 1920x1080 res://tests/scenes/z01_capture.tscn -- --probe=z05 --state=full
#   --out=<plik>.png
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "cellar"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
	Save.enabled = false
	Settings.persist = false
	Meta.tutorial_flags = {}
	Settings.reduce_motion = false
	Settings.blood_mode = &"reduced" if _state == "reduced" else &"full"
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Meta.tutorial_flags = {}
	Run.earn(&"blood", 485, &"probe")
	Run.earn(&"souls", 120, &"probe")
	Run.earn(&"scrap", 5, &"probe")
	if _state in ["full", "tips", "reduced"]:
		# bez kładzenia ofiar – pierścienie się zapełniają, kolejna fala traci nadwyżkę (`run.chute.lost`)
		var guard := 0
		while int((Run.snapshot().get("chute", {}) as Dictionary).get("lost", 0)) == 0 and guard < 40:
			GameAPI.advance(DB.balance.s_to_ticks(5.0))
			guard += 1
	await get_tree().process_frame
	await get_tree().process_frame
	var cellar := get_tree().root.find_child("Cellar", true, false)
	if _state == "tips" and cellar != null:
		_show_tips(cellar)
	if _state == "door" and cellar != null:
		var door := cellar.find_child("BackroomDoor", true, false)
		if door != null:
			door.call(&"_ajar", true)


## Podpowiedzi małych walut na zrzucie: plakietka `bone` z nazwą pod każdą (tekst = tooltip_text plakietki).
func _show_tips(cellar: Node) -> void:
	var res := cellar.find_child("Resources", true, false) as Control
	if res == null:
		return
	var boxes: Array[Node] = res.find_children("*", "J4Box", true, false)
	var k := 0
	for b: Node in boxes:
		var c := b as Control
		if c.tooltip_text == "":
			continue
		var tip := J4Box.make([[Pal.INK, 3]], Pal.BONE, 3, Vector4(8, 3, 8, 3))
		tip.add_child(J4Bits.label(c.tooltip_text, &"LabelLabel", Pal.VOID))
		tip.top_level = true
		c.add_child(tip)
		tip.reset_size()
		tip.global_position = c.global_position + Vector2(roundf((c.size.x - tip.size.x) * 0.5), c.size.y + 10 + (k % 2) * 34)
		k += 1
