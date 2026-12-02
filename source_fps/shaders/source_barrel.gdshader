shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.46, 0.16, 0.09, 1.0);
uniform vec4 rust_color : source_color = vec4(0.12, 0.055, 0.035, 1.0);
uniform vec4 hazard_color : source_color = vec4(0.86, 0.57, 0.16, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float rust_noise = noise2(uv * vec2(36.0, 24.0));
	float fine_scratches = hash21(floor(uv * vec2(170.0, 95.0)));
	float rust = smoothstep(0.38, 0.78, rust_noise) * 0.6 + step(0.985, fine_scratches) * 0.24;
	float upper_band = 1.0 - smoothstep(0.035, 0.065, abs(uv.y - 0.22));
	float lower_band = 1.0 - smoothstep(0.035, 0.065, abs(uv.y - 0.78));
	float hazard = max(upper_band, lower_band);
	float ribs = 1.0 - smoothstep(0.012, 0.035, abs(fract(uv.y * 9.0) - 0.5));
	float scuff = smoothstep(0.90, 0.99, hash21(floor(uv * vec2(52.0, 130.0))));
	vec3 painted = mix(base_color.rgb, rust_color.rgb, clamp(rust + scuff * 0.28, 0.0, 0.86));
	painted = mix(painted, hazard_color.rgb * (0.62 + rust_noise * 0.35), hazard * 0.86);
	painted = mix(painted, rust_color.rgb * 0.48, ribs * 0.34);
	float height = rust_noise * 0.025 + ribs * 0.04 - scuff * 0.018;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * 0.82);
	ALBEDO = painted;
	ROUGHNESS = clamp(0.48 + rust_noise * 0.38 + scuff * 0.12, 0.42, 0.94);
	METALLIC = clamp(0.36 + (1.0 - rust) * 0.22, 0.28, 0.62);
	AO = clamp(1.0 - ribs * 0.28 - rust * 0.18, 0.48, 1.0);
	AO_LIGHT_AFFECT = 0.58;
	EMISSION = hazard_color.rgb * hazard * 0.035;
}
