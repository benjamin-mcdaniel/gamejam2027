shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
varying float back; varying float gold;
void vertex() { VERTEX.x += sin(TIME * 9.0 + INSTANCE_CUSTOM.r * 6.28 - VERTEX.z * 6.0) * 0.07 * (0.5 - VERTEX.z); back = VERTEX.y; gold = INSTANCE_CUSTOM.g; }
void fragment() { ALBEDO = mix(mix(vec3(0.62, 0.70, 0.68), vec3(0.95, 0.40, 0.10), gold), mix(vec3(0.10, 0.17, 0.18), vec3(0.62, 0.17, 0.04), gold), smoothstep(-0.03, 0.07, back)); ALPHA = 0.98; }
