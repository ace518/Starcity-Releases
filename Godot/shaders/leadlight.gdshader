shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D patina:filter_linear_mipmap,repeat_enable;
uniform vec3 luminous:source_color=vec3(.98,.62,.27);
uniform vec3 base:source_color=vec3(.12,.28,.4);
uniform float intensity=1.;
float line_distance(vec2 p,vec2 a,vec2 b) {
    vec2 q=p-a;
    vec2 v=b-a;
    return length(q-v*clamp(dot(q,v)/dot(v,v),0.,1.));
}
void fragment(){
    vec2 p=vec2(abs(UV.x-.5)*2.,1.-UV.y);
    vec2 f=p*vec2(1.,2.4);
    vec2 noise=texture(patina,UV*1.76).rg;
    float low=.31*f.x+1.427;
    float slope=f.y-low;
    float width=.013;
    float edging=smoothstep(.0,.012,abs(mod(slope+.164,.328)-.164));
    float column=min(abs(f.x-.14),min(abs(f.x-.43),min(abs(f.x-.736),abs(f.x-.839))));
    float shape=min(column,min(abs(slope+.245),min(abs(slope-.181),abs(slope-.564))));
    float bars=min(abs(abs(f.x-.49)-.214)+.0, abs(f.x-.07));
    float gate=step(-.78,slope);
    float arrow=abs(f.y-2.276+.67*f.x);
    shape=min(shape,min(arrow,abs(arrow-.092)));
    float g1=sin(floor(p.x*7.)*9.4+floor(slope*3.5)*6.71);
    float stripe=step(.62,p.x)*step(p.x,.738);
    float copper=smoothstep(.04,.077,slope)*step(slope,.563)+step(arrow,.092)+stripe;
    vec3 pigment=mix(base,luminous,clamp(copper*.91+.21*gate+.18*g1,0.,1.));
    float dist=min(line_distance(f,vec2(.139,2.07),vec2(.43,1.72)),line_distance(f,vec2(.43,1.72),vec2(.14,1.246)));
    shape=min(shape,dist);
    float silk=mix(.73,1.29,noise.x);
    vec3 light=pigment*silk*(.5+.2*g1+smoothstep(.4,1.9,f.y)*.5);
    float frame=smoothstep(width,width+.007,shape)*(.64+.36*edging);
    EMISSION=light*intensity*frame;
    ALBEDO=mix(vec3(.013,.022,.026),pigment*.57,frame);
    ROUGHNESS=.24+.1*noise.y;
    METALLIC=.74-.58*frame;
    SPECULAR=.39;
}
