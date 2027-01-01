# PanelTabs – trzy zakładki pod licznikami prawego panelu: MASZYNY · ALEMBIK · DZIENNIK (autor 28.12.2026: Sklep to
# wydarzenie na trasie i zakładki nie ma; Dziennik – statystyki i stwory, scripts/ui/journal/). Miejsce zakładki =
# kolejność w TABS; nazwy slotów ramy (`tab_shop`, `tab_soon`) są historyczne.
# 24.12.2026 (autor: kamienne tabliczki zamiast łuków): przyciski (PanelTabButton) stoją we wnęce między dwiema
# kolumnami (`panel_tab_bay`, sloty `tab_machines`, `tab_shop`, `tab_soon`, `_tab_bay` – art/v3/gen_side_panel_tabs.py);
# wnękę rysuje ten węzeł, więc na wyższym oknie i przy chowaniu zakładek (destylacja) pod nią jest gładki mur. Klik:
# - MASZYNY (jedyne wejście do Maszyn), ALEMBIK, DZIENNIK → ekran-zakładka
#   UI (bez akcji GameAPI – nic nie zmienia w stanie gry, czas płynie,
#   D237): scena z SCREENS instancjonowana tutaj na JEDYNEJ warstwie zakładek (CanvasLayer 2 – nad Piwnicą, pod
#   przejściem; ekran zakładki nie tworzy własnej), przejście z TransitionLayer (`tab_<id>`) przy
#   otwarciu i zamknięciu.
# Kontrakt sceny zakładki (jeden dla wszystkich, także dla Sklepu): korzeń `Control`, rysuje pole gry
# (x 0 … 1920 − SidePanelJ4.frame_width(), prawy panel zostaje widoczny i klikalny – przyciski zakładek przełączają),
# `signal close_requested` (‹ BACK albo Esc – ekran sam łapie `ui_cancel` w `_input` i tylko prosi; zwalnia go
# host), opcjonalnie `setup(args: Dictionary)` (przed dodaniem do drzewa, args `{"tab": id}` + args z `open`),
# opcjonalnie `signal tab_requested(id, args)` – przełącz na inną zakładkę.
# Nie otwiera się (przycisk wyłączony), gdy trwa inny ekran gry (`Run.screen()`), wybór Kajdan (`GameAPI.overlay()`)
# albo wybór w automacie (bonus, papirusy Ocalonego – `Run.reels`); otwarta zamyka się, gdy któryś z nich się zacznie.
# Zamyka: `close_requested`, otwarcie ekranu gry (`screen_opened`), wybór w automacie, nowe życie i koniec życia.
# Ekran sam czyta stan i woła tylko
# GameAPI.decide – nie rusza Hourglass.
# 18.12.2026 (autor: „nie mamy aktywnego taba”): przycisk otwartej zakładki w stanie AKTYWNYM (wygląd: PanelTabButton
# `active`), pozostałe przygaszone (`dimmed`); klik w aktywną zakładkę ją zamyka (wcześniej nic nie robił).
# 24.12.2026 (autor): sygnał „coś tu czeka” = tylko ikona (`fresh`, TabSignal): ALEMBIK – gotowe naczynie, MASZYNY –
# nieobejrzany schemat (`Run.schematics.new_ids`), DZIENNIK – odkryty stwór (`Meta.bestiary_new`, gasi go akcja
# `journal_seen` z ekranu Dziennika). Otwarcie zakładki gasi: „widziane” naczynia pamięta UI (`_seen_*`, do końca życia
# albo programu – w zapisie ich nie ma).
# Sklep = przystanek na trasie (SHOP, bez ikony): w fazie `shop` pętli piętra otwiera się sam w tym samym miejscu,
# a poza nią wcale. Wyjście: klik w pasek trasy
# (route/go_next.gd) i zawsze Esc – wszystkie wołają `leave_shop`. Panelu wtedy nie
# widać, więc gracz zakładek nie otworzy; otwarte z kodu – po nich wraca Sklep.
# Gdy gracz wskazuje gniazdo (nests/place_mode.gd), Sklep czeka z powrotem.
# Spotkanie (ENCOUNTER, faza `encounter`; 30.12.2026) – tak samo, ale zakładki są wtedy zamknięte (logika blokuje
# resztę akcji), a Esc otwiera menu pauzy. Menu pauzy leży pod warstwą zakładek, więc ta na ten czas znika.
# PEŁNY EKRAN (30.12.2026): ekran z metodą `full_screen() -> bool` zwracającą true sam rysuje cały ekran; PanelTabs
# chowa wtedy panel (`full_screen_changed`), pasek trasy przystanku staje na środku ekranu razem z podpowiedzią,
# zasobami i menu (RouteStop), a przejście to roleta zamiast kraty. Przy menu pauzy i po wyjściu panel wraca.
# Panel z przyciskami zostaje widoczny obok każdej innej zakładki (ekran zakładki kończy się na krawędzi ramy).
class_name PanelTabs
extends Control

