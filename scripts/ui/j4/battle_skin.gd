# BattleSkin – skóra bojowa prawego panelu: „ołtarz egzorcysty” z kręgiem run (24.12.2026, makieta w2 autora; pierwsza
# wersja – grafika do podmiany przez wpisy `panel_battle_*` w data/assets.json, art/v3/three/battle_machine_w2/).
# W trybie walki (BattleReelSystem.active) przykrywa ramę v6 ołtarzem, po walce
# znika. Tekstury i węzły powstają dopiero przy pierwszej walce. Nic nie liczy i niczego nie wstrzymuje.
# * PRZEMIANA (ENTER_S): z okna bębnów rusza krąg światła i odsłania ramę, kamienie kolumn odwracają się na symbole
#   zaklęć (podmienia je BattleReelView), spod posadzki wjeżdża ołtarz z wnękami i zasłania zakładki, zapalają się
#   świece, a runy czerwienieją po kolei zgodnie z zegarem. POWRÓT (LEAVE_S) – odwrotnie, świece gasną dymkiem.
#   Przemiana czeka na maszynę bonusową, powrót – aż staną bębny i zgasną trafione linie. Nagroda po hordzie
#   i „Co dalej?” zasłaniają cały ekran od razu po walce, więc powrót rusza dopiero po decyzji (do tego czasu
#   zostaje ołtarz z ostatnią siatką zaklęć).
# * KRĄG = życie bossa, a bez bossa pozostała część fali: czerwone runy zostały, zielone odczynione.
# * WNĘKI = 7 komór zaklęć (kolejność `battle_reels.meters`) z paskiem ładowania have/need. Zbieranie (24.12.2026,
#   autor; `mode` = collect): gdy bębny staną, symbole zlatują z siatki do swoich komór, przy komorze rośnie „+N”,
#   potem liczba zwija się do zera, a pasek rośnie; pełna komora (`last.fired`) rozbłyska i pasek spada do reszty.
#   Lot nie blokuje wajchy – następne pociągnięcie od razu go kończy. Trwające zaklęcie świeci do końca czasu.
#   Bez pól `meters` / `last.gained` – puste paski. Tryb `lines` – rozbłysk po trafionej linii.
# * KLIKANIE (27.12.2026, tryb ręczny z dwóch części): komory to przyciski – scripts/ui/battle_skill_slots.gd.
# * STAWKI (25.12.2026): trzy płytki na mostku pod zegarem (BattleStakes); bez stawek w danych – sam koszt kręcenia
#   (`pay` inne niż charges): ikona waluty i liczba. Tabliczka na dole po zmianie stawki mówi, co daje („×6 +
#   PRZEŁADOWANIE”), a po zaklęciu jego nazwę; `spell_cast.overload` = czerwona wnęka z promieniami i „×n” przy nazwie.
# * Klik w wajchę albo Spacja, gdy bębny jadą: bębny stają od razu (ReelGrid.skip_play), bez nowego pociągnięcia.
# * Zakładki: ołtarz łapie kliknięcia od początku przemiany; otwarta zakładka zamyka się na wejściu w walkę.
# * WROTA (27.12.2026, `ui.reel_mode_swap.on`; false = przemiana jak wyżej): cały panel zasłaniają kamienne skrzydła
#   (ReelModeSwap), a krąg, ołtarz, symbole, stawki i zakładki podmieniają się pod nimi naraz w chwili `swap`;
#   BattleReelView czeka na nią przez `shows()`. Światła zapalają się przy rozejściu, na koniec strzelają cewki
#   wariantu (`strike()`). Wajcha wolna od chwili `free`. Bez odwracania kamieni kolumn.
# * WARIANTY (27.12.2026, `ui.battle_panel.variant`): "old" – ołtarz jak wyżej; inne z VARIANTS – własny skrypt rysuje
#   tarczę, zbiorniki i światła zamiast run i świec, a warstwy bierze z wpisów `battle_<wariant>_*` (czego tam nie ma –
#   z `panel_battle_*`). Skrypt: Control z `setup(skin)`, `ring_count()`, `pose()`. Wariant czyta się przy budowie.
# * TABLICZKI (29.12.2026, autor): wariant z wpisem `battle_<wariant>_spell_stone` ma zaklęcia na kamieniach na całą
#   szerokość (battle_spell_stones.gd) zamiast wnęk i tabliczki firmy; pod zegarem tylko duch z wartością (czerwona –
#   nie starcza na kręcenie) i trzy małe płytki stawek. Cena i mnożnik stawki – w dymku płytki.
# „Ogranicz ruch”: zamiast wrót zwykłe przenikanie, płomienie stoją, bez mrugania.
class_name BattleSkin
extends Control

enum State { OFF, ENTER, ON, LEAVE }

