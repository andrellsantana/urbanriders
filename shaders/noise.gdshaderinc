// Ruído procedural compartilhado (protótipo v3 "pintado").
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), u.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
// Distância à borda da célula de Voronoi (rachaduras, pedras, placas).
float voronoi_edge(vec2 p) {
	vec2 n = floor(p); vec2 f = fract(p);
	float d1 = 8.0, d2 = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 o = vec2(h21(n + g), h21(n + g + 17.0));
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return d2 - d1;
}
// Grade de ruas de Red City: distância à linha central mais próxima.
float street_dist(vec2 xz) {
	float dx = abs(mod(xz.x + 75.0 + 37.5, 75.0) - 37.5);
	float dz = abs(mod(90.0 - xz.y + 45.0, 90.0) - 45.0);
	return min(dx, dz);
}
