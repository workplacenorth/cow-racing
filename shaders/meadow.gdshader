shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec3 light_grass : source_color = vec3(0.50, 0.74, 0.31);
uniform vec3 dark_grass : source_color = vec3(0.40, 0.65, 0.25);
varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float patches = noise(world.xz * 0.16) * 0.7 + noise(world.xz * 0.6) * 0.3;
	ALBEDO = mix(dark_grass, light_grass, floor(patches * 4.0 + 0.5) / 4.0);
	ROUGHNESS = 1.0;
}
