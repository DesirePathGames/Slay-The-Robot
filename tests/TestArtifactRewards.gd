# Run after importing the project: godot --headless tests/TestArtifactRewards.tscn
extends Node

func _ready() -> void:
	var player := PlayerData.new()
	Global.player_data = player

	# Stock every possible roll, even if the same rarity is rolled twice.
	var pool: Array[String] = []
	var rarities := ArtifactData.STANDARD_ARTIFACT_RARITIES.duplicate()
	rarities.append(ArtifactData.ARTIFACT_RARITIES.BOSS)
	for rarity: int in rarities:
		for i in 4:
			var artifact := ArtifactData.new("test_%d_%d" % [rarity, i])
			artifact.artifact_rarity = rarity
			Global.register_rod(artifact)
			pool.append(artifact.object_id)
			player.player_artifact_available_artifact_id_cache[artifact.object_id] = null

	var location := LocationData.new()
	var rng := player.get_player_rng("rng_artifact_rewards")
	var failed := false
	for location_type in [
		LocationData.LOCATION_TYPES.TREASURE,
		LocationData.LOCATION_TYPES.MINIBOSS,
		LocationData.LOCATION_TYPES.BOSS,
	]:
		location.location_type = location_type
		for count in [-1, 0, 2]:
			# A batch should have the same effect as individual reward requests.
			player.player_artifact_pool.assign(pool)
			rng.seed = 42
			var expected: Array[String] = []
			for i in count:
				expected.append_array(Random.get_location_artifact_rewards(location))
			var expected_pool := player.player_artifact_pool.duplicate()
			var expected_state := rng.state

			player.player_artifact_pool.assign(pool)
			rng.seed = 42
			var rewards: Array[String] = Random.get_location_artifact_rewards(location, count)
			var test_case := "%s, count %d" % [LocationData.LOCATION_TYPES.keys()[location_type], count]
			if rewards.size() != maxi(0, count) or rewards != expected:
				printerr("%s: expected %s, got %s" % [test_case, expected, rewards])
				failed = true
			if player.player_artifact_pool != expected_pool or rng.state != expected_state:
				printerr("%s: pool or RNG state differs from individual draws" % test_case)
				failed = true
	if not failed:
		print("Artifact reward checks passed")
	get_tree().quit(1 if failed else 0)
