# FloorChoiceScreen – wybór zejścia po skończonym piętrze (makieta 24.12.2026): wspólny ekran wyboru
# (ChoiceFullscreen) z drukami przejść (FloorChoiceSheet), 1–3 drogi. Po stemplu niewybrane druki opadają, wybrany
# zostaje, a ekran czeka: `leaving(i)` = pora na bramę lochu; ten, kto ją gra, woła `drop()` pod zakrytym obrazem.
class_name FloorChoiceScreen
extends ChoiceFullscreen

signal leaving(index: int)

const FALL_AT := 0.3  # od uderzenia stempla
const FALL_S := 0.6
const FALL_STEP_S := 0.09
const FALL_DY := 940.0
const FALL_DEG := 9.0
const LEAVE_AT := 1.15

var _left := false


func open(head: Dictionary, offers: Array) -> void:
	_left = false
	super(head, offers)


func _new_sheet() -> ChoiceSheet:
	return FloorChoiceSheet.new()


func _process(delta: float) -> void:
	if state != St.PICK or not _hit:
		super(delta)
		return
	var before := _t
	_t += delta
	if _forms.size() > 1 and before < FALL_AT and _t >= FALL_AT:
		AudioHub.play("card_flip")
	_fall()
	if not _left and _t >= LEAVE_AT:
		_left = true
		leaving.emit(_cursor)


## Niewybrane druki spadają pod ekran, każdy przechylony na zewnątrz.
func _fall() -> void:
	var k := 0
	for i in _forms.size():
		if i == _cursor:
			continue
		var f := _forms[i]
		var t := clampf((_t - FALL_AT - FALL_STEP_S * k) / FALL_S, 0.0, 1.0)
		k += 1
		if Settings.reduce_motion:
			f.visible = false
			continue
		f.pivot_offset = f.size * 0.5
		f.position.y = TOP + roundf(FALL_DY * t * t)
		f.rotation_degrees = FALL_DEG * t * t * signf(i - _cursor)
