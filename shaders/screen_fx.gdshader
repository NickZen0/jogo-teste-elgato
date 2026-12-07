shader_type canvas_item;
// Vinheta escura nas bordas + granulação animada bem sutil.
// Fica num ColorRect em tela cheia dentro de um CanvasLayer.

uniform float vignette_strength : hint_range(0.0, 1.0) = 0.85;
uniform float vignette_inner : hint_range(0.0, 1.5) = 0.45;
uniform float vignette_outer : hint_range(0.0, 1.5) = 1.05;
uniform float grain_amount : hint_range(0.0, 0.3) = 0.05;
uniform float grain_fps = 18.0;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// Vinheta (corrigida para a tela 16:9 ficar oval, não esticada)
	vec2 d = (UV - 0.5) * vec2(16.0 / 9.0, 1.0);
	float v = smoothstep(vignette_inner, vignette_outer, length(d)) * vignette_strength;

	// Granulação: um valor por pixel do jogo, trocando grain_fps vezes por segundo
	float t = floor(TIME * grain_fps);
	float n = rand(floor(FRAGCOORD.xy) + vec2(t * 3.17, t * 7.31));

	// Junta: grão (claro/escuro) por baixo, vinheta preta por cima
	float a = v + grain_amount * (1.0 - v);
	vec3 rgb = vec3(n) * grain_amount * (1.0 - v) / max(a, 0.0001);
	COLOR = vec4(rgb, a);
}
