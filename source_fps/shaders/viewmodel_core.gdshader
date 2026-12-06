shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 core_color : source_color = vec4(0.1, 0.82, 1.0, 1.0);
uniform vec4 hot_color : source_color = vec4(0.85, 0.98, 1.0, 1.0);
uniform float pulse_speed = 7.0;
uniform float pulse_strength = 0.32;

void fragment() {
	float pulse = 0.5 + 0.5 * sin(TIME * pulse_speed);
	float bands = 0.5 + 0.5 * sin(UV.y * 38.0 - TIME * 11.0);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 color = mix(core_color.rgb, hot_color.rgb, bands * 0.45 + edge * 0.35);
	ALBEDO = color;
	EMISSION = color * (2.6 + pulse * pulse_strength);
	ALPHA = 1.0;
}
