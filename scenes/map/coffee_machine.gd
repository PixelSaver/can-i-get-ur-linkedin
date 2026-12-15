@tool
extends InteractibleBody

enum CoffeeState {
	NO_COFFEE,
	BREWING_COFFEE,
	HAS_COFFEE,
}
@export var anim_player: AnimationPlayer

var state := CoffeeState.NO_COFFEE


func _ready() -> void:
	super()
	anim_player.animation_finished.connect(_on_anim_finished)


func _on_anim_finished(anim_name: String) -> void:
	if anim_name == "coffee":
		state = CoffeeState.HAS_COFFEE
	elif anim_name == "RESET":
		state = CoffeeState.NO_COFFEE


func interact() -> void:
	super()
	if state == CoffeeState.NO_COFFEE:
		anim_player.play("coffee")
	elif state == CoffeeState.HAS_COFFEE:
		SignalBus.coffee_taken.emit()
		anim_player.play("RESET")
