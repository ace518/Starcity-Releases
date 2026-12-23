shader_type spatial;
render_mode unshaded,blend_add,cull_front,depth_draw_never,shadows_disabled,fog_disabled;
varying vec3 sector;
uniform float surge=0.;
uniform float field=1.;
vec2 grid(vec2 uv){
    vec2 grid_size=vec2(1.,1.73205);
    vec2 a=mod(uv,grid_size)-grid_size*.5;
    vec2 b=mod(uv-grid_size*.5,grid_size)-grid_size*.5;
    return dot(a,a)<dot(b,b)?a:b;
}
void vertex(){ sector=normalize(VERTEX); }
void fragment(){
    vec3 d=normalize(sector);
    vec2 u=vec2(atan(d.x,d.z)*42.0169,asin(clamp(d.y,-1.,1.))*28.);
    vec2 g=grid(u);
    float edge=max(abs(g.x),dot(abs(g),vec2(.5,.8660254)));
    float mask=smoothstep(.481,.497,edge);
    float beam=pow(max(0.,cos(16.*d.y+1.25*sin(d.x*6.)-TIME*.45)),30.);
    float k=.045+pow(1.-abs(sin(TIME*.11+dot(u-g,vec2(.135,.142)))),3.)*.17+.15*beam;
    float haze=pow(max(0.,1.-abs(d.y)),15.);
    // lit curved rim: strongest where the dome turns away from the eye, the middle stays clear
    float rim=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),3.);
    ALBEDO=vec3(.095,.64,1.)*(k*mask*1.55+.09*beam+.075*haze+surge*(.17+mask*.6))+vec3(.3,.75,1.)*rim*(.16+.5*mask);
    ALPHA=(CAMERA_POSITION_WORLD.y>150.0 ? .30:.69)*smoothstep(-.04,.035,d.y)*field;
}
