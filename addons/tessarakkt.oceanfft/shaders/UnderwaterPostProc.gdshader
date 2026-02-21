shader_type canvas_item;

uniform sampler2D SCREEN : hint_screen_texture;
uniform sampler2D noise_texture : repeat_enable;

uniform float blur_amount = 0.0;
uniform float vignette_strength = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;

	// Blur sampling (9 taps)
	vec4 col = vec4(0.0);
	float r = blur_amount * 0.01;

	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 o = vec2(float(x), float(y)) * r;
			col += texture(SCREEN, uv + o);
		}
	}

	col /= 9.0;

	// Vignette
	float d = distance(uv, vec2(0.5));
	float v = smoothstep(0.4, 0.85, d) * vignette_strength;
	col.rgb *= (1.0 - v);

	COLOR = col;
}
