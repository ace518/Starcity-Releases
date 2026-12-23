shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/daylight.gdshaderinc"
uniform sampler2D swell:filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D depth_tex:hint_depth_texture,repeat_disable,filter_nearest;
uniform sampler2D screen_tex:hint_screen_texture,repeat_disable,filter_linear_mipmap;
uniform sampler2D footprints:filter_linear_mipmap,repeat_disable;
uniform float night=0.;
uniform int reflection_steps=0;
varying vec3 world;
varying vec2 tilt;
varying float crest;
vec3 wave(vec2 p,vec2 d,float k,float a,float s) {
    d=normalize(d);
    float phase=dot(d,p)*k-TIME*s;
    return vec3(d*a*k*cos(phase),a*sin(phase));
}
void vertex(){
    // The camera carries a continuous grid from the foam to the horizon.
    // Evaluate phase in world space so the water stays put during a flyby.
    vec2 q=VERTEX.xz*(64./300.);
    vec2 lip=max(abs(q)-vec2(52.),vec2(0.));
    vec2 span=q*(2.38+.00312*q*q)+sign(q)*lip*lip*280.;
    vec2 p=span+CAMERA_POSITION_WORLD.xz;
    VERTEX.xz=p-MODEL_MATRIX[3].xz;
    vec3 w=wave(p,vec2(.99,.35),.195,.165,1.38)+wave(p,vec2(-.73,.98),.137,.095,1.16)+wave(p,vec2(.2,1.),.087,.191,.925)+wave(p,vec2(.45,.75),.24,.065,1.535);
    w*=1.-smoothstep(127.,317.,length(vec3(span,CAMERA_POSITION_WORLD.y+7.4)));
    VERTEX.y+=w.z;
    tilt=w.xy; crest=w.z;
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    if(length(world.xz-vec2(63.,0.))<3.56){discard;}
    // Two crossed wind fields break up the long ocean fetch. The coarse
    // swell is projected on a different basis from the short capillaries.
    float view_d=-VERTEX.z;
    float fine_w=1.-.67*smoothstep(35.,330.,view_d);
    float broad_w=1.+.34*smoothstep(60.,644.,view_d);
    vec2 uv=world.xz;
    float t=TIME*.059;
    mat2 turn=mat2(vec2(.819,.574),vec2(-.574,.819));
    mat2 crosswind=mat2(vec2(.941,-.338),vec2(.338,.941));
    vec3 weather=texture(swell,turn*uv*.00137+vec2(.011,-.007)*t).rgb;
    vec2 reach=crosswind*uv+(weather.rg-.5)*56.;
    vec3 macro=texture(swell,reach*.00871+vec2(.09,-.08)*t).rgb;
    uv+=((macro.xy-.5)*4.31+(weather.xy-.5)*13.7);
    vec3 a=texture(swell,uv*.039+vec2(t*.4,-t*.6)).rgb;
    vec3 b=texture(swell,crosswind*uv.yx*.118-vec2(t*.18,t*.25)).grb;
    vec3 c=texture(swell,turn*uv*.51+vec2(-t*.43,t*.24)).rgb;
    float wind=mix(.66,1.29,smoothstep(.22,.79,weather.b));
    vec2 slopes=tilt*.81+((a.xy-.5)*.651*broad_w+(b.xy-.5)*.463*fine_w+(c.xy-.5)*.361*fine_w+(macro.xy-.5)*.37*broad_w)*wind;
    slopes+=(weather.rg-.5)*.124;
    vec3 n=normalize(vec3(-slopes.x,1.,-slopes.y));
    NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
    float distance_view=view_d;
    float raw=texture(depth_tex,SCREEN_UV).x;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    float raw_z=raw*2.-1.;
#else
    float raw_z=raw;
#endif
    vec4 floor_pt=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw_z,1.);
    float deep=max(0.,-floor_pt.z/max(.000001,floor_pt.w)-distance_view);
    float eo=smoothstep(0.,1.6,deep);
    vec2 refract_at=SCREEN_UV+NORMAL.xy*.017*eo;
    float new_raw=texture(depth_tex,refract_at).x;
    vec3 under=textureLod(screen_tex,new_raw>FRAGCOORD.z?SCREEN_UV:refract_at,.5).rgb;
    float froth=(1.-smoothstep(.0,1.6,deep))*.82+smoothstep(.32,.65,crest)*.34;
    float foam=smoothstep(.74,1.,froth+a.b*.56+b.b*.21);
    float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    float pattern=clamp(.201+.25*crest+.212*(macro.b-.5)+.237*(a.b-.5)+.066*(weather.b-.5),.0,1.);
    ALBEDO=mix(mix(vec3(.001,.006,.017),vec3(.004,.052,.087),pattern),vec3(.7,.87,.91),foam);
    EMISSION=clamp(under,vec3(0.),vec3(3.))*vec3(.41,.73,.81)*exp(-.317*deep)*(1.-foam)*(1.-f);
    // Far water and the rim of the sea plane melt into the sky haze (same colour as horizon.gdshader),
    // so there is no razor line. Night uses a dark haze. Colour fade only: no extra screen copy.
    float rim=smoothstep(7250.,30400.,max(abs(world.x),abs(world.z-24.)));
    float hz=clamp(smoothstep(832.,7150.,view_d)*.184+rim,0.,1.);
    vec3 haze=vec3(.282,.425,.614)*(1.-night*.93);
    EMISSION=mix(EMISSION,haze*.86,hz);
    ALBEDO*=1.-rim*.93;
    if(night>.01) {
        vec2 glare=textureLod(footprints,(world.xz+slopes*4.5)/1664.+.5,1.45).rg;
        EMISSION+=(vec3(.36,.16,.066)*glare.x+vec3(.07,.19,.41)*glare.y)*(.35+.52*a.b+.74*b.b)*night;
        EMISSION+=vec3(.0057,.0129,.028)*night*(.51+.31*b.g+.37*a.r);
        // Narrow, broken lunar glitter on the wave normals.
        vec3 lunar=normalize(vec3(-.712,.336,.347));
        vec3 r=reflect(normalize(world-CAMERA_POSITION_WORLD),n);
        float s=max(0.,dot(lunar,r));
        EMISSION+=vec3(.49,.75,1.)*(pow(s,290.)*1.89+pow(s,18.)*.032)*night;
    }
    // Day only: a restrained silver lobe at the real sun azimuth (same sun as atlantic.gd set_evening).
    // Asymmetric: the slopes facing the sun catch more. Math only, no extra texture taps.
    vec3 sun_to=normalize(vec3(-.712,mix(.612,.336,night),.347));
    vec3 to_eye=normalize(CAMERA_POSITION_WORLD-world);
    float gs=max(0.,dot(reflect(-to_eye,n),sun_to));
    float sun_side=.62+.38*clamp(dot(-slopes,sun_to.xz)*4.,0.,1.);
    float glint=(pow(gs,380.)*1.1+pow(gs,26.)*.03)*sun_side*(1.-night)*(1.-foam)*(.35+.65*f);
    EMISSION+=vec3(.86,.93,1.)*glint;
    // The opaque scene is already available for refraction. March a
    // reflected ray through its depth buffer. A miss retains the sky.
    float returned=0.;
    if (reflection_steps>0 && CAMERA_POSITION_WORLD.y > -7.36 && dot(world.xz,world.xz)<1188100. && foam<.7) {
        vec3 mean_n=normalize(vec3(-slopes.x*.172,1.,-slopes.y*.172));
        vec3 dir=reflect(normalize(world-CAMERA_POSITION_WORLD),mean_n);
        if (dir.y>.004) {
            vec3 vdir=mat3(VIEW_MATRIX)*dir;
            vec4 clip=PROJECTION_MATRIX*vec4(VERTEX,1.);
            vec4 delta=PROJECTION_MATRIX*vec4(vdir,0.);
            float reach=clamp(view_d*.084,1.39,16.);
            float ratio=(reflection_steps>8 ? 1.53 : 1.924);
            for(int i=0;i<reflection_steps;i++) {
                vec4 pt=clip+delta*reach;
                vec2 at=pt.xy*(.5/max(.01,pt.w))+.5;
                if(pt.w<=0. || max(abs(at.x-.5),abs(at.y-.5))>.498) break;
                float z=textureLod(depth_tex,at,0.).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
                z=z*2.-1.;
#endif
                float solid=1./max(.000001,INV_PROJECTION_MATRIX[2].w*z+INV_PROJECTION_MATRIX[3].w);
                float depth_gap=pt.w-solid;
                if(depth_gap>.0 && depth_gap<reach*.73+1.31) {
                    vec2 clear=min(at,1.-at);
                    float edge=smoothstep(.006,.084,min(clear.x,clear.y));
                    float blur=1.23+1.72*smoothstep(8.,167.,reach);
                    vec3 colour=textureLod(screen_tex,at,blur).rgb;
                    returned=edge*(1.-foam)*(1.-smoothstep(490.,858.,reach));
                    float weight=returned*clamp(.237+f*.792,.22,.753);
                    ALBEDO*=1.-weight;
                    EMISSION=EMISSION*(1.-weight)+min(colour,vec3(2.1))*vec3(.64,.76,.85)*weight*.72;
                    break;
                }
                reach=reach*ratio+2.2;
                if(reach>864.)break;
            }
        }
    }
    float shadow=city_shadow(world,vec3(0.,1.,0.),CAMERA_POSITION_WORLD);
    AO=1.-shadow*.57;
    AO_LIGHT_AFFECT=.89;
    ALBEDO*=1.-shadow*.45;
    EMISSION*=1.-shadow*.626;
    ROUGHNESS=.122+foam*.49+smoothstep(75.,638.,distance_view)*.153;
    METALLIC=.016;
    SPECULAR=.408*(1.-.84*hz)*(1.-.78*returned);
    ALPHA=.998;
    if(CAMERA_POSITION_WORLD.y < -7.35) {
        NORMAL=-NORMAL;
        ALBEDO=vec3(.008,.14,.24);
        EMISSION=vec3(.018,.19,.28)*(.66+.53*a.b+.4*b.b)*(1.-night*.71);
        METALLIC=.04;
        ROUGHNESS=.46;
    }
}
