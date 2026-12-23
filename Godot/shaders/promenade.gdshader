shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// All inlays are flush with the walkable deck. The surface uses metres, even
// across separate hull meshes and the two long ties between the outer piers.
#include "res://shaders/daylight.gdshaderinc"
uniform sampler2D footprints : filter_linear_mipmap, repeat_disable;
uniform float night = 0.;
uniform sampler2D paving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D broad : source_color, filter_linear_mipmap, repeat_enable;
// Linear data. Red is distance inland, green is distance from a foundation,
// blue is distant sun visibility and alpha is the signed service-well outline.
uniform sampler2D branch_relief : hint_default_white, filter_linear_mipmap, repeat_disable;
const float MAP_METRES = 1664.;
varying vec3 p;

float hash2(vec2 q) {
    vec3 s = fract(q.xyx * .1031);
    s += dot(s,s.yzx + 33.33);
    return fract((s.x + s.y) * s.z);
}
float inside(float x,float width,float aa) {
    return 1. - smoothstep(width-aa,width+aa,x);
}
// Filter narrow channels by pixel coverage before their separation vanishes.
float stripe(float x,float width,float aa) {
    float w = max(width,aa);
    return inside(abs(x),w,aa) * (width/w);
}
float bevel(vec2 d,float clip) {
    return min(min(d.x,d.y),(d.x+d.y-clip)*.70710678);
}
void vertex() {
    p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
    vec2 q = p.xz;
    vec2 map_uv = q / MAP_METRES + .5;
    vec4 survey = texture(branch_relief,map_uv);
    float shore = survey.r*34. - 4.;
    float foundation = survey.g*15. - 2.;
    float relief = survey.a*24. - 12.;
    float eye = length(CAMERA_POSITION_WORLD-p);
    vec2 dx = dFdx(q);
    vec2 dz = dFdy(q);
    float footprint = max(.001,.55*max(length(dx),length(dz)));
    float aa = min(footprint,3.7);
    float fine_lod = 1. - smoothstep(.04,.27,footprint);
    float rail_lod = 1. - smoothstep(.33,2.68,footprint);

    // Analytic 30, 90, 150, 210, 270, 330 degree frames. There are no
    // fragment trigonometric calls and no shader array of building positions.
    vec2 side = step(vec2(0.),q)*2.-1.;
    float horizontal = step(abs(q.y),abs(q.x)*.57735027);
    vec2 bearing = side * mix(vec2(.5,.86602540),vec2(1.,0.),horizontal);
    vec2 crossway = vec2(bearing.y,-bearing.x);
    vec2 at = vec2(dot(q,crossway),dot(q,bearing));
    float sector = side.x>0. ? (side.y>0. ? 0. : 2.) : (side.y>0. ? 5. : 3.);
    sector = mix(sector,side.x>0. ? 1. : 4.,horizontal);
    float slim = mod(sector,2.);
    float radius = at.y;
    float x = abs(at.x);
    float axis = x-2.52;
    float road = smoothstep(60.,71.,radius);
    float edge = inside(shore,6.4,aa);
    float backbone = road * inside(x,8.52,aa) * (1.-inside(shore,1.36,aa));
    float route = backbone * inside(x,2.52,aa);
    float support = inside(relief,0.,aa) * (1.-edge);
    float cross_fade = smoothstep(.0,8.,radius*.57735027-x);

    // The broad castings follow each sector. Fine wear belongs to the world
    // and crosses sector joins. A single tiny scratch field supplies all PBR.
    vec2 texcoord = q*.273;
    vec3 mineral = texture(paving,texcoord).rgb;
    vec3 arm = texture(grain,texcoord).rgb;
    vec2 micro = texture(normal_map,texcoord).rg*2.-1.;
    vec3 patina = texture(broad,q*.00833).rgb;
    vec3 deposits=texture(broad,vec2(q.x+.61*q.y,q.y-.61*q.x)*.062).rgb;
    vec3 tide = texture(broad,vec2(q.x-q.y,q.x+q.y)*.00213).rgb;
    float grit = dot(mineral,vec3(.26,.61,.13));
    float stain = clamp(dot(patina,vec3(.44,.47,.09)) * 2.73,0.,1.);
    float age = clamp(dot(tide,vec3(.36,.56,.08)) * 2.33,0.,1.);
    vec2 row = vec2(14.35,21.84);
    float course = floor((at.x+row.x*.5)/row.x);
    vec2 heavy = vec2(at.x+row.x*.5,radius+course*6.24)/row;
    vec2 shell = fract(heavy);
    vec2 spans = min(shell,1.-shell)*row;
    float gutter = bevel(spans,1.24);
    float casting = hash2(floor(heavy)+vec2(sector*5.13,-sector*8.17));
    vec3 steel = mix(vec3(.185,.229,.253),vec3(.338,.346,.333),.23+.37*casting+.20*age);
    vec3 alloy = mix(vec3(.043,.060,.075),vec3(.112,.132,.139),casting);
    vec3 dark = vec3(.034,.046,.055);
    vec3 bronze = mix(vec3(.124,.071,.042),vec3(.364,.236,.127),.32+.52*stain);
    vec3 colour = mix(steel,alloy,support*.86);
    float metal = .36+.17*support;
    float polished = 0.;
    float brass = 0.;
    float cut = 0.;
    float lamps = 0.;
    float amber = 0.;
    vec2 slopes = vec2(dot(micro,crossway),dot(micro,bearing))*.45;

    // Machined surrounds of the inset wells and outer seawall. The outline
    // turns with the actual hull, including the floodable inlets and balconies.
    colour = mix(colour,steel*1.19,edge);
    float channel = max(stripe(shore-4.87,.592,aa),stripe(relief-1.02,.76,aa));
    colour = mix(colour,dark,channel*.91);
    float frame = stripe(relief+2.94,1.14,aa)*(1.-edge);
    colour = mix(colour,alloy*1.94,frame*.79);
    polished = max(polished,max(stripe(shore-6.48,.26,aa),stripe(relief+1.34,.22,aa)));
    brass = max(stripe(relief-.087,.106,aa),stripe(shore-1.56,.089,aa));
    cut = max(stripe(shore-.47,.38,aa),stripe(shore-7.13,.148,aa));
    cut = max(cut,max(stripe(relief+4.55,.19,aa),stripe(relief-2.44,.141,aa)));
    // Subtle foundation sill, separate from the stronger contact falloff.
    cut = max(cut,.78*stripe(foundation-1.46,.106,aa));
    polished = max(polished,.72*stripe(foundation-1.69,.089,aa));

    // Service rails flank a five-metre pedestrian strip. A dark centre marks
    // the three slim branches. On the other three the dark band splits in two.
    float lane = inside(abs(x-4.29),1.07,aa);
    vec3 aisle = mix(vec3(.256,.237,.205),vec3(.125,.144,.142),slim);
    colour = mix(colour,steel*.81,backbone);
    colour = mix(colour,aisle,route);
    colour = mix(colour,mix(dark*1.51,alloy*1.74,slim),lane*backbone);
    metal = mix(metal,.36,backbone);
    float rail = max(stripe(axis,.092,aa),stripe(x-7.98,.128,aa));
    float lip = max(stripe(x-2.86,.046,aa),stripe(x-5.65,.087,aa));
    brass = max(brass,rail*backbone);
    polished = max(polished,lip*backbone);
    float drain = stripe(x-6.33,.355,aa) * backbone;
    colour = mix(colour,vec3(.021,.030,.036),drain);
    float gap = max(stripe(x-5.92,.048,aa),stripe(x-6.74,.048,aa));
    cut = max(cut,max(gap,stripe(x-8.43,.133,aa))*backbone);

    // Long tapering raceways end in paired chamfers. They are intentionally
    // staggered between adjacent streets with different span lengths.
    float span = 73. + 7.*sector;
    float cog = abs(fract((radius+sector*3.7)/span)-.5)*span;
    float setback = max(0.,cog-span*.32);
    float shoulder = abs(x-(12.72+.327*setback));
    float trench = stripe(shoulder,1.039,aa)*inside(cog,.443*span,aa)*road*(1.-edge);
    colour = mix(colour,dark*.7,trench*.93);
    polished = max(polished,.89*stripe(shoulder-1.291,.112,aa)*inside(cog,.446*span,aa)*road);

    // Captive fasteners, paired score lines and transverse louvre fins. Keep
    // these sub-metre features out of the distant view and the far shader cost.
    float bevel_dark = 0.;
    float fleck = .5;
    if (footprint < 2.68) {
        float tie = abs(fract((radius+1.17)/9.36)-.5)*9.36;
        float vents = abs(fract((radius+.053)/.217)-.5)*.217;
        float grate = drain * stripe(vents,.038,aa)*inside(tie,4.39,aa);
        polished = max(polished,grate*.77);
        colour = mix(colour,alloy*1.68,stripe(tie,.109,aa)*drain);
        float brace = stripe(tie,.071,aa)*backbone;
        brace *= max(inside(x,2.33,aa),inside(abs(x-4.29),1.07,aa));
        cut = max(cut,brace);
        float nib = abs(tie-3.972);
        float keylight = stripe(nib,.178,aa)*stripe(x-7.321,.21,aa);
        amber = max(amber,keylight*backbone);
        lamps = stripe(x-2.359,.038,aa)*inside(tie,3.935,aa)*backbone;
        float groove = stripe(gutter,.045,aa);
        cut = max(cut,.78*groove*cross_fade*rail_lod);
        polished = max(polished,.30*stripe(gutter-.133,.039,aa)*cross_fade*rail_lod);
        // Copper splices on the equipment panels and a faint blue lip.
        float rack = stripe(relief+3.02,.716,aa);
        float teeth = stripe(abs(fract((radius+x*.236)/.667)-.5)*.667,.132,aa);
        cut = max(cut,rack*teeth*support*.82);
        lamps = max(lamps,.46*stripe(shore-1.781,.033,aa));
        amber = max(amber,.45*stripe(relief-.202,.053,aa)*inside(tie,3.21,aa));
        if (footprint < .27) {
            vec2 sheet = vec2(2.05,3.12);
            vec2 uv = at/sheet;
            uv.y += floor(uv.x)*.5;
            vec2 f = fract(uv);
            vec2 trim = min(f,1.-f)*sheet;
            float seam = bevel(trim,.117);
            float joint = stripe(seam,.013,aa);
            fleck = hash2(floor(uv));
            float bolt = length(trim-vec2(.167,.19));
            float screw = stripe(bolt-.031,.008,aa)*fine_lod;
            float rim = stripe(seam-.071,.009,aa)*fine_lod;
            polished=max(polished,rim*.87);
            cut=max(cut,rim*.43);
            polished = max(polished,inside(bolt,.021,aa)*fine_lod);
            cut = max(cut,max(screw,joint*.81*fine_lod));
            bevel_dark = .082*inside(seam,.061,aa)*fine_lod;
            vec2 roll = (1.-smoothstep(vec2(.014),vec2(.052),trim)) * (1.-joint);
            slopes += sign(f-.5) * roll * .256 * fine_lod;
            float slope = stripe(abs(axis)-.105,.029,aa)*sign(axis);
            slope += stripe(abs(x-6.33)-.353,.041,aa)*sign(x-6.33);
            slopes.x -= sign(at.x)*slope*.22*fine_lod*backbone;
        }
    }
    colour = mix(colour,steel*1.36,polished);
    colour = mix(colour,bronze,brass);
    float salt=clamp(dot(deposits,vec3(.59,.88,.19)),.035,.76);
    float illumination = .493+.183*stain+.162*age+2.36*grit+.207*(fleck-.5)*fine_lod+.39*salt;
    colour=mix(colour,vec3(.116,.087,.06),.13*(1.-salt)*(1.-polished));
    colour *= illumination * (1.-bevel_dark);
    // The two signed-distance fields also shade contacts at camera heights
    // too high for SSAO. Distant baked shadows only replace the lost cascades.
    float occlusion = (1.-smoothstep(-.32,4.41,foundation))*.563;
    occlusion = max(occlusion,(1.-smoothstep(.0,1.72,shore))*.421);
    float shade = city_shadow(p,vec3(0.,1.,0.),CAMERA_POSITION_WORLD)*.72;
    colour *= (1.-occlusion)*(1.-shade)*mix(.862,.358,smoothstep(24.,205.,eye));
    ALBEDO = mix(colour,vec3(.012,.016,.021),cut*.89);
    METALLIC = clamp(metal+.213*polished+.264*brass-.25*cut,.12,.87);
    ROUGHNESS = clamp(.243+.324*arm.g+.15*(.4-salt)+.133*casting+.083*cut+.126*shade-.15*polished-.121*brass,.214,.793);
    AO = clamp((1.-cut*.53)*(1.-occlusion*.81)*(1.-shade*.67)*(.55+.45*arm.r),.19,1.);
    AO_LIGHT_AFFECT = .62*shade;
    vec2 slope = slopes.x*crossway+slopes.y*bearing;
    NORMAL = normalize((VIEW_MATRIX*vec4(normalize(vec3(slope.x,1.,slope.y)),0.)).xyz);
    vec2 glow = texture(footprints,map_uv).rg;
    vec3 lit = vec3(.708,.315,.104)*glow.r+vec3(.087,.274,.487)*glow.g;
    EMISSION = ((.37+night*1.92)*vec3(.017,.442,.624)*lamps + (.39+night*2.12)*vec3(.972,.396,.098)*amber)*rail_lod;
    EMISSION += night*(lit*(.376+.606*grit+.14*stain)*(1.-.74*cut)+vec3(.004,.009,.015));
    EMISSION += shield_light(ALBEDO,p,vec3(0.,1.,0.),shade);
}
