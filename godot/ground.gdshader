shader_type spatial;
// The same colored ground, with turf, dirt or stone grain on top.
uniform sampler2D turf : filter_linear_mipmap, repeat_enable; uniform sampler2D dirt : filter_linear_mipmap, repeat_enable; uniform sampler2D stone : filter_linear_mipmap, repeat_enable;
varying vec3 w; varying vec3 up;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = NORMAL; }
#define grain(s, p) (texture(s, p).r * 0.62 + texture(s, (p).yx * 0.23).r * 0.38)
void fragment() {
	vec3 c = COLOR.rgb; float steep = smoothstep(0.86, 0.72, up.y); float green = smoothstep(-0.01, 0.05, c.g - c.r);
	float flat_ = mix(grain(dirt, w.xz * 0.16), grain(turf, w.xz * 0.20), green); float wall = mix(grain(stone, w.zy * 0.10), grain(stone, w.xy * 0.10), step(abs(up.x), abs(up.z)));
	float g = mix(flat_, wall, steep); ALBEDO = c * mix(0.45, 1.55, g); ROUGHNESS = 1.0; SPECULAR = 0.06;
}