const ID := "panel_battle_%s"
const VARIANT_ID := "battle_%s_%s"
const VARIANTS := {"a": "res://scripts/ui/battle_panel_a.gd", "b": "res://scripts/ui/battle_panel_b.gd"}
const SHADER := preload("res://shaders/battle_skin_reveal.gdshader")
const CENTER := Vector2(259, 405)  # środek kręgu i okna bębnów
const ENTER_S := 0.9
const LEAVE_S := 0.6
const R_FROM := 60.0
const R_TO := 520.0  # za najdalszy róg ramy
const R_STEP := 4.0
## Osie czasu [wejście, powrót], [od, do] w s.
const REVEAL := [Vector2(0.08, 0.5), Vector2(0.18, 0.52)]
const RISE := [Vector2(0.14, 0.48), Vector2(0.06, 0.34)]
const RUNES_T := [Vector2(0.45, 0.9), Vector2(0.0, 0.25)]
const CANDLES_T := [Vector2(0.48, 0.8), Vector2(0.0, 0.08)]
const SWAP_CUT := 0.001  # s – podmiana pod wrotami jest cięciem
const SND_SLAM := "trans_room_gate_slam"
const SND_ARC := "trap_tesla_repair"
const FLIP_AT := [0.04, 0.24]  # pierwsza kolumna
const FLIP_STEP := [0.11, 0.07]
const FLIP_S := [0.24, 0.2]
const SQUASH_STEP := 3.0  # px – kratka symbolu
const THUD_S := 0.05  # ołtarz osiada: o THUD_PX niżej
const THUD_PX := 3.0
const SPARK_S := 0.06
const SMOKE_S := 0.12  # na klatkę dymku
const FLAME_FPS := 7.0
const POLL_S := 0.1
const PURGE_STEP_S := 0.05  # kolejne runy przechodzą w zieleń po jednej
const FLASH_S := 0.42
const FLASH_BLINK_S := 0.07
const LIT_S := 1.4  # wnęka zaklęcia natychmiastowego
const SKILL_SLOTS := preload("res://scripts/ui/battle_skill_slots.gd")
const STONES := preload("res://scripts/ui/battle_spell_stones.gd")
const LANE := preload("res://scripts/ui/j4/spell_fx/_lane.gd")  # tor obok zegara i zasobów
const NICHE_BOX := Rect2(-30, -52, 60, 112)  # wnęka wokół środka ikony
const FLY_S := 0.32  # lot jednego symbolu
const FLY_STEP_S := 0.015
const FLY_GRID := 3.0  # kratka symbolu
const COUNT_S := 0.26  # „+N” zwija się, pasek rośnie
const GATHER_S := FLY_S + FLY_STEP_S * 8.0 + COUNT_S  # całe zbieranie 9 symboli (PhaseSpellHold czeka tyle samo)
const GAIN_DY := 34.0  # linia pisma „+N” od góry poświaty wnęki
const COST_ICON_H := 18.0
const COST_GAP := 6.0
const COST_ICONS := {"blood": &"icon_blood", "souls": &"side_cur_v6_soul"}
const PAY_CHARGES := "charges"
const STAKES_Y := 675.0  # płytki stawek: od dołu zegara do ikon zasobów
const STAKES_Y_PLAIN := 764.0  # małe płytki pod duchem
const STAKE_NOTE_S := 2.4
const OVER_S := 0.75  # przeładowana komora rozbłyska dłużej
const RAYS := 12
const RAY_U := 3.0
const WIN_BLINK_S := 0.12
const WIN_LOW := 0.65
const ICON := 56.0  # 28 kratek symbolu × 2 px
const ICON_DIM := 0.35  # przygaszenie ikony w ciemnej wnęce
const SYM := "reel_sym_%s"

static var variant := ""  # czynny wariant ("" – dawny ołtarz)

var panel: SidePanelJ4
var grid: ReelGrid
var battle: BattleReelView
var tabs: PanelTabs

var _variant_view: Control
var _state := State.OFF
var _t := 0.0
var _clock := 0.0
var _poll := 0.0
var _built := false
var _flip := false
var _hold := false  # walka skończona, na ekranie nagroda albo „Co dalej?” – powrót ruszy po decyzji
var _rest: Array[String] = []  # symbole sprzed przemiany
var _purged := 0.0  # odczynione runy (dochodzą po jednej)
var _purge_goal := 0
var _peak := 0  # największa liczba nieobsłużonych w tej walce
var _wait: Array[String] = []  # zaklęcia czekające na bębny i zbieranie
var _lit := {}  # id → s od rozbłysku
var _left := {}  # id → pozostały czas
var _mult := {}  # id → mnożnik trwającej premii za zabicia (Deszcz monet: do końca fali, bez czasu)
var _data := {}  # snapshot automatu bitewnego
var _have := {}  # id → pokazywany stan komory
var _need := {}
var _charged := {}  # id → komora pełna i czeka na klik (tylko tryb ręczny)
var _spun := false  # bębny jadą – komory czekają
var _gain_t := -1.0  # zbieranie: s od zatrzymania bębnów (−1 – nie trwa)
var _gain := {}  # id → ile zebrało kręcenie
var _flights: Array[Dictionary] = []  # [{path, id, sym, at}]
var _spells: Array[Dictionary] = []  # [{id, sym, on}]
var _mat := ShaderMaterial.new()

var _frame: TextureRect
var _light: TextureRect
var _win: TextureRect
var _marks: Control  # runy i płomienie
var _tiles: Control  # odwracane kamienie
var _altar: Control
var _slab: Control
var _niches: Control
var _stones: Control  # kamienne tabliczki (null – wnęki ołtarza)
var _icons: Control  # ikony komór nad wnękami – osobna warstwa z filtrem liniowym (rysunek 1 px)
var _plaque: Label
var _fly: Control
var _cost: HBoxContainer
var _cost_l: Label
var _cost_key := ""
var _stakes := BattleStakes.new()
var _note_t := STAKE_NOTE_S  # od zmiany stawki
var _count := {}  # id → ile razy rzucone ostatnim kręceniem
var _over := {}  # id → komora przeładowana
var _swap: ReelModeSwap  # wrota (null – `ui.reel_mode_swap.on` wyłączone)
var _held := false  # wrota trzymają wajchę
var _sounds: Array[Array] = []  # [chwila przemiany, dźwięk]
var _fade := 1.0  # przenikanie przy „Ogranicz ruch”
var _fade_to := 1.0
var _look := false  # wygląd bitewny już podmieniony
var _reveal := REVEAL
var _rise := RISE
var _runes_t := RUNES_T
var _candles_t := CANDLES_T


## Podpina skórę do panelu: rama tuż nad ramą v6 (`over`), ołtarz i odwracane kamienie nad całą resztą.
static func attach(to: SidePanelJ4, over: Node) -> BattleSkin:
	var s := BattleSkin.new()
	s.panel = to
	s.grid = to.reels()
	s.tabs = to.tabs()
	s.battle = to.get_node_or_null(^"BattleReels") as BattleReelView
	to.add_child(s)
	to.move_child(s, over.get_index() + 1)
	return s


func _init() -> void:
	name = "BattleSkin"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = ReelGrid.LAYER_SIZE
	visible = false
	variant = ""
	add_child(_stakes)  # przy budowie przechodzi do panelu, nad zegar i zasoby


func _ready() -> void:
	EventBus.phase_changed.connect(func(_p: Dictionary) -> void: _poll = 0.0)
	EventBus.reel_mode_changed.connect(func(_p: Dictionary) -> void: _poll = 0.0)
	EventBus.spell_cast.connect(_on_cast)
	EventBus.battle_reels_spun.connect(_on_spun)
	EventBus.battle_stake_changed.connect(func(_p: Dictionary) -> void: _note_t = 0.0)
	panel.lever().gui_input.connect(_on_lever_input)
	panel.lever().denied.connect(_on_denied)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _snap(false))
	battle.gate = shows


