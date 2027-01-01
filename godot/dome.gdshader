shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float fade = 1.0;
void fragment() { float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0); ALBEDO = mix(vec3(0.3, 0.9, 1.0), vec3(1.0, 0.85, 0.5), fade) * (f * 1.1 + 0.07) * fade * fade; }
