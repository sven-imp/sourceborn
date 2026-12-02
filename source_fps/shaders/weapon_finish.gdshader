shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.095, 0.15, 0.2, 1.0);
uniform vec4 edge_color : source_color = vec4(0.32, 0.4, 0.43, 1.0);
uniform float metallic = 0.72;
uniform float roughness = 0.34;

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
	vec2 tiled = UV * vec2(14.0, 20.0);
	float brushed = sin(tiled.y * 150.0 + noise2(tiled * 2.0) * 5.0) * 0.5 + 0.5;
	float scratches = smoothstep(0.975, 0.999, hash21(floor(tiled * vec2(65.0, 180.0))));
	float seams = 1.0 - smoothstep(0.01, 0.035, min(min(fract(tiled.x), 1.0 - fract(tiled.x)), min(fract(tiled.y), 1.0 - fract(tiled.y))));
	float wear = smoothstep(0.74, 0.94, noise2(tiled * 5.0));
	vec3 metal = mix(base_color.rgb, edge_color.rgb, clamp(wear * 0.35 + scratches * 0.75 + seams * 0.2, 0.0, 0.8));
	metal *= 0.85 + brushed * 0.18;
	float height = brushed * 0.014 - scratches * 0.012 - seams * 0.01;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * 0.5);
	ALBEDO = metal;
	ROUGHNESS = clamp(roughness + wear * 0.22 + scratches * 0.08, 0.22, 0.84);
	METALLIC = metallic;
	AO = clamp(1.0 - seams * 0.3 - wear * 0.1, 0.56, 1.0);
	AO_LIGHT_AFFECT = 0.42;
}
