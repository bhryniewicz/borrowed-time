# CharTitleFont – font nazwy postaci na sztandarze (próbki do wyboru autora, 22.12.2026; tylko ekran wyboru postaci).
# `style`: 0 – obecny pikselowy, 1 – Jacquard 24 (gotyk pikselowy, siatka 2 px), 2 – Pirata One, 3 – Grenze Gotisch
# (ten sam krój co napisy Próby). Wszystkie na licencji OFL (assets/fonts/OFL_*.txt), z polskimi znakami.
class_name CharTitleFont
extends RefCounted

## [plik, rozmiar, korekta pionowa px, grubość (0 – bez osi)]
const FONTS := {
	1: ["res://assets/fonts/Jacquard24-Regular.ttf", 86, 2, 0],
	2: ["res://assets/fonts/PirataOne-Regular.ttf", 58, 0, 0],
	3: ["res://assets/fonts/GrenzeGotisch-Variable.ttf", 58, -2, 800],
}

static var style := 0


static func apply(banner: ScreenBanner, variant := style) -> void:
	if not FONTS.has(variant):
		return
	var d: Array = FONTS[variant]
	var f: Font = load(str(d[0]))
	if int(d[3]) > 0:
		var fv := FontVariation.new()
		fv.base_font = f
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): int(d[3])}
		f = fv
	banner.set_title_font(f, int(d[1]), int(d[2]))
