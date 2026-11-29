extends GutTest

# Slot blockers: frozen / bramble / tainted slots cannot be charged or cast.


func _strike() -> SpellData:
	var s := SpellData.new("Strike", "S", [], Color.WHITE, [], "", 5, 1)
	s.spell_id = "strike"
	return s


# Mage 0: a -> b -> tip (two strikes in one chain). Mage 1: one Ember (or `spell1`) -> tip.
func _setup(spell1: SpellData = null) -> BattleSetup:
	var a := SpellSlotData.new("a", 0, 0, "b")
	a.spell = _strike()
	var b := SpellSlotData.new("b", 1, 0, "tip")
	b.spell = _strike()
	var tip := SpellSlotData.new("tip", 2, 0)
	var c := SpellSlotData.new("c", 0, 0, "tip1")
	c.spell = spell1 if spell1 != null else SpellEmber.create()
	var tip1 := SpellSlotData.new("tip1", 1, 0)
	var mages: Array[MageData] = [MageData.new("A", 30), MageData.new("B", 30)]
	var wands: Array[WandData] = [WandData.new([a, b, tip]), WandData.new([c, tip1])]
	var enemies: Array[EnemyData] = [FrostMage.new()]
	var positions: Array[Vector2i] = [Vector2i(0, 0)]
	return BattleSetup.new(enemies, positions, mages, wands, 10)


func _state(setup: BattleSetup) -> BattleState:
	var s := BattleState.new()
	var es := EnemyState.new()
	es.combatant.hp = 100
	s.enemies[setup.enemies[0].id] = es
	for i in 2:
		var ms := MageState.new()
		ms.combatant.hp = 30
		s.mages.append(ms)
	(s.mages[0] as MageState).slot_charges = {"a": 1, "b": 1, "tip": 1}
	(s.mages[1] as MageState).slot_charges = {"c": 1, "tip1": 1}
	s.mana = 10
	return s


func _blockers(state: BattleState, i: int) -> Dictionary:
	return (state.mages[i] as MageState).slot_blockers


# --- pure rules ---

func test_frozen_lapses_after_two_ticks() -> void:
	var ms := MageState.new()
	SlotBlockers.add(ms, "a", SlotBlocker.FROZEN)
	SlotBlockers.tick(ms.slot_blockers)
	assert_true(SlotBlockers.is_blocked(ms.slot_blockers, "a"))
	SlotBlockers.tick(ms.slot_blockers)
	assert_false(SlotBlockers.is_blocked(ms.slot_blockers, "a"))


func test_bramble_and_tainted_never_lapse() -> void:
	var ms := MageState.new()
	SlotBlockers.add(ms, "a", SlotBlocker.BRAMBLE)
	SlotBlockers.add(ms, "b", SlotBlocker.TAINTED, 2)
	for _i in 5:
		SlotBlockers.tick(ms.slot_blockers)
	assert_eq(ms.slot_blockers.size(), 2)


func test_adding_blocker_drops_slot_charges() -> void:
	var ms := MageState.new()
	ms.slot_charges["a"] = 1
	SlotBlockers.add(ms, "a", SlotBlocker.BRAMBLE)
	assert_false(ms.slot_charges.has("a"))


func test_same_kind_stacks_up() -> void:
	var ms := MageState.new()
	SlotBlockers.add(ms, "a", SlotBlocker.TAINTED, 2)
	SlotBlockers.add(ms, "a", SlotBlocker.TAINTED, 2)
	assert_eq((ms.slot_blockers["a"] as SlotBlocker).stacks, 4)


func test_fire_hit_thaws_frozen_and_any_hit_removes_one_bramble() -> void:
	var blockers := {"a": SlotBlocker.make(SlotBlocker.FROZEN), "b": SlotBlocker.make(SlotBlocker.BRAMBLE, 2)}
	SlotBlockers.on_wand_hit(blockers, ["a", "b"], false)
	assert_true(blockers.has("a"))
	assert_eq((blockers["b"] as SlotBlocker).stacks, 1)
	SlotBlockers.on_wand_hit(blockers, ["a", "b"], true)
	assert_true(blockers.is_empty())


func test_pick_slot_prefers_free_spell_slots() -> void:
	var setup := _setup()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var blockers := {"a": SlotBlocker.make(SlotBlocker.BRAMBLE)}
	for _i in 10:
		assert_eq(SlotBlockers.pick_slot(setup.wands[0], blockers, rng), "b")


