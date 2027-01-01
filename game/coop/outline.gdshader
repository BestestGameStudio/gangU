shader_type canvas_item;

uniform vec4 outline_color : source_color;

void fragment() {
	vec2 step_uv = TEXTURE_PIXEL_SIZE;
	vec2 cell = floor(UV / (step_uv * vec2(32.0, 48.0)));
	float edge = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 uv = UV + vec2(float(x), float(y)) * step_uv;
			if (floor(uv / (step_uv * vec2(32.0, 48.0))) == cell) {
				edge = max(edge, texture(TEXTURE, uv).a);
			}
		}
	}
	if (COLOR.a < 0.1 && edge > 0.5) {
		COLOR = outline_color;
	}
}
