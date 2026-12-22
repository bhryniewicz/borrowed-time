# StaffFileButton – papierowe pole do kliknięcia na druku firmy (okno resetu, RESET na kwicie Udziałów): ta sama
# bordowa ramka z cienką linią w środku co pole zgody w wierszu Akt (StaffFileRow). Najechanie / fokus – pole zalewa
# bordowy tusz, wciśnięcie – tusz ciemnieje, nieaktywny – kreski i blady napis. `icon_id` – znak nad napisem.
# Zachowanie i dźwięki jak PlaqueButton.
class_name StaffFileButton
extends PlaqueButton

const PX := 28
const PX_ICON := 22  # napis pod znakiem
const SIT := 3.0  # litery kroju siedzą wysoko
const ICON := 56.0
const ICON_Y := 10.0

var icon_id: StringName = &""


static func create(caption: String, px: Vector2, sign_id: StringName = &"") -> StaffFileButton:
	var b := StaffFileButton.new()
	b.text = caption
	b.icon_id = sign_id
	b.custom_minimum_size = px
	b.size = px
	return b


func _fit() -> void:
	_fitted_text = text


func needed_width() -> float:
	return custom_minimum_size.x


func _draw() -> void:
	var lit := (_hovered() or _sunk()) and not disabled
	var r := Rect2(Vector2.ZERO, size)
	if disabled:
		var e := r.grow(-1)
		var c := [e.position, Vector2(e.end.x, e.position.y), e.end, Vector2(e.position.x, e.end.y)]
		for k in 4:
			draw_dashed_line(c[k], c[(k + 1) % 4], Pal.FLESH_DARK, 2.0, 8.0)
	else:
		var fill := Color(Pal.BONE, 0.45)
		if lit:
			fill = Pal.SCAB_DARK if _sunk() else Pal.SCAB
		draw_rect(r, fill)
		draw_rect(r.grow(-1), Pal.SCAB, false, 2.0)
		draw_rect(r.grow(-6), Pal.FLESH, false, 2.0)
	var col: Color = Pal.FLESH_DARK if disabled else (Pal.BONE if lit else Pal.SCAB)
	var f := DocFont.BOLD
	var px := PX
	var box := r
	if icon_id != &"":
		px = PX_ICON
		box = Rect2(0, ICON_Y + ICON, size.x, size.y - ICON_Y - ICON - 6.0)
		var at := Rect2(Vector2((size.x - ICON) * 0.5, ICON_Y).round(), Vector2(ICON, ICON))
		var tint := Color(1, 1, 1, 0.45 if disabled else 1.0)
		draw_texture_rect(UiAssets.texture(icon_id, Vector2i(56, 56)), at, false, tint)
	var y := box.position.y + (box.size.y - f.get_ascent(px) - f.get_descent(px)) * 0.5 + f.get_ascent(px) + SIT
	draw_string(f, Vector2(0, y).round(), text.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x, px, col)
