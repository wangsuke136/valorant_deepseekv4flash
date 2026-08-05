shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

uniform vec4 base_color : source_color = vec4(0.35, 0.45, 0.55, 0.85);
uniform float noise_scale = 5.0;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void fragment() {
	vec3 local_pos = VERTEX;
	float n = hash(floor(local_pos * noise_scale + vec3(TIME * 0.6, 0.0, TIME * 0.4)));
	float a = base_color.a * (0.45 + n * 0.55);
	ALBEDO = base_color.rgb;
	ALPHA = a;
}
