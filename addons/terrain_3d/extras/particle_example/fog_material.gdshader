// Copyright © 2025 Cory Petkovsek, Roope Palmroos, and Contributors.

shader_type spatial;

render_mode skip_vertex_transform, cull_disabled, blend_mix;

uniform vec2 wind_direction = vec2(1.0, 1.0);

varying vec4 data;

void vertex() {
    // Use vertex height as a basis for effect, scaled for sand dunes
    data[2] = (VERTEX.y + 0.2); // lower offset than grass
    data[2] *= data[2]; // non-linear influence

    // Sand particles are mostly flat, so reduce lateral distortion
    VERTEX.xz *= (1.0 - data[2] * 0.3); // less pinch than grass

    // Slight brightness variation for sand tips
    COLOR = mix(COLOR, vec4(1.0, 0.95, 0.8, 1.0), smoothstep(0.9, 1.0, data[2]));
    COLOR *= INSTANCE_CUSTOM[3] < 0.2 ? 1.0 : mix(1.0, 0.85, smoothstep(0.2, 0.0, data[2]));

    // Save custom shift for fragment coloring
    data.rg = INSTANCE_CUSTOM.rg;

    // World space vertex
    vec3 w_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

    // Adjust force for lighter sand motion
    float scale = pow(INSTANCE_CUSTOM[3] * INSTANCE_CUSTOM[3], 0.5);
    float force = INSTANCE_CUSTOM[2] * data[2] * scale;
    force -= fract(force * 256.0) * force * 0.03; // less jitter
    force = pow(force, 0.85);

    // Subtle lateral wobble for sand
    float lateral_wobble = sin(TIME * 1.5 * (1.0 + data.r + data.g)) * 0.1 * (1.0 - INSTANCE_CUSTOM[2]);
    vec2 direction = normalize(wind_direction);
    w_vertex.xz -= (vec2(-direction.y, direction.x) * lateral_wobble + direction) * force;

    // Flatten and lift slightly
    w_vertex.y -= INSTANCE_CUSTOM[2] * force * data[2] * 0.2;

    // Save wind force for fragment
    data[3] = force;

    VERTEX = (VIEW_MATRIX * vec4(w_vertex, 1.0)).xyz;
    NORMAL = MODELVIEW_NORMAL_MATRIX * NORMAL;
    BINORMAL = MODELVIEW_NORMAL_MATRIX * BINORMAL;
    TANGENT = MODELVIEW_NORMAL_MATRIX * TANGENT;
}

void fragment() {
    // Desert sand colors (warm beige)
    ALBEDO = vec3(0.76, 0.69, 0.50) + vec3(sin(TIME + VERTEX.xz.x), 0.0, 0.0) * 0.02;
    ALBEDO.rg *= (data.rg * 0.2 + 0.9);
    ALBEDO *= pow(COLOR.rgb, vec3(2.2));

    // Roughness/specular subtle for sandy surface
    float spec_rough = clamp(max(data[2], data[3]), 0., 1.);
    ROUGHNESS = 1.0 - spec_rough * 0.5;
    SPECULAR = clamp(spec_rough * 0.1, 0., 0.05);

    BACKLIGHT = vec3(0.25);
    #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    ALBEDO = pow(ALBEDO, vec3(0.4));
    #endif
}
