# Sonda PROPOZYCJI „wielki bęben” (BonusDrum, 23.12.2026): prawdziwa Piwnica z prawym panelem, na niej bęben, który
# otwiera się, kręci, staje na wskazanej nagrodzie i wypłaca ją do licznika. Nagrody, liczby i napisy są przykładowe
# (tylko tutaj – to nie balans i nie ma ich w locale/); nic nie jest wpięte w automat.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/bonus_drum_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- \
#   --prize=blood|parts|souls|survivor|bigblood|sand|crystal|schematic [--variant=A|B] [--locale=pl|en]
#   [--motion=reduced]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const WAIT_S := 1.6
const TAIL_S := 0.7
## [id, ikona, napis pola, rozmiar napisu, rzadkie, żetony, kolor śladu]
const FIELDS := [["blood", &"reel_sym_blood", "+240", 32, false, true],
	["parts", &"side_cur_v6_slots", "+8", 32, false, true],
	["souls", &"reel_sym_soul", "+160", 32, false, true], ["survivor", &"reel_sym_survivor", "SURVIVOR", 16, true, false],
	["bigblood", &"reel_sym_big_blood", "+500", 32, false, true], ["sand", &"reel_sym_big_sand", "+1:30", 32, false, true],
	["crystal", &"icon_crystal_garnet", "+1", 32, false, false],
	["schematic", &"reel_sym_schematic", "SCHEMATIC", 16, true, false]]
const WORDS := {"blood": ["+240 BLOOD", "+240 KRWI"], "parts": ["+8 PARTS", "+8 CZĘŚCI"],
	"souls": ["+160 SOULS", "+160 DUSZ"], "survivor": ["SURVIVOR!", "OCALONY!"], "bigblood": ["+500 BLOOD", "+500 KRWI"],
	"sand": ["+1:30 SAND", "+1:30 PIASKU"], "crystal": ["CRYSTAL!", "KRYSZTAŁ!"], "schematic": ["SCHEMATIC!", "SCHEMAT!"]}
const FIELD_PL := {"SURVIVOR": "OCALONY", "SCHEMATIC": "SCHEMAT"}
const SUB := {"survivor": ["CHOOSE HIS FATE", "WYBIERZ JEGO LOS"], "schematic": ["IRON MAIDEN", "ŻELAZNA DZIEWICA"]}
const GAIN := {"blood": 240, "souls": 160, "bigblood": 500}

var _prize := "blood"
var _variant := BonusDrum.Variant.PANEL
var _drum: BonusDrum
var _row: ResourceRowJ4
var _left := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--prize="):
			_prize = v
		elif a.begins_with("--variant="):
			_variant = BonusDrum.Variant.SHRINE if v == "B" else BonusDrum.Variant.PANEL
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
	Settings.persist = false
	Save.enabled = false
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	GameAPI.start_life({"seed": 1})
	await get_tree().create_timer(WAIT_S).timeout
	var panel := get_tree().root.find_children("*", "SidePanelJ4", true, false)[0] as SidePanelJ4
	_row = panel.find_child("Resources", false, false) as ResourceRowJ4
	var x := panel.get_global_rect().position.x
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	var sfx := ReelSfx.new()
	add_child(sfx)
	_drum = BonusDrum.new()
	_drum.sfx = sfx
	_drum.panel_x = x
	layer.add_child(_drum)
	await RenderingServer.frame_post_draw
	_drum.setup(_variant, _prizes(x))
	_fixture_gain()
	_drum.paid.connect(_on_paid)
	_drum.open()
	print("MARK open %d" % Engine.get_frames_drawn())
	while _drum.state != BonusDrum.St.OFF:
		await get_tree().process_frame
	print("MARK spin %d" % Engine.get_frames_drawn())
	_drum.locked.connect(func(p: Dictionary) -> void: print("MARK locked %d %s" % [Engine.get_frames_drawn(), p["id"]]))
	_drum.spin_to(_index())
	await _drum.closed
	print("MARK closed %d" % Engine.get_frames_drawn())
	await get_tree().create_timer(TAIL_S).timeout
	get_tree().quit()


func _index() -> int:
	for i in FIELDS.size():
		if FIELDS[i][0] == _prize:
			return i
	return 0


## Nagroda dopisana do stanu z góry i przytrzymana w liczniku – licznik rośnie, gdy dolatują żetony.
func _fixture_gain() -> void:
	_left = int(GAIN.get(_prize, 0))
	if _left <= 0:
		return
	var souls := _prize == "souls"
	_row.hold(&"souls" if souls else &"blood", _left)
	if souls:
		Run.souls += _left
	else:
		Run.blood += _left


func _on_paid(_p: Dictionary, share: float) -> void:
	var n := ceili(float(GAIN.get(_prize, 0)) * share)
	n = mini(n, _left)
	_left -= n
	if n > 0:
		_row.release(&"souls" if _prize == "souls" else &"blood", n)


func _prizes(x: float) -> Array:
	var pl := TranslationServer.get_locale().begins_with("pl")
	var o := Vector2(x, 0)
	var tab: Array = (SidePanelSlots.meta("_tab_icon_c", {}) as Dictionary).get("tab_machines", [158, 948])
	var alembic: Array = (SidePanelSlots.meta("_tab_icon_c", {}) as Dictionary).get("tab_soon", [362, 948])
	var slots := SidePanelSlots.rect("cur_slots").get_center() + Vector2(0, -44)
	var to := {"blood": _row.blood_anchor(), "bigblood": _row.blood_anchor(), "souls": _row.souls_anchor(),
		"parts": o + slots, "sand": o + SidePanelSlots.rect("timer").get_center(), "survivor": Vector2(690, 560),
		"schematic": o + Vector2(tab[0], tab[1]), "crystal": o + Vector2(alembic[0], alembic[1])}
	if _variant == BonusDrum.Variant.SHRINE:
		to["survivor"] = Vector2(300, 600)
	var col := {"blood": Pal.BLOOD, "bigblood": Pal.BLOOD, "souls": Pal.GRACE, "survivor": Pal.GRACE}
	var out: Array = []
	for f: Array in FIELDS:
		var id: String = f[0]
		var word: String = WORDS[id][1 if pl else 0]
		var big := 32 if _variant == BonusDrum.Variant.SHRINE else 24
		var title: Array = [[word, big, Pal.BONE]]
		if SUB.has(id):
			title.append([SUB[id][1 if pl else 0], big - 8, Pal.FLESH])
		out.append({"id": id, "icon": f[1], "text": FIELD_PL.get(f[2], f[2]) if pl else f[2], "font": f[3], "rare": f[4],
			"tokens": f[5], "color": col.get(id, Pal.BONE_SHADE), "target": to[id], "stay": id == "survivor",
			"size": 3.0 if id == "survivor" else 1.0, "title": title,
			"sound": "reel_bonus_win_schematic" if id == "schematic" else "reel_win_survivor"})
	return out
