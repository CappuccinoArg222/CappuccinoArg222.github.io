shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled;
uniform float a = 0.0;
void fragment() { ALBEDO = vec3(0.0); ALPHA = smoothstep(.3, .62, length(UV * 2.0 - 1.0)) * a * .85; }
