shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.20, 0.27, 0.36, 1.0);
uniform vec4 accent_color : source_color = vec4(0.12, 0.85, 0.96, 1.0);
uniform float pulse_speed = 0.42;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float rail = 1.0 - smoothstep(0.045, 0.09, abs(UV.x - 0.5));
	float grooves = 1.0 - smoothstep(0.01, 0.045, abs(fract(UV.y * 12.0) - 0.5));
	float sweep = pow(max(0.0, 1.0 - abs(fract(UV.y - TIME * pulse_speed) - 0.5) * 2.0), 10.0);
	float stripe = max(grooves * 0.12, rail * (0.38 + sweep * 0.62));
	float height = grooves * 0.035 + noise2(UV * vec2(20.0, 90.0)) * 0.018;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * 0.8);
	ALBEDO = mix(base_color.rgb, accent_color.rgb, stripe * 0.72);
	ROUGHNESS = clamp(0.24 + noise2(UV * 46.0) * 0.23, 0.2, 0.58);
	METALLIC = 0.62;
	AO = 1.0 - grooves * 0.18;
	AO_LIGHT_AFFECT = 0.38;
	EMISSION = accent_color.rgb * stripe * 0.72;
}
