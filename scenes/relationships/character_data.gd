class_name CharacterData
extends Resource

var first: PackedStringArray = (
	FileAccess.get_file_as_string("res://assets/characters/first.txt").split("\n", false)
)
var last: PackedStringArray = (
	FileAccess.get_file_as_string("res://assets/characters/last.txt").split("\n", false)
)
@export var id: int = -1
@export var first_name: String
@export var last_name: String
@export var personality: Personality
@export var starting_memory: NPCMemory
@export var possible_favors: Array[Favor]
@export var worn_accessories: Array[AccessoryManager.Accessory] = []


func randomize() -> void:
	first_name = generate_first_name()
	last_name = generate_last_name()
	if not personality:
		personality = Personality.new()
		personality.randomize()
	if possible_favors.is_empty():
		possible_favors = FavorDatabase.generate_favors(personality)

	var random_queue := AccessoryManager.FILES.keys()
	random_queue.shuffle()
	for i in range(clampi(round(randfn(1.5, 0.5)), 1, random_queue.size())):
		worn_accessories.append(random_queue[i])


#TODO Add the character visual customization


func generate_first_name() -> String:
	return first[randi_range(0, first.size() - 1)]


func generate_last_name() -> String:
	return last[randi_range(0, last.size() - 1)]
