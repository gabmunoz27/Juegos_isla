shader_type spatial;
render_mode specular_schlick_ggx, depth_draw_opaque;

// Agua del pueblo: azul petróleo en mar abierto y turquesa en los bajos.
// La máscara (vista desde arriba, anclada al mundo) guarda:
//   R = aguas bajas (blanco) / profundas (negro)
//   G = zona de contacto para la espuma: 1 junto a roca o muro, 0 a ~1,1 m
//   B = siluetas de rocas sumergidas pintadas (solo en aguas algo hondas)
uniform vec4 deep_color : source_color = vec4(0.058, 0.3, 0.38, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.149, 0.592, 0.596, 1.0);
uniform vec4 foam_color : source_color = vec4(0.97, 0.92, 0.82, 1.0);
uniform vec4 glint_color : source_color = vec4(1.0, 0.93, 0.8, 1.0);
uniform sampler2D coast_mask : filter_linear, repeat_disable;
uniform vec2 mask_origin = vec2(-55.0, -60.0);
uniform vec2 mask_size = vec2(120.0, 120.0);
uniform float rock_darkening = 0.3;
// Cuánto se acerca el agua baja al turquesa (1 = turquesa pleno).
uniform float shallow_strength = 0.74;
// Luz propia: evita que las sombras sobre el agua se vean negras.
uniform float self_light = 0.18;

group_uniforms ondas;
// Desplazamiento vertical mínimo para que cascos y boya sigan tocando el agua.
uniform float wave_height = 0.02;
// Dos trenes de ondas en metros y metros por segundo.
uniform float wave1_length = 2.6;
uniform float wave1_speed = 0.28;
uniform vec2 wave1_dir = vec2(0.3, -1.0);
uniform float wave2_length = 1.5;
uniform float wave2_speed = 0.18;
uniform vec2 wave2_dir = vec2(-0.5, -1.0);
// Luz y sombra según la pendiente de las ondas.
uniform float ripple_contrast = 0.09;
// Trazos de luz sobre las crestas y destellos puntuales.
uniform float glint_strength = 0.32;
uniform float sparkle_strength = 0.7;

group_uniforms espuma;
uniform float foam_speed = 0.55;
uniform float foam_reach = 0.22;   // cuánto avanza y retrocede (en unidades de G)
uniform float foam_width = 0.07;

group_uniforms transparencia;
// Opacidad en los bajos (R = 1) y en mar abierto (R = 0). La espuma es opaca.
uniform float shallow_alpha = 0.8;
uniform float deep_alpha = 0.99;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(world_pos.x * 0.45 + TIME * 0.6) * wave_height
		+ cos(world_pos.z * 0.55 + TIME * 0.5) * wave_height;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 uv = (p - mask_origin) / mask_size;
	vec4 mask = texture(coast_mask, uv);
	float shallow = smoothstep(0.05, 0.95, mask.r);

	// --- Dos trenes de ondas en coordenadas del mundo ---
	// Un ruido lento curva los frentes para que no se lean como rayas rectas.
	float warp = (noise(p * 0.11 + TIME * 0.015) - 0.5) * 3.5;
	vec2 d1 = normalize(wave1_dir);
	vec2 d2 = normalize(wave2_dir);
	float k1 = 6.2832 / wave1_length;
	float k2 = 6.2832 / wave2_length;
	float ph1 = dot(p, d1) * k1 - TIME * wave1_speed * k1 + warp;
	float ph2 = dot(p, d2) * k2 - TIME * wave2_speed * k2 + warp * 0.6;
	vec2 slope = d1 * cos(ph1) * 0.6 + d2 * cos(ph2) * 0.4;
	// Pendiente iluminada desde el sol de tarde (entra por la izquierda).
	float shade = dot(slope, normalize(vec2(-0.9, 0.35)));
	vec3 n_world = normalize(vec3(-slope.x * 0.12, 1.0, -slope.y * 0.12));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);

	// --- Color base ---
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, shallow * shallow_strength);
	col *= 1.0 + shade * ripple_contrast;
	col = mix(col, col * (1.0 - rock_darkening), mask.b);

	// --- Trazos de luz: crestas cortas y alargadas que aparecen y se apagan ---
	float crest1 = pow(0.5 + 0.5 * sin(ph1), 8.0);
	float crest2 = pow(0.5 + 0.5 * sin(ph2), 5.0);
	vec2 along = vec2(-d1.y, d1.x);
	float blob = noise(vec2(dot(p, along) * 0.42 + TIME * 0.07, dot(p, d1) * 0.9 - TIME * 0.21));
	float blob2 = noise(vec2(dot(p, along) * 0.3 - TIME * 0.05, dot(p, d1) * 0.6 + 31.0 + TIME * 0.13));
	float streak = smoothstep(0.55, 0.85, crest1 * 0.75 + crest2 * 0.35) * smoothstep(0.78, 1.0, blob * blob2 * 1.7);
	// Destellos más claros solo en zonas pequeñas.
	float sparkle = smoothstep(0.8, 0.95, crest1 * crest2 * 1.6) * smoothstep(0.72, 0.85, blob);
	// Menos brillo en los bajos, para que se lea el fondo.
	float glint_mask = 1.0 - shallow * 0.55;

	// --- Espuma: el borde sube y baja por el degradado G ---
	float g = mask.g;
	float phase = noise(p * 0.3) * 6.2832;
	float edge_level = 0.66 + foam_reach * sin(TIME * foam_speed + phase);
	float edge = 1.0 - smoothstep(0.0, foam_width, abs(g - edge_level));
	float wash = smoothstep(edge_level, edge_level + 0.12, g) * 0.4;
	float breakup = smoothstep(0.35, 0.6, noise(p * 1.7 + vec2(TIME * 0.14, -TIME * 0.09)));
	float foam = max(edge * breakup, wash * (0.4 + 0.6 * breakup)) * step(0.02, g);
	col = mix(col, foam_color.rgb, foam);

	float light = (streak * glint_strength + sparkle * sparkle_strength) * glint_mask * (1.0 - foam);
	ALBEDO = col;
	EMISSION = col * self_light + glint_color.rgb * light;
	ROUGHNESS = 0.55;
	SPECULAR = 0.2;
	ALPHA = mix(mix(deep_alpha, shallow_alpha, shallow), 1.0, foam);
}
