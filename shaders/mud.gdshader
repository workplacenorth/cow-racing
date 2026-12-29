shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// A ragged puddle of dark, wet mud. The sheet is 1.25 times the size of the patch.
uniform vec2 size = vec2(4.75, 7.25);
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
	float reach = length((UV - 0.5) * 2.5);
	float edge = 1.18 - reach - noise(world.xz * 1.3) * 0.32;
	if (edge < 0.0) discard;
	float lumps = noise(world.xz * 2.1 + 7.0);
	vec3 mud = mix(vec3(0.110, 0.055, 0.025), vec3(0.150, 0.078, 0.036), step(0.5, lumps));
	// Wet spots catch the sky, so the mud can be told from the dry road at a glance.
	mud = mix(mud, vec3(0.36, 0.40, 0.44), step(0.74, noise(world.xz * vec2(1.1, 2.6) + 31.0)) * step(0.18, edge));
	ALBEDO = mix(vec3(0.21, 0.115, 0.055), mud, step(0.09, edge));
	ROUGHNESS = 1.0;
}
