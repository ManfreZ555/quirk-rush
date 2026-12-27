shader_type canvas_item;
render_mode unshaded;
// Resplandor: se queda con lo que brilla y lo difumina. Se pinta a 160 × 90, así
// que sale casi gratis, y luego se suma por encima de la arena.

uniform float threshold = 0.62;

vec3 bright(vec3 c) {
	float top = max(c.r, max(c.g, c.b));
	float low = min(c.r, min(c.g, c.b));
	// Los colores vivos brillan antes que el blanco: así no se queman los rótulos.
	float glow = smoothstep(threshold, 1.0, top) * (0.35 + 0.65 * smoothstep(0.1, 0.6, top - low));
	return c * glow;
}

void fragment() {
	vec2 px = 1.0 / vec2(160.0, 90.0);
	vec3 sum = bright(texture(TEXTURE, UV).rgb) * 0.2;
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0472;
		vec2 u = vec2(cos(a), sin(a)) * px;
		sum += bright(texture(TEXTURE, UV + u * 1.1).rgb) * 0.085;
		sum += bright(texture(TEXTURE, UV + u.yx * 2.6).rgb) * 0.05;
	}
	COLOR = vec4(sum, 1.0);
}
