// Pós-processamento de tela (protótipo visual): vinheta escura + granulação de papel.
shader_type canvas_item;

uniform float vignette = 0.55;
uniform float grain = 0.05;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV - 0.5;
	float v = smoothstep(0.35, 0.85, length(uv * vec2(1.0, 1.2)));
	float g = (hash(FRAGCOORD.xy + floor(TIME * 24.0)) - 0.5) * grain;
	COLOR = vec4(vec3(0.06 + g, 0.0, 0.02), v * vignette + abs(g));
}
