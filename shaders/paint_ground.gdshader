// Protótipo v3 "pintado": chão de Red City inteiro em código.
// Asfalto (brita, remendos, rachaduras, manchas molhadas que refletem o céu), calçada (placas e juntas),
// gramado (terra e tufos; a grama de verdade são as folhas instanciadas por cima).
shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://shaders/noise.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform bool use_vertex_color = true;

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = albedo.rgb * (use_vertex_color ? pow(COLOR.rgb, vec3(2.2)) : vec3(1.0));
	vec2 p = v_world.xz;
	float sd = street_dist(p);
	float lum = dot(base, vec3(0.33));
	float rough = 0.9;
	float spec = 0.3;
	bool painted_line = base.r > base.b * 1.6 && lum > 0.25; // faixas amarelas/brancas: só desgaste
	if (sd < 5.5 && !painted_line) {
		// Asfalto.
		float grain = h21(floor(p * 28.0));
		base *= 0.82 + 0.3 * grain;
		float patch = smoothstep(0.62, 0.66, fbm(p * 0.09 + 3.0));
		base = mix(base, base * 0.7, patch);                      // remendos mais escuros
		float crack = 1.0 - smoothstep(0.0, 0.02, voronoi_edge(p * 0.7 + fbm(p * 0.8) * 0.6));
		crack *= smoothstep(0.62, 0.8, fbm(p * 0.13 + 4.0));      // rachaduras raras, em trechos
		base = mix(base, base * 0.45, crack);
		float wear = smoothstep(1.2, 0.0, abs(abs(sd) - 2.6)) * 0.12; // trilha clara dos pneus
		base *= 1.0 + wear;
		float wet = smoothstep(0.58, 0.72, fbm(p * 0.07 + 11.0));
		base *= mix(1.0, 0.55, wet);
		rough = mix(0.85, 0.08, wet);
		spec = mix(0.3, 0.7, wet);
	} else if (sd < 7.6 && !painted_line) {
		// Calçada: placas de 1,5 m, juntas e manchas.
		vec2 q = p / 1.5;
		vec2 f = fract(q);
		float joint = 1.0 - smoothstep(0.0, 0.035, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		base *= 0.9 + 0.18 * h21(floor(q));
		base *= 0.85 + 0.2 * fbm(p * 1.3);
		base = mix(base, base * 0.5, joint);
	} else if (painted_line) {
		base *= 0.75 + 0.35 * fbm(p * 3.0);
	} else if (base.g > base.b) {
		// Gramado (por baixo da grama): terra, folhas secas, tufos.
		float soil = smoothstep(0.55, 0.8, fbm(p * 0.35));
		base = mix(base, vec3(0.16, 0.09, 0.05), soil * 0.6);
		base *= 0.8 + 0.35 * fbm(p * 2.5);
		float leaves = step(0.93, h21(floor(p * 6.0)));
		base = mix(base, vec3(0.55, 0.18, 0.04), leaves * 0.7);
	} else {
		base *= 0.88 + 0.2 * fbm(p * 1.1);
	}
	ALBEDO = base;
	ROUGHNESS = rough;
	SPECULAR = spec;
}

void light() {
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float lit = smoothstep(0.0, 0.9, ndl) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * lit;
	float s = pow(clamp(dot(reflect(-LIGHT, NORMAL), VIEW), 0.0, 1.0), 40.0) * (1.0 - ROUGHNESS) * ATTENUATION;
	SPECULAR_LIGHT += LIGHT_COLOR * s * 1.5;
}
