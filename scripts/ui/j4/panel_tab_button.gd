# PanelTabButton – przycisk zakładki w łuku prawego panelu v6 (17.12.2026, prośba autora: 3 przyciski pod rzędem
# Krew / Dusze / Gniazda). Łuk jest w grafice ramy (`tab_*` w side-panel-slots.json); przycisk rysuje w nim ikonę
# z manifestu, a pod łukiem tabliczkę z napisem (Silkscreen 16, WIELKIE). Tylko tokeny Pal, obrys `ink`, bez
# gradientów i zaokrągleń; cień tabliczki twardy 4 px `ink`.
# 18.12.2026 (prośba autora: „bardziej fancy, malowane jak ofiary”): ikony to malowane sprite'y 32×36 ×2 (Nearest)
# `panel_tab_<id>[_lit|_off|_ready|_ready_lit]` z art/v3/gen_panel_tab_icons.py (placeholder do ComfyUI) zamiast
# siatek 16×16 w kodzie.
# Stany: zwykły (napis `bone-shade`), najechany / fokus (napis `bone`, ikona `_lit`, ramka tabliczki `flesh-dark`,
# ikona 2 px w górę), wciśnięty (całość 2 px w dół, ikona `_lit`), nieaktywny (napis `flesh-dark`, ikona `_off`),
# Alembik z `marked` – ikona `_ready` (komora gotowa: płyn, bąble, iskry); romb `bone` przy ikonie usunięty
# (autor 22.12.2026). „Ogranicz ruch” – bez przesunięć.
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
# 24.12.2026 (autor: „te tła na tabach wypadają”): `fresh` świeci wyłącznie IKONĄ (TabSignal), dla wszystkich trzech
# zakładek, każda w swoim kolorze; światło w łuku (shader tab_light) usunięte.
# 22.12.2026 (autor: „3 ikony… wszystkie jednokolorowe, ciemnoszare”): ikony 64×72 ×1 z arkuszy generatora
# (art/v3/gen_panel_tab_mono.py) – szarości palety z ciemnym konturem; `_lit` (najechana) rozjaśniona kością.
# Najechanie: tylko ikona `_lit`, bez unoszenia.
# 24.12.2026 (autor: „te wszystkie obrysy niedobrze wyglądają”; „kolory jak przy sygnale, tylko bez animacji”): OTWARTA
# zakładka = ikona w kolorze swojego sygnału, nieruchoma, ze słabą stałą poświatą (TabSignal, `open`); CZEKA = ten sam
# kolor, pulsująca poświata i ruch. Otwarta wygrywa z sygnałem. Pozostałe zakładki (`dimmed`): wnęka w cieniu, `_dim`.
class_name PanelTabButton
extends Button

const PX := 2  # skala grafiki wnęki (pixel art, Nearest)
const ICON_PX := 1  # skala ikony
const ICON_SIZE := Vector2i(64, 72)  # rozmiar pliku ikony (placeholder, gdy brak)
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
## cień wnęki (`_recess`): płótno i środek ikony na nim (px pliku)
const ART_SIZE := Vector2i(48, 90)
const ART_ICON := Vector2(24, 56)

var tab: StringName = &""
## łuk (wnętrze) w układzie przycisku – ustawia PanelTabs
var arch := Rect2()
## coś gotowego (READY_TABS: ikona `_ready`)
var marked := false:
	set(v):
		if marked != v:
			marked = v
			queue_redraw()

## otwarta zakładka (ikona w kolorze sygnału, nieruchoma) – ustawia PanelTabs
var active := false:
	set(v):
		if active != v:
			active = v
			queue_redraw()
## w zakładce czeka coś nowego (świeci ikona – TabSignal) – ustawia PanelTabs
var fresh := false:
	set(v):
		if fresh != v:
			fresh = v
			queue_redraw()
## inna zakładka otwarta (wnęka w cieniu, ikona `_dim`)
var dimmed := false:
	set(v):
		if dimmed != v:
			dimmed = v
			_update_recess()
			queue_redraw()

var _label: Label
var _back: TextureRect  # cień wnęki nieaktywnej zakładki
var _signal: TabSignal  # ikona, gdy `fresh` albo otwarta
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
	_back = TextureRect.new()
	_back.name = "Recess"
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_back.size = Vector2(ART_SIZE * PX)
	_back.show_behind_parent = true
	_back.visible = false
	add_child(_back)
	_signal = TabSignal.new()
	add_child(_signal)


