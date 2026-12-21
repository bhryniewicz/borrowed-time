# Makieta A „CIAŁO Z BLIZNAMI” (21.12.2026, do decyzji autora): plecy pracownika na cały ekran, każde ulepszenie to
# blizna w stałym miejscu. Gałąź = część ciała: Maszyny – lewa ręka, Kreślarz – prawa, Klepsydra – kręgosłup,
# Ofiary – lewy bok, Pomocnicy – prawy bok, Hazard – lędźwie; zbiegi – szwy między częściami; Pakty – wypalone
# piętna na dłoniach i krzyżu; Jeszcze jedna szansa – piętno na głowie.
# Stany: kupiony – blizna; dostępny – przerywana kreska `bone` z ceną; za drogi – kreska `flesh-dark`, cena `alarm`;
# zablokowany – ledwo widoczna kreska bez ceny (cena w opisie po najechaniu). Zakup: smuga krwi i blizna malowana
# pędzlem (ScarTreeMockBrush).
class_name ScarTreeMockA
extends ScarTreeMockBase

const LAYOUT: Dictionary = {  # gałąź → [x, y, obrót °, (przesunięcie ceny x, y)] kolejnych ulepszeń (px)
	&"hourglass": [[960, 340, 4], [960, 478, -5], [960, 616, 6], [960, 754, -4]],
	&"machines": [[596, 344, 78], [470, 352, 98], [338, 322, 72], [226, 268, 60]],
	&"draftsman": [[1324, 344, -78], [1450, 352, -98], [1582, 322, -72], [1694, 268, -60]],
	&"victims": [[800, 412, 28], [806, 534, 14], [800, 656, 10], [704, 500, 76, -160, -16], [806, 778, -6]],
	&"helpers": [[1120, 412, -28], [1114, 534, -14], [1120, 656, -10], [1114, 778, 6]],
	&"gamble": [[786, 902, 12], [900, 886, -8], [1020, 886, 8], [1134, 902, -12]],
	&"junction": [[712, 330, 40], [868, 292, -30], [960, 226, 0], [1052, 292, 30], [1194, 480, -76], [960, 962, 0]],
	&"pact": [[104, 200, 0], [1816, 200, 0], [960, 1030, 0]],
	&"capstone": [[960, 108, 0]],
}
const ZONE_TAGS: Dictionary = {  # podpis części ciała (lewy górny róg)
	&"machines": Vector2(290, 440), &"draftsman": Vector2(1420, 440), &"hourglass": Vector2(1086, 160),
	&"victims": Vector2(452, 636), &"helpers": Vector2(1272, 636), &"gamble": Vector2(1232, 880),
}
const SCAR := Vector2(150, 56)
const BRAND := Vector2(96, 96)
const INFO_W := 460.0

var _art: Dictionary = {}  # id → TextureRect blizny
var _chalk: Dictionary = {}
var _tags: Dictionary = {}  # id → tabliczka ceny
var _zones: Dictionary = {}
var _info: Control


func build() -> void:
	art(&"scar_mock_body", Vector2(1920, 1080), Vector2.ZERO)
	ScreenBanner.attach(self, "UI_SCARMOCK_TITLE_A")
	for b: StringName in LAYOUT:
		var ids := branch_ids(b)
		for i in ids.size():
			_mark(ids[i], b, i, LAYOUT[b][i % (LAYOUT[b] as Array).size()])
	for b: StringName in ZONE_TAGS:
		var l := silk("", 24, Pal.FLESH, true)
		l.position = ZONE_TAGS[b]
		stage.add_child(l)
		_zones[b] = l


func _mark(id: String, b: StringName, i: int, at: Array) -> void:
	var brand := b == &"pact" or b == &"capstone"
	var box := BRAND if brand else SCAR
	var c := Vector2(float(at[0]), float(at[1]))
	var rot := deg_to_rad(float(at[2]))
	var kind := &"scar_mock_brand"
	if not brand:
		kind = StringName("scar_mock_scar_%d" % ((i + BRANCHES.find(b) + 1) % 4 + 1))
	var ch := art(&"scar_mock_brand" if brand else &"scar_mock_chalk", box, c - box * 0.5)
	var a := art(kind, box, c - box * 0.5)
	a.material = ScarTreeMockBrush.reveal(1.0)
	for r: TextureRect in [ch, a]:
		r.pivot_offset = box * 0.5
		r.rotation = rot
	if brand:
		ch.material = ScarTreeMockBrush.recolor(0.0, 1.6, Pal.BONE_SHADE)
	_chalk[id] = ch
	_art[id] = a
	var tag := CharBits.box(Pal.VOID, Pal.INK, 2, 0)
	tag.size = Vector2(84, 32)
	tag.position = c + Vector2(-42, 26 if not brand else 44)
	if absf(float(at[2])) > 50.0:
		tag.position.y = c.y + 62
	if at.size() > 4:
		tag.position = c + Vector2(float(at[3]), float(at[4]))
	stage.add_child(tag)
	_tags[id] = tag
	stage.add_child(hot(id, Rect2(c - box * 0.5, box), rot))


func sync() -> void:
	for id: String in _art:
		var st := state(id)
		var on := id == hover
		(_art[id] as Control).visible = st == &"carved"
		(_art[id] as Control).modulate = Color(1.35, 1.35, 1.35) if on else Color.WHITE
		var ch: Control = _chalk[id]
		ch.visible = st != &"carved"
		var a := 0.95 if st == &"open" else (0.5 if st == &"poor" else 0.2)
		ch.modulate = Color(Pal.BONE if st != &"poor" else Pal.FLESH, 1.0 if on else a)
		var tag: PanelContainer = _tags[id]
		tag.visible = st == &"open" or st == &"poor" or (on and st == &"locked")
		UiBits.clear(tag)
		tag.add_child(price_row(price(id), Pal.BONE if st == &"open" else (Pal.ALARM if st == &"poor" else Pal.FLESH)))
		tag.z_index = 2 if on else 1
	for b: StringName in _zones:
		var ids := branch_ids(b)
		(_zones[b] as Label).text = "%s %d/%d" % [tr(branch_key(b)), owned_in(ids), ids.size()]
	if _info == null:
		show_info("")


func show_info(id: String) -> void:
	if _info != null:
		_info.queue_free()
	_info = info_card(id, INFO_W, "UI_SCARMOCK_IDLE_A")
	add_child(_info)
	_info.reset_size()
	_info.position = Vector2(MARGIN, 940 - _info.size.y)
	(func() -> void:
		if is_instance_valid(_info):
			_info.position = Vector2(MARGIN, 940 - _info.size.y)).call_deferred()


func bought(id: String) -> void:
	var a: TextureRect = _art[id]
	var c := a.position + a.size * 0.5
	ScarTreeMockBrush.paint(self, a.material as ShaderMaterial, 0.1)
	ScarTreeMockBrush.swipe(stage, c, Vector2(330, 124), a.rotation, Pal.BLOOD)


func spot(id: String) -> Vector2:
	var a: TextureRect = _art[id]
	return a.position + a.size * 0.5
