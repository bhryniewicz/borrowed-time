# SurvivorForm – wspólne liczby stempla i pola pieczątki druków UNDEVIL INC. (ChoiceSheet, LevelSheet, AbandonForm,
# SummaryGambleField). Sam druk losu Ocalonego (arkusze `fate_sheet_N`) zastąpił ChoiceSheet na wspólnym ekranie wyboru
# (24.12.2026) – zostały tylko czasy stempla i rysunek wskazanego pola.
class_name SurvivorForm
extends RefCounted

const FIELD_DASH := Vector2(12, 8)  # nadruk ramki pola: kreska, przerwa (gen_work_form.py: _dashes)
const FIELD_W := 4.0
const FIELD_TINT := 0.1
const FALL_S := 0.15
const HOLD_S := 0.09
const LIFT_S := 0.20
const SHAKE := [Vector2(3, 5), Vector2(-3, -3), Vector2(2, 3), Vector2(-2, -2), Vector2(1, 1)]  # drganie po uderzeniu
const SHAKE_STEP_S := 0.034


## Wskazane pole: grubsze kreski na tych samych miejscach co nadruk i lekki tusz pod nimi.
static func draw_field(ci: Control) -> void:
	var r := Rect2(Vector2.ZERO, ci.size)
	ci.draw_rect(r, Color(Pal.BLOOD, FIELD_TINT))
	for horiz: bool in [true, false]:
		var length := r.size.x if horiz else r.size.y
		var n := roundi((length + FIELD_DASH.y) / (FIELD_DASH.x + FIELD_DASH.y))
		var step := (length - FIELD_DASH.x) / (n - 1)
		for i in n:
			var p := roundf(i * step)
			for q: float in [-1.0, (r.size.y if horiz else r.size.x) - FIELD_W + 2.0]:
				var at := Vector2(p, q) if horiz else Vector2(q, p)
				var dash := Vector2(FIELD_DASH.x, FIELD_W) if horiz else Vector2(FIELD_W, FIELD_DASH.x)
				ci.draw_rect(Rect2(at, dash), Pal.BLOOD)

