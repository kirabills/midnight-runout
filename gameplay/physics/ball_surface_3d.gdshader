shader_type spatial;
render_mode depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D surface_texture : source_color, filter_linear, repeat_enable;
uniform float surface_seed = 0.0;

varying vec3 sphere_position;

void vertex() {
	sphere_position = VERTEX;
}

void fragment() {
	vec3 sphere = normalize(sphere_position);
	vec3 base = texture(surface_texture, UV).rgb;

	// Variação extremamente discreta impressa na superfície. Como está em
	// coordenadas locais, ela gira com a malha e torna o rolamento legível até
	// nas bolas lisas, sem parecer uma textura suja ou um efeito arcade.
	float surface_wave = sin((sphere.x * 1.31 + sphere.z * 0.83 + surface_seed) * 8.0);
	float curved_trace = 1.0 - smoothstep(0.025, 0.085, abs(sphere.z * 0.78 + sphere.x * 0.31 - 0.18));
	base *= 0.985 + surface_wave * 0.012;
	base = mix(base, base * 0.88, curved_trace * 0.10);
	float surface_brightness = max(base.r, max(base.g, base.b));
	float bright_surface = smoothstep(0.72, 0.96, surface_brightness);
	// O branco das listradas e dos selos recebe menos energia especular para
	// que o highlight nunca apague o número preto em ângulos rasantes.
	base *= mix(1.0, 0.91, bright_surface);

	ALBEDO = base;
	ROUGHNESS = mix(0.27, 0.48, bright_surface);
	SPECULAR = mix(0.54, 0.22, bright_surface);
	METALLIC = 0.0;
}
