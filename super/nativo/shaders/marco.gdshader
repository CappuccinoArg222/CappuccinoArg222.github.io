shader_type spatial; render_mode unshaded, cull_back;
varying vec3 n;
void vertex() { n = NORMAL; }
void fragment() { ALBEDO = vec3(.37, .29, .19) * (.7 + .3 * n.y + .15 * n.z); }
