class_name WeaponDefinition
extends Resource
## A weapon as content describes it. Each build is a new weapon, so wear is never shared.

## The skill that attacks and parries with the weapon roll against.
@export var skill: StringName
@export var damage_count: int
@export var damage_sides: int
## What a new weapon starts with.
@export var durability: int


func build() -> Weapon:
	return Weapon.new(skill, damage_count, damage_sides, durability)
