@tool
extends InteractibleBody
class_name CoffeeMachine

enum CoffeeState {
	NO_COFFEE,
	BREWING_COFFEE,
	HAS_COFFEE,
}
@export var anim_player: AnimationPlayer

var state := CoffeeState.NO_COFFEE
signal coffee_brewed


func _ready() -> void:
	super()
	anim_player.animation_finished.connect(_on_anim_finished)


func _on_anim_finished(anim_name: String) -> void:
	if anim_name == "coffee":
		state = CoffeeState.HAS_COFFEE
		coffee_brewed.emit()
		if has_coffee():
			Global.bubble(self, "coffee brewed!")


func interact() -> void:
	super()
	if grab_coffee():
		var progressed := PromiseManager.perform_action(Favor.Action.GET_COFFEE)
		print("Coffee promise progressed? %s" % progressed)
		SignalBus.coffee_taken.emit()
		Global.bubble(self, "hot coffee!")
	elif not has_coffee() and brew_coffee():
		Global.bubble(self, "no coffee, brewing")
	else:
		Global.bubble(self, "already brewing")
	# if state == CoffeeState.NO_COFFEE:
	# 	anim_player.play("coffee")
	# elif state == CoffeeState.HAS_COFFEE:
	# 	SignalBus.coffee_taken.emit()
	# 	anim_player.play("RESET")


func has_coffee() -> bool:
	return state == CoffeeState.HAS_COFFEE


func grab_coffee() -> bool:
	if state == CoffeeState.HAS_COFFEE:
		anim_player.play("RESET")
		state = CoffeeState.NO_COFFEE
		return true
	return false


func brew_coffee() -> bool:
	if state == CoffeeState.NO_COFFEE:
		anim_player.play("coffee")
		state = CoffeeState.BREWING_COFFEE
		return true
	return false
