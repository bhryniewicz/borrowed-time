# YearsScrollPreview – PODGLĄD ekranu „minęły Lata” (życzenie autora 17.12.2026: „po Latach też pokazują się te
# papirusy z perkami i opisami – chcę tylko ekran, żeby zobaczyć”). Scena scenes/ui/years_scroll_preview.tscn.
# NIE jest podpięty do gry: klik niczego nie zmienia (bez GameAPI.decide, bez pauzy piasku), po wyborze ekran wraca
# po REPLAY_S do wejścia. Treść z prawdziwych danych: perk Blizn, Kajdany i Pakt (nazwa, opis z liczbami przez
# TextFmt z `desc_args`, koszt w Bliznach / cena Paktu, ikona po id z data/assets.json).
#
# Układ: pole gry x 0 … szerokość okna − SidePanelJ4.frame_width(); tło TabBackdrop (wariant `soon`) + przyciemnienie;
# nagłówek – ikona Lat i napis „{n} YEARS PASSED” (Silkscreen 64, licznik lat bije od 0 przy wejściu, przy
# zatrzymaniu błysk cienia; napis się nie przesuwa), podtytuł; trzy papirusy ReelScroll (taśmy `reel_scroll_*`, kontrakt
# art/anim_v3/reels_bonus_src/papirusy/README.md) – środki co SPACING od środka pola, góra SCROLLS_Y.
# ReelScroll używany tylko przez API (setup / play / interactive / sygnały); własną treść wkładamy do jego warstwy
# `Clip/Content` (przesuwanej i przycinanej przez taśmy), a domyślną treść roli ukrywamy.
# „Ogranicz ruch”: papirusy od razu w spoczynku, licznik od razu pełny, wybór = natychmiastowe ukrycie.
class_name YearsScrollPreview
extends Control

enum St { IN, OPEN, PICK }

## liczba lat w nagłówku (podgląd – nie z logiki)
@export var years := 10

const SPACING := 360.0
const SCROLLS_Y := 250.0
const HEAD_Y := 36.0
const IN_S := 0.25
const STAGGER_S := 0.10
## licznik lat: start po COUNT_DELAY_S, bije COUNT_S z wyhamowaniem (ostatnie liczby wolniej) i staje
const COUNT_DELAY_S := 0.15
const COUNT_S := 0.6
## błysk cienia nagłówka (uwaga autora 18.12.2026 „czerwone na końcu pojawia się czasem za szybko”): dopiero po
## zatrzymaniu licznika i pauzie FLASH_WAIT_S; cień schodkami SCAB_DARK → SCAB → BLOOD → ALARM (FLASH_IN_STEP_S na
## stopień), wbicie (cień dłuższy; napis stoi – uwaga 18.12.2026) na szczycie, trzymanie FLASH_HOLD_S, powrót
## schodkami po FLASH_OUT_STEP_S. Liczone od własnego zegara – klik w trakcie nie skraca ani nie ucina błysku.
const FLASH_WAIT_S := 0.1
const FLASH_IN_STEP_S := 0.05
const FLASH_HOLD_S := 0.28
const FLASH_OUT_STEP_S := 0.09
const STAMP_S := 0.08
const SHADOW_PX := 4
const SHADOW_PEAK_PX := 6
## najdłuższy krok zegara wejścia (s) – przycięcie po zacięciu klatki (np. pierwsza klatka sceny), żeby żaden
## etap wejścia nie został przeskoczony
const MAX_DT := 1.0 / 30.0
## papirus w ruchu najechania przy kliknięciu: pieczęć czeka, aż dojdzie do pozy (najdłużej SETTLE_MAX_S)
const SETTLE_MAX_S := 0.2
const REJECT_AFTER_S := 0.10
const REPLAY_S := 1.5
const FADE_S := 0.2
const DIM_A := 0.5
const RM_FADE_S := 0.2
const PHASES := [0.0, 0.37, 0.71]
const YEARS_ICON := &"icon_years"
const BACKDROP := &"soon"
## treść na pergaminie (px płótna 296×512): ikona w ramce z narożników taśmy, nazwa nad ozdobnikiem taśmy,
## pod nim rodzaj/koszt i opis (+ cena Paktu); za długi opis wydłuża papirusy (ReelScroll.set_extra_lp)
const ICON_BOX := Rect2(64, 72, 168, 168)
const NAME_RECT := Rect2(44, 270, 208, 28)
const KIND_RECT := Rect2(44, 312, 208, 20)
const TEXT_RECT := Rect2(44, 338, 208, 58)
const TEXT_SIZE := 16
const TEXT_GAP := 6
const LINE_SPACING := -4
## co pokazujemy: [rodzaj, id] – perk Blizn, Kajdany, Pakt
const PICKS := [["perk", &"borrowed_minute"], ["shackle", &"year_thief"], ["pact", &"pact_of_hours"]]

