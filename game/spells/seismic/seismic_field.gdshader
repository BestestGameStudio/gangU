shader_type canvas_item;
render_mode unshaded;

uniform sampler2D world_screen : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	float radius = length(UV - vec2(0.5));
	float coverage = 1.0 - smoothstep(0.485, 0.5, radius);
	vec3 world_color = texture(world_screen, SCREEN_UV).rgb;
	float gray = dot(world_color, vec3(0.2126, 0.7152, 0.0722));
	COLOR = vec4(vec3(gray), coverage * COLOR.a);
}
