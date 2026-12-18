// Geometria feita em código no navegador (casas, cercas, matadouro, móveis à mão):
// cor por vértice. UV.x guarda o "tipo" do motor antigo (madeira/brilho), aqui só
// usado pra dar um brilho leve nos tipos emissivos (>= 10).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D reboco : filter_nearest_mipmap, repeat_enable;
uniform bool usa_reboco = false;
varying vec3 mundo;
varying vec3 nrm;

void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nrm = NORMAL; }

void fragment() {
	vec3 c = COLOR.rgb;
	if (usa_reboco && abs(nrm.y) < 0.3) {   // reboco só nas paredes (superfícies quase verticais)
		vec2 q = abs(nrm.x) > abs(nrm.z) ? mundo.zy : mundo.xy;
		c *= texture(reboco, q * 0.5).r * 2.0;
	}
	ALBEDO = c;
	ROUGHNESS = 0.9;
	if (UV.x >= 10.0) { EMISSION = c * 0.6; }
}
