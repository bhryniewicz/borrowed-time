# Plansza odblokowania postaci (ScreenCharacterUnlock, 03_ekrany §11; spec docs/grafika/ekrany/character_unlock.md;
# H3). Pokazywana po rozliczeniu, przed podsumowaniem (kolejka `start_flow.unlocks_pending`). Bez demona.
# E4 (v3 1:1, D181, 09.11.2026) wg wzorca `Screens/full/charunlock` / `Characters/screens/m11-unlock`: żetony
# `LIFE n · ENDED` / `+n` Blizn; po lewej oprawione okno 812×952 (wycinek tła postaci, snop światła, postać v3 na
# podeście, podpis `CHARACTER n / 5 · NAZWA`); po prawej okno 1002×952 w ramce `scab` z plakietką
# `+ NEW CHARACTER UNLOCKED +`, nazwa 64, motto, ramka `CONDITION MET` (ramka `grace`, wiersz celu z odhaczeniem,
# `cur / target` i paskiem `grace`; `STARTS WITH` Maszyna + `STYLE`), BoonCard ×2 obok siebie, rząd
# `NOW AVAILABLE IN CHARACTER SELECT` z miniaturami 5 postaci i `x / 5 UNLOCKED`, `PLAY AS <NAME>` + `CONTINUE`.
# Akcje: `play_as {character}` / `continue_unlock` (Enter = CONTINUE). Hook Animatora: wjazd `unlock_enter`
# (`char_<id>_unlock_enter`), przy `Settings.reduce_motion` (i bez taśmy) postać od razu w kolorze.
class_name CharacterUnlockScreen
extends Control

const WIN := Rect2(34, 104, 812, 952)
const PANEL := Rect2(884, 104, 1002, 952)
const PORTRAIT_X := 174
const PLINTH_Y := 988
## v3 (G3): postać 256×400 ×2,08 w kadrze 532×832; snop 600×1080; welon `void`.
const PORTRAIT_BOX := Vector2(532, 832)
const CONE_BOX := Vector2(600, 1080)
const DIM := 0.86
const THUMB := Vector2(122, 130)
## Klucze krótkich opisów celu (UI, E4) – liczby z systemu (`target`), postęp `current / target` osobno.
const GOAL_SHORT := {
	"lives_played": "UI_GOAL_LIVES_SHORT", "recruited_total": "UI_GOAL_RECRUITED_SHORT",
	"best_life_s": "UI_GOAL_SURVIVE_SHORT", "best_years": "UI_GOAL_YEARS_SHORT",
}

var args: Dictionary = {}
var _snap: Dictionary = {}
var _chars: Array = []
var _c: Dictionary = {}
var _portrait: TextureRect
var _portrait_y0 := 0.0  # y portretu statycznego (stopy taśmy v3 na tej samej wysokości)
var _anim := UiAnim.new()


func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_snap = GameAPI.snapshot()
	_chars = CharBits.characters(_snap)
	var id := str(args.get("character", ""))
	if id == "":
		var pend: Array = (_snap.get("start_flow", {}) as Dictionary).get("unlocks_pending", [])
		id = str(pend[0]) if not pend.is_empty() else ""
	_c = _chars[CharBits.find(_chars, id)] if not _chars.is_empty() else {}
	var back := ColorRect.new()
	back.color = Pal.VOID
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var tex := UiAssets.texture(UiAssets.blood_variant(StringName(str(_c.get("background_id", "")))),
		Vector2i(1920, 1080))
	var bg := _bg_rect(tex)
	add_child(bg)
	add_child(CharBits.dither(Rect2(0, 0, 1920, 1080), DIM))
	_build_window(tex)
	_build_chips()
	_build_panel()
	play_enter()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _bg_rect(tex: Texture2D) -> TextureRect:
	var bg := TextureRect.new()
	bg.texture = tex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(1920, 1080)
	# v3 1920×1080 – liniowo; stary `_reduced` 640×360 (×3) – Nearest
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if tex.get_width() >= 1920 \
		else CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bg


