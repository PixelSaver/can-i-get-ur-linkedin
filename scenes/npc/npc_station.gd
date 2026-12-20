extends Marker2D
## Class to store where an npc can go.
class_name NPCStation

enum Type {
	COFFEE,
	PRINTER,
	TRASH,
	CUBICLE,
	WHITEBOARD,
	WATER,
	BOOKSHELF,
}

@export var interactible_body: InteractibleBody
@export var station_type: Type = Type.CUBICLE
var occupied := false


func _ready() -> void:
	if interactible_body == null:
		interactible_body = get_parent() as InteractibleBody
	if station_type != Type.CUBICLE and interactible_body == null:
		push_error("Station couldn't find interactible body.")
		return
	StationManager.register_station(self)


func _exit_tree() -> void:
	StationManager.stations.erase(self)


func is_occupied() -> bool:
	return occupied
