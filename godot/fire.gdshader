shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A campfire: two tongues of flame that always face you, and sparks that drift up. UV2.x: 0 flame, 1 inner flame, 2 and more a spark.
varying float what; varying vec2 seat; varying float gone;
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); vec4 h = fract(sin(vec4(0.0, 1.0, 57.0, 58.0) + dot(i, vec2(1.0, 57.0))) * 43758.5); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
void vertex() {
	what = UV2.x; vec3 o = (MODEL_MATRIX * vec4(0, 0, 0, 1)).xyz; seat = o.xz; vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z)); gone = 1.0;
	if (what < 1.5) { float k = what < 0.5 ? 1.0 : 0.62; VERTEX = right * (UV.x - 0.5) * 2.5 * k + vec3(0.0, (1.0 - UV.y) * 2.2 * k + 0.05, 0.0) + normalize(INV_VIEW_MATRIX[2].xyz) * (what * 0.12); }
	else { float t = fract(TIME * (0.35 + fract(what * 0.37) * 0.3) + what * 0.618); gone = 1.0 - t; vec3 c = vec3(sin(what * 9.0 + t * 4.0) * (0.25 + t * 0.5), 0.5 + t * 2.9, cos(what * 7.0 + t * 3.0) * (0.25 + t * 0.5)); VERTEX = c + (right * (UV.x - 0.5) + vec3(0.0, UV.y - 0.5, 0.0)) * 0.065; }
}
void fragment() {
	if (what > 1.5) { ALBEDO = vec3(1.0, 0.55, 0.15) * 1.6; ALPHA = gone * step(length(UV - 0.5), 0.5); }
	else {
		float up = 1.0 - UV.y, t = TIME * 1.7 + dot(seat, vec2(0.7, 1.3)) + what * 5.0; float bend = (n(vec2(up * 3.0 - t * 1.6, t * 0.5)) - 0.5) * up * 0.28; float x = abs(UV.x - 0.5 + bend) * 2.0;
		float lick = n(vec2((UV.x + bend) * 5.0, up * 3.2 - t * 2.1)) * 0.65 + n(vec2((UV.x + bend) * 11.0, up * 6.5 - t * 3.3)) * 0.35;
		float body = smoothstep(0.0, 0.10, up) * (1.0 - smoothstep(0.0, 1.0, x / (0.72 * sqrt(max(0.0, 1.0 - up)) * (0.55 + up * 0.5) + 0.05))); float f = body * 1.5 - (1.0 - lick) * (0.35 + up * 1.15);
		float heat = clamp(f * 1.15 - up * 0.45, 0.0, 1.0); ALBEDO = mix(mix(vec3(0.85, 0.13, 0.02), vec3(1.0, 0.45, 0.05), smoothstep(0.0, 0.45, heat)), vec3(1.0, 0.90, 0.50), smoothstep(0.45, 1.0, heat + what * 0.12)); ALPHA = smoothstep(0.02, 0.22, f) * 0.95;
	}
}
