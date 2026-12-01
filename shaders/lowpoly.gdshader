// Low poly estilizado: cada triângulo recebe UMA normal (facetado), cor chapada por face,
// sombras levemente frias e luz quente — sem contorno.
shader_type spatial;
render_mode specular_disabled, cull_back;

uniform vec4 albedo : source_color = vec4(1.0);
uniform bool use_vertex_color = false;
uniform vec3 shadow_tint = vec3(0.72, 0.68, 0.95); // sombras puxam para o lilás
uniform float facet_contrast = 1.0;

void fragment() {
	vec3 vc = use_vertex_color ? pow(COLOR.rgb, vec3(2.2)) : vec3(1.0);
	ALBEDO = albedo.rgb * vc;
	// Normal da face a partir das derivadas da posição: facetas nítidas em qualquer malha.
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.25) / 1.25, 0.0, 1.0);
	wrap = pow(wrap, facet_contrast);
	vec3 lit = mix(shadow_tint * 0.35, vec3(1.0), wrap * ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * lit;
}
