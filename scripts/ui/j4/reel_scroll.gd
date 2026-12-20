# ReelScroll – jeden papirus wyboru Ocalonego (ReelSurvivorChoice): rola (Kat / Spowiednik / Alembik).
# Taśmy animatora: assets/anim/reels_scrolls/reels_scrolls.tres, wpisy `reel_scroll_<nazwa>` (kontrakt
# art/anim_v3/reels_bonus_src/papirusy/README.md): płótno 148×256 lp, ×2 NEAREST (`display_scale`), zaczep (74, 0) –
# środek górnej krawędzi. Jeden zestaw dla wszystkich ról – ilustrację (id z `illustration_ids`, filtr z manifestu),
# tytuł i opis (`tr()`) wstawia kod w prostokąty `rects` przesunięte o `content_offset[klatka]` i przycięte do pasa
# `content_clip[klatka]` (null – treść ukryta). Kolory liter z `text_colors` (tokeny palety).
# Stany: `scroll_in` → `scroll_loop` (każdy papirus od innej klatki) ↔ `scroll_hover_in` / `scroll_hover` /
# `scroll_hover_out`; wybór – `scroll_pick` pod treścią + `scroll_pick_over` nad nią (sygnał `hit` w klatce hit);
# odrzucenie – `scroll_reject`. Niedostępna opcja przygaszona, z tabliczką powodu (`WHY_*`), bez najechania.
# „Ogranicz ruch”: `scroll_loop` kl. 0 zatrzymana, najechanie = tylko przesunięcie z `scroll_hover` kl. 0.
# Równe papirusy (uwaga autora 17.12.2026): ilustracja „contain” w stały prostokąt, ta sama wielkość optyczna
# (ART_SPAN), wyrównanie do dołu i środka; opis wyrównany do góry. Za długi opis → `extra_lp` wierszy płótna:
# wiersze od STRETCH_Y w dół (wałek, pieczęć) zjeżdżają o szczelinę, którą wypełnia powtarzany pas pergaminu
# [STRETCH_Y − STRETCH_BAND, STRETCH_Y) bieżącej klatki. Szczelina = `extra_lp` przy rozwiniętym pergaminie i maleje
# z jego długością w klatce (`roll_len` wpisu): przy rozwijaniu, zwijaniu i spalaniu wałek/linia ognia przechodzi
# przez nią płynnie (bez powtórzonych wałków i linii ognia w pasie). Warstwa nad treścią (`scroll_pick_over`) dzieli
# się w wierszu `split_y` klatki, a szczelinę zostawia pustą. Rodzic wyrównuje `extra_lp` wszystkich papirusów do
# największego `desc_extra_lp()`, więc papirusy zostają równe.
# Treść stoi w miejscu (uwaga autora 18.12.2026): najechanie bez uniesienia (taśmy), bez drgnięcia przy lądowaniu.
# Brak taśm – płaski prostokąt `bone-shade` z obrysem `ink` (zabezpieczenie; gra się nie wywraca).
class_name ReelScroll
extends Control

signal chosen(id: String)
## Klatka uderzenia animacji jednorazowej (`hit_frame` wpisu) – np. wbicie pieczęci przy wyborze.
signal hit(anim: StringName)
## Animacja jednorazowa doszła do końca.
signal finished(anim: StringName)

