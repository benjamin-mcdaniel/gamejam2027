shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
varying vec3 tint;
vec3 swing(vec3 v, float pivot, float a) { float c = cos(a), s = sin(a); v.y -= pivot; v.yz = vec2(c * v.y - s * v.z, s * v.y + c * v.z); v.y += pivot; return v; }
void vertex() {
	float run = INSTANCE_CUSTOM.x, hit = INSTANCE_CUSTOM.z, t = TIME * 10.0 + INSTANCE_CUSTOM.y * 6.28, part = UV.x;
	float a = sin(t) * 0.75 * run;
	if (part > 0.5 && part < 1.5) VERTEX = swing(VERTEX, 0.84, a);
	else if (part > 1.5 && part < 2.5) VERTEX = swing(VERTEX, 0.84, -a);
	else if (part > 2.5 && part < 3.5) VERTEX = swing(VERTEX, 1.45, -a * 0.8);
	else if (part > 3.5) VERTEX = swing(VERTEX, 1.45, -0.5 + (1.0 - run) * sin(t * 0.7) * 0.8 + a * 0.4);
	VERTEX.y += abs(cos(t)) * 0.06 * run;
	if (hit > 0.5) VERTEX = swing(VERTEX, 0.9, t * 0.9);
	if (hit > 0.5) NORMAL = normalize(NORMAL);
	tint = pow(vec3(UV.y, UV2.x, UV2.y), vec3(2.2)) * (0.8 + 0.4 * INSTANCE_CUSTOM.y);
}
void fragment() { ALBEDO = tint; ROUGHNESS = 0.9; SPECULAR = 0.15; if (!FRONT_FACING) NORMAL = -NORMAL; }
