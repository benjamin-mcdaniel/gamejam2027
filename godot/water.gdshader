shader_type spatial;
render_mode cull_disabled, depth_draw_always;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
varying vec3 w;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(w.x * 0.55 + TIME * 1.1) * 0.05 + sin(w.z * 0.7 - TIME * 0.9 + w.x * 0.2) * 0.05;
}
void fragment() {
	vec3 flat_normal = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	if (dot(flat_normal, VIEW) < 0.0) flat_normal = -flat_normal;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).r * 2.0 - 1.0, 1.0);
	float deep = max(0.0, VERTEX.z - behind.z / behind.w);
	float near_by = 1.0 - smoothstep(25.0, 60.0, -VERTEX.z);
	float edge = near_by * (1.0 - smoothstep(0.0, 0.55 + 0.2 * sin(TIME * 1.3 + w.x * 0.8 + w.z), deep));
	float f = pow(1.0 - max(dot(flat_normal, VIEW), 0.0), 3.0);
	ALBEDO = mix(mix(vec3(0.10, 0.34, 0.36), vec3(0.03, 0.13, 0.20), smoothstep(0.3, 7.0, deep)), vec3(0.42, 0.47, 0.52), f * 0.7);
	ALBEDO = mix(ALBEDO, vec3(0.9, 0.93, 0.9), edge * 0.75);
	ALPHA = clamp(smoothstep(0.0, 2.6, deep) * 0.5 + 0.46 + edge * 0.4 + f * 0.3, 0.0, 0.97);
	NORMAL = flat_normal; ROUGHNESS = 0.35; SPECULAR = 0.3;
}
