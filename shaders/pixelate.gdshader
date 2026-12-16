shader_type canvas_item;
uniform float pixel_size = 4.;

void fragment() {
	vec2 tex_size = vec2(textureSize(TEXTURE, 0));
	vec2 pixel_uv = floor(UV * tex_size / pixel_size) * pixel_size / tex_size;
	COLOR = texture(TEXTURE, pixel_uv) * COLOR;
}

//void light() {
//	// Called for every pixel for every light affecting the CanvasItem.
//	// Uncomment to replace the default light processing function with this one.
//}
