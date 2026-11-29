extends GutTest

# A shield that soaks a whole hit cancels that hit's on-hit effects; partial absorption does not.


func _venom_enemy() -> EnemyData:
	var e := EnemyData.new("e1", "Biter", 50, Vector2i(1, 1), Color.RED)
	e.traits = [MonsterTraitVenom.new(3)]
	return e


func _setup_with(enemy: EnemyData, body_spell: SpellData = null) -> BattleSetup:
	var body := SpellSlotData.new("s0_0", 0, 0, "tip")
	body.spell = body_spell
	var tip := SpellSlotData.new("tip", 1, 0)
	var mages: Array[MageData] = [MageData.new("A", 30), MageData.new("B", 30)]
	var wands: Array[WandData] = [WandData.new([body, tip]), WandData.new([])]
	var enemies: Array[EnemyData] = [enemy]
	var positions: Array[Vector2i] = [Vector2i(0, 0)]
	return BattleSetup.new(enemies, positions, mages, wands, 10)


func _state_for(setup: BattleSetup, mage_shield: int = 0) -> BattleState:
	var s := BattleState.new()
	for e: EnemyData in setup.enemies:
		var es := EnemyState.new()
		es.combatant.hp = e.max_hp
		s.enemies[e.id] = es
	for _i in 2:
		var ms := MageState.new()
		ms.combatant.hp = 30
		ms.combatant.shield = mage_shield
		ms.slot_charges = {"s0_0": 9, "tip": 1}
		s.mages.append(ms)
	s.mana = 10
	return s


func _has(statuses: Array, cls: Variant) -> bool:
	return statuses.any(func(st: StatusData) -> bool: return is_instance_of(st, cls))


func _mage_statuses(state: BattleState, i: int = 0) -> Array:
	return (state.mages[i] as MageState).combatant.statuses


# --- pure rule ---

func test_shield_blocks_only_when_it_covers_the_whole_hit() -> void:
	assert_true(CombatantState.shield_blocks(10, 10))
	assert_false(CombatantState.shield_blocks(9, 10))
	assert_false(CombatantState.shield_blocks(10, 0))


func test_take_hit_reports_partial_absorption_as_landed() -> void:
	var c := CombatantState.new()
	c.hp = 20
	c.shield = 4
	assert_true(c.take_hit(6))
	assert_eq(c.hp, 18)
	assert_eq(c.shield, 0)


# --- monster attacks on mages ---

func test_full_shield_blocks_attack_wet_and_frozen() -> void:
	var setup := _setup_with(_venom_enemy())
	var state := _state_for(setup, 20)
	var result := MonsterActionAttack.new("Nova", 10, 3, true).execute(state, setup, "e1", 0)
	assert_eq(_mage_statuses(result).size(), 0)
	assert_eq((result.mages[0] as MageState).combatant.hp, 30)


func test_full_shield_blocks_venom_trait() -> void:
	var setup := _setup_with(_venom_enemy())
	var result := MonsterActionAttack.new("Bite", 5).execute(_state_for(setup, 5), setup, "e1", 0)
	assert_false(_has(_mage_statuses(result), StatusPoison))


func test_partial_shield_still_applies_effects() -> void:
	var setup := _setup_with(_venom_enemy())
	var result := MonsterActionAttack.new("Bite", 6, 2).execute(_state_for(setup, 5), setup, "e1", 0)
	assert_true(_has(_mage_statuses(result), StatusPoison))
	assert_true(_has(_mage_statuses(result), StatusWet))


func test_unshielded_attack_applies_effects() -> void:
	var setup := _setup_with(_venom_enemy())
	var result := MonsterActionAttack.new("Bite", 6).execute(_state_for(setup), setup, "e1", 0)
	assert_true(_has(_mage_statuses(result), StatusPoison))


# --- spells ---

func test_full_shield_blocks_spell_fire_on_enemy() -> void:
	var setup := _setup_with(EnemyData.new("e1", "Dummy", 50, Vector2i(1, 1), Color.RED), SpellEmber.create())
	var state := _state_for(setup)
	(state.enemies["e1"] as EnemyState).combatant.shield = 10
	var result := ActionZapWand.new(0, Vector2i(0, 0)).apply(state, setup).state
	assert_false(_has((result.enemies["e1"] as EnemyState).combatant.statuses, StatusFire))


func test_partial_shield_lets_spell_fire_through_on_enemy() -> void:
	var setup := _setup_with(EnemyData.new("e1", "Dummy", 50, Vector2i(1, 1), Color.RED), SpellEmber.create())
	var state := _state_for(setup)
	(state.enemies["e1"] as EnemyState).combatant.shield = 2
	var result := ActionZapWand.new(0, Vector2i(0, 0)).apply(state, setup).state
	assert_true(_has((result.enemies["e1"] as EnemyState).combatant.statuses, StatusFire))


func test_full_shield_blocks_spell_poison_on_mage() -> void:
	var setup := _setup_with(EnemyData.new("e1", "Dummy", 50, Vector2i(1, 1), Color.RED), SpellVenom.create())
	var state := _state_for(setup)
	(state.mages[1] as MageState).combatant.shield = 50
	var result := ActionZapWand.new(0, Vector2i(-1, -1), 1).apply(state, setup).state
	assert_false(_has(_mage_statuses(result, 1), StatusPoison))


func test_armor_soaking_the_hit_is_not_a_shield_block() -> void:
	var setup := _setup_with(EnemyData.new("e1", "Dummy", 50, Vector2i(1, 1), Color.RED), SpellEmber.create())
	var state := _state_for(setup)
	(state.enemies["e1"] as EnemyState).armor = 10
	var result := ActionZapWand.new(0, Vector2i(0, 0)).apply(state, setup).state
	assert_true(_has((result.enemies["e1"] as EnemyState).combatant.statuses, StatusFire))
