shader_type canvas_item;
render_mode unshaded;
// Portada viva: viento en la bufanda y el pelo, ventanas que parpadean y un sol
// que respira. Las coordenadas son píxeles de la ilustración, de 1672 × 941.

const vec2 SIZE = vec2(1672.0, 941.0);

float band(float v, float from, float to, float soft) {
	return smoothstep(from, from + soft, v) * (1.0 - smoothstep(to - soft, to, v));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = UV * SIZE;
	float k = clamp((p.x - 1392.0) / 170.0, 0.0, 1.0);
	float wind = (sin(TIME * 2.6 - p.x * 0.021) * 7.0 + sin(TIME * 4.3 - p.x * 0.043) * 3.0) * k * k;
	p.y -= wind * band(p.y, 120.0, 486.0, 60.0);
	float crown = clamp(1.0 - (p.y - 34.0) / 108.0, 0.0, 1.0);
	p.x -= (sin(TIME * 2.1 + p.y * 0.05) * 5.0 + sin(TIME * 5.2 + p.y * 0.09) * 2.0) * crown * band(p.x, 1080.0, 1540.0, 70.0);
	vec4 c = texture(TEXTURE, p / SIZE);

	if (p.x > 600.0 && p.x < 1050.0 && p.y > 500.0 && p.y < 790.0) {
		vec2 cell = floor(p / 7.0);
		float seed = hash(cell);
		bool window = c.r > 0.86 && c.g > 0.5 && c.g < 0.9 && c.b < 0.52;
		if (window && seed > 0.45 && sin(TIME * (0.3 + seed * 1.4) + seed * 60.0) > 0.55) {
			c.rgb = vec3(0.231, 0.114, 0.361);
		}
	}
	float sun = 1.0 - clamp(distance(p, vec2(985.0, 425.0)) / 330.0, 0.0, 1.0);
	c.rgb += vec3(1.0, 0.61, 0.24) * sun * sun * (0.16 + sin(TIME * 0.9) * 0.08);
	float fist = 1.0 - clamp(distance(p, vec2(1000.0, 838.0)) / 200.0, 0.0, 1.0);
	c.rgb += vec3(0.1, 1.0, 0.86) * fist * fist * (0.26 + 0.12 * sin(TIME * 13.0) + 0.1 * hash(vec2(floor(TIME * 20.0), 1.0)));
	float shade = 0.26 * (1.0 - smoothstep(0.0, 0.55, UV.x)) + 0.6 * (1.0 - smoothstep(0.0, 0.16, 1.0 - UV.y));
	COLOR = vec4(mix(c.rgb, vec3(0.024, 0.024, 0.118), shade), 1.0);
}
