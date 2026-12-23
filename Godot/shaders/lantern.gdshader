shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// The far facade represents the same glazed bays as the full-detail MeshInstances.
uniform float night=0.;
varying vec2 span;
varying float key;
void vertex(){
    span=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
    key=dot(MODEL_MATRIX[3].xz,vec2(.807,.632));
}
float hash(float a) {
    return fract(sin(a*.371)*723.137);
}
void fragment(){
    float n=max(2.,round(span.x/4.9));
    vec2 coord=vec2(UV.x*n,UV.y);
    float bay=floor(coord.x);
    float x=fract(coord.x);
    float y=coord.y;
    float accent=hash(key+bay*26.);
    float internal=hash(key+bay*3.);
    float frame=smoothstep(.022,.091,min(x,1.-x))*smoothstep(.008,.05,min(y,1.-y));
    frame*=.18+.82*smoothstep(.018,.042,abs(abs(x-.5)-.292));
    frame*=.48+.52*smoothstep(.009,.021,abs(y-.202));
    float cove=exp(-11.*y)+.41*exp(-12.*abs(y-.8));
    float reflected=.16+.23*smoothstep(.1,.7,y)+.27*pow(abs(sin(3.14159*x)),2.);
    float light=internal>.32 ? (reflected+.98*cove):(.025+.31*cove);
    vec3 bulb=mix(vec3(1.,.524,.193),vec3(.39,.71,1.),smoothstep(.57,.91,accent));
    ALBEDO=mix(vec3(.018,.024,.046),vec3(.03,.089,.12),frame);
    EMISSION=bulb*light*frame*(.074+1.51*night);
    ROUGHNESS=.228;
    METALLIC=.376;
}
