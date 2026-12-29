# Wybór postaci (ScreenCharacterSelect) – układ z 21.12.2026 (życzenie autora): ilustracja wybranej postaci na cały
# ekran (`char_screen_<id>`, CharArtStage), w lewym górnym rogu duży sztandar z nazwą klasy i stanowiskiem
# (ScreenBannerHero, układ `ui.hero_banner.variant`, długość wg napisu), pod nim karta pracownika na druku UNDEVIL INC.
# (CharInfoBody: moc klasy, ładunki, zalety / wady liczbami, notka), na dole na środku rząd kamieni postaci
# (CharStoneRow: glif postaci, zablokowana – czarny kamień ze znakiem zapytania) – wybór tylko klikiem w kamień,
# bez strzałek na ekranie. Na zablokowaną postać nie da się wejść (decyzja autora 21.12): najechanie albo klik w
# ciemny kamień pokazuje nad nim tylko podpowiedź „musisz wypełnić cele” z warunkiem; klawiatura ją omija.
# Przy prawej krawędzi, w osi kamieni, mały przycisk startu (ArrowButton).
# Zmiana postaci (24.12.2026, całość CharEnterFx.DURATION): przejście 3D wchodzącej postaci pod kartą i kamieniami
# (CharArtStage / CharEnter3D), a karta przekładana jak kartka w aktach (w lewo przy następnej, w prawo przy
# poprzedniej), na końcu dobijają się liczby (CharEnterPanel), litery imienia wymieniają się na wiszącym sztandarze,
# światło biegnie po kamieniach. Następny wybór w trakcie nie czeka – zaczyna się od razu. Pierwsze wejście: obraz
# wyłania się z czerni, kartka, sztandar i kamienie wchodzą tym samym ruchem. „Ogranicz ruch” – przenikanie.
# Klawiatura / pad (← → / A D, Enter) zostają. Sygnały
# `character_previewed` i `confirm_fx_started` to haki na dźwięk.
# Poziom trudności (26.12.2026): między kamieniami a strzałką pasek z wybranym poziomem (LevelTag); strzałka, Enter
# albo klik w pasek otwiera okno z drukami poziomów (LevelModal), a dopiero jego strzałka zaczyna zlecenie (`_begin`).
# Tylko gdy wybrana postać ma otwarty więcej niż jeden poziom (autor 28.12.2026, CharBits.levels_choice); z samym
# pierwszym nie ma paska ani okna, strzałka i Enter od razu zaczynają.
# UI tylko czyta snapshot (`characters[]`, `class_power` {effect, max, chance, mult}) i woła
# `choose_character {character}` → od razu życie (enabled / why_disabled z available_actions). Zatwierdzenie zakrywa
# przejście SceneTransition3D – zawsze stempel (brama – między piętrami): decyzja pada pod zakrytym ekranem, a
# odsłania się to, co przepływ pokaże dalej.
class_name CharacterSelectScreen
extends Control

signal character_previewed(id: String)  # wybrano kamień (podgląd) – dźwięk postaci
signal confirm_fx_started(id: String)  # ruszyło przejście po „play life”

const ScreenBannerHero := preload("res://scripts/ui/screen_banner_hero.gd")
const LevelTag := preload("res://scripts/ui/level_tag.gd")
const LevelModal := preload("res://scripts/ui/level_modal.gd")
const MARGIN := 32
const INFO_POS := Vector2(32, 250)
const BEGIN_RIGHT := 52  # przycisk startu od prawej krawędzi
const TAG_GAP := 40.0  # pasek poziomu od przycisku startu
const STONES_BOTTOM := 24
const TIP_W := 420
const TIP_PAD := 20
const BEGIN_AT := 0.7  # pierwsze wejście: przycisk startu pojawia się po obrazie
const BEGIN_S := 0.2
const TIP_GAP := 12.0  # od górnej krawędzi kamienia

var args: Dictionary = {}
var _chars: Array = []
var _sel := 0
var _snap: Dictionary = {}
var _art: CharArtStage
var _banner: ScreenBannerBig
var _info: Control  # papier karty + treść
var _body: Control
var _stones: CharStoneRow
var _tip: PanelContainer  # podpowiedź zablokowanej postaci
var _begin_btn: ArrowButton
var _tag: LevelTag  # pasek z wybranym poziomem (null – poziomy ukryte)
var _levels: LevelModal  # otwarte okno poziomów
var _panel_fx: CharEnterPanel
var _passage: SceneTransition3D
var _keep: Array[Resource] = []
var _warm: PackedStringArray = []  # ilustracje wczytywane w tle – pierwsza zmiana postaci bez zacięcia


