class_name MonsterTraitFireImmunity extends MonsterTraitData

# Fire spells deal no damage and apply no fire; Detonate blasts pass it by.


func _init() -> void:
	super("Fire Immune", 2)


static func is_immune(enemy: EnemyData) -> bool:
	return enemy != null and enemy.traits.any(
			func(t: MonsterTraitData) -> bool: return t is MonsterTraitFireImmunity)
