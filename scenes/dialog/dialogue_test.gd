extends Control

@export var dialogue_resource : DialogueResource

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("1"):
		DialogueManager.show_dialogue_balloon(dialogue_resource)
