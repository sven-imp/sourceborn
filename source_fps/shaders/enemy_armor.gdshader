shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.58, 0.19, 0.13, 1.0);
uniform vec4 wear_color : source_color = vec4(0.09, 0.105, 0.12, 1.0);
uniform float damage_flash = 0.0;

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
	vec2 tiled = UV * vec2(8.0, 12.0);
	float grain = noise2(tiled * 4.0);
	float fleck = hash21(floor(tiled * 96.0));
	float scratches = smoothstep(0.94, 0.995, hash21(floor(tiled * vec2(160.0, 42.0))));
	float panel_edge = 1.0 - smoothstep(0.012, 0.04, min(min(fract(tiled.x), 1.0 - fract(tiled.x)), min(fract(tiled.y), 1.0 - fract(tiled.y))));
	float rust = smoothstep(0.7, 0.96, noise2(tiled * 21.0));
	vec3 paint = base_color.rgb * (0.78 + grain * 0.3);
	paint = mix(paint, wear_color.rgb, clamp(rust * 0.36 + scratches * 0.52 + panel_edge * 0.12, 0.0, 0.82));
	paint += vec3(0.1, 0.07, 0.045) * smoothstep(0.93, 0.998, fleck) * 0.32;
	paint = mix(paint, vec3(0.92, 0.13, 0.08), damage_flash * 0.72);
	float height = grain * 0.025 + rust * 0.018 - scratches * 0.014 - panel_edge * 0.02;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * 0.72);
	ALBEDO = paint;
	ROUGHNESS = clamp(0.3 + rust * 0.5 + scratches * 0.12, 0.28, 0.9);
	METALLIC = clamp(0.54 - rust * 0.28, 0.22, 0.62);
	AO = clamp(1.0 - panel_edge * 0.26 - rust * 0.18, 0.55, 1.0);
	AO_LIGHT_AFFECT = 0.48;
}