const LP := 2.0
const CANVAS := Vector2(148, 256)
const OFF_DIM := 0.55  # przyciemnienie niedostępnej (maska Color.WHITE, nie kolor palety)
const TITLE_SIZE := 16
const DESC_SIZE := 16
const LOOP := &"scroll_loop"
## wiersz płótna (lp), od którego taśma i treść zjeżdżają przy wydłużeniu; pas nad nim powtarzany w szczelinie
## (zapas – wartości z wpisu: `stretch_y`, `stretch_band`, `full_len`, `par_y0`)
const STRETCH_Y := 180
const STRETCH_BAND := 16
const FULL_LEN := 220
const PAR_Y0 := 12
## wielkość optyczna ilustracji: pierwiastek z pola (px) – Kat, Spowiednik i Alembik wyglądają na równe
const ART_SPAN := 168.0
const DESC_LINE_SPACING := -4
const SF_ID := &"reel_scroll_loop"
const ROLE_TEXT := {
	"executioner": ["UI_REEL_SURVIVOR_EXECUTIONER", "UI_REEL_SURVIVOR_EXECUTIONER_DESC"],
	"confessor": ["UI_REEL_SURVIVOR_CONFESSOR", "UI_REEL_SURVIVOR_CONFESSOR_DESC"],
	"alembic": ["UI_REEL_SURVIVOR_ALEMBIC", "UI_REEL_SURVIVOR_ALEMBIC_DESC"],
}
## tokeny dopuszczone jako litery na pergaminie (`text_colors` wpisu)
const TEXT_TOKENS := {"void": Pal.VOID, "ink": Pal.INK, "void-deep": Pal.VOID_DEEP, "scab-deep": Pal.SCAB_DEEP,
	"scab-dark": Pal.SCAB_DARK, "scab": Pal.SCAB, "iron-shadow": Pal.IRON_SHADOW}
## zapas, gdy wpis nie podaje `illustration_ids`
const ART_FALLBACK := {"executioner": &"helper_executioner_hd", "confessor": &"helper_confessor_hd",
	"alembic": &"alembic_idle"}

static var _sf: SpriteFrames
static var _sf_tried := false

var role := ""
var available := true
var why := ""
var interactive := false
## wydłużenie papirusu w wierszach płótna (lp) – `set_extra_lp`
var extra_lp := 0
## szczelina wydłużenia (lp) w bieżącej klatce bazowej – 0 … extra_lp wg `roll_len`
var _gap := 0

var _anim: StringName = &""
var _at := 0.0  # s od startu animacji
var _hit_sent := false
var _done_sent := false
var _phase0 := 0.0  # przesunięcie fazy pętli
var _hovering := false
var _hover_on := false
var _over_anim: StringName = &""
var _body: Control
var _clip: Control
var _content: Control
var _over: Control
var _art: TextureRect
var _title: Label
var _desc: Label
var _why: Label
var _desc_h0 := 0.0


func _init() -> void:
	size = CANVAS * LP
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func setup(id: String, ok: bool, why_id: String, loop_phase: float) -> void:
	role = id
	available = ok
	why = why_id
	_phase0 = loop_phase
	name = "Scroll_" + id


static func frames() -> SpriteFrames:
	if not _sf_tried:
		_sf_tried = true
		_sf = UiAssets.sprite_frames(SF_ID)
	return _sf


func _ready() -> void:
	var e := UiAssets.entry(SF_ID)
	var rects: Dictionary = e.get("rects", {})
	var cols: Dictionary = e.get("text_colors", {})
	_body = _layer("Body", _draw_body)
	_clip = Control.new()
	_clip.name = "Clip"
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.clip_contents = true
	add_child(_clip)
	_content = Control.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.size = size
	_clip.add_child(_content)
	var ids: Dictionary = e.get("illustration_ids", {})
	var art_id := StringName(str(ids.get(role, ART_FALLBACK.get(role, ""))))
	_art = TextureRect.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT  # contain, wyrównanie do dołu i środka – _fit_art
	_place(_art, rects.get("illustration", [26, 26, 96, 104]))
	if art_id != &"" and UiAssets.has(art_id):
		_art.texture = UiAssets.texture(art_id)
		UiAssets.apply_filter(_art, art_id)
		if UiAssets.texture_filter(art_id) == CanvasItem.TEXTURE_FILTER_PARENT_NODE:
			_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # skala dowolna – wygładzona
	else:
		_art.texture = UiAssets.missing(art_id, Vector2i(int(_art.size.x), int(_art.size.y)))
	_fit_art()
	_content.add_child(_art)
	var txt: Array = ROLE_TEXT.get(role, ["", ""])
	_title = UiBits.label(tr(str(txt[0])), &"LabelLabel", _token(str(cols.get("title", "void")), Pal.VOID))
	_title.uppercase = true
	_title.add_theme_font_size_override(&"font_size", TITLE_SIZE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_title, rects.get("title", [22, 136, 104, 14]))
	_content.add_child(_title)
	_desc = UiBits.label(tr(str(txt[1])), &"LabelBody", _token(str(cols.get("desc", "scab-deep")), Pal.SCAB_DEEP))
	_desc.add_theme_font_size_override(&"font_size", DESC_SIZE)
	_desc.add_theme_constant_override(&"line_spacing", DESC_LINE_SPACING)
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(_desc, rects.get("desc", [22, 156, 104, 40]))
	_desc_h0 = _desc.size.y
	_content.add_child(_desc)
	var ir: Array = rects.get("illustration", [26, 26, 96, 104])
	_why = UiBits.label(_why_text(), &"LabelLabel", Pal.BONE_SHADE)
	_why.uppercase = true
	_why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_why.position = Vector2(float(ir[0]) * LP, (float(ir[1]) + float(ir[3])) * LP - 36.0)
	_why.size = Vector2(float(ir[2]) * LP, 28)
	_why.visible = not available
	_why.draw.connect(_draw_why_plate)
	_content.add_child(_why)
	_over = _layer("Over", _draw_over)
	if not available:
		mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
		tooltip_text = _why_text()
		_body.modulate = Color.WHITE.darkened(OFF_DIM)
		_clip.modulate = Color.WHITE.darkened(OFF_DIM)
	mouse_entered.connect(func() -> void: _hovering = true)
	mouse_exited.connect(func() -> void: _hovering = false)
	play(LOOP)


