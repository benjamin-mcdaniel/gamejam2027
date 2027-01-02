shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A glowing ball with a tail. The flat card always turns its face to you.
varying vec3 tint; varying vec2 at; varying float len;
void vertex() {
	tint = INSTANCE_CUSTOM.rgb; float size = length(MODEL_MATRIX[2].xyz);
	vec3 head = (MODELVIEW_MATRIX * vec4(0, 0, 0, 1)).xyz; vec3 tail = (MODELVIEW_MATRIX * vec4(0, 0, -2.6, 1)).xyz;
	vec2 a = head.xy - tail.xy * (head.z / min(tail.z, -0.1)); float l = length(a); a = l > 0.001 ? a / l : vec2(0, 1);
	float r = 0.42 * size; len = l / r; at = vec2(UV.x * 2.0 - 1.0, mix(-1.0 - len, 1.0, UV.y));
	POSITION = PROJECTION_MATRIX * vec4(head.xy + vec2(-a.y, a.x) * at.x * r + a * at.y * r, head.z, 1.0);
}
void fragment() {
	float back = clamp(-at.y / max(len, 0.01), 0.0, 1.0); float d = length(vec2(at.x, max(at.y, 0.0) + min(at.y + len, 0.0))) / (1.0 - back * 0.75);
	float glow = pow(max(0.0, 1.0 - d), 2.2) * (1.0 - back); float core = smoothstep(0.42, 0.18, length(at));
	ALBEDO = tint * glow * 2.2 + mix(tint, vec3(1.0), 0.75) * core;
}
