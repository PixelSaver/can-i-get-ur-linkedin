extends Node2D
class_name Map

@export_subgroup("Nodes")
@export var nav_region: NavigationRegion2D
@export var npc_parent: Node2D
const NPC_SCENE: PackedScene = preload("res://scenes/npc/npc.tscn")

@export_category("Useful Tweaks")
## All characters that are manual need to be entered here
@export var manual_characters: Array[CharacterData] = [
# preload("res://assets/characters/test.tres"),
]
@export var target_npc_count := 5


# Called when the node enters the scene tree for the first time.
func _enter_tree() -> void:
	Global.map = self


func _ready() -> void:
	await get_parent().ready
	var region_rid := nav_region.get_rid()
	while NavigationServer2D.region_get_iteration_id(region_rid) == 0:
		await get_tree().physics_frame

	spawn_all_npcs()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("2") and OS.is_debug_build():
		Global.go_to_scene(Global.Scene.START)


func spawn_all_npcs() -> void:
	var i = 0
	while i < target_npc_count or i < manual_characters.size():
		spawn_npc(manual_characters[i] if i < manual_characters.size() else null)
		i += 1


func spawn_npc(data: CharacterData = null) -> void:
	if data != null:
		data = RelationshipManager.register_character(data)
	else:
		data = RelationshipManager.generate_character()
	if data == null:
		push_error("Character generation didn't work, aborting npc spawn")
		return

	var scene: NPC = NPC_SCENE.instantiate()
	scene.initialize_npc(RelationshipManager.get_memory(data.id))
	npc_parent.add_child(scene)
	scene.global_position = get_random_nav_point()


## Returns random point on navigation region (the map) in global coords
func get_random_nav_point() -> Vector2:
	var point = NavigationServer2D.region_get_random_point(nav_region.get_rid(), 1, true)
	print("Point is: %s" % point)
	return point
