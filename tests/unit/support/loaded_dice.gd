extends Dice
## Dice that answer what a test loaded them with, in order, whatever they are asked to roll.

var _faces: Array[int] = []


func _init() -> void:
	super(1)


func load_faces(faces: Array[int]) -> void:
	_faces.append_array(faces)


func left() -> int:
	return _faces.size()


func roll(sides: int) -> int:
	if _faces.is_empty():
		return super(sides)
	return _faces.pop_front()
