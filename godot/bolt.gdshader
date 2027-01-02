shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A soft orb with a turning four-pointed gleam, or a twinkling mote. The flat card always faces you.
varying vec3 tint; varying vec2 at; varying float phase;
void vertex() {
	tint = INSTANCE_CUSTOM.rgb; phase = INSTANCE_CUSTOM.a; float size = length(MODEL_MATRIX[0].xyz); at = UV * 2.0 - 1.0;
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(0, 0, 0, 1)).xyz + vec3(at * 0.62 * size, 0.0), 1.0);
}
void fragment() {
	float d = length(at), t = TIME * 2.5 + phase, orb = step(0.0, phase); vec2 q = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * at;
	float fade = smoothstep(1.0, 0.55, d), gleam = (0.012 / (abs(q.x * q.y) + 0.012)) * fade * (0.55 + 0.25 * sin(TIME * 17.0 + phase * 5.0));
	float halo = pow(max(0.0, 1.0 - d), 2.6), core = smoothstep(0.20, 0.05, d) * (0.85 + 0.15 * sin(TIME * 11.0 + phase));
	float twinkle = 0.6 + 0.4 * sin(TIME * 14.0 + phase * 9.0);
	ALBEDO = mix(tint * halo * 1.6 * twinkle + vec3(0.8) * smoothstep(0.25, 0.0, d) * twinkle, tint * (halo * 1.5 + gleam * 0.9) + mix(tint, vec3(1.0), 0.6) * core, orb);
}
