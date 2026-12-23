shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint:source_color=vec3(.2,.85,1.);
uniform float flux=1.;
uniform float mode=0.;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
    float t=TIME;
    float wall=pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),1.7);
    float ray=pow(.5+.5*sin(UV.x*251.+sin(UV.x*113.-t)+t*.33),8.);
    float scan=pow(.5+.5*sin(32.*UV.y+TIME*2.7),22.);
    float k=(.11+wall*.52+ray*.22+scan*.15)*smoothstep(0.,.12,UV.y)*(1.-smoothstep(.6,1.,UV.y));
    if(mode>0.5) k=(.15+ray*.8+scan*.17+wall*.4)*(.82+.18*cos(t*4.+UV.y*7.))*(1.-smoothstep(.71,1.,1.-UV.y));
    ALBEDO=tint*flux;
    ALPHA=k;
}
