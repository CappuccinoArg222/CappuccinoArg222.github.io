shader_type spatial; render_mode unshaded, cull_back;
uniform sampler2D t : source_color, filter_linear_mipmap; varying vec2 u; varying vec3 c;
void vertex() { int i = int(INSTANCE_CUSTOM.x + .5); u = (UV + vec2(float(i % 10), float(i / 10))) / 10.0; c = COLOR.rgb; }
void fragment() { vec2 x = dFdx(u) * .25; vec2 y = dFdy(u) * .25; ALBEDO = (texture(t, u + x + y).rgb + texture(t, u + x - y).rgb + texture(t, u - x + y).rgb + texture(t, u - x - y).rgb) * .25 * c; } // la textura no tiene mipmaps
