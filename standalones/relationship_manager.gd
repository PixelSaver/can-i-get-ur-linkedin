# Relationship Manager
extends Node

@warning_ignore("unused_signal")
signal friendship_changed(character_id: int, old_value: int, new_value: int)
var memory_by_id: Dictionary[int, NPCMemory] = {}
var next_character_id = 0


## Generates a character randomly, assigns them an id, and registers them
func generate_character() -> CharacterData:
	while memory_by_id.has(next_character_id):
		next_character_id += 1

	var character := CharacterData.new()
	character.id = next_character_id
	character.randomize()
	register_character(character)
	return character


func register_character(c: CharacterData) -> CharacterData:
	if c == null or c.id < 0:
		push_error("Cannot register a character without a valid ID")
		return
	elif memory_by_id.has(c.id):
		push_error("Character id: %s has already been registered." % c.id)
		return

	print("Character: (%s, %s) registered! (id=%s}" % [c.first_name, c.last_name, c.id])

	var memory := NPCMemory.new()
	if c.starting_memory != null:
		memory = c.starting_memory.duplicate() as NPCMemory
	memory.character = c
	memory_by_id[c.id] = memory
	return c


func get_memory(npc_id: int) -> NPCMemory:
	return memory_by_id.get(npc_id) as NPCMemory


func get_friendship(npc_id: int) -> int:
	var memory := get_memory(npc_id)
	if memory == null:
		push_warning("RelationshipManager.get_friendship: NPC ID %s is not registered." % npc_id)
		return 0
	return memory.friendship


func get_total_friendship() -> int:
	var out := 0
	for memory in memory_by_id.values():
		out += memory.friendship
	return out


func get_character(npc_id) -> CharacterData:
	var memory := get_memory(npc_id)
	if memory == null:
		push_warning("RelationshipManager.get_character: NPC ID %s is not registered." % npc_id)
		return CharacterData.new()
	return memory.character


func change_friendship(npc_id: int, delta: int) -> void:
	var memory := get_memory(npc_id)
	if memory == null:
		push_error("RelationshipManager.change_friendship: NPC ID %s is not registered (delta: %s)." % [npc_id, delta])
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
