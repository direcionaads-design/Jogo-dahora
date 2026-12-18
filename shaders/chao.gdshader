// Chão do mapa (terreno, terreiro, estradas): grama e terra vermelha misturadas
// pela cor do vértice, com a textura projetada de cima em espaço de mundo
// (mesma conta do shader do navegador).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grama : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D terra : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 mundo;

void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 q = mundo.xz;
	vec3 tg = texture(grama, q * 0.32).rgb * 0.7 + texture(grama, q * 0.11 + vec2(0.37, 0.11)).rgb * 0.3;
	vec3 td = texture(terra, q * 0.32).rgb * 0.7 + texture(terra, q * 0.11 + vec2(0.61, 0.29)).rgb * 0.3;
	float w = smoothstep(-0.03, 0.14, COLOR.r - COLOR.g);          // vértice avermelhado = terra
	vec3 ref = mix(vec3(0.43, 0.54, 0.23), vec3(0.6, 0.31, 0.18), w);
	ALBEDO = mix(tg, td, w) * clamp(COLOR.rgb / ref, 0.3, 1.45) * 0.92;
	ROUGHNESS = 0.95;
}
