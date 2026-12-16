// Protótipo v3: folha de grama instanciada. O bloco de folhas acompanha a câmera em passos de um "ladrilho",
// e tudo que varia (altura, tom, fase do vento) é calculado da posição NO MUNDO, então nada "pula".
shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://shaders/noise.gdshaderinc"

uniform vec3 root_color : source_color = vec3(0.05, 0.09, 0.04);
uniform vec3 tip_color : source_color = vec3(0.26, 0.42, 0.12);
uniform vec3 dry_color : source_color = vec3(0.48, 0.36, 0.12);
uniform float radius = 30.0;   // raio do campo de grama em volta da câmera
uniform vec3 field_center;     // centro atual (atualizado pelo jogo)

varying float v_t;
varying vec3 v_col;
varying vec3 v_world;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 w = root.xz;
	float r = h21(floor(w * 7.0) + fract(w * 3.1));
	// Sem grama em rua e calçada; rala até sumir na borda do campo (sem linha onde acaba).
	float sd = street_dist(w);
	float on_lawn = smoothstep(7.6, 8.3, sd);
	float edge = 1.0 - smoothstep(radius * 0.65, radius, length(w - field_center.xz));
	float keep = step(r * 0.9, edge) * on_lawn;
	float h = mix(0.22, 0.55, h21(w * 1.7)) * keep;
	v_t = clamp(VERTEX.y, 0.0, 1.0);
	// Vento: rajadas que atravessam o campo + tremor próprio de cada folha.
	float gust = fbm(w * 0.08 + vec2(TIME * 0.35, TIME * 0.12));
	float sway = (sin(TIME * 2.3 + r * 6.28) * 0.08 + (gust - 0.4) * 0.5) * v_t * v_t;
	vec3 v = VERTEX;
	v.y *= h;
	v.x *= keep;
	v.x += sway * 0.6;
	v.z += sway;
	VERTEX = v;
	float dry = smoothstep(0.55, 0.8, fbm(w * 0.15 + 5.0)) * 0.7;
	vec3 tip = mix(tip_color, dry_color, dry) * (0.8 + 0.4 * h21(w * 3.3));
	v_col = mix(root_color, tip, v_t);
	v_world = root;
}

void fragment() {
	ALBEDO = pow(v_col, vec3(1.0));
	ROUGHNESS = 0.8;
	// A folha é fina: tanto faz o lado, a luz atravessa um pouco.
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = clamp(abs(ndl) * 0.6 + 0.4, 0.0, 1.0) * ATTENUATION;
	// Ponta das folhas acende contra a luz (translúcida).
	float through = pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 4.0) * v_t * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * (lit * (0.4 + 0.6 * v_t) + through * 0.8);
}