## Czy panel wygląda już jak tryb `live` (BattleReelView podmienia symbole dopiero wtedy). Bez wrót zawsze.
func shows(live: bool) -> bool:
	return _swap == null or _look == live


## Skóra na panelu (także w czasie przemiany) – sonda, testy.
func shown() -> bool:
	return _state != State.OFF


func morphing() -> bool:
	return _state == State.ENTER or _state == State.LEAVE


## Wejście za zamkniętymi wrotami – nowego panelu jeszcze nie widać.
func covered() -> bool:
	return _swap != null and _state == State.ENTER and _t < ReelModeSwap.at(true, "open")


## [czerwone, zielone] runy kręgu.
func runes() -> Vector2i:
	var n := _rune_count()
	return Vector2i(n - int(_purged), int(_purged))


## Wnęka świeci (rozbłysk albo trwające zaklęcie).
func niche_lit(id: String) -> bool:
	return _lit.has(id) or _mult.has(id) or float(_left.get(id, 0.0)) > 0.0


## Zaklęcie rzucone przed chwilą (bez trwających).
func just_cast(id: String) -> bool:
	return _lit.has(id)


## Komora pełna i czeka na kliknięcie (tak, jak ją widać: po zebraniu symboli).
func is_charged(id: String) -> bool:
	return _charged.has(id)


func charged_ids() -> Array:
	return _charged.keys()


## Pokazywane [naładowanie, próg] komory.
func charge_of(id: String) -> Vector2i:
	return Vector2i(int(_have.get(id, 0.0)), int(_need.get(id, 0.0)))


## Bębny jadą albo symbole lecą do komór – zaklęcia jeszcze nie odpaliły.
func gathering() -> bool:
	return _spun or _gain_t >= 0.0


## Środek wnęki zaklęcia (układ skóry = panelu); nieznane – środek rzędu wnęk.
func niche_center(id: String) -> Vector2:
	var e := UiAssets.entry(_id("altar"))
	var pts: Array = e["niches"]
	var n := BattleReelSystem.meter_ids().find(id)
	if _stones != null:
		n = _spells.find_custom(func(s: Dictionary) -> bool: return s["id"] == id)
	var known := n >= 0 and n < (pts.size() if _stones == null else _spells.size())
	var last := STONES.COUNT if _stones != null else mini(pts.size(), _spells.size())
	var at := spot(n) if known else (spot(0) + spot(last - 1)) * 0.5
	return at + Vector2(0, float(e["cut"]))


## Obrys komory zaklęcia (układ skóry): tabliczka albo wnęka z paskiem.
func niche_box(id: String) -> Rect2:
	var c := niche_center(id)
	if _stones == null:
		return Rect2(c + NICHE_BOX.position, NICHE_BOX.size)
	var b := STONES.box(maxi(0, _spells.find_custom(func(s: Dictionary) -> bool: return s["id"] == id)))
	return Rect2(c + b.position - STONES.icon_center(b), b.size)


## Środek ikony `i`-tego zaklęcia (układ ołtarza).
func spot(i: int) -> Vector2:
	if _stones != null:
		return STONES.icon_center(STONES.box(i))
	return _v2(UiAssets.entry(_id("altar"))["niches"][i])


## Komora właśnie odpaliła – mruga.
func flashing(id: String) -> bool:
	var u := float(_lit.get(id, INF))
	return not Settings.reduce_motion and u < (OVER_S if _over.get(id, false) else FLASH_S) \
		and int(u / FLASH_BLINK_S) % 2 == 0


# --- stan ------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_step_swap()
	_step_fade(delta)
	if _state == State.OFF and not BattleReelSystem.active():
		if panel.is_visible_in_tree():
			_remember()
		return
	_t += delta
	_clock += delta
	_note_t += delta
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_S
		_sync()
	_dress_hood(_look if _swap != null else _state != State.OFF)
	match _state:
		State.OFF:
			return
		State.ENTER:
			if _t >= (ENTER_S if _swap == null else ReelModeSwap.at(true, "end")):
				_settle()
				if _swap != null and _variant_view != null and _variant_view.has_method(&"strike"):
					_variant_view.call(&"strike")
		State.LEAVE:
			if _t >= (LEAVE_S if _swap == null else ReelModeSwap.at(false, "end")):
				_snap(false)
				return
		State.ON:
			if _spells.any(func(s: Dictionary) -> bool: return s["sym"] == grid.symbol_at(0)):
				_remember()  # po walce siatka zwykłych symboli może wrócić klatkę przed powrotem ramy
	_step_spells(delta)
	_step_gain(delta)
	_step_ring(delta)
	_pose()


func _sync() -> void:
	var live := BattleReelSystem.active() and Run.is_alive
	if live:
		_data = Run.battle.to_json()
		_stakes.sync(_data)
		_read_ring()
		_read_spells()
		_read_meters()
	elif _state == State.ON and not grid.busy():  # po walce: krąg odczyniony, zaklęcia zdjęte
		_purge_goal = _rune_count() if Run.is_alive else _purge_goal
		_left.clear()
		_mult.clear()
	if live and _state == State.OFF and _free() and (_swap == null or not grid.busy()):
		_begin(true)
	elif not live and (_state == State.ON or _state == State.ENTER and _swap == null) and not grid.busy() \
			and not battle.winning():
		if Settings.reduce_motion or not Run.phase.phase in PhaseHud.DECISIONS or not Run.is_alive:
			_begin(false)
		else:
			_hold = _swap == null and _rest.size() == ReelGrid.COLS * ReelGrid.ROWS


## Wrota: budują się przy pierwszym włączonym `ui.reel_mode_swap.on`; wygląd zmienia się pod nimi.
func _step_swap() -> void:
	var on := ReelModeSwap.enabled()
	if on and _swap == null and _state == State.OFF:
		_swap = ReelModeSwap.new()
		panel.add_child(_swap)
		var menu := panel.get_node_or_null(^"MenuCorner")
		if menu != null:
			panel.move_child(_swap, menu.get_index())  # nad całym panelem, pod przyciskiem menu
		_look = false
	elif not on and _swap != null and _state == State.OFF:
		_swap.queue_free()
		_swap = null
		_reveal = REVEAL
		_rise = RISE
		_runes_t = RUNES_T
		_candles_t = CANDLES_T
	if _swap == null:
		return
	var enter := _state == State.ENTER
	if morphing():
		_set_look(enter == (_t >= ReelModeSwap.at(enter, "swap")))
		while not _sounds.is_empty() and _t >= float(_sounds[0][0]):
			AudioHub.play(str(_sounds.pop_front()[1]))
	if morphing() and _t < ReelModeSwap.at(enter, "free"):
		_held = true
		panel.lever().busy = true
	else:
		_free_lever()
	_swap.pose(_t if morphing() else -1.0, enter, _look)


