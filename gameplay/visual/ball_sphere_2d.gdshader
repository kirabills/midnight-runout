shader_type canvas_item;
render_mode unshaded;

uniform vec4 ball_orientation = vec4(0.0, 0.0, 0.0, 1.0);
uniform float ball_index = 0.0;
// Alfa do tint representa intensidade. Todos os parâmetros abaixo são apenas
// de fragmento e não participam da simulação física.
uniform vec4 cosmetic_tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float cosmetic_metallic : hint_range(0.0, 1.0) = 0.0;
uniform float cosmetic_emission : hint_range(0.0, 0.45) = 0.0;
// 0 clássico, 1 metal, 2 neon, 3 fogo, 4 gelo, 5 cósmico.
uniform float cosmetic_skin : hint_range(0.0, 5.0) = 0.0;

vec3 rotate_inverse_quaternion(vec4 quaternion, vec3 vector) {
	vec3 inverse_axis = -quaternion.xyz;
	return vector + 2.0 * cross(inverse_axis, cross(inverse_axis, vector) + quaternion.w * vector);
}

void fragment() {
	vec2 disc = UV * 2.0 - 1.0;
	float radius_squared = dot(disc, disc);
	float edge_width = max(fwidth(radius_squared) * 0.85, 0.0015);
	float silhouette = 1.0 - smoothstep(1.0 - edge_width, 1.0 + edge_width, radius_squared);

	float height = sqrt(max(0.0, 1.0 - radius_squared));
	// Mundo da física: X acompanha a largura da mesa, Y aponta para a câmera e
	// Z acompanha a altura da mesa. A orientação inversa recupera a coordenada
	// pintada na superfície da bola.
	vec3 world_normal = normalize(vec3(disc.x, height, disc.y));
	vec3 surface = normalize(rotate_inverse_quaternion(ball_orientation, world_normal));
	float longitude = atan(surface.x, surface.z);
	float latitude = asin(clamp(surface.y, -1.0, 1.0));
	float raw_surface_u = longitude / (2.0 * PI) + 0.5;
	float surface_v = 0.5 - latitude / PI;
	vec2 surface_uv = vec2(fract(raw_surface_u), surface_v);

	float safe_index = clamp(floor(ball_index + 0.5), 0.0, 15.0);
	vec2 cell = vec2(mod(safe_index, 4.0), floor(safe_index / 4.0));
	// Cada mapa 256x128 possui 16 px repetidos em volta. A margem impede que
	// mipmaps pequenos misturem a cor de duas bolas vizinhas do atlas.
	vec2 atlas_size = vec2(1152.0, 640.0);
	vec2 cell_pitch = vec2(288.0, 160.0);
	vec2 atlas_pixel = cell * cell_pitch + vec2(16.0) + surface_uv * vec2(256.0, 128.0);
	vec2 atlas_uv = atlas_pixel / atlas_size;
	// A longitude salta de 1 para 0 na emenda traseira. Se o hardware calcula o
	// mipmap diretamente desse salto, escolhe um nível muito borrado e desenha
	// uma linha parecida com rachadura. Recolocamos as derivadas no intervalo
	// periódico antes de selecionar explicitamente o nível de detalhe.
	float du_dx = dFdx(raw_surface_u);
	float du_dy = dFdy(raw_surface_u);
	if (abs(du_dx) > 0.5) {
		du_dx -= sign(du_dx);
	}
	if (abs(du_dy) > 0.5) {
		du_dy -= sign(du_dy);
	}
	vec2 texel_gradient_x = vec2(du_dx * 256.0, dFdx(surface_v) * 128.0);
	vec2 texel_gradient_y = vec2(du_dy * 256.0, dFdy(surface_v) * 128.0);
	float footprint_squared = max(dot(texel_gradient_x, texel_gradient_x), dot(texel_gradient_y, texel_gradient_y));
	float surface_lod = clamp(0.5 * log2(max(footprint_squared, 1.0)), 0.0, 4.0);
	vec3 base = textureLod(TEXTURE, atlas_uv, surface_lod).rgb;
	base = mix(base, base * cosmetic_tint.rgb, cosmetic_tint.a);
	float skin = floor(cosmetic_skin + 0.5);
	vec3 skin_light = vec3(0.0);
	if (skin > 0.5 && skin < 1.5) {
		// Metal escovado: menos saturação e uma faixa fria refletida.
		float luminance = dot(base, vec3(0.299, 0.587, 0.114));
		base = mix(base, vec3(luminance) * vec3(0.82, 0.94, 1.08), 0.46);
		float brushed = 0.5 + 0.5 * sin(surface_uv.y * 92.0);
		skin_light += vec3(0.55, 0.76, 0.92) * brushed * 0.13;
	} else if (skin > 1.5 && skin < 2.5) {
		// Neon: corpo mais escuro e aro ciano emissivo.
		base = mix(base, base * vec3(0.50, 0.82, 0.96), 0.38);
		skin_light += vec3(0.18, 1.00, 1.00) * pow(1.0 - height, 2.05) * 0.72;
	} else if (skin > 2.5 && skin < 3.5) {
		// Fogo: reflexos âmbar ondulados, mantendo número e faixa legíveis.
		float flame = 0.5 + 0.5 * sin(surface_uv.x * 31.0 + surface_uv.y * 17.0);
		base = mix(base, base * vec3(1.30, 0.64, 0.30), 0.30);
		skin_light += vec3(1.00, 0.24, 0.025) * (0.22 + flame * 0.32) * pow(1.0 - height, 1.65);
	} else if (skin > 3.5 && skin < 4.5) {
		// Gelo: facetas frias simples, sem textura extra nem custo de memória.
		float facet = abs(fract((surface_uv.x + surface_uv.y * 1.7) * 7.0) - 0.5) * 2.0;
		base = mix(base, base * vec3(0.62, 1.08, 1.34), 0.42);
		skin_light += vec3(0.48, 0.88, 1.00) * (0.12 + facet * 0.18) * pow(1.0 - height, 1.9);
	} else if (skin > 4.5) {
		// Cósmico: tonalidade violeta e pontos estelares determinísticos.
		vec2 star_cell = floor(surface_uv * vec2(31.0, 17.0));
		float star_seed = fract(sin(dot(star_cell, vec2(12.9898, 78.233))) * 43758.5453);
		float star = step(0.94, star_seed);
		base = mix(base, base * vec3(0.74, 0.43, 1.26), 0.43);
		skin_light += vec3(0.72, 0.36, 1.00) * pow(1.0 - height, 1.8) * 0.48;
		skin_light += vec3(0.72, 0.90, 1.00) * star * 0.55;
	}

	// Luz calculada no espaço da tela: permanece presa à mesa enquanto número
	// e faixa giram com o quaternion, reproduzindo a leitura de uma esfera real.
	vec3 lighting_normal = normalize(vec3(disc.x, -disc.y, height));
	vec3 key_direction = normalize(vec3(-0.48, 0.62, 0.62));
	vec3 fill_direction = normalize(vec3(0.66, -0.45, 0.60));
	float diffuse = 0.50 + max(0.0, dot(lighting_normal, key_direction)) * 0.46;
	diffuse += max(0.0, dot(lighting_normal, fill_direction)) * 0.07;
	float rim = pow(1.0 - lighting_normal.z, 2.15) * 0.18;
	vec3 shaded = base * (diffuse - rim);
	float highlight = pow(max(0.0, dot(lighting_normal, normalize(vec3(-0.43, 0.56, 0.71)))), 25.0);
	float tight_highlight = pow(max(0.0, dot(lighting_normal, normalize(vec3(-0.52, 0.52, 0.68)))), 105.0);
	float metallic_highlight = mix(1.0, 1.42, cosmetic_metallic);
	shaded = mix(shaded, vec3(1.0, 0.973, 0.91), clamp((highlight * 0.42 + tight_highlight * 0.68) * metallic_highlight, 0.0, 1.0));
	float cool_rim = pow(max(0.0, dot(lighting_normal, normalize(vec3(0.78, -0.34, 0.52)))), 15.0) * 0.13;
	shaded = mix(shaded, vec3(0.79, 0.94, 1.0), cool_rim);
	shaded += cosmetic_tint.rgb * cosmetic_emission * pow(1.0 - lighting_normal.z, 2.4);

	COLOR = vec4(shaded + skin_light, silhouette);
}
