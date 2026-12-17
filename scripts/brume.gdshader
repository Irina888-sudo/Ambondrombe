shader_type canvas_item;
// Éclaircit un plan lointain pour que les personnages restent lisibles.
uniform float force : hint_range(0.0, 1.0) = 0.5;
uniform vec3 couleur : source_color = vec3(0.80, 0.62, 0.74);

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, couleur, force);
	// Fond les bords gauche et droit, pour cacher les coupures nettes du dessin.
	COLOR.a *= smoothstep(0.0, 0.08, UV.x) * smoothstep(0.0, 0.08, 1.0 - UV.x);
}
