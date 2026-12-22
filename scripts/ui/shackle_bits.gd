# Klocki UI Kajdan (wybór po ustalonych falach): teksty Kajdan z kluczy, ikona po id, etykieta i oko Niepokoju.
# Nic nie liczy – formatuje to, co podał stan (widok `run.years_state`).
class_name ShackleBits
extends RefCounted

## etykieta Niepokoju → klucz (SLOWNIK `demon_unrest`). D244: 6 etapów Kręgu I (0–6: calm … furious); przy innej
## liczbie etapów etykietę wybiera YearsSystem (`label_key` w `run.years_state` i `stages[]`) – UI jej nie liczy.
## Indeks klucza = numer ikony `icon_unrest_<n>` (0 calm … 6 furious).
const UNREST_KEYS: Array[String] = ["UI_UNREST_CALM", "UI_UNREST_WATCHFUL", "UI_UNREST_UNEASY", "UI_UNREST_TENSE",
	"UI_UNREST_ANGRY", "UI_UNREST_WRATHFUL", "UI_UNREST_FURIOUS"]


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


## Widok Kajdan ze stanu (`run.years_state`); bez życia – pusty.
static func shackle_state() -> Dictionary:
	return Run.snapshot().get("years_state", {}) if Run.is_alive else {}
