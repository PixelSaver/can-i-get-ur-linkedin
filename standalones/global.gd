extends Node

var main: Main
var player: Player
@onready var player_settings := PlayerSettings.new()
var player_name:
	set(val):
		player_settings.player_name = val
	get():
		return player_settings.player_name
var map: Map
var hud: HUD


func _ready() -> void:
	AudioManager.volume_changed.connect(player_settings.update_bus_volume)


#region Scene Managing
enum Scene {
	SPLASH,
	START,
	MAIN,
	CUTSCENE,
	CREDITS,
}
const DEFAULT_SCENE = Scene.START
var current_scene: Scene = Scene.START
var goal := 100
var total_days: int = 7

var scenes: Dictionary[Scene, PackedScene] = {
	Scene.SPLASH: preload("res://scenes/splash/splash_screen.tscn"),
	Scene.START: preload("res://scenes/start/start_screen.tscn"),
	Scene.MAIN: preload("res://scenes/main.tscn"),
	Scene.CUTSCENE: preload("res://scenes/cutscene/cutscene_screen.tscn"),
	# Scene.CREDITS: preload("res://scenes/.ts"),
}


func get_scene(scene: Scene) -> PackedScene:
	if scenes.has(scene):
		return scenes.get(scene)
	else:
		print(
			(
				"Failed to get scene #(%s) <%s>, returning scene#(%s) <%s>"
				% [scene, Scene.keys()[scene], DEFAULT_SCENE, Scene.keys()[DEFAULT_SCENE]]
			)
		)
		current_scene = DEFAULT_SCENE
		return scenes.get(DEFAULT_SCENE)


var current_scene_node: Node = null


func go_to_scene(scene_id: Scene) -> Node:
	var tree := get_tree()
	var outgoing = current_scene_node
	if not is_instance_valid(outgoing):
		outgoing = tree.current_scene

	current_scene = scene_id
	var incoming = get_scene(scene_id).instantiate()
	tree.root.add_child(incoming)
	tree.current_scene = incoming

	if is_instance_valid(outgoing) and not outgoing.is_queued_for_deletion():
		# end_anim() can itself request this transition.
		outgoing.queue_free()

	if incoming is PixelMenu:
		incoming.start_anim()
	return incoming


#endregion
const THOUGHT_PANEL: PackedScene = preload("res://scenes/npc/thought_panel.tscn")


func has_won() -> bool:
	return RelationshipManager.get_total_friendship() >= goal


## Adds bubble above a node
func bubble(node: Node2D, message: String) -> ThoughtBubble:
	if not is_instance_valid(hud) or not is_instance_valid(node) or message.is_empty():
		return null
	var inst := THOUGHT_PANEL.instantiate() as ThoughtBubble
	inst.follow_node(node)
	hud.add_child(inst)
	inst.show_message(message)
	return inst


const SMALL_TALK_DIALOG: DialogueResource = preload("res://assets/dialog/revamped_hi.dialogue")
# const SMALL_TALK_DIALOG: DialogueResource = preload("res://assets/dialog/friendship_test.dialogue")
var has_dialog := false


func start_npc_dialogue(
	npc_id: int, dialogue_resource: DialogueResource, cue: String = ""
) -> CustomBalloon:
	if has_dialog:
		return null
	has_dialog = true
	var character_data := RelationshipManager.get_character(npc_id)
	var memory := RelationshipManager.get_memory(npc_id)
	if character_data == null:
		push_warning("No character registered for ID %s" % npc_id)
		return null
	var balloon = DialogueManager.show_dialogue_balloon(
		dialogue_resource,
		cue,
		[
			{
				"npc_id": npc_id,
				"npc": character_data,
				"memory": memory,
				"p": character_data.personality
			}
		]
	)
	balloon.dialogue_ended.connect(
		func(res: DialogueResource):
			if res == dialogue_resource:
				has_dialog = false,
		CONNECT_ONE_SHOT
	)
	return balloon


#region animation
const hover_e: PackedScene = preload("res://scenes/dialog/hover_e.tscn")


func toggle_node_hover_e(node: InteractibleBody, toggle_value: bool = true) -> void:
	if toggle_value == false:
		for child in node.get_children():
			if child is HoverE:
				child.hover(false)
	else:
		var inst = hover_e.instantiate() as HoverE
		inst.position = node.get_e_position()
		node.add_child(inst)
		inst.hover(true)
#endregion