## Lewe okno: wycinek tła postaci, snop, podest, postać i podpis `CHARACTER n / 5 · NAZWA`.
func _build_window(tex: Texture2D) -> void:
	var win := UiBits.panel(&"PanelCharWin")
	win.position = WIN.position
	win.size = WIN.size
	win.custom_minimum_size = WIN.size
	add_child(win)
	var scene := Control.new()
	scene.position = WIN.position + Vector2(4, 4)
	scene.size = WIN.size - Vector2(8, 8)
	scene.clip_contents = true
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scene)
	var crop := _bg_rect(tex)
	crop.position = Vector2(-(1920 - scene.size.x) / 2.0, -(1080 - scene.size.y) / 2.0).round()
	scene.add_child(crop)
	scene.add_child(CharBits.dither(Rect2(Vector2.ZERO, scene.size), 0.25))
	var cone := CharBits.art(&"unlock_light_cone", CONE_BOX, true)
	cone.position = Vector2(roundf(scene.size.x / 2 - cone.size.x / 2), 0)
	scene.add_child(cone)
	var plinth := UiBits.panel(&"PanelPlinth")
	plinth.size = Vector2(416, 22)
	plinth.custom_minimum_size = plinth.size
	plinth.position = Vector2(PORTRAIT_X + roundf((PORTRAIT_BOX.x - 416) / 2), PLINTH_Y)
	add_child(plinth)
	_portrait = CharBits.art(UiAssets.blood_variant(StringName(str(_c.get("portrait_id", "")))), PORTRAIT_BOX, true)
	_portrait.position.x = PORTRAIT_X + roundf((PORTRAIT_BOX.x - _portrait.size.x) / 2)
	_portrait.name = "Portrait"
	_portrait.position.y = plinth.position.y + 20 - _portrait.size.y
	_portrait_y0 = _portrait.position.y
	add_child(_portrait)
	_anim.target = _portrait
	add_child(_anim)
	var idx := CharBits.find(_chars, str(_c.get("id", "")))
	var cap := UiBits.label("%s · %s" % [tr("UI_CHARACTER_FMT").format({"n": idx + 1, "max": _chars.size()}),
		tr(str(_c.get("name_key", "")))], &"LabelLabel", Pal.BONE_SHADE)
	cap.uppercase = true
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.position = Vector2(WIN.position.x, 1026)
	cap.size = Vector2(WIN.size.x, 24)
	add_child(cap)


func _build_chips() -> void:
	var row := UiBits.hbox(20)
	row.position = Vector2(34, 26)
	add_child(row)
	var summary: Dictionary = _snap.get("summary", {})
	var life := int(summary.get("life", int((_snap.get("meta", {}) as Dictionary).get("lives_played", 0))))
	row.add_child(_chip(tr("UI_LIFE_ENDED_FMT").format({"n": life}), &"ui_hourglass_small", false))
	row.add_child(_chip("+%d" % int(summary.get("scars_gained", summary.get("scars_total", 0))), &"icon_scar", true))


func _chip(text: String, icon_id: StringName, scab: bool) -> PanelContainer:
	var p := UiBits.panel(&"PanelChipScab" if scab else &"PanelChipPanel")
	p.custom_minimum_size = Vector2(0, 52)
	var r := UiBits.hbox(14)
	r.add_child(UiAssets.boxed(icon_id, Vector2(30, 34)))
	var l := UiBits.label(text, &"LabelPlaque", Pal.BONE)
	l.uppercase = true
	r.add_child(l)
	p.add_child(r)
	return p


