# Zaklęcia automatu bojowego na KAMIENNYCH TABLICZKACH (29.12.2026, autor: „na całą szerokość, większe, na kamieniach;
# gotowe świecą na zielono”). Wariant panelu z wpisem `battle_<wariant>_spell_stone` dostaje je zamiast wnęk ołtarza.
# Do czterech zaklęć jeden rząd, więcej – dwa; rząd zawsze sięga od brzegu do brzegu panelu.
# Na kamieniu ikona i pasek ładowania. Świeci (jeden kolor, `grace`): zaklęcie rzucone albo trwające, a przy ręcznym
# wyzwalaniu – pełna komora czekająca na klik (puls; najechana pełnym światłem; zablokowana – szary brzeg).
# Stan i klikanie jak dotąd: BattleSkin i battle_skill_slots.gd. Grafika: art/v3/gen_battle_spell_stones.py.
# „Ogranicz ruch”: światło stoi.
extends Control

const STONE := "spell_stone"
const GLOW := "spell_glow"
const AREA := Rect2(6, 5, 507, 257)  # układ ołtarza
const GAP := 5.0
const ONE_ROW := 4
const ICON := 84.0  # rozmiar pliku symbolu
const ICON_UP := 12.0  # środek ikony nad środkiem kamienia
const BAR_H := 10.0
const BAR_IN := 20.0  # pasek od boków kamienia
const BAR_UP := 27.0  # góra paska od dołu kamienia
const TAG_AT := Vector2(-24, 23)  # „+N”, „×2” od prawego górnego rogu (linia pisma)
const IDLE_ICON := 0.45  # przygaszenie ikony, gdy komora się ładuje
const FLASH_A := 0.45
const BLOCKED_A := 0.7

var skin: BattleSkin
var slots: Control  # battle_skill_slots – kto jest klikalny i pod kursorem

var _box := {}  # część → StyleBoxTexture
var _pad := {}  # część → cień / poświata poza kamieniem (px)
var _top: Control


static func wanted() -> bool:
	return UiAssets.has(BattleSkin._id(STONE))


static func attach(to: BattleSkin) -> Control:
	var s: Control = (load("res://scripts/ui/battle_spell_stones.gd") as GDScript).new()
	s.skin = to
	for part: String in [STONE, GLOW]:
		s._load(part)
	to._slab.add_child(s)
	return s


func _init() -> void:
	name = "SpellStones"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	size = ReelGrid.LAYER_SIZE
	_top = Control.new()  # napisy pikselowe
	_top.name = "Gain"
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_top.size = size
	_top.draw.connect(_draw_top)
	add_child(_top)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()
		_top.queue_redraw()


## Kamień `i` z `n`: przy dwóch rzędach górny ma o jeden więcej, gdy liczba nieparzysta.
static func box(i: int, n: int) -> Rect2:
	var rows := 1 if n <= ONE_ROW else 2
	var top := ceili(float(n) / rows)
	var row := 0 if i < top else 1
	var cols := maxi(1, top if row == 0 else n - top)
	var k := i if row == 0 else i - top
	var h := (AREA.size.y - GAP) * 0.5  # jeden rząd nie rośnie na całą ścianę
	var y := AREA.position.y + (row * (h + GAP) if rows == 2 else (AREA.size.y - h) * 0.5)
	var w := (AREA.size.x - GAP * (cols - 1)) / cols
	var x0 := roundf(AREA.position.x + k * (w + GAP))
	var x1 := roundf(AREA.position.x + k * (w + GAP) + w)
	return Rect2(x0, roundf(y), x1 - x0, h)


static func icon_center(b: Rect2) -> Vector2:
	return (b.get_center() - Vector2(0, ICON_UP)).round()


static func bar(b: Rect2) -> Rect2:
	return Rect2(b.position.x + BAR_IN, b.end.y - BAR_UP, b.size.x - BAR_IN * 2.0, BAR_H)


## Siła zielonego światła kamienia 0…1 (0 – ładuje się).
func light(id: String) -> float:
	if skin.niche_lit(id):
		return 1.0
	return float(slots.call(&"shine", id)) if slots != null else 0.0


func _draw() -> void:
	var n := skin._spells.size()
	for i in n:
		draw_style_box(_box[STONE], _outer(STONE, box(i, n)))
	for i in n:  # światło nad wszystkimi kamieniami – poświata wchodzi na sąsiadów
		var id: String = skin._spells[i]["id"]
		var a := light(id)
		if a > 0.0:
			_glow(box(i, n), Color(Pal.GRACE, a))
		elif skin.is_charged(id):
			_glow(box(i, n), Color(Pal.ASH_LIGHT, BLOCKED_A))
	for i in n:
		_draw_face(skin._spells[i], box(i, n))


func _draw_face(s: Dictionary, b: Rect2) -> void:
	var id: String = s["id"]
	var ready := skin.niche_lit(id) or skin.is_charged(id)
	var tint := Color.WHITE if ready else Color.WHITE.lerp(Pal.PANEL, IDLE_ICON)
	if not s["on"]:
		tint = Pal.ASH_LIGHT
	draw_texture_rect(UiAssets.texture(StringName(BattleSkin.SYM % s["sym"])),
		Rect2((icon_center(b) - Vector2.ONE * ICON * 0.5).round(), Vector2.ONE * ICON), false, tint)
	var r := bar(b)
	draw_rect(r.grow(2.0), Pal.VOID_DEEP)
	draw_rect(Rect2(r.position.x - 2.0, r.end.y + 2.0, r.size.x + 4.0, 1.0), Pal.ASH_LIGHT)
	draw_rect(r, Pal.IRON_SHADOW)
	var w := r.size.x if skin.is_charged(id) else snappedf(r.size.x * skin.fill_of(id), 2.0)
	if skin.flashing(id):
		draw_rect(r, Pal.BONE)
	elif w > 0.0:
		draw_rect(Rect2(r.position, Vector2(w, r.size.y)), Pal.GRACE_DARK)
		draw_rect(Rect2(r.position, Vector2(w, 3.0)), Pal.GRACE)
	if skin.flashing(id):
		_glow(b, Color(Pal.BONE, FLASH_A))


func _draw_top() -> void:
	var n := skin._spells.size()
	for i in n:
		var id: String = skin._spells[i]["id"]
		var b := box(i, n)
		var at := Vector2(b.end.x, b.position.y) + TAG_AT
		var got := skin.gain_shown(id)
		if got > 0:
			skin._say(_top, "+%d" % got, at)
		elif skin._mult.has(id):
			skin._say(_top, PhaseSpellRow.mult_text(skin._mult[id]), at)


func _glow(b: Rect2, tint: Color) -> void:
	var s: StyleBoxTexture = _box[GLOW]
	s.modulate_color = tint
	draw_style_box(s, _outer(GLOW, b))


func _outer(part: String, b: Rect2) -> Rect2:
	return b.grow(_pad[part])


func _load(part: String) -> void:
	var id := BattleSkin._id(part)
	var s := StyleBoxTexture.new()
	s.texture = UiAssets.texture(id)
	s.set_texture_margin_all(float(UiAssets.entry(id)["margin"]))
	_box[part] = s
	_pad[part] = float(UiAssets.entry(id)["pad"])