## Osie skóry pod wrota: rama i ołtarz cięciem w chwili `swap`, światła przy rozejściu (powrót: gasną przy wjeździe).
func _swap_axes() -> void:
	var cut: Array[Vector2] = []
	for enter: bool in [true, false]:
		var s := ReelModeSwap.at(enter, "swap")
		cut.append(Vector2(s, s + SWAP_CUT))
	var open := ReelModeSwap.at(true, "open")
	var out := Vector2(0.0, ReelModeSwap.at(false, "shut"))
	_reveal = cut
	_rise = cut
	_runes_t = [Vector2(open, ReelModeSwap.at(true, "snap")), out]
	_candles_t = [Vector2(open, ReelModeSwap.at(true, "end")), out]


## „Ogranicz ruch”: skóra przenika się z panelem pod spodem.
func _step_fade(delta: float) -> void:
	if _fade == _fade_to:
		return
	_fade = move_toward(_fade, _fade_to, delta / maxf(ReelModeSwap.fade_s(), 0.001))
	if _fade_to == 0.0 and _fade == 0.0:
		_snap(false)
		return
	if _fade == 1.0:
		_show_tabs(false)
	_show_fade()


func _show_fade() -> void:
	for c: Control in [self, _altar, _stakes, _fly]:
		if c != null:
			c.modulate.a = _fade


func _set_look(on: bool) -> void:
	if _look != on:
		_look = on
		battle.resync()
		if _swap != null and morphing():
			_show_tabs(not on)


## Kaptur w niszy tarczy – wariant z wpisem `battle_<wariant>_hood`; reszta nosi zwykły.
func _dress_hood(on: bool) -> void:
	var crest := panel.get_node_or_null(^"Crest") as PanelCrest
	if crest == null:
		return
	var ids: Array[StringName] = [_id("hood"), _id("hood_fx")]
	crest.hood().dress(ids if on and UiAssets.has(ids[0]) else ([] as Array[StringName]))


## Maszyna bonusowa zajmuje cały panel – przemiana po niej.
func _free() -> bool:
	return Run.reels.mode == ReelSystem.MODE_NORMAL and not Hourglass.anim_running(Hourglass.PAUSE_REELS_BONUS_ANIM)


func _begin(enter: bool) -> void:
	_build()
	if enter:
		_peak = 0
		_read_ring()
		_read_spells()
		_read_meters()
		_purged = 0.0
		if tabs != null:
			tabs.close()
	if Settings.reduce_motion:
		_begin_calm(enter)
		return
	if _swap != null:
		_swap_axes()
		_sounds = [[ReelModeSwap.at(enter, "shut"), SND_SLAM]]
		if enter:
			_sounds.append([ReelModeSwap.at(true, "open"), SND_ARC])
	_state = State.ENTER if enter else State.LEAVE
	_t = 0.0
	_hold = false
	_flip = _swap == null and not grid.busy() and _rest.size() == ReelGrid.COLS * ReelGrid.ROWS
	visible = true
	_altar.visible = true
	_fly.visible = true
	_altar.mouse_filter = Control.MOUSE_FILTER_STOP if enter else Control.MOUSE_FILTER_IGNORE
	_show_tabs(enter or _swap == null)
	_pose()


## „Ogranicz ruch”: bez wrót – przenikanie; stara przemiana podmienia od razu.
func _begin_calm(enter: bool) -> void:
	if _swap == null:
		_snap(enter)
	elif enter:
		_snap(true)
		_show_tabs(true)  # znikną, gdy ołtarz przestanie prześwitywać
		_fade = 0.0
		_show_fade()
	elif _fade_to > 0.0:
		_fade_to = 0.0
		_set_look(false)
		_show_tabs(true)
		_altar.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Stan końcowy bez animacji.
func _snap(on: bool) -> void:
	_set_look(on)
	if not on:
		_wait.clear()
		_lit.clear()
		_left.clear()
		_mult.clear()
		_spun = false
		_end_gain()
	if not _built:
		return
	visible = on
	_hold = false
	_fade = 1.0
	_fade_to = 1.0
	_show_fade()
	_altar.visible = on
	_tiles.visible = false
	_fly.visible = on
	_stakes.visible = false
	if on:
		_altar.mouse_filter = Control.MOUSE_FILTER_STOP
		_purged = _purge_goal
		_settle()
		_pose()
	else:
		_free_lever()
		_dress_hood(false)
		_state = State.OFF
		if _stones != null:
			_only_souls(false)
		_show_tabs(true)


func _settle() -> void:
	_free_lever()
	_state = State.ON
	_flip = false
	_show_tabs(false)


## Wrota trzymały wajchę – oddają ją, chyba że bębny jadą.
func _free_lever() -> void:
	if _held:
		_held = false
		panel.lever().busy = grid.busy()


## Pod ołtarzem zakładki są schowane – na wyższym oknie wnęka stoi niżej i wystawałaby spod niego.
func _show_tabs(on: bool) -> void:
	if tabs != null:
		tabs.visible = on


## Symbole spoczynku – pierwsza strona odwracanych kamieni.
func _remember() -> void:
	if grid.busy():
		return
	_rest.clear()
	for i in ReelGrid.COLS * ReelGrid.ROWS:
		_rest.append(grid.symbol_at(i))


# --- krąg i wnęki ----------------------------------------------------------------------------------------------

## Kręcenie w ruchu nie zdradza ciosów zaklęcia – krąg czeka na bębny.
func _read_ring() -> void:
	var p := Run.phase
	var todo := p.to_spawn + p.queue
	_peak = maxi(_peak, todo)
	if grid.busy():
		return
	var left := float(p.boss_hp) / p.boss_hp_max if p.boss_hp_max > 0 else float(todo) / maxi(1, _peak)
	var n := _rune_count()
	_purge_goal = n - ceili(clampf(left, 0.0, 1.0) * n)


