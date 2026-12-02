shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.53, 0.29, 0.16, 1.0);
uniform float damage = 0.0;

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
	vec2 board_uv = UV * vec2(3.0, 1.0);
	float grain = sin(board_uv.y * 210.0 + noise2(board_uv * vec2(12.0, 2.0)) * 6.0) * 0.5 + 0.5;
	float knots = smoothstep(0.82, 0.96, noise2(board_uv * vec2(8.0, 3.0)));
	float board_seam = 1.0 - smoothstep(0.012, 0.035, abs(fract(UV.y * 4.0) - 0.5));
	float scratches = smoothstep(0.94, 0.995, hash21(floor(UV * vec2(85.0, 160.0))));
	vec3 wood = base_color.rgb * (0.76 + grain * 0.3);
	wood *= 1.0 - knots * 0.22 - scratches * 0.22;
	wood = mix(wood, vec3(0.09, 0.065, 0.05), board_seam * 0.5);
	wood = mix(wood, wood * 0.38, clamp(damage, 0.0, 1.0));
	float height = grain * 0.035 - knots * 0.025 - scratches * 0.02 - board_seam * 0.018;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * 0.78);
	ALBEDO = wood;
	ROUGHNESS = clamp(0.68 + scratches * 0.16 + knots * 0.1, 0.62, 0.96);
	METALLIC = 0.0;
	AO = clamp(1.0 - board_seam * 0.5 - knots * 0.12, 0.4, 1.0);
	AO_LIGHT_AFFECT = 0.6;
}
