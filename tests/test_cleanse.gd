extends GutTest

# Cleanse modifier: strips N stacks of every status; N = mana of the modified spell,
# or 2 × mana + 3 for fire spells, whose own fire is consumed.


func _setup(spell: SpellData) -> BattleSetup:
	var mod := SpellSlotData.new("m", 0, 0, "b")
	mod.spell = SpellCleanse.create()
	var body := SpellSlotData.new("b", 1, 0, "tip")
	body.spell = spell
	var tip := SpellSlotData.new("tip", 2, 0)
	var mages: Array[MageData] = [MageData.new("A", 30), MageData.new("B", 30)]
	var wands: Array[WandData] = [WandData.new([mod, body, tip]), WandData.new([])]
	var enemies: Array[EnemyData] = [EnemyData.new("e1", "Dummy", 50, Vector2i(1, 1), Color.RED)]
	var positions: Array[Vector2i] = [Vector2i(0, 0)]
	return BattleSetup.new(enemies, positions, mages, wands, 10)


func _state(statuses: Array[StatusData]) -> BattleState:
	var s := BattleState.new()
	var es := EnemyState.new()
	es.combatant.hp = 50
	for st: StatusData in statuses:
		es.combatant.statuses.append(st.copy())
	s.enemies["e1"] = es
	for i in 2:
		var ms := MageState.new()
		ms.combatant.hp = 30
		s.mages.append(ms)
	for st: StatusData in statuses:
		(s.mages[1] as MageState).combatant.statuses.append(st.copy())
	(s.mages[0] as MageState).slot_charges = {"b": 9, "tip": 1}
	s.mana = 10
	return s


func _stacks(statuses: Array, cls: Variant) -> int:
	for st: StatusData in statuses:
		if is_instance_of(st, cls):
			return st.stacks
	return 0


func _statuses() -> Array[StatusData]:
	return [StatusPoison.new(9), StatusWet.new(4), StatusFrozen.new(1)]


# --- amounts ---

func test_amount_is_mana_for_normal_spells() -> void:
	assert_eq(StatusCleanse.amount_for(SpellVenom.create()), 1)
	assert_eq(StatusCleanse.amount_for(SpellFrost.create()), SpellFrost.create().mana_cost)


func test_amount_for_fire_spells_is_twice_mana_plus_three() -> void:
	assert_eq(StatusCleanse.amount_for(SpellEmber.create()), 5)


func test_amount_counts_merged_spells() -> void:
	assert_eq(StatusCleanse.amount_for(SpellVenom.create(), 2), 2)


func test_cleanse_removes_stacks_and_empty_statuses() -> void:
	var statuses: Array[StatusData] = [StatusPoison.new(5), StatusWet.new(2), StatusBlind.new()]
	StatusCleanse.cleanse(statuses, 3)
	assert_eq(statuses.size(), 1)
	assert_eq(statuses[0].stacks, 2)


# --- evaluator ---

func test_cleansed_ember_loses_its_fire_but_keeps_damage() -> void:
	var evs := WandEvaluator.evaluate([SpellCleanse.create(), SpellEmber.create()])
	assert_eq(evs[0].total_damage, 3)
	assert_eq(evs[0].on_hit_effects.size(), 1)
	assert_eq(evs[0].on_hit_effects[0], {"type": "cleanse", "amount": 5})


# --- zaps ---

func test_cleanse_on_monster_with_venom_strips_then_poisons() -> void:
	var setup := _setup(SpellVenom.create())
	var result := ActionZapWand.new(0, Vector2i(0, 0)).apply(_state(_statuses()), setup).state
	var st := (result.enemies["e1"] as EnemyState).combatant.statuses
	assert_eq(_stacks(st, StatusPoison), 8 + 6)  # 9 - 1, then Venom's 6 (3 per damage)
	assert_eq(_stacks(st, StatusWet), 3)
	assert_eq(_stacks(st, StatusFrozen), 0)


func test_cleansing_own_mage_with_ember_hurts_and_applies_no_fire() -> void:
	var setup := _setup(SpellEmber.create())
	var result := ActionZapWand.new(0, Vector2i(-1, -1), 1).apply(_state(_statuses()), setup).state
	var ms := result.mages[1] as MageState
	assert_eq(ms.combatant.hp, 27)
	assert_eq(_stacks(ms.combatant.statuses, StatusPoison), 4)
	assert_eq(_stacks(ms.combatant.statuses, StatusWet), 0)
	assert_eq(_stacks(ms.combatant.statuses, StatusFire), 0)


# --- monster action ---

func test_monster_cleanse_uses_fixed_amount() -> void:
	var setup := _setup(SpellVenom.create())
	var action := MonsterActionCleanse.new()
	var result := action.execute(_state(_statuses()), setup, "e1", -1)
	assert_eq(action.amount, 3)
	assert_eq(_stacks((result.enemies["e1"] as EnemyState).combatant.statuses, StatusPoison), 6)


func test_treant_drops_cleanse() -> void:
	assert_true(Treant.new().drop_pool.any(func(s: SpellData) -> bool: return s.spell_id == "cleanse"))
