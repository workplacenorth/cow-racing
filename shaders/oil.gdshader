shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// A slick of black oil with a rainbow sheen. The sheet is 1.25 times the size of the patch.
uniform vec2 size = vec2(3.75, 5.0);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 spot = (UV - 0.5) * 2.5;
	float turn = atan(spot.y, spot.x);
	float seed = 1.7;
	float edge = 1.0 + 0.09 * sin(turn * 3.0 + seed) + 0.06 * sin(turn * 5.0 - seed) - length(spot);
	if (edge < 0.0) discard;
	vec3 oil = vec3(0.012, 0.012, 0.018);
	// Rings of colour where the film gets thin, so that it cannot be taken for mud or a shadow.
	float film = edge * 7.0 + 0.5 * sin(world.x * 1.7) + 0.5 * sin(world.z * 1.3);
	vec3 sheen = 0.5 + 0.5 * cos(film * 2.2 + vec3(0.0, 2.1, 4.2));
	float band = smoothstep(0.08, 0.2, edge) * (1.0 - smoothstep(0.3, 0.75, edge));
	ALBEDO = mix(oil, sheen * vec3(0.42, 0.34, 0.6), band * 0.75);
	ROUGHNESS = 0.3;
}
