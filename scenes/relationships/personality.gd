class_name Personality
extends Resource
@export_range(0.0, 1.0) var agreeableness: float = 0.5
@export_range(0.0, 1.0) var impulsiveness: float = 0.5
@export_range(0.0, 1.0) var jealousy: float = 0.5
## how social, talkative, energetic, and assertive a person is. Extraverted people
## are energized by social interaction and crowds, while introverts prefer solitude
## and reflection.
@export_range(0.0, 1.0) var extraversion: float = 0.5
@export_range(0.0, 1.0) var busyness: float = 0.5


static func get_random_personality() -> Personality:
	var p = Personality.new()
	p.randomize()
	return p


func randomize() -> void:
	impulsiveness = generate_trait()
	agreeableness = generate_trait()
	jealousy = generate_trait()
	extraversion = generate_trait()
	busyness = generate_trait()


func generate_trait() -> float:
	return clampf(randfn(0.5, 0.4), 0.0, 1.0)
