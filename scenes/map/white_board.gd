@tool
extends InteractibleBody

enum BoardState {
	EMPTY,
	FULL,
}

var state := BoardState.EMPTY


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	SignalBus.fill_whiteboard.connect(
		func():
			state = BoardState.FULL
			update_board()
	)


func update_board() -> void:
	if state == BoardState.EMPTY:
		sprite.play("empty")
	if state == BoardState.FULL:
		sprite.play("full")


func interact() -> void:
	super()
	#TODO Get the animation synced with promise
	if state == BoardState.FULL and PromiseManager.perform_action(Favor.Action.WIPE_BOARD):
		Global.bubble(self, "squeaky clean")
		state = BoardState.EMPTY
		update_board()
		return
	if state == BoardState.EMPTY and PromiseManager.perform_action(Favor.Action.DO_PRESENTATION):
		Global.bubble(self, "wow im so smart")
		state = BoardState.FULL
		update_board()
		return
	match state:
		BoardState.EMPTY:
			state = BoardState.FULL
		BoardState.FULL:
			state = BoardState.EMPTY
			#SignalBus.trash_taken_out.emit()
	update_board()
