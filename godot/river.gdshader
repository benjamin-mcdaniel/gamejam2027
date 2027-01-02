shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert_wrap;
// UV.x across, UV.y yards along, UV2.x 1 on the fall. Long soft streaks slide downstream.
varying float fall;
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); vec4 h = fract(sin(vec4(0.0, 1.0, 57.0, 58.0) + dot(i, vec2(1.0, 57.0))) * 43758.5); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
void vertex() { fall = UV2.x; VERTEX.y += sin(TIME * 0.8) * 0.10 * (1.0 - fall); }
void fragment() {
	float speed = mix(2.6, 7.0, fall), edge = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	float a = n(vec2(UV.x * 9.0, (UV.y - TIME * speed) * 0.34)), b = n(vec2(UV.x * 17.0 + 7.0, (UV.y - TIME * speed * 1.3) * 0.55));
	float streak = smoothstep(mix(0.66, 0.30, fall), mix(0.86, 0.62, fall), a * 0.6 + b * 0.4);
	ALBEDO = mix(vec3(0.16, 0.42, 0.44), vec3(0.88, 0.94, 0.95), max(streak, fall * 0.35)); ROUGHNESS = 0.5; SPECULAR = 0.2;
	ALPHA = clamp(streak * mix(0.62, 0.95, fall) + fall * 0.70, 0.0, 0.97) * edge;
}
