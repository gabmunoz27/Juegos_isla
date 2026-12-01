shader_type spatial;
render_mode specular_schlick_ggx;

// Agua azul petróleo: olas suaves, manchas de color y destellos.
uniform vec4 deep_color : source_color = vec4(0.035, 0.25, 0.34, 1.0);
uniform vec4 light_color : source_color = vec4(0.06, 0.34, 0.42, 1.0);
uniform float wave_height = 0.03;
uniform float sparkle_amount = 0.9997;
// Luz propia del agua: evita que las sombras sobre el agua se vean negras.
uniform float self_light = 0.18;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(world_pos.x * 0.45 + TIME * 0.9) * wave_height
		+ cos(world_pos.z * 0.55 + TIME * 0.7) * wave_height;
}

void fragment() {
	float n = sin(world_pos.x * 0.35 + TIME * 0.35) * cos(world_pos.z * 0.3 - TIME * 0.25);
	n += 0.5 * sin((world_pos.x + world_pos.z) * 0.8 - TIME * 0.6);
	vec3 col = mix(deep_color.rgb, light_color.rgb, clamp(n * 0.35 + 0.5, 0.0, 1.0));
	float sparkle = step(sparkle_amount, hash(floor(world_pos.xz * 6.0) + floor(TIME * 1.5)));
	ALBEDO = col;
	EMISSION = col * self_light + vec3(sparkle) * 0.3;
	ROUGHNESS = 0.55;
	SPECULAR = 0.2;
}
