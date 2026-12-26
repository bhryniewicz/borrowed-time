# Baza efektu umiejętności pułapki i zarazem efekt ogólny dla pułapek bez własnego skryptu: błysk w barwie rodziny.
# Własny: scripts/ui/trap_abilities/<trap_id>.gd (extends tego pliku, bez class_name), nadpisujesz co potrzeba.
# Jedna instancja na sztukę pułapki – pola skryptu trzymają stan między play_cast a play_end.
extends RefCounted

const ZONE := preload("res://scripts/ui/trap_abilities/_zone.gd")
const FLASH_S := 0.45
const RAYS := 12
const MARK_S := 0.35


## Odpalenie; ctx.targets i ctx.traps stoją jeszcze na miejscach. Wolno await ctx.wait(s). W chwili uderzenia
## ctx.impact() (zabici czekają na nią na pierścieniach).
func play_cast(ctx: RefCounted) -> void:
	burst(ctx, ctx.trap_at()["muzzle"], 1.0)
	for t: Dictionary in ctx.targets:
		burst(ctx, t["chest"], 0.5, 0.1)
	for t: Dictionary in ctx.traps:
		if int(t["id"]) != ctx.machine:
			burst(ctx, t["center"], 0.6, 0.1)
	ctx.impact()


## Koniec działania (tylko gdy trwało): reason = expired | zone_gone | broken | gone | wave_end | własny.
func play_end(_ctx: RefCounted, _reason: String) -> void:
	pass


## Skutki tej umiejętności, `name`: creature_status, creature_pushed, creature_jailed, creature_released, trap_buffed,
## trap_hit, zone_hit, machine_repaired, trap_ability_ready; p – payload zdarzenia.
func on_event(_ctx: RefCounted, _name: StringName, _p: Dictionary) -> void:
	pass


## Co klatkę w walce; m = wpis pułapki ze snapshotu (m.ability, m.buffs). Do ozdób stałych.
func sync(_ctx: RefCounted, _m: Dictionary) -> void:
	pass


## Widok bariery albo strefy: obiekt dziedziczący po _zone.gd (domyślnie ogólny).
func zone_view(_ctx: RefCounted, _z: Dictionary) -> Control:
	return ZONE.new()


## Pikselowy rozbłysk: promienie i pierścień z klocków w barwie rodziny.
static func burst(ctx: RefCounted, at: Vector2, k := 1.0, delay := 0.0) -> void:
	var light: Color = ctx.color
	var dark: Color = ctx.color_dark
	ctx.paint(FLASH_S, func(ci: Control, u: float) -> void:
		for i in RAYS:
			var dir := Vector2.from_angle(TAU * i / RAYS)
			var r := (14.0 + 66.0 * sqrt(u)) * k * (1.0 if i % 2 == 0 else 0.7)
			var px := snappedf(lerpf(10.0, 2.0, u) * (0.6 + 0.4 * k), 2.0)
			ci.draw_rect(Rect2(ctx.snapped2(at + dir * r) - Vector2(px, px) * 0.5, Vector2(px, px)), dark)
			ci.draw_rect(Rect2(ctx.snapped2(at + dir * r * 0.72) - Vector2(px, px) * 0.5, Vector2(px, px)),
				light if u < 0.7 else dark), "over", delay, 0.35)
