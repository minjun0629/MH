shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(0.153, 0.102, 0.075, 1.0);
varying vec4 icon_tint;

void vertex() {
	icon_tint = COLOR;
}

void fragment() {
	vec4 icon = texture(TEXTURE, UV);
	float surrounding_alpha = 0.0;
	// 원본 도트 기준 2px 바깥쪽까지 아이콘의 실루엣을 확장한다.
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			if (abs(x) + abs(y) <= 3) {
				vec2 sample_uv = UV + vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE;
				surrounding_alpha = max(surrounding_alpha, texture(TEXTURE, sample_uv).a);
			}
		}
	}
	float outline_alpha = surrounding_alpha * outline_color.a * (1.0 - icon.a);
	float combined_alpha = icon.a + outline_alpha;
	vec3 combined_rgb = (icon.rgb * icon.a + outline_color.rgb * outline_alpha) / max(combined_alpha, 0.001);
	COLOR = vec4(combined_rgb, combined_alpha) * icon_tint;
}
