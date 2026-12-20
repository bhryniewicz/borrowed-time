# PanelTabButton – przycisk zakładki w łuku prawego panelu v6 (17.12.2026, prośba autora: 3 przyciski pod rzędem
# Krew / Dusze / Gniazda). Łuk jest w grafice ramy (`tab_*` w side-panel-slots.json); przycisk rysuje w nim ikonę
# z manifestu, a pod łukiem tabliczkę z napisem (Silkscreen 16, WIELKIE). Tylko tokeny Pal, obrys `ink`, bez
# gradientów i zaokrągleń; cień tabliczki twardy 4 px `ink`.
# 18.12.2026 (prośba autora: „bardziej fancy, malowane jak ofiary”): ikony to malowane sprite'y 32×36 ×2 (Nearest)
# `panel_tab_<id>[_lit|_off|_ready|_ready_lit]` z art/v3/gen_panel_tab_icons.py (placeholder do ComfyUI) zamiast
# siatek 16×16 w kodzie.
# Stany: zwykły (napis `bone-shade`), najechany / fokus (napis `bone`, ikona `_lit`, ramka tabliczki `flesh-dark`,
# ikona 2 px w górę), wciśnięty (całość 2 px w dół, ikona `_lit`), nieaktywny (napis `flesh-dark`, ikona `_off`),
# `marked` – romb `bone` przy ikonie (jest coś nowego); Alembik z `marked` – ikona `_ready` (komora gotowa: płyn,
# bąble, iskry). „Ogranicz ruch” – bez przesunięć.
# 18.12.2026 (punkt C, SidePanelJ4.LAYOUT_C): tabliczka wpuszczona w podstawę łuku (PLAQUE_C_W × PLAQUE_C_H, dół
# PLAQUE_C_IN nad dołem łuku), ikona wyżej (ICON_DY_C) – przycisk nie wychodzi pod łuk, pas pod łukami wolny.
# 18.12.2026 (autor: „mają być niżej, tej samej wielkości, wyśrodkowane i bez napisów pod”): SHOW_LABEL = false –
# bez tabliczki i napisu (nazwa tylko w podpowiedzi PanelTabs; `text` zostaje, rysowany przezroczyście); środek
# ikony = środek prostokątnej części światła łuku (nasada–podstawa) z ramy (`_tab_icon_c` w side-panel-slots.json,
# gen_side_panel_v6.py TAB_ICON_C; brak → środek slotu). Ikony mają wspólny prostokąt niepustych pikseli
# wyśrodkowany na płótnie (gen_panel_tab_icons.py FIT_BOX), więc środek płótna = środek ikony.
# Przy SHOW_LABEL = true – dawny układ.
# 18.12.2026 (autor: „nie mamy aktywnego taba”): stan AKTYWNY (`active`, ustawia PanelTabs dla otwartej zakładki) –
# wnętrze łuku rozświetlone ciepłym żarem od dołu (SoftLight na warstwie BLEND_MODE_ADD za ikoną, przycięte do
# kształtu ostrołuku), ikona `_lit` na stałe, bez ruchu; aktywny + najechany – żar jaśniejszy i ikona 2 px w górę.
# 19.12.2026 (autor: żar podobał się, ale kolor „poza naszymi kolorami”; „taki jak światła przywołania Maszyny,
# wszystkie w jednym kolorze”; bez tooltipa): stan AKTYWNY = światło z góry w łuku jak promień przywołania (shader
# tab_light: miękka kolumna, smugi w dół, pył, plama na parapecie, oddech GLOW_BREATH_S), JEDEN kolor dla wszystkich
# zakładek – barwy promienia Wyroku z MachineSummonFx.colors_for(&"verdict") (`alarm` płaszcz, `scab` poświata),
# bez rozbielania w `bone`. Kształt przycięty do ostrołuku (równoboczny, szpic = wierzch slotu, oś = środek ikony).
# Najechana aktywna – światło mocniejsze. „Ogranicz ruch” – bez oddechu i ruchu smug.
# `dimmed` (inna zakładka otwarta) zostaje jako stan (testy), ale ikona bez przyciemniania (modulate dawał kolory
# spoza palety). Bez tooltipów (PanelTabs ich nie ustawia).
# 20.12.2026 (nowy schemat): `fresh` – w zakładce czeka coś nowego (MASZYNY: zdobyty, nieobejrzany schemat) – to
# samo światło z góry w łuku, ale BIAŁO-KOŚCIANE (barwy promienia Próby, MachineSummonFx.colors_for(&"trial")),
# słabsze i z wyraźniejszym oddechem – inne niż czerwone światło AKTYWNEJ zakładki (aktywna ma pierwszeństwo).
class_name PanelTabButton
extends Button

