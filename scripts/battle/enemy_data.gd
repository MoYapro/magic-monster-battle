class_name EnemyData

var id: String
var display_name: String
var max_hp: int
var current_hp: int
var grid_size: Vector2i        # width x height in grid cells
var color: Color               # placeholder until art exists
var label_color: Color = Color.WHITE  # black or white — whichever contrasts with color
var difficulty_rating: int = 10  # cost against the encounter budget (25 at level 1, 500 at level 10)
var main_role: MonsterRole.Type = MonsterRole.Type.NONE
var off_role: MonsterRole.Type = MonsterRole.Type.NONE
var drop_pool: Array[SpellData] = []
var action_pool: Array[MonsterActionData] = []
var traits: Array[MonsterTraitData] = []
var description: String = ""
var is_boss: bool = false  # its death routs every other monster
var is_illusion: bool = false  # any damage dispels it; its actions do nothing
var start_hp: int = -1  # HP it really has in battle when that differs from the max_hp shown
var mirror_of: String = ""  # id of the monster whose HP and statuses it shows instead of its own


## HP the monster enters battle with: its max HP unless it only pretends to have that much.
func initial_hp() -> int:
	return start_hp if start_hp >= 0 else max_hp


func pick_action_index(state: BattleState, setup: BattleSetup, rng: RandomNumberGenerator) -> int:
	var valid: Array[int] = []
	for i in action_pool.size():
		if action_pool[i].check_preconditions(state, setup, id):
			valid.append(i)
	if valid.is_empty():
		return rng.randi_range(0, action_pool.size() - 1)
	return valid[rng.randi() % valid.size()]


func _init(
	p_id: String,
	p_name: String,
	p_hp: int,
	p_size: Vector2i,
	p_color: Color
) -> void:
	id = p_id
	display_name = p_name
	max_hp = p_hp
	current_hp = p_hp
	grid_size = p_size
	color = p_color
