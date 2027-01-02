shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A slow whirl of light in a round frame.
uniform vec3 tone : source_color = vec3(0.5, 0.4, 1.0);
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); vec4 h = fract(sin(vec4(0.0, 1.0, 57.0, 58.0) + dot(i, vec2(1.0, 57.0))) * 43758.5); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = length(p), a = atan(p.y, p.x) + (1.0 - d) * 4.0 - TIME * 0.7; vec2 q = vec2(cos(a), sin(a)) * d * 4.0;
	float s = n(q + 7.0) * 0.6 + n(q * 2.3 - TIME * 0.4) * 0.4; float glow = smoothstep(0.35, 0.95, s + (1.0 - d) * 0.25);
	ALBEDO = (tone * (0.30 + glow * 1.2) + vec3(0.8) * smoothstep(0.75, 1.0, s)) * smoothstep(1.0, 0.90, d);
}