var state := St.IN
var _t := 0.0
var _field: Control
var _dim: Control
var _head: VBoxContainer
var _title: Label
var _sub: Label
var _hint: Label
var _box: Control
var _scrolls: Array[ReelScroll] = []
var _started: Array[bool] = []
var _opts: Array = []
var _shown_n := -1
var _flash := -1.0  # s od startu błysku nagłówka (−1 – brak)
var _wait_flash := -1.0  # s od zatrzymania licznika do startu błysku (−1 – brak)
var _pending: ReelScroll = null  # wybrany papirus czekający na pozę przed pieczęcią
var _pending_t := 0.0
var _first := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base := ColorRect.new()
	base.color = Pal.VOID
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	_field = Control.new()
	_field.name = "Field"
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.offset_right = -SidePanelJ4.frame_width()
	add_child(_field)
	_field.add_child(TabBackdrop.make(BACKDROP))
	_dim = Control.new()
	_dim.name = "Dim"
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.draw.connect(_draw_dim)
	_field.add_child(_dim)
	_build_head()
	_box = Control.new()
	_box.name = "Scrolls"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.add_child(_box)
	_hint = UiBits.label(tr("UI_YEARS_PREVIEW_HINT"), &"LabelLabel", Pal.FLESH_DARK)
	_hint.uppercase = true
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_field.add_child(_hint)
	_opts = _options()
	_open()


func _build_head() -> void:
	_head = UiBits.vbox(4)
	_head.name = "Head"
	_head.alignment = BoxContainer.ALIGNMENT_CENTER
	_field.add_child(_head)
	var row := UiBits.hbox(20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_head.add_child(row)
	var ico := UiAssets.boxed(YEARS_ICON, Vector2(56, 84))
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ico)
	_title = UiBits.label("", &"LabelTimer", Pal.BONE)
	_title.uppercase = true
	_title.add_theme_color_override(&"font_shadow_color", Pal.SCAB_DARK)
	_title.add_theme_color_override(&"font_outline_color", Pal.VOID)
	_title.add_theme_constant_override(&"outline_size", 8)
	row.add_child(_title)
	var ico2 := UiAssets.boxed(YEARS_ICON, Vector2(56, 84))
	ico2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ico2.flip_h = true
	row.add_child(ico2)
	_sub = UiBits.label(tr("UI_YEARS_PREVIEW_SUB"), &"LabelTitle", Pal.BONE_SHADE)
	_sub.uppercase = true
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.add_theme_color_override(&"font_outline_color", Pal.VOID)
	_sub.add_theme_constant_override(&"outline_size", 6)
	_head.add_child(_sub)


# --- dane (tylko odczyt definicji; liczby z desc_args przez TextFmt) ---

func _options() -> Array:
	var out: Array = []
	for p: Array in PICKS:
		var kind := str(p[0])
		var id: StringName = p[1]
		var d: Resource = DB.get_def(&"shackles", id) if kind == "shackle" else DB.perk(id)
		if d == null:
			continue
		var o := {"id": kind, "name": tr(str(d.get(&"name_key"))), "desc": TextFmt.text(d), "price": ""}
		match kind:
			"perk":
				o["art"] = d.get(&"icon_id")
				o["kind"] = tr("UI_YEARS_PREVIEW_KIND_PERK_FMT").format({"n": int(d.get(&"base_cost"))})
			"shackle":
				o["art"] = d.get(&"icon")
				o["kind"] = tr("UI_YEARS_PREVIEW_KIND_SHACKLE")
			"pact":
				o["art"] = StringName("pact_seal_%s" % id)
				o["kind"] = tr("UI_YEARS_PREVIEW_KIND_PACT_FMT").format({"n": int(d.get(&"base_cost"))})
				var pk := str(d.get(&"name_key")).replace("_NAME", "_PRICE")
				if tr(pk) != pk:
					o["price"] = tr("UI_YEARS_PREVIEW_PRICE_FMT").format(
						{"t": TextFmt.desc(pk, d.get(&"desc_args"), d)})
		out.append(o)
	return out


# --- przebieg ---

func scrolls() -> Array[ReelScroll]:
	return _scrolls


func is_open() -> bool:
	return state == St.OPEN


