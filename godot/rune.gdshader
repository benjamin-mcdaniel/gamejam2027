shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), a = atan(p.y, p.x);
	float ring = smoothstep(0.02, 0.0, abs(r - 0.96)) + smoothstep(0.012, 0.0, abs(r - 0.80)) + smoothstep(0.015, 0.0, abs(r - 0.42));
	float marks = step(0.55, fract(a * 3.82 + TIME * 0.25)) * smoothstep(0.05, 0.03, abs(r - 0.88)) + step(0.7, fract(a * 1.91 - TIME * 0.4)) * smoothstep(0.02, 0.01, abs(r - 0.6));
	ALBEDO = mix(vec3(0.2, 0.9, 1.0), vec3(1.0, 0.8, 0.4), power) * (ring + marks) * (0.7 + power * 1.6); ALPHA = step(r, 1.0);
}
