shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Shallow running water with a foamy, ragged bank on both sides, or all round for a pond.
uniform vec2 size = vec2(10.0, 10.0);
uniform bool round = false;
uniform vec3 pond = vec3(0.0); // where it is and how large: the banks end there
varying vec3 world;
varying vec2 place; // across and along the stream, in metres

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
	place = VERTEX.xz;
}

void fragment() {
	float reach = round ? length(place) : abs(place.x);
	float edge = size.x * 0.45 - reach - noise(world.xz * 0.45) * size.x * 0.09;
	if (edge < 0.0) discard;
	float flow = round ? 0.25 : 1.6;
	float ripples = noise(vec2(place.x * 1.7, place.y * 0.6 - TIME * flow) + 13.0);
	vec3 water = mix(vec3(0.05, 0.27, 0.42), vec3(0.09, 0.40, 0.56), smoothstep(0.0, 1.6, 1.6 - edge));
	water = mix(water, vec3(0.45, 0.72, 0.80), step(0.78, ripples));
	bool in_pond = !round && distance(world.xz, pond.xy) < pond.z;
	float foam = in_pond ? 0.0 : step(edge, 0.22 + 0.16 * noise(vec2(place.y * 2.0 - TIME * flow, place.x)));
	ALBEDO = mix(water, vec3(0.80, 0.90, 0.92), foam);
	ROUGHNESS = 1.0;
}
