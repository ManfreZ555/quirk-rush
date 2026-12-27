shader_type canvas_item;
render_mode unshaded, blend_disabled;
// La arena ya pintada, camino de la pantalla: las ondas de choque empujan la imagen
// alrededor de un anillo que se abre sobre el suelo, y los golpes fuertes separan un
// instante el rojo del azul. Cada onda lleva su centro, su radio y su fuerza, en
// píxeles de 640 × 360.

const vec2 ARENA = vec2(640.0, 360.0);
const float FLAT = 0.62;

uniform vec4 waves[4];
uniform int wave_count = 0;   // Con cero ondas no cuesta nada.

vec2 shock(vec2 p) {
	vec2 push = vec2(0.0);
	for (int i = 0; i < wave_count; i++) {
		vec2 d = (p - waves[i].xy) / vec2(1.0, FLAT);
		float r = max(length(d), 0.001);
		float band = max(0.0, 1.0 - abs(r - waves[i].z) / 16.0);
		push -= d / r * band * band * waves[i].w;
	}
	return push;
}

uniform float split = 0.0;   // Píxeles que se separan los colores.

void fragment() {
	vec2 at = UV;
	if (wave_count > 0) {
		vec2 cell = floor(UV * ARENA) + 0.5;
		at = (cell + floor(shock(cell) + 0.5)) / ARENA;
	}
	vec3 c = texture(TEXTURE, at).rgb;
	if (split > 0.05) {
		vec2 side = vec2(split, 0.0) / ARENA;
		c.r = texture(TEXTURE, at - side).r;
		c.b = texture(TEXTURE, at + side).b;
	}
	COLOR = vec4(c, 1.0);
}
