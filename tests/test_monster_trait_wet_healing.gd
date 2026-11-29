extends GutTest


func _make_setup(max_hp: int) -> BattleSetup:
	var treant := Treant.new()
	treant.max_hp = max_hp
	var enemies: Array[EnemyData] = [treant]
	var positions: Array[Vector2i] = [Vector2i(0, 0)]
	return BattleSetup.new(enemies, positions, [], [], 10)


func _make_state(hp: int, wet: int) -> BattleState:
	var s := BattleState.new()
	var es := EnemyState.new()
	es.combatant.hp = hp
	s.enemies["treant_1"] = es
	if wet > 0:
		s.add_enemy_status("treant_1", StatusWet.new(wet))
	return s


func test_heals_by_wet_stack_count() -> void:
	var setup := _make_setup(650)
	var state := _make_state(500, 4)
	var wet_healing := MonsterTraitWetHealing.new(1)
	var result := wet_healing.apply_end_of_round(state, setup, "treant_1")
	assert_eq((result.enemies["treant_1"] as EnemyState).combatant.hp, 504)


func test_does_not_exceed_max_hp() -> void:
	var setup := _make_setup(650)
	var state := _make_state(648, 5)
	var wet_healing := MonsterTraitWetHealing.new(1)
	var result := wet_healing.apply_end_of_round(state, setup, "treant_1")
	assert_eq((result.enemies["treant_1"] as EnemyState).combatant.hp, 650)


func test_no_heal_without_wet() -> void:
	var setup := _make_setup(650)
	var state := _make_state(500, 0)
	var wet_healing := MonsterTraitWetHealing.new(1)
	var result := wet_healing.apply_end_of_round(state, setup, "treant_1")
	assert_eq((result.enemies["treant_1"] as EnemyState).combatant.hp, 500)


func test_does_not_consume_wet_stacks() -> void:
	var setup := _make_setup(650)
	var state := _make_state(500, 3)
	var wet_healing := MonsterTraitWetHealing.new(1)
	var result := wet_healing.apply_end_of_round(state, setup, "treant_1")
	var wet_status: StatusWet = (result.enemies["treant_1"] as EnemyState).combatant.statuses.filter(
			func(s: StatusData) -> bool: return s is StatusWet)[0]
	assert_eq(wet_status.stacks, 3)


func _heal_with_wet(monster: EnemyData, wet: int) -> int:
	var enemies: Array[EnemyData] = [monster]
	var positions: Array[Vector2i] = [Vector2i(0, 0)]
	var setup := BattleSetup.new(enemies, positions, [], [], 10)
	var s := BattleState.new()
	var es := EnemyState.new()
	es.combatant.hp = 1
	s.enemies[monster.id] = es
	s.add_enemy_status(monster.id, StatusWet.new(wet))
	var healer: MonsterTraitData = null
	for t: MonsterTraitData in monster.traits:
		if t is MonsterTraitWetHealing:
			healer = t
	var result := healer.apply_end_of_round(s, setup, monster.id)
	return (result.enemies[monster.id] as EnemyState).combatant.hp - 1


func test_bog_shambler_heals_five_per_wet_stack() -> void:
	assert_eq(_heal_with_wet(BogShambler.new(), 3), 15)


func test_grove_tender_heals_three_per_wet_stack() -> void:
	assert_eq(_heal_with_wet(GroveTender.new(), 3), 9)


func test_treant_heals_ten_per_wet_stack() -> void:
	assert_eq(_heal_with_wet(Treant.new(), 3), 30)
