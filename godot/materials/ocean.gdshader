shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.004, 0.075, 0.16, 1.0);
uniform vec4 mid_color : source_color = vec4(0.008, 0.24, 0.39, 1.0);
uniform vec4 crest_color : source_color = vec4(0.025, 0.48, 0.62, 1.0);
uniform float wave_height = 0.24;
uniform float wave_speed = 1.4;
uniform float wave_scale = 0.12;

varying float wave_value;
varying vec3 world_position;

void vertex() {
	float t = TIME * wave_speed;
	vec2 p = VERTEX.xz;
	float a = sin(p.x * 0.18 + t) * cos(p.y * 0.12 - t * 0.8);
	float b = sin((p.x + p.y) * 0.11 - t * 1.3);
	float c = sin(p.x * 0.31 - t * 1.7 + cos(p.y * 0.08));
	VERTEX.y += (a * 0.52 + b * 0.30 + c * 0.18) * wave_height;
	wave_value = a * 0.45 + b * 0.35 + c * 0.20;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float crest = smoothstep(0.42, 0.88, wave_value);
	float trough = smoothstep(-0.8, -0.15, -wave_value);
	float ripple_a = sin(world_position.x * 1.7 + world_position.z * 0.34 + TIME * 2.0);
	float ripple_b = sin(world_position.x * -0.8 + world_position.z * 1.15 - TIME * 1.4);
	float fine_ripples = (ripple_a * 0.5 + ripple_b * 0.5) * 0.018;
	float foam_lines = smoothstep(0.82, 0.98, sin(world_position.x * 0.48 + world_position.z * 0.22 + TIME * 1.7 + wave_value * 2.0));
	float crest_foam = smoothstep(0.62, 0.94, wave_value) * smoothstep(0.15, 0.65, ripple_a * 0.5 + 0.5);
	vec3 water = mix(deep_color.rgb, mid_color.rgb, clamp(wave_value * 0.75 + 0.42, 0.0, 1.0));
	water = mix(water, crest_color.rgb, crest * 0.42);
	water += fine_ripples;
	water = mix(water, vec3(0.48, 0.82, 0.91), foam_lines * 0.12);
	water = mix(water, vec3(0.72, 0.91, 0.96), crest_foam * 0.10);
	float fresnel = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 3.0);
	water = mix(water, vec3(0.38, 0.72, 0.84), fresnel * 0.22);
	ALBEDO = water;
	METALLIC = 0.10;
	ROUGHNESS = 0.16 - crest * 0.035;
	SPECULAR = 0.78;
}
