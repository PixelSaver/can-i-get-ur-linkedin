@tool
extends InteractibleBody


func interact() -> void:
	super()
	if PromiseManager.perform_action(Favor.Action.GET_PRINT):
		Global.bubble(self, "got it!")
	else:
		Global.bubble(self, "nothing to print")
