shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert_wrap;
// A puff that always faces you. Strength above 1 is a leaf: small, sharp, turning.
varying vec4 tone;
void vertex() {
	tone = INSTANCE_CUSTOM; float size = length(MODEL_MATRIX[0].xyz), a = TIME * 4.0 * step(1.0, tone.a) + float(INSTANCE_ID); vec2 v = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy; if (tone.a > 1.0) v.y *= 0.5;
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(0, 0, 0, 1)).xyz + vec3(v * size, 0.0), 1.0); NORMAL = vec3(0, 1, 0);
}
void fragment() { float d = length(UV * 2.0 - 1.0); ALBEDO = tone.rgb; ROUGHNESS = 1.0; SPECULAR = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); ALPHA = tone.a > 1.0 ? step(d, 0.8) : tone.a * 0.55 * pow(max(0.0, 1.0 - d), 1.3); }
