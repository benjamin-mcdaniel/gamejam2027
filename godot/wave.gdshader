shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
varying vec4 tint;
void vertex() { tint = INSTANCE_CUSTOM; }
void fragment() { float edge = pow(UV.y, 2.5), ends = pow(sin(UV.x * PI), 0.8); ALBEDO = (tint.rgb * 1.6 * edge + vec3(1.0) * pow(UV.y, 14.0) + tint.rgb * 0.18 * UV.y) * ends * sqrt(tint.a); }
