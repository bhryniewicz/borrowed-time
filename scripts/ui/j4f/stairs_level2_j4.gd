# Schody na poziom 2 – ZAMKNIĘTA dekoracja pola Piwnicy v3 J4 (pakiet J4-F; wzór `assets/UI/stairs-level2.png`):
# krata z kłódką (`j4f_stairs_level2_locked` 200×150) i tabliczka `LEVEL 2 · YEAR 20` z ikoną kłódki (Silkscreen 16
# `flesh-dark` – przygaszona, tło `void`, krawędź `panel` 2 w obrysie `ink` 3, cień 6). Poziom 2 to przyszła
# mechanika (decyzja autora 09.11) – bez logiki i bez akcji; tylko podpowiedź `LEVEL 2 · COMING LATER`.
# Na ekranie: krata (132, 606), tabliczka (128, 768).
class_name J4StairsLevel2
extends Control

const ART_AT := Vector2(132, 606)
const ART := Vector2(200, 150)
const PLATE_AT := Vector2(128, 768)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := UiAssets.boxed(&"j4f_stairs_level2_locked", ART)
	art.position = ART_AT
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.tooltip_text = tr("UI_J4_LEVEL2_TIP")
	add_child(art)
	var plate := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID, 6, Vector4(10, 3, 10, 3))
	var row := UiBits.hbox(10)
	row.add_child(J4Bits.label(tr("UI_J4_LEVEL2"), &"LabelLabel", Pal.FLESH_DARK))
	row.add_child(UiAssets.boxed(&"icon_lock_closed", Vector2(14, 16)))
	row.add_child(J4Bits.label(tr("UI_J4_LEVEL2_YEAR"), &"LabelLabel", Pal.FLESH_DARK))
	plate.add_child(row)
	plate.position = PLATE_AT
	plate.mouse_filter = Control.MOUSE_FILTER_PASS
	plate.tooltip_text = tr("UI_J4_LEVEL2_TIP")
	add_child(plate)
