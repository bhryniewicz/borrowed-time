# Klocki UI Kajdan (wybór po ustalonych falach): kolory i nazwy tagów, teksty Kajdan z kluczy, ikona Kajdan po id,
# etykieta Niepokoju, popiersie demona w fazie, pisanie dymku. Nic nie liczy – formatuje to, co podał stan
# (widok `run.years_state`).
class_name ShackleBits
extends RefCounted

## tag Kajdan → kolor ramki tagu (Tag na karcie). Kanon: ramka ikony Kajdan `blood`
## (perki/03 §8); kolor tagu = materiał stylu: Wyrok `blood`, Pokuta `bone-shade`, hazard `bone` (BRANCH gamble),
## automatyzacja `ash-light` (Maszyny), czas `flesh` (piasek), ekonomia `flesh-dark`.
const TAG_COLOR := {
	&"kill": Pal.BLOOD, &"spare": Pal.BONE_SHADE, &"gamble": Pal.BONE, &"automation": Pal.ASH_LIGHT,
	&"time": Pal.FLESH, &"economy": Pal.FLESH_DARK, &"default": Pal.ALARM,
}
## etykieta Niepokoju → klucz (SLOWNIK `demon_unrest`). D244: 6 etapów Kręgu I (0–6: calm … furious); przy innej
## liczbie etapów etykietę wybiera YearsSystem (`label_key` w `run.years_state` i `stages[]`) – UI jej nie liczy.
## Indeks klucza = numer ikony `icon_unrest_<n>` (0 calm … 6 furious).
const UNREST_KEYS: Array[String] = ["UI_UNREST_CALM", "UI_UNREST_WATCHFUL", "UI_UNREST_UNEASY", "UI_UNREST_TENSE",
	"UI_UNREST_ANGRY", "UI_UNREST_WRATHFUL", "UI_UNREST_FURIOUS"]
const TYPE_S := 0.03  # typewriter demona: +1 znak co 30 ms (juice – ekrany-ui)
## Rozmiar kafla Kajdan na karcie (px).
const CARD_PX := 144
## Przyciemnienie pod wyborem Kajdan (v3: przygaszona Piwnica zamiast pasków 45° – ilustracja v3 dopuszcza alfę).
const DIM_A := 0.82  # `void` z alfą


static func tag_color(tag: String) -> Color:
	return TAG_COLOR.get(StringName(tag), Pal.ASH_LIGHT)


static func tag_name(tag: String) -> String:
	return CardBits.tr_or("UI_SHACKLE_TAG_%s" % tag.to_upper(), tag.to_upper())


## Nazwa etapu: `key` ze stanu (`label_key`), bez niego – klucz po numerze etapu (6 etapów, D244).
static func unrest_name(stage: int, key := "") -> String:
	return TranslationServer.translate(key if key != "" else UNREST_KEYS[_unrest_index(stage, key)])


## Oko Niepokoju `icon_unrest_<n>`: n = indeks etykiety (`label_key`), nie numer etapu – przy Kręgu z inną liczbą
## etapów oko pasuje do nazwy. Brak wpisu w manifeście → najbliższe niższe oko.
static func unrest_icon(stage: int, key := "") -> StringName:
	for i in range(_unrest_index(stage, key), -1, -1):
		var id := StringName("icon_unrest_%d" % i)
		if UiAssets.has(id):
			return id
	return &"icon_unrest_0"


static func _unrest_index(stage: int, key: String) -> int:
	var i := UNREST_KEYS.find(key)
	return i if i >= 0 else clampi(stage, 0, UNREST_KEYS.size() - 1)


## Klucz etykiety etapu ze stanu: bieżący (`label_key`) albo z listy `stages[]` (`{stage, label_key}`); brak – "".
static func stage_key(view: Dictionary, stage: int) -> String:
	if int(view.get("stage", -1)) == stage and str(view.get("label_key", "")) != "":
		return str(view["label_key"])
	for s: Variant in view.get("stages", []):
		if s is Dictionary and int((s as Dictionary).get("stage", -1)) == stage:
			return str((s as Dictionary).get("label_key", ""))
	return ""


## Nazwa Kajdan: `name_key` ze stanu (ShackleDef), rezerwa `SHACKLE_<ID>_NAME`, potem id wielkimi literami.
static func shackle_name(s: Dictionary) -> String:
	var id := str(s.get("id", ""))
	return CardBits.tr_or(str(s.get("name_key", "SHACKLE_%s_NAME" % id.to_upper())), id.replace("_", " ").to_upper())


## Efekt liczbami: `desc_key` + `desc_args` (liczby z danych/statów – UI ich nie liczy, F9).
static func shackle_desc(s: Dictionary) -> String:
	var id := str(s.get("id", ""))
	return CardBits.tr_or(str(s.get("desc_key", "SHACKLE_%s_DESC" % id.to_upper())), "", s.get("desc_args", {}))


## Ikona po id z ShackleDef.icon; rezerwa `icon_shackle_<id>` (data/assets.json).
static func icon_id(s: Dictionary) -> StringName:
	var ic := str(s.get("icon", ""))
	if ic != "":
		return StringName(ic)
	var id := str(s.get("id", ""))
	return StringName("icon_shackle_%s" % id)


## Podpowiedź karty: nazwa i efekt liczbami.
static func tooltip(s: Dictionary) -> String:
	var lines: Array[String] = [shackle_name(s)]
	var d := shackle_desc(s)
	if d != "":
		lines.append(d)
	return "\n".join(lines)


## Tło pola nakładki: v3 – przygaszenie `void` (DIM_A) zamiast ditheru 50% (dawniej theme_9p_checker ×3).
static func dither(rect: Rect2) -> ColorRect:
	var t := ColorRect.new()
	t.color = Color(Pal.VOID, DIM_A)
	t.position = rect.position
	t.size = rect.size
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	return t


## Widok Kajdan ze stanu (`run.years_state`); bez życia – pusty.
static func shackle_state() -> Dictionary:
	return Run.snapshot().get("years_state", {}) if Run.is_alive else {}


## Faza demona 1–3 (E5, D183): pole `run.demon_phase` ze stanu (mapowanie z etapu Niepokoju robi DemonSystem – UI
## nic nie liczy). Widok probe może podać `demon_phase`; bez życia – `fallback`.
static func demon_phase(view: Dictionary = {}, fallback := 3) -> int:
	if view.has("demon_phase"):
		return clampi(int(view["demon_phase"]), 1, 3)
	return J4Bits.demon_phase(Run.snapshot()) if Run.is_alive else fallback


## Grafika demona w fazie: `<base>_p<n>` (popiersie, cała postać, miniatura); brak wpisu – najbliższa niższa faza.
static func demon_art(base: String, phase: int) -> StringName:
	for p in range(clampi(phase, 1, 3), 0, -1):
		var id := StringName("%s_p%d" % [base, p])
		if UiAssets.has(id):
			return id
	return StringName(base + "_p3")


## Pisanie dymku (+1 znak co `TYPE_S`, F: juice): zwraca true, gdy jeszcze pisze. reduce_motion – od razu cały.
static func type_step(l: Label, t: float) -> bool:
	var total := l.get_total_character_count()
	if Settings.reduce_motion:
		l.visible_characters = -1
		return false
	var n := int(t / TYPE_S)
	l.visible_characters = -1 if n >= total else n
	return n < total
