class_name TollKing extends BossData

# Mountain boss. Phase 1 "The Climb": every 2 rounds rocks fall into one of the front columns
# and stay as blocking Stones, while Crag Arbalesters shoot from behind their boulders.
# Phase 2 "The Toll": at the turn of each round, the mage who spent the most mana that round
# loses that much HP (ties: every tied mage pays).

const ROCK_PREFIX := "fallen_rock"
const ROCKS_PER_FALL := 2
const FALL_EVERY := 2           # rounds
const FALL_COLUMNS := [0, 1, 2]  # rocks only fall in front of the throne
const COVER: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 6)]  # boulders, arbalesters at x + 2


func _init() -> void:
	super("toll_king_1", "The Toll-King", 900, Vector2i(2, 2), Color(0.55, 0.42, 0.32))
	description = "An ogre warlord on a stone throne at the top of the pass. Every climber pays: " \
			+ "in rockfall, in crossbow bolts, and at last in blood for every spark of magic spent."
	difficulty_rating = 90
	traits = [MonsterTraitArmor.new(30), MonsterTraitAnchored.new()]
	drop_pool = [SpellForcePush.create(), SpellAmplify.create(), SpellSunder.create()]
	action_pool = [
		MonsterActionAttack.new("Warhammer", 18),
		MonsterActionCleave.new("Ground Slam", 9),
	]


func fixed_obstacles(_rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in COVER.size():
		var b := Boulder.new()
		b.id = "pass_boulder_%d" % (i + 1)
		out.append([b, COVER[i]])
	return out


func fixed_mobs(_rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in COVER.size():
		var a := CragArbalester.new()
		a.id = "crag_arbalester_%d" % (i + 1)
		out.append([a, COVER[i] + Vector2i(2, 0)])
	return out


func random_obstacle_count() -> int:
	return 2


func starting_mobs(_rng: RandomNumberGenerator) -> Array[EnemyData]:
	var d := WarDrummer.new()
	d.id = "war_drummer_1"
	return [d]


func on_round_end(state: BattleState, _setup: BattleSetup, _rng: RandomNumberGenerator) -> void:
	if (state.enemies[id] as EnemyState).phase == 2:
		collect_toll(state)


func on_round_start(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
	if (state.enemies[id] as EnemyState).phase == 1 and state.round % FALL_EVERY == 1:
		drop_rocks(state, setup, rng)


func drop_rocks(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> void:
	var col: int = FALL_COLUMNS[rng.randi_range(0, FALL_COLUMNS.size() - 1)]
	var cells: Array[Vector2i] = []
	for row in EnemyGrid.ROWS:
		if setup.get_occupant_at(Vector2i(col, row), state).is_empty():
			cells.append(Vector2i(col, row))
	for _i in mini(ROCKS_PER_FALL, cells.size()):
		var cell: Vector2i = cells.pop_at(rng.randi_range(0, cells.size() - 1))
		var rock := Stone.new()
		rock.id = BossRules.unique_id(setup, ROCK_PREFIX)
		BossRules.spawn_obstacle(setup, state, rock, cell)


# Pure: the indices of the living mages who spent the most mana (none if nobody spent any).
static func toll_payers(state: BattleState) -> Array[int]:
	var most := 0
	for ms: MageState in state.mages:
		if ms.combatant.is_alive():
			most = maxi(most, ms.mana_spent)
	var payers: Array[int] = []
	for i in state.mages.size():
		var ms := state.mages[i] as MageState
		if most > 0 and ms.combatant.is_alive() and ms.mana_spent == most:
			payers.append(i)
	return payers


static func collect_toll(state: BattleState) -> void:
	for i: int in toll_payers(state):
		var ms := state.mages[i] as MageState
		ms.combatant.hp = maxi(0, ms.combatant.hp - ms.mana_spent)
