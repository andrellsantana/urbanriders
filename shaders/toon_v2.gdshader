// Cel Shading v2 (protótipo visual): 3 faixas de luz + retícula de pontos nos meios-tons
// + hachuras nas sombras (inclusive as projetadas), em espaço de tela, como ilustração de quadrinho.
shader_type spatial;
render_mode specular_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform bool use_vertex_color = false;
uniform float rim_strength = 0.35;
uniform vec3 sun_dir = vec3(0.36, 0.53, 0.77); // mantido por compatibilidade
uniform float dot_size = 6.0;       // px entre pontos da retícula
uniform float hatch_spacing = 5.0;  // px entre linhas de hachura
uniform float fill = 0.30;          // luz de preenchimento entre as linhas/pontos

void fragment() {
	vec3 vc = use_vertex_color ? pow(COLOR.rgb, vec3(2.2)) : vec3(1.0);
	ALBEDO = albedo.rgb * vc;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	vec2 px = FRAGCOORD.xy;
	float lit = smoothstep(0.40, 0.46, ndl);              // faixa iluminada
	float mid = step(0.04, ndl) * (1.0 - lit);            // meio-tom
	float shadow = 1.0 - step(0.04, ndl);                 // sombra (própria ou projetada)
	// Retícula: pontos escuros no meio-tom.
	vec2 cell = fract(px / dot_size) - 0.5;
	float dots = step(length(cell), 0.32);
	// Hachura diagonal na sombra.
	float line = step(fract((px.x - px.y) / hatch_spacing), 0.28);
	float light_amount = lit * 1.08
		+ mid * (0.5 + fill * (1.0 - dots))
		+ shadow * fill * 0.8 * (1.0 - line);
	float rim = smoothstep(0.58, 0.64, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0)) * step(0.04, ndl);
	DIFFUSE_LIGHT += LIGHT_COLOR * (light_amount + rim * rim_strength);
}
