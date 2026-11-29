class_name BossFixture

# Builds small boss battles for tests: three mages, each with one charged body spell.


static func strike(damage: int, tags: Array[String] = []) -> SpellData:
	var s := SpellData.new("Strike", "S", tags, Color.WHITE, [], "", damage, 1)
	s.spell_id = "strike_%d" % damage
	return s


static func wand_with(spell: SpellData) -> WandData:
	var body := SpellSlotData.new("b", 0, 0, "tip")
	body.spell = spell
	var tip := SpellSlotData.new("tip", 1, 0)
	return WandData.new([body, tip])


static func setup(enemies: Array[EnemyData], positions: Array[Vector2i], spell: SpellData = null,
		obstacles: Array[ObstacleData] = [], obstacle_positions: Array[Vector2i] = []) -> BattleSetup:
	var mages: Array[MageData] = [MageData.new("A", 30), MageData.new("B", 30), MageData.new("C", 30)]
	var wands: Array[WandData] = []
	for _i in 3:
		wands.append(wand_with(spell if spell != null else strike(10)))
	return BattleSetup.new(enemies, positions, mages, wands, 10, obstacles, obstacle_positions)


static func state(p_setup: BattleSetup) -> BattleState:
	var s := BattleState.new()
	for e: EnemyData in p_setup.enemies:
		var es := EnemyState.new()
		es.combatant.hp = e.initial_hp()
		for t: MonsterTraitData in e.traits:
			if t is MonsterTraitArmor:
				es.armor = (t as MonsterTraitArmor).armor_amount
		s.enemies[e.id] = es
	for o: ObstacleData in p_setup.obstacles:
		var os := ObstacleState.new()
		os.combatant.hp = o.max_hp
		s.obstacles[o.id] = os
	for _i in 3:
		var ms := MageState.new()
		ms.combatant.hp = 30
		ms.slot_charges = {"b": 1, "tip": 1}
		s.mages.append(ms)
	s.mana = 10
	return s


static func boss_only(boss: BossData, spell: SpellData = null) -> BattleSetup:
	var enemies: Array[EnemyData] = [boss]
	var positions: Array[Vector2i] = [boss.boss_position()]
	return setup(enemies, positions, spell)


static func rng(seed_value: int = 1) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


static func hp(s: BattleState, id: String) -> int:
	return (s.enemies[id] as EnemyState).combatant.hp


static func set_hp(s: BattleState, id: String, value: int) -> void:
	(s.enemies[id] as EnemyState).combatant.hp = value


static func es(s: BattleState, id: String) -> EnemyState:
	return s.enemies[id] as EnemyState


static func count_living(p_setup: BattleSetup, s: BattleState, cls: Variant) -> int:
	return BossRules.living_of(p_setup, s, cls).size()


static func mage_has(s: BattleState, mage: int, cls: Variant) -> bool:
	return (s.mages[mage] as MageState).combatant.statuses.any(
			func(st: StatusData) -> bool: return is_instance_of(st, cls))
