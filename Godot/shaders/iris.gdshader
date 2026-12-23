shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D water:filter_linear_mipmap,repeat_enable;
uniform float iris:hint_range(0.,1.)=1.;
uniform float burst=0.;

void vertex(){
    vec2 q=UV*2.-1.;
    float r=length(q);
    float front=1.-smoothstep(.15,.95,r);
    float swell=textureLod(water,q*.24+vec2(TIME*.019,-TIME*.026),2.).b-.5;
    VERTEX.z+=front*(burst*(2.73+.24*sin(29.*r-TIME*18.+swell*3.)+.45*swell)+.021*sin(r*42.-TIME*3.));
}
void fragment(){
    vec2 q=UV*2.-1.;
    float r=length(q);
    if(r>iris)discard;
    // Advect the wave front with two crossing swells. The crests break into
    // short silver arcs near the bright centre and die away at the rim.
    vec3 a=texture(water,q*vec2(.124,.176)+TIME*vec2(.014,-.021)).rgb-.5;
    vec3 b=texture(water,q.yx*vec2(.31,.22)+TIME*vec2(.024,.012)+a.rg*.014).grb-.5;
    float phase=r*66.-TIME*4.7+10.1*a.b+3.5*b.b+2.7*a.r+1.15*sin(q.x*11.+TIME*1.7+q.y*6.);
    float crest=.5+.5*cos(phase+.91*sin(r*39.+TIME*1.56+a.g*4.));
    float slope=.65*a.g+.47*b.g+.28*a.r;
    float hot=exp(-6.6*r*r);
    float falloff=1.-smoothstep(.46,1.05,r);
    float band=crest*.058+.09*slope+.038*b.r;
    float shine=smoothstep(.92,1.15,crest+1.22*slope+.083*hot-.16*r);
    vec3 blue=mix(vec3(.003,.017,.049),vec3(.009,.077,.237),falloff);
    blue+=vec3(.14,.46,.86)*(band+.59*hot+.24*burst);
    blue+=vec3(.67,1.21,1.73)*shine*(.15+.54*falloff+1.53*hot+burst);
    blue+=vec3(.32,.74,1.4)*(1.-smoothstep(.0,.065,iris-r))*(1.-smoothstep(.92,1.,iris));
    blue+=vec3(.38,1.19,2.22)*hot*hot*(.46+crest*.21);
    ALBEDO=max(vec3(.003,.009,.03),blue);
}
