shader_type canvas_item;
render_mode unshaded;
// Penumbra con agujeros: donde el mapa de luces es blanco no hay sombra.

uniform vec4 shade : source_color = vec4(0.027, 0.02, 0.118, 1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.3;

void fragment() {
	COLOR = vec4(shade.rgb, amount * (1.0 - texture(TEXTURE, UV).r));
}
