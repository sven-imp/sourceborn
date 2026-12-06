shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

uniform vec4 beam_color : source_color = vec4(0.25, 0.86, 1.0, 1.0);
uniform vec4 hot_color : source_color = vec4(0.82, 0.98, 1.0, 1.0);
uniform float speed = 2.8;

void fragment() {
	float sweep = sin((UV.y - TIME * speed) * 50.0) * 0.5 + 0.5;
	vec3 color = mix(beam_color.rgb, hot_color.rgb, sweep * 0.75);
	ALBEDO = color;
	EMISSION = color * (3.0 + sweep * 2.0);
	ALPHA = 0.72 + sweep * 0.28;
}
