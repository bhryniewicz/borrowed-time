# DZIENNIK – zakładka prawego panelu (autor 28.12.2026). Na dole dwa kamienie-kategorie (jak w Maszynach; autor
# 29.12.2026): STATYSTYKI (dwa arkusze:
# obrażenia Maszyn i zaklęć automatu w tym zleceniu) i STWORY (kartoteki grupami, spotkane na stałe). Tło malowane jak
# w Maszynach i Alembiku (`journal_bg`). Bez dymków.
# Tylko odczyt `Run.journal.to_json()`; jedyna akcja: `journal_seen` – ekran gasi złotą ikonę, a to, co było nowe,
# zapamiętuje do wyjścia (złote ramki kart). Coś nowego = ekran otwiera się na STWORACH.
# Kontrakt PanelTabs: `setup(args)`, `close_requested` (Esc). Strzałki lewo / prawo zmieniają kategorię.
extends Control

signal close_requested

const STONES := preload("res://scripts/ui/journal/journal_stones.gd")
const SHEET := preload("res://scripts/ui/journal/stats_sheet.gd")
const WALL := preload("res://scripts/ui/journal/creature_wall.gd")
const ACTION_SEEN := "journal_seen"
const STATS: StringName = &"stats"
const CREATURES: StringName = &"creatures"
const TABS: Array[StringName] = [STATS, CREATURES]
const BG_ID := &"journal_bg"
const DIM_A := 0.28
const STONES_BOTTOM := 24.0  # do dołu ekranu, jak w Maszynach
const CONTENT_Y := ScreenBanner.CONTENT_Y + 30.0  # tylko tu niżej: arkusz stoi w połowie między sztandarem a kamieniami
const SHEET_GAP := 48.0
const WALL_X := 38.0
const WALL_GAP := 20.0  # nad kamieniami
const LIVE_S := 0.5  # obrażenia rosną w trakcie walki

## ostatnio oglądana kategoria (do końca programu)
static var last: StringName = STATS

var tab: StringName = STATS
var _field := Control.new()
var _stones := STONES.new()
var _stats := Control.new()
var _machines := SHEET.new(&"journal_sheet_1", "UI_JOURNAL_MACHINES", "UI_JOURNAL_NO_MACHINES")
var _spells := SHEET.new(&"journal_sheet_2", "UI_JOURNAL_SPELLS", "UI_JOURNAL_NO_SPELLS")
var _wall := WALL.new()
var _news := {}  # klucze stworów odkrytych od poprzedniej wizyty
var _live := 0.0


func setup(_args: Dictionary) -> void:
	pass


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.name = "Field"
	_field.mouse_filter = Control.MOUSE_FILTER_STOP
	_field.clip_contents = true
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.offset_right = -float(SidePanelJ4.frame_width())  # prawy panel z zakładkami zostaje
	add_child(_field)
	_add_room()
	_stats.name = "Stats"
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.add_child(_stats)
	_stats.add_child(_machines)
	_stats.add_child(_spells)
	_field.add_child(_wall)
	tab = last if Meta.bestiary_new.is_empty() else CREATURES
	_stones.setup(TABS, TABS.find(tab))
	_stones.picked.connect(func(i: int) -> void: pick(TABS[i]))
	_stones.hovered.connect(func(i: int) -> void:
		if i >= 0:
			AudioHub.play("ui_hover"))
	_field.add_child(_stones)
	ScreenBanner.attach(_field, "SCREEN_TITLE_JOURNAL")
	_field.resized.connect(_place)
	for s: Signal in [EventBus.journal_discovered, EventBus.settings_changed]:
		s.connect(_on_event)
	_place()


func _add_room() -> void:
	var under := ColorRect.new()  # pod tłem (aspect expand – pas poza grafiką)
	under.color = Pal.VOID
	var bg := TextureRect.new()
	bg.name = "Room"
	bg.texture = UiAssets.texture(BG_ID, Vector2i(1401, 1080))
	UiAssets.apply_filter(bg, BG_ID)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var dim := ColorRect.new()  # przygaszone – karty na pierwszym planie
	dim.color = Color(Pal.VOID_DEEP, DIM_A)
	for c: Control in [under, bg, dim]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_field.add_child(c)


func _place() -> void:
	var w := _field.size.x
	_stones.position = Vector2(roundf((w - _stones.size.x) * 0.5),
		_field.size.y - STONES_BOTTOM - STONES.row_height())
	var x := roundf((w - SHEET.SIZE.x * 2.0 - SHEET_GAP) * 0.5)
	_machines.position = Vector2(x, CONTENT_Y)
	_spells.position = Vector2(x + SHEET.SIZE.x + SHEET_GAP, CONTENT_Y)
	_wall.position = Vector2(WALL_X, CONTENT_Y)
	_wall.size = Vector2(w - WALL_X * 2.0, _stones.position.y - WALL_GAP - CONTENT_Y)
	refresh()


func _on_event(_p: Dictionary) -> void:
	refresh.call_deferred()


func _process(delta: float) -> void:
	_live -= delta
	if _live <= 0.0:
		_live = LIVE_S
		refresh()


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or e.is_echo():
		return
	if e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close_requested.emit()
	elif e.is_action_pressed(&"ui_left") or e.is_action_pressed(&"ui_right"):
		get_viewport().set_input_as_handled()
		pick(STATS if e.is_action_pressed(&"ui_left") else CREATURES)


## Wybór kategorii (klik w kamień).
func pick(id: StringName) -> void:
	if id == tab or not TABS.has(id):
		return
	AudioHub.play("stone_press", {"pitch": 1.2, "volume_db": -4.0})
	var from := TABS.find(tab)
	tab = id
	last = id
	_stones.select(TABS.find(id), signi(TABS.find(id) - from))
	refresh()


func refresh() -> void:
	if not Run.is_alive or Run.journal == null:
		return
	var d: Dictionary = Run.journal.to_json()
	_take_news(d)
	_stats.visible = tab == STATS
	_wall.visible = tab == CREATURES
	if tab == CREATURES:
		_wall.show_groups((d["bestiary"] as Dictionary)["groups"], _news)
		return
	var stats: Dictionary = d["stats"]
	_machines.show_rows(_machine_rows(stats["machine_kinds"]))
	_spells.show_rows(_spell_rows(stats["spells"]))


## Zapamiętuje, co nowe, i gasi ikonę zakładki.
func _take_news(d: Dictionary) -> void:
	if not bool(d["alert"]):
		return
	for g: Dictionary in (d["bestiary"] as Dictionary)["groups"]:
		for e: Dictionary in g["entries"]:
			if bool(e["new"]):
				_news[WALL.key_of(e)] = true
	GameAPI.decide({"id": ACTION_SEEN})


func _machine_rows(kinds: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k: Dictionary in kinds:
		var n := int(k["standing"])
		out.append({"name": ScreenBanner.title_case(tr(str(k["name_key"]))) + (" ×%d" % n if n > 1 else ""),
			"icon": k["icon_id"], "value": k["damage"], "text": UiBits.short_num(int(k["damage"]))})
	return out


## Zaklęcie bez obrażeń (Rozruch, Naprawa…) zamiast zera pokazuje, ile razy padło.
func _spell_rows(spells: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Dictionary in spells:
		var hits := bool(s["deals_damage"])
		out.append({"name": tr(str(s["name_key"])), "icon": s["icon"], "value": s["damage"],
			"text": UiBits.short_num(int(s["damage"])) if hits else tr("UI_JOURNAL_CASTS_FMT").format({"n": s["casts"]})})
	return out