const PX := 2  # skala ikony (pixel art, Nearest)
const ICON_SIZE := Vector2i(32, 36)  # rozmiar pliku ikony (placeholder, gdy brak)
const ICON_DY := 8  # środek ikony poniżej środka łuku (szpic u góry)
const PLAQUE_H := 32
const PLAQUE_W := 100
const PLAQUE_GAP := 4  # tabliczka pod łukiem
const SHADOW := 4
const PLAQUE_C_W := 96
const PLAQUE_C_H := 28
const PLAQUE_C_IN := 4  # dół tabliczki nad dołem łuku
const ICON_DY_C := -6  # środek ikony nad środkiem części łuku nad tabliczką
const MOVE := 2
## tabliczka z napisem pod ikoną (false – sama ikona, prośba autora 18.12.2026)
const SHOW_LABEL := false
## zakładka, która przy `marked` pokazuje wariant `_ready`
const READY_TABS: Array[StringName] = [&"alembic"]
const LIGHT_SHADER := preload("res://shaders/tab_light.gdshader")
## światło aktywnej zakładki: jasność, jasność przy najechaniu, oddech, poszerzenie prostokąta poza łuk
const GLOW_POWER := 0.9
const GLOW_POWER_HOVER := 1.35
const GLOW_BREATH_S := 2.4
const GLOW_BREATH := 0.12
const GLOW_PAD := 3.0
## światło „nowe” (fresh): jasność, oddech
const FRESH_POWER := 0.75
const FRESH_BREATH := 0.35

var tab: StringName = &""
## łuk (wnętrze) w układzie przycisku – ustawia PanelTabs
var arch := Rect2()
## coś nowego (romb przy ikonie)
var marked := false:
	set(v):
		if marked != v:
			marked = v
			queue_redraw()

## otwarta zakładka (czerwony ostrołuk w łuku) – ustawia PanelTabs
var active := false:
	set(v):
		if active != v:
			active = v
			_update_glow()
			queue_redraw()
## w zakładce czeka coś nowego (białe światło w łuku) – ustawia PanelTabs
var fresh := false:
	set(v):
		if fresh != v:
			fresh = v
			_update_glow()
			queue_redraw()
## inna zakładka otwarta (stan bez osobnego wyglądu – patrz nagłówek)
var dimmed := false:
	set(v):
		if dimmed != v:
			dimmed = v
			queue_redraw()

var _label: Label
var _glow: ColorRect
var _t := 0.0
## środek ikony w układzie przycisku (bez tabliczki)
var _icon_c := Vector2()


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var empty := StyleBoxEmpty.new()
	for st: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(st, empty)
	tooltip_text = ""
	for sig: Signal in [mouse_entered, mouse_exited, button_down, button_up]:
		sig.connect(_redraw_all)
	# światło aktywnej zakładki – za ikoną (show_behind_parent), addytywnie (shader)
	_glow = ColorRect.new()
	_glow.name = "Glow"
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.show_behind_parent = true
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glow.color = Color.WHITE
	var m := ShaderMaterial.new()
	m.shader = LIGHT_SHADER
	var c: Dictionary = MachineSummonFx.colors_for(&"verdict")  # jeden kolor dla wszystkich zakładek
	m.set_shader_parameter(&"mantle", c["mantle"])
	m.set_shader_parameter(&"deep", c["deep"])
	m.set_shader_parameter(&"breath_s", GLOW_BREATH_S)
	_glow.material = m
	_glow.visible = false
	add_child(_glow)
	set_process(false)


func _redraw_all() -> void:
	queue_redraw()
	_update_glow()


func _process(delta: float) -> void:
	if Settings.reduce_motion:
		_update_glow()
		return
	_t += delta
	(_glow.material as ShaderMaterial).set_shader_parameter(&"t", _t)


## Widoczność, jasność i geometria światła; oddech i smugi tylko bez „Ogranicz ruch”.
func _update_glow() -> void:
	if _glow == null:
		return
	var on := (active or fresh) and not disabled
	_glow.visible = on
	var still := Settings.reduce_motion
	set_process(on and not still)
	if not on:
		return
	var mode := get_draw_mode()
	var hover := mode == DRAW_HOVER or mode == DRAW_HOVER_PRESSED
	var axis := _icon_c.x if not SHOW_LABEL else arch.get_center().x
	var hw := arch.size.x * 0.5
	_glow.position = Vector2(axis - hw - GLOW_PAD, arch.position.y)
	_glow.size = Vector2((hw + GLOW_PAD) * 2.0, arch.size.y)
	var m := _glow.material as ShaderMaterial
	var c: Dictionary = MachineSummonFx.colors_for(&"verdict" if active else &"trial")
	m.set_shader_parameter(&"mantle", c["mantle"])
	m.set_shader_parameter(&"deep", c["deep"])
	m.set_shader_parameter(&"px_size", _glow.size)
	m.set_shader_parameter(&"axis_x", hw + GLOW_PAD)
	m.set_shader_parameter(&"half_w", hw)
	m.set_shader_parameter(&"apex_y", 0.0)
	m.set_shader_parameter(&"spring_y", hw * 2.0 * 0.8660254)  # ostrołuk równoboczny (zmierzony z ramy)
	m.set_shader_parameter(&"floor_y", arch.size.y - 2.0)
	if active:
		m.set_shader_parameter(&"power", GLOW_POWER_HOVER if hover else GLOW_POWER)
		m.set_shader_parameter(&"breath", 0.0 if still else GLOW_BREATH)
	else:
		m.set_shader_parameter(&"power", FRESH_POWER * (1.3 if hover else 1.0))
		m.set_shader_parameter(&"breath", 0.0 if still else FRESH_BREATH)
	if still:
		_t = 0.0
		m.set_shader_parameter(&"t", 0.0)


