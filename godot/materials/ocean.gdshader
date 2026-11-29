shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.005, 0.12, 0.25, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.02, 0.42, 0.62, 1.0);
uniform float wave_height = 0.22;
uniform float wave_speed = 1.4;
uniform float wave_scale = 0.12;

varying float wave_value;

void vertex() {
	float t = TIME * wave_speed;
	vec2 p = VERTEX.xz;
	float a = sin(p.x * 0.18 + t) * cos(p.y * 0.12 - t * 0.8);
	float b = sin((p.x + p.y) * 0.11 - t * 1.3);
	VERTEX.y += (a * 0.65 + b * 0.35) * wave_height;
	wave_value = a * 0.5 + b * 0.5;
}

void fragment() {
	float foam = smoothstep(0.62, 0.92, abs(wave_value));
	vec3 water = mix(deep_color.rgb, shallow_color.rgb, clamp(wave_value * 0.5 + 0.5, 0.0, 1.0));
	water = mix(water, vec3(0.55, 0.9, 1.0), foam * 0.22);
	ALBEDO = water;
	METALLIC = 0.28;
	ROUGHNESS = 0.19;
	SPECULAR = 0.85;
}
