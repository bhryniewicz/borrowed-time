# CharEnterFx – ustawienia i dobór efektów wejścia postaci na ekranie wyboru (21.12.2026, do wyboru autora):
# `variant` – przejście po kliku w kamień: fog (domyślne, czarna mgła), a (maźnięcia pędzla w kolorze postaci),
# b (postać wchodzi w kadr), c (cięcie przez czerń w motywie postaci); `alive` – oddech kadru, mgła i żar;
# `confirm_fx` – duża zasłona po „play life”. Kolory postaci tylko z Pal. Postać zablokowana dostaje neutralny
# zestaw, żeby kolor ani motyw nie zdradzały, kto to jest. Tylko wygląd.
class_name CharEnterFx
extends RefCounted

const VARIANTS: Array[StringName] = [&"fog", &"a", &"b", &"c"]
const DURATION := {&"a": 0.55, &"b": 0.6, &"c": 0.6}
## Ułamek przejścia, w którym podmienia się treść UI (sztandar i tabliczka wjeżdżają).
const SWAP_AT := {&"a": 0.3, &"b": 0.25, &"c": 0.42}
const MODE := {&"a": 1, &"b": 2, &"c": 3}
const BRUSH_ID := &"char_enter_brush"
const MOTIF_PREFIX := "char_enter_motif_"
const NEUTRAL := &"condemned"  # motyw zablokowanych
const BUTCHER_SHIFT := 0.05  # rozjazd połówek po cięciu tasaka (ułamek szerokości)

const NEUTRAL_COL := {"main": Pal.PANEL, "dark": Pal.VOID, "rim": Pal.FLESH_DARK, "ember": Pal.ASH_LIGHT}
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

static var variant: StringName = &"fog"
static var alive := false
static var confirm_fx := false


## Przejście obowiązujące teraz („Ogranicz ruch” – zawsze zwykłe przenikanie z shadera mgły).
static func active() -> StringName:
	return &"fog" if Settings.reduce_motion or not MODE.has(variant) else variant


static func is_alive() -> bool:
	return alive and not Settings.reduce_motion


static func colors(char_id: String, locked: bool) -> Dictionary:
	return NEUTRAL_COL if locked else COL.get(StringName(char_id), NEUTRAL_COL)


static func figure(char_id: String) -> Vector4:
	return FIGURE.get(StringName(char_id), FIGURE[NEUTRAL])


static func motif(char_id: String, locked: bool) -> Texture2D:
	var id := StringName(MOTIF_PREFIX + (String(NEUTRAL) if locked else char_id))
	if not UiAssets.has_file(id):
		id = StringName(MOTIF_PREFIX + String(NEUTRAL))
	return UiAssets.texture(id, Vector2i(960, 540))


static func apply_colors(mat: ShaderMaterial, char_id: String, locked: bool) -> void:
	var c := colors(char_id, locked)
	mat.set_shader_parameter(&"accent", c["main"])
	mat.set_shader_parameter(&"accent_dark", c["dark"])
	mat.set_shader_parameter(&"accent_rim", c["rim"])