func _open() -> void:
	for s in _scrolls:
		s.queue_free()
	_scrolls.clear()
	_started.clear()
	var rm := Settings.reduce_motion
	for i in _opts.size():
		var o: Dictionary = _opts[i]
		var s := ReelScroll.new()
		s.setup(str(o["id"]), true, "", PHASES[i % PHASES.size()])
		s.chosen.connect(_on_chosen)
		s.hit.connect(_on_scroll_hit.bind(s))
		s.visible = rm
		_box.add_child(s)
		_fill(s, o)
		_scrolls.append(s)
		_started.append(rm)
	_equalize()
	_sub.text = tr("UI_YEARS_PREVIEW_SUB")
	_shown_n = -1
	_flash = -1.0
	_wait_flash = -1.0
	_pending = null
	_first = true
	_fix_title_width()
	_set_flash_look(0, false)
	state = St.IN
	_t = 0.0
	_layout(0.0)


## Własna treść w warstwie `Clip/Content` papirusu (ruch i przycięcie z taśm), domyślna treść roli ukryta.
func _fill(s: ReelScroll, o: Dictionary) -> void:
	var content := s.get_node_or_null(^"Clip/Content") as Control
	if content == null:
		return
	for c in content.get_children():
		(c as CanvasItem).visible = false
	var art: StringName = o.get("art", &"")
	var ico := UiAssets.boxed(art, ICON_BOX.size) if UiAssets.has(art) \
		else _tex_rect(UiAssets.missing(art, Vector2i(96, 96)))
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if UiAssets.texture_filter(art) == CanvasItem.TEXTURE_FILTER_PARENT_NODE:
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ico.position = ICON_BOX.position + ((ICON_BOX.size - ico.size) * 0.5).round()
	content.add_child(ico)
	var name_l := _scroll_label(str(o["name"]), &"LabelLabel", Pal.VOID, NAME_RECT)
	name_l.uppercase = true
	content.add_child(name_l)
	var kind_l := _scroll_label(str(o["kind"]), &"LabelLabel", Pal.SCAB, KIND_RECT)
	kind_l.uppercase = true
	content.add_child(kind_l)
	var col := UiBits.vbox(TEXT_GAP)
	col.name = "PreviewText"
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.position = TEXT_RECT.position
	col.size = TEXT_RECT.size
	content.add_child(col)
	var desc := _scroll_label(str(o["desc"]), &"LabelBody", Pal.SCAB_DEEP, Rect2())
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = TEXT_RECT.size.x
	col.add_child(desc)
	if str(o["price"]) != "":
		var price := _scroll_label(str(o["price"]), &"LabelBody", Pal.SCAB, Rect2())
		price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		price.custom_minimum_size.x = TEXT_RECT.size.x
		col.add_child(price)


## Za długi tekst → wszystkie papirusy wydłużone o tyle samo wierszy płótna (ReelScroll.set_extra_lp).
func _equalize() -> void:
	var need := 0.0
	for s in _scrolls:
		var col := s.get_node_or_null(^"Clip/Content/PreviewText") as VBoxContainer
		if col != null:
			need = maxf(need, _col_h(col) - TEXT_RECT.size.y)
	var lp := maxi(0, ceili(need / ReelScroll.LP))
	for s in _scrolls:
		s.set_extra_lp(lp)
		var col := s.get_node_or_null(^"Clip/Content/PreviewText") as VBoxContainer
		if col != null:
			col.size = TEXT_RECT.size + Vector2(0, float(lp) * ReelScroll.LP)


## Wysokość kolumny tekstu (wiersze po zawinięciu do TEXT_RECT.size.x).
static func _col_h(col: VBoxContainer) -> float:
	var h := 0.0
	var kids := col.get_children()
	for c in kids:
		var l := c as Label
		if l == null:
			continue
		var font := l.get_theme_font(&"font")
		var fs := l.get_theme_font_size(&"font_size")
		var lines := 0
		for para in l.text.split("\n"):
			var buf := TextParagraph.new()
			buf.width = TEXT_RECT.size.x
			buf.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
			buf.add_string(para, font, fs)
			lines += maxi(1, buf.get_line_count())
		h += float(lines) * font.get_height(fs) + float(maxi(0, lines - 1) * LINE_SPACING)
	return h + float(maxi(0, kids.size() - 1) * TEXT_GAP) + 2.0


