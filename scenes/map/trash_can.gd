@tool
extends InteractibleBody

enum TrashState {
	CLOSED_EMPTY,
	CLOSED_FULL,
	OPEN_FULL,
	OPEN_EMPTY,
}
@export var trash_open_empty: Sprite2D
@export var trash_open_full: Sprite2D
var state := TrashState.CLOSED_FULL

# func _ready() -> void:
# 	super()


func update_trash() -> void:
	trash_open_empty.visible = state == TrashState.OPEN_EMPTY
	trash_open_full.visible = state == TrashState.OPEN_FULL


func interact() -> void:
	super()
	if PromiseManager.perform_action(Favor.Action.DISPOSE_PRINT):
		state = TrashState.OPEN_FULL
		update_trash()
		Global.bubble(self, "gone forever...")
		return
	if PromiseManager.perform_action(Favor.Action.SEARCH_TRASH):
		state = TrashState.OPEN_EMPTY
		update_trash()
		Global.bubble(self, "found it!")
		return
	match state:
		TrashState.CLOSED_EMPTY:
			state = TrashState.OPEN_EMPTY
		TrashState.CLOSED_FULL:
			state = TrashState.OPEN_FULL
		TrashState.OPEN_FULL:
			state = TrashState.OPEN_EMPTY
			SignalBus.trash_taken_out.emit()
		TrashState.OPEN_EMPTY:
			state = TrashState.CLOSED_EMPTY
	update_trash()
