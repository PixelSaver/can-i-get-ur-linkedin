@tool
extends StyleBox
class_name ScaledStyleBoxTexture

@export var texture: Texture2D:
	set(value):
		texture = value
		emit_changed()

@export_range(1, 16, 1) var texture_scale := 2:
	set(value):
		texture_scale = maxi(1, value)
		_update_margins()

# An empty region uses the entire texture. Slice margins are in source pixels.
@export var region_rect := Rect2():
	set(value):
		region_rect = value
		emit_changed()

@export var margin_left := 0.0:
	set(value):
		margin_left = maxf(0.0, value)
		_update_margins()

@export var margin_top := 0.0:
	set(value):
		margin_top = maxf(0.0, value)
		_update_margins()

@export var margin_right := 0.0:
	set(value):
		margin_right = maxf(0.0, value)
		_update_margins()

@export var margin_bottom := 0.0:
	set(value):
		margin_bottom = maxf(0.0, value)
		_update_margins()


func _update_margins() -> void:
	# StyleBox has no script virtual for its fallback content margins.
	# set_content_margin(SIDE_LEFT, margin_left * texture_scale)
	# set_content_margin(SIDE_TOP, margin_top * texture_scale)
	# set_content_margin(SIDE_RIGHT, margin_right * texture_scale)
	# set_content_margin(SIDE_BOTTOM, margin_bottom * texture_scale)
	# emit_changed()
	pass


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	if texture == null or not rect.has_area():
		return

	var texture_rect := Rect2(Vector2.ZERO, texture.get_size())
	var source := texture_rect if region_rect == Rect2() else region_rect.intersection(texture_rect)
	if not source.has_area():
		return

	var src_x := _slice_edges(source.position.x, source.size.x, margin_left, margin_right)
	var src_y := _slice_edges(source.position.y, source.size.y, margin_top, margin_bottom)
	var dst_x := _slice_edges(
		rect.position.x,
		rect.size.x,
		(src_x.y - src_x.x) * texture_scale,
		(src_x.w - src_x.z) * texture_scale
	)
	var dst_y := _slice_edges(
		rect.position.y,
		rect.size.y,
		(src_y.y - src_y.x) * texture_scale,
		(src_y.w - src_y.z) * texture_scale
	)

	for y in range(3):
		for x in range(3):
			var src := Rect2(src_x[x], src_y[y], src_x[x + 1] - src_x[x], src_y[y + 1] - src_y[y])
			var dst := Rect2(dst_x[x], dst_y[y], dst_x[x + 1] - dst_x[x], dst_y[y + 1] - dst_y[y])
			if src.has_area() and dst.has_area():
				texture.draw_rect_region(to_canvas_item, dst, src)


static func _slice_edges(start: float, length: float, first: float, last: float) -> Vector4:
	if first + last >= length:
		var split := start + length * (first / (first + last))
		return Vector4(start, split, split, start + length)
	return Vector4(start, start + first, start + length - last, start + length)
