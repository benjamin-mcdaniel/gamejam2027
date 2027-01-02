shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform float lean = 0.0;      // How far the back tips forward, as an angle.
uniform float trail = 0.08;    // How far the cape streams out behind, as an angle.
uniform float sway = 0.0;      // Side to side with every step.
uniform float lift = 0.0;      // Blown up from below in a fall.
void vertex() {
	// Cut into short lengths that each bend a little more, so it curves like cloth and keeps its length.
	float side = VERTEX.x, drop = 1.47 - VERTEX.y; vec2 pin = vec2(1.45, -0.15), at = pin; float dx = 0.0;
	for (int i = 0; i < 9; i++) {
		float u = (float(i) + 0.5) / 9.0, l = drop / 9.0;
		float a = -lean * smoothstep(0.0, 0.16, u) + trail * (0.55 + 0.75 * u) + lift * u * 1.9 + 0.10 * (0.3 + trail) * sin(TIME * 7.0 - u * 6.0 + side * 5.0) * u;
		at += vec2(-cos(a), -sin(a)) * l; dx += sway * u * l * 1.5;
	}
	float fold = (VERTEX.z + 0.15 + UV.y * 0.14); VERTEX = vec3(side + dx, at.x, min(at.y, mix(-0.13, 0.0, UV.y * 0.0)) + fold * 0.8);
}
void fragment() { ALBEDO = mix(vec3(0.24, 0.03, 0.028), vec3(0.13, 0.015, 0.02), UV.y); ALBEDO = mix(ALBEDO, vec3(0.5, 0.28, 0.07), step(0.95, UV.y)); ROUGHNESS = 0.95; if (!FRONT_FACING) NORMAL = -NORMAL; }