func _step_ring(delta: float) -> void:
	if _state != State.ON:
		return
	if Settings.reduce_motion or _purged > _purge_goal:
		_purged = _purge_goal
	else:
		_purged = minf(_purge_goal, _purged + delta / PURGE_STEP_S)


func _on_cast(p: Dictionary) -> void:
	var id := str(p["id"])
	_count[id] = int(p.get("count", 1))
	_over[id] = bool(p.get("overload", false))
	if str(p.get("trigger", "")) != BattleReelSystem.BattleTrigger.BY_MANUAL:
		_wait.append(id)
		return
	_lit[id] = 0.0  # klik gracza nie czeka na bębny
	_read_spells()
	_read_chambers(Run.battle.meters_json().filter(func(m: Dictionary) -> bool: return m["id"] == id))


func _read_spells() -> void:
	var bounty: Dictionary = _data.get("bounty", {})
	var paying := PhaseSpellRow.bounty_spell(bounty)
	for s in _spells:
		var id: String = s["id"]
		if id in _wait:
			continue
		_left[id] = BattleReelSystem.spell_left_s(id)
		if id == paying:
			_mult[id] = float(bounty["mult"])
		else:
			_mult.erase(id)


## Zbieranie symboli do komór (`lines` – dawna zasada trafionych linii).
func _collects() -> bool:
	return str(_data.get("mode", "lines")) == "collect"


## Stan komór prosto z danych, o ile nie trwa kręcenie ani zbieranie.
func _read_meters() -> void:
	if _spun or _gain_t >= 0.0 or not _built:
		return
	_read_chambers(_data.get("meters", []))
	var cost: Dictionary = _data.get("cost", {})
	_cost_key = str(cost.keys()[0]) if str(_data.get("pay", PAY_CHARGES)) != PAY_CHARGES and not cost.is_empty() else ""
	if _cost_key != "":
		_cost_l.text = str(int(cost[_cost_key]))
		var rich := Run.currency_value(StringName(_cost_key)) >= int(cost[_cost_key])
		_cost_l.add_theme_color_override(&"font_color", Pal.BONE_SHADE if rich else Pal.ALARM)
		var icon := _cost.get_child(0) as TextureRect
		if COST_ICONS.has(_cost_key):
			ResourceRowJ4.fit_icon(icon, CurrencySkin.icon(COST_ICONS[_cost_key]), COST_ICON_H)
		_cost.reset_size()
		var bridge := _v2(UiAssets.entry(_id("frame"))["bridge"])
		_cost.position = (bridge - _cost.size * 0.5).round()


func _read_chambers(list: Array) -> void:
	var manual := BattleReelSystem.BattleTrigger.manual()
	for m: Dictionary in list:
		var id := str(m["id"])
		_have[id] = float(m["have"])
		_need[id] = float(m["need"])
		if manual and bool(m.get("ready", false)):
			_charged[id] = true
		else:
			_charged.erase(id)


func _on_spun(_p: Dictionary) -> void:
	if _held and _state == State.ENTER:  # bot nie czeka na wrota
		_snap(true)
	_end_gain()
	_wait.clear()
	_spun = true


## Bębny stanęły: symbole komór ruszają z pól do wnęk.
func _begin_gain() -> void:
	_spun = false
	_data = Run.battle.to_json()
	_gain = (_data.get("last", {}) as Dictionary).get("gained", {}) if _collects() else {}
	if _gain.is_empty() or Settings.reduce_motion or _state != State.ON:
		_end_gain()
		return
	_gain_t = 0.0
	for i in ReelGrid.COLS * ReelGrid.ROWS:
		var n := _spells.find_custom(func(s: Dictionary) -> bool: return s["sym"] == grid.symbol_at(i))
		if n >= 0 and _gain.has(_spells[n]["id"]):
			var to := spot(n) + _altar.position
			_flights.append({"path": LANE.path(grid.cell_center(i), to, CENTER), "id": _spells[n]["id"],
				"sym": _spells[n]["sym"], "at": FLY_STEP_S * _flights.size()})


func _step_gain(delta: float) -> void:
	if _spun and not grid.busy():
		_begin_gain()
	elif _gain_t >= 0.0:
		_gain_t += delta
		if _gain_t >= _landed_s() + COUNT_S:
			_end_gain()


func _landed_s() -> float:
	return FLY_S + FLY_STEP_S * maxi(0, _flights.size() - 1)


## Koniec zbierania: komory jak w danych, pełne odpalają.
func _end_gain() -> void:
	_gain_t = -1.0
	_gain = {}
	_flights.clear()
	if _state != State.OFF and _state != State.LEAVE:
		_read_meters()


## Pokazywane napełnienie komory (0…1); w czasie zwijania „+N” rośnie, pełna czeka na rozbłysk.
func fill_of(id: String) -> float:
	var need := float(_need.get(id, 0.0))
	if need <= 0.0:
		return 0.0
	return clampf((float(_have.get(id, 0.0)) + float(_gain.get(id, 0)) * _count_part()) / need, 0.0, 1.0)


func _count_part() -> float:
	return clampf((_gain_t - _landed_s()) / COUNT_S, 0.0, 1.0) if _gain_t >= 0.0 else 0.0


## „+N” przy komorze: rośnie z każdym doleciałym symbolem (z mnożnikiem stawki), potem zwija się do zera.
func gain_shown(id: String) -> int:
	if _gain_t < 0.0:
		return 0
	var n := 0
	var all := 0
	for f in _flights:
		if f["id"] == id:
			all += 1
			if _gain_t >= float(f["at"]) + FLY_S:
				n += 1
	return ceili(float(_gain.get(id, 0)) * n / maxi(1, all) * (1.0 - _count_part()))


## Jadące bębny: klik w wajchę tylko je zatrzymuje.
func _on_lever_input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT and _stop_reels():
		panel.lever().accept_event()


func _input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_SPACE and is_visible_in_tree() and _stop_reels():
		get_viewport().set_input_as_handled()


func _stop_reels() -> bool:
	if _state != State.ON or not _spun or not grid.spinning or panel.lever().is_moving():
		return false
	grid.skip_play()
	return true


func _step_spells(delta: float) -> void:
	for id: String in _lit.keys():
		_lit[id] = float(_lit[id]) + delta
		if float(_lit[id]) >= LIT_S:
			_lit.erase(id)
	if _wait.is_empty() or grid.busy() or _spun or _gain_t >= 0.0 or _state == State.LEAVE:
		return
	for id in _wait:
		_lit[id] = 0.0
	_wait.clear()
	_read_spells()


