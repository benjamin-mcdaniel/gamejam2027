shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
// Black in the middle, a burning violet rim.
void fragment() { float r = 1.0 - abs(dot(NORMAL, VIEW)); ALBEDO = vec3(0.01, 0.0, 0.03) + vec3(0.55, 0.28, 1.0) * pow(r, 3.0) * 1.6 + vec3(1.0, 0.85, 1.0) * pow(r, 9.0); }
