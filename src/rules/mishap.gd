class_name Mishap
extends RefCounted
## One mishap that befell a caster, for the casting to report [D77].

enum Kind { SPELL_DAMAGE, CONDITION }

## The [member condition] of a mishap that gave none.
const NO_CONDITION: int = -1

var kind: Kind
## The damage rolled, before armour. Zero unless [member kind] is spell damage.
var damage_rolled: int = 0
## The hit points the caster lost.
var damage_taken: int = 0
## The [enum Combatant.Attribute] whose condition the caster gained.
var condition: int = NO_CONDITION


func _init(mishap_kind: Kind) -> void:
	kind = mishap_kind
