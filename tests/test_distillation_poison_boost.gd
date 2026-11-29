extends GutTest

# Distillation also raises the poison already on the target by 25%, rounded up.


func _setup() -> BattleSetup:
	var mod := SpellSlotData.new("m", 0, 0, "v")
	mod.spell = SpellDistillation.create()
	var venom := SpellSlotData.new("v", 1, 0, "tip")
	venom.spell = SpellVenom.create()
	var tip := SpellSlotData.new("tip", 2, 0)
	var mages: Array[MageData] = [MageData.new("A", 30)]
	var wands: Array[WandData] = [WandData.new([mod, venom, tip])]
	var enemies: Array[EnemyData] = [EnemyData.new("e1", "Dummy", 50, Vector2i(1, 1), Color.RED)]
	var positions: Array[Vector2i] = [Vector2i(0, 0)]
	return BattleSetup.new(enemies, positions, mages, wands, 10)


func _state(poison: int) -> BattleState:
	var s := BattleState.new()
	var es := EnemyState.new()
	es.combatant.hp = 50
	if poison > 0:
		es.combatant.statuses.append(StatusPoison.new(poison))
	s.enemies["e1"] = es
	var ms := MageState.new()
	ms.combatant.hp = 30
	ms.slot_charges = {"v": 1, "tip": 1}
	s.mages.append(ms)
	s.mana = 10
	return s


func _poison_after_zap(start: int) -> int:
	var setup := _setup()
	var result := ActionZapWand.new(0, Vector2i(0, 0)).apply(_state(start), setup).state
	for st: StatusData in (result.enemies["e1"] as EnemyState).combatant.statuses:
		if st is StatusPoison:
			return st.stacks
	return 0


func test_boosted_rounds_up() -> void:
	assert_eq(StatusPoison.boosted(8, 25), 10)
	assert_eq(StatusPoison.boosted(5, 25), 7)
	assert_eq(StatusPoison.boosted(1, 25), 2)
	assert_eq(StatusPoison.boosted(0, 25), 0)


func test_distilled_venom_without_prior_poison_only_adds_its_stacks() -> void:
	# Venom: 2 damage, distilled -> 4 damage worth of stacks at 3 per damage = 12, no boost.
	assert_eq(_poison_after_zap(0), 12)


func test_distillation_boosts_existing_poison_before_new_stacks() -> void:
	# 8 existing -> 10, then +12 from the distilled Venom.
	assert_eq(_poison_after_zap(8), 22)
