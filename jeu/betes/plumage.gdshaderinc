// Les couleurs d'une volaille : le corps, le camail (cou et reins), la queue, et les dessins des plumes.
instance uniform vec4 robe : source_color, instance_index(0) = vec4(0.32, 0.12, 0.045, 1.0);
instance uniform vec4 fond : source_color, instance_index(1) = vec4(0.50, 0.22, 0.07, 1.0);          // le camail
instance uniform vec4 motif : instance_index(2) = vec4(0.0);      // barres, liseré, hasard, reflets
instance uniform vec4 etat : instance_index(3) = vec4(0.0);       // mouillé, sale, visé, or
instance uniform vec4 queue : source_color, instance_index(4) = vec4(0.06, 0.03, 0.02, 1.0);

vec3 couleur_de_plume(float camail, float de_queue, float hasard, float le_long, float bord, float ton) {
	vec3 c = mix(mix(robe.rgb, fond.rgb, camail), queue.rgb, de_queue);
	c *= mix(0.86, 1.14, hasard);
	float barre = smoothstep(-0.25, 0.25, sin(le_long * 25.0 + hasard * 0.9 + 0.6) + 0.1);
	c = mix(c, mix(vec3(0.030, 0.029, 0.032), vec3(0.62, 0.60, 0.55), barre), motif.x);
	c = mix(c, vec3(0.022, 0.018, 0.016), motif.y * (1.0 - smoothstep(0.12, 0.26, bord)) * (1.0 - camail * 0.6));
	return c * (1.0 + (ton - 0.5) * 1.05);
}

// Les plumes noires ne sont jamais vraiment noires : vert, bleu, violet selon l'angle.
vec3 reflets(vec3 n, vec3 v, vec3 c) {
	float a = clamp(dot(n, v), 0.0, 1.0);
	float noir = 1.0 - smoothstep(0.02, 0.12, max(c.r, max(c.g, c.b)));
	return mix(vec3(0.002, 0.030, 0.019), vec3(0.018, 0.006, 0.034), smoothstep(0.65, 0.15, a)) * noir * motif.w;
}
