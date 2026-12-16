// Protótipo v3: cartão de folhas (copa das árvores). Cada cartão encara a câmera, mas é iluminado
// como parte de uma copa redonda (normal = do centro da copa para fora). O recorte das folhas é código.
// INSTANCE_CUSTOM: xyz = normal da copa, w = semente. COLOR (instância): cor; alfa = quão por dentro da copa.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://shaders/noise.gdshaderinc"

varying vec4 v_col;
varying float v_seed;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * scale.x, INV_VIEW_MATRIX[1] * scale.y,
			INV_VIEW_MATRIX[2] * scale.z, MODEL_MATRIX[3]);
	vec3 n = normalize(INSTANCE_CUSTOM.xyz + vec3(0.0, 0.25, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// Balanço leve com o vento.
	float s = INSTANCE_CUSTOM.w * 6.28;
	VERTEX.x += sin(TIME * 1.7 + s) * 0.04;
	VERTEX.y += cos(TIME * 1.3 + s) * 0.03;
	v_col = COLOR;
	v_seed = INSTANCE_CUSTOM.w;
}

float leaf(vec2 uv, vec2 c, float ang, float len) {
	vec2 d = uv - c;
	float ca = cos(ang), sa = sin(ang);
	d = vec2(ca * d.x - sa * d.y, sa * d.x + ca * d.y);
	d.x *= 2.2;
	return length(d) / len;
}

void fragment() {
	vec2 uv = UV - 0.5;
	float m = 9.0;
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		vec2 c = vec2(h21(vec2(v_seed * 31.0, fi)), h21(vec2(fi, v_seed * 17.0))) - 0.5;
		c *= 0.62;
		float a = h21(vec2(fi * 3.1, v_seed)) * 6.28;
		m = min(m, leaf(uv, c, a, 0.17 + 0.06 * h21(vec2(fi, fi + v_seed))));
	}
	if (m > 1.0) { discard; }
	vec3 col = v_col.rgb * (0.8 + 0.35 * h21(floor(UV * 6.0) + v_seed));
	col *= mix(1.0, 0.45, v_col.a);           // mais escuro por dentro da copa
	col *= mix(1.0, 0.8, smoothstep(0.6, 1.0, m)); // borda de cada folha
	ALBEDO = col;
	ROUGHNESS = 0.8;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.4) / 1.4, 0.0, 1.0);
	float through = pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 3.0) * 0.6; // luz atravessando as folhas
	DIFFUSE_LIGHT += LIGHT_COLOR * (wrap * ATTENUATION + through * ATTENUATION);
}
