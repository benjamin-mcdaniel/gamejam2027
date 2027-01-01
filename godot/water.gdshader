shader_type spatial;
render_mode cull_disabled, depth_draw_always;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
varying vec3 w;
float bump(vec2 p) { return sin(p.x * 0.9 + sin(p.y * 0.7)) * sin(p.y * 1.1 + sin(p.x * 0.5)); }
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// The whole lake breathes a little, so the waterline climbs and leaves the sand.
	VERTEX.y += sin(TIME * 0.8) * 0.10 + sin(w.x * 0.55 + TIME * 1.1) * 0.06 + sin(w.z * 0.7 - TIME * 0.9 + w.x * 0.2) * 0.06;
}
void fragment() {
	vec3 flat_normal = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	if (dot(flat_normal, VIEW) < 0.0) flat_normal = -flat_normal;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).r * 2.0 - 1.0, 1.0);
	behind /= behind.w;
	float through = max(0.0, VERTEX.z - behind.z);
	float deep = max(0.0, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y - (INV_VIEW_MATRIX * vec4(behind.xyz, 1.0)).y);
	// Three lines of foam roll in over the shallows and fade as they reach the sand.
	float roll = fract(deep * 1.05 + TIME * 0.17 + bump(w.xz * 0.35) * 0.18);
	float band = smoothstep(0.78, 0.90, roll) * (1.0 - smoothstep(0.94, 1.0, roll)) * smoothstep(2.3, 0.5, deep) * step(0.35, 0.72 + bump(w.xz * 1.3 + TIME * 0.2) * 0.6);
	float lip = 1.0 - smoothstep(0.05, 0.16 + 0.05 * bump(w.xz * 2.0 + TIME * 0.5), deep);
	float foam = clamp(band * 0.8 + lip * 0.85, 0.0, 1.0) * (1.0 - smoothstep(60.0, 110.0, -VERTEX.z));
	float f = pow(1.0 - max(dot(flat_normal, VIEW), 0.0), 3.0);
	ALBEDO = mix(mix(vec3(0.12, 0.38, 0.38), vec3(0.03, 0.13, 0.20), smoothstep(0.2, 4.5, deep)), vec3(0.42, 0.47, 0.52), f * 0.7);
	ALBEDO = mix(ALBEDO, vec3(0.9, 0.93, 0.9), foam);
	ALPHA = clamp(smoothstep(0.0, 2.6, through) * 0.55 + 0.34 + foam * 0.5 + f * 0.3, 0.0, 0.97);
	NORMAL = flat_normal; ROUGHNESS = 0.35; SPECULAR = 0.3;
}
