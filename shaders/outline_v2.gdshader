// Contorno v2: traço de nanquim que engrossa com a distância (legível ao longe), cor vinho-escura.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec4 color : source_color = vec4(0.09, 0.01, 0.03, 1.0);
uniform float width = 0.02;
uniform int mode = 0;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dist = distance(world, CAMERA_POSITION_WORLD);
	float w = width * clamp(dist / 10.0, 1.0, 3.5);
	if (mode == 1) {
		VERTEX += sign(VERTEX) * w;
	} else if (mode == 2) {
		VERTEX += CUSTOM0.xyz * w;
	} else {
		VERTEX += NORMAL * w;
	}
}

void fragment() {
	ALBEDO = color.rgb;
}
