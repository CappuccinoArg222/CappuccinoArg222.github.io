shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D t : source_color, filter_linear_mipmap; varying float al; varying vec3 vc; // humo, polvo y fogonazos: mira siempre a la cámara
void vertex() { al = INSTANCE_CUSTOM.x; vc = COLOR.rgb; }
void fragment() { float k = texture(t, UV).a; ALBEDO = sal_(vc * (max(vc.r, vc.g) > 1.0 ? 1.0 : mix(mix(.75, .28, ambiente.y), .32, modo.x))); ALPHA = k * al; }
