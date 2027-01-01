shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float strength = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), a = atan(p.y, p.x);
	float pulse = 0.85 + 0.15 * sin(TIME * 3.0);
	float rings = smoothstep(0.035, 0.0, abs(r - 0.86)) + smoothstep(0.02, 0.0, abs(r - 0.68)) * 0.7 + smoothstep(0.02, 0.0, abs(r - 0.36)) * 0.8;
	float marks = step(0.45, fract(a * 1.91 + TIME * 0.35)) * smoothstep(0.06, 0.03, abs(r - 0.77)) + step(0.6, fract(a * 0.955 - TIME * 0.5)) * smoothstep(0.03, 0.01, abs(r - 0.52));
	float glow = pow(max(0.0, 1.0 - r), 1.6) * 0.55; float out_ = fract(TIME * 0.6); float wave = smoothstep(0.05, 0.0, abs(r - out_)) * (1.0 - out_) * 0.6;
	ALBEDO = mix(vec3(0.95, 0.82, 0.45), vec3(0.35, 0.85, 1.0), smoothstep(0.1, 0.9, r)) * (rings + marks + glow + wave) * strength * pulse * step(r, 1.0);
}
