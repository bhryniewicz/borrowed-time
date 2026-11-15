# ClassChoice (system designu, komponent `ClassChoice`; M6 §2): mini-wybór klasy przy rekrutacji Ocalonego – z karty
# przy Maszynie, z Progu i z ławy Chóru. Tytuł `RECRUIT · 0:15` (cena z akcji, 0 → `FREE` – D89), dwie opcje:
# sprite pomocnika ×3, nazwa, rodziny Maszyn (z `HelperDef.families`, gdy jest), zablokowana → powód (`WHY_*`).
# Klik opcji → `picked(action)` z pełną akcją (`survivor_recruit` / `threshold_recruit` / `choir_recruit`);
# `CANCEL` → `cancelled`. Nic nie liczy – ceny i blokady z available_actions.
class_name ClassChoice
extends PanelContainer

signal picked(action: Dictionary)
signal cancelled

const OPT := Vector2(176, 0)
const SPRITE_SCALE := 3

## klasa → pełna akcja (enabled, why_disabled, cost, params)
var options: Dictionary = {}


func _ready() -> void:
	theme_type_variation = &"PanelOffer"
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


func setup(opts: Dictionary) -> void:
	options = opts
	if is_node_ready():
		_build()


func _build() -> void:
	UiBits.clear(self)
	var col := UiBits.vbox(12)
	var any: Dictionary = {}
	for cls: StringName in SurvivorBits.CLASSES:
		if not (options.get(cls, {}) as Dictionary).is_empty():
			any = options[cls]
			break
	var title := UiBits.label(tr("UI_RECRUIT_FMT").format({"t": SurvivorBits.sand_text(any)}), &"LabelTitle")
	col.add_child(title)
	var row := UiBits.hbox(12)
	for cls: StringName in SurvivorBits.CLASSES:
		row.add_child(_option(cls, options.get(cls, {})))
	col.add_child(row)
	var cancel := RoomBits.small_button(tr("UI_CANCEL"))
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_END
	cancel.pressed.connect(func() -> void: cancelled.emit())
	col.add_child(cancel)
	add_child(col)


## Opcja klasy (D261, Q-321): sprite pomocnika ×3 nad tabliczką `PlaqueButton` z nazwą klasy (para wyboru – bez
## lampki), pod nią rodziny Maszyn albo powód blokady. Klik tabliczki albo sprite'a → `picked`.
func _option(cls: StringName, a: Dictionary) -> Control:
	var ok := bool(a.get("enabled", false))
	var col := UiBits.vbox(6)
	col.custom_minimum_size = OPT
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	var spr := SurvivorBits.class_sprite(cls, SPRITE_SCALE)
	spr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(spr)
	var b := PlaqueButton.make_plain(SurvivorBits.class_name_text(cls), Vector2(OPT.x, 64))
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.disabled = not ok
	if not ok:
		b.tooltip_text = SurvivorBits.why(a)
	b.pressed.connect(func() -> void: picked.emit(a))
	col.add_child(b)
	if ok:
		spr.mouse_filter = Control.MOUSE_FILTER_STOP
		spr.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		spr.gui_input.connect(func(ev: InputEvent) -> void:
			var mb := ev as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				picked.emit(a))
	var fam := _families(cls, a)
	if fam != "":
		var f := UiBits.label(fam, &"LabelLabel", Pal.BONE_SHADE if ok else Pal.FLESH_DARK)
		f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(f)
	if not ok:
		var w := UiBits.label(SurvivorBits.why(a), &"LabelLabel", Pal.FLESH_DARK)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(w)
	return col


## Rodziny Maszyn klasy: `preview.families` akcji albo `HelperDef.families` (M6, Mechanik).
static func _families(cls: StringName, a: Dictionary) -> String:
	var fams: Array = (a.get("preview", {}) as Dictionary).get("families", [])
	if fams.is_empty():
		var def := DB.get_def(&"helpers", cls)
		if def != null and &"families" in def:
			fams = def.get(&"families")
	var parts: Array[String] = []
	for f: Variant in fams:
		parts.append(TranslationServer.translate("UI_FAMILY_%s" % str(f).to_upper()))
	return " · ".join(parts)
