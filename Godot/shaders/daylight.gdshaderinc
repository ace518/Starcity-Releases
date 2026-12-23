// Atlas of the nearest sun-facing surfaces. A texel maps to 58 cm.
// Use the live cascade up close. Fade in the fixed sun further away.
uniform sampler2D sun_heights : hint_default_black, filter_nearest, repeat_disable;
uniform vec2 sun_blend = vec2(90.,1.);
// Warm light from the raised shield at night. shield_wash = field strength x night blend; zero adds nothing.
uniform float shield_wash = 0.;
vec3 shield_light(vec3 albedo, vec3 p, vec3 n, float shade) {
    if (shield_wash<=0. || p.y< -2.) return vec3(0.);
    // the dome does not light the enclosed gate room or the surface chambers
    if (abs(p.x)<19.5 && p.z> -58. && p.z< -18.5 && p.y>288.5 && p.y<307.) return vec3(0.);
    if (p.y<20.) {
        vec2 a=vec2(abs(p.x),p.z);
        if (length(a)<14.5 || length(a-vec2(38.,0.))<13. || length(a-vec2(38.,32.))<13. || length(a-vec2(38.,-38.))<13.) return vec3(0.);
    }
    // soft from above, weaker on walls; cast shadows stay cool
    return albedo*vec3(1.,.58,.24)*shield_wash*.62*(.42+.58*max(n.y,0.))*(1.-.65*shade);
}
float city_shadow(vec3 p, vec3 n, vec3 eye) {
    float far_mix=smoothstep(sun_blend.x*.74,sun_blend.x,length(eye-p))*sun_blend.y;
    if (far_mix<.001 || p.y< -8.65) return 0.;
    vec2 fall=vec2(.712,-.347)/.612;
    vec2 q=(p.xz+p.y*fall)/1792.+.5;
    if (any(lessThan(q,vec2(.002))) || any(greaterThan(q,vec2(.998)))) return 0.;
    // Compare before interpolation. Otherwise even a tiny amount of a
    // bright antenna or far roof would cast a dark rectangle on the sea.
    vec2 at=q*3072.-.5;
    vec2 f=fract(at);
    vec2 uv=(floor(at)+.5)/3072.;
    vec2 step_uv=vec2(1./3072.,0.);
    vec4 taps=vec4(textureLod(sun_heights,uv,0.).r,
                   textureLod(sun_heights,uv+step_uv,0.).r,
                   textureLod(sun_heights,uv+step_uv.yx,0.).r,
                   textureLod(sun_heights,uv+step_uv.xx,0.).r);
    float bias=mix(1.95,.48,abs(dot(n,normalize(vec3(-fall.x,1.,-fall.y)))));
    vec4 shadow=smoothstep(vec4(bias),vec4(bias+.73),taps-p.y);
    vec2 r=mix(shadow.xz,shadow.yw,f.x);
    return far_mix*mix(r.x,r.y,f.y);
}
