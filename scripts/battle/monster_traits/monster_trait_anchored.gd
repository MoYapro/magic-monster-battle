class_name MonsterTraitAnchored extends MonsterTraitData

# The monster never leaves its cell: pushes do not move it.


func _init() -> void:
	super("Anchored", 1)


static func is_anchored(enemy: EnemyData) -> bool:
	return enemy != null and enemy.traits.any(
			func(t: MonsterTraitData) -> bool: return t is MonsterTraitAnchored)