static func _tex_rect(tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.size = Vector2(tex.get_size())
	return r


static func _scroll_label(text: String, variation: StringName, color: Color, r: Rect2) -> Label:
	var l := UiBits.label(text, variation, color)
	l.add_theme_font_size_override(&"font_size", TEXT_SIZE)
	l.add_theme_constant_override(&"line_spacing", LINE_SPACING)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if r.size != Vector2.ZERO:
		l.position = r.position
		l.size = r.size
		l.clip_text = true
	return l


## Stała szerokość nagłówka (liczba wyrównana do prawej w polu końcowej wartości) – licznik 9 → 10 nie
## przesuwa wiersza.
func _fix_title_width() -> void:
	var font := _title.get_theme_font(&"font")
	if font == null:
		return
	var txt := tr("UI_YEARS_PREVIEW_TITLE_FMT").format({"n": years}).to_upper()
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, _title.get_theme_font_size(&"font_size")).x
	_title.custom_minimum_size.x = ceilf(w)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


static func _flash_ramp() -> Array[Color]:
	return [Pal.SCAB_DARK, Pal.SCAB, Pal.BLOOD, Pal.ALARM]


## Stopień błysku (0 – spoczynek … 3 – ALARM) w chwili `t` od startu błysku; −1 – po błysku.
static func _flash_step(t: float) -> int:
	var top := _flash_ramp().size() - 1
	var rise := FLASH_IN_STEP_S * float(top)
	if t < rise:
		return 1 + int(floor(t / FLASH_IN_STEP_S))
	if t < rise + FLASH_HOLD_S:
		return top
	var k := int(floor((t - rise - FLASH_HOLD_S) / FLASH_OUT_STEP_S))
	return top - 1 - k if k < top else -1


static func _flash_total() -> float:
	var top := float(_flash_ramp().size() - 1)
	return FLASH_IN_STEP_S * top + FLASH_HOLD_S + FLASH_OUT_STEP_S * top


func _set_flash_look(step: int, peak: bool) -> void:
	var ramp := _flash_ramp()
	_title.add_theme_color_override(&"font_shadow_color", ramp[clampi(step, 0, ramp.size() - 1)])
	var px := SHADOW_PEAK_PX if peak else SHADOW_PX
	_title.add_theme_constant_override(&"shadow_offset_x", px)
	_title.add_theme_constant_override(&"shadow_offset_y", px)


func _process(delta: float) -> void:
	if _first:  # pierwsza klatka po (re)starcie – zegar od zera, bez skoku po wczytaniu sceny
		_first = false
		delta = 0.0
	if state == St.IN:
		delta = minf(delta, MAX_DT)
	_t += delta
	_tick_pending(delta)
	match state:
		St.IN:
			_start_scrolls()
			if _t >= _in_total():
				state = St.OPEN
				for s in _scrolls:
					s.interactive = true
		St.PICK:
			if _t >= REPLAY_S:
				_open()
	_layout(delta)


func _in_total() -> float:
	if Settings.reduce_motion:
		return RM_FADE_S
	return IN_S + STAGGER_S * float(maxi(1, _scrolls.size()) - 1) + _scroll_in_s()


static func _scroll_in_s() -> float:
	var sf := ReelScroll.frames()
	if sf == null or not sf.has_animation(&"scroll_in"):
		return 0.67
	var acc := 0.0
	for i in sf.get_frame_count(&"scroll_in"):
		acc += sf.get_frame_duration(&"scroll_in", i) / maxf(1.0, sf.get_animation_speed(&"scroll_in"))
	return acc


func _start_scrolls() -> void:
	for i in _scrolls.size():
		if _started[i] or _t < IN_S * 0.5 + STAGGER_S * float(i):
			continue
		_started[i] = true
		_scrolls[i].visible = true
		_scrolls[i].play(&"scroll_in")
		if i == 0:
			AudioHub.play("card_flip")


func _on_scroll_hit(anim: StringName, s: ReelScroll) -> void:
	match anim:
		&"scroll_pick":  # wbicie pieczęci – pozostałe się zwijają (w grze tu byłaby decyzja)
			for x in _scrolls:
				if x != s:
					var tw := create_tween()
					tw.tween_interval(REJECT_AFTER_S)
					tw.tween_callback(x.play.bind(&"scroll_reject"))


func _on_chosen(id: String) -> void:
	if state != St.OPEN:
		return
	state = St.PICK
	_t = 0.0
	var nm := ""
	for o: Dictionary in _opts:
		if str(o["id"]) == id:
			nm = str(o["name"])
	_sub.text = tr("UI_YEARS_PREVIEW_SEALED_FMT").format({"name": nm})
	for s in _scrolls:
		s.interactive = false
		if s.role == id and not Settings.reduce_motion:
			_pending = s
			_pending_t = 0.0
	_tick_pending(0.0)
	AudioHub.play("ui_click")
	if Settings.reduce_motion:
		for s in _scrolls:
			s.visible = false


