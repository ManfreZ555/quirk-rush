shader_type canvas_item;
render_mode unshaded;
// Fondo vivo de la arena: los charcos ondulan, los rótulos parpadean, las luces
// laten y los rayos encienden el cielo.

const vec2 ARENA = vec2(640.0, 360.0);
const float SKY = 76.0;   // Por encima, el paisaje; por debajo, el suelo.

uniform float clock = 0.0;
uniform float ripple = 0.0;        // Suelo mojado: píxeles que se mecen los reflejos.
uniform float blink = 0.0;         // Rótulos de neón que fallan a ratos.
uniform float storm = 0.0;         // Rayo en el cielo, de 0 a 1.
uniform vec3 pulse = vec3(0.0);    // Latido de las luces: fuerza, ritmo y desfase por píxel.
uniform float vignette = 0.3;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Cuánto tiene de luz un color: vivo y claro a la vez.
float glare(vec3 c) {
	float top = max(c.r, max(c.g, c.b));
	float low = min(c.r, min(c.g, c.b));
	return smoothstep(0.42, 0.8, top) * smoothstep(0.2, 0.5, top - low);
}

// Dentro del bordillo: el agua solo mueve lo que se refleja en el suelo.
bool on_floor(vec2 cell) {
	vec2 d = abs(cell - vec2(320.0, 196.0));
	return d.x < 296.0 && d.y < 110.0 && d.x * 0.36 + d.y * 0.93 < 199.0;
}

void fragment() {
	vec2 cell = floor(UV * ARENA) + 0.5;
	vec3 c = texture(TEXTURE, cell / ARENA).rgb;
	bool sky = cell.y < SKY;

	if (ripple > 0.0 && on_floor(cell)) {
		float sway = floor(sin(cell.y * 0.7 + clock * 2.6) * ripple + sin(cell.y * 0.23 - clock * 1.7) * ripple * 0.6 + 0.5);
		vec3 moved = texture(TEXTURE, (cell + vec2(sway, 0.0)) / ARENA).rgb;
		c = mix(c, moved, step(0.12, max(glare(c * 1.5), glare(moved * 1.5))));
	}

	float light = glare(c);
	c *= 1.0 + light * pulse.x * sin(clock * pulse.y + cell.x * pulse.z);
	if (sky && blink > 0.0) {
		float sign_at = floor(cell.x / 19.0);
		float seed = hash(vec2(sign_at, 3.0));
		float beat = hash(vec2(sign_at, floor(clock * 9.0)));
		float failing = step(0.7, seed) * step(0.82, sin(clock * (0.31 + seed * 0.4) + seed * 40.0));
		c *= 1.0 - light * blink * failing * step(0.45, beat);
	}
	if (storm > 0.0) {
		float up = sky ? 1.0 - cell.y / SKY * 0.4 : 0.22;
		c += (c * 1.5 + vec3(0.05, 0.03, 0.12)) * storm * up;
	}

	vec2 q = UV - 0.5;
	c *= 1.0 - vignette * smoothstep(0.25, 0.72, dot(q, q) * 1.6);
	COLOR = vec4(c, 1.0);
}
