extends Marker2D
## Class to store where an npc can go.
class_name NPCStation

enum Type {
	COFFEE,
	PRINTER,
	TRASH,
	CUBICLE,
}

@export var interactible_body: InteractibleBody
@export var station_type: Type = Type.CUBICLE
