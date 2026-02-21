shader_type spatial;
render_mode depth_draw_opaque, cull_back, diffuse_burley;

uniform sampler2D sand_albedo : hint_default_white;
uniform sampler2D sand_normal : hint_normal;
uniform sampler2D noise_tex : hint_default_white;

uniform vec2 wind_direction = vec2(1.0, 0.3);
uniform float wind_speed = 0.15;
uniform float wind_strength = 0.08;

uniform float noise_scale = 12.0;
uniform float ripple_strength = 0.04;
uniform float crest_bias = 0.6;

uniform float roughness = 0.85;

varying float crest_mask;

void vertex() {
	// World position
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

	// Wind UVs
	vec2 uv = world_pos.xz / noise_scale;
	vec2 wind_uv = uv + TIME * wind_direction * wind_speed;

	// Noise sampling
	float noise = texture(noise_tex, wind_uv).r;

	// Crest detection (based on height gradient)
	float height_factor = clamp((VERTEX.y + crest_bias), 0.0, 1.0);
	crest_mask = height_factor;

	// Horizontal drift (sand slides, not bends)
	vec2 drift = wind_direction * noise * wind_strength * crest_mask;
	world_pos.xz += drift;

	// Micro ripples (tiny vertical displacement)
	world_pos.y += (noise - 0.5) * ripple_strength * crest_mask;

	VERTEX = (inverse(MODEL_MATRIX) * vec4(world_pos, 1.0)).xyz;
}

void fragment() {
	vec3 albedo = texture(sand_albedo, UV).rgb;

	// Slight brightness shift on crests
	albedo *= mix(0.95, 1.08, crest_mask);

	ALBEDO = albedo;
	ROUGHNESS = roughness;
	NORMAL_MAP = texture(sand_normal, UV).rgb;
}
