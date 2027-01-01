# Taśmy „Burzy” (ReelSkillTape) są w manifeście. Pokaz „umiejętności z automatu” (ReelSkillFx, ReelSkillStorm,
# ReelSkillShow) usunięty 01.01.2027 – gra go nie ładowała.
extends GutTest


func test_tapes_in_manifest() -> void:
	for id in ReelSkillTape.IDS:
		assert_true(UiAssets.has_file(id), String(id))
	assert_true(UiAssets.has_file(&"reel_sym_bolt"))
