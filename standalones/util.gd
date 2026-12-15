extends Node


## Exponential decay function intended to replace
## the lerp function.
## Usage:
## [codeblock]
## # useful range is about [1,25], slow to fast
## var decay = 16
## func _process(dt: float) -> void:
##     a = exp_decay(a, b, decay, dt)
## [/codeblock]
## Source: Freya Holmer
func exp_decay(a, b, decay, dt) -> float:
	return b + (a - b) * exp(-decay * dt)
