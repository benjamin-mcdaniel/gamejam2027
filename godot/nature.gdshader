shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Free models by Quaternius. Leaf cards take the plant's own color, everything else its painted texture.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float leaf = 0.0;      // 1: the texture is only a cut-out.
uniform float cut = 0.0;       // 1: see-through where the texture is empty.
uniform float wind = 0.0;
uniform float soft = 0.0;      // 1: lit like the ground below, for grass and flowers.
uniform vec3 wash : source_color = vec3(1.0);
varying vec3 tint; varying float shade;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float high = UV2.y * UV2.y;
	VERTEX.x += wind * high * sin(TIME * 1.6 + o.x * 0.25 + o.z * 0.3) + leaf * 0.05 * sin(TIME * 1.9 + VERTEX.y * 2.0 + VERTEX.x);
	tint = mix(vec3(1.0), pow(INSTANCE_CUSTOM.rgb, vec3(1.8)) * 1.75, leaf);
	shade = mix(1.0, mix(0.60, 1.0, UV2.x) * mix(0.72, 1.15, UV2.y), leaf);
	shade *= mix(1.0, mix(0.55, 1.15, UV2.y), soft);
	if (soft > 0.5) NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	// Trunks are see-through from inside, and leaves right at the camera melt away.
	if (cut < 0.5 && !FRONT_FACING) discard;
	if (-VERTEX.z < 2.4 && fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9, 78.2))) * 43758.5) > (-VERTEX.z - 0.9) / 1.5) discard;
	vec4 t = texture(tex, UV);
	if (cut > 0.5 && t.a < 0.42) discard;
	ALBEDO = mix(t.rgb * wash, vec3(1.0), leaf) * tint * shade; ROUGHNESS = 1.0; SPECULAR = 0.04;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
