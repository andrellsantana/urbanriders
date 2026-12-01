// Semi-realista: iluminação física padrão da Godot (PBR), tecido fosco.
shader_type spatial;
uniform vec4 albedo : source_color = vec4(1.0);
uniform bool use_vertex_color = false;
void fragment() {
	vec3 vc = use_vertex_color ? pow(COLOR.rgb, vec3(2.2)) : vec3(1.0);
	ALBEDO = albedo.rgb * vc;
	ROUGHNESS = 0.8;
	SPECULAR = 0.35;
}
