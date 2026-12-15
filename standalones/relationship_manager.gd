# Relationship Manager
extends Node

@warning_ignore("unused_signal")
signal friendship_changed(character_id: int, old_value: int, new_value: int)
var memory_by_id: Dictionary[int, NPCMemory] = {}
var next_character_id = 0

const manual_characters: Array[CharacterData] = [
	preload("res://assets/characters/test.tres"),
	# preload("res://assets/characters/"),
]


func _ready() -> void:
	for c in manual_characters:
		register_character(c)


func generate_character() -> CharacterData:
	while memory_by_id.has(next_character_id):
		next_character_id += 1

	var character := CharacterData.new()
	character.id = next_character_id
	character.randomize()
	register_character(character)
	return character


func register_character(c: CharacterData) -> void:
	if c == null or c.id < 0:
		push_error("Cannot register a character without a valid ID")
		return
	elif memory_by_id.has(c.id):
		push_error("Character id: %s has already been registered." % c.id)
		return

	print("Character: (%s, %s) registered! (id=%s}" % [c.first_name, c.last_name, c.id])
	var memory := _make_memory(c)
	memory_by_id[c.id] = memory


func _make_memory(character: CharacterData) -> NPCMemory:
	var out: NPCMemory = (
		character.starting_memory.duplicate()
		if character.starting_memory != null
		else NPCMemory.new()
	)
	out.character = character
	return out


func get_memory(npc_id: int) -> NPCMemory:
	return memory_by_id.get(npc_id) as NPCMemory


func get_friendship(npc_id: int) -> int:
	var memory := get_memory(npc_id)
	return memory.friendship if memory != null else 0


func get_character(npc_id) -> CharacterData:
	var memory := get_memory(npc_id)
	return memory.character if memory != null else CharacterData.new()


func change_friendship(npc_id: int, delta: int) -> void:
	var memory := get_memory(npc_id)
	if memory == null:
		return
	var old_value = memory.friendship
	memory.friendship += delta
	if memory.friendship != old_value:
		friendship_changed.emit(npc_id, old_value, memory.friendship)

#
#
# var relationships: Dictionary = {}
#
#

##
#
#
#
#
# func set_flag(npc_id: int, flag_id: String, flag_value: bool) -> void:
# 	if not relationships.has(npc_id):
# 		push_error(
# 			(
# 				"Setting flag %s of value %s for NPC ID %s that doesn't exist (the id doesn't exist)"
# 				% [flag_id, flag_value, npc_id]
# 			)
# 		)
# 		return
#
# 	var flags: Dictionary = relationships[npc_id]["flags"]
# 	if flag_value:
# 		flags.set(flag_id, true)
# 	else:
# 		flags.erase(flag_id)
#
#
# func has_flag(npc_id: int, flag: String) -> bool:
# 	if not relationships.has(npc_id):
# 		push_error(
# 			"Checking flag %s NPC ID %s that doesn't exist (the id doesn't exist)" % [flag, npc_id]
# 		)
# 		return false
# 	var flags: Dictionary = relationships[npc_id]["flags"]
# 	return flags.get(flag, false)