# --- actions ---

func test_blocked_slot_cannot_be_charged() -> void:
	var setup := _setup()
	var state := _state(setup)
	(state.mages[0] as MageState).slot_charges.erase("a")
	SlotBlockers.add(state.mages[0] as MageState, "a", SlotBlocker.FROZEN)
	var result := ActionAddMana.new(0, "a").apply(state, setup).state
	assert_false((result.mages[0] as MageState).slot_charges.has("a"))
	assert_eq(result.mana, 10)


func test_zap_skips_blocked_spell() -> void:
	var setup := _setup()
	var state := _state(setup)
	_blockers(state, 0)["a"] = SlotBlocker.make(SlotBlocker.BRAMBLE)
	var result := ActionZapWand.new(0, Vector2i(0, 0)).apply(state, setup).state
	assert_eq((result.enemies["frost_mage_1"] as EnemyState).combatant.hp, 95)  # only b fires


func test_ember_on_wand_thaws_it_without_hurting_the_mage() -> void:
	var setup := _setup()
	var state := _state(setup)
	_blockers(state, 0)["a"] = SlotBlocker.make(SlotBlocker.FROZEN)
	var result := ActionZapWand.new(1, Vector2i(-1, -1), -1, 0).apply(state, setup).state
	assert_true(_blockers(result, 0).is_empty())
	assert_eq((result.mages[0] as MageState).combatant.hp, 30)
	assert_eq((result.mages[0] as MageState).combatant.statuses.size(), 0)


func test_cleanse_on_wand_strips_tainted() -> void:
	var cl := SpellSlotData.new("m", 0, 1, "c")
	cl.spell = SpellCleanse.create()
	var setup := _setup(SpellVenom.create())
	setup.wands[1].slots.append(cl)
	var state := _state(setup)
	_blockers(state, 0)["a"] = SlotBlocker.make(SlotBlocker.TAINTED, 1)
	_blockers(state, 0)["b"] = SlotBlocker.make(SlotBlocker.TAINTED, 2)
	var result := ActionZapWand.new(1, Vector2i(-1, -1), -1, 0).apply(state, setup).state
	assert_false(_blockers(result, 0).has("a"))  # Venom costs 1: one stack, taken in slot order
	assert_true(_blockers(result, 0).has("b"))


func test_end_turn_thaws_frozen_slot_after_two_rounds() -> void:
	var setup := _setup()
	setup.enemies[0].action_pool = []
	var state := _state(setup)
	SlotBlockers.add(state.mages[0] as MageState, "a", SlotBlocker.FROZEN)
	state = ActionEndTurn.new(1).apply(state, setup).state
	assert_true(_blockers(state, 0).has("a"))
	state = ActionEndTurn.new(1).apply(state, setup).state
	assert_false(_blockers(state, 0).has("a"))


# --- Frost Mage ---

func _nova_state(setup: BattleSetup, shield: int) -> BattleState:
	var state := _state(setup)
	(state.mages[0] as MageState).combatant.shield = shield
	(state.enemies["frost_mage_1"] as EnemyState).intent = {"blocked_slot_id": "a"}
	return state


func test_frost_nova_freezes_a_slot_not_the_mage() -> void:
	var setup := _setup()
	var nova := FrostMage._frost_nova()
	var result := nova.execute(_nova_state(setup, 0), setup, "frost_mage_1", 0)
	assert_eq((_blockers(result, 0)["a"] as SlotBlocker).kind, SlotBlocker.FROZEN)
	assert_eq((result.mages[0] as MageState).combatant.statuses.size(), 0)


func test_full_shield_stops_frost_nova_slot_freeze() -> void:
	var setup := _setup()
	var result := FrostMage._frost_nova().execute(_nova_state(setup, 20), setup, "frost_mage_1", 0)
	assert_true(_blockers(result, 0).is_empty())


func test_roll_intents_names_a_slot_for_frost_nova() -> void:
	var setup := _setup()
	setup.enemies[0].action_pool = [FrostMage._frost_nova()]
	var state := _state(setup)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	setup.roll_intents(state, rng)
	var intent := (state.enemies["frost_mage_1"] as EnemyState).intent
	assert_true(["a", "b", "c"].has(intent.get("blocked_slot_id", "")))
