class_name CastEvent

enum Type { PROJECTILE, FIZZLE, BACKFIRE }

var type: int  # Type enum value

# PROJECTILE fields
var spell: SpellData
var count: int = 1  # identical spells merged into this event
var total_damage: int
var on_hit_effects: Array[Dictionary]
var on_kill_effects: Array[Dictionary]
var mana_refund: int
var zap_mana_cost: int = 0  # total mana spent firing this zap; used by on_kill_effects
var bounces: int = 0  # number of additional targets to chain to after initial hit
var corrupted: bool = false  # consume existing status stacks on target as bonus damage
var reactive: bool = false   # branch on target's existing conditions at hit time
var sunder: bool = false     # each damage point strips two armor
var status_amps: Array[String] = []  # distinct statuses ("fire"/"wet"/"poison") that double damage
var splash: int = 0          # 1: orthogonal neighbours, 2+: all 8 surrounding cells
var hits: Array[Dictionary] = []  # {"enemy_id", "damage"} per enemy hit, with on-hit bonuses


func add_hit(enemy_id: String, damage: int) -> void:
	hits.append({"enemy_id": enemy_id, "damage": damage})


## Damage to show for this event: its biggest hit on an enemy, else its base damage.
func shown_damage() -> int:
	var best := -1
	for hit: Dictionary in hits:
		best = maxi(best, hit["damage"])
	return best if best >= 0 else total_damage

# BACKFIRE fields
var backfire_damage: int
var backfire_effects: Array[Dictionary]
