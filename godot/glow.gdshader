shader_type spatial;
render_mode unshaded, shadows_disabled;
// Things that shine by themselves, with a little light and dark on their faces.
varying vec3 tint;
void vertex() { tint = pow(vec3(UV.y, UV2), vec3(2.0)) * (0.75 + 0.55 * max(0.0, dot(normalize(NORMAL), normalize(vec3(0.5, 0.7, 0.3))))); }
void fragment() { ALBEDO = tint * 1.15; }
