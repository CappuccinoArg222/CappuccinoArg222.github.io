shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D t : source_color, filter_linear_mipmap; uniform float fuerza = 1.0;
void fragment() { vec4 c = texture(t, UV); ALBEDO = c.rgb; ALPHA = c.a * fuerza; }
