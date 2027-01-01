shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
varying vec3 tint;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float t = UV.y, n = fract(sin(dot(o.xz, vec2(12.9, 78.2))) * 43758.5);
	VERTEX.x += t * 0.14 * sin(TIME * 1.7 + o.x * 0.25 + o.z * 0.3);
	tint = mix(vec3(0.075, 0.115, 0.032), vec3(0.20, 0.19, 0.055), n) * mix(0.95, 1.7, t);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() { ALBEDO = tint; ROUGHNESS = 1.0; SPECULAR = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
