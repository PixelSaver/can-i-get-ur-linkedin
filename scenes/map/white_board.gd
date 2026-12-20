@tool
extends InteractibleBody

enum BoardState {
	EMPTY,
	FULL,
}

@onready var anim : AnimatedSprite2D = $CollisionShape2D/AnimatedSprite2D
var state := BoardState.EMPTY
# func _ready() -> void:
# 	super()

func update_board() -> void:
	if state == BoardState.EMPTY:
		anim.play("empty")
	if state == BoardState.FULL:
		pass


func interact() -> void:
	super()
	#TODO Get the animation synced with promise
	if PromiseManager.perform_action(Favor.Action.WIPE_BOARD):
		Global.bubble(self, "squeaky clean")
		return
	if PromiseManager.perform_action(Favor.Action.DO_PRESENTATION):
		Global.bubble(self, "wow im so smart")
		return
	match state:
		BoardState.EMPTY:
			state = BoardState.FULL
		BoardState.FULL:
			state = BoardState.EMPTY
			#SignalBus.trash_taken_out.emit()
	update_board()
