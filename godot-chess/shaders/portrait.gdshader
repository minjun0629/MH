shader_type canvas_item;
void fragment() {
	vec4 img = texture(TEXTURE, UV);
	float radius = length(UV - 0.5);
	float edge = fwidth(radius);
	img.a *= 1.0 - smoothstep(0.49 - edge, 0.49, radius);
	COLOR = img;
}
