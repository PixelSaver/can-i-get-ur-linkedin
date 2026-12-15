# Relationship Manager
extends Node

const manual_characters: Array[CharacterData] = [
	preload("res://assets/characters/test.tres"),
	# preload("res://assets/characters/"),
]


func _ready() -> void:
	for c in manual_characters:
		register_character(c)


var next_character_id = 0
var relationships: Dictionary = {}
var characters_by_id: Dictionary[int, CharacterData] = {}
@warning_ignore("unused_signal")
signal friendship_changed(character_id: int, old_value: int, new_value: int)


func register_character(c: CharacterData) -> void:
	if c.id < 0:
		push_error("Cannot register a character without a valid ID")
		return
	elif relationships.has(c.id):
		push_error("Character id: %s has already been registered." % c.id)
		return

	print("Character: (%s, %s) registered! (id=%s}" % [c.first_name, c.last_name, c.id])
	characters_by_id.set(c.id, c)
	relationships[c.id] = {"friendship": 0, "flags": {}}


func generate_character() -> CharacterData:
	while relationships.has(next_character_id):
		next_character_id += 1

	var character := CharacterData.new()
	character.id = next_character_id
	character.randomize()
	register_character(character)
	return character


func get_character(id: int) -> CharacterData:
	return characters_by_id.get(id) as CharacterData


func change_friendship(id: int, amount: int) -> void:
	if not relationships.has(id):
		return

	var old_value = relationships[id].friendship + amount
	var new_value = clampi(
		relationships[id].friendship + amount,
		0,
		100,
	)
	relationships[id].friendship = new_value
	if new_value != old_value:
		SignalBus.friendship_changed(id, old_value, new_value)


func get_friendship(id: int) -> int:
	if relationships.has(id):
		return relationships[id].friendship
	else:
		push_warning("No character found for id %s" % id)
		return 0
