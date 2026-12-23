# CharEnterFx – ustawienia i dobór efektów wejścia postaci na ekranie wyboru (21.12.2026):
# zmiana postaci – malowanie nowej ilustracji na starej w stronę wyboru, każda postać innym pędzlem (BRUSH;
# „Ogranicz ruch” – zwykłe przenikanie);
# `alive` – oddech kadru, mgła i żar; `confirm_fx` – duża zasłona po „play life”.
# Kolory postaci tylko z Pal; `glow` – jeden kolor światła postaci: poświata kamienia,
# światełka na tle i czoło farby. Tylko wygląd.
class_name CharEnterFx
extends RefCounted

const DURATION := 0.82
## Odcinki przejścia (ułamek DURATION): farba kryje ekran do COVER_END, rysunek motywu stoi cały do OPEN_AT,
## ok. 0,23 s, potem w tę samą stronę odsłania się nowa ilustracja.
const COVER_END := 0.34
const OPEN_AT := 0.62
## Przerwanie przed tym ułamkiem (nic jeszcze nie namalowano) – następne malowanie rusza od poprzedniej ilustracji.
const KEEP_OLD := 0.06
const MOTIF_PREFIX := "char_enter_motif_"
const BLOOD := {&"butcher": &"char_enter_blood_butcher"}  # własna maska malowania zamiast motywu
const NEUTRAL := &"condemned"  # zapas dla postaci bez własnego wpisu

const COL := {
	&"condemned": {"main": Pal.ASH_LIGHT, "dark": Pal.PANEL, "glow": Pal.BONE},
	&"butcher": {"main": Pal.BLOOD, "dark": Pal.SCAB_DARK, "glow": Pal.ALARM},
	&"penitent": {"main": Pal.SCAB, "dark": Pal.SCAB_DEEP, "glow": Pal.ALARM},
	&"gambler": {"main": Pal.GRACE_DARK, "dark": Pal.VOID_2, "glow": Pal.GRACE},
	&"clockmaker": {"main": Pal.GRACE_DARK, "dark": Pal.VOID_2, "glow": Pal.GRACE},
}
## Pędzel postaci (uniformy shaders/char_enter_stage.gdshader): skazaniec – poziome, poszarpane smugi; rzeźnik – jeden
## zamach tasaka i rozlewająca się krew (maska BLOOD); pokutnik – pasy z góry na dół; hazardzista – wachlarz kart;
## zegarmistrz – po tarczy zegara.
const BRUSH := {
	&"condemned": {"kind": 0, "angle": 0.1, "bands": 6.0, "stagger": 0.26, "rough": 0.26, "drawing": 0.5, "fill": 0.0},
	&"butcher": {"kind": 3, "angle": 0.0, "bands": 1.0, "stagger": 0.0, "rough": 0.0, "drawing": 1.0, "fill": 0.0},
	&"penitent": {"kind": 0, "angle": PI / 2.0, "bands": 8.0, "stagger": 0.45, "rough": 0.16, "drawing": 1.0, "fill": 1.0},
	&"gambler": {"kind": 2, "angle": 0.0, "bands": 7.0, "stagger": 0.55, "rough": 0.04, "drawing": 1.0, "fill": 0.0},
	&"clockmaker": {"kind": 1, "angle": 0.0, "bands": 5.0, "stagger": 0.14, "rough": 0.12, "drawing": 1.0, "fill": 0.0},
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


## Pełne przejście czy przenikanie („Ogranicz ruch”).
static func cuts() -> bool:
	return not Settings.reduce_motion


static func is_alive() -> bool:
	return alive and not Settings.reduce_motion


static func colors(char_id: String) -> Dictionary:
	return COL.get(StringName(char_id), COL[NEUTRAL])


static func apply_brush(mat: ShaderMaterial, char_id: String, dir: int) -> void:
	var b: Dictionary = BRUSH.get(StringName(char_id), BRUSH[NEUTRAL])
	for k: String in b:
		mat.set_shader_parameter(StringName(k), b[k])
	mat.set_shader_parameter(&"dir", float(dir))
	mat.set_shader_parameter(&"cover_end", COVER_END)
	mat.set_shader_parameter(&"open_at", OPEN_AT)


static func figure(char_id: String) -> Vector4:
	return FIGURE.get(StringName(char_id), FIGURE[NEUTRAL])


static func motif(char_id: String) -> Texture2D:
	var id := StringName(MOTIF_PREFIX + char_id)
	if not UiAssets.has_file(id):
		id = StringName(MOTIF_PREFIX + String(NEUTRAL))
	return UiAssets.texture(id, Vector2i(960, 540))


## Maska malowania ilustracji (CharArtStage); zasłona po „play life” bierze zawsze `motif`.
static func stage_mask(char_id: String) -> Texture2D:
	var id := StringName(char_id)
	return UiAssets.texture(BLOOD[id], Vector2i(960, 540)) if BLOOD.has(id) else motif(char_id)


static func apply_colors(mat: ShaderMaterial, char_id: String) -> void:
	var c := colors(char_id)
	mat.set_shader_parameter(&"accent", c["main"])
	mat.set_shader_parameter(&"accent_dark", c["dark"])
	mat.set_shader_parameter(&"accent_rim", c["glow"])
