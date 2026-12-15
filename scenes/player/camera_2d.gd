extends Camera2D

@export var player: Player
## [1,25] Slow to fast lerping
@export_range(1, 25, 0.1) var decay = 10


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	self.global_position.x = Util.exp_decay(
		self.global_position.x, player.global_position.x, decay, delta
	)
	self.global_position.y = Util.exp_decay(
		self.global_position.y, player.global_position.y, decay, delta
	)
