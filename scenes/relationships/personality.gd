class_name Personality
extends Resource
##  a person’s level of imagination, curiosity, intellectual depth, and preference for variety.
## Individuals scoring high enjoy novelty, abstract thinking, and art, while those scoring low
## prefer routine, tradition, and practicality.
@export_range(0.0, 1.0) var conscientiousness: float = 0.5
## orientation toward compassion, cooperativeness, kindness, and trustworthiness in social
## interactions. High agreeableness is linked to being empathetic and helpful, while low
## agreeableness is associated with being more competitive, skeptical, and focused on
## self-interest.
@export_range(0.0, 1.0) var agreeableness: float = 0.5
## imagination, curiosity, intellectual depth, and preference for variety. Individuals
## scoring high enjoy novelty, abstract thinking, and art, while those scoring low
## prefer routine, tradition, and practicality.
@export_range(0.0, 1.0) var openness: float = 0.5
## how social, talkative, energetic, and assertive a person is. Extraverted people
## are energized by social interaction and crowds, while introverts prefer solitude
## and reflection.
@export_range(0.0, 1.0) var extraversion: float = 0.5
## tendency to experience negative emotions, such as anxiety, stress, worry, and
## emotional instability. A high score indicates high emotional reactivity and
## mood swings, while a low score suggests a calm, secure, and resilient temperament.
@export_range(0.0, 1.0) var neuroticism: float = 0.5


static func get_random_personality() -> Personality:
	var p = Personality.new()
	p.randomize()
	return p


func randomize() -> void:
	conscientiousness = generate_trait()
	agreeableness = generate_trait()
	openness = generate_trait()
	extraversion = generate_trait()
	neuroticism = generate_trait()


func generate_trait() -> float:
	return clampf(randfn(0.5, 0.2), 0.0, 1.0)
