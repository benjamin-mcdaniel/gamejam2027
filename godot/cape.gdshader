shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform float wind = 0.1;
void vertex() {
	float t = UV.y * UV.y;
	VERTEX.z -= t * wind * (0.42 + 0.09 * sin(TIME * 8.0 - UV.y * 5.0 + UV.x * 3.0));
	VERTEX.y += t * wind * 0.12;
	VERTEX.x += t * 0.03 * sin(TIME * 3.0 + UV.y * 4.0);
}
void fragment() { ALBEDO = mix(vec3(0.24, 0.03, 0.028), vec3(0.13, 0.015, 0.02), UV.y); ALBEDO = mix(ALBEDO, vec3(0.5, 0.28, 0.07), step(0.95, UV.y)); ROUGHNESS = 0.95; if (!FRONT_FACING) NORMAL = -NORMAL; }
