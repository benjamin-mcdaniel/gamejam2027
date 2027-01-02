shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Every row of this picture is one recorded frame, every column one corner of the body.
uniform sampler2D moves : filter_nearest, repeat_disable;
varying vec3 tint; varying float glow;
const int START[5] = { 0, 16, 32, 54, 62 }; const int LONG[5] = { 16, 16, 22, 8, 20 }; const float RATE[5] = { 25.0, 9.0, 21.0, 10.0, 15.0 };
void vertex() {
	int clip = int(INSTANCE_CUSTOM.x + 0.5); float t = TIME * RATE[clip] * (0.92 + INSTANCE_CUSTOM.y * 0.16) + INSTANCE_CUSTOM.y * 97.0;
	int a = int(t) % LONG[clip], b = (a + 1) % LONG[clip];
	VERTEX = mix(texelFetch(moves, ivec2(VERTEX_ID, START[clip] + a), 0).xyz, texelFetch(moves, ivec2(VERTEX_ID, START[clip] + b), 0).xyz, fract(t));
	if (clip == 3) { float c = cos(t * 0.6), s = sin(t * 0.6); VERTEX.y -= 1.0; VERTEX.yz = vec2(c * VERTEX.y - s * VERTEX.z, s * VERTEX.y + c * VERTEX.z); VERTEX.y += 1.0; }
	tint = pow(vec3(UV, UV2.x), vec3(2.0)) * (1.45 + 0.7 * fract(INSTANCE_CUSTOM.y * 7.3)); tint = mix(tint, vec3(1.0, 0.85, 0.6), INSTANCE_CUSTOM.z * 0.8); glow = max(UV2.y, INSTANCE_CUSTOM.z * 0.7); NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec3 n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX))); NORMAL = dot(n, VIEW) < 0.0 ? -n : n;
	ALBEDO = tint; EMISSION = tint * glow * 1.5; ROUGHNESS = 0.85; SPECULAR = 0.2;
}
