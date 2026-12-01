// Cartoon 3D de animação: sombreado suave em degradê, luz de recorte (rim) e cores vivas, sem contorno.
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec4 albedo : source_color = vec4(1.0);
uniform bool use_vertex_color = false;
void fragment() {
	vec3 vc = use_vertex_color ? pow(COLOR.rgb, vec3(2.2)) : vec3(1.0);
	ALBEDO = albedo.rgb * vc;
	ROUGHNESS = 0.55;
	SPECULAR = 0.3;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float soft = smoothstep(-0.2, 0.6, ndl) * ATTENUATION;
	vec3 shade = mix(vec3(0.55, 0.45, 0.75) * 0.45, vec3(1.05), soft);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * (0.35 + 0.65 * smoothstep(-0.2, 0.3, ndl));
	// Brilho de borda frio (ciano): separa os personagens do céu e do asfalto vermelhos.
	DIFFUSE_LIGHT += LIGHT_COLOR * shade + vec3(0.55, 0.85, 1.0) * rim * 0.75;
}