# --- poza warstw -----------------------------------------------------------------------------------------------

func _pose() -> void:
	var k := 1 if _state == State.LEAVE else 0
	var moving := morphing()
	var r := 9999.0
	if moving:
		var u := _ease(_part(_reveal[k]))
		r = snappedf(lerpf(R_FROM, R_TO, 1.0 - u if k == 1 else u), R_STEP)
		if (k == 0 and _t < _reveal[0].x) or (k == 1 and u >= 1.0):
			r = -9999.0
		elif u >= 1.0 or (k == 1 and u <= 0.0):
			r = 9999.0
	_mat.set_shader_parameter(&"radius", r)
	_light.modulate.a = float(_candles_on()) / _points().size()
	_light.visible = _light.modulate.a > 0.0
	_win.visible = _state == State.ON and battle.winning()
	_win.modulate.a = 1.0 if Settings.reduce_motion or int(_clock / WIN_BLINK_S) % 2 == 0 else WIN_LOW
	_pose_altar(k, moving)
	_tiles.visible = _hold or moving and _flip and not grid.busy()
	_tiles.queue_redraw()
	_marks.queue_redraw()
	_niches.queue_redraw()
	_icons.queue_redraw()
	_fly.queue_redraw()
	if _variant_view != null:
		_variant_view.call(&"pose")
	var bridge := _state == State.ON or _swap != null and _look
	_stakes.visible = bridge and _stakes.any() and not _hold
	_cost.visible = bridge and _cost_key != "" and not _stakes.any() and _stones == null
	if _stones != null:
		_only_souls(bridge)
	_plaque.text = _plaque_text()
	var calm := _lit.is_empty() and not _stake_note()
	_plaque.add_theme_color_override(&"font_color", Pal.ASH_LIGHT if calm else Pal.BONE)
	var big := _plaque.get_theme_font_size(&"font_size", &"LabelTitle")
	var fits := _plaque.get_theme_font(&"font").get_string_size(_plaque.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1,
		big).x <= _plaque.size.x
	_plaque.theme_type_variation = &"LabelTitle" if fits else &"LabelLabel"


## Pod zegarem sam duch z wartością.
func _only_souls(on: bool) -> void:
	var row := panel.get_node_or_null(^"Resources") as ResourceRowJ4
	if row != null:
		row.solo(&"souls" if on else &"", _stakes.shown())


## Korba bez Dusz na koncie: duch w liczniku kręci się na boki.
func _on_denied() -> void:
	var row := panel.get_node_or_null(^"Resources") as ResourceRowJ4
	if row != null and _built and _stones != null and shows(true) and not _can_pull():
		row.shake(&"souls")


## Stać na kręcenie za wybraną stawkę.
func _can_pull() -> bool:
	if _stakes.any():
		return _stakes.can_pay(clampi(_stakes.level - 1, 0, _stakes.count() - 1))
	return _cost_key == "" or Run.currency_value(StringName(_cost_key)) >= int(_data["cost"][_cost_key])


func _pose_altar(k: int, moving: bool) -> void:
	var cut := float(UiAssets.entry(_id("altar"))["cut"])
	_altar.position.y = cut
	_altar.size = Vector2(_frame.size.x, maxf(0.0, panel.size.y - cut))
	var dy := 0.0
	if moving:
		var u := _part(_rise[k])
		dy = (1.0 - u if k == 0 else u * u) * _altar.size.y  # wjazd równy (kamień po kamieniu), opadanie z rozpędem
		if k == 0 and u >= 1.0 and _t < _rise[0].y + THUD_S:
			dy = THUD_PX
	_slab.position.y = roundf(dy)


func _part(span: Vector2) -> float:
	return clampf((_t - span.x) / (span.y - span.x), 0.0, 1.0)


static func _ease(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)


## Ile świec się pali (wejście: po kolei, powrót: gasną prawie razem).
func _candles_on() -> int:
	var n := _points().size()
	match _state:
		State.ENTER:
			return int(_part(_candles_t[0]) * n)
		State.LEAVE:
			return n - ceili(_part(_candles_t[1]) * n)
	return n


func _runes_on() -> int:
	var n := _rune_count()
	match _state:
		State.ENTER:
			return int(_part(_runes_t[0]) * n)
		State.LEAVE:
			return n - ceili(_part(_runes_t[1]) * n)
	return n


func _plaque_text() -> String:
	var last := ""
	var best := LIT_S
	for id: String in _lit:
		if float(_lit[id]) < best:
			best = _lit[id]
			last = id
	if last == "":
		return _stakes.effect_text() if _stake_note() else tr("UI_FORM_COMPANY")
	var text := tr("UI_SPELL_%s_NAME" % last.to_upper())
	return text + " ×%d" % int(_count[last]) if int(_count.get(last, 1)) > 1 else text


## Tabliczka mówi, co daje stawka: chwilę po zmianie, a przy przeładowaniu cały czas.
func _stake_note() -> bool:
	return _stakes.any() and (_note_t < STAKE_NOTE_S or _stakes.overloads()) and _state == State.ON and not _hold


# --- rysowanie -------------------------------------------------------------------------------------------------

func _draw_marks() -> void:
	if _variant_view != null:
		return
	var e := UiAssets.entry(_id("runes"))
	var tex := UiAssets.texture(_id("runes"))
	var cell := _v2(e["cell_size"])
	var org: Array = e["origins"]
	for i in _runes_on():
		var row := 1 if i < int(_purged) else 0
		_marks.draw_texture_rect_region(tex, Rect2(_v2(org[i]), cell), Rect2(Vector2(i, row) * cell, cell))
	var f := UiAssets.entry(_id("flame"))
	tex = UiAssets.texture(_id("flame"))
	cell = _v2(f["cell_size"])
	var on := _candles_on()
	var pts := _points()
	for i in pts.size():
		var frame := _flame_frame(i, on, f)
		if frame >= 0:
			var at := _v2(pts[i]) - Vector2(cell.x * 0.5 - 1.0, cell.y)
			_marks.draw_texture_rect_region(tex, Rect2(at, cell), Rect2(Vector2(frame * cell.x, 0), cell))


