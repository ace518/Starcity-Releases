shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float weight=.57;
void fragment(){
    float falloff=pow(1.-smoothstep(.26,1.,length((UV-.5)*2.)),1.39);
    ALBEDO=vec3(.001,.003,.006);
    ALPHA=weight*falloff;
}
