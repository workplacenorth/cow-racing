shader_type spatial;

uniform vec3 origin;
uniform vec3 extent;
varying vec3 local;

void vertex() {
	local = (VERTEX - origin) / extent;
}

void fragment() {
	vec2 cell = floor(vec2(local.x * 16.0, local.z * 16.0));
	if (abs(local.z - 0.5) > 0.125) {
		discard;
	}
	float check = mod(cell.x + cell.y, 2.0);
	ALBEDO = mix(vec3(0.03), vec3(0.9), check);
	ROUGHNESS = 0.95;
}
