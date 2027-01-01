shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
varying vec3 w; varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float top = clamp(n.y * 0.5 + 0.5, 0.0, 1.0); float sun = max(dot(n, normalize(vec3(-0.47, 0.44, -0.76))), 0.0);
	vec3 c = mix(vec3(0.62, 0.66, 0.76), vec3(0.96, 0.95, 0.94), top) + vec3(0.20, 0.13, 0.04) * sun;
	ALBEDO = mix(c, vec3(0.80, 0.80, 0.82), smoothstep(250.0, 700.0, length(w.xz)) * 0.7);
}
