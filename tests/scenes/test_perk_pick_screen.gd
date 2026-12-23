# Wybór perka: druki i przyciemnienie tylko w polu gry (prawy panel z automatem odkryty), teksty wszystkich perków
# mieszczą się na druku w obu językach.
extends GutTest

const SCENE := preload("res://scenes/screens/perk_pick/perk_pick.tscn")

var _locale := ""


func before_each() -> void:
	_locale = TranslationServer.get_locale()
	Settings.reduce_motion = true


func after_each() -> void:
	Settings.reduce_motion = false
	TranslationServer.set_locale(_locale)


func _offers(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append({"id": "sand_reserve", "icon_id": "", "name_key": "PERK_SAND_RESERVE_NAME", "desc": "x", "level": 0})
	return out


func test_forms_stay_in_field() -> void:
	var s := SCENE.instantiate() as PerkPickScreen
	var frame := Control.new()
	frame.size = Vector2(1920, 1080)
	add_child_autofree(frame)
	frame.add_child(s)
	var field := s.field_rect()
	assert_eq(field.end.x, 1920.0 - SidePanelJ4.frame_width(), "pole gry kończy się na panelu")
	for n: int in [1, 2, 3]:
		s.open(_offers(n))
		assert_eq(s.forms().size(), n)
		for f in s.forms():
			assert_true(field.encloses(Rect2(f.position, PerkPickForm.SIZE)), "%d: druk w polu gry" % n)
	assert_eq(s._dim.size, field.size, "przyciemnione tylko pole gry")


func test_texts_fit() -> void:
	for loc: String in ["pl", "en"]:
		TranslationServer.set_locale(loc)
		for def: Resource in DB.all(&"perks"):
			var it := PerkStrip.perk_item(def)
			var t := str(it.get("desc", tr(str(it.get("desc_key", "")))))
			assert_true(PerkPickForm._wrapped_h(DocFont.REGULAR, t, PerkPickForm.DESC_MIN_PX) <= PerkPickForm.DESC.size.y,
				"%s %s: opis" % [loc, def.get(&"id")])
			var title := tr(str(it.get("name_key", ""))).to_upper()
			assert_true(PerkPickForm._text_w(title, PerkPickForm.TITLE_MIN_PX, false) <= PerkPickForm.TITLE.size.x,
				"%s %s: nazwa" % [loc, def.get(&"id")])
		var px := PerkPickForm.KIND_PX
		var w := PerkPickForm._text_w(tr("UI_PERK_PICK_UPGRADE").to_upper(), px) + PerkPickForm._arrow_w(px) \
			+ PerkPickForm._text_w(tr("UI_PERK_PICK_LEVEL_FMT").format({"n": 2}).to_upper() + "3", px)
		assert_true(w + 10.0 <= PerkPickForm.KIND.size.x - PerkPickForm.KIND_PAD * 2.0, "%s: odcisk ulepszenia" % loc)
