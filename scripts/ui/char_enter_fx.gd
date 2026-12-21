# CharEnterFx – ustawienia i dobór efektów wejścia postaci na ekranie wyboru (21.12.2026):
# po kliku w kamień cięcie przez czerń w motywie postaci („Ogranicz ruch” – zwykłe przenikanie z shadera
# mgły); `alive` – oddech kadru, mgła i żar; `confirm_fx` – duża zasłona po „play life”.
# Kolory postaci tylko z Pal. Tylko wygląd.
class_name CharEnterFx
extends RefCounted

const DURATION := 0.6
## Ułamek przejścia, w którym podmienia się treść UI (sztandar i tabliczka wjeżdżają).
const SWAP_AT := 0.42
const MOTIF_PREFIX := "char_enter_motif_"
const NEUTRAL := &"condemned"  # zapas dla postaci bez własnego wpisu
const BUTCHER_SHIFT := 0.05  # rozjazd połówek po cięciu tasaka (ułamek szerokości)

const COL := {
	&"condemned": {"main": Pal.ASH_LIGHT, "dark": Pal.PANEL, "rim": Pal.BONE_SHADE, "ember": Pal.ALARM},
	&"butcher": {"main": Pal.BLOOD, "dark": Pal.SCAB_DARK, "rim": Pal.ALARM, "ember": Pal.ALARM},
	&"penitent": {"main": Pal.SCAB, "dark": Pal.SCAB_DEEP, "rim": Pal.ALARM, "ember": Pal.ALARM},
	&"gambler": {"main": Pal.GRACE_DARK, "dark": Pal.VOID_2, "rim": Pal.GRACE, "ember": Pal.GRACE},
	&"clockmaker": {"main": Pal.FLESH_DARK, "dark": Pal.VOID_2, "rim": Pal.BONE, "ember": Pal.GRACE},
}
## Elipsa postaci na ilustracji (środek x, y, promień x, y w UV) – paralaksa postać / tło.
const FIGURE := {
	&"condemned": Vector4(0.62, 0.62, 0.19, 0.48),
	&"butcher": Vector4(0.62, 0.52, 0.27, 0.55),
	&"penitent": Vector4(0.62, 0.6, 0.2, 0.5),
	&"gambler": Vector4(0.62, 0.6, 0.19, 0.5),
	&"clockmaker": Vector4(0.6, 0.62, 0.27, 0.55),
}

static var alive := true
static var confirm_fx := true


## Cięcie czy przenikanie („Ogranicz ruch”).
static func cuts() -> bool:
	return not Settings.reduce_motion


static func is_alive() -> bool:
	return alive and not Settings.reduce_motion


static func colors(char_id: String) -> Dictionary:
	return COL.get(StringName(char_id), COL[NEUTRAL])


static func figure(char_id: String) -> Vector4:
	return FIGURE.get(StringName(char_id), FIGURE[NEUTRAL])


static func motif(char_id: String) -> Texture2D:
	var id := StringName(MOTIF_PREFIX + char_id)
	if not UiAssets.has_file(id):
		id = StringName(MOTIF_PREFIX + String(NEUTRAL))
	return UiAssets.texture(id, Vector2i(960, 540))


static func apply_colors(mat: ShaderMaterial, char_id: String) -> void:
	var c := colors(char_id)
	mat.set_shader_parameter(&"accent", c["main"])
	mat.set_shader_parameter(&"accent_dark", c["dark"])
	mat.set_shader_parameter(&"accent_rim", c["rim"])