func _layer(n: String, f: Callable) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = size
	c.draw.connect(f)
	add_child(c)
	return c


## Wiersze płótna (lp), o które trzeba wydłużyć papirus, żeby opis zmieścił się w całości (0 – mieści się).
func desc_extra_lp() -> int:
	if _desc == null or _desc.text == "":
		return 0
	var font := _desc.get_theme_font(&"font")
	if font == null:
		return 0
	var fs := _desc.get_theme_font_size(&"font_size")
	var w := _desc.size.x
	var paras := _desc.text.split("\n")
	var lines := 0
	for para in paras:
		var buf := TextParagraph.new()
		buf.width = w
		buf.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		buf.add_string(para, font, fs)
		lines += maxi(1, buf.get_line_count())
	var need := float(lines) * font.get_height(fs) + float(maxi(0, lines - 1) * DESC_LINE_SPACING) + 2.0
	return maxi(0, ceili((need - _desc_h0) / LP))


## Wydłuża papirus o `lp` wierszy płótna (rozciągnięty pas pergaminu pod opisem; wałek i pieczęć niżej).
func set_extra_lp(lp: int) -> void:
	extra_lp = maxi(0, lp)
	size = Vector2(CANVAS.x, CANVAS.y + float(extra_lp)) * LP
	for c: Control in [_body, _over, _content]:
		if c != null:
			c.size = size
	if _desc != null:
		_desc.size.y = _desc_h0 + float(extra_lp) * LP
	_apply()


## Wiersz płótna (lp) → wiersz papirusu po wydłużeniu (szczelina bieżącej klatki).
func _map_y(y: float) -> float:
	return y if y < float(STRETCH_Y) else y + float(_gap)


## Szczelina (lp) klatki `f` taśmy `anim`: pełne `extra_lp`, gdy pergamin sięga dolnego wałka, 0 – gdy kończy się nad
## STRETCH_Y; pomiędzy liniowo (całe lp, monotonicznie z długością).
func _gap_at(anim: StringName, f: int) -> int:
	if extra_lp <= 0:
		return 0
	var e := _entry(anim)
	var lens: Array = e.get("roll_len", [])
	if f < 0 or f >= lens.size():
		return extra_lp
	var sy := float(e.get("stretch_y", STRETCH_Y))
	var bottom := float(e.get("par_y0", PAR_Y0)) + float(lens[f])
	var full := float(e.get("par_y0", PAR_Y0)) + float(e.get("full_len", FULL_LEN))
	var k := clampf((bottom - sy) / maxf(1.0, full - sy), 0.0, 1.0)
	return int(roundf(float(extra_lp) * k))