func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_snap = GameAPI.snapshot()
	_chars = CharBits.characters(_snap)
	var flow: Dictionary = _snap.get("start_flow", {})
	_sel = CharBits.find(_chars, str(args.get("selected", (flow.get("selected", {}) as Dictionary).get("character", ""))))
	if not _unlocked(_sel):
		_sel = _step(1)
	var under := ColorRect.new()
	under.color = Pal.INK
	under.size = Vector2(1920, 1080)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(under)
	_art = CharArtStage.new()
	_art.size = Vector2(1920, 1080)
	add_child(_art)
	_banner = ScreenBannerHero.attach_hero(self, "")
	_build_info()
	_build_stones()
	_build_begin()
	if CharBits.levels_visible():
		_build_tag()
	_panel_fx = CharEnterPanel.new(_info)
	_fill()
	_enter()
	_warm_up()
	_prepare_art()
	_arm_passage()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _cur() -> Dictionary:
	return _chars[_sel] if _sel < _chars.size() else {}


func _unlocked(i: int) -> bool:
	return i >= 0 and i < _chars.size() and bool((_chars[i] as Dictionary).get("unlocked", false))


## Najbliższa odblokowana postać w stronę `dir` (z zawijaniem); brak innej – obecna.
func _step(dir: int) -> int:
	for k in range(1, _chars.size()):
		var i := posmod(_sel + dir * k, _chars.size())
		if _unlocked(i):
			return i
	return _sel


## Pierwsze wejście na ekran.
func _enter() -> void:
	_art.show_character(str(_cur().get("id", "")), not Settings.reduce_motion)
	_art.swapped.connect(_on_swapped)
	_banner.play_in()
	_panel_fx.enter()
	_stones.enter()
	if not Settings.reduce_motion:
		for n: Control in ([_begin_btn, _tag] if _tag != null else [_begin_btn]):
			n.modulate.a = 0.0
			n.create_tween().tween_property(n, "modulate:a", 1.0, BEGIN_S).set_delay(BEGIN_AT)


## Wczytuje w tle ilustracje pozostałych postaci.
func _warm_up() -> void:
	for i in _chars.size():
		var art := CharArtStage.art_id(str((_chars[i] as Dictionary).get("id", "")))
		var file := str(UiAssets.entry(art).get("file", ""))
		if i != _sel and _unlocked(i) and file != "":
			_warm.append("res://" + file)
			ResourceLoader.load_threaded_request(_warm[-1])


func _process(_delta: float) -> void:
	for path in _warm.duplicate():
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_warm.erase(path)
			_keep.append(ResourceLoader.load_threaded_get(path))
	set_process(not _warm.is_empty())


## Wybiera postać `i` (klik w kamień, klawiatura). `dir` – strona ruchu: 1 następna, -1 poprzednia, 0 – z położenia
## kamieni. Zablokowana – bez zmiany, tylko podpowiedź nad kamieniem.
func pick(i: int, dir := 0) -> void:
	if i < 0 or i >= _chars.size() or _passage.active():
		return
	if not _unlocked(i):
		_show_tip(i)
		return
	if i == _sel:
		return
	if dir == 0:
		dir = signi(i - _sel)
	_sel = i
	_stones.select(i, dir)
	var c := _cur()
	if CharEnterFx.cuts():
		_banner.swap_title(str(c.get("name_key", "")), dir)
	else:
		_banner.play_out()
	_panel_fx.swap(dir, c)
	_body = _panel_fx.body()
	_fill_begin(c)
	_art.show_character(str(c.get("id", "")), true, dir)
	_prepare_art()
	character_previewed.emit(str(c.get("id", "")))


## Połowa przenikania („Ogranicz ruch”): stary sztandar zniknął, nowy się pojawia.
func _on_swapped() -> void:
	if not CharEnterFx.cuts():
		_banner.set_title(str(_cur().get("name_key", "")))
		_banner.play_in()


# --- kamienie i start ---

