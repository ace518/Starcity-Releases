shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform vec3 stem_color:source_color=vec3(.126,.224,.145);
uniform vec3 tips:source_color=vec3(.422,.593,.22);
varying vec3 leaf_position;
void vertex(){
    vec3 center=MODEL_MATRIX[3].xyz;
    float t=TIME*1.23+center.x*1.39+center.z*.98;
    VERTEX.x+=UV.y*UV.y*(.052*sin(t)+.016*sin(2.85*t+UV.y));
    leaf_position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    float x=abs(UV.x*2.-1.);
    float y=UV.y;
    float rib=clamp(1.-smoothstep(.013,.058,x),0.,1.);
    float small=sin((y-x*.134-x*x*.06)*149.);
    float stripe=.02*sin(x*18.+y*6.)+.04*sin(x*34.+y*4.);
    vec3 v=mix(stem_color,tips,clamp(sqrt(y)*.81+stripe-.18*x+.126*small+.026*sin(x*334.),0.,1.));
    v=mix(v,vec3(.338,.431,.111),rib*.619);
    float angle=dot(normalize(NORMAL),VIEW);
    NORMAL=(FRONT_FACING?1.:-1.)*normalize(NORMAL);
    ALBEDO=v*(.71+.29*abs(angle));
    ROUGHNESS=.567+.13*x;
    SPECULAR=.29;
    BACKLIGHT=v*.46;
}
