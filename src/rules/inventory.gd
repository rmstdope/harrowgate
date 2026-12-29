class_name Inventory
extends RefCounted
## Everything one character carries, in their hands and otherwise, in a limited number of slots
## [D79].

## A character has as many as their strength [D32], counted when the inventory is made.
var slots: int
## Held, and takes a slot. Null for a monster. Set when the inventory is made: nothing changes
## hands yet, and an assignment would get round the slot limit.
var weapon: Weapon:
	get:
		return _weapon
	set(_value):
		push_error("What is held cannot be changed.")
## Held, and takes a slot. Null when no shield is carried. Set like [member weapon].
var shield: Shield:
	get:
		return _shield
	set(_value):
		push_error("What is held cannot be changed.")

var _weapon: Weapon
var _shield: Shield
var _items: Array[Item] = []


func _init(slot_count: int, held_weapon: Weapon, held_shield: Shield) -> void:
	slots = slot_count
	_weapon = held_weapon
	_shield = held_shield


## Takes [param item] if there is room. Otherwise nothing changes and the answer is false.
func add(item: Item) -> bool:
	assert(item != weapon and item != shield, "The item is already held.")
	assert(not _items.has(item), "The item is already carried.")
	_items.append(item)
	if slots_used() > slots:
		_items.pop_back()
		return false
	return true


## Takes [param item] out of what is carried, which leaves what is held alone. False when it is
## not carried.
func remove(item: Item) -> bool:
	var at: int = _items.find(item)
	if at < 0:
		return false
	_items.remove_at(at)
	return true


## A copy of the list, in the order taken, without the weapon and shield held.
func items() -> Array[Item]:
	return _items.duplicate()


## The slots taken, the held weapon and shield included.
func slots_used() -> int:
	var used: int = int(weapon != null) + int(shield != null)
	var stacked: Dictionary[StringName, int] = {}
	for item: Item in _items:
		if item.stack_size == 1:
			used += 1
			continue
		# A stacking item opens a slot when the ones before it have filled theirs.
		var before: int = stacked.get(item.id, 0)
		if before % item.stack_size == 0:
			used += 1
		stacked[item.id] = before + 1
	return used
