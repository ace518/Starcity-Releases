shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/daylight.gdshaderinc"
uniform sampler2D base_tex:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fine_tex:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D arm_tex:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 pigment:source_color=vec3(1.0);
uniform float tiles=0.4;
uniform float gain=1.0;
uniform float grain=0.7;
uniform float gloss=0.5;
uniform float metal=0.0;
uniform float relief=1.0;
uniform float neutral=0.5;
uniform bool submerged=false;
uniform float tower_windows=0.;
// facade-off: 1 restores the CP8 painted rooms; the dark panes, frames and seam lamps stay either way
uniform float painted_rooms=0.;
uniform float deck_finish=0.;
uniform float panel_seams=0.;
uniform sampler2D court_image:source_color,filter_linear,repeat_disable;
uniform float court_weight=0.;
uniform float court_base=.17;
uniform float court_gain=1.;
uniform float court_keep=.55;
varying vec3 wp;
varying vec3 wn;

float rhash(vec2 p){
    vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
    a+=dot(a,a.yzx+33.33);
    return fract((a.x+a.y)*a.z);
}
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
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
    float surface=1.0-smoothstep(-8.2,-6.4,wp.y);
    if(submerged){
        float ray=sin(5.*wp.x+2.0*sin(wp.z*2.5+TIME)+wp.y+TIME*.52)*cos(wp.z*4.+sin(wp.x*3.2+TIME*.73)-TIME*.29);
        float caustic=pow(1.-abs(ray),9.);
        ALBEDO*=mix(vec3(1.),vec3(.22,.67,.79)*(.8+.65*caustic),surface);
        EMISSION=surface*vec3(.003,.027,.034)*(1.+caustic);
    }
    float bay_glass=0.;
    float bay_frame=0.;
    if(tower_windows>.002 && wp.y>26. && abs(n.y)<.35) {
        // Windows sit in glass bays: tall panels of several floors on flat faces only.
        // Each bay has a dark recessed pane and a thin frame; faces without a bay stay armour.
        vec2 local=wp.xz-vec2(0.,-52.);
        float height=wp.y;
        float fade=(1.-smoothstep(278.,286.,height))+smoothstep(341.,346.,height);
        float flat_face=1.-smoothstep(.003,.02,length(fwidth(n)));
        vec2 tdir=normalize(vec2(n.z,-n.x));
        float ut=dot(local,tdir);
        float plane=dot(local,n.xz);
        float pitch=3.4;
        float cu=ut/pitch;
        float cid=floor(cu);
        float fu=fract(cu);
        float storey=3.94;
        float hs=height/storey;
        float run=floor(hs/5.);
        vec2 face_key=vec2(floor(plane*.5)*3.7+floor(n.x*5.+.5)*11.,floor(n.z*5.+.5)*17.);
        float radial=smoothstep(.4,.6,abs(dot(n.xz,normalize(local+vec2(1e-4)))));
        float exists=step(.42,rhash(vec2(cid,run)+face_key))*radial;
        float pu=fwidth(cu);
        float ph=fwidth(hs);
        float soft_u=max(pu,.004);
        float soft_h=max(ph,.004);
        float in_u=smoothstep(.2-soft_u,.2+soft_u,fu)*(1.-smoothstep(.8-soft_u,.8+soft_u,fu));
        float ring=smoothstep(.2-soft_u,.2+soft_u,fu)*(1.-smoothstep(.8-soft_u,.8+soft_u,fu))-smoothstep(.235-soft_u,.235+soft_u,fu)*(1.-smoothstep(.765-soft_u,.765+soft_u,fu));
        float run_f=fract(hs/5.);
        float in_run=smoothstep(.03-soft_h/5.,.03+soft_h/5.,run_f)*(1.-smoothstep(.97-soft_h/5.,.97+soft_h/5.,run_f));
        float bay=exists*flat_face*in_u*in_run*fade;
        bay_glass=bay;
        bay_frame=exists*flat_face*clamp(ring,0.,1.)*fade;
        float edge=pow(1.-clamp(dot(n,normalize(CAMERA_POSITION_WORLD-wp)),0.,1.),3.);
        EMISSION+=tower_windows*(bay*vec3(.004,.01,.02)*(1.+.5*edge)*fade);
        // Slice 3e: sparse warm light seams between bays, only while they are wide enough on screen to stay steady.
        float seam_on=step(.8,rhash(vec2(cid,run*7.)+face_key+vec2(9.,3.)));
        float seam_px=.03/max(pu,1e-5);
        float seam_vis=smoothstep(2.5,5.,seam_px);
        float seam=(1.-smoothstep(.006,.014+soft_u,min(fu,1.-fu)))*seam_on*in_run*flat_face*radial*fade*seam_vis;
        EMISSION+=tower_windows*seam*vec3(1.,.74,.38)*1.8;
    }
    if(tower_windows>.002 && abs(n.y)<.5){
        // the lit deck below throws a little warm fill up the tower foot
        EMISSION+=tower_windows*vec3(.34,.40,.48)*.022*exp(-max(wp.y,0.)/5.);
    }
    ROUGHNESS=clamp(gloss*(.56+.78*detail.g),.075,1.);
    float cast=city_shadow(wp,n,CAMERA_POSITION_WORLD);
    AO=mix(1.,detail.r,.75)*(1.-.68*cast);
    AO_LIGHT_AFFECT=.4+.53*cast;
    ALBEDO*=1.-.264*cast;
    ROUGHNESS+=.079*cast;
    METALLIC=metal;
    ALBEDO=mix(ALBEDO,vec3(.008,.016,.026),bay_glass*.92);
    ROUGHNESS=mix(ROUGHNESS,.07,bay_glass);
    METALLIC=mix(METALLIC,.3,bay_glass);
    ALBEDO=mix(ALBEDO,vec3(.12,.125,.13),bay_frame*.8);
    ROUGHNESS=mix(ROUGHNESS,.3,bay_frame);
    METALLIC=mix(METALLIC,.75,bay_frame);
    if(panel_seams>0. && abs(n.y)<.7){
        vec2 along=normalize(vec2(-n.z,n.x)+vec2(1e-5,0.));
        vec2 g=vec2(dot(wp.xz,along)/5.12,wp.y/3.5);
        vec2 px=fwidth(g)+.0001;
        vec2 d_line=abs(fract(g+.5)-.5);
        vec2 line=(1.-smoothstep(vec2(.006),vec2(.006)+px,d_line))*(1.-smoothstep(vec2(.08),vec2(.25),px));
        float weather=rhash(floor(g))*.14;
        ALBEDO*=1.-.4*max(line.x,line.y)-weather;
        ROUGHNESS=min(1.,ROUGHNESS+weather);
    }
    vec2 slopes=(texture(fine_tex,p).rg*2.0-1.0)*relief;
    vec3 dn=t*slopes.x-b*slopes.y;
    if (deck_finish>0. && n.y>.91){
        // Keep the stone veins independent of the cut edges so the paving
        // doesn't read as the same square photograph repeated across town.
        vec2 xz=wp.xz;
        vec2 step_m=deck_finish>1.5?vec2(2.56,1.64):vec2(1.83,1.22);
        vec2 grid=xz/step_m;
        grid.x+=.5*mod(floor(grid.y),2.);
        vec2 cell=floor(grid);
        vec2 q=(fract(grid)-.5)*step_m;
        vec2 edge=step_m*.5-abs(q);
        float seam=min(min(edge.x,edge.y),(edge.x+edge.y-.087)*.7071);
        float px=max(.0008,max(length(dFdx(xz)),length(dFdy(xz)))*.56);
        float present=1.-smoothstep(.035,.41,px);
        float width=max(.008,px);
        float joint=(1.-smoothstep(width-px,width+px,seam))*(.008/width);
        float lip=(1.-smoothstep(.0,.032+px,abs(seam-.016)))*present;
        float seed=fract(52.982*fract(dot(cell,vec2(.0671,.00584))));
        vec3 strata=texture(base_tex,mat2(vec2(.156,.101),vec2(-.101,.156))*xz).rgb;
        float wash=clamp(dot(strata,vec3(.37,.58,.05))*gain,.26,1.36);
        ALBEDO*=mix(.69,1.07,wash)*(1.+(seed-.5)*.22*present);
        ALBEDO*=1.-.78*joint+.17*lip;
        vec2 axis=edge.x<edge.y?vec2(1.,0.):vec2(0.,1.);
        if (edge.x+edge.y-.087<min(edge.x,edge.y)*1.4142) axis=vec2(.707);
        dn.xz+=sign(q)*axis*(lip*.265);
        ROUGHNESS=clamp(ROUGHNESS+.22*joint-.11*lip+.08*(.5-seed)*present,.18,.86);
        AO*=1.-.63*joint;
    }
    // Mirrored camera sees the actual ring, windows and columns. Only the
    // level face of the landing participates. Ramps use their usual lighting.
    if(court_weight>.001 && n.y>.999 && abs(wp.y-291.98)<.012) {
        vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
        float aspect=VIEWPORT_SIZE.x/VIEWPORT_SIZE.y;
        // Wear in the polish: broad soft patches, never a screen-space pattern.
        float wear=texture(arm_tex,wp.xz*.071).g*.6+texture(arm_tex,wp.zx*.193).g*.4;
        float haze=smoothstep(.28,.82,wear);
        uv+=dn.xz*vec2(.006,.013);
        float facing=clamp(dot(normalize(CAMERA_POSITION_WORLD-wp),n),0.,1.);
        // Things further up the wall blur more, as they do on real stone.
        float lift=clamp((1.-SCREEN_UV.y)*.0+length(CAMERA_POSITION_WORLD-wp)*.028,0.,1.);
        float radius=mix(.0007,.0046,haze)*mix(.7,1.45,1.-lift);
        vec3 reflected=texture(court_image,uv).rgb*.16;
        for(int i=0;i<12;i++){
            float a=float(i)*2.39996;
            float r=sqrt((float(i)+.6)/12.)*radius;
            vec2 q=uv+vec2(cos(a)/aspect,sin(a)*2.3)*r;
            reflected+=texture(court_image,clamp(q,vec2(.001),vec2(.999))).rgb*.07;
        }
        float fresnel=court_base+(1.-court_base)*pow(1.-facing,4.2);
        float amount=court_weight*clamp(fresnel,0.,.94)*mix(1.,.8,haze)*court_gain;
        ALBEDO*=1.-amount*court_keep;
        EMISSION+=amount*reflected*mix(vec3(1.),vec3(1.,.9,.82),.5*(1.-fresnel));
        // The mirror already holds the room. Keep only the soft lamp highlights.
        SPECULAR*=1.-court_weight;
        METALLIC*=1.-court_weight;
    }
    NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n+dn-dot(n,dn)*n),0.)).xyz);
    EMISSION+=shield_light(ALBEDO,wp,n,cast);
}