## `id` – zakładka (ikona), `key` – klucz napisu, `arch_rect` – łuk w układzie rodzica; przycisk obejmuje łuk
## i tabliczkę pod nim.
func setup(id: StringName, key: String, arch_rect: Rect2) -> void:
	tab = id
	name = "Tab_%s" % String(id)
	if not SHOW_LABEL:
		position = arch_rect.position
		size = arch_rect.size
		arch = Rect2(Vector2.ZERO, arch_rect.size)
		_icon_c = arch.get_center()
		var centers: Variant = SidePanelSlots.meta("_tab_icon_c", {})
		for t: Array in PanelTabs.TABS:
			if t[0] == id and centers is Dictionary and (centers as Dictionary).has(str(t[3])):
				var c: Array = (centers as Dictionary)[str(t[3])]
				_icon_c = Vector2(float(c[0]), float(c[1])) - position
		text = tr(key)  # testy i czytniki widzą nazwę; Button rysuje ją przezroczyście
		for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color",
				&"font_disabled_color", &"font_focus_color"]:
			add_theme_color_override(c, Color(Pal.VOID, 0.0))
		queue_redraw()
		return
	var pw := maxf(PLAQUE_C_W if SidePanelJ4.LAYOUT_C else PLAQUE_W, arch_rect.size.x)
	var left := minf(arch_rect.position.x, arch_rect.get_center().x - pw * 0.5)
	position = Vector2(roundf(left), arch_rect.position.y)
	var below := float(SHADOW) if SidePanelJ4.LAYOUT_C else float(PLAQUE_GAP + PLAQUE_H + SHADOW)
	size = Vector2(roundf(maxf(pw, arch_rect.size.x)), arch_rect.size.y + below)
	arch = Rect2(arch_rect.position - position, arch_rect.size)
	if _label == null:
		_label = UiBits.label("", &"LabelLabel")
		_label.uppercase = true
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.add_theme_color_override(&"font_shadow_color", Pal.INK)
		_label.add_theme_constant_override(&"shadow_offset_x", 2)
		_label.add_theme_constant_override(&"shadow_offset_y", 2)
		add_child(_label)
	_label.text = tr(key)
	text = _label.text  # testy i czytniki widzą napis; Button rysuje go przezroczyście
	for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color",
			&"font_disabled_color", &"font_focus_color"]:
		add_theme_color_override(c, Color(Pal.VOID, 0.0))
	queue_redraw()


func plaque_rect() -> Rect2:
	if SidePanelJ4.LAYOUT_C:
		return Rect2(Vector2(roundf(arch.get_center().x - PLAQUE_C_W * 0.5),
			arch.end.y - PLAQUE_C_IN - PLAQUE_C_H), Vector2(PLAQUE_C_W, PLAQUE_C_H))
	var w := float(PLAQUE_W)
	return Rect2(Vector2(roundf(arch.get_center().x - w * 0.5), arch.end.y + PLAQUE_GAP), Vector2(w, PLAQUE_H))