static func _place(c: Control, r: Array) -> void:
	c.position = Vector2(float(r[0]), float(r[1])) * LP
	c.size = Vector2(float(r[2]), float(r[3])) * LP


static func _token(n: String, fallback: Color) -> Color:
	return TEXT_TOKENS.get(n, fallback)


## Ilustracja „contain” wyrównana do dołu i środka prostokąta.
func _fit_art() -> void:
	var tex := _art.texture
	if tex == null:
		return
	var box := _art.size
	var ts := Vector2(tex.get_size())
	var k := minf(minf(box.x / ts.x, box.y / ts.y), ART_SPAN / sqrt(ts.x * ts.y))
	var sz := (ts * k).round()
	_art.position += Vector2(roundf((box.x - sz.x) * 0.5), box.y - sz.y)
	_art.size = sz


func _why_text() -> String:
	if why == "":
		return ""
	var key := "WHY_%s" % why.to_upper()
	var t := tr(key)
	return t if t != key else tr("WHY_LOCKED")


func _gui_input(ev: InputEvent) -> void:
	var mb := ev as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		press()


## Klik / klawisz: dostępna i aktywna → `chosen`; niedostępna – dźwięk odmowy.
func press() -> void:
	if not interactive:
		return
	if not available:
		AudioHub.play("ui_lock")
		return
	chosen.emit(role)


# --- animacje ---

## Start animacji `anim` (nazwa w SpriteFrames, np. &"scroll_in"); `over` – równoległa warstwa nad treścią.
func play(anim: StringName, over: StringName = &"") -> void:
	_anim = anim
	_over_anim = over
	_at = _phase0 * _length(anim) if anim == LOOP else 0.0
	_hit_sent = false
	_done_sent = false
	_apply()


func anim() -> StringName:
	return _anim


func _entry(anim: StringName) -> Dictionary:
	return UiAssets.entry(StringName("reel_" + String(anim)))


func _length(anim: StringName) -> float:
	var sf := frames()
	if sf == null or not sf.has_animation(anim):
		return 0.5
	var fps := maxf(1.0, sf.get_animation_speed(anim))
	var acc := 0.0
	for i in sf.get_frame_count(anim):
		acc += sf.get_frame_duration(anim, i) / fps
	return acc


func _frame(anim: StringName, t: float) -> int:
	var sf := frames()
	if sf == null or not sf.has_animation(anim):
		return 0
	if Settings.reduce_motion and anim != &"scroll_reject" and anim != &"scroll_pick":
		return 0
	var n := sf.get_frame_count(anim)
	var fps := maxf(1.0, sf.get_animation_speed(anim))
	if sf.get_animation_loop(anim):
		t = fposmod(t, maxf(0.001, _length(anim)))
	var acc := 0.0
	for i in n:
		acc += sf.get_frame_duration(anim, i) / fps
		if t < acc:
			return i
	return n - 1


func _process(delta: float) -> void:
	if not Settings.reduce_motion:
		_at += delta
	var sf := frames()
	var one_shot := sf != null and sf.has_animation(_anim) and not sf.get_animation_loop(_anim)
	if one_shot and not _hit_sent:
		var hf: Variant = _entry(_anim).get("hit_frame", null)
		if hf != null and _frame(_anim, _at) >= int(hf):
			_hit_sent = true
			hit.emit(_anim)
	if one_shot and not _done_sent and _at >= _length(_anim):
		_done_sent = true
		if not _hit_sent:
			_hit_sent = true
			hit.emit(_anim)
		var a := _anim
		finished.emit(a)
		if _anim == a:  # rodzic nie podmienił animacji – przejście `next`
			match a:
				&"scroll_in", &"scroll_hover_out":
					play(LOOP)
				&"scroll_hover_in":
					play(&"scroll_hover")
	# najechanie (tylko w spoczynku)
	var want := _hovering and interactive and available
	if want != _hover_on and (_anim == LOOP or _anim == &"scroll_hover" or _anim == &"scroll_hover_in"
			or _anim == &"scroll_hover_out"):
		_hover_on = want
		if want:
			AudioHub.play("ui_hover")
		play(&"scroll_hover_in" if want else &"scroll_hover_out")
		if Settings.reduce_motion:
			_anim = &"scroll_hover" if want else LOOP
	_apply()


