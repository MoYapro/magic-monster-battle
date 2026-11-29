extends GutTest


func _push_spell() -> SpellData:
	var s := SpellData.new("Shove", "Sv", [], Color.WHITE, [], "", 1, 1)
	s.spell_id = "shove"
	s.on_hit_effects = [{"type": "push", "distance": 2, "damage": 0}]
	return s


func _zap_push(enemy: EnemyData) -> BattleState:
	var body := SpellSlotData.new("b", 0, 0, "tip")
	body.spell = _push_spell()
	var tip := SpellSlotData.new("tip", 1, 0)
	var mages: Array[MageData] = [MageData.new("A", 30)]
	var wands: Array[WandData] = [WandData.new([body, tip])]
	var enemies: Array[EnemyData] = [enemy]
	var positions: Array[Vector2i] = [Vector2i(0, 0)]
	var setup := BattleSetup.new(enemies, positions, mages, wands, 10)
	var state := BattleState.new()
	var es := EnemyState.new()
	es.combatant.hp = 35
	state.enemies[enemy.id] = es
	var ms := MageState.new()
	ms.combatant.hp = 30
	ms.slot_charges = {"b": 1, "tip": 1}
	state.mages.append(ms)
	state.mana = 10
	return ActionZapWand.new(0, Vector2i(0, 0)).apply(state, setup).state


func test_stats() -> void:
	var a := CragArbalester.new()
	assert_eq(a.max_hp, 35)
	assert_eq(a.grid_size, Vector2i(1, 1))
	assert_eq(a.main_role, MonsterRole.Type.DAMAGE)
	assert_eq((a.action_pool[0] as MonsterActionAttack).damage, 8)
	assert_eq((a.traits[0] as MonsterTraitArmor).armor_amount, 10)
	assert_false(a.description.is_empty())


func test_rating_sits_between_mountain_peers() -> void:
	var r := CragArbalester.new().difficulty_rating
	assert_lt(r, WarDrummer.new().difficulty_rating)
	assert_gt(r, Skeleton.new().difficulty_rating)


func test_in_mountain_pool() -> void:
	assert_has(BiomesData.get_by_name("Mountain").monster_pool, CragArbalester)


func test_pushes_do_not_move_it() -> void:
	var state := _zap_push(CragArbalester.new())
	assert_eq((state.enemies["crag_arbalester_1"] as EnemyState).position, Vector2i(-1, -1))


func test_pushes_still_move_other_monsters() -> void:
	var state := _zap_push(Goblin.new())
	assert_eq((state.enemies["goblin_1"] as EnemyState).position, Vector2i(2, 0))
