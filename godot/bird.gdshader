shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Custom data: place on the circle, size of the circle, wing timing, height.
void vertex() {
	float t = INSTANCE_CUSTOM.x * 6.283 + TIME * 7.0 / (INSTANCE_CUSTOM.y * 200.0); float r = INSTANCE_CUSTOM.y * 200.0; float beat = TIME * 9.0 + INSTANCE_CUSTOM.z * 6.28;
	vec3 v = VERTEX * 1.5; v.y += abs(VERTEX.x) * (0.25 + sin(beat) * 0.75) * step(-0.2, sin(TIME * 0.5 + INSTANCE_CUSTOM.z * 6.28));
	vec3 ahead = vec3(-sin(t), 0.0, cos(t)), side = vec3(-cos(t), 0.0, -sin(t));
	VERTEX = vec3(cos(t) * r, 20.0 + INSTANCE_CUSTOM.w * 45.0 + sin(t * 3.0) * 4.0, sin(t) * r) + side * v.x + vec3(0.0, 1.0, 0.0) * (v.y + v.x * 0.2) + ahead * v.z;
}
void fragment() { ALBEDO = vec3(0.045, 0.045, 0.06); }
