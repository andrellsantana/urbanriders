// Protótipo v3 "pintado": luz envolvente, sombra tingida pelo céu, calor refletido do chão,
// borda iluminada e detalhe procedural por material (código, sem texturas).
// Material por objeto: `fabric` (personagens) ou alfa da cor por vértice (cenário agrupado):
//   0.90 tábuas  0.80 telhas  0.70 tijolo  0.60 casca  0.50 metal/pintura  outros: liso.
shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://shaders/noise.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform bool use_vertex_color = false;
uniform int fabric = 0; // 1 jeans, 2 tecido de jaqueta, 3 pele, 4 cabelo, 5 borracha, 6 metal pintado
uniform vec3 sky_shade : source_color = vec3(0.3, 0.25, 0.55);
uniform vec3 ground_bounce : source_color = vec3(0.45, 0.24, 0.10);
uniform float rim = 0.45;

varying vec3 v_world;
varying vec3 v_wn;
varying vec3 v_local;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_local = VERTEX;
}

void fragment() {
	vec3 vc = use_vertex_color ? pow(COLOR.rgb, vec3(2.2)) : vec3(1.0);
	float id = use_vertex_color ? COLOR.a : 1.0;
	vec3 base = albedo.rgb * vc;
	float rough = 0.85;
	float vert = 1.0 - abs(v_wn.y);
	vec2 along = vec2(v_world.x + v_world.z, v_world.y);
	if (id > 0.85 && id < 0.95) {
		// Tábuas sobrepostas: sombra fina sob cada tábua, tinta gasta, manchas.
		float s = fract(v_world.y / 0.2);
		base *= mix(0.72, 1.0, smoothstep(0.0, 0.14, s)) * mix(1.0, 0.92, smoothstep(0.85, 1.0, s));
		base *= 0.88 + 0.22 * fbm(along * vec2(0.6, 3.0));
		base = mix(base, base * vec3(0.85, 0.8, 0.75), smoothstep(0.55, 0.9, fbm(along * 0.25)) * 0.6);
	} else if (id > 0.75 && id < 0.85) {
		// Telhas: fileiras desencontradas, cada uma com seu tom, borda escura.
		vec2 t = vec2((v_world.x + v_world.z) / 0.34, v_world.y / 0.16);
		t.x += mod(floor(t.y), 2.0) * 0.5;
		vec2 c = floor(t); vec2 f = fract(t);
		base *= 0.75 + 0.4 * h21(c);
		base *= mix(0.55, 1.0, smoothstep(0.0, 0.18, f.y)) * mix(0.8, 1.0, smoothstep(0.0, 0.06, min(f.x, 1.0 - f.x)));
		rough = 0.95;
	} else if (id > 0.65 && id < 0.75) {
		vec2 t = vec2((v_world.x + v_world.z) / 0.24, v_world.y / 0.075);
		t.x += mod(floor(t.y), 2.0) * 0.5;
		vec2 f = fract(t);
		base *= 0.8 + 0.3 * h21(floor(t));
		float mortar = 1.0 - smoothstep(0.0, 0.08, min(min(f.x, 1.0 - f.x) * 3.0, min(f.y, 1.0 - f.y)));
		base = mix(base, vec3(0.32, 0.29, 0.27), mortar * 0.8);
	} else if (id > 0.55 && id < 0.65) {
		// Casca de árvore: sulcos verticais e nós.
		float a = atan(v_local.x, v_local.z) * 3.0;
		float g = fbm(vec2(a * 2.0, v_world.y * 1.5));
		base *= 0.6 + 0.6 * smoothstep(0.3, 0.7, g);
	} else if (id > 0.45 && id < 0.55) {
		rough = 0.35;
		base *= 0.9 + 0.15 * fbm(v_world.xz * 2.0 + v_world.y);
	}
	if (fabric == 1) {
		// Jeans: sarja diagonal, fios claros, desbotado e costura.
		vec2 p = v_local.xy * 220.0 + v_local.zx * 140.0;
		float twill = fract((p.x + p.y) * 0.5);
		base *= 0.85 + 0.25 * smoothstep(0.2, 0.8, twill);
		base = mix(base, base * vec3(1.35, 1.4, 1.5), fbm(v_local.xy * 12.0) * 0.35);
		rough = 0.9;
	} else if (fabric == 2) {
		base *= 0.88 + 0.2 * vnoise(v_local.xy * 90.0 + v_local.zy * 50.0);
		rough = 0.7;
	} else if (fabric == 3) {
		rough = 0.55;
	} else if (fabric == 4) {
		// Cabelo: mechas finas e brilho de fio.
		float strands = vnoise(vec2(atan(v_local.x, v_local.z) * 18.0, v_local.y * 4.0));
		base *= 0.6 + 0.7 * strands;
		rough = 0.45;
	} else if (fabric == 5) {
		rough = 0.95;
	} else if (fabric == 6) {
		rough = 0.3;
	}
	// Variação grande de tom (nada é de uma cor só) e escurecimento junto ao chão.
	base *= 0.92 + 0.16 * fbm(v_world.xz * 0.12 + v_world.y * 0.05);
	base *= mix(1.0, mix(0.55, 1.0, smoothstep(0.0, 0.9, v_world.y)), vert * step(id, 0.97));
	ALBEDO = base;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.3) / 1.3, 0.0, 1.0);
	float lit = smoothstep(0.0, 1.0, wrap) * ATTENUATION;
	float back = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(back, 3.0) * clamp(ndl + 0.5, 0.0, 1.0) * ATTENUATION;
	vec3 warm = LIGHT_COLOR * (lit + edge * rim);
	// Faces na sombra pegam o tom do céu; faces voltadas para baixo, o calor do chão.
	vec3 shade = sky_shade * (1.0 - lit) * 0.18 * length(LIGHT_COLOR);
	DIFFUSE_LIGHT += warm + shade;
	float spec = pow(clamp(dot(reflect(-LIGHT, NORMAL), VIEW), 0.0, 1.0), 24.0) * (1.0 - ROUGHNESS) * ATTENUATION;
	SPECULAR_LIGHT += LIGHT_COLOR * spec * 0.6;
}