func _build_stones() -> void:
	_stones = CharStoneRow.new()
	_stones.name = "Stones"
	_stones.locked_pickable = false
	var items: Array = []
	for c: Dictionary in _chars:
		items.append({"id": str(c.get("id", "")), "unlocked": bool(c.get("unlocked", false))})
	add_child(_stones)
	_stones.set_items(items, _sel)
	_stones.position = Vector2(roundf((1920.0 - _stones.size.x) * 0.5),
		1080.0 - STONES_BOTTOM - CharStoneRow.row_height())
	_stones.picked.connect(pick)
	_stones.hovered.connect(_on_hover)
	ScreenFit.mark(_stones, &"center", &"end")


## Przejścia 3D sąsiadów wybranej postaci (strzałki, najbliższe kamienie) i tej pod kursorem – tylko te są w pamięci.
func _prepare_art(hovered := -1) -> void:
	var ids: PackedStringArray = []
	for i: int in [_step(1), _step(-1), hovered]:
		var id := str((_chars[i] as Dictionary).get("id", "")) if _unlocked(i) else ""
		if i != _sel and id != "" and not ids.has(id):
			ids.append(id)
	_art.prepare(ids)


func _on_hover(i: int) -> void:
	_show_tip(i)
	if _unlocked(i):
		_prepare_art(i)


## Podpowiedź nad kamieniem zablokowanej postaci `i` („musisz wypełnić cele” + warunek); inny indeks – chowa.
func _show_tip(i: int) -> void:
	if _tip != null:
		_tip.queue_free()
		_tip = null
	if i < 0 or i >= _chars.size() or _unlocked(i):
		return
	_tip = PanelContainer.new()
	_tip.name = "LockedTip"
	_tip.theme_type_variation = &"PanelContainer"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.custom_minimum_size = Vector2(TIP_W, 0)
	var col := UiBits.vbox(8)
	var head := CharInfoBody.caps(tr("UI_CHAR_LOCKED_TITLE"), 16, Pal.FLESH)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var goal := CharInfoBody.text(_goal_text(i), Pal.BONE, TIP_W - 2 * TIP_PAD)
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(goal)
	_tip.add_child(col)
	_stones.add_child(_tip)
	_place_tip(i)
	_place_tip.call_deferred(i)  # wysokość znana dopiero po zawinięciu tekstu


## Dół podpowiedzi TIP_GAP nad kamieniem, środek nad jego środkiem.
func _place_tip(i: int) -> void:
	if _tip == null:
		return
	_tip.reset_size()
	var t := _stones.tiles()[i]
	_tip.position = Vector2(t.position.x + t.size.x * 0.5 - _tip.size.x * 0.5, -TIP_GAP - _tip.size.y).round()


## Warunek odblokowania ze snapshotu (`unlock_hint` {key, args, name_args {pole: klucz tr()}}).
func _goal_text(i: int) -> String:
	var hint: Dictionary = (_chars[i] as Dictionary).get("unlock_hint", {})
	var fmt: Dictionary = (hint.get("args", {}) as Dictionary).duplicate()
	var names: Dictionary = hint.get("name_args", {})
	for k: String in names:
		fmt[k] = tr(str(names[k]))
	return tr(str(hint.get("key", ""))).format(fmt)


## Mały przycisk startu przy prawej krawędzi, w osi kamieni postaci; Enter / A uruchamia go bez fokusu.
func _build_begin() -> void:
	_begin_btn = ArrowButton.forward("UI_BEGIN")
	_begin_btn.name = "BeginLife"
	_begin_btn.focus_mode = Control.FOCUS_NONE
	_begin_btn.pressed.connect(open_levels)
	var axis := _stones.position.y + CharStoneRow.OUTLINE + CharStoneRow.STONE.y * 0.5  # środek kamieni bez cienia
	_begin_btn.position = Vector2(1920 - BEGIN_RIGHT - _begin_btn.size.x, roundf(axis - _begin_btn.size.y * 0.5))
	ScreenFit.mark(_begin_btn, &"end", &"end")
	add_child(_begin_btn)


## Pasek poziomu na lewo od przycisku startu, w tej samej osi.
func _build_tag() -> void:
	_tag = LevelTag.new()
	var mid := _begin_btn.position.y + _begin_btn.size.y * 0.5
	_tag.position = Vector2(_begin_btn.position.x - TAG_GAP - _tag.size.x, mid - _tag.size.y * 0.5).round()
	_tag.pressed.connect(open_levels)
	ScreenFit.mark(_tag, &"end", &"end")
	add_child(_tag)


