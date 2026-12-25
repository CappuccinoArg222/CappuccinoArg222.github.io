shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled;
uniform float a = 0.0; uniform float todo = 0.0; uniform float rojo = 0.0; // bordes al moverse, fundido a negro y daño
void fragment() { float r = length(UV * 2.0 - 1.0); float d = smoothstep(.12, .7, r) * rojo; ALBEDO = vec3(.42, .0, .0) * d * (1.0 - todo); ALPHA = max(max(smoothstep(.3, .62, r) * a * .85, d * .75), todo); }
