# Tykacz – grafika: własny sprite, pętla stania w tym samym kadrze, jednorazowa śmierć.
extends GutTest

const BLAST := preload("res://scripts/ui/time_bomb_blast.gd")


func test_sprite_and_idle_share_frame() -> void:
	var tex := UiAssets.texture(&"victim_timebomb")
	var fr := UiAssets.sprite_frames(&"victim_timebomb_idle")
	var anim := UiAssets.anim_name(&"victim_timebomb_idle")
	assert_eq(anim, &"timebomb_idle")
	assert_eq(fr.get_frame_count(anim), 12)
	assert_true(fr.get_animation_loop(anim))
	assert_eq(fr.get_frame_texture(anim, 0).get_size(), tex.get_size())


func test_death_plays_once_and_hides_figure() -> void:
	var fr := UiAssets.sprite_frames(&"victim_timebomb_death")
	var anim := UiAssets.anim_name(&"victim_timebomb_death")
	assert_false(fr.get_animation_loop(anim))
	var host: Control = add_child_autofree(Control.new())
	var fig := (load("res://scenes/ui/components/damned.tscn") as PackedScene).instantiate() as Damned
	fig.set_victim({"id": 1, "weight": "timebomb"})
	host.add_child(fig)
	BLAST.play(host, fig)
	assert_false(fig.visible)
	var b := host.get_child(1)
	b._process(10.0)
	assert_true(b.is_queued_for_deletion())