## Klatka płomienia świecy `i` (−1 – nic): zapłon, pętla w innym miejscu dla każdej, po zgaszeniu dymek.
func _flame_frame(i: int, on: int, f: Dictionary) -> int:
	if i < on:
		if _state == State.ENTER:
			var lit_at: float = lerpf(_candles_t[0].x, _candles_t[0].y, float(i + 1) / _points().size())
			if _t - lit_at < SPARK_S:
				return int(f["spark"])
		return 0 if Settings.reduce_motion else (int(_clock * FLAME_FPS) + i * 3) % int(f["loop"])
	if _state != State.LEAVE:
		return -1
	var k := int(_t / SMOKE_S)
	return int(f["smoke"][k]) if k < (f["smoke"] as Array).size() else -1


## Kamienie kolumn odwracają się po kolei: stary symbol → krawędź → nowy (to, co w tej chwili ma ReelGrid).
func _draw_tiles() -> void:
	var k := 1 if _state == State.LEAVE else 0
	for c in ReelGrid.COLS:
		var u: float = -1.0 if _hold else (_t - FLIP_AT[k] - FLIP_STEP[k] * c) / FLIP_S[k]
		if u >= 1.0:
			continue
		var turn := absf(1.0 - 2.0 * clampf(u, 0.0, 1.0))
		for r in ReelGrid.ROWS:
			var i := r * ReelGrid.COLS + c
			_draw_tile(i, _rest[i] if u < 0.5 else grid.symbol_at(i), turn)


func _draw_tile(i: int, sym: String, turn: float) -> void:
	var box := grid.cell_rect(i)
	if turn < 1.0:
		_tiles.draw_rect(box.grow(4.0), Pal.VOID_DEEP)
	var h := maxf(SQUASH_STEP * 2.0, snappedf(box.size.y * turn, SQUASH_STEP))
	var y := roundf(box.get_center().y - h * 0.5)
	_tiles.draw_texture_rect(grid.tile(i), Rect2(box.position.x, y, box.size.x, h), false)
	if not UiAssets.has(StringName(SYM % sym)):
		return
	var tex := grid.sym_texture(sym)
	var s := tex.get_size()
	var sh := maxf(SQUASH_STEP, snappedf(s.y * turn, SQUASH_STEP))
	var c := box.get_center()
	_tiles.draw_texture_rect(tex, Rect2((c - Vector2(s.x, sh) * 0.5).round(), Vector2(s.x, sh)), false)


func _draw_niches() -> void:
	var e := UiAssets.entry(_id("altar"))
	var pts: Array = e["niches"]
	var bar: Array = e["bar"]
	var glow := UiAssets.texture(_id("niche"))
	var dy := float(UiAssets.entry(_id("niche"))["dy"])
	for i in mini(pts.size(), _spells.size()):
		var at := _v2(pts[i])
		var s := _spells[i]
		var id: String = s["id"]
		var lit := niche_lit(id)
		var over := _lit.has(id) and bool(_over.get(id, false))
		var flash_s := OVER_S if over else FLASH_S
		var flash := lit and not Settings.reduce_motion and float(_lit.get(id, flash_s)) < flash_s \
			and int(float(_lit[id]) / FLASH_BLINK_S) % 2 == 0
		if lit:
			_niches.draw_texture(glow, Vector2(at.x - glow.get_width() * 0.5, dy).round())
			if flash:
				_niches.draw_texture(glow, Vector2(at.x - glow.get_width() * 0.5, dy).round(), Color(Pal.BONE, 0.6))
		if over:
			_draw_overload(Rect2(at.x + float(bar[0]) - 8.0, dy + 34.0, float(bar[2]) + 16.0, 128.0), at,
				float(_lit[id]) / OVER_S)
		var full := float(bar[2])
		var w := snappedf(full * fill_of(id), 2.0)
		var track := Rect2(at.x + float(bar[0]), float(bar[1]), full, float(bar[3]))
		if flash:
			_niches.draw_rect(track, Pal.BONE)  # pełna komora odpala, potem pasek pokazuje resztę
		elif w > 0.0:
			_niches.draw_rect(Rect2(track.position, Vector2(w, track.size.y)), Pal.GRACE_DARK)
			_niches.draw_rect(Rect2(track.position, Vector2(w, 2.0)), Pal.GRACE)
		var n := gain_shown(id)
		if n > 0:
			_say(_niches, "+%d" % n, Vector2(at.x, dy + GAIN_DY))
		elif _mult.has(id):
			_say(_niches, PhaseSpellRow.mult_text(_mult[id]), Vector2(at.x, dy + GAIN_DY))


func _draw_icons() -> void:
	var pts: Array = UiAssets.entry(_id("altar"))["niches"]
	for i in mini(pts.size(), _spells.size()):
		var s := _spells[i]
		var tint := Color.WHITE if niche_lit(s["id"]) or is_charged(s["id"]) else Pal.FLESH.lerp(Pal.PANEL, ICON_DIM)
		if not s["on"]:
			tint = Pal.PANEL
		var box := Rect2((_v2(pts[i]) - Vector2.ONE * ICON * 0.5).round(), Vector2.ONE * ICON)
		_icons.draw_texture_rect(UiAssets.texture(StringName(SYM % s["sym"])), box, false, tint)


## Przeładowana komora: czerwona ramka przez cały rozbłysk i promienie strzelające z ikony.
func _draw_overload(box: Rect2, at: Vector2, u: float) -> void:
	_niches.draw_rect(box, Color(Pal.BLOOD, 0.4))
	_niches.draw_rect(box.grow(RAY_U), Pal.VOID, false, RAY_U)
	_niches.draw_rect(box, Pal.ALARM, false, RAY_U)
	if u >= 1.0 or Settings.reduce_motion:
		return
	for i in RAYS:
		var dir := Vector2.from_angle(TAU * (i + 0.5) / RAYS)
		var from := lerpf(26.0, 78.0, u)
		for k in 6:
			var p := (at + dir * (from + k * RAY_U * 1.5)).snapped(Vector2.ONE * RAY_U)
			_niches.draw_rect(Rect2(p, Vector2.ONE * RAY_U * (1.0 if k < 3 else 2.0)), Pal.BONE if u < 0.5 else Pal.ALARM)


func _say(ci: Control, text: String, at: Vector2) -> void:
	var f := _plaque.get_theme_font(&"font")
	var px := _plaque.get_theme_font_size(&"font_size")
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := Vector2(at.x - w * 0.5, at.y).round()
	ci.draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Pal.INK)
	ci.draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.BONE)


