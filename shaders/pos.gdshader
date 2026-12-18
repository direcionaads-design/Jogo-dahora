// Pós-processamento: granulado, vinheta, dessaturação e a tinta vermelha da fuga.
shader_type canvas_item;

uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float vermelho = 0.0;   // Estado.tinta_vermelha
uniform float saturacao = 1.0;  // Estado.saturacao
uniform float grao = 0.06;

float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturacao * 0.85);                     // cores levemente lavadas
	c = mix(c, c * vec3(1.35, 0.55, 0.5), vermelho);           // desespero: puxa pro vermelho
	c += (rnd(SCREEN_UV * 1000.0 + TIME) - 0.5) * grao;        // granulado animado
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - dot(d, d) * (1.1 + vermelho * 2.0);             // vinheta
	COLOR = vec4(c, 1.0);
}