signal tab_opened(id: StringName)
signal tab_closed(id: StringName)
signal full_screen_changed(on: bool)  # ekran zajmuje też miejsce panelu – SidePanelJ4 się chowa
signal place_requested(machine: StringName)  # MASZYNY: podbity druk – wskaż gniazdo (nests/_hub.gd)
signal move_requested(inst: int)  # MASZYNY: PRZENIEŚ stojącą

## [id, klucz napisu, klucz podpowiedzi, slot ramy]
const TABS := [
	[&"machines", "UI_PANEL_TAB_MACHINES", "UI_PANEL_TAB_MACHINES_TIP", "tab_machines"],
	[&"alembic", "UI_PANEL_TAB_ALEMBIC", "UI_PANEL_TAB_ALEMBIC_TIP", "tab_shop"],
	[&"journal", "UI_PANEL_TAB_JOURNAL", "UI_PANEL_TAB_JOURNAL_TIP", "tab_soon"],
]
## ekran przystanku trasy – jest w SCREENS, ale nie ma zakładki
const SHOP: StringName = &"shop"
const ENCOUNTER: StringName = &"encounter"
## ekrany UI na warstwie zakładek
const SCREENS := {
	&"machines": "res://scenes/screens/machines/machines_screen.tscn",
	&"shop": "res://scenes/screens/shop/shop_screen.tscn",
	&"encounter": "res://scenes/screens/encounter/encounter_screen.tscn",
	&"alembic": "res://scenes/screens/alembic_tab/alembic_tab_screen.tscn",
	&"journal": "res://scenes/screens/journal/journal_screen.tscn",
}
const LAYER := 2
const PLACE := preload("res://scripts/ui/nests/place_mode.gd")
const ROUTE_STOP := preload("res://scripts/ui/route/route_stop.gd")  # pasek trasy na ekranie przystanku
## Stan przycisków zależy też od czasu – rzadki zegar obok zdarzeń EventBus.
const RARE_S := 1.0
## otwarta zakładka-ekran (&"" – żadna)
var open_tab: StringName = &""

## żywe instancje – odczyt `is_open()`
static var _live: Array[PanelTabs] = []
## widziane w tym życiu (statyczne – panel bywa budowany od nowa): gotowe naczynia, schematy; `_seen_life` –
## instancja Lady (nowa w każdym życiu)
static var _seen_ready: Dictionary = {}
static var _seen_schem: Dictionary = {}  # do chwili, gdy ekran Maszyn odda `schematics_mark_seen`
static var _seen_life := 0

var _buttons: Dictionary = {}
var _layer: CanvasLayer
var _full := false  # otwarty ekran jest pełny
var _full_on := false  # ogłoszone przez full_screen_changed
var _screen: Control
var _t := 0.0
var _dirty := true
var _was_secret := false
var _was_card := false
var _was_stop: StringName = &""  # przystanek, na którym gracz stał


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_bay()
	for t: Array in TABS:
		if not SidePanelSlots.has(t[3]):
			continue
		var b := PanelTabButton.new()
		add_child(b)
		b.setup(t[0], t[1], SidePanelSlots.rect(t[3]))
		b.pressed.connect(_on_pressed.bind(t[0]))
		_buttons[t[0]] = b
	_layer = CanvasLayer.new()
	_layer.name = "TabLayer"
	_layer.layer = LAYER
	add_child(_layer)
	EventBus.screen_opened.connect(func(_p: Dictionary) -> void:
		if not _decree_here():
			close())
	EventBus.life_started.connect(func(_p: Dictionary) -> void: close())
	EventBus.encounter_opened.connect(_on_encounter)
	EventBus.life_ended.connect(func(_p: Dictionary) -> void: close())
	for sig: StringName in [&"reels_spun", &"reels_bonus_spun", &"pause_changed"]:
		if EventBus.has_signal(sig):
			EventBus.connect(sig, _on_block_check)
	add_to_group(ReelNearMiss.SECRET_GROUP)
	TabBits.watch(_on_state)
	refresh()


