shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A breath of light: a flat card that turns to you, soft at the sides, gone at the top.
uniform vec3 tone : source_color = vec3(1.0, 0.8, 0.45);
uniform float strength = 0.35;
void vertex() { vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z)); float wide = length(MODEL_MATRIX[0].xyz); VERTEX = (inverse(MODEL_MATRIX) * vec4(MODEL_MATRIX[3].xyz + right * VERTEX.x * wide + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0), 1.0)).xyz; }
void fragment() { float x = UV.x * 2.0 - 1.0, up = 1.0 - UV.y; ALBEDO = tone * strength * exp(-x * x * 7.0) * (1.0 - x * x) * smoothstep(0.0, 0.06, up) * pow(1.0 - up, 1.7) * (0.85 + 0.15 * sin(TIME * 1.8)); }
