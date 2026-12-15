extends Control

@export var dialogue_resource: DialogueResource


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("1"):
		Global.start_npc_dialogue(0, dialogue_resource)