## Pieczęć dopiero, gdy wybrany papirus stoi w pozie (nie w trakcie `scroll_hover_in`/`_out`) – inaczej taśma
## `scroll_pick` startowałaby z przeskokiem z połowy ruchu najechania.
func _tick_pending(delta: float) -> void:
	if _pending == null:
		return
	_pending_t += delta
	var a := _pending.anim()
	if (a == &"scroll_hover_in" or a == &"scroll_hover_out") and _pending_t < SETTLE_MAX_S:
		return
	_pending.play(&"scroll_pick", &"scroll_pick_over")
	_pending = null


func _unhandled_key_input(e: InputEvent) -> void:
	if state != St.OPEN:
		return
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var i := [KEY_1, KEY_2, KEY_3].find(k.keycode)
	if i >= 0 and i < _scrolls.size():
		get_viewport().set_input_as_handled()
		_scrolls[i].press()


# --- układ i ruch ---

func _layout(delta: float) -> void:
	var f := _field.size
	var rm := Settings.reduce_motion
	var top := roundf((f.y - 1080.0) * 0.5)
	var cx := roundf(f.x * 0.5)
	var n := _scrolls.size()
	var anchor: Array = UiAssets.entry(ReelScroll.SF_ID).get("anchor", [74, 0])
	for i in n:
		var s := _scrolls[i]
		var x := cx + (float(i) - float(n - 1) * 0.5) * SPACING
		s.position = Vector2(roundf(x - float(anchor[0]) * ReelScroll.LP), top + SCROLLS_Y)
	# przenikanie: wejście nagłówka i przyciemnienia, wyjście przed powrotem do wejścia
	var a := 1.0
	match state:
		St.IN:
			a = clampf(_t / (RM_FADE_S if rm else IN_S), 0.0, 1.0)
		St.PICK:
			a = 1.0 - clampf((_t - (REPLAY_S - FADE_S)) / FADE_S, 0.0, 1.0)
	_box.modulate.a = a if state == St.PICK else 1.0
	_head.modulate.a = a
	_dim.modulate.a = a if state == St.IN else 1.0
	# licznik lat: bije od 0 do `years` (całe liczby, z wyhamowaniem), po zatrzymaniu pauza i błysk cienia
	var shown := years
	if state == St.IN and not rm:
		var p := clampf((_t - COUNT_DELAY_S) / COUNT_S, 0.0, 1.0)
		shown = clampi(int(floor(float(years) * (1.0 - (1.0 - p) * (1.0 - p)))), 0, years)
	if shown != _shown_n:
		if shown == years and _shown_n >= 0 and not rm:
			_wait_flash = 0.0
		_shown_n = shown
		_title.text = tr("UI_YEARS_PREVIEW_TITLE_FMT").format({"n": shown})
	if _wait_flash >= 0.0:
		_wait_flash += delta
		if _wait_flash >= FLASH_WAIT_S:
			_flash = _wait_flash - FLASH_WAIT_S
			_wait_flash = -1.0
			AudioHub.play("ui_click")
	elif _flash >= 0.0:
		_flash += delta
	if _flash >= 0.0:
		var step := _flash_step(_flash)
		var peak_at := FLASH_IN_STEP_S * float(_flash_ramp().size() - 2)
		var peak := _flash >= peak_at and _flash < peak_at + STAMP_S
		_set_flash_look(maxi(step, 0), peak)
		if _flash >= _flash_total():
			_flash = -1.0
			_set_flash_look(0, false)
	_head.reset_size()
	_head.size.x = f.x
	_head.position = Vector2(0, top + HEAD_Y)
	if not rm and state == St.IN:
		_head.position.y -= roundf(16.0 * (1.0 - a))
	_hint.position = Vector2(0, top + 1080.0 - 44.0)
	_hint.size = Vector2(f.x, 24)


func _draw_dim() -> void:
	var r := Rect2(Vector2.ZERO, _dim.size)
	_dim.draw_rect(r, Color(Pal.VOID_DEEP, DIM_A))
	for k in 3:  # ciemniejsze pasy przy górnej i dolnej krawędzi (schodki, bez gradientu)
		var h := 22.0
		var c := Color(Pal.VOID_DEEP, 0.15 * float(3 - k))
		_dim.draw_rect(Rect2(0, float(k) * h, r.size.x, h), c)
		_dim.draw_rect(Rect2(0, r.size.y - float(k + 1) * h, r.size.x, h), c)
