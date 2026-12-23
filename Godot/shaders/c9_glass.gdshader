shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
uniform vec3 tint:source_color=vec3(.12,.41,.56);
uniform float density=.13;
uniform float edge=.38;
uniform float night=0.;
uniform vec3 bounced:source_color=vec3(0.);
varying vec3 inward;
void vertex(){
    inward=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(0.,0.,1.,0.)).xyz);
}
void fragment(){
    float fresnel=pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),3.);
    ALBEDO=tint;
    ROUGHNESS=.13;
    METALLIC=.36;
    SPECULAR=.65;
    float outside=smoothstep(.02,.35,-dot(inward,VIEW));
    // MSAA can extrapolate UV far outside 0..1 on slivers; exp() then overflows and inf*0 is NaN.
    vec2 uv=clamp(UV,vec2(0.),vec2(1.));
    float rim=exp(-uv.y*5.6)+.51*exp(-(1.-uv.y)*8.);
    float lamp=outside*night*(.18+.83*rim+.097*cos((uv.x-.5)*TAU));
    EMISSION=bounced*lamp*1.23;
    // Eye-to-pane-plane distance, so the pane is gone before the near plane can clip it.
    float plane_distance=abs(dot(normalize(NORMAL),VERTEX));
    float near_fade=smoothstep(.20,2.3,plane_distance);
    ALPHA=(density+edge*fresnel+lamp*.059*length(bounced))*near_fade;
}

