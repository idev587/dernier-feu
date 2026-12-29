shader_type sky;
// Un ciel de jour : dégradé, soleil et nuages doux.

uniform vec3 brume : source_color = vec3(0.60, 0.69, 0.78);
uniform vec3 zenith : source_color = vec3(0.13, 0.30, 0.60);
uniform vec3 milieu : source_color = vec3(0.36, 0.56, 0.82);
uniform vec3 terre : source_color = vec3(0.24, 0.23, 0.17);

float alea(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = mix(alea(i), alea(i + vec2(1.0, 0.0)), f.x);
	float b = mix(alea(i + vec2(0.0, 1.0)), alea(i + vec2(1.0, 1.0)), f.x);
	return mix(a, b, f.y);
}

float nuage(vec2 p, int etages) {
	float somme = 0.0;
	float force = 0.5;
	mat2 tourne = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < etages; i++) {
		somme += force * bruit(p);
		p = tourne * p * 2.07 + 11.3;
		force *= 0.5;
	}
	return somme;
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);

	vec3 c = mix(brume, milieu, smoothstep(0.0, 0.22, h));
	c = mix(c, zenith, smoothstep(0.12, 0.85, h));

	vec3 soleil = LIGHT0_DIRECTION;
	float s = max(dot(d, soleil), 0.0);
	c += vec3(1.0, 0.82, 0.58) * (pow(s, 6.0) * 0.10 + pow(s, 60.0) * 0.22);

	if (d.y > 0.01) {
		vec2 p = d.xz / (d.y + 0.16) * 1.15;
		vec2 tord = vec2(nuage(p * 0.9 + 3.1, 3), nuage(p * 0.9 + 8.7, 3)) - 0.45;
		float n = nuage(p + tord * 0.9, 6);
		float epais = smoothstep(0.50, 0.80, n);
		float vers_soleil = nuage(p + tord * 0.9 + normalize(soleil.xz + 0.001) * 0.16, 5);
		float clair = clamp(0.62 + (n - vers_soleil) * 2.6, 0.0, 1.0);
		vec3 blanc = mix(vec3(0.56, 0.62, 0.71), vec3(1.12, 1.07, 1.0), clair);
		blanc += vec3(1.0, 0.85, 0.65) * pow(s, 10.0) * 0.35;
		float voile = smoothstep(0.35, 0.75, nuage(p * vec2(0.5, 1.6) + 20.0, 5)) * 0.22;
		c = mix(c, vec3(0.92, 0.95, 1.0), voile * smoothstep(0.03, 0.3, h));
		c = mix(c, blanc, epais * 0.93 * smoothstep(0.02, 0.20, h));
	}

	if (!AT_CUBEMAP_PASS) {
		c += vec3(1.0, 0.93, 0.80) * smoothstep(0.99985, 0.99995, s) * 18.0;
	}

	c = mix(c, brume, smoothstep(0.045, 0.0, d.y));
	if (AT_CUBEMAP_PASS) {
		c = mix(c, terre, smoothstep(0.0, -0.12, d.y));
	}
	COLOR = c;
}
