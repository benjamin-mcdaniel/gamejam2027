shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
varying vec3 tint;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	VERTEX.x += VERTEX.y * 0.22 * sin(TIME * 1.8 + o.x * 0.3 + o.z * 0.3);
	tint = pow(mix(vec3(UV.y, UV2), INSTANCE_CUSTOM.rgb * UV.y, step(0.5, UV.x)), vec3(1.9));
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() { ALBEDO = tint; ROUGHNESS = 1.0; SPECULAR = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