func _draw() -> void:
	var mode := get_draw_mode()
	var still := Settings.reduce_motion
	var lit := not disabled and (mode != DRAW_NORMAL or has_focus())
	var down := float(MOVE) if (mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED) and not still else 0.0
	var lift := -float(MOVE) if mode == DRAW_HOVER and not still else 0.0
	lit = lit or (active and not disabled)
	_update_glow()  # stan najechania / blokady znany dopiero tutaj
	# ikona w łuku (środek nieco poniżej środka łuku – szpic u góry), skala całkowita
	var tex := UiAssets.texture(icon_id(lit or down != 0.0), ICON_SIZE)
	var isz := tex.get_size() * PX
	var cx := arch.get_center().x
	var cy := arch.get_center().y + ICON_DY
	if not SHOW_LABEL:  # środek prostokątnej części światła łuku
		cx = _icon_c.x
		cy = _icon_c.y
	elif SidePanelJ4.LAYOUT_C:  # środek części łuku nad tabliczką
		cy = (arch.position.y + plaque_rect().position.y) * 0.5 + ICON_DY_C
	var o := Vector2(roundf(cx - isz.x * 0.5), roundf(cy - isz.y * 0.5)) + Vector2(0, lift + down)
	draw_texture_rect(tex, Rect2(o, isz), false)
	if not SHOW_LABEL:
		if marked and not disabled:
			_draw_mark(o, isz)
		return
	# tabliczka: cień 4 ink, obrys void 1, ramka ink 2, linia wewn. 1 (panel / flesh-dark), wnętrze void-2
	var p := plaque_rect()
	p.position.y += down
	draw_rect(Rect2(p.position + Vector2(SHADOW, SHADOW) - Vector2(0, down), p.size), Pal.INK)
	draw_rect(p, Pal.VOID)
	draw_rect(p.grow(-1), Pal.INK)
	draw_rect(p.grow(-3), Pal.FLESH_DARK if lit else Pal.PANEL)
	draw_rect(p.grow(-4), Pal.VOID_2)
	if marked and not disabled:
		_draw_mark(o, isz)
	if _label != null:
		_label.position = p.position
		_label.size = p.size
		_label.add_theme_color_override(&"font_color", Pal.FLESH_DARK if disabled else (Pal.BONE if lit
			else Pal.BONE_SHADE))


## Romb `bone` przy prawym-górnym rogu ikony (jest coś nowego).
func _draw_mark(o: Vector2, isz: Vector2) -> void:
	var c := o + Vector2(isz.x - 2, 6)
	var pts := PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)])
	draw_colored_polygon(pts, Pal.BONE)


## Id ikony w manifeście dla bieżącego stanu (`lit` – najechany / wciśnięty / fokus; aktywna zakładka zawsze `_lit`).
func icon_id(lit: bool) -> StringName:
	var base := "panel_tab_%s" % String(tab)
	if disabled:
		return StringName(base + "_off")
	if marked and READY_TABS.has(tab):
		base += "_ready"
	return StringName(base + "_lit") if lit or active else StringName(base)
# PanelTabs – trzy zakładki pod licznikami prawego panelu v6 (17.12.2026, prośba autora): MACHINES · SHOP · ALEMBIC
# (trzeci łuk – slot ramy `tab_soon` – był zaślepką SOON; od 17.12 Alembik, AlembicTabScreen).
# Przyciski (PanelTabButton) leżą w trzech łukach ramy (sloty `tab_machines`, `tab_shop`, `tab_soon` z
# art/v3/gen_side_panel_v6.py). Klik:
# - MACHINES (17.12.2026 – nowy MachinesScreen zamiast starego Warsztatu `open_build`), SHOP, ALEMBIC → ekran-zakładka
#   UI (bez akcji GameAPI – nic nie zmienia w stanie gry, czas płynie jak w Warsztacie,
#   D237): scena z SCREENS instancjonowana tutaj na JEDYNEJ warstwie zakładek (CanvasLayer 2 – nad Piwnicą, pod
#   przejściem i samouczkiem; ekran zakładki nie tworzy własnej), przejście z TransitionLayer (`tab_<id>`) przy
#   otwarciu i zamknięciu.
# Kontrakt sceny zakładki (18.12.2026 – jeden dla MASZYN, SKLEPU i ALEMBIKU): korzeń `Control`, rysuje pole gry
# (x 0 … 1920 − SidePanelJ4.frame_width(), prawy panel zostaje widoczny i klikalny – przyciski zakładek przełączają),
# `signal close_requested` (‹ BACK albo Esc – ekran sam łapie `ui_cancel` w `_input` i tylko prosi; zwalnia go
# host), opcjonalnie `setup(args: Dictionary)` (przed dodaniem do drzewa, args `{"tab": id}` + args z `open`),
# opcjonalnie `signal tab_requested(id, args)` – przełącz na inną zakładkę (MASZYNY → ZDOBĄDŹ SCHEMAT → sklep
# `{"tab": "schematics"}`).
# Nie otwiera się (przycisk wyłączony), gdy trwa inny ekran gry (`Run.screen()`), nakładka Lat (`GameAPI.overlay()`)
# albo wybór w automacie (bonus, papirusy Ocalonego – `Run.reels`); otwarta zamyka się, gdy któryś z nich się zacznie.
# Zamyka: `close_requested`, otwarcie ekranu gry (`screen_opened`), wybór w automacie, nowe życie i koniec życia.
# Pod otwartą zakładką klawisz M (Maszyna pod kursorem w Piwnicy) nie działa. Ekran sam czyta stan i woła tylko
