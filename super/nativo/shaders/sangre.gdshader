shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D t : filter_linear_mipmap; varying vec3 vw; varying vec2 u; varying float seca; // INSTANCE_CUSTOM: mancha 0 a 3, cuánto se secó, opacidad
void vertex() { float k = floor(INSTANCE_CUSTOM.x + .5); u = (UV * .96 + .02 + vec2(mod(k, 2.0), floor(k / 2.0))) * .5; seca = INSTANCE_CUSTOM.y; vw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; COLOR.a = INSTANCE_CUSTOM.z; }
void fragment() { vec4 c = texture(t, u); vec3 a = mix(vec3(.17, .005, .004), vec3(.055, .010, .007), seca) * (.65 + c.r * .7) * COLOR.rgb; ALBEDO = sal_(alumbraG(a, vw, vec3(0.0, 1.0, 0.0), mix(.95, .3, seca), 0.0, CAMERA_POSITION_WORLD)); ALPHA = smoothstep(.12, .5, c.a) * COLOR.a; }
