shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 palette[24];
varying vec4 lamp;
void vertex(){
    lamp=palette[int(UV.x+0.5)];
}
void fragment(){
    ALBEDO=lamp.rgb*0.28;
    ROUGHNESS=0.22;
    EMISSION=lamp.rgb*lamp.a;
}
