shader_type spatial;
render_mode cull_disabled;

// Suelo mate con variaciones de tono amplias y suaves (en coordenadas del mundo).
uniform vec4 base_color : source_color = vec4(0.9, 0.7, 0.6, 1.0);
uniform vec4 variant_color : source_color = vec4(0.84, 0.62, 0.55, 1.0);
uniform float scale = 0.12;
uniform float strength = 0.7;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz * scale;
	float n = noise(p) * 0.65 + noise(p * 2.3 + 7.0) * 0.35;
	ALBEDO = mix(base_color.rgb, variant_color.rgb, smoothstep(0.3, 0.8, n) * strength);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
