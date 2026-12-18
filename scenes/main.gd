extends Node2D
class_name Main

@export_multiline() var loss_cutscene := """the layoff came... and your name was on it
there was nothing you could do but leave
unfortunately, linkedin could not save you from the terrors of a normal company
better luck next time (or never in this economy)
THANKS FOR PLAYING"""
@export_multiline() var won_cutscene := """the layoff came... and went
you're safe. how lucky. you've made enough friends to last you for Q1 of this year
now? now you find more connections to make your next job easier, of course
or have you changed your ways?
THANKS FOR PLAYING"""


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Global.main = self
	PromiseManager.reset_run()
	RelationshipManager.reset_run()
	Global.has_dialog = false
	SignalBus.day_changed.connect(_on_day_changed)


func _on_day_changed(new_day: int) -> void:
	if new_day >= Global.total_days:
		var message = (
			won_cutscene
			if RelationshipManager.get_total_friendship() >= Global.goal
			else loss_cutscene
		)
		var cut: Cutscene = Global.go_to_scene(Global.Scene.CUTSCENE)
		cut.start_cutscene(message, func(): Global.go_to_scene(Global.Scene.START))
