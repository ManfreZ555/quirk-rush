shader_type canvas_item;
render_mode unshaded;
// Reflejo de los personajes en un suelo mojado o pulido: ondula, se tiñe del color
// del suelo y se rompe en franjas.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float clock = 0.0;
uniform float sway = 1.4;
uniform vec4 floor_color : source_color = vec4(0.13, 0.12, 0.32, 1.0);

void fragment() {
	float row = floor(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y);
	float shift = floor(sin(row * 0.8 + clock * 3.1) * sway + 0.5);
	vec4 c = textureLod(screen_texture, SCREEN_UV + vec2(shift * SCREEN_PIXEL_SIZE.x, 0.0), 0.0);
	if (c.a > 0.004) {
		c.rgb /= c.a;
	}
	c.rgb = mix(c.rgb, floor_color.rgb, floor_color.a * 0.35);
	c.a *= 0.72 + 0.28 * step(0.0, sin(row * 1.3 - clock * 1.9));
	COLOR *= c;
}
