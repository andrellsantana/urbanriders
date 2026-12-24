shader_type sky;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;

void sky() {
	vec3 d = EYEDIR;
	float h = max(0., d.y);
	vec2 uv = d.xz / (h + .095) * .074;
	float density = texture(clouds, uv).r * .74 + texture(clouds, uv * 3.6).r * .26;
	float cover = smoothstep(.21, .68, density + h * .55);
	vec3 glow = mix(vec3(1.6, .31, .105), vec3(.4, .036, .055), smoothstep(0., .42, h));
	vec3 cloud = mix(vec3(.29, .044, .063), vec3(.027, .016, .043), smoothstep(.27, .79, density + h * .55));
	vec3 col = mix(glow, cloud, cover * smoothstep(0., .19, h));
	float sun = max(dot(d, normalize(vec3(.24, .14, -1.))), 0.);
	col += vec3(1., .42, .13) * (pow(sun, 38.) * .9 + pow(sun, 4800.) * 3.) * (1. - cover);
	COLOR = mix(vec3(.12, .045, .05), col, smoothstep(-.12, .0, d.y));
}
