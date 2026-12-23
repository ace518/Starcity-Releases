shader_type sky;
uniform sampler2D radiance_map:filter_linear_mipmap, repeat_enable;
uniform float night=0.0;

// Stable sky-space point sources, independent of the viewport and of camera travel.
vec3 random_cell(vec3 p) {
    vec3 a=fract(p*vec3(.1031,.1030,.0973));
    a+=dot(a,a.yxz+33.33);
    return fract((a.xxy+a.yxx)*a.zyx);
}
vec3 stars(vec3 dir,float grid_size) {
    vec3 p=dir*grid_size;
    vec3 h=random_cell(floor(p));
    vec3 r=fract(p)-(.21+.58*h.yzx);
    float power=pow(h.x,12.0);
    float radiance=exp(-dot(r,r)*mix(139.,47.,power))*power;
    return mix(vec3(.51,.73,1.),vec3(1.,.81,.59),h.y)*radiance;
}
void sky() {
    vec3 v=normalize(EYEDIR);
    float u=atan(v.x,-v.z)/TAU+.922;
    float y=acos(clamp(v.y,-1.,1.))/PI;
    float vy=min(y,.496);
    vec3 c=texture(radiance_map,vec2(u,vy)).rgb;
    c=clamp(c,vec3(0.),vec3(12.))*vec3(.87,.98,1.1)*1.06;
    vec3 haze=mix(vec3(.282,.425,.614),vec3(1.4,1.27,1.01),pow(max(dot(v,normalize(vec3(-.76,.25,.38))),0.),8.));
    c=mix(haze,c,smoothstep(-.007,.092,v.y));
    // Below the horizon the sea colour melts into the haze over a short band (same haze as ocean.gdshader),
    // so the rim of the sea has no razor edge. Night keeps its dark sea colour.
    vec3 sea=mix(vec3(.036,.128,.18),vec3(.282,.425,.614)*(1.-night*.93),smoothstep(-.09,-.002,v.y));
    c=mix(sea,c,smoothstep(-.11,-.008,v.y));
    if(night>0.0) {
        vec3 moon=normalize(vec3(-.712,.336,.347));
        float radius=length(v-moon);
        float veil=clamp(dot(c,vec3(.31,.39,.10))-.29,0.,1.);
        float edge=exp(-abs(v.y)*7.);
        vec3 blue=vec3(.0014,.0041,.014)+vec3(.011,.024,.057)*edge;
        blue+=vec3(.012,.023,.043)*veil*(.34+exp(-radius*5.));
        if(!AT_CUBEMAP_PASS) {
            blue+=smoothstep(.015,.24,v.y)*(1.-veil*.88)*(stars(v,62.)*1.81+stars(v,103.)*.45);
        }
        float lunar=1.-smoothstep(.0153,.0166,radius);
        vec3 m=texture(radiance_map,(v.xz-moon.xz)*4.91+vec2(.34,.231)).rgb;
        blue+=vec3(.55,.74,1.)*(.062*exp(-radius*6.)+.42*exp(-radius*73.)+lunar*(2.1+.82*m));
        blue*=smoothstep(-.16,-.014,v.y);
        float dusk=sin(night*PI);
        c=mix(c,blue,1.-pow(1.-night,2.15));
        c+=vec3(.33,.085,.018)*exp(-abs(v.y-.013)*19.)*dusk*dusk;
    }
    COLOR=c;
}
