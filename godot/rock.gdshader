shader_type spatial;
render_mode diffuse_lambert_wrap;
#include "res://melt.gdshaderinc"
varying vec3 tint; varying vec3 up; varying vec3 w; varying float base;
void vertex() { tint = vec3(UV.y, UV2) * (0.88 + 0.24 * INSTANCE_CUSTOM.a); up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (!IN_SHADOW_PASS && melted(VERTEX, VIEW_MATRIX, FRAGCOORD.xy)) discard;
	
	float y = normalize(up).y; float patchy = sin(w.x * 1.3) * sin(w.z * 1.1 + w.x * 0.4) * 0.12;
	vec3 c = mix(tint * 0.74, tint * vec3(1.04, 1.02, 0.98), y * 0.5 + 0.5);
	c = mix(c, vec3(0.36, 0.43, 0.22), smoothstep(0.74, 0.90, y + patchy) * 0.85);
	ALBEDO = pow(c, vec3(2.0)) * 1.15; ROUGHNESS = 1.0; SPECULAR = 0.08;
}
