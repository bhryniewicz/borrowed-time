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
# Nie otwiera się (przycisk wyłączony), gdy trwa inny ekran gry (`Run.screen()`), wybór Kajdan (`GameAPI.overlay()`)
# albo wybór w automacie (bonus, papirusy Ocalonego – `Run.reels`); otwarta zamyka się, gdy któryś z nich się zacznie.
# Zamyka: `close_requested`, otwarcie ekranu gry (`screen_opened`), wybór w automacie, nowe życie i koniec życia.
# Pod otwartą zakładką klawisz M (Maszyna pod kursorem w Piwnicy) nie działa. Ekran sam czyta stan i woła tylko
# GameAPI.decide – nie rusza Hourglass.
# 18.12.2026 (autor: „nie mamy aktywnego taba”): przycisk otwartej zakładki w stanie AKTYWNYM (wygląd: PanelTabButton
# `active` / `style`), pozostałe przygaszone (`dimmed`); klik w aktywną zakładkę ją zamyka (wcześniej nic nie robił).
# Panel z przyciskami zostaje widoczny obok każdej otwartej zakładki (ekran zakładki kończy się na krawędzi ramy).
class_name PanelTabs
extends Control

signal tab_opened(id: StringName)
signal tab_closed(id: StringName)

## [id, klucz napisu, klucz podpowiedzi, slot ramy]
const TABS := [
	[&"machines", "UI_PANEL_TAB_MACHINES", "UI_PANEL_TAB_MACHINES_TIP", "tab_machines"],
	[&"shop", "UI_PANEL_TAB_SHOP", "UI_PANEL_TAB_SHOP_TIP", "tab_shop"],
	[&"alembic", "UI_PANEL_TAB_ALEMBIC", "UI_PANEL_TAB_ALEMBIC_TIP", "tab_soon"],
]
## zakładki-ekrany UI
const SCREENS := {
	&"machines": "res://scenes/screens/machines/machines_screen.tscn",
	&"shop": "res://scenes/screens/shop/shop_screen.tscn",
	&"alembic": "res://scenes/screens/alembic_tab/alembic_tab_screen.tscn",
}
const LAYER := 2
## Znaczniki przycisków zależą też od piasku (koszt budowy w czasie) – rzadki zegar obok zdarzeń EventBus.
const RARE_S := 1.0
## Cele samouczka wskazujące budowę (karta BUILD starego panelu jest schowana przy automacie) → przycisk MACHINES.
const MACHINES_HINTS: Array[String] = ["cat_build", "build_button", "tab_build"]

## otwarta zakładka-ekran (&"" – żadna; MACHINES liczy się jako ekran gry `build`)
var open_tab: StringName = &""

## żywe instancje – odczyt `is_open()` (TutorialHint chowa ramkę pod otwartą zakładką)
static var _live: Array[PanelTabs] = []

var _buttons: Dictionary = {}
var _layer: CanvasLayer
var _screen: Control
var _t := 0.0
var _dirty := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for t: Array in TABS:
		if not SidePanelSlots.has(t[3]):
			continue
		var b := PanelTabButton.new()
		add_child(b)
		b.setup(t[0], t[1], SidePanelSlots.rect(t[3]))
		b.pressed.connect(_on_pressed.bind(t[0]))
		_buttons[t[0]] = b
	if _buttons.has(&"machines"):
		for h: String in MACHINES_HINTS:
			TutorialHint.tag(_buttons[&"machines"], h)
	_layer = CanvasLayer.new()
	_layer.name = "TabLayer"
	_layer.layer = LAYER
	add_child(_layer)
	EventBus.screen_opened.connect(func(_p: Dictionary) -> void: close())
	EventBus.life_started.connect(func(_p: Dictionary) -> void: close())
	EventBus.life_ended.connect(func(_p: Dictionary) -> void: close())
	for sig: StringName in [&"reels_spun", &"reels_bonus_spun", &"pause_changed"]:
		if EventBus.has_signal(sig):
			EventBus.connect(sig, _on_block_check)
	TabBits.watch(_on_state)
	refresh()


func _enter_tree() -> void:
	if not _live.has(self):
		_live.append(self)


func _exit_tree() -> void:
	_live.erase(self)


## Czy jakakolwiek zakładka-ekran (MACHINES/SHOP/ALEMBIC) jest otwarta. Zakładki nie emitują `screen_opened`
## (host zamyka je przy `screen_opened`), więc inne UI pytają tutaj.
static func is_open() -> bool:
	for t: PanelTabs in _live:
		if is_instance_valid(t) and t._screen != null and is_instance_valid(t._screen):
			return true
	return false


func button(id: StringName) -> PanelTabButton:
	return _buttons.get(id, null) as PanelTabButton


