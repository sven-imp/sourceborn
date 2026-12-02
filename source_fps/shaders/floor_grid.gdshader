shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.105, 0.135, 0.18, 1.0);
uniform vec4 grid_color : source_color = vec4(0.13, 0.34, 0.39, 1.0);
uniform float grid_scale = 2.0;
uniform float grid_width = 0.018;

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

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = abs(fract(world_position.xz / grid_scale + 0.5) - 0.5);
	vec2 edge = fwidth(world_position.xz / grid_scale);
	vec2 line = 1.0 - smoothstep(vec2(grid_width), vec2(grid_width) + edge * 1.5, cell);
	float grid = max(line.x, line.y);
	float panel = step(0.5, fract(world_position.x / (grid_scale * 4.0))) * 0.025;
	ALBEDO = base_color.rgb + vec3(panel);
	ALBEDO = mix(ALBEDO, grid_color.rgb, grid * 0.68);
	float height = (noise2(world_position.xz * 1.7) - 0.5) * 0.025 + grid * 0.012;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * 0.72);
	ROUGHNESS = clamp(0.3 + noise2(world_position.xz * 7.0) * 0.32, 0.28, 0.72);
	METALLIC = 0.32 + grid * 0.16;
	AO = 1.0 - grid * 0.16;
	AO_LIGHT_AFFECT = 0.42;
	EMISSION = grid_color.rgb * grid * 0.11;
}
