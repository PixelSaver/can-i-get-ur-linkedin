@tool
extends InteractibleBody

# func _ready() -> void:
# 	super()


func interact() -> void:
	super()
	if PromiseManager.perform_action(Favor.Action.GET_WATER):
		Global.bubble(self, "water grabbed!")
	else:
		Global.bubble(self, "*drinking sounds*")
