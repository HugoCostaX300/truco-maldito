// visão fechando: borda escura em pontilhado ordenado, no grid de pixel do jogo
shader_type canvas_item;

uniform float raio = 1.4;
uniform vec2 tam = vec2(216.0, 384.0);
uniform vec4 cor : source_color = vec4(0.02, 0.05, 0.01, 1.0);

void fragment() {
	vec2 px = floor(UV * tam);
	// distância em larguras da mesa (216 px): o mesmo círculo em tela em pé ou deitada
	vec2 d = (px - tam * 0.5) / 216.0;
	float r = length(d);
	int ix = int(mod(px.x, 4.0));
	int iy = int(mod(px.y, 4.0));
	float bayer[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	float th = (bayer[iy * 4 + ix] + 0.5) / 16.0;
	float k = smoothstep(raio - 0.18, raio, r);
	COLOR = vec4(cor.rgb, step(th, k) * cor.a);
}
