shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/daylight.gdshaderinc"
uniform sampler2D base_tex:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fine_tex:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D arm_tex:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 palette[96];
varying vec4 finish_a;
varying vec4 finish_b;
varying vec2 finish_c;
varying vec3 wp;
varying vec3 wn;
void vertex(){
    int code=int(UV.x+0.5);
    finish_a=palette[code];
    finish_b=palette[code+1];
    finish_c=palette[code+2].xy;
    wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 pigment=finish_a.rgb;
    float tiles=finish_a.a;
    float gain=finish_b.x;
    float grain=finish_b.y;
    float gloss=finish_b.z;
    float metal=finish_b.w;
    float relief=finish_c.x;
    float neutral=finish_c.y;
    vec3 n=normalize(wn);
    vec3 w=abs(n);
    vec3 t=vec3(1.,0.,0.);
    vec3 b=vec3(0.,-1.,0.);
    if(w.y>=w.x && w.y>=w.z){b=vec3(0.,0.,1.);}
    else if(w.x>=w.z){t=vec3(0.,0.,1.);}
    vec2 p=vec2(dot(wp,t),dot(wp,b))*tiles;
    vec4 tex=texture(base_tex,p);
    vec3 detail=texture(arm_tex,p).rgb;
    float l=dot(tex.rgb,vec3(.26,.61,.13));
    vec3 col=mix(tex.rgb,vec3(l),neutral)*gain;
    ALBEDO=pigment*mix(vec3(1.),col,grain);
    ROUGHNESS=clamp(gloss*(.56+.78*detail.g),.075,1.);
    float cast=city_shadow(wp,n,CAMERA_POSITION_WORLD);
    AO=mix(1.,detail.r,.75)*(1.-.68*cast);
    AO_LIGHT_AFFECT=.4+.53*cast;
    ALBEDO*=1.-.264*cast;
    ROUGHNESS+=.079*cast;
    METALLIC=metal;
    vec2 slopes=(texture(fine_tex,p).rg*2.0-1.0)*relief;
    vec3 dn=t*slopes.x-b*slopes.y;
    NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n+dn-dot(n,dn)*n),0.)).xyz);
    EMISSION+=shield_light(ALBEDO,wp,n,cast);
}
