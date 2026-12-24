shader_type spatial;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 road;
void vertex() {
	road = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}
void fragment() {
	float grain = texture(grit, road * vec2(.63, .54)).r;
	float aggregate = texture(grit, road * vec2(.061, .032)).r;
	float rut = smoothstep(.15, .42, abs(abs(road.x) - 2.) - .48);
	float wet = smoothstep(.43, .64, aggregate + (1.-rut)*.057);
	ALBEDO = vec3(.085, .082, .095) * (.47 + grain * .95 + aggregate * .29) * (1.-wet*.43);
	ROUGHNESS = clamp(.68 + grain*.22 - wet*.56, .22, .95);
	NORMAL_MAP = vec3(grain, texture(grit, road.yx*.67).r, 1.);
	NORMAL_MAP_DEPTH = .32 - wet*.19;
}
