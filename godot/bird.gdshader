shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, shadows_disabled;
uniform vec3 color : source_color = vec3(0.1);
// Custom data: beats a second, timing, how much it glides, size.
void vertex() {
	float t = TIME * INSTANCE_CUSTOM.x + INSTANCE_CUSTOM.y * 40.0; float rest = smoothstep(INSTANCE_CUSTOM.z * 2.0 - 1.0, INSTANCE_CUSTOM.z * 2.0 - 0.7, sin(TIME * 0.7 + INSTANCE_CUSTOM.y * 20.0));
	float x = abs(VERTEX.x) / INSTANCE_CUSTOM.w; float flap = sin(t) * rest;
	VERTEX.y += INSTANCE_CUSTOM.w * (x * (0.10 + flap * 0.62) + max(0.0, x - 0.5) * sin(t - 0.9) * rest * 0.5);
}
void fragment() { ALBEDO = color; ROUGHNESS = 1.0; SPECULAR = 0.0; }
