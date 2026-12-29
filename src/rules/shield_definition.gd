class_name ShieldDefinition
extends Resource
## A shield as content describes it. Each build is a new shield, so wear is never shared.

## What a new shield starts with.
@export var durability: int


func build() -> Shield:
	return Shield.new(durability)
