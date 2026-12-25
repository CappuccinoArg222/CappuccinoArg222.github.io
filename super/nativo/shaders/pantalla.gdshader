shader_type spatial; render_mode unshaded, cull_back;
uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic; uniform vec2 px = vec2(1280.0, 800.0);
void fragment() { vec3 c = texture(t, UV).rgb; vec2 q = UV - .5; c *= 1.0 - dot(q, q) * .55; float l = fwidth(UV.y * px.y); c *= 1.0 - .13 * (1.0 - smoothstep(.4, 1.2, l)) * step(.5, fract(UV.y * px.y * .25)); ALBEDO = c; }
