// Árvores, moitas, capim (atlas do Retro Nature Pack) e o milho: textura com
// recorte por alfa, tingida pela cor do vértice, dos dois lados.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap;

void fragment() {
	vec4 t = texture(tex, UV);
	if (t.a < 0.5) discard;
	ALBEDO = t.rgb * COLOR.rgb;
	ROUGHNESS = 0.95;
	BACKLIGHT = vec3(0.25);
}