## Treść wg klatki: przesunięcie `content_offset` i pas `content_clip` (lp płótna) bieżącej animacji.
func _apply() -> void:
	if _clip == null:
		return
	var e := _entry(_anim)
	var f := _frame(_anim, _at)
	_gap = _gap_at(_anim, f)
	var off := Vector2.ZERO
	var co: Array = e.get("content_offset", [])
	if f < co.size() and co[f] is Array:
		off = Vector2(float(co[f][0]), float(co[f][1])) * LP
	var cc: Array = e.get("content_clip", [])
	var band := Vector2(0, CANVAS.y)
	var hidden := false
	if f < cc.size():
		if cc[f] == null:
			hidden = true
		elif cc[f] is Array:
			band = Vector2(float(cc[f][0]), float(cc[f][1]))
	_clip.visible = not hidden
	band = Vector2(_map_y(band.x), _map_y(band.y))
	_clip.position = Vector2(0, band.x * LP)
	_clip.size = Vector2(size.x, maxf(0.0, band.y - band.x) * LP)
	_content.position = off - Vector2(0, band.x * LP)
	_body.queue_redraw()
	_over.queue_redraw()


func _tex(anim: StringName, t: float) -> Texture2D:
	var sf := frames()
	if sf == null or not sf.has_animation(anim):
		return null
	return sf.get_frame_texture(anim, _frame(anim, t))


func _draw_body() -> void:
	var tex := _tex(_anim, _at)
	if tex == null:
		if frames() == null:  # zabezpieczenie bez taśm
			var r := Rect2(Vector2.ZERO, size).grow(-8.0)
			_body.draw_rect(r.grow(2.0), Pal.INK)
			_body.draw_rect(r, Pal.BONE_SHADE)
		return
	var e := _entry(_anim)
	_draw_stretched(_body, tex, _gap, int(e.get("stretch_y", STRETCH_Y)), true)


func _draw_over() -> void:
	if _over_anim == &"":
		return
	var tex := _tex(_over_anim, _at)
	if tex == null:
		return
	var f := _frame(_over_anim, _at)
	var e := _entry(_over_anim)
	var splits: Array = e.get("split_y", [])
	var sy := int(splits[f]) if f < splits.size() else int(e.get("stretch_y", STRETCH_Y))
	_draw_stretched(_over, tex, _gap_at(_over_anim, f), sy, false)


## Klatka taśmy z wydłużeniem: wiersze < `split` bez zmian, reszta przesunięta w dół o `gap` lp; szczelina wypełniona
## powtarzanym pasem nad `split` (`fill`) albo pusta (warstwa nad treścią).
func _draw_stretched(ci: Control, tex: Texture2D, gap: int, split: int, fill: bool) -> void:
	var ts := Vector2(tex.get_size())
	if gap <= 0 or ts.y <= float(split):
		ci.draw_texture_rect(tex, Rect2(Vector2.ZERO, ts * LP), false)
		return
	var sy := float(split)
	ci.draw_texture_rect_region(tex, Rect2(0, 0, ts.x * LP, sy * LP), Rect2(0, 0, ts.x, sy))
	if fill:
		var band := float(mini(STRETCH_BAND, split))
		var y := 0.0
		while y < float(gap):
			var h := minf(band, float(gap) - y)
			ci.draw_texture_rect_region(tex, Rect2(0, (sy + y) * LP, ts.x * LP, h * LP), Rect2(0, sy - band, ts.x, h))
			y += h
	var rest := ts.y - sy
	ci.draw_texture_rect_region(tex, Rect2(0, (sy + float(gap)) * LP, ts.x * LP, rest * LP),
		Rect2(0, sy, ts.x, rest))


func _draw_why_plate() -> void:
	var r := Rect2(Vector2.ZERO, _why.size)
	_why.draw_rect(r.grow(1.0), Pal.INK)
	_why.draw_rect(r, Pal.VOID_DEEP)
	_why.draw_rect(r.grow(-1.0), Pal.SCAB, false, 2.0)
