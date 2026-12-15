class_name Personality
extends Resource
@export_range(0.0, 1.0) var sociability: float = 0.5
@export_range(0.0, 1.0) var cheerfulness: float = 0.5
@export_range(0.0, 1.0) var kindness: float = 0.5
@export_range(0.0, 1.0) var curiosity: float = 0.5
@export_range(0.0, 1.0) var confidence: float = 0.5

static func get_random_personality() -> Personality:
	var p = Personality.new()
	p.randomize()
	return p

func randomize() -> void:
	sociability = generate_trait()
	cheerfulness = generate_trait()
	kindness = generate_trait()
	curiosity = generate_trait()
	confidence = generate_trait()

func generate_trait() -> float:
	return clampf(randfn(0.5, 0.2), 0.0, 1.0)
