# DecreeForm – jeden druk ROZPORZĄDZENIA (dawna karta Kajdan; autor 23.12.2026: „nie kajdany, tylko rozporządzenia, że
# przesadzamy z naszą pracą”). Układ, pismo i ruch druku losu Ocalonego (SurvivorForm), własne arkusze `decree_sheet_N`
# i oznaczenie ROZPORZĄDZENIE 13-n; bez wiersza z liczbami (są w opisie), w stopce PRZYJĘTO DO WIADOMOŚCI.
# Zdjęcie = wycinek ikony z danych (ShackleDef.icon, bez jej czerwonej ramki).
# Opcja: {key, no, name, desc, icon, enabled, why, why_text}.
class_name DecreeForm
extends SurvivorForm

const DECREE_SHEETS: Array[StringName] = [&"decree_sheet_1", &"decree_sheet_2", &"decree_sheet_3", &"decree_sheet_4"]
## Okno zdjęcia w ikonie (ułamek boku): bez ramki kafla, na wysokość obiektu.
const ICON_CUT := Rect2(0.07, 0.14, 0.86, 0.715)


func _sheets() -> Array[StringName]:
	return DECREE_SHEETS


func _doc_text(no: int) -> String:
	return tr("UI_DECREE_NO_FMT").format({"n": no})


func _ack_text() -> String:
	return tr("UI_DECREE_ACK")


func _photo_texture() -> Texture2D:
	var cut := AtlasTexture.new()
	cut.atlas = UiAssets.texture(StringName(str(opt.get("icon", ""))), Vector2i(96, 96))
	cut.region = Rect2(ICON_CUT.position * cut.atlas.get_size(), ICON_CUT.size * cut.atlas.get_size())
	return cut