## Wnęka w murze za tabliczkami.
func _add_bay() -> void:
	var at: Variant = SidePanelSlots.meta("_tab_bay", null)
	if not at is Array or not UiAssets.has(&"panel_tab_bay"):
		return
	var bay := TextureRect.new()
	bay.name = "Bay"
	bay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bay.texture = UiAssets.texture(&"panel_tab_bay")
	UiAssets.apply_filter(bay, &"panel_tab_bay")
	bay.position = Vector2(float((at as Array)[0]), float((at as Array)[1]))
	add_child(bay)


func _enter_tree() -> void:
	if not _live.has(self):
		_live.append(self)


func _exit_tree() -> void:
	_live.erase(self)
	if _screen != null:
		AudioHub.set_tab_bed("")


## Czy jakikolwiek ekran z SCREENS (zakładka albo Sklep) jest otwarty. Zakładki nie emitują `screen_opened`
## (host zamyka je przy `screen_opened`), więc inne UI pytają tutaj.
static func is_open() -> bool:
	return open_id() != &""


## Id otwartego ekranu z SCREENS (&"" – żaden).
static func open_id() -> StringName:
	for t: PanelTabs in _live:
		if is_instance_valid(t) and t._screen != null and is_instance_valid(t._screen):
			return t.open_tab
	return &""


func button(id: StringName) -> PanelTabButton:
	return _buttons.get(id, null) as PanelTabButton


## Czemu zakładki nie da się teraz otworzyć: inny ekran gry na stosie, wybór Kajdan, wybór w automacie (bonus,
## papirusy Ocalonego – dopiero po pokazie pociągnięcia, wcześniej zdradzałoby to wynik) albo brak życia.
## Ocalony bez wolnego miejsca nie blokuje: następne kręcenie zamieni go na Dusze.
## "" – można. Tylko odczyt stanu.
static func blocked() -> String:
	if not Run.is_alive:
		return "dead"
	if Run.screen() != &"":
		return "screen"
	if not GameAPI.overlay() in [&"", Hourglass.PAUSE_ENCOUNTER] and not _decree_here():
		return "overlay"
	if ReelNearMiss.secret or Run.reels == null:
		return ""
	if Run.reels.mode != ReelSystem.MODE_NORMAL or Run.reels.survivor_waiting():
		return "reels"
	return ""


## Wybór Rozporządzenia po umowie: leży na ekranie spotkania, więc ten zostaje pod spodem.
static func _decree_here() -> bool:
	return stop_id() == ENCOUNTER and GameAPI.overlay() == YearsSystem.OVERLAY_PICK


## Otwiera ekran `id`; `args` trafiają do `setup`. Nic nie robi, gdy `blocked()` – inny ekran / nakładka / wybór ma
## pierwszeństwo – i gdy to ekran przystanku poza swoim przystankiem.
func open(id: StringName, args := {}) -> void:
	if not SCREENS.has(id) or not ResourceLoader.exists(SCREENS[id]):
		return
	if blocked() != "" or open_tab == id or (id != stop_id() and id in [SHOP, ENCOUNTER]) \
			or (stop_id() == ENCOUNTER and id != ENCOUNTER):
		return
	var was_full := _full
	_free_screen()
	var node := (load(SCREENS[id]) as PackedScene).instantiate() as Control
	if node.has_method(&"setup"):
		var a := {"tab": String(id)}
		a.merge(args, true)
		node.call(&"setup", a)
	if node.has_signal(&"tab_requested"):  # ekran prosi o inną zakładkę
		node.connect(&"tab_requested", func(to: StringName, to_args: Dictionary) -> void: open(to, to_args))
	if node.has_signal(&"close_requested"):  # ‹ BACK / Esc – ekran prosi, host zamyka
		node.connect(&"close_requested", _leave)
	for sig: StringName in [&"place_requested", &"move_requested"]:
		if node.has_signal(sig):
			node.connect(sig, func(what: Variant) -> void: emit_signal(sig, what))
	_layer.add_child(node)
	_full = node.has_method(&"full_screen") and bool(node.call(&"full_screen"))
	_transition(id, _full or was_full)
	if id in [SHOP, ENCOUNTER]:
		node.add_child(ROUTE_STOP.new())
		_enter_full(node)
	_screen = node
	_sync_full()
	open_tab = id
	AudioHub.set_tab_bed(String(id))  # tło zakładki, muzyka gry cichnie (audio.json → tab_beds)
	refresh()
	tab_opened.emit(id)


