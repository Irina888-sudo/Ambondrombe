shader_type canvas_item;
// Contour sombre autour d'un sprite, pour qu'il reste visible partout.
uniform vec4 couleur : source_color = vec4(0.12, 0.02, 0.10, 1.0);
uniform float epaisseur = 11.0;   // en pixels de la texture

void fragment() {
	vec4 image = texture(TEXTURE, UV);
	float a = 0.0;
	for (int i = 0; i < 12; i++) {
		float angle = 6.2832 * float(i) / 12.0;
		a = max(a, texture(TEXTURE, UV + vec2(cos(angle), sin(angle)) * epaisseur * TEXTURE_PIXEL_SIZE).a);
	}
	float total = max(image.a, a * couleur.a);
	COLOR = vec4(mix(couleur.rgb, image.rgb, image.a), total);
}