## „Dalej”: okno poziomów (strzałka startu stoi w nim tam, gdzie na tym ekranie), a gdy nie ma wyboru – od razu start.
func open_levels() -> void:
	if not CharBits.levels_choice(StringName(str(_cur().get("id", "")))):
		_begin()
		return
	if is_instance_valid(_levels) or _passage.active() or not _can_begin(str(_cur().get("id", ""))):
		return
	_show_tip(-1)
	_begin_btn.close_tip()
	var corner := Vector2(1920, 1080)
	_levels = LevelModal.open(self, _begin_btn.position - corner - ScreenFit.extra(self),
		StringName(str(_cur().get("id", ""))))
	_levels.changed.connect(func(_id: String) -> void: _tag.refresh(_levels.who))
	_levels.confirmed.connect(_begin)
	_levels.closed.connect(func() -> void: _levels = null)


func _fill_begin(c: Dictionary) -> void:
	var a := CharBits.action(&"choose_character", "character", str(c.get("id", "")))
	var on := bool(a.get("enabled", false))
	var why := tr("WHY_%s" % str(a.get("why_disabled", "locked")).to_upper())
	_begin_btn.caption = "" if on else why
	_begin_btn.disabled = not on
	if _tag != null:
		_tag.visible = CharBits.levels_choice(StringName(str(c.get("id", ""))))
		_tag.refresh(StringName(str(c.get("id", ""))))
	_begin_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW


func _can_begin(id: String) -> bool:
	return _unlocked(_sel) and bool(CharBits.action(&"choose_character", "character", id).get("enabled", false))


## Zatwierdzenie postaci; z CharEnterFx.confirm_fx pod przejściem (stempel) – decyzja, gdy ekran jest zakryty.
func _begin() -> void:
	var id := str(_cur().get("id", ""))
	if _passage.active() or not _can_begin(id):
		return
	if not CharEnterFx.confirm_fx:
		_decide_begin(id)
		return
	_begin_btn.close_tip()
	_lock_levels(true)
	confirm_fx_started.emit(id)
	_passage.play(SceneTransition3D.STAMP, _on_covered.bind(id))


## Akcja niedostępna / odrzucona – przejście odsłania z powrotem ten ekran i można wybierać dalej.
func _on_covered(id: String) -> void:
	if not (_can_begin(id) and _decide_begin(id)):
		_lock_levels(false)
		_arm_passage()


func _lock_levels(on: bool) -> void:
	if is_instance_valid(_levels):
		_levels.busy = on


func _arm_passage() -> void:
	_passage = SceneTransition3D.arm(self, SceneTransition3D.STAMP)


func _decide_begin(id: String) -> bool:
	return bool(GameAPI.decide({"id": "choose_character", "params": {"character": id}}).get("ok", false))


func _input(event: InputEvent) -> void:
	if is_instance_valid(_levels) or not is_visible_in_tree() or event.is_echo() or not event.is_pressed():
		return
	var k := event as InputEventKey
	if k != null:
		match k.keycode:
			KEY_LEFT, KEY_A, KEY_Q:
				pick(_step(-1), -1)
			KEY_RIGHT, KEY_D, KEY_E:
				pick(_step(1), 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				open_levels()
			_:
				return
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		if event.is_action_pressed(&"ui_left"):
			pick(_step(-1), -1)
		elif event.is_action_pressed(&"ui_right"):
			pick(_step(1), 1)
		elif event.is_action_pressed(&"ui_accept"):
			open_levels()
		else:
			return
		get_viewport().set_input_as_handled()


# --- sztandar i tabliczka informacji ---

## Karta pracownika pod sztandarem: papier (stoi), na nim wiersze treści.
func _build_info() -> void:
	_info = CharInfoBody.card()
	_info.position = INFO_POS
	_body = CharInfoBody.body_of(_info)
	ScreenFit.mark(_info, &"start", &"start")
	add_child(_info)


## Cała treść od razu (sztandar, karta, start).
func _fill() -> void:
	var c := _cur()
	_banner.set_title(str(c.get("name_key", "")))
	UiBits.clear(_body)
	CharInfoBody.fill(_body, c)
	_fill_begin(c)
