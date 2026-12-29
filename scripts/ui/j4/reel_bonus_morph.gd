# ReelBonusMorph – oś przemiany zwykłej maszyny w bonusową i powrotu: czas, pasmo odsłonięcia nowej obudowy, drżenie
# panelu i łuna na polu gry. Obraz (taśma przemiany, łuki w spoczynku) daje obudowa elektryczna – bonus_volt.gd.
# Rysuje na warstwach, które tworzy ReelBonus: `patches` (w paśmie obudowy) i `top` (nad całym panelem). Łuna na scenie
# na lewo od panelu: PanelEdgeLight (gładkie światło, `boost` = glow()).
# Czas: `t_in` (s od startu przemiany; −1 – brak), `t_out` (s od startu powrotu; −1 – brak), `idle_t` (spoczynek).
# Dawna krwawa skórka (kurtyna, korona, łańcuchy – `reels.bonus_skin` = "old") usunięta 30.12.2026.
class_name ReelBonusMorph
extends RefCounted

const VOLT_SKIN := preload("res://scripts/ui/j4/bonus_volt.gd")
const PANEL_H := 1080.0
const GLOW_REDUCED := 0.60  # „Ogranicz ruch”: stała alfa łuny

var volt := VOLT_SKIN.new()
var panel_h := PANEL_H
var t_in := -1.0
var t_out := -1.0
var idle_t := 0.0


func entering() -> bool:
	return t_in >= 0.0 and t_in < in_s()


## Długość przemiany i powrotu (s) – z danych.
func in_s() -> float:
	return VOLT_SKIN.in_s()


func out_s() -> float:
	return VOLT_SKIN.out_s()


## [y0, y1] pasma nowej obudowy (px panelu): od góry do czoła łuku; powrót to odwrócone wejście.
func band() -> Vector2:
	return Vector2(0, PANEL_H) if Settings.reduce_motion else volt.band(t_in, t_out)


## Alfa całej obudowy przy „Ogranicz ruch” (przenikanie zamiast przemiany).
func fade() -> float:
	if not Settings.reduce_motion:
		return 1.0
	if t_out >= 0.0:
		return 1.0 - clampf(t_out / ReelBonusTime.RM_FADE_OUT_S, 0.0, 1.0)
	if t_in >= 0.0:
		return clampf(t_in / ReelBonusTime.RM_FADE_IN_S, 0.0, 1.0)
	return 1.0


## Drżenie panelu (px).
func shake() -> Vector2:
	if Settings.reduce_motion or not Settings.screen_shake:
		return Vector2.ZERO
	return volt.shake(t_in, t_out)


## Alfa łuny na scenie.
func glow() -> float:
	return GLOW_REDUCED * fade() if Settings.reduce_motion else volt.glow(t_in, t_out, idle_t)


## Na nowej obudowie (w jej paśmie): montaż albo łuki w spoczynku.
func draw_patches(ci: CanvasItem) -> void:
	if not Settings.reduce_motion:
		volt.draw_frame(ci, t_in, t_out, idle_t, panel_h)


## Nad panelem: czoło łuku.
func draw_top(ci: CanvasItem) -> void:
	if not Settings.reduce_motion:
		volt.draw_top(ci, t_in, t_out)
