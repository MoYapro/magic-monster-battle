extends GutTest

# One floating number per enemy hit, placed on that enemy.


func _event(name: String, base: int, hits: Array) -> CastEvent:
	var ev := CastEvent.new()
	ev.type = CastEvent.Type.PROJECTILE
	ev.spell = SpellData.new(name, "X", [], Color.WHITE, [], "", base, 1)
	ev.total_damage = base
	for h: Array in hits:
		ev.add_hit(h[0], h[1])
	return ev


func _centers(id: String) -> Vector2:
	return {"a": Vector2(100, 100), "b": Vector2(300, 100)}.get(id, Vector2.INF)


func test_one_label_per_enemy_hit_on_that_enemy() -> void:
	var labels := FloatingDamage.labels_for([_event("Bone", 4, [["a", 8], ["b", 4]])], Vector2.ZERO, _centers)
	assert_eq(labels.size(), 2)
	assert_eq(labels[0]["text"], "Bone  8")
	assert_eq(labels[0]["pos"], Vector2(100, 100))
	assert_eq(labels[1]["text"], "Bone  4")
	assert_eq(labels[1]["pos"], Vector2(300, 100))


func test_two_spells_on_same_enemy_stack_upwards() -> void:
	var labels := FloatingDamage.labels_for(
			[_event("Bone", 4, [["a", 4]]), _event("Ember", 3, [["a", 3]])], Vector2.ZERO, _centers)
	assert_eq(labels[1]["pos"], Vector2(100, 100 - FloatingDamage.LINE_STEP))


func test_event_without_hits_floats_from_origin() -> void:
	var labels := FloatingDamage.labels_for([_event("Shield", 0, [])], Vector2(5, 5), _centers)
	assert_eq(labels.size(), 1)
	assert_eq(labels[0]["pos"], Vector2(5, 5))
	assert_false(labels[0]["centered"])


func test_hit_on_unknown_enemy_falls_back_to_origin() -> void:
	var labels := FloatingDamage.labels_for([_event("Bone", 4, [["zz", 4]])], Vector2(5, 5), _centers)
	assert_eq(labels.size(), 1)
	assert_eq(labels[0]["pos"], Vector2(5, 5))


# --- zap records a hit per enemy ---

func test_splash_zap_records_a_hit_for_each_enemy() -> void:
	var splash := SpellSlotData.new("sp", 0, 0, "s")
	splash.spell = SpellSplash.create()
	var strike := SpellSlotData.new("s", 1, 0, "tip")
	strike.spell = SpellData.new("Strike", "S", [], Color.WHITE, [], "", 6, 1)
	strike.spell.spell_type = "projectile"
	var tip := SpellSlotData.new("tip", 2, 0)
	var enemies: Array[EnemyData] = [EnemyData.new("a", "A", 50, Vector2i(1, 1), Color.RED),
			EnemyData.new("b", "B", 50, Vector2i(1, 1), Color.RED)]
	var positions: Array[Vector2i] = [Vector2i(2, 3), Vector2i(3, 3)]
	var setup := BattleSetup.new(enemies, positions, [MageData.new("M", 30)] as Array[MageData],
			[WandData.new([splash, strike, tip])] as Array[WandData], 10)
	var state := setup.make_initial_state()
	(state.mages[0] as MageState).slot_charges = {"sp": 1, "s": 1, "tip": 1}
	var events := ActionZapWand.new(0, Vector2i(2, 3)).apply(state, setup).cast_events
	var hits := events[0].hits
	assert_eq(hits.size(), 2)
	assert_eq(hits[0], {"enemy_id": "a", "damage": 6})
	assert_eq(hits[1], {"enemy_id": "b", "damage": 3})