## Symbole w locie: spod symboli bębnów w bok i korytarzem przy krawędzi panelu, z rozpędem, w kratce symbolu;
## maleją do rozmiaru ikony komory.
func _draw_fly() -> void:
	if _gain_t < 0.0:
		return
	for f in _flights:
		var u := (_gain_t - float(f["at"])) / FLY_S
		if u < 0.0 or u >= 1.0:
			continue
		u = u * u
		var at := LANE.at(f["path"], u)
		var tex := UiAssets.texture(StringName(SYM % f["sym"])) if u > 0.35 else grid.sym_texture(f["sym"])
		var side := ICON if u > 0.35 else tex.get_width() * 1.0  # dwa rozmiary w kratce, bez płynnego skalowania
		var box := Vector2.ONE * side
		_fly.draw_texture_rect(tex, Rect2((at - box * 0.5).snapped(Vector2.ONE * FLY_GRID), box), false)
	if not grid.busy():
		for i in ReelGrid.COLS * ReelGrid.ROWS:
			grid.draw_symbol(_fly, i, grid.cell_center(i))


# --- budowa ----------------------------------------------------------------------------------------------------

func _build() -> void:
	if _built:
		return
	_built = true
	_pick_variant()
	for s: Dictionary in BattleReelSystem.symbols():
		var id := str(s["spell"])  # zaklęcie do odblokowania (jeszcze bez komory) nie ma kamienia
		_spells.append({"id": id, "sym": str(s["id"]), "on": id in BattleReelSystem.meter_ids()})
	var room := (UiAssets.entry(_id("altar"))["niches"] as Array).size()
	var plain := STONES.wanted()
	_stakes.plain = plain
	var live := _spells.filter(func(s: Dictionary) -> bool: return s["on"])
	if plain:  # kamienie: same grające zaklęcia, reszta slotów pusta albo zablokowana
		_spells = live.slice(0, STONES.COUNT)
	else:
		_spells = (live + _spells.filter(func(s: Dictionary) -> bool: return not s["on"])).slice(0, room)
	_frame = _piece("Frame", "frame", self)
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"size_px", _frame.size)
	_mat.set_shader_parameter(&"center", CENTER)
	_mat.set_shader_parameter(&"glow", Pal.GRACE)
	_mat.set_shader_parameter(&"core", Pal.BONE)
	_frame.material = _mat
	_light = _piece("Light", "light", self)
	_win = _piece("Win", "win", self)
	_marks = _layer("Marks", _draw_marks, self)
	if _variant_view != null:
		add_child(_variant_view)
		_variant_view.call(&"setup", self)
	_tiles = _layer("Tiles", _draw_tiles, null)
	panel.add_child(_tiles)
	panel.move_child(_tiles, battle.get_index() + 1)
	_altar = Control.new()
	_altar.name = "BattleAltar"
	_altar.clip_contents = true
	panel.add_child(_altar)
	if tabs != null:
		panel.move_child(_altar, tabs.get_index() + 1)
	_fly = _layer("Fly", _draw_fly, null)
	UiAssets.linear(_fly)
	panel.add_child(_fly)
	panel.move_child(_fly, _altar.get_index() + 1)
	_stakes.reparent(panel, false)
	panel.move_child(_stakes, _altar.get_index())
	_stakes.sync(Run.battle.to_json())
	_stakes.position = Vector2(roundf(CENTER.x - _stakes.size.x * 0.5), STAKES_Y_PLAIN if plain else STAKES_Y)
	_slab = Control.new()
	_slab.name = "Slab"
	_slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_altar.add_child(_slab)
	var stone := _piece("Stone", "altar", _slab)
	var wall := _piece("Wall", "fill", _slab)
	wall.stretch_mode = TextureRect.STRETCH_TILE
	wall.position.y = stone.size.y
	wall.size.y = ReelGrid.LAYER_SIZE.y  # wyższe okno; resztę obcina clip
	_niches = _layer("Niches", _draw_niches, _slab)
	_icons = _layer("Icons", _draw_icons, _niches)
	UiAssets.linear(_icons)
	if plain:
		_stones = STONES.attach(self)
		_niches.visible = false
	var slots: Control = SKILL_SLOTS.attach(self)
	if plain:
		_stones.slots = slots
	_plaque = UiBits.label("", &"LabelTitle", Pal.ASH_LIGHT)
	_plaque.name = "Plaque"
	_plaque.visible = not plain
	_plaque.uppercase = true
	_plaque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plaque.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var at: Array = UiAssets.entry(_id("altar"))["plaque"]
	_slab.add_child(_plaque)
	_cost = UiBits.hbox(int(COST_GAP))
	_cost.name = "Cost"
	_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cost.alignment = BoxContainer.ALIGNMENT_CENTER
	_cost.add_child(TextureRect.new())
	_cost_l = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	_cost.add_child(_cost_l)
	add_child(_cost)
	_plaque.position = Vector2(float(at[0]), float(at[1]))
	_plaque.size = Vector2(float(at[2]), float(at[3]))


func _pick_variant() -> void:
	var id := str(DB.balance.get_value("ui.battle_panel.variant", "old"))
	if VARIANTS.has(id) and ResourceLoader.exists(VARIANTS[id]):
		variant = id
		_variant_view = (load(VARIANTS[id]) as GDScript).new() as Control


func _piece(n: String, part: String, to: Node) -> TextureRect:
	var r := TextureRect.new()
	r.name = n
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture = UiAssets.texture(_id(part))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP
	r.size = r.texture.get_size()
	UiAssets.apply_filter(r, _id(part))
	to.add_child(r)
	return r


func _layer(n: String, f: Callable, to: Node) -> Control:
	var l := Control.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.size = ReelGrid.LAYER_SIZE
	l.draw.connect(f)
	if to != null:
		to.add_child(l)
	return l


static func _id(part: String) -> StringName:
	if variant != "":
		var own := StringName(VARIANT_ID % [variant, part])
		if UiAssets.has(own):
			return own
	return StringName(ID % part)


static func _points() -> Array:
	return UiAssets.entry(_id("flame"))["points"]


func _rune_count() -> int:
	if _variant_view != null:
		return int(_variant_view.call(&"ring_count"))
	return (UiAssets.entry(_id("runes"))["origins"] as Array).size()


static func _v2(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))