func _redraw_all() -> void:
	queue_redraw()
	_update_recess()


## Cień wnęki, gdy otwarta jest inna zakładka.
func _update_recess() -> void:
	if _back == null or tab == &"":
		return
	_back.visible = dimmed and not disabled
	if _back.visible:
		_back.texture = UiAssets.texture(StringName("panel_tab_%s_recess" % tab), ART_SIZE)
		_back.position = (_icon_c if not SHOW_LABEL else arch.get_center()) - ART_ICON * PX


## Środek ikony (układ przycisku) – cel lotu zdobyczy.
func icon_center() -> Vector2:
	return _icon_c if not SHOW_LABEL else arch.get_center()


## Zdobycz wpadła do zakładki: ikona podskakuje i od razu zaczyna świecić (także przy chwilowo zablokowanej).
func announce() -> void:
	fresh = true
	_signal.hop()
	queue_redraw()


## `id` – zakładka (ikona), `key` – klucz napisu, `arch_rect` – łuk w układzie rodzica; przycisk obejmuje łuk
## i tabliczkę pod nim.
func setup(id: StringName, key: String, arch_rect: Rect2) -> void:
	tab = id
	_signal.tab = id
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
	lit = lit or (active and not disabled)
	_update_recess()  # stan najechania / blokady znany dopiero tutaj
	# ikona w łuku (środek nieco poniżej środka łuku – szpic u góry), skala całkowita
	var open := active and not disabled and not _signal.hopping()
	var sig := (fresh and not disabled) or open or _signal.hopping()
	var icon := icon_id(lit or down != 0.0)
	if sig:  # sygnał świeci tak samo przy innej otwartej (`_dim`) i zablokowanej (`_off`) zakładce
		icon = StringName(String(icon).trim_suffix("_dim").trim_suffix("_off"))
	var tex := UiAssets.texture(icon, ICON_SIZE)
	var isz := tex.get_size() * ICON_PX
	var cx := arch.get_center().x
	var cy := arch.get_center().y + ICON_DY
	if not SHOW_LABEL:  # środek prostokątnej części światła łuku
		cx = _icon_c.x
		cy = _icon_c.y
	elif SidePanelJ4.LAYOUT_C:  # środek części łuku nad tabliczką
		cy = (arch.position.y + plaque_rect().position.y) * 0.5 + ICON_DY_C
	var o := Vector2(roundf(cx - isz.x * 0.5), roundf(cy - isz.y * 0.5)) + Vector2(0, down)
	if sig:
		_signal.place(tex, o, open)
	else:
		_signal.visible = false
		draw_texture_rect(tex, Rect2(o, isz), false)
	if not SHOW_LABEL:
		return
	# tabliczka: cień 4 ink, obrys void 1, ramka ink 2, linia wewn. 1 (panel / flesh-dark), wnętrze void-2
	var p := plaque_rect()
	p.position.y += down
	draw_rect(Rect2(p.position + Vector2(SHADOW, SHADOW) - Vector2(0, down), p.size), Pal.INK)
	draw_rect(p, Pal.VOID)
	draw_rect(p.grow(-1), Pal.INK)
	draw_rect(p.grow(-3), Pal.FLESH_DARK if lit else Pal.PANEL)
	draw_rect(p.grow(-4), Pal.VOID_2)
	if _label != null:
		_label.position = p.position
		_label.size = p.size
		_label.add_theme_color_override(&"font_color", Pal.FLESH_DARK if disabled else (Pal.BONE if lit
			else Pal.BONE_SHADE))


## Id ikony w manifeście dla bieżącego stanu (`lit` – najechany / wciśnięty / fokus);
## otwarta zakładka – zwykła, koloruje ją TabSignal.
func icon_id(lit: bool) -> StringName:
	var base := "panel_tab_%s" % String(tab)
	if disabled:
		return StringName(base + "_off")
	if active:
		return StringName(base)
	if marked and READY_TABS.has(tab):
		base += "_ready"
	if lit:
		return StringName(base + "_lit")
	return StringName(base + "_dim") if dimmed else StringName(base)
