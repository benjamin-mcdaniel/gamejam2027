shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Each tuft brings its own color. UV.y is how far up the blade, UV.x is 1 on seeds.
varying vec3 tint;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float t = UV.y;
	VERTEX.x += t * t * 0.16 * sin(TIME * 1.7 + o.x * 0.25 + o.z * 0.3);
	vec3 c = INSTANCE_CUSTOM.rgb * INSTANCE_CUSTOM.rgb;
	tint = mix(c * mix(0.50, 1.55, t), mix(c, vec3(0.50, 0.36, 0.15), 0.75), step(0.5, UV.x));
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() { ALBEDO = tint; ROUGHNESS = 1.0; SPECULAR = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