## Klik w przycisk: otwarta zakładka – zamknij, inna – otwórz (przełącz).
func _on_pressed(id: StringName) -> void:
	if open_tab == id and _screen != null and not _card():
		_leave()
	else:
		if _card():  # karta Maszyny to osobny ekran – zębatka otwiera z niej spis
			_free_screen()
		open(id)


## Na warstwie zakładki stoi karta zbudowanej Maszyny (osobny ekran), nie spis.
func _card() -> bool:
	return _screen is MachinesScreen and (_screen as MachinesScreen).is_card()


## Gracz sam zamyka ekran: ze Sklepu idzie do następnego węzła trasy.
func _leave() -> void:
	if open_tab == SHOP and stop_id() == SHOP:
		GameAPI.decide({"id": PhaseSystem.ACTION_LEAVE_SHOP})
	close()


## Ekran przystanku, na którym gracz stoi (&"" – żaden).
static func stop_id() -> StringName:
	if not Run.is_alive or Run.phase == null:
		return &""
	return {PhaseSystem.SHOP: SHOP, PhaseSystem.ENCOUNTER: ENCOUNTER}.get(Run.phase.phase, &"")


## Przystanek (Sklep, spotkanie): otwiera go od razu (po pokazie pociągnięcia i po innym ekranie), zamyka,
## gdy przystanek minął.
func _sync_stop() -> void:
	var stop := stop_id()
	if stop != &"" and _screen == null and not PLACE.placing() and not ReelNearMiss.secret and blocked() == "":
		open(stop)
	elif _was_stop != &"" and stop != _was_stop and open_tab == _was_stop:
		close()
	_was_stop = stop


func close() -> void:
	if _screen == null:
		return
	var id := open_tab
	_transition(id, _full, _screen)  # łapie jeszcze narysowany ekran zakładki
	_free_screen()
	refresh()
	tab_closed.emit(id)


func _free_screen() -> void:
	if _screen != null:
		_new_in(open_tab)  # stan z chwili wyjścia = widziany
		if is_instance_valid(_screen) and not _screen.is_queued_for_deletion() and _screen.get_parent() == _layer:
			_screen.queue_free()
		_screen = null
		AudioHub.set_tab_bed("")
	open_tab = &""
	_full = false
	_sync_full()


## Panel chowa się na czas pełnego ekranu; pod menu pauzy (warstwa zakładek znika) jest z powrotem.
func _sync_full() -> void:
	var on := _full and _layer.visible
	if on != _full_on:
		_full_on = on
		full_screen_changed.emit(on)


## `leaving` – pełna scena, którą roleta może przejąć i zwolnić sama.
func _transition(id: StringName, full: bool, leaving: Control = null) -> void:
	if TransitionLayer.instance == null or not is_instance_valid(TransitionLayer.instance):
		return
	if full:
		TransitionLayer.instance.play_full(leaving if is_instance_valid(leaving) else null)
	else:
		TransitionLayer.instance.play_for("tab_%s" % String(id))


func _enter_full(scene: Control) -> void:
	if TransitionLayer.instance != null and is_instance_valid(TransitionLayer.instance):
		TransitionLayer.instance.enter_full(scene)