## Czemu zakładki nie da się teraz otworzyć: inny ekran gry na stosie, wybór Kajdan, wybór w automacie (bonus,
## papirusy Ocalonego) albo brak życia. "" – można. Tylko odczyt stanu.
static func blocked() -> String:
	if not Run.is_alive:
		return "dead"
	if Run.screen() != &"":
		return "screen"
	if GameAPI.overlay() != &"":
		return "overlay"
	if Run.reels != null and (Run.reels.mode != ReelSystem.MODE_NORMAL or Run.reels.survivor_pending > 0):
		return "reels"
	return ""


## Otwiera zakładkę `id` (ekran UI); `args` trafiają do `setup` (np. `{"tab": "schematics"}` dla sklepu).
## Nic nie robi, gdy `blocked()` – inny ekran / nakładka / wybór ma pierwszeństwo.
func open(id: StringName, args := {}) -> void:
	if not SCREENS.has(id) or not ResourceLoader.exists(SCREENS[id]):
		return
	if blocked() != "":
		return
	if open_tab == id:
		return
	_free_screen()
	_transition(id)
	var node := (load(SCREENS[id]) as PackedScene).instantiate() as Control
	if node.has_method(&"setup"):
		var a := {"tab": String(id)}
		a.merge(args, true)
		node.call(&"setup", a)
	if node.has_signal(&"tab_requested"):  # ekran prosi o inną zakładkę (MASZYNY → sklep)
		node.connect(&"tab_requested", func(to: StringName, to_args: Dictionary) -> void: open(to, to_args))
	if node.has_signal(&"close_requested"):  # ‹ BACK / Esc – ekran prosi, host zamyka
		node.connect(&"close_requested", close)
	_layer.add_child(node)
	_screen = node
	open_tab = id
	refresh()
	tab_opened.emit(id)


## Klik w przycisk: otwarta zakładka – zamknij, inna – otwórz (przełącz).
func _on_pressed(id: StringName) -> void:
	if open_tab == id and _screen != null:
		close()
	else:
		open(id)


func close() -> void:
	if _screen == null:
		return
	var id := open_tab
	_transition(id)  # łapie jeszcze narysowany ekran zakładki
	_free_screen()
	refresh()
	tab_closed.emit(id)


func _free_screen() -> void:
	if _screen != null:
		if is_instance_valid(_screen) and not _screen.is_queued_for_deletion():
			_screen.queue_free()
		_screen = null
	open_tab = &""


func _transition(id: StringName) -> void:
	if TransitionLayer.instance != null and is_instance_valid(TransitionLayer.instance):
		TransitionLayer.instance.play_for("tab_%s" % String(id))


## Pod otwartą zakładką klawisz M Piwnicy (Maszyna pod kursorem, `Cellar._unhandled_input`) nie działa – zjadamy go
## tutaj (`_input` idzie przed `_unhandled_input`). Esc obsługuje sam ekran zakładki (`close_requested`).
func _input(e: InputEvent) -> void:
	if _screen == null or not is_instance_valid(_screen):
		return
	var k := e as InputEventKey
	if k != null and k.pressed and k.keycode == KEY_M:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = RARE_S
		_dirty = true
	if _dirty:
		_dirty = false
		refresh()


func _on_state(_p: Dictionary) -> void:
	_dirty = true


## Wybór w automacie / pauza (np. Koperta) – zakładka ustępuje.
func _on_block_check(_p: Dictionary) -> void:
	_dirty = true
	if _screen != null and blocked() != "":
		close.call_deferred()


## Stan przycisków: nieaktywny, dopóki scena zakładki nie istnieje albo `blocked()`; MACHINES – znacznik = jest
## Maszyna do zbudowania (`CellarPanel.build_json().alert`); ALEMBIC – komora gotowa do zebrania.
func refresh() -> void:
	var block := blocked() != "" and _screen == null
	var alive := Run.is_alive
	for t: Array in TABS:
		var b := button(t[0])
		if b == null:
			continue
		match t[0]:
			&"machines":
				b.disabled = block or not ResourceLoader.exists(SCREENS[&"machines"])
				b.marked = alive and bool(CellarPanel.build_json().get("alert", false))
				# nowy (nieobejrzany) schemat – białe światło w łuku (tylko odczyt stanu)
				b.fresh = alive and Run.schematics != null and not Run.schematics.new_ids.is_empty()
			&"alembic":  # znacznik = komora gotowa do zebrania
				b.disabled = block or not ResourceLoader.exists(SCREENS[&"alembic"])
				b.marked = alive and _any_enabled(&"alembic_collect")
			_:
				b.disabled = block or not ResourceLoader.exists(SCREENS.get(t[0], ""))
		b.tooltip_text = ""  # bez podpowiedzi (autor 19.12.2026: gracz ma wiedzieć sam)
		b.active = open_tab == t[0] and _screen != null
		b.dimmed = open_tab != &"" and not b.active


func _any_enabled(action: StringName) -> bool:
	for a: Dictionary in GameAPI.available_actions():
		if StringName(str(a.get("id", ""))) == action and bool(a.get("enabled", false)):
			return true
	return false
