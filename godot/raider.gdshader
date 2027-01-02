shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Every row of this picture is one recorded frame, every column one corner of the body.
uniform sampler2D moves : filter_nearest, repeat_disable;
varying vec3 tint; varying float glow; varying float thin;
const int START[10] = { 0, 16, 32, 54, 62, 82, 96, 122, 144, 160 }; const int LONG[10] = { 16, 16, 22, 8, 20, 14, 26, 22, 16, 14 }; 
vec3 pose(int clip, float round_, int id) {
	float t = fract(round_) * float(LONG[clip]); int a = int(t) % LONG[clip], b = (a + 1) % LONG[clip];
	return mix(texelFetch(moves, ivec2(id, START[clip] + a), 0).xyz, texelFetch(moves, ivec2(id, START[clip] + b), 0).xyz, fract(t));
}
void vertex() {
	thin = clamp(floor(INSTANCE_CUSTOM.y) / 8.0, 0.0, 0.94);   // Sneaks: how hard to see.
	// x holds this motion, 16 times the last one, and how far we have blended. w is the place in the motion.
	int code = int(INSTANCE_CUSTOM.x), clip = code % 16, last = code / 16; float k = smoothstep(0.0, 1.0, fract(INSTANCE_CUSTOM.x) / 0.99), t = INSTANCE_CUSTOM.w * 8.0;
	VERTEX = pose(clip, INSTANCE_CUSTOM.w, VERTEX_ID);
	if (k < 0.98) VERTEX = mix(pose(last, INSTANCE_CUSTOM.w, VERTEX_ID), VERTEX, k);
	if (clip == 3) { float c = cos(t * 0.6), s = sin(t * 0.6); VERTEX.y -= 1.0; VERTEX.yz = vec2(c * VERTEX.y - s * VERTEX.z, s * VERTEX.y + c * VERTEX.z); VERTEX.y += 1.0; }
	tint = pow(vec3(UV, UV2.x), vec3(2.0)) * (1.45 + 0.7 * fract(INSTANCE_CUSTOM.y * 7.3)); if (INSTANCE_CUSTOM.z < 0.0) tint = mix(tint, vec3(0.45, 0.75, 1.0), 0.65);
	float hit = max(INSTANCE_CUSTOM.z, 0.0); tint = mix(tint, vec3(1.0, 0.85, 0.6), hit * 0.8); glow = max(UV2.y, hit * 0.7); NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	if (thin > 0.0) { vec2 c = floor(mod(FRAGCOORD.xy, 4.0)); if (fract((c.x * 5.0 + c.y * 3.0) / 16.0 + 0.03) < thin) discard; }
	vec3 n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX))); NORMAL = dot(n, VIEW) < 0.0 ? -n : n;
	ALBEDO = tint; EMISSION = tint * glow * 1.5; ROUGHNESS = 0.85; SPECULAR = 0.2;
}
