shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Free models by Quaternius. Leaf cards take the plant's own color, everything else its painted texture.
#include "res://melt.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float leaf = 0.0;      // 1: the texture is only a cut-out.
uniform float cut = 0.0;       // 1: see-through where the texture is empty.
uniform float wind = 0.0;
uniform float soft = 0.0;      // 1: lit like the ground below, for grass and flowers.
uniform vec3 wash : source_color = vec3(1.0);
global uniform float snow_at;
varying vec3 tint; varying float shade; varying float cold;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; cold = smoothstep(snow_at - 3.0, snow_at + 5.0, o.y) * step(0.01, INSTANCE_CUSTOM.a); float high = UV2.y * UV2.y;
	VERTEX.x += wind * high * sin(TIME * 1.6 + o.x * 0.25 + o.z * 0.3) + leaf * 0.05 * sin(TIME * 1.9 + VERTEX.y * 2.0 + VERTEX.x);
	tint = mix(vec3(1.0), pow(INSTANCE_CUSTOM.rgb, vec3(1.8)) * 1.75, leaf);
	shade = mix(1.0, mix(0.60, 1.0, UV2.x) * mix(0.72, 1.15, UV2.y), leaf);
	shade *= mix(1.0, mix(0.55, 1.15, UV2.y), soft);
	if (soft > 0.5) NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	// Trunks are see-through from inside.
	if (cut < 0.5 && !FRONT_FACING) discard;
	if (!IN_SHADOW_PASS && melted(VERTEX, VIEW_MATRIX, FRAGCOORD.xy)) discard;
	vec4 t = texture(tex, UV);
	if (cut > 0.5 && t.a < 0.42) discard;
	ALBEDO = mix(t.rgb * wash, vec3(1.0), leaf) * tint * shade; ROUGHNESS = 1.0; SPECULAR = 0.04;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	// Snow lies on whatever faces up.
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y; ALBEDO = mix(ALBEDO, vec3(0.62, 0.69, 0.82), cold * smoothstep(leaf > 0.5 ? -0.1 : 0.35, 0.75, up) * 0.95);
}
