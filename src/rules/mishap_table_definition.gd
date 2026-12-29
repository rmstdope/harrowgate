class_name MishapTableDefinition
extends Resource
## A table of mishaps as content describes it [D77].

## Each entry is as likely as any other.
@export var entries: Array[Mishap.Kind] = []


func build() -> MishapTable:
	return MishapTable.new(entries)
