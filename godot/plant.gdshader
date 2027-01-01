shader_type spatial;
render_mode diffuse_lambert_wrap;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = max(0.0, VERTEX.y - 2.5) * 0.012;
	VERTEX.x += s * sin(TIME * 0.9 + o.x * 0.2 + o.z * 0.13 + VERTEX.y * 0.3);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}
void fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 1.0; SPECULAR = 0.05; }
