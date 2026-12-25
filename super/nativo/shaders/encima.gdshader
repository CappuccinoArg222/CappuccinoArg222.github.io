shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled;
uniform vec4 c = vec4(1.0);
void fragment() { ALBEDO = c.rgb; ALPHA = c.a; }