func _build_panel() -> void:
	var win := UiBits.panel(&"PanelScoreScab")
	win.position = PANEL.position
	win.size = PANEL.size
	win.custom_minimum_size = PANEL.size
	add_child(win)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override(&"margin_left", 12)
	m.add_theme_constant_override(&"margin_right", 12)
	m.add_theme_constant_override(&"margin_top", 58)
	win.add_child(m)
	var col := UiBits.vbox(20)
	m.add_child(col)
	var cname := tr(str(_c.get("name_key", "")))
	var nm := CharBits.big_label(cname, 64, Pal.BONE, PANEL.size.x - 80, 48)
	CharBits.text_shadow(nm, Pal.SCAB, 6)
	col.add_child(nm)
	var ep := UiBits.label(tr(str(_c.get("motto_key", ""))), &"LabelBody", Pal.BONE_SHADE)
	ep.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(ep)
	col.add_child(_condition())
	var mods := GridContainer.new()
	mods.columns = 2
	mods.add_theme_constant_override(&"h_separation", 20)
	mods.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for kind: String in ["boon", "bane"]:
		var b := BoonCard.make(kind, StringName(str(_c.get(kind + "_icon", ""))),
			CharBits.tr_key(str(_c.get(kind + "_key", "")), _c.get(kind + "_args", {})), true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mods.add_child(b)
	col.add_child(mods)
	col.add_child(CharBits.section(tr("UI_NOW_AVAILABLE")))
	col.add_child(_roster())
	var btns := UiBits.hbox(22)
	btns.position = Vector2(PANEL.position.x + 34, 956)
	add_child(btns)
	var play := _button(tr("UI_PLAY_AS_FMT").format({"name": cname}), &"ButtonPrimary", 550)
	play.pressed.connect(_play_as)
	btns.add_child(play)
	var cont := _button(tr("UI_CONTINUE_CAPS"), &"ButtonSecondary", 362)
	cont.pressed.connect(_continue)
	btns.add_child(cont)
	# Plakietka nachodzi na górną krawędź okna.
	var banner := UiBits.panel(&"PanelBanner")
	var br := UiBits.hbox(28)
	br.add_child(UiBits.label("+", &"LabelPlaque", Pal.BLOOD))
	br.add_child(UiBits.label(tr("UI_NEW_CHARACTER_UNLOCKED"), &"LabelPlaque", Pal.VOID))
	br.add_child(UiBits.label("+", &"LabelPlaque", Pal.BLOOD))
	banner.add_child(br)
	banner.custom_minimum_size = Vector2(0, 76)
	banner.position = PANEL.position + Vector2(32, -22)
	add_child(banner)


## Ramka `CONDITION MET` (ramka `grace`): wiersze celów z odhaczeniem, `cur / target`, pasek `grace`; pod spodem
## `STARTS WITH` Maszyna startowa i `STYLE`.
func _condition() -> Control:
	var box := CharBits.box(Pal.VOID_2, Pal.GRACE_DARK, 4, 20)
	var cc := UiBits.vbox(14)
	box.add_child(cc)
	var head := UiBits.hbox(0)
	var h := UiBits.label(tr("UI_CONDITION_MET"), &"LabelTitle", Pal.BONE)
	h.uppercase = true
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(h)
	var goals: Array = _c.get("goals", [])
	var kind0 := str((goals[0] as Dictionary).get("kind", "")) if not goals.is_empty() else ""
	head.add_child(UiBits.label(tr("UI_AFTER_LIVES" if kind0 == "lives_played" else "UI_REQUIREMENT"), &"LabelLabel",
		Pal.FLESH))
	cc.add_child(head)
	for g: Dictionary in goals:
		if bool(g.get("met", false)) or str(_c.get("mode", "")) == "all":
			cc.add_child(_goal_row(g))
	var sr := UiBits.hbox(14)
	sr.alignment = BoxContainer.ALIGNMENT_BEGIN
	sr.add_child(UiBits.label(tr("UI_STARTS_WITH"), &"LabelLabel", Pal.FLESH))
	var mdef := DB.machine(StringName(str(_c.get("start_machine", ""))))
	var chip := UiBits.panel(&"PanelChipPanel")
	chip.custom_minimum_size = Vector2(0, 52)
	var cr := UiBits.hbox(14)
	cr.add_child(CharBits.machine_icon(mdef, Vector2(40, 40)))
	if mdef != null:
		var mn := UiBits.label(tr(str(mdef.get("name_key"))), &"LabelTitle", Pal.BONE)
		mn.uppercase = true
		cr.add_child(mn)
	chip.add_child(cr)
	sr.add_child(chip)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sr.add_child(gap)
	sr.add_child(UiBits.label(tr("UI_STYLE"), &"LabelLabel", Pal.FLESH))
	var tag := UiBits.panel(&"PanelChipScab")
	tag.custom_minimum_size = Vector2(0, 36)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tag_row := UiBits.hbox(8)
	var fam := StringName(str(mdef.get("family"))) if mdef != null else &"trial"
	tag_row.add_child(CharBits.dot(Pal.FAMILY_FRAME.get(fam, Pal.FLESH), 10))
	var st := UiBits.label(tr(str(_c.get("style_key", ""))), &"LabelLabel", Pal.BONE)
	st.uppercase = true
	tag_row.add_child(st)
	tag.add_child(tag_row)
	sr.add_child(tag)
	cc.add_child(sr)
	return box


## Wiersz celu: pole z odhaczeniem, opis celu (liczba docelowa z systemu), `current / target`, pasek `grace`.
func _goal_row(g: Dictionary) -> Control:
	var v := CharBits.box(Pal.VOID, Pal.PANEL, 3, 14)
	var col := UiBits.vbox(10)
	v.add_child(col)
	var row := UiBits.hbox(16)
	var done := bool(g.get("met", false))
	row.add_child(_check(done))
	var kind := str(g.get("kind", ""))
	var target := float(g.get("target", 0.0))
	var cur := minf(float(g.get("current", 0.0)), target)
	var key := str(GOAL_SHORT.get(kind, ""))
	var text := tr(key).format({"target": CharBits.goal_value(kind, target)}) if key != "" \
		else str(CharBits.goal_view(g).get("label", ""))
	var l := UiBits.label(text, &"LabelTitle", Pal.BONE)
	l.uppercase = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(UiBits.label("%s / %s" % [CharBits.goal_value(kind, cur), CharBits.goal_value(kind, target)],
		&"LabelTitle", Pal.BONE_SHADE))
	col.add_child(row)
	var bar := ColorRect.new()
	bar.color = Pal.VOID_2
	bar.custom_minimum_size = Vector2(0, 10)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = Pal.GRACE
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(fill)
	var p := float(CharBits.goal_view(g).get("progress", 0.0))
	bar.resized.connect(func() -> void: fill.size = Vector2(roundf(bar.size.x * p), bar.size.y))
	col.add_child(bar)
	return v


## Pole 24×24: ramka `bone-shade`, odhaczone – wypełnienie `grace-dark` i znak `bone` (piksele, bez AA).
func _check(done: bool) -> Control:
	var c := CharBits.box(Pal.GRACE_DARK if done else Pal.VOID, Pal.BONE_SHADE, 3)
	c.custom_minimum_size = Vector2(26, 26)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if done:
		var mark := Control.new()
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.draw.connect(func() -> void:
			for r: Rect2 in [Rect2(5, 11, 4, 4), Rect2(9, 15, 4, 4), Rect2(13, 11, 4, 4), Rect2(17, 7, 4, 4)]:
				mark.draw_rect(r, Pal.BONE))
		c.add_child(mark)
	return c


## Rząd miniatur 5 postaci (zaznaczona = odblokowana teraz) i licznik `x / 5 UNLOCKED`.
func _roster() -> Control:
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var n := 0
	for c: Dictionary in _chars:
		if bool(c.get("unlocked", false)):
			n += 1
		var cell := Control.new()
		cell.custom_minimum_size = THUMB
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var view := c.duplicate()
		view["new"] = str(c.get("id", "")) == str(_c.get("id", ""))
		var t := CharBits.roster_thumb(view, THUMB, bool(view["new"]), func() -> void: pass)
		t.mouse_default_cursor_shape = Control.CURSOR_ARROW
		cell.add_child(t)
		row.add_child(cell)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var cnt := UiBits.vbox(2)
	cnt.alignment = BoxContainer.ALIGNMENT_CENTER
	var big := UiBits.label("%d / %d" % [n, _chars.size()], &"LabelPlaque", Pal.BONE)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cnt.add_child(big)
	var lb := UiBits.label(tr("UI_UNLOCKED_WORD"), &"LabelLabel", Pal.FLESH)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cnt.add_child(lb)
	row.add_child(cnt)
	return row


func _button(text: String, variation: StringName, w: int) -> Button:
	var b := Button.new()
	b.theme_type_variation = variation
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(w, 68)
	b.text = text
	return b


## Hook Animatora (M11 `unlock_enter`): sylwetka → kolor 7 klatek z wpisu `char_<id>_unlock_enter`; brak taśmy albo
## reduce_motion → postać od razu w kolorze (statyczny sprite).
func play_enter() -> void:
	# Q-208: wariant krwi jak portret statyczny (`_reduced` kończy się na `char_<id>_reduced`).
	var anim_id := UiAssets.blood_variant(StringName("%s_unlock_enter" % str(_c.get("portrait_id", ""))))
	if Settings.reduce_motion or UiAssets.sprite_frames(anim_id) == null:
		return
	var fp := UiAssets.frame_size(anim_id, Vector2i(128, 200))
	var bottom := _portrait.position.y + _portrait.size.y
	# postać ze sprite'a statycznego (obrys alfa) – taśma v3 ma inny kadr, postać zostaje tej samej wysokości
	var stat := _portrait.texture
	var sk := _portrait.size.y / maxf(1.0, float(stat.get_height())) if stat != null else 1.0
	var sb := CellarArt.bbox(stat, "unlock_static_%s" % _c.get("portrait_id", "")) if stat != null else Rect2()
	if not UiAssets.show_art(_portrait, _anim, anim_id, 1, fp):
		return
	var f0 := CellarArt.frame0(anim_id)
	if UiAssets.is_art(anim_id) and f0 != null and sb.size.y > 0.0:
		# v3 (A2): kadr 164×256 – postać jak na portrecie statycznym (wysokość i stopy), filtr liniowy
		var ab := CellarArt.bbox(f0, String(anim_id))
		var k := sb.size.y * sk / maxf(1.0, ab.size.y)
		_fit_anim(Vector2(fp) * k, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
			_portrait_feet(sb, sk) + (fp.y - ab.end.y) * k)
	elif UiAssets.is_art(anim_id):
		var k := minf(PORTRAIT_BOX.x / fp.x, PORTRAIT_BOX.y / fp.y)
		_fit_anim(Vector2(fp) * k, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, bottom)
	else:
		_fit_anim(Vector2(fp) * 4, CanvasItem.TEXTURE_FILTER_NEAREST, bottom)  # stara taśma 128×200 ×4


## Dół stóp postaci statycznej (y ekranu): pozycja portretu + dół obrysu alfa × skala.
func _portrait_feet(sb: Rect2, sk: float) -> float:
	return _portrait_y0 + sb.end.y * sk


## Kadr taśmy (v3 dopasowany do PORTRAIT_BOX) na podeście: środek w poziomie, dół na `bottom`.
func _fit_anim(sz: Vector2, f: CanvasItem.TextureFilter, bottom: float) -> void:
	_portrait.custom_minimum_size = sz.round()
	_portrait.size = sz.round()
	_portrait.texture_filter = f
	_portrait.position = Vector2(PORTRAIT_X + roundf((PORTRAIT_BOX.x - sz.x) / 2), bottom - _portrait.size.y)


func _play_as() -> void:
	GameAPI.decide({"id": "play_as", "params": {"character": str(_c.get("id", ""))}})


func _continue() -> void:
	GameAPI.decide({"id": "continue_unlock"})


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		_continue()
