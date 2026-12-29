shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// One chevron in worn white paint, pointing along the road.
varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	// UV.y runs with the road, so the tip is the part furthest on.
	float along = UV.y + across * 0.5;
	if (along < 0.62 || along > 1.0) discard;
	if (hash(floor(world.xz * 9.0)) > 0.93) discard;
	ALBEDO = vec3(0.93, 0.89, 0.76);
	ROUGHNESS = 1.0;
}
