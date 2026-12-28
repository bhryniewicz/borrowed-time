# CharEnterFx – ustawienia i dobór efektów wejścia postaci na ekranie wyboru (21.12.2026):
# zmiana postaci – przejście 3D (CharEnter3D; „Ogranicz ruch” – zwykłe przenikanie);
# `alive` – oddech kadru, mgła i żar; `confirm_fx` – duża zasłona po „play life”.
# Kolory postaci tylko z Pal; `glow` – jeden kolor światła postaci: poświata kamienia,
# światełka na tle. Tylko wygląd.
class_name CharEnterFx
extends RefCounted

const DURATION := 0.82
const MOTIF_PREFIX := "char_enter_motif_"
const NEUTRAL := &"condemned"  # zapas dla postaci bez własnego wpisu

const COL := {
	&"condemned": {"main": Pal.ASH_LIGHT, "dark": Pal.PANEL, "glow": Pal.BONE},
	&"butcher": {"main": Pal.BLOOD, "dark": Pal.SCAB_DARK, "glow": Pal.ALARM},
	&"penitent": {"main": Pal.GRACE_DARK, "dark": Pal.VOID_2, "glow": Pal.GRACE},
	&"gambler": {"main": Pal.ASH_LIGHT, "dark": Pal.PANEL, "glow": Pal.BONE},
	&"clockmaker": {"main": Pal.VOLT_DARK, "dark": Pal.VOID_2, "glow": Pal.VOLT},
}
## Elipsa postaci na ilustracji (środek x, y, promień x, y w UV) – paralaksa postać / tło.
const FIGURE := {
	&"condemned": Vector4(0.62, 0.62, 0.19, 0.48),
	&"butcher": Vector4(0.74, 0.55, 0.22, 0.52),
	&"penitent": Vector4(0.6, 0.56, 0.19, 0.5),
	&"gambler": Vector4(0.62, 0.6, 0.19, 0.5),
	&"clockmaker": Vector4(0.6, 0.62, 0.27, 0.55),
}
## Gaz płynący z lufy w spoczynku (char_enter_alive): wylot x, y, długość smugi, droga kłębu – wszystko w UV.
const GAS := {
	&"butcher": Vector4(0.396, 0.592, 0.42, 0.07),
}

static var alive := true
static var confirm_fx := true


## Pełne przejście czy przenikanie („Ogranicz ruch”).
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
	mat.set_shader_parameter(&"accent_rim", c["glow"])
