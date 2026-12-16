class_name CharacterData
extends Resource

@export var id: int = -1
@export var first_name: String
@export var last_name: String
@export var personality: Personality
@export var starting_memory: NPCMemory


func randomize() -> void:
	first_name = generate_first_name()
	last_name = generate_last_name()
	if not personality:
		personality = Personality.new()
		personality.randomize()


#TODO Add the character visual customization


func generate_first_name() -> String:
	return ""


func generate_last_name() -> String:
	return ""
