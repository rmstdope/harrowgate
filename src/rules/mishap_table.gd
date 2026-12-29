class_name MishapTable
extends RefCounted
## The mishaps a fumbled casting can cause, one of which a die picks. Nothing about it changes by
## being rolled on.

var entries: Array[Mishap.Kind]


## The entries are copied.
func _init(mishap_entries: Array[Mishap.Kind]) -> void:
	entries = mishap_entries.duplicate()


## Picks a mishap of [param spell] and applies it to [param caster] at once, with no defence. A
## caster with every condition cannot gain another, so the die picks among the other entries.
func strike(caster: Combatant, spell: Spell, dice: Dice) -> Mishap:
	var possible: Array[Mishap.Kind] = entries.filter(
		func(kind: Mishap.Kind) -> bool: return kind != Mishap.Kind.CONDITION or caster.can_exert()
	)
	assert(not possible.is_empty(), "No mishap in the table can happen to the caster.")
	var mishap: Mishap = Mishap.new(possible[dice.roll(possible.size()) - 1])
	match mishap.kind:
		Mishap.Kind.SPELL_DAMAGE:
			mishap.damage_rolled = dice.roll_sum(spell.damage_count, spell.damage_sides)
			mishap.damage_taken = caster.take_damage(mishap.damage_rolled)
		Mishap.Kind.CONDITION:
			mishap.condition = _missing_condition(caster, dice)
			caster.gain_condition(mishap.condition as Combatant.Attribute)
	return mishap


static func _missing_condition(caster: Combatant, dice: Dice) -> Combatant.Attribute:
	var missing: Array[Combatant.Attribute] = []
	for attribute: Combatant.Attribute in Combatant.Attribute.values():
		if not caster.has_condition(attribute):
			missing.append(attribute)
	return missing[dice.roll(missing.size()) - 1]