func _process(delta: float) -> void:
	_layer.visible = not GameAPI.menu_open
	_sync_full()
	_sync_stop()
	_t -= delta
	if _t <= 0.0:
		_t = RARE_S
		_dirty = true
	if _card() != _was_card:
		_was_card = _card()
		_dirty = true
	if _dirty:
		_dirty = false
		refresh()


## Spotkanie zaraz po spotkaniu: stary ekran znika, `_sync_stop` otwiera nowy.
func _on_encounter(_p: Dictionary) -> void:
	if open_tab == ENCOUNTER:
		close()


func _on_state(_p: Dictionary) -> void:
	_dirty = true


## Wybór w automacie / pauza – zakładka ustępuje (odroczone: ReelNearMiss.secret ustawia się w tym samym zdarzeniu;
## po pokazie pociągnięcia – `refresh` grupy SECRET_GROUP).
func _on_block_check(_p: Dictionary) -> void:
	_check_block.call_deferred()


func _check_block() -> void:
	_dirty = true
	if _screen != null and blocked() != "":
		close()


## Stan przycisków: nieaktywny, dopóki scena zakładki nie istnieje albo `blocked()`; `fresh` – świecąca ikona,
## `marked` (ALEMBIK) – ikona z płynem, dopóki naczynie czeka na odbiór.
func refresh() -> void:
	if _screen != null and _was_secret and not ReelNearMiss.secret:  # koniec pokazu – czekający wybór ma pierwszeństwo
		_check_block.call_deferred()
	_was_secret = ReelNearMiss.secret
	var block := (blocked() != "" and _screen == null) or stop_id() == ENCOUNTER
	var alive := Run.is_alive
	for t: Array in TABS:
		var b := button(t[0])
		if b == null:
			continue
		match t[0]:
			&"machines":
				b.disabled = block or not ResourceLoader.exists(SCREENS[&"machines"])
				# nieobejrzany schemat – dopiero po pokazie wygranej
				if not ReelNearMiss.secret and not Hourglass.anim_running(Hourglass.PAUSE_REELS_BONUS_ANIM):
					var got := alive and _new_in(&"machines")
					if got and not b.fresh and not b.active:
						b.announce()
					b.fresh = got
			&"alembic":  # znacznik = komora gotowa do zebrania
				b.disabled = block or not ResourceLoader.exists(SCREENS[&"alembic"])
				b.marked = alive and _any_enabled(&"alembic_collect")
				b.fresh = alive and _new_in(&"alembic")
			_:
				b.disabled = block or not ResourceLoader.exists(SCREENS.get(t[0], ""))
				b.fresh = alive and _new_in(t[0])
		b.tooltip_text = ""  # bez podpowiedzi (autor 19.12.2026: gracz ma wiedzieć sam)
		b.active = open_tab == t[0] and _screen != null and not _card()
		b.dimmed = open_tab != &"" and not b.active and not _card()


func _any_enabled(action: StringName) -> bool:
	for a: Dictionary in GameAPI.available_actions():
		if StringName(str(a.get("id", ""))) == action and bool(a.get("enabled", false)):
			return true
	return false


## Czy w zakładce jest coś, czego gracz nie widział; przy otwartej zakładce wszystko staje się widziane.
func _new_in(id: StringName) -> bool:
	if Run.counter == null or Run.survivors == null:
		return false
	if _seen_life != Run.counter.get_instance_id():
		_seen_life = Run.counter.get_instance_id()
		_seen_ready = {}
		_seen_schem = {}
	match id:
		&"machines":
			if Run.schematics == null:
				return false
			var ids := {}
			for s: StringName in Run.schematics.new_ids:
				ids[s] = true
			if open_tab == id and not _card():
				_seen_schem = ids
			return not _seen_schem.has_all(ids.keys())
		&"journal":
			return open_tab != id and not Meta.bestiary_new.is_empty()
		&"alembic":
			var ready := {}
			for i in Run.survivors.cauldrons.size():
				if Run.survivors.cauldrons[i].ready:
					ready[i] = true
			for i: int in _seen_ready.keys():
				if not ready.has(i):  # odebrane – następne gotowe w tym naczyniu znów zaświeci
					_seen_ready.erase(i)
			if open_tab == id:
				_seen_ready = ready
			return not _seen_ready.has_all(ready.keys())
	return false
