shader_type spatial;
render_mode diffuse_lambert_wrap;
#include "res://melt.gdshaderinc"
// UV.x says leaf or bark. Leaves take the plant's own color; bark carries its color in the other slots.
varying vec3 tint;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float high = max(0.0, VERTEX.y - 2.5) * 0.012;
	VERTEX.x += high * sin(TIME * 0.9 + o.x * 0.2 + o.z * 0.13 + VERTEX.y * 0.3);
	VERTEX.y += UV.x * 0.03 * sin(TIME * 1.9 + VERTEX.x * 2.0 + INSTANCE_CUSTOM.a * 6.28);
	tint = pow(mix(vec3(UV.y, UV2), INSTANCE_CUSTOM.rgb * UV.y, step(0.5, UV.x)), vec3(2.0)) * 1.25;
}
void fragment() {
	if (!IN_SHADOW_PASS && melted(VERTEX, VIEW_MATRIX, FRAGCOORD.xy)) discard;
	 ALBEDO = tint; ROUGHNESS = 1.0; SPECULAR = 0.05; }
