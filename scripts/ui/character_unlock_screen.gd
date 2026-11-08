# Plansza odblokowania postaci (ScreenCharacterUnlock, 03_ekrany §11, makieta ScreenCharacterUnlock.html systemu;
# spec docs/grafika/ekrany/character_unlock.md; H3). Pokazywana po rozliczeniu, przed podsumowaniem (kolejka
# `start_flow.unlocks_pending` – dwie postacie = dwie plansze). Bez demona.
# Tło postaci odbite w poziomie ×3 + dither `void`, snop światła `bone-shade` z ditheru (bez alfy), postać ×4 na
# podeście po lewej; żetony `LIFE n · ENDED` / `+n` Blizn; okno 980 px: `+ NEW CHARACTER UNLOCKED +`, nazwa 96
# (PL – 64, gdy się nie mieści), motto, `GOALS MET` z odhaczonymi celami, `STARTS WITH` Maszyna startowa + `STYLE`,
# BoonCard ×2, `NOW AVAILABLE IN CHARACTER SELECT`, `PLAY AS <NAME>` (primary) i `CONTINUE` (secondary).
# Akcje: `play_as {character}` / `continue_unlock` (Enter = CONTINUE). Hook Animatora: wjazd `unlock_enter`
# (7 kl., sylwetka → kolor) – `UiAnim` gra wpis `char_<id>_unlock_enter`, gdy istnieje w manifeście; przy
# `Settings.reduce_motion` (i bez taśmy) postać od razu w kolorze.
class_name CharacterUnlockScreen
extends Control

const PANEL := Rect2(860, 120, 980, 0)
const PORTRAIT_X := 236
const PORTRAIT_BOTTOM := 24

var args: Dictionary = {}
var _snap: Dictionary = {}
var _c: Dictionary = {}
var _portrait: TextureRect
var _anim := UiAnim.new()


func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_snap = GameAPI.snapshot()
	var chars := CharBits.characters(_snap)
	var id := str(args.get("character", ""))
	if id == "":
		var pend: Array = (_snap.get("start_flow", {}) as Dictionary).get("unlocks_pending", [])
		id = str(pend[0]) if not pend.is_empty() else ""
	_c = chars[CharBits.find(chars, id)] if not chars.is_empty() else {}
	var back := ColorRect.new()
	back.color = Pal.VOID
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var bg := UiAssets.sprite(UiAssets.blood_variant(StringName(str(_c.get("background_id", "")))), 3)
	bg.flip_h = true
	add_child(bg)
	add_child(CharBits.dither(Rect2(0, 0, 1920, 1080)))
	var cone := UiAssets.sprite(&"unlock_light_cone", 3)
	cone.position = Vector2(192, 0)
	add_child(cone)
	var plinth := UiBits.panel(&"PanelPlinth")
	plinth.size = Vector2(400, 22)
	plinth.custom_minimum_size = plinth.size
	plinth.position = Vector2(PORTRAIT_X + 56, 1080 - PORTRAIT_BOTTOM - 22 - 6)
	add_child(plinth)
	_portrait = UiAssets.sprite(UiAssets.blood_variant(StringName(str(_c.get("portrait_id", "")))), 4)
	_portrait.name = "Portrait"
	_portrait.position = Vector2(PORTRAIT_X, plinth.position.y + 20 - _portrait.size.y)
	add_child(_portrait)
	_anim.target = _portrait
	add_child(_anim)
	_build_chips()
	_build_panel()
	play_enter()


func _build_chips() -> void:
	var row := UiBits.hbox(14)
	row.position = Vector2(40, 36)
	add_child(row)
	var summary: Dictionary = _snap.get("summary", {})
	var life := int(summary.get("life", int((_snap.get("meta", {}) as Dictionary).get("lives_played", 0))))
	row.add_child(CharBits.chip(tr("UI_LIFE_ENDED_FMT").format({"n": life}), &"ui_hourglass_small", 3))
	row.add_child(CharBits.chip("+%d" % int(summary.get("scars_gained", 0)), &"icon_scar", 3))


