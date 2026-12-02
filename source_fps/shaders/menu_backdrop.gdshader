shader_type canvas_item;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float vignette = smoothstep(0.95, 0.12, distance(uv, vec2(0.5, 0.5)));
	float scan = sin(uv.y * 720.0) * 0.018;
	float grid = step(0.985, fract(uv.x * 34.0)) * 0.06 + step(0.99, fract(uv.y * 20.0)) * 0.05;
	float noise = hash21(floor(uv * vec2(400.0, 260.0))) * 0.035;
	float pulse = 0.5 + 0.5 * sin(TIME * 0.35 + uv.x * 4.0);
	vec3 base = mix(vec3(0.018, 0.035, 0.06), vec3(0.08, 0.15, 0.21), uv.y);
	float glow = exp(-distance(uv, vec2(0.78, 0.28)) * 3.0) * (0.15 + pulse * 0.1);
	base += vec3(0.02, 0.35, 0.42) * glow;
	base += grid * vec3(0.08, 0.2, 0.23) + noise + scan;
	COLOR = vec4(base * vignette, 1.0);
}
