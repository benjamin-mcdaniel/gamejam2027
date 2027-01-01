shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 dir;
void vertex() { dir = VERTEX; }
void fragment() {
	vec3 d = normalize(dir); float high = max(d.y, 0.001); vec2 p = d.xz / (high + 0.16) + TIME * vec2(0.0022, 0.0008);
	// Long streaks: the same noise stretched one way, bent by a slower one.
	vec2 q = mat2(vec2(0.86, 0.51), vec2(-0.51, 0.86)) * p; q += (texture(noise, p * 0.05).r - 0.5) * 0.9;
	float long_ = texture(noise, q * vec2(0.055, 0.34)).r, fine = texture(noise, q * vec2(0.16, 0.95) + 0.3).r, where = texture(noise, p * 0.035 + 0.6).r;
	float a = smoothstep(0.56, 0.92, long_ * 0.62 + fine * 0.38 + (where - 0.5) * 1.1) * smoothstep(0.04, 0.30, high);
	float sun = max(dot(d, normalize(vec3(-0.47, 0.44, -0.76))), 0.0);
	ALBEDO = mix(vec3(0.93, 0.94, 0.97), vec3(1.0, 0.90, 0.76), pow(sun, 3.0)); ALPHA = a * 0.62;
}
