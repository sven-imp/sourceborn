shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.27, 0.31, 0.37, 1.0);
uniform vec4 stain_color : source_color = vec4(0.11, 0.13, 0.17, 1.0);
uniform float tile_scale = 7.0;
uniform float roughness = 0.91;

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

void fragment() {
	vec2 tiled = UV * tile_scale;
	float broad = noise2(tiled * 1.8);
	float medium = noise2(tiled * 13.0);
	float grit = hash21(floor(tiled * 140.0));
	vec2 local = fract(tiled);
	float joint = min(min(local.x, 1.0 - local.x), min(local.y, 1.0 - local.y));
	float seam = 1.0 - smoothstep(0.012, 0.035, joint);
	float pitting = smoothstep(0.78, 0.98, grit) * (0.12 + medium * 0.2);
	float worn_patch = smoothstep(0.24, 0.78, broad);
	vec3 concrete = mix(stain_color.rgb, base_color.rgb, 0.58 + worn_patch * 0.34);
	concrete *= 0.82 + medium * 0.22 + grit * 0.08;
	concrete = mix(concrete, stain_color.rgb * 0.62, seam * 0.62);
	concrete *= 1.0 - pitting;
	float height = broad * 0.035 + medium * 0.018 - pitting * 0.028 - seam * 0.018;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * 0.95);
	ALBEDO = concrete;
	ROUGHNESS = clamp(roughness + (medium - 0.5) * 0.18 + pitting * 0.12, 0.62, 1.0);
	METALLIC = 0.025 + grit * 0.035;
	AO = clamp(1.0 - seam * 0.42 - pitting * 0.48, 0.42, 1.0);
	AO_LIGHT_AFFECT = 0.65;
}