func _build_panel() -> void:
	var win := UiBits.panel(&"PanelCharWin")
	win.position = PANEL.position
	win.custom_minimum_size = Vector2(PANEL.size.x, 0)
	add_child(win)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + k, 24)
	m.add_theme_constant_override(&"margin_top", 44)
	m.add_theme_constant_override(&"margin_bottom", 20)
	win.add_child(m)
	var col := UiBits.vbox(22)
	m.add_child(col)
	var cname := tr(str(_c.get("name_key", "")))
	var nm := CharBits.big_label(cname, 96, Pal.BONE, PANEL.size.x - 90, 64)
	CharBits.text_shadow(nm, Pal.SCAB, 6)
	col.add_child(nm)
	var ep := UiBits.label(tr(str(_c.get("motto_key", ""))), &"LabelBody", Pal.BONE_SHADE)
	ep.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(ep)
	var card := UiBits.panel(&"PanelCharMod")
	var cc := UiBits.vbox(12)
	card.add_child(cc)
	cc.add_child(UiBits.label(tr("UI_GOALS_MET"), &"LabelLabel", Pal.FLESH))
	for g: Dictionary in _c.get("goals", []):
		if bool(g.get("met", false)) or str(_c.get("mode", "")) == "all":
			cc.add_child(UnlockGoalRow.make(CharBits.goal_view(g)))
	var sep := ColorRect.new()
	sep.color = Pal.PANEL
	sep.custom_minimum_size = Vector2(0, 3)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(sep)
	var sr := UiBits.hbox(12)
	sr.alignment = BoxContainer.ALIGNMENT_BEGIN
	sr.add_child(UiBits.label(tr("UI_STARTS_WITH"), &"LabelLabel", Pal.FLESH))
	var mdef := DB.machine(StringName(str(_c.get("start_machine", ""))))
	if mdef != null:
		sr.add_child(UiBits.icon(StringName(str(mdef.get("art_id"))), 1))
		sr.add_child(UiBits.label(tr(str(mdef.get("name_key"))), &"LabelTitle", Pal.BONE))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(18, 0)
	sr.add_child(gap)
	sr.add_child(UiBits.label(tr("UI_STYLE"), &"LabelLabel", Pal.FLESH))
	var tag := UiBits.panel(&"PanelChipPanel")
	tag.custom_minimum_size = Vector2(0, 34)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tag_row := UiBits.hbox(8)
	var fam := StringName(str(mdef.get("family"))) if mdef != null else &"trial"
	tag_row.add_child(CharBits.dot(Pal.FAMILY_FRAME.get(fam, Pal.FLESH)))
	tag_row.add_child(UiBits.label(tr(str(_c.get("style_key", ""))), &"LabelLabel", Pal.BONE))
	tag.add_child(tag_row)
	sr.add_child(tag)
	cc.add_child(sr)
	col.add_child(card)
	var mods := GridContainer.new()
	mods.columns = 2
	mods.add_theme_constant_override(&"h_separation", 18)
	mods.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for kind: String in ["boon", "bane"]:
		var b := BoonCard.make(kind, StringName(str(_c.get(kind + "_icon", ""))),
			CharBits.tr_key(str(_c.get(kind + "_key", "")), _c.get(kind + "_args", {})))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mods.add_child(b)
	col.add_child(mods)
	col.add_child(UiBits.label(tr("UI_NOW_AVAILABLE"), &"LabelTitle", Pal.BONE))
	var btns := UiBits.hbox(18)
	btns.alignment = BoxContainer.ALIGNMENT_BEGIN
	var play := _button(tr("UI_PLAY_AS_FMT").format({"name": cname}), &"ButtonPrimary")
	play.pressed.connect(_play_as)
	btns.add_child(play)
	var cont := _button(tr("UI_CONTINUE_CAPS"), &"ButtonSecondary")
	cont.pressed.connect(_continue)
	btns.add_child(cont)
	col.add_child(btns)
	# Plakietka nachodzi na górną krawędź okna (margin-top −62 w makiecie).
	var banner := UiBits.panel(&"PanelBanner")
	var br := UiBits.hbox(16)
	br.add_child(UiBits.label("+", &"LabelPlaque", Pal.BLOOD))
	br.add_child(UiBits.label(tr("UI_NEW_CHARACTER_UNLOCKED"), &"LabelPlaque", Pal.VOID))
	br.add_child(UiBits.label("+", &"LabelPlaque", Pal.BLOOD))
	banner.add_child(br)
	banner.position = PANEL.position + Vector2(36, -30)
	add_child(banner)


func _button(text: String, variation: StringName) -> Button:
	var b := Button.new()
	b.theme_type_variation = variation
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 72)
	b.text = text
	return b


## Hook Animatora (M11 `unlock_enter`): sylwetka → kolor 7 klatek z wpisu `char_<id>_unlock_enter`; brak taśmy albo
## reduce_motion → postać od razu w kolorze (statyczny sprite).
func play_enter() -> void:
	# Q-208: wariant krwi jak portret statyczny (`_reduced` kończy się na `char_<id>_reduced`).
	var anim_id := UiAssets.blood_variant(StringName("%s_unlock_enter" % str(_c.get("portrait_id", ""))))
	if Settings.reduce_motion or UiAssets.sprite_frames(anim_id) == null:
		return
	UiAssets.show_art(_portrait, _anim, anim_id, 4, Vector2i(128, 200))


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
