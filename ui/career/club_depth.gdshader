shader_type canvas_item;
render_mode unshaded;

uniform float perspective : hint_range(0.0, 0.12) = 0.045;
uniform float depth_strength : hint_range(0.0, 1.0) = 0.42;
uniform vec4 warm_light : source_color = vec4(1.0, 0.72, 0.38, 1.0);
uniform vec4 environment_tint : source_color = vec4(1.0);
uniform float event_glow : hint_range(0.0, 0.25) = 0.0;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float depth_scale = 1.0 + centered.y * perspective;
	vec2 projected_uv = vec2(centered.x / depth_scale, centered.y) + vec2(0.5);
	vec4 base = texture(TEXTURE, projected_uv);
	float radial = clamp(1.0 - dot(centered * vec2(1.15, 0.82), centered * vec2(1.15, 0.82)), 0.0, 1.0);
	float floor_light = smoothstep(0.52, -0.34, centered.y) * 0.08 * depth_strength;
	vec3 graded = base.rgb * mix(1.08, 1.28, radial) * environment_tint.rgb;
	graded += warm_light.rgb * floor_light * base.a;
	graded += vec3(0.18, 0.03, 0.22) * event_glow * radial * base.a;
	COLOR = vec4(graded, base.a) * COLOR;
}
