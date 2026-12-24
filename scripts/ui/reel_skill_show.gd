# ReelSkillShow – jedna „umiejętność z automatu” od strony wyglądu: symbol, oś czasu, dźwięki, światło sceny i własne
# warstwy. Ramę (żar pól → błysk → pas z nazwą → mapa → koniec) prowadzi ReelSkillFx; tu tylko to, czym umiejętności
# się różnią. Nowa umiejętność = podklasa + wpis w ReelSkillFx.SHOWS. Czas `t` = sekundy od startu pokazu,
# `ts` = od początku części na mapie (t − t_map). Czysty pokaz: nie zna stanu gry.
class_name ReelSkillShow
extends RefCounted

const K := preload("res://scripts/ui/j4/reel_win_fx_kit.gd")

var fx: ReelSkillFx
var sym := "bolt"
var name_key := ""
var tapes := {}  # id → Texture2D; oddawane po pokazie

# --- oś (s)
var cell_at: Array[float] = [0.0, 0.20, 0.40]  # zapłon kolejnych pól
var t_build := 0.34  # od tej chwili symbole drżą, żar rośnie
var t_suck := 0.62
var t_cast := 0.72
var flash_s := 0.34
var plate_hold := 0.72  # ile trwa pas z nazwą
var t_map := 0.95  # początek części na mapie
var map_s := 3.15
var fade_s := 0.90  # wygaszenie; światło wraca szybciej (light_back_s)
var light_back_s := 0.75

# --- wygląd ramy
var flash_a := 0.50
var c_glow := Pal.ASH_LIGHT  # żar pól
var c_edge := Pal.ASH_LIGHT  # krawędź pasa, smuga liter
var c_flash := Pal.BONE
var torn := 20.0  # jak głęboko poszarpany pas (px); 0 = równe cięcie
var band_up := true  # pas po zamknięciu ucieka w górę
var rm_plate_s := 0.0  # „Ogranicz ruch”: nazwa schodzi po tylu s, potem sam efekt (0 – stoi do końca)
var rm_hold_s := ReelSkillFx.RM_HOLD_S
var over_when_still := false  # „Ogranicz ruch”: warstwy wierzchnie zostają nad pasem
var sfx_charge := ""
var sfx_cast := ""


## Wczytanie taśm w tle.
func request() -> void:
	ReelSkillTape.request(tape_ids())


func tape_ids() -> Array[StringName]:
	return []


## Materiał prostokąta światła (czyta gotowy obraz sceny).
func light_material() -> ShaderMaterial:
	return null


## Własne warstwy: fx.add_layer(...) / fx.add_floor(...).
func build() -> void:
	pass


## Rozkład zdarzeń na polu gry (`field` – posadzka, px ekranu).
func plan(_field: Rect2, _opts: Dictionary) -> void:
	pass


## Dźwięki i sygnały w trakcie części na mapie.
func tick(_ts: float) -> void:
	pass


## Zdarzenia przy „Ogranicz ruch” (t – od startu pokazu).
func tick_still(_t: float) -> void:
	pass


## Parametry światła ponad wspólne (panel_x, dim_*, shake, time_s).
func light(_m: ShaderMaterial, _ts: float, _f: float) -> void:
	pass


## Przyciemnienie pola / automatu po błysku (przed nim wspólne: zapada ciemność).
func dark_field() -> float:
	return 0.5


func dark_panel() -> float:
	return lerpf(0.55, 0.35, fx.span(t_cast, t_map))


func shake(_ts: float) -> float:
	return 0.0


## Sprzątanie po pokazie (np. przywrócenie tempa animacji).
func end() -> void:
	pass


## Bryły Maszyn z opcji `machines` ({art: TextureRect, anim: UiAnim}), które nadal stoją na scenie.
func machines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Dictionary in fx.opts().get("machines", []):
		if is_instance_valid(m.get("art")) and (m["art"] as TextureRect).is_visible_in_tree():
			out.append(m)
	return out


## Bryła Maszyny jeszcze raz na swoim miejscu (`off` – px ekranu), na warstwie `ci`.
static func draw_machine(ci: CanvasItem, m: Dictionary, off: Vector2, col: Color) -> void:
	var art := m["art"] as TextureRect
	if art.texture == null:
		return
	ci.draw_set_transform_matrix(Transform2D(0.0, off) * art.get_global_transform_with_canvas())
	ci.draw_texture_rect(art.texture, Rect2(Vector2.ZERO, art.size), false, col)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func total() -> float:
	return t_map + map_s + fade_s
