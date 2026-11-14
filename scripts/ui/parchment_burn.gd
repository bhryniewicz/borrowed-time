# ParchmentBurn – Stół kreślarski płonie przy śmierci (M7, Q-132 c; `09_schematy` §2.8 – miejsce ROBOCZE wg
# rekomendacji Reżysera D83: przed ScreenLifeSummary). Pełny ekran nad podsumowaniem: tło `ink`, pergamin
# `schem_parchment[_reduced]` ×3 (wysokość jak na Stole, na środku – bez panelu bocznego), nad nim taśma Animatora
# `schematics_parchment_burn` (445×323 ×3, lewy górny róg = pergamin, ostatnia klatka = popiół), napis
# `THE SCHEMATICS BURN`. Po taśmie popiół stoi HOLD_S i warstwa znika; klik pomija. „Ogranicz ruch” – od razu
# ostatnia klatka (popiół). Schematy przepadają z życiem – stan już rozliczony, tu tylko obraz.
class_name ParchmentBurn
extends Control

signal done

const AT := Vector2(291, 102)  # lewy górny róg pergaminu (Stół: 30,102 – tu bez panelu bocznego, na środku)
const SCALE := 3
## v3 (A2/G6): kadr taśmy w px ekranu = pergamin 445×323 ×3 (klatka v3 256×186 – nie liczyć z rozmiaru klatki).
const BURN_BOX := Vector2i(1335, 969)
const HOLD_S := 0.8
const MAX_S := 8.0  # bezpiecznik: kurtyna (STOP) nigdy nie zostaje nad ekranem dłużej (taśma bez `finished`)
const TITLE_Y := 36

var _anim: UiAnim
var _hold := -1.0
var _age := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var base := ColorRect.new()
	base.color = Pal.INK
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var table := Control.new()  # kadr 1920×1080 na środku (aspect `expand`)
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table.anchor_left = 0.5
	table.anchor_right = 0.5
	table.anchor_top = 0.5
	table.anchor_bottom = 0.5
	table.offset_left = -960
	table.offset_top = -540
	table.offset_right = 960
	table.offset_bottom = 540
	add_child(table)
	var parch := SchemBits.art(UiAssets.blood_variant(&"schem_parchment"), SCALE)
	parch.position = AT
	table.add_child(parch)
	var fx := TextureRect.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.position = AT
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	table.add_child(fx)
	_anim = UiAnim.new(fx)
	fx.add_child(_anim)
	var title := UiBits.label(tr("UI_SCHEM_BURN"), &"LabelPlaque")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, TITLE_Y)
	title.size = Vector2(1920, 48)
	table.add_child(title)
	var id := &"schematics_parchment_burn"
	if not UiAssets.show_art(fx, _anim, id, 1, BURN_BOX):
		fx.visible = false
		_hold = HOLD_S
		return
	if Settings.reduce_motion:
		_anim.show_frame(_anim.frame_count() - 1)
		_anim.stop()
		_hold = HOLD_S
		return
	_anim.finished.connect(func() -> void: _hold = HOLD_S)


func _process(delta: float) -> void:
	_age += delta
	if _age >= MAX_S:
		_finish()
		return
	if _hold < 0.0:
		return
	_hold -= delta
	if _hold <= 0.0:
		_finish()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		accept_event()
		_finish()


func _finish() -> void:
	if is_queued_for_deletion():
		return
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # nie łapie już kliknięć (np. SCAR TREE pod spodem)
	done.emit()
	queue_free()
