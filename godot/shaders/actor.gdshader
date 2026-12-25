shader_type canvas_item;
render_mode unshaded;
// Un personaje entero se pinta en un grupo y aquí recibe el contorno de un
// píxel, los baños de color (hielo, fuego, tinta, golpe) y el modo silueta.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
instance uniform vec4 edge : source_color = vec4(0.0);
instance uniform vec4 wash : source_color = vec4(0.0);
instance uniform vec4 solid : source_color = vec4(0.0);

void fragment() {
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.004) {
		c.rgb /= c.a;
	}
	if (c.a < 0.2 && edge.a > 0.0) {
		vec2 px = SCREEN_PIXEL_SIZE;
		float near = max(
				max(textureLod(screen_texture, SCREEN_UV + vec2(px.x, 0.0), 0.0).a, textureLod(screen_texture, SCREEN_UV - vec2(px.x, 0.0), 0.0).a),
				max(textureLod(screen_texture, SCREEN_UV + vec2(0.0, px.y), 0.0).a, textureLod(screen_texture, SCREEN_UV - vec2(0.0, px.y), 0.0).a));
		if (near > 0.5) {
			c = edge;
		}
	} else {
		c.rgb = mix(c.rgb, wash.rgb, wash.a);
	}
	c.rgb = mix(c.rgb, solid.rgb, solid.a);
	COLOR *= c;
}
