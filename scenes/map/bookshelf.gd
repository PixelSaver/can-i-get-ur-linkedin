@tool
extends InteractibleBody

# func _ready() -> void:
# 	super()


func interact() -> void:
	super()
	if PromiseManager.perform_action(Favor.Action.GET_BOOK):
		Global.bubble(self, "book grabbed!")
	else:
		Global.bubble(self, "nothing to read")
